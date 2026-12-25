#!/usr/bin/env python3
"""Differential fuzz of the algebra pass (ADR-0194) and of list fusion (ADR-0199): random loops and
recursions, or random list pipelines, run with the pass on and off, natively and interpreted. Output,
deaths (message and position) and exit codes must match.

usage: ax-algebra-fuzz.py [seed] [programs] [jobs] [algebra|fuse]"""
import concurrent.futures as cf, os, random, signal, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AXC = ROOT + "/compiler/target/native/axc"

def poly(r, names, deg):
    def atom():
        return r.choice(names) if r.random() < .7 else str(r.randint(-9, 9)) if r.random() < .9 else str(r.randint(-10**6, 10**6))
    e = atom()
    for _ in range(r.randint(0, 3)):
        op = r.choice("++-*") if deg > 1 else r.choice("++-")
        e = f"({e} {op} {atom()})"
    return e

def neg(e):  # literals below zero are written 0 - k
    import re
    return re.sub(r"(?<![\w)] )-(\d+)", r"(0 - \1)", e)

def gen_fn(r, i):
    k = r.randint(0, 9)
    f = f"f{i}"
    st = r.choice([1, 1, 1, 2, 3])
    if k == 0:
        rng = r.choice(["0..n", "a..n", "0..=n", "a..=n", "1..n"])
        body = f"s := s + {poly(r, ['i','a','n','i'], 2)}"
        if r.random() < .5: body += f"  t := t + {poly(r, ['i','a','s'], 2)}"
        return f"fn {f}(n: i64, a: i64) -> i64 {{ var s := {r.choice(['0','a'])}  var t := 1  for i in {rng} {{ {body} }}  s * 3 + t }}"
    if k == 1:
        c = r.choice([f"i < n", f"i <= n", f"n > i", f"i < n - 1", f"i != n" if st == 1 else "i < n"])
        order = [f"s := s + {poly(r, ['i','a','i'], 2)}", f"i := i + {st}"]
        if r.random() < .5: order.reverse()
        return f"fn {f}(n: i64, a: i64) -> i64 {{ var s := a  var i := 0  if n < 0 {{ 0 }} else {{ while {c} {{ {order[0]}  {order[1]} }}  s + i }} }}"
    if k == 2:
        return f"fn {f}(n: i64, a: i64) -> i64 {{ var s := 0  var i := n  while i {r.choice(['>','>='])} 0 {{ s := s + {poly(r, ['i','a'], 2)}  i := i - {st} }}  s - i }}"
    if k == 3:
        return f"fn {f}(n: i64, a: i64) -> i64 {{ if n <= 0 {{ {r.choice(['0','a','n','a * 2'])} }} else {{ {poly(r, ['n','a','n'], 2)} + {f}(n - {st}, a) }} }}"
    if k == 4:
        return f"fn {f}(n: i64, a: i64) -> i64 {{ if n < {r.randint(0,2)} {{ a }} else {{ {f}(n - 1, a + {poly(r, ['n','n'], 2)}) }} }}"
    if k >= 7:
        m = r.choice(["1009", "97", "2", "1000000007", "m", "m"])
        mk = f"let m = {r.choice(['a','7','a + 13'])}" if m == "m" else ""
        v = ["s", "t", "i", "a", "3", "12"]
        def e():
            q = " + ".join(r.choice(["s", "t", "i", "a", "5", "s * a", "t * 3", "3 * s", "i * i", "a * t", "(s + t)", "s * i", f"(t % {m})"]) for _ in range(r.randint(1, 3)))
            return f"({q}) % {m}" if r.random() < .95 else q
        steps = [f"s := {e()}"] + ([f"t := {r.choice([e(), 's', 't'])}"] if r.random() < .8 else [])
        if r.random() < .5: steps = [f"let o = {r.choice(['s','t'])}"] + steps[:1] + ["t := o"]
        init = f"var s := {r.choice(['0','1','a % 7','3'])}  var t := {r.choice(['1','0','2'])}"
        if r.random() < .5:
            return f"fn {f}(n: i64, a: i64) -> i64 {{ {mk}  {init}  for i in {r.choice(['0..n','1..=n','a..n'])} {{ {'  '.join(steps)} }}  s * 5 + t }}"
        up = r.random() < .5
        return f"fn {f}(n: i64, a: i64) -> i64 {{ {mk}  {init}  var i := {'0' if up else 'n'}  while {'i < n' if up else 'i > 0'} {{ {'  '.join(steps)}  i := {'i + 1' if up else 'i - 1'} }}  s * 5 + t + i }}"
    a, b = r.choice([("(n - 1, a)", "(n - 2, a)"), ("(n - 1, a)", "(n - 3, a)"), ("(n - 2, a)", "(n - 1, a)")])
    w = {"(n - 3, a)": 3}.get(b, 2)
    g = " || ".join(f"n == {j}" for j in range(w)) if r.random() < .3 else f"n < {w}" if r.random() < .7 else f"n <= {w - 1}"
    base = r.choice(["n", "a", "1"])
    op = r.choice(["+", "-", "*"])
    tail = r.choice(["", " + n", " - a", " % 1009", " % 97"])
    mul = r.choice(["", "", "3 * "])
    return f"fn {f}(n: i64, a: i64) -> i64 {{ if n < 0 {{ 0 }} else if {g} {{ {base} }} else {{ ({mul}{f}{a} {op} {f}{b}){tail} }} }}" if r.random() < .5 else \
           f"fn {f}(n: i64, a: i64) -> i64 {{ if n < {w} {{ {base} }} else {{ ({mul}{f}{a} {op} {f}{b}){tail} }} }}"

def program(seed):
    r = random.Random(seed)
    fns, calls = [], []
    for i in range(6):
        s = neg(gen_fn(r, i)); fns.append(s)
        tree = s.count(f"f{i}(") > 2
        for _ in range(4):
            n = r.choice([0, 1, 2, 3, 7, 12, 19, 26] if tree else [0, 1, 2, 5, 9, 40, 333, 2000, 6000])
            a = r.choice([0, 1, 5, -3, 77, 1000, 2047, 10**6, -10**9, 2**40, 2**55, 2**60, -2**61])
            calls.append(f"f{i}({n}, {a})")
    if seed % 2: calls = [r.choice(calls)]       # deaths end a program: many small ones
    else: calls = [c for c in calls if abs(int(c.split(', ')[1][:-1])) < 3000]
    ps = "  ".join(f"print({neg(c)})" for c in calls)
    return "\n".join(fns) + f"\nfn main() -> i64 {{ {ps}  0 }}\n"

# ── list pipelines (ADR-0199): each stage on its own line, so a death at another stage shows ──
BIG = [2**59, 2**60, 2**61, 2**61 - 1, 2**62 - 1, 2**62 - 5, 10**18, 2**31, 2**40]

def value(r, names, depth=2):
    """an integer expression; big factors make a stage trap on some elements and not on others"""
    k = r.random()
    if depth == 0 or k < .25: return r.choice(names) if r.random() < .75 else str(r.choice([0, 1, 2, 3, 7, 10, 1000]))
    a, b = value(r, names, depth - 1), value(r, names, depth - 1)
    if k < .55: return f"({a} {r.choice('++-')} {b})"
    if k < .67: return f"({a} * {b})"
    if k < .75: return f"({a} {r.choice('*+-')} {r.choice(BIG)})"
    if k < .87: return f"({a} {r.choice('/%')} {r.choice(['m', 'm', '2', '3', '7', '10'])})"
    if k < .95: return f"(if {test(r, names, 1)} {{ {a} }} else {{ {b} }})"
    t = "t" + str(r.randint(0, 2))
    return f"{{ let {t} = {a}  {value(r, names + [t], depth - 1)} }}" if depth == 2 else a

def test(r, names, depth=2):
    k = r.random()
    if depth == 2 and k < .15: return f"({test(r, names, 1)} {r.choice(['&&', '||'])} {test(r, names, 1)})"
    if k < .4: return f"{value(r, names, 1)} % {r.choice(['2', '3', '5', 'm'])} {r.choice(['==', '!='])} {r.choice('01')}"
    return f"{value(r, names, depth)} {r.choice(['<', '>', '<=', '>=', '==', '!='])} {value(r, names, 1)}"

def gen_pipe(r, i):
    rng = r.random() < .2
    src = f"range_list({r.choice(['0', '1', 'k', '3'])}, {r.choice(['n', 'n', 'n + 1'])})" if rng else "xs"
    ty = lambda x: x + r.choice(["", "", ": i64"])
    stages = []
    for _ in range(r.randint(1, 4)):
        x = r.choice("xyu")
        if r.random() < .55: stages.append(("map", f"fn({ty(x)}) => {value(r, [x, x, x, 'k', 'm'])}"))
        else: stages.append(("filter", f"fn({ty(x)}) => {test(r, [x, x, 'k'])}"))
    end = r.choice(["fold", "fold", "fold", "len", "list"])
    style = r.choice(["lets", "nest", "shadow"])
    lines, cur = [], src
    for j, (f, lam) in enumerate(stages):
        call = f"{f}({cur},\n        {lam})"
        if style == "nest": cur = call
        else:
            v = "xs" if style == "shadow" else f"v{j}"
            lines.append(f"    let {v}{r.choice(['', '', ': List[i64]'])} = {call}")
            cur = v
    if end == "fold": last = f"fold({cur}, {r.choice(['0', '1', 'z', 'z'])},\n        fn(a, b) => {r.choice(['a + b', 'a + b', value(r, ['a', 'b', 'b', 'k']), '(a * 31 + b) % 1000003'])})"
    elif end == "len": last = f"len({cur})"
    else: last = cur
    # now and then the intermediate list is used again: it must not be fused away
    if style == "lets" and r.random() < .1: last = f"[len({cur}), {last}]"
    if r.random() < .15: last = f"[k, {last}]" if r.random() < .5 else f"[{last}, k]"
    return f"fn f{i}(xs, n, k, m, z) {{\n" + "\n".join(lines) + f"\n    {last}\n}}"

def pipe_program(seed):
    r = random.Random(seed)
    fns, calls = [], []
    tame = seed % 2 == 0                         # many calls that mostly live, or a few that mostly die
    for i in range(4):
        fns.append(neg(gen_pipe(r, i)))
        for _ in range(3):
            xs = [r.randint(-9, 30) for _ in range(r.choice([0, 1, 3, 6, 12]))]
            if r.random() < (.2 if tame else .8):
                for _ in range(r.randint(1, 2)):
                    odd = r.choice([r.choice(BIG), -r.choice(BIG), r.choice(BIG), '"s"', "1.5", "true", "[1]"])
                    xs.insert(r.randint(0, len(xs)), odd)
            arg = lambda: r.choice([0, 1, 2, 3, 5, -4, 9] + ([] if tame else [r.choice(BIG), '"s"', "2.5"]))
            lst = "[" + ", ".join(map(str, xs)) + "]" if r.random() < .97 else r.choice(['"ab"', "7"])
            calls.append(f"f{i}({lst}, {r.randint(-1, 12)}, {arg()}, {r.choice([0, 1, 2, 3, 7, 2, 3, 7])}, {arg()})")
    if not tame: calls = r.sample(calls, 2)
    ps = "\n".join(f"    print({neg(c)})" for c in calls)
    return "use std::list::{map, filter, fold, range_list}\n" + "\n".join(fns) + f"\nfn main() -> i64 {{\n{ps}\n    0\n}}\n"

NO_ANSWER = ("timeout", "memory")               # nothing to compare

def run(cmd, env, cwd):
    """one command in its own process group with 4 GB of address space; a timeout kills the whole group"""
    p = subprocess.Popen(["bash", "-c", "ulimit -s unlimited; ulimit -c 0; ulimit -v 4000000 || exit 99; exec \"$@\"", "x", *cmd],
                         cwd=cwd, env={**os.environ, **env}, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, text=True, start_new_session=True)
    try:
        out, err = p.communicate(timeout=40)
    except subprocess.TimeoutExpired:
        return "timeout", "", ""
    finally:                                     # also after an interrupt, and for a child that outlived its parent
        try: os.killpg(p.pid, signal.SIGKILL)
        except ProcessLookupError: pass
        p.wait()
    if any(w in (out + err).lower() for w in ("out of memory", "cannot allocate memory", "bad_alloc")): return "memory", "", ""
    return p.returncode, out, "\n".join(l for l in err.splitlines() if "warning" not in l and l.strip())

def one(seed):
    src = pipe_program(seed) if KIND == "fuse" else program(seed)
    with tempfile.TemporaryDirectory() as d:
        open(d + f"/p{seed}.ax", "w").write(src)
        res = {}
        for tier in ("native", "interp"):
            for v in "01":
                cmd = [ROOT + "/scripts/ax", "run", f"p{seed}.ax"] if tier == "native" else [AXC, "interp-run", f"p{seed}.ax"]
                res[tier, v] = run(cmd, {"AX_ALGEBRA": v, "AX_STD_DIR": ROOT + "/lib/std"}, d)
        n = run([ROOT + "/scripts/ax", "algebra", f"p{seed}.ax"], {}, d)[1].count("one loop, no list" if KIND == "fuse" else "`f")
        # without the pass a long loop may not end in time: then only native can say what is right.
        ref = {t: res[t, "0"] if res[t, "0"][0] not in NO_ANSWER else res["native", "0"] for t in ("native", "interp")}
        bad = [t for t in ref if ref[t][0] not in NO_ANSWER and res[t, "1"][0] != "memory" and ref[t] != res[t, "1"]]
        return seed, src, res, bad, n, ("error:" if KIND == "fuse" else "integer overflow") in res["native", "0"][1] + res["native", "0"][2]

KIND = sys.argv[4] if len(sys.argv) > 4 else "algebra"

if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 60, a[2] or 6
    bad = found = deaths = mem = 0; odd = 0
    with cf.ThreadPoolExecutor(jobs) as ex:
        for s, src, res, b, n, d in ex.map(one, range(seed, seed + count)):
            found += n; deaths += d; mem += any(v[0] == "memory" for v in res.values())
            if res["native", "0"][0] in NO_ANSWER or "error[AX" in res["native", "0"][1] + res["native", "0"][2]: odd += 1
            if b:
                bad += 1
                if bad <= 3:
                    print(f"RED seed {s} {b}\n{src}")
                    for k, v in res.items(): print(k, v[0], v[1][-300:].replace("\n", " "), v[2][-300:])
    print(f"{count} programs, {found} rewrites, {deaths} {"deaths" if KIND == "fuse" else "overflow deaths"}, {odd} unusable, {mem} out of memory, {bad} RED")
    sys.exit(bad > 0)
