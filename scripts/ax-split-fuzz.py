#!/usr/bin/env python3
"""Fuzz of one-shot handlers (ADR-0208). Random programs whose clauses work on after `resume`, drop, abort,
print and perform outer operations run natively and on both evaluators, and are compared with a model in
this file that suspends the body for real (a Python generator per computation): no replay, no splitting.
Blocks have a `defer` (ADR-0267), which also runs when an abort or a clause that does not resume leaves them.
Some handlers are named (`with k = H`) and also performed on by name, past inner handlers of the same effect.
Some of the programs assign outer variables in `with` and `try` blocks, also in loops and with `return` (ADR-0210).

usage: ax-split-fuzz.py [seed] [programs] [jobs]"""
import concurrent.futures as cf, os, random, signal, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AXC = ROOT + "/compiler/target/native/axc"
sys.setrecursionlimit(20000)

# ── programs: tuples (kind, ..) ─────────────────────────────────────────────────────────────────────
OPS = {"a": 1, "b": 2, "c": 1, "o": 1}                 # operation -> parameters
EFF = {"a": "E", "b": "E", "c": "F", "o": "Out"}
HS = {"H1": "E", "H2": "E", "H3": "E", "G1": "F", "G2": "F", "O1": "Out", "O2": "Out"}
NAMES = ["x", "y", "z", "u"]

class Gen:
    defers = True
    def __init__(s, r): s.r = r; s.caps = []; s.n = 0        # caps = [name, effect] of the named handlers around
    def atom(s, vs): return ("v", s.r.choice(vs)) if vs and s.r.random() < .7 else ("n", s.r.randint(0, 9))
    def fixed(s, vs): return s.atom([v for v in vs if v[0] != "s"])      # no variable that can be assigned
    # an expression without `resume`; `ops` = operations it may perform, `fns` = helpers it may call
    def ex(s, d, vs, ops, fns=()):
        r = s.r; k = r.random()
        if d <= 0 or k < .15: return s.atom(vs)
        if s.defers and r.random() < .1: return ("defer", s.fixed(vs), s.ex(d-1, vs, ops, fns))
        if k < .35: return ("bin", r.choice("+-*"), s.ex(d-1, vs, ops, fns), s.ex(d-1, vs, ops, fns))
        if k < .50:
            x = r.choice(NAMES); return ("let", x, s.ex(d-1, vs, ops, fns), s.ex(d-1, vs + [x], ops, fns))
        if k < .60: return ("if", s.test(d-1, vs, ops, fns), s.ex(d-1, vs, ops, fns), s.ex(d-1, vs, ops, fns))
        if k < .68: return ("print", s.ex(d-1, vs, ops, fns))
        if k < .74: return ("match", s.ex(d-1, vs, ops, fns), r.choice(NAMES), s.ex(d-1, vs, ops, fns), s.ex(d-1, vs, ops, fns))
        if k < .78 and "fail" in ops: return ("fail", s.ex(d-1, vs, ops, fns))
        if fns and k < .83: return ("call", r.choice(fns), s.ex(d-1, vs, ops, fns))
        if s.caps and r.random() < .5:
            c, e = r.choice(s.caps); mine = [o for o in OPS if EFF[o] == e]; o = r.choice(mine)
            if o != "b" and o in ops and r.random() < .3: return ("capcall", o, c, s.ex(d-1, vs, ops, fns))
            return ("dop", c, o, [s.ex(d-1, vs, ops, fns) for _ in range(OPS[o])])
        real = [o for o in ops if o != "fail"]
        if real:
            o = r.choice(real); return ("op", o, [s.ex(d-1, vs, ops, fns) for _ in range(OPS[o])])
        return s.atom(vs)
    def test(s, d, vs, ops, fns=()): return (s.r.choice(["<", ">", "=="]), s.ex(d, vs, ops, fns), s.ex(d, vs, ops, fns))
    # a clause: at most one `resume` on a path
    def cl(s, d, vs, ops):
        r = s.r; k = r.random()
        if d <= 0 or k < .12: return ("resume", s.ex(1, vs, ops))
        if k < .20: return s.ex(d, vs, ops)                                                        # drops
        if k < .32: return ("bin", r.choice("+-*"), s.cl(d-1, vs, ops), s.ex(1, vs, ops))
        if k < .44: return ("bin", r.choice("+-*"), s.ex(1, vs, ops), s.cl(d-1, vs, ops))
        if k < .62: x = r.choice(NAMES); return ("let", x, s.cl(d-1, vs, ops), s.ex(d, vs + [x], ops))
        if k < .76: x = r.choice(NAMES); return ("let", x, s.ex(d-1, vs, ops), s.cl(d-1, vs + [x], ops))
        if k < .86: return ("if", s.test(1, vs, ops), s.cl(d-1, vs, ops), s.cl(d-1, vs, ops))
        if k < .90: return ("if", ("<", s.cl(d-1, vs, ops), s.ex(1, vs, ops)), s.ex(1, vs, ops), s.ex(1, vs, ops))
        if k < .94: x = r.choice(NAMES); return ("match", s.ex(1, vs, ops), x, s.cl(d-1, vs, ops), s.cl(d-1, vs, ops))
        if k < .97: return ("match", s.cl(d-1, vs, ops), r.choice(NAMES), s.ex(1, vs, ops), s.ex(1, vs, ops))
        return ("print", s.cl(d-1, vs, ops))
    # a body: installs handlers and trys around expressions; `ops` = what is handled here
    def body(s, d, vs, ops, fns):
        r = s.r; k = r.random()
        if d > 0 and s.defers and r.random() < .15: return ("defer", s.fixed(vs), s.body(d-1, vs, ops, fns))
        if d <= 0: return s.ex(3, vs, ops, [f for f in fns if set(fns[f]) <= set(ops)])
        if k < .60:
            hs = [h for h in HS if s.need(h) <= set(ops)]
            h = r.choice(hs); mine = [o for o in OPS if EFF[o] == HS[h]]
            c = s.cap(h); w = ("with", h, s.body(d-1, vs, sorted(set(ops) | set(mine)), fns), c); s.uncap(c)
        elif k < .75: w = ("try", s.body(d-1, vs, sorted(set(ops) | {"fail"}), fns), r.choice(NAMES), s.ex(2, vs + ["x"], ops))
        else: return ("let", (x := r.choice(NAMES)), s.body(d-1, vs, ops, fns), s.body(d-1, vs + [x], ops, fns))
        return w if w[0] != "try" else ("try", w[1], "x", w[3])
    def need(s, h): return s.needs[h]
    def cap(s, h):
        if s.r.random() < .65: return ""
        c = s.new("k"); s.caps.append((c, HS[h])); return c
    def uncap(s, c):
        if c: s.caps.pop()
    def program(s):
        r = s.r; s.needs = {}; hs = {}
        for h, e in HS.items():
            may = {"E": ["c", "o", "fail"], "F": ["o", "fail"], "Out": []}[e]
            ops = [o for o in may if r.random() < .5]; s.needs[h] = set(ops)
            hs[h] = {o: (["x", "y"][:OPS[o]], s.cl(3, ["x", "y"][:OPS[o]], ops)) for o in OPS if EFF[o] == e}
        fns = {}
        for i in range(2):
            ops = r.sample(sorted(OPS) + ["fail"], r.randint(1, 3)); fns[f"f{i}"] = sorted(ops)
        defs = {f: s.ex(4, ["x"], fns[f], [g for g in fns if g < f and set(fns[g]) <= set(fns[f])]) for f in fns}
        return hs, fns, defs, [s.body(r.randint(1, 4), [], [], fns) for _ in range(6)] + [s.block(fns) for _ in range(4)]
    # statements that assign the variables `as_`; every name is new, so nothing shadows
    def new(s, p): s.n += 1; return f"{p}{s.n}"
    def block(s, fns):
        s.cross = s.r.random() < .1; as_ = [s.new("s") for _ in range(s.r.randint(1, 3))]
        return ("block", as_, [s.r.randint(0, 9) for _ in as_], *s.stmts(3, as_, as_, [], fns, False, True), as_)
    def stmts(s, d, as_, vs, ops, fns, loop, ret):          # loop, ret: may the statements leave the loop, the function?
        r = s.r; out = []; vs = list(vs); can = [f for f in fns if set(fns[f]) <= set(ops)]
        for _ in range(r.randint(1, 3)):
            k = r.random(); hs = [h for h in HS if s.needs[h] <= set(ops)]
            if d > 0 and r.random() < .12: out.append(("defers", s.fixed(vs), s.stmts(d-1, as_, vs, ops, fns, loop, ret)[0]))
            elif d <= 0 or k < .3: out.append(("set", r.choice(as_), s.ex(2, vs, ops, can)))
            elif k < .42: out.append(("ifs", s.test(1, vs, ops), s.stmts(d-1, as_, vs, ops, fns, loop, ret)[0], s.stmts(d-1, as_, vs, ops, fns, loop, ret)[0]))
            elif k < .72:
                h = r.choice(hs); y = s.new("y"); mine = [o for o in OPS if EFF[o] == HS[h]]
                c = s.cap(h); out.append(("withs", y, h, *s.stmts(d-1, as_, vs, sorted(set(ops) | set(mine)), fns, loop and s.cross, ret and s.cross), c)); s.uncap(c); vs.append(y)
            elif k < .82:
                y = s.new("y"); out.append(("trys", y, *s.stmts(d-1, as_, vs, sorted(set(ops) | {"fail"}), fns, loop, ret), s.ex(1, vs + ["e"], ops))); vs.append(y)
            elif k < .92: i = s.new("i"); out.append(("loop", i, r.randint(1, 4), s.stmts(d-1, as_, vs + [i], ops, fns, True, ret)[0]))
            elif loop: out.append(("jump", s.test(1, vs, ops), r.choice(["break", "continue"])))
            elif ret: out.append(("ret", s.test(1, vs, ops), s.ex(1, vs, ops)))
        return out or [("set", as_[0], ("n", 1))], s.ex(2, vs, ops, can)

# ── as Artex ────────────────────────────────────────────────────────────────────────────────────────
def ax(e):
    k = e[0]
    if k == "v": return e[1]
    if k == "n": return str(e[1])
    if k == "bin": return f"(({ax(e[2])} {e[1]} {ax(e[3])}) % 9973)"
    if k == "let": b = ax(e[3]); return f"{{ let {e[1]} = {ax(e[2])}  {'0 + ' * (b[0] == '(')}{b} }}"      # `v  (..)` would be a call
    if k == "if": return f"(if {ax(e[1][1])} {e[1][0]} {ax(e[1][2])} {{ {ax(e[2])} }} else {{ {ax(e[3])} }})"
    if k == "print": return f"say({ax(e[1])})"
    if k == "defer": return f"{{ defer print({ax(e[1])})  0 + {ax(e[2])} }}"
    if k == "match": return f"(match pick({ax(e[1])}) {{ P({e[2]}, _) => {ax(e[3])}, Q => {ax(e[4])} }})"
    if k == "fail": return f"fail({ax(e[1])})"
    if k == "call": return f"{e[1]}({ax(e[2])})"
    if k == "op": return f"{e[1]}({', '.join(map(ax, e[2]))})"
    if k == "dop": return f"{e[1]}.{e[2]}({', '.join(map(ax, e[3]))})"
    if k == "capcall": return f"g{e[1]}({e[2]}, {ax(e[3])})"
    if k == "resume": return f"resume({ax(e[1])})"
    if k == "with": return f"(with {e[3] and e[3] + ' = '}{e[1]} {{ {ax(e[2])} }})"
    if k == "try": return f"(try {{ {ax(e[1])} }} handle Fail({e[2]}) => {ax(e[3])})"
def axs(l): return "\n".join(map(ax1, l))
def axb(l): return axs(l) + (f"\nsay({l[-1][1]})" if l[-1][0] in ("withs", "trys") else "")      # a block cannot end with a `let`
def ax1(e):
    k = e[0]
    if k == "set": return f"{e[1]} := {ax(e[2])}"
    if k == "ifs": return f"if {ax(e[1][1])} {e[1][0]} {ax(e[1][2])} {{\n{axb(e[2])}\n}} else {{\n{axb(e[3])}\n}}"
    if k == "withs": return f"let {e[1]} = with {e[5] and e[5] + ' = '}{e[2]} {{\n{axs(e[3])}\n0 + {ax(e[4])} }}"
    if k == "trys": return f"let {e[1]} = try {{\n{axs(e[2])}\n0 + {ax(e[3])} }} handle Fail(e) => {ax(e[4])}"
    if k == "loop": return f"for {e[1]} in 0..{e[2]} {{\n{axb(e[3])}\n}}"
    if k == "defers": return f"{{\ndefer print({ax(e[1])})\n{axb(e[2])}\n}}"
    if k == "jump": return f"if {ax(e[1][1])} {e[1][0]} {ax(e[1][2])} {{ {e[2]} }}"
    if k == "ret": return f"if {ax(e[1][1])} {e[1][0]} {ax(e[1][2])} {{ return {ax(e[2])} }}"
def main_(e):
    if e[0] != "block": return ax(e)
    return "\n".join(f"var {x} := {n}" for x, n in zip(e[1], e[2])) + f"\n{axs(e[3])}\nprint(\"{' '.join('${%s}' % x for x in e[5])}\")\n0 + {ax(e[4])}\n"
def source(p):
    hs, fns, defs, mains = p
    out = ["effect E { a(x: i64) -> i64  b(x: i64, y: i64) -> i64 }", "effect F { c(x: i64) -> i64 }", "effect Out { o(x: i64) -> i64 }", "effect Fail { fail(x: i64) -> Never }",
           "enum PQ { P(i64, i64), Q }", "fn pick(n: i64) -> PQ { if n % 2 == 0 { P(n + 1, n) } else { Q } }", "fn say(n: i64) -> i64 { print(n)  n }"]
    out += [f"fn g{o}(k: Dyn, x: i64) -> i64 performs {o} {{ (k.{o}(x) * 3 + {o}(x + 1)) % 9973 }}" for o in "aco"]
    for h, cs in hs.items():
        out.append(f"handler {h} for {HS[h]} {{ " + ", ".join(f"{o}({', '.join(ps)}) => {ax(b)}" for o, (ps, b) in cs.items()) + " }")
    for f, b in defs.items(): out.append(f"fn {f}(x: i64) -> i64 performs {', '.join(fns[f])} {{ {ax(b)} }}")
    for i, b in enumerate(mains): out.append(f"fn main{i}() -> i64 {{ {main_(b)} }}")
    return "\n".join(out) + "\nfn main() -> i64 { " + "  ".join(f'print("= ${{main{i}()}}")' for i in range(len(mains))) + "  0 }\n"

# ── the model ───────────────────────────────────────────────────────────────────────────────────────
class Fail(Exception): pass
class Long(Exception): pass
class Jump(Exception): pass                              # (kind, environment or value)
def mod(n): return n - 9973 * int(n / 9973) if abs(n) < 2**50 else (abs(n) % 9973) * (1 if n > 0 else -1)
class Model:
    def __init__(s, p): s.hs, s.fns, s.defs, s.mains = p; s.out = []; s.steps = 0
    def ev(s, e, env):                                  # yields (op, args) and ("resume", v)
        s.steps += 1
        if s.steps > 60000: raise Long()
        k = e[0]
        if k == "v": return env[e[1]]
        if k == "n": return e[1]
        if k == "bin":
            a = yield from s.ev(e[2], env); b = yield from s.ev(e[3], env)
            return mod(a + b if e[1] == "+" else a - b if e[1] == "-" else a * b)
        if k == "defer":                                    # also when the generator is closed: the block is left for good
            try: return (yield from s.ev(e[2], env))
            finally: s.out.append(str(env[e[1][1]] if e[1][0] == "v" else e[1][1]))
        if k == "let": v = yield from s.ev(e[2], env); return (yield from s.ev(e[3], {**env, e[1]: v}))
        if k == "if":
            a = yield from s.ev(e[1][1], env); b = yield from s.ev(e[1][2], env)
            t = a < b if e[1][0] == "<" else a > b if e[1][0] == ">" else a == b
            return (yield from s.ev(e[2] if t else e[3], env))
        if k == "print": v = yield from s.ev(e[1], env); s.out.append(str(v)); return v
        if k == "match":
            v = yield from s.ev(e[1], env)
            return (yield from (s.ev(e[3], {**env, e[2]: v + 1}) if v % 2 == 0 else s.ev(e[4], env)))
        if k == "fail": v = yield from s.ev(e[1], env); return (yield ("fail", [v]))
        if k == "call": v = yield from s.ev(e[2], env); return (yield from s.ev(s.defs[e[1]], {"x": v}))
        if k == "op":
            l = []
            for a in e[2]: l.append((yield from s.ev(a, env)))
            return (yield (e[1], l))
        if k == "dop":
            l = []
            for a in e[3]: l.append((yield from s.ev(a, env)))
            return (yield (e[2], l, env[e[1]]))
        if k == "capcall":
            x = yield from s.ev(e[3], env); v = yield (e[1], [x], env[e[2]]); w = yield (e[1], [x + 1]); return mod(v * 3 + w)
        if k == "resume": v = yield from s.ev(e[1], env); return (yield ("resume", v))
        if k == "with": i = object(); return (yield from s.handle(s.hs[e[1]], s.ev(e[2], {**env, e[3]: i}), None, i))
        if k == "try":
            g = s.ev(e[1], env); v = None
            while True:
                try: m = g.send(v)
                except StopIteration as d: return d.value
                if m[0] == "fail": g.close(); return (yield from s.ev(e[3], {**env, e[2]: m[1][0]}))
                try: v = yield m
                except GeneratorExit: g.close(); raise
    # statements: functional environments, so a block that is left early leaves no assignment behind
    def test(s, t, env):
        a = yield from s.ev(t[1], env); b = yield from s.ev(t[2], env)
        return a < b if t[0] == "<" else a > b if t[0] == ">" else a == b
    def ex(s, l, env):
        for e in l:
            k = e[0]; s.steps += 1
            if s.steps > 60000: raise Long()
            if k == "set": v = yield from s.ev(e[2], env); env = {**env, e[1]: v}
            elif k == "ifs":
                t = yield from s.test(e[1], env); env = s.keep(env, (yield from s.blk(e[2] if t else e[3], env)))
            elif k in ("withs", "trys"):
                done = []; b, f = e[3:5] if k == "withs" else e[2:4]
                def g(env=env):
                    en = yield from s.ex(b, env); v = yield from s.ev(f, en); done.append(en); return v
                i = object()
                if k == "withs": v = yield from s.handle(s.hs[e[2]], g({**env, e[5]: i}), None, i)
                else:
                    c = g(); w = None
                    while True:
                        try: m = c.send(w)
                        except StopIteration as d: v = d.value; break
                        if m[0] == "fail": c.close(); v = yield from s.ev(e[4], {**env, "e": m[1][0]}); break
                        try: w = yield m
                        except GeneratorExit: c.close(); raise
                if done: env = s.keep(env, done[0])
                env = {**env, e[1]: v}
            elif k == "loop":
                for i in range(e[2]):
                    try: env = s.keep(env, (yield from s.blk(e[3], {**env, e[1]: i})))
                    except Jump as j:
                        if j.args[0] == "ret": raise
                        env = s.keep(env, j.args[1])
                        if j.args[0] == "break": break
            elif k == "defers":
                try: env = s.keep(env, (yield from s.blk(e[2], env)))
                finally: s.out.append(str(env[e[1][1]] if e[1][0] == "v" else e[1][1]))
            elif k == "jump":
                if (yield from s.test(e[1], env)): raise Jump(e[2], env)
            elif k == "ret":
                if (yield from s.test(e[1], env)): raise Jump("ret", (yield from s.ev(e[2], env)))
        return env
    def blk(s, l, env):
        env = yield from s.ex(l, env)
        if l[-1][0] in ("withs", "trys"): s.out.append(str(env[l[-1][1]]))
        return env
    def keep(s, env, new): return {x: new[x] for x in env}
    def top(s, e):
        if e[0] != "block": return (yield from s.ev(e, {}))
        try: env = yield from s.ex(e[3], dict(zip(e[1], e[2])))
        except Jump as j: return j.args[1]
        s.out.append(" ".join(str(env[x]) for x in e[5])); return (yield from s.ev(e[4], env))
    def handle(s, h, g, v, i):                          # run the suspended `g` on from value `v`, under h; i = this instance
        while True:
            try: m = g.send(v)
            except StopIteration as d: return d.value
            if m[0] not in h or len(m) > 2 and m[2] is not i:
                try: v = yield m
                except GeneratorExit: g.close(); raise
                continue
            ps, b = h[m[0]]; c = s.ev(b, dict(zip(ps, m[1]))); w = None
            while True:
                try: n = c.send(w)
                except StopIteration as d: g.close(); return d.value        # a clause that did not resume: the block is left after it
                try: w = (yield from s.handle(h, g, n[1], i)) if n[0] == "resume" else (yield n)
                except GeneratorExit: c.close(); g.close(); raise
    def run(s):
        for b in s.mains:
            g = s.top(b)
            try: g.send(None)
            except StopIteration as d: s.out.append(f"= {d.value}")
            else: raise AssertionError("unhandled operation")
        return "\n".join(s.out) + "\n"

def run(cmd, env, cwd):
    p = subprocess.Popen(["bash", "-c", 'ulimit -v 6000000; ulimit -c 0; exec "$@"', "x", *cmd], cwd=cwd, env={**os.environ, **env}, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, text=True, start_new_session=True, stdin=subprocess.DEVNULL)
    try: out, _ = p.communicate(timeout=60)
    except subprocess.TimeoutExpired: os.killpg(p.pid, signal.SIGKILL); p.communicate(); return "timeout", ""
    return p.returncode, out
def one(seed):
    for t in range(50):
        p = Gen(random.Random(seed * 1000 + t)).program(); m = Model(p)
        try: want = m.run(); break
        except (Long, RecursionError): continue
    src = source(p); res = {}
    with tempfile.TemporaryDirectory() as d:
        open(d + "/p.ax", "w").write(src)
        env = {"AX_STD_DIR": ROOT + "/lib/std"}
        for t in ("eval", "prep"): res[t] = run([AXC, "interp-run", "p.ax"], {**env, "AX_INTERP": t}, d)
        for t, g in (("native", "0"),) + ((("gc", "1"),) if not os.environ.get("AX_DROPS") else ()):
            b = run([ROOT + "/scripts/ax", "build", "--native-only", "p.ax"], {**env, "AX_GC": g}, d)
            res[t] = run(["./p"], {"AX_GC_STRESS": "2000"} if g == "1" else {}, d) if b[0] == 0 else ("nobuild", b[1])
    return seed, src, want, res
if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 60, min(a[2] or 6, 8)
    bad = lines = fall = left = 0; why = {}
    with cf.ThreadPoolExecutor(jobs) as ex:
        for s, src, want, res in ex.map(one, range(seed, seed + count)):
            lines += want.count("\n")
            red = [t for t, (c, o) in res.items() if c != "nobuild" and (c, o) != (0, want)]
            nb = [o for c, o in res.values() if c == "nobuild"]
            if nb and "$lx$" in nb[0]: left += 1          # `break` or `return` out of a `with`: not native (ADR-0200)
            elif nb: fall += 1; w = nb[0].split("handler")[-1][:300]; why[w] = why.get(w, 0) + 1
            if red:
                bad += 1
                if bad <= 2:
                    print(f"RED seed {s} {red}\n{src}--- want\n{want[-600:]}")
                    for t in red: print(f"--- {t} {res[t][0]}\n{res[t][1][-600:]}")
    for w, n in sorted(why.items(), key=lambda x: -x[1])[:4]: print(f"not native ({n}): {w}")
    print(f"{count} programs, {lines} lines of output, {fall} not native, {left} more that jump out of a `with`, {bad} RED")
    if fall * 4 > count: print("FAIL: native refused more than a quarter of the programs")
    sys.exit(bad > 0 or fall * 4 > count)      # a `try` in a loop under a `with` is not native yet
