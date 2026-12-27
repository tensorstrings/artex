#!/usr/bin/env python3
"""Differential fuzz of the algebra pass (ADR-0194) of memo tables (ADR-0205), of list fusion (ADR-0199) and of index joins (ADR-0209):
random loops, recursions, list pipelines and nested loops, run with the pass on and off, natively, on eval.ax (interp) and on prep.ax (prep, where a refused program is an error). Output, deaths (message and
position) and exit codes must match.

usage: ax-algebra-fuzz.py [seed] [programs] [jobs] [loops|table|fuse|join]"""
import concurrent.futures as cf, os, random, re, signal, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AXC = os.environ.get("AXC", ROOT + "/compiler/target/native/axc")   # the compiler under test
AX = [os.environ["AXC"]] if "AXC" in os.environ else [ROOT + "/scripts/ax"]

def poly(r, names, deg):
    def atom():
        return r.choice(names) if r.random() < .7 else str(r.randint(-9, 9)) if r.random() < .9 else str(r.randint(-10**6, 10**6))
    e = atom()
    for _ in range(r.randint(0, 3)):
        op = r.choice("++-*") if deg > 1 else r.choice("++-")
        e = f"({e} {op} {atom()})"
    return e

def neg(e):  # literals below zero are written 0 - k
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
            if r.random() < .15: q = r.choice(["s", "t"])        # `s := s % m`, only a reduction
            tail = r.choice([" + 0", " * 1", " + 1"]) if r.random() < .15 else ""
            return f"({q}) % {m}{tail}" if r.random() < .95 else q
        steps = [f"s := {e()}"] + ([f"t := {r.choice([e(), 's', 't'])}"] if r.random() < .8 else [])
        if r.random() < .5: steps = [f"let o = {r.choice(['s','t'])}"] + steps[:1] + ["t := o"]
        init = f"var s := {r.choice(['0','1','a % 7','3','a','a + 1012'])}  var t := {r.choice(['1','0','2','a','5000'])}"
        if r.random() < .5:
            return f"fn {f}(n: i64, a: i64) -> i64 {{ {mk}  {init}  for i in {r.choice(['0..n','1..=n','a..n'])} {{ {'  '.join(steps)} }}  s * 5 + t }}"
        up = r.random() < .5
        return f"fn {f}(n: i64, a: i64) -> i64 {{ {mk}  {init}  var i := {'0' if up else 'n'}  while {'i < n' if up else 'i > 0'} {{ {'  '.join(steps)}  i := {'i + 1' if up else 'i - 1' if r.random() < .8 else f'i % {m} - 1'} }}  s * 5 + t + i }}"
    a, b = r.choice([("(n - 1, a)", "(n - 2, a)"), ("(n - 1, a)", "(n - 3, a)"), ("(n - 2, a)", "(n - 1, a)")])
    w = {"(n - 3, a)": 3}.get(b, 2)
    g = " || ".join(f"n == {j}" for j in range(w)) if r.random() < .3 else f"n < {w}" if r.random() < .7 else f"n <= {w - 1}"
    base = r.choice(["n", "a", "1"])
    op = r.choice(["+", "-", "*"])
    tail = r.choice(["", " + n", " - a", " % 1009", " % 97"])
    mul = r.choice(["", "", "3 * "])
    return f"fn {f}(n: i64, a: i64) -> i64 {{ if n < 0 {{ 0 }} else if {g} {{ {base} }} else {{ ({mul}{f}{a} {op} {f}{b}){tail} }} }}" if r.random() < .5 else \
           f"fn {f}(n: i64, a: i64) -> i64 {{ if n < {w} {{ {base} }} else {{ ({mul}{f}{a} {op} {f}{b}){tail} }} }}"

# calls made by the plain recursion from `at`, down to 0 or up to `top`, every self-call taken.
def tree(at, offs, memo):
    if min(at) <= 0: return 1
    k = tuple(at)
    if k not in memo:
        memo[k] = 1 + sum(tree([a - o for a, o in zip(at, ds)], offs, memo) for ds in offs)
    return memo[k]

# a recursion over 1 to 3 points, some with reads, helpers, Bool results, effects or a mutated list.
def gen_table(r, i):
    f, d = f"t{i}", r.choice([1, 2, 2, 2, 2, 3, 3])
    ks = ["i", "j", "k"][:d]
    up = r.random() < .2                      # ascending towards n instead of down to 0
    lists = r.random() < .6
    end = r.choice(["n", "len(xs)"]) if lists else "n"
    def call(ds, var=""):
        a = []
        for k, o in zip(ks, ds):
            a.append(f"{k} {'+' if up else '-'} {o}" if o else k)
        if var: a[-1] = f"{ks[-1]} {'+' if up else '-'} {var}"
        return f"{f}({', '.join(a)}, n, xs)"
    def off():
        while True:
            o = [r.choice([0, 0, 1, 1, 1, 2]) for _ in ks]
            if any(o): return o
    ncall = r.choice([1, 2, 2, 2, 2, 3])
    offs = [off() for _ in range(ncall)]
    cs = [call(o) for o in offs]
    if d > 1 and r.random() < .25: offs[-1] = [1] + [0] * (d - 1); cs[-1] = call(offs[-1], r.choice([f"(n % 3 + 1)", f"xs[{ks[0]} % len(xs)]" if lists else "n"]))
    rd = r.choice(["xs[i]", "xs[i]", "xs[i % len(xs)]", "xs[i % len(xs)]", f"xs[{ks[-1]} % 3]", "get(xs, i % 4)"]) if lists else "n"
    atom = lambda: r.choice(ks + [rd, "n", str(r.randint(0, 5)), str(r.randint(1, 10**6)), f"h({r.choice(ks)}, n)"])
    e = cs[0]
    for c in cs[1:]:
        k = r.random()
        e = f"({e} {r.choice('+++-*')} {c})" if k < .6 else f"max({e}, {c})" if k < .8 else f"m2({e}, {c} + {atom()})"
    k = r.random()
    if k < .25: e = f"{e} % {r.choice(['1009', '97', 'n', '1000000007'])}"
    elif k < .5: e = f"{e} + {atom()}"
    elif k < .6: e = f"{e} * {atom()}"
    elif k < .68: e = f"{e} + {atom()} / ({r.choice(ks)} - {r.randint(0, 9)})"
    if r.random() < .25: e = f"let z = {atom()}  let y = {e}  y + z % 7"
    bad = r.random()
    if bad < .06: e = f"print({r.choice(ks)})  {e}"
    elif bad < .12 and lists and not up: e = f"let u = push(xs, 1)  {e}"
    elif bad < .18 and lists: e = f"let u = set(xs, 0, {r.choice(ks)})  {e}"
    if r.random() < .3: e = f"if {atom()} % 3 == {r.randint(0, 2)} {{ {r.choice(cs)}{r.choice(['', ' + 1', ' - n'])} }} else {{ {e} }}"
    # far enough from the edge that an offset of 2 cannot step over it, except sometimes past a list's end
    g = [r.choice([f"{k} >= {end}", f"{k} > {end} - 1"]) if up else r.choice([f"{k} <= 0", f"{k} < 1", f"{k} < 2", f"{k} <= 1"]) for k in ks]
    r.shuffle(g)
    base = lambda: r.choice(["1", "0", "n", ks[0], ks[-1], rd, f"{ks[0]} * 3", "2305843009213693951", str(2 ** r.randint(48, 60))])
    if d > 1 and r.random() < .5: head = f"if {' || '.join(g)} {{ {base()} }} else"
    else: head = " ".join(f"if {c} {{ {base()} }} else" for c in g)
    ps = ", ".join(f"{k}: i64" for k in ks)
    if r.random() < .12:
        e = " || ".join(f"{c}" for c in cs)
        return f"fn {f}({ps}, n: i64, xs: List[i64]) -> Bool {{ if {' || '.join(g)} {{ {ks[0]} == {r.randint(0, 2)} && {rd} % 2 == 0 }} else {{ {e} }} }}", d, up, offs
    return f"fn {f}({ps}, n: i64, xs: List[i64]) -> i64 {{ {head} {{ {e} }} }}", d, up, offs

def table_program(seed):
    r = random.Random(seed)
    fns = ["fn h(a: i64, b: i64) -> i64 { a * a - b }", "fn m2(a: i64, b: i64) -> i64 { if a > b { a } else { b } }"]
    calls = []
    for i in range(4):
        s, d, up, offs = gen_table(r, i); fns.append(s)
        memo = {}
        for _ in range(3):
            top = {1: 15, 2: 9, 3: 6}[d]
            n = r.choice([0, 1, 5, top, top, top])
            at = [r.choice([0, 1, 2]) if up else r.choice([0, 2, 5, top, top, top, top + 1]) for _ in range(d)]
            # `far`: the distances to the end. The plain recursion must finish on the interpreter too.
            size = r.choice([3, 4, 8, 16, 16])
            while True:
                far = [max(n, size) + 1 - a for a in at] if up else at
                if tree(far, offs, memo) <= 60000: break
                if up: at = [a + 1 for a in at]
                else: at = [max(a - 1, 0) for a in at]
            calls.append(f"t{i}({', '.join(map(str, at))}, {n}, mk({size}))")
    if seed % 3: calls = [r.choice(calls)]     # a death ends a program
    ps = "  ".join(f"print({c})" for c in calls)
    mk = "fn mk(n: i64) -> List[i64] { let o: List[i64] = list()  for q in 0..n { push(o, (q * 7 + 3) % 5 + 1) }  o }"
    return "\n".join(fns + [mk]) + f"\nfn main() -> i64 {{ {ps}  0 }}\n"

def shade(r, l):
    # a `let` in the loop body that shadows an outer name
    m = re.search(r"((?:for i in|while) [^{]*\{ )([^{}]*)(\})", l)
    if not m: return l
    st = [x for x in m[2].strip().split("  ") if x]
    names = ["a", "a", "n"] + (["m", "m"] if "let m =" in l else [])
    for _ in range(r.choice([1, 1, 2])):
        x = r.choice(names)
        st.insert(r.randint(0, len(st)), f"let {x} = {r.choice(['s', 'i + 2', x + ' + 1', '7', x + ' * 2', x])}")
    if st[-1].startswith("let"): st.append("0")
    return l[:m.start()] + m[1] + "  ".join(st) + " " + m[3] + l[m.end():]

def program(seed):
    r = random.Random(seed)
    fns, calls = [], []
    for i in range(6):
        s = neg(gen_fn(r, i))
        if r.random() < .3: s = shade(r, s)
        fns.append(s)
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

# ── nested loops with an equality test (ADR-0209) ──
KEYS = {"int": lambda r: str(r.randint(-3, 9)), "str": lambda r: '"%s"' % r.choice(["", "a", "b", "cc", "a ", "\u00e9", "7"]),
        "odd": lambda r: r.choice(["1.5", "2.0", "true", "false", "[1]", "[1, 2]", "nil()", str(BIG[0]), "%d" % -BIG[1], '"7"', "7", "R", "G(1)"])}
def gen_join(r, i):
    xk = r.choice(["get(x, 0)", "get(x, 0)", "x.k", "get(x, 1)", "get(x, 2)", "k"])
    yk = r.choice(["get(y, 0)", "get(y, 0)", "y.k", "get(y, 1)", "get(y, 2)"])
    typed = ".k" in xk or ".k" in yk
    if typed: xk, yk = r.choice(["x.k", "x.k", "k"]), r.choice(["y.k", "y.k", "y.v"])
    f0, f1 = ("x.v", "y.v") if typed else ("get(x, 1)", "get(y, 1)")
    byidx = r.random() < .3
    if byidx: xk, yk = [re.sub(r"\b([xy])\b", r"get(\1s, \1i)", k) if not typed else re.sub(r"\b([xy])\b", r"\1s[\1i]", k) for k in (xk, yk)]
    g = f"{xk} == {yk}" if r.random() < .5 else f"{yk} == {xk}"
    g += r.choice(["", "", f" && {f1} > 2", f" && {f0} != {f1}", f" && 12 / {f1} > 1"]) if not byidx else ""
    if byidx: f0, f1 = "xi", "yi"
    m = [r.choice([f"n := n + {f1}", f"n := n * 3 + {f0}", f"out := push(out, [{f0}, {f1}])", f"out := push(out, {f1})", f"print({f1})", f"n := n + 60 / {f1}",
                   "n := n + 1", "n := n + len(out)", f"n := note(n, {f1})", "push(log, n)", f"if {f1} > 4 {{ n := n + 100 }}", f"n := n + get([5, 6, 7, 8], {f1})"]) for _ in range(r.randint(1, 3))]
    if r.random() < .25: m.append(r.choice(["insert(d, int_to_str(n % 5), n)", "push(ys, [3, 1, 2])" if not typed else "print(n)", "set(log, 0, n)", "set(ys, 0, get(ys, 1))", "push(xs, get(xs, 0))", "h(n)", "n := h(n)", "k := n % 7"]))
    els = r.choice(["", "", "", "", " else { 0 }", " else { n := n + 1 }", " else { print(0) }"])
    pre = r.choice(["", "", "", f"let w = {f1}  ", f"let w = {f0}  ", "let w = n + 1  "])
    a = r.choice(["", "", "print(n)  ", "var c := 0  ", f"if n % 3 == 1 {{ n := n + 1 }}  "])
    z = r.choice(["", "", "  print(n)", "  if n > 1000 { n := n % 97 }", "  out := push(out, n)", "  if n > 40 { break }", "  push(log, 1)"])
    ox, oy = ("for xi in 0..len(xs)", "for yi in 0..len(ys)") if byidx else ("for x in xs", "for y in ys")
    ty = ": List[P]" if typed else ""
    return f"fn f{i}(xs{ty}, ys{ty}, k0, d, log, h) {{\n    var n := 0\n    var k := k0\n    var out := list()\n    {ox} {{\n        {a}{oy} {{\n            {pre}if {g} {{\n                " + "\n                ".join(m) + f"\n            }}{els}\n        }}{z}\n    }}\n    [n, out, len(log)]\n}}", typed

def join_program(seed):
    r = random.Random(seed)
    fns, calls = [], []
    tame = seed % 2 == 0
    for i in range(4):
        s, typed = gen_join(r, i)
        fns.append(s)
        for _ in range(3):
            kind = r.choice(["int", "int", "int", "str", "str", "mix"])
            def key(odd):
                if r.random() < odd: return KEYS["odd"](r)
                return KEYS[r.choice(["int", "str"]) if kind == "mix" else kind](r)
            def lst(n, odd):
                def val(): return str(r.randint(1, 6) if tame or r.random() < .97 else r.choice([0, -1, 9]))
                rows = [(f"P({key(odd)}, {val()})" if typed else f"[{key(odd)}, {val()}, {r.randint(0, 5)}]") for _ in range(n)]
                if not tame and rows and r.random() < .15: rows[r.randrange(len(rows))] = r.choice(["7", "[]", '"s"'] if not typed else ["P(1, 2)"])
                return "[" + ", ".join(rows) + "]"
            sizes = [0, 1, 7, 8, 9, 20, 30, 35, 40]
            ox, oy = r.choice([0, 0, .1]), r.choice([0, 0, 0, .04])
            same = "" if r.random() < .9 else "same"
            a, b = lst(r.choice(sizes), ox), lst(r.choice(sizes), oy)
            calls.append(f"{{ let a{': List[P]' if typed else ''} = {a}  let b{': List[P]' if typed else ''} = {'a' if same else b}  show(f{i}(a, b, {key(0)}, dict(), [0], fn(q) => q + 1)) }}")
    if not tame: calls = r.sample(calls, 3)
    return ("struct P { k: Dyn, v: i64 }\nenum E { R, G(i64) }\nfn nil() { dict() }\nfn note(n, v) { print(v)  n + v }\nfn show(v) { print(v)  0 }\n" + "\n".join(neg(f) if False else f for f in fns)
            + "\nfn main() -> i64 {\n" + "\n".join("    " + re.sub(r"(?<=[\[(, ])-(\d+)", r"(0 - \1)", c) for c in calls) + "\n    0\n}\n")

# ── early `return` (ADR-0200) put into every third program: guards, jumps out of operands, exits from loops ──
def early(src, seed):
    r, out = random.Random(~seed), []
    for l in src.split("\n"):
        m = re.match(r"(fn [ft]\d+\(([^)]*)\)( -> i64)? \{)(.*)", l)
        if not m: out.append(l); continue
        ps = ["n", "m"] if MODE == "fuse" else [p.split(":")[0].strip() for p in m[2].split(",") if "List" not in p]
        v, w, k = r.choice(ps), r.choice(ps), r.random()
        c = r.choice([f"{v} == {r.choice([1, 2, 3, 5, 9])}", f"{v} > {r.choice([5, 40, 333])}", f"{v} < 0"])
        pre = f" if {c} {{ return {w} }} " if k < .4 else f" if {c} {{ if {w} > 2 {{ return {w} + 1 }} }} " if k < .6 else \
              f" let q0 = 1 + (if {c} {{ return {w} }} else {{ 2 }})  if q0 == 77 {{ return q0 }} " if k < .75 else ""
        def leave(loop):
            c, e = r.choice(["i == 7", "s > 1000", "i % 11 == 9", "s % 5 == 4", "i > 300"]), r.choice(["s", "i", "s + i", "a"])
            return loop[0] + r.choice([f" if {c} {{ return {e} }} ", f" if {c} {{ if i % 2 == 0 {{ return {e} }} else {{ break }} }} ", f" let e0 = if {c} {{ return {e} }} else {{ i }} "])
        out.append(m[1] + pre + (re.sub(r"(for i in|while) [^{]*\{", leave, m[4]) if r.random() < .6 else m[4]))
    return "\n".join(out)

MEMORY_KB = 4000000   # per process; a program that needs more gives no comparison

# In a session of its own, so that a timeout kills everything the command started.
def run(cmd, env, cwd, seconds=40):
    p = subprocess.Popen(["bash", "-c", f"ulimit -v {MEMORY_KB}; ulimit -s unlimited; ulimit -c 0; exec \"$@\"", "x", *cmd], cwd=cwd,
                         env={**os.environ, **env}, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True, stdin=subprocess.DEVNULL)
    try:
        out, err = p.communicate(timeout=seconds)
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        p.communicate()
        return "timeout", "", ""
    if any(m in out + err for m in ("out of memory", "Cannot allocate memory", "std::bad_alloc", "LLVM ERROR")): return "memory", "", ""
    return p.returncode, out, "\n".join(l for l in err.splitlines() if "warning" not in l and l.strip())

def one(seed):
    src = {"table": table_program, "fuse": pipe_program, "join": join_program}.get(MODE, program)(seed)
    if seed % 3 == 0 and MODE != "join": src = early(src, seed)
    with tempfile.TemporaryDirectory() as d:
        open(d + f"/p{seed}.ax", "w").write(src)
        def variant(tier, v, again=""):   # in a directory of its own: `ax run` builds beside the source
            w = f"{d}/{tier}{v}{again}"
            os.mkdir(w)
            open(w + f"/p{seed}.ax", "w").write(src)
            cmd = AX + ["run", f"p{seed}.ax"] if tier == "native" else [AXC, "interp-run", f"p{seed}.ax"]
            return run(cmd, {"AX_ALGEBRA": v, "AX_STD_DIR": ROOT + "/lib/std", "AX_INTERP": {"interp": "eval"}.get(tier, "prep")}, w, 200 if again else 40)
        # side by side, three at a time: a program that runs into every time limit once held up the whole run
        keys = [(tier, v) for tier in TIERS for v in "01"]
        with cf.ThreadPoolExecutor(3) as ex: res = dict(zip(keys, ex.map(lambda k: variant(*k), keys)))
        # a run that is slow because the machine is busy gets one longer try; a loop without an end fails that too
        for t in TIERS:
            if res[t, "1"][0] == "timeout" and res[t, "0"][0] != "timeout": res[t, "1"] = variant(t, "1", "again")
        n = run(AX + ["algebra", f"p{seed}.ax"], {}, d)[1].count({"table": "`t", "fuse": "one loop, no list", "join": "nested loops with"}.get(MODE, "`f"))
        # without the pass a long loop may not end in time: then only native can say what is right.
        # A run that hit the memory limit (a stack that cannot grow is a SIGSEGV) says nothing.
        void = lambda x: x[0] in ("timeout", "memory", -11, 139)
        ref = {t: res[t, "0"] if not void(res[t, "0"]) else res["native", "0"] for t in TIERS}
        # A tier that times out with the pass off and with it on was too slow to answer: no comparison.
        # A time-out only with the pass on is still a finding.
        mute = lambda t: res[t, "1"][0] == "memory" or res[t, "0"][0] == res[t, "1"][0] == "timeout"
        bad = [t for t in ref if not void(ref[t]) and not mute(t) and ref[t] != res[t, "1"]]
        # the two evaluators must agree with each other too, and prep.ax may not refuse the program
        if any("prep: not covered" in res["prep", v][1] or not void(res["interp", v]) and res["prep", v][0] != "memory" and res["interp", v] != res["prep", v] for v in "01"):
            bad = sorted({*bad, "prep"})
        none = any(void(ref[t]) or mute(t) for t in ref)
        return seed, src, res, bad, n, none, "error: " in res["native", "0"][1] + res["native", "0"][2]

TIERS = ("native", "interp", "prep")
MODE = sys.argv[4] if len(sys.argv) > 4 else "loops"

if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 60, min(a[2] or 6, 16)
    bad = found = deaths = 0; odd = 0
    with cf.ThreadPoolExecutor(jobs) as ex:
        for s, src, res, b, n, v, d in ex.map(one, range(seed, seed + count)):
            found += n; deaths += d
            if v or "error[AX" in res["native", "0"][1] + res["native", "0"][2]: odd += 1
            if b:
                bad += 1
                if bad <= 3:
                    print(f"RED seed {s} {b}\n{src}")
                    for k, v in res.items(): print(k, v[0], v[1][-300:].replace("\n", " "), v[2][-300:])
    print(f"{count} programs, {found} rewrites, {deaths} deaths, {odd} without a comparison, {bad} RED")
    sys.exit(bad > 0)
