#!/usr/bin/env python3
"""Fuzz of handlers that resume more than once (ADR-0252). Such a handler runs its body again for each `resume`, side effects
included. Random programs print, change a list made outside the block, abort and perform operations of outer handlers in
bodies that run again. The reference evaluator says what they print and in what order; the prepared evaluator and the native
program, with and without the collector, must print the same. The programs come from ax-split-fuzz.py, with these changes: `a` and
`c` may be resumed any number of times, also in a loop; `fail` can also be an operation of a handler.

usage: ax-replay-fuzz.py [seed] [programs] [jobs]"""
import concurrent.futures as cf, importlib.util, os, random, sys, tempfile
spec = importlib.util.spec_from_file_location("split", os.path.dirname(os.path.abspath(__file__)) + "/ax-split-fuzz.py")
S = importlib.util.module_from_spec(spec); spec.loader.exec_module(S)
MANY = "ac"                                                # operations declared `gr[*]`
base = S.ax

def ax(e):
    if e[0] == "note": return f"note(log, {ax(e[1])})"
    if e[0] == "call": return f"{e[1]}(log, {ax(e[2])})"
    if e[0] == "each": return f"{{ var t := {ax(e[3])}  for {e[1]} in 0..{e[2]} {{ t := (t * 3 + {ax(e[4])}) % 9973 }}  t }}"
    if e[0] == "rescue": return f"(with {e[1]} {{ {ax(e[2])} }})"
    return base(e)
S.ax = ax                                                  # the printers call each other through the module

class Gen(S.Gen):
    many = False
    def ex(s, d, vs, ops, fns=()):
        if s.log and d > 0 and s.r.random() < .12: return ("note", s.ex(d-1, vs, ops, fns))
        return super().ex(d, vs, ops, fns)
    def cl(s, d, vs, ops):
        r = s.r
        if s.many and d > 0:
            k = r.random()
            if k < .35: return ("bin", r.choice("+-*"), s.cl(d-1, vs, ops), s.cl(d-1, vs, ops))
            if k < .45: x = r.choice(S.NAMES); return ("let", x, s.cl(d-1, vs, ops), s.cl(d-1, vs + [x], ops))
            if k < .55: return ("each", "i", r.randint(0, 3), s.ex(1, vs, ops), s.cl(d-2, vs + ["i"], ops))
        return super().cl(d, vs, ops)
    def body(s, d, vs, ops, fns):
        if d > 0 and s.r.random() < .15: return ("rescue", s.r.choice(["R1", "R2"]), s.body(d-1, vs, sorted(set(ops) | {"fail"}), fns))
        return super().body(d, vs, ops, fns)
    def program(s):
        r = s.r; s.needs = {}; hs = {}; s.log = False
        for h, e in S.HS.items():
            may = {"E": ["c", "o", "fail"], "F": ["o", "fail"], "Out": []}[e]
            ops = [o for o in may if r.random() < .3]; s.needs[h] = set(ops); hs[h] = {}
            for o in S.OPS:
                if S.EFF[o] != e: continue
                ps = ["x", "y"][:S.OPS[o]]; s.many = o in MANY and r.random() < .7
                hs[h][o] = (ps, ("resume", s.ex(1, ps, ops)) if r.random() < .25 else s.cl(2, ps, ops))
        s.many = False; s.log = True; fns = {}
        for i in range(2): fns[f"f{i}"] = sorted(r.sample(sorted(S.OPS) + ["fail"], r.randint(1, 3)))
        defs = {f: s.ex(3, ["x"], fns[f], [g for g in fns if g < f and set(fns[g]) <= set(fns[f])]) for f in fns}
        return hs, fns, defs, [s.body(r.randint(1, 3), [], [], fns) for _ in range(6)], [("v", "x"), ("n", r.randint(0, 9))]

def source(p):
    hs, fns, defs, mains, rs = p
    out = ["effect E { gr[*] a(x: i64) -> i64  b(x: i64, y: i64) -> i64 }", "effect F { gr[*] c(x: i64) -> i64 }", "effect Out { o(x: i64) -> i64 }", "effect Fail { fail(x: i64) -> Never }",
           "enum PQ { P(i64, i64), Q }", "fn pick(n: i64) -> PQ { if n % 2 == 0 { P(n + 1, n) } else { Q } }", "fn say(n: i64) -> i64 { print(n)  n }",
           "fn note(l: List[i64], n: i64) -> i64 { push(l, n)  n + len(l) }"]
    out += [f"fn g{o}(k: Dyn, x: i64) -> i64 performs {o} {{ (k.{o}(x) * 3 + {o}(x + 1)) % 9973 }}" for o in "aco"]
    for i, b in enumerate(rs): out.append(f"handler R{i+1} for Fail {{ fail(x) => {ax(b)} }}")
    for h, cs in hs.items():
        out.append(f"handler {h} for {S.HS[h]} {{ " + ", ".join(f"{o}({', '.join(ps)}) => {ax(b)}" for o, (ps, b) in cs.items()) + " }")
    for f, b in defs.items(): out.append(f"fn {f}(log: List[i64], x: i64) -> i64 performs {', '.join(fns[f])} {{ {ax(b)} }}")
    for i, b in enumerate(mains): out.append(f"fn main{i}() -> i64 {{ let log: List[i64] = list()  let r = {ax(b)}  print(log)  r }}")
    return "\n".join(out) + "\nfn main() -> i64 { " + "  ".join(f'print("= ${{main{i}()}}")' for i in range(len(mains))) + "  0 }\n"

def one(seed):
    env = {"AX_STD_DIR": S.ROOT + "/lib/std"}
    with tempfile.TemporaryDirectory() as d:
        for t in range(20):                                # a program that runs very long says nothing new
            src = source(Gen(random.Random(seed * 1000 + t)).program())
            open(d + "/p.ax", "w").write(src)
            want = S.run(["timeout", "5", S.AXC, "interp-run", "p.ax"], {**env, "AX_INTERP": "eval"}, d)
            if want[0] == 0 and want[1].count("\n") < 20000: break
            if want[0] not in (0, 124): return seed, src, want, {"eval": want}
        else: return seed, src, want, {}
        res = {"prep": S.run([S.AXC, "interp-run", "p.ax"], {**env, "AX_INTERP": "prep"}, d)}
        for t, g in (("native", "0"),) + ((("gc", "1"),) if not os.environ.get("AX_DROPS") else ()) + ((("llvm", "0"),) if seed % 4 == 0 else ()):
            b = S.run([S.ROOT + "/scripts/ax", "build", "--native-only"] + ["--backend=llvm"] * (t == "llvm") + ["p.ax"], {**env, "AX_GC": g}, d)
            res[t] = S.run(["./p"], {"AX_GC_STRESS": "2000"} if g == "1" else {}, d) if b[0] == 0 else ("nobuild", b[1])
    return seed, src, want, res

if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 60, min(a[2] or 6, 8)
    bad = lines = fall = skip = 0; why = {}
    with cf.ThreadPoolExecutor(jobs) as pool:
        for s, src, want, res in pool.map(one, range(seed, seed + count)):
            lines += want[1].count("\n"); skip += not res
            nb = [o for c, o in res.values() if c == "nobuild"]
            if nb: fall += 1; w = nb[0].split("fallback: ")[-1][:400]; why.setdefault(w, []).append(s)
            red = [t for t, (c, o) in res.items() if c != "nobuild" and ((c, o) != want or c != 0)]
            if red:
                bad += 1
                if bad <= 2:
                    print(f"RED seed {s} {red}\n{src}--- want\n{want[1][-600:]}")
                    for t in red: print(f"--- {t} {res[t][0]}\n{res[t][1][-600:]}")
    for w, n in sorted(why.items(), key=lambda x: -len(x[1]))[:6]: print(f"not native ({len(n)}, seed {n[0]}): {w}")
    print(f"{count} programs, {lines} lines of output, {fall} not native, {skip} too long, {bad} RED")
    if fall * 4 > count: print("FAIL: native refused more than a quarter of the programs")
    sys.exit(bad > 0 or fall * 4 > count)
