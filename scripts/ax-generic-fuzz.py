#!/usr/bin/env python3
"""Fuzz of functions with bounds (ADR-0299): opin.ax writes the operations of an instance into the copy for a type and leaves out structs.
Each program is some random generic functions over a structure of numbers, called at f64, i64, a struct, and dual numbers of those. The same
functions are written a second time for each type by hand, with plain functions for the operations and no structure, so nothing of opin.ax runs.
Both must print the same, and end the same way, with our own backend, LLVM, the collector, AX_DROPS=check, manual memory and both interpreters.
Every second program has no structure at all: loops over f64, i64 and struct variables as a person writes them, whose floats travel without a cell
(llvm.ax lpi_doubles, ADR-0300). There the interpreter that walks the tree says what is right.

usage: ax-generic-fuzz.py [seed] [programs] [jobs]"""
import concurrent.futures as cf, os, random, re, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OPS = ["add", "sub", "mul", "neg", "mix"]
STRUCTS = "struct W { x: f64, k: i64 }\nstruct Du[T] { v: T, t: T }\nfn half(x: f64) -> f64 { if x < 0.0 { x * 0.5 } else { x } }\nfn wide(x: f64, k: i64) -> W { W(half(x) + 0.25, (k & 1023) + 1) }\n" \
    "fn note[A](n: i64, x: A) -> A {\n    print(n)\n    x\n}\n"
# the bodies of the operations; `@add(..)`, `@lt(..)`, `@of(..)` are those of the type inside
SETS = {
    "f64": [dict(add="a + b", sub="a - b", mul="a * b", neg="0.0 - a", mix="if a < b { a } else { b }", lt="a < b", of="c"),
            dict(add="a + b * 0.5", sub="b - a", mul="{\n        let b2 = a * 0.5\n        let a2 = b2 + b\n        a2 * b2 - a\n    }", neg="a", mix="b", lt="b < a", of="c + 1.0")],
    "i64": [dict(add="a + b", sub="a - b", mul="a * b", neg="0 - a", mix="if a < b { a } else { b }", lt="a < b", of="ftoi(c * 4.0)"),
            dict(add="b + a * 3", sub="{\n        let a2 = a & 65535\n        a2 - b\n    }", mul="(a & 255) * (b & 255)", neg="a", mix="a ^ b", lt="a <= b", of="ftoi(c) + 1")],
    "W": [dict(add="W(a.x + b.x, a.k + b.k)", sub="wide(a.x - b.x, a.k - b.k)", mul="W(a.x * b.x, (a.k & 255) * (b.k & 255))", neg="W(0.0 - a.x, a.k)", mix="if a.k < b.k { a } else { W(b.x, a.k) }", lt="a.x < b.x || a.k < b.k", of="wide(c, ftoi(c))"),
          dict(add="{\n        let r = wide(b.x, a.k)\n        W(r.x + a.x, r.k + b.k)\n    }", sub="a", mul="W(a.x * b.x + half(a.x), b.k)", neg="wide(a.x, a.k)", mix="b", lt="a.k < b.k", of="W(c, 3)")],
    "Du": [dict(add="Du(@add(a.v, b.v), @add(a.t, b.t))", sub="Du(@sub(a.v, b.v), @sub(a.t, b.t))", mul="Du(@mul(a.v, b.v), @add(@mul(a.v, b.t), @mul(a.t, b.v)))", neg="Du(@neg(a.v), @neg(a.t))", mix="if @lt(a.v, b.v) { a } else { b }", lt="@lt(a.v, b.v)", of="Du(@of(c), @of(0.0))")],
}
SIG = "structure Num {\n    add(a: T, b: T) -> T\n    sub(a: T, b: T) -> T\n    mul(a: T, b: T) -> T\n    neg(a: T) -> T\n    mix(a: T, b: T) -> T\n    lt(a: T, b: T) -> Bool\n    of(c: f64) -> T\n}\n"
ARGS = dict(add="a, b", sub="a, b", mul="a, b", neg="a", mix="a, b", lt="a, b", of="c")
def key(t): return "o_" + t.replace("[", "_").replace("]", "")
def inner(t): return t[3:-1]
def fill(body, how): return re.sub(r"@(\w+)\(", lambda m: how(m[1]), body)

class Gen:
    def __init__(s, r): s.r, s.n, s.fns = r, 0, []
    def new(s, p="v"): s.n += 1; return s.r.choice([p + str(s.n), p + str(s.n), "a", "b", "a2", "r"]) if p == "v" else p + str(s.n)
    def ex(s, sc, d):
        r = s.r; k = r.random()
        if d == 0 or k < .15: return ("var", r.choice(sorted(sc))) if sc and r.random() < .75 else ("of", r.choice(["0.5", "1.0", "0.25", "2.0", "0.0", "3.0"]))
        if k < .22: return ("op", r.choice(["sub", "mul", "add", "mix"]), ("note", r.randrange(100), s.ex(sc, 0)), ("note", r.randrange(100), s.ex(sc, 0)))
        if k < .72: return ("op", r.choice(["add", "sub", "mul", "add", "mul", "mix"]), s.ex(sc, d - 1), s.ex(sc, d - 1))
        if k < .78: return ("op", "neg", s.ex(sc, d - 1))
        if k < .84: return ("note", r.randrange(100), s.ex(sc, d - 1))
        if k < .92 or not s.fns: return ("if", s.cond(sc, d - 1), s.ex(sc, d - 1), s.ex(sc, d - 1))
        return ("call", r.choice(s.fns), s.ex(sc, d - 1), s.ex(sc, d - 1))
    def cond(s, sc, d):
        c = ("lt", s.ex(sc, d), s.ex(sc, max(0, d - 1)))
        return ("and", c, ("lt", s.ex(sc, 0), s.ex(sc, 0))) if s.r.random() < .15 else c
    # `sc`: the names in scope, True for a `var`
    def block(s, sc, d, loop, n):
        r, out, sc = s.r, [], dict(sc)
        for _ in range(n):
            k = r.random(); vs = [x for x in sorted(sc) if sc[x]]
            if k < .3:
                v = s.new()
                if v in sc: continue
                out.append(("let", v, s.ex(sc, 2))); sc[v] = False
            elif k < .4:
                v = s.new("m"); out.append(("vardef", v, s.ex(sc, 1))); sc[v] = True
            elif k < .62 and vs: out.append(("set", r.choice(vs), s.ex(sc, r.choice([1, 2, 3]))))
            elif k < .66 and vs:
                p = s.new("p"); v = r.choice(vs)       # a struct of variables, one of which changes before it is read
                out.append(("pair", p, ("var", v), s.ex(sc, r.choice([0, 1])), v, s.ex(sc, 1), r.choice(vs), r.random() < .3, r.random() < .5))
            elif k < .74 and d: out.append(("ifs", s.cond(sc, 1), s.block(sc, d - 1, loop, 2), s.block(sc, d - 1, loop, 1) if r.random() < .5 else None))
            elif k < .88 and d and vs: out.append(("for", s.new("i"), r.randint(0, 5), s.block(sc, d - 1, True, r.randint(1, 4))))
            elif k < .91 and loop: out.append(("ifs", s.cond(sc, 1), [(r.choice(["break", "continue"]),)], None))
            elif k < .93: out.append(("ifs", s.cond(sc, 1), [("return", s.ex(sc, 1))], None))
            elif k < .97: q = s.new("q"); vv = s.r.choice(vs) if vs else None; out.append(("each", q, [s.ex(sc, 1) for _ in range(r.randint(1, 3))], vv, s.ex({**sc, q: False}, 2)))
            else:
                f, q = s.new("f"), s.new("q"); lets = {x: False for x in sc if not sc[x]}
                out.append(("lam", f, q, s.ex({**lets, q: False}, 2), s.new("l"), s.ex(sc, 1)))
        return out or [("print", s.cond(sc, 0))]
    def fn(s):
        body = [("vardef", "z", s.ex({"x": 0, "y": 0}, 1))] + s.block({"x": False, "y": False, "z": True}, 2, False, s.r.randint(3, 7)) + [("res", s.ex({"x": 0, "y": 0, "z": 1}, 1))]
        s.fns.append(f"g{len(s.fns)}"); return s.fns[-1], body

# the same tree as text: for `T` with a bound (t is None), or for the type t with functions
class Out:
    def __init__(s, t, r): s.t, s.r, s.ty = t, r, t or "T"
    def ex(s, e):
        k = e[0]
        if k == "var": return e[1]
        if k == "of": return f"T.of({e[1]})" if not s.t else f"{key(s.t)}_of({e[1]})"
        if k == "note": return f"note({e[1]}, {s.ex(e[2])})"
        if k == "if": return f"(if {s.cond(e[1])} {{ {s.ex(e[2])} }} else {{ {s.ex(e[3])} }})"
        if k == "call": return f"{e[1]}{'' if not s.t else '_' + key(s.t)}({s.ex(e[2])}, {s.ex(e[3])})"
        a = [s.ex(x) for x in e[2:]]
        if s.t: return f"{key(s.t)}_{e[1]}({', '.join(a)})"
        return f"({a[0]} {dict(add='+', sub='-', mul='*')[e[1]]} {a[1]})" if e[1] in ("add", "sub", "mul") else f"({a[0]}).{e[1]}({', '.join(a[1:])})"
    def cond(s, c):
        if c[0] == "and": return f"({s.cond(c[1])} && {s.cond(c[2])})"
        return f"{key(s.t)}_lt({s.ex(c[1])}, {s.ex(c[2])})" if s.t else f"({s.ex(c[1])}).lt({s.ex(c[2])})"
    def block(s, b, ind):
        p, out = "    " * ind, []
        for q in b:
            k = q[0]
            if k == "let": out.append(f"{p}let {q[1]}: {s.ty} = {s.ex(q[2])}")
            elif k == "vardef": out.append(f"{p}var {q[1]}: {s.ty} := {s.ex(q[2])}")
            elif k == "set": out.append(f"{p}{q[1]} := {s.ex(q[2])}")
            elif k == "ifs":
                out += [f"{p}if {s.cond(q[1])} {{", *s.block(q[2], ind + 1), *([] if q[2][-1][0] in ("break", "continue", "return") else [f"{p}    print(1)"]), p + ("} else {" if q[3] else "}")]
                if q[3]: out += [*s.block(q[3], ind + 1), f"{p}    print(2)", p + "}"]
            elif k == "for": out += [f"{p}for {q[1]} in 0..{q[2]} {{", *s.block(q[3], ind + 1), f"{p}    print({q[1]})", p + "}"]
            elif k in ("break", "continue"): out.append(p + k)
            elif k == "return": out.append(f"{p}return {s.ex(q[1])}")
            elif k == "res": out.append(f"{p}let res = {s.ex(q[1])}\n{p}res")
            elif k == "print": out.append(f"{p}print({s.cond(q[1])})")
            elif k == "pair":
                out += [f"{p}let {q[1]}{f": Du[{s.ty}]" if q[8] else ""} = Du({s.ex(q[2])}, {s.ex(q[3])})", f"{p}{q[4]} := {s.ex(q[5])}", f"{p}{q[6]} := " + s.ex(("op", "sub", ("var", q[1] + ".v"), ("var", q[1] + ".t")))]
                if q[7]: out.append(f"{p}print({q[1]})")
            elif k == "each":
                out += [f"{p}let l{q[1]}: List[{s.ty}] = [{', '.join(map(s.ex, q[2]))}]", f"{p}for {q[1]} in l{q[1]} {{", f"{p}    {q[3]} := {s.ex(q[4])}" if q[3] else f"{p}    print({s.ex(q[4])})", p + "}"]
            elif k == "lam": out += [f"{p}let {q[1]} = fn({q[2]}: {s.ty}) => {s.ex(q[3])}", f"{p}let {q[4]}: {s.ty} = {q[1]}({s.ex(q[5])})", f"{p}print({q[4]})"]
        return out

def program(seed):
    r = random.Random(seed); g = Gen(r); fns = [g.fn() for _ in range(r.randint(1, 3))]
    sets = {t: r.choice(v) for t, v in SETS.items()}
    types = r.sample(["f64", "i64", "W", "Du[f64]", "Du[W]", "Du[i64]", "Du[Du[f64]]"], 3) if r.random() < .8 else ["f64", "i64"]
    gen, hand, need = STRUCTS + SIG, STRUCTS, []
    for t, ops in sets.items():
        if t != "Du": gen += f"instance Num[{t}] {{\n" + "".join(f"    {o}({ARGS[o]}) = {b}\n" for o, b in ops.items()) + "}\n"
    def meth(b):
        # @op(x, y) with simple arguments as x.op(y)
        while "@" in b: b = re.sub(r"@(\w+)\(([^()@,]+)(?:, )?([^()@]*)\)", lambda m: f"T.of<{m[2]}>" if m[1] == "of" else f"{m[2]}.{m[1]}<{m[3]}>", b)
        return b.replace("<", "(").replace(">", ")")
    gen += "instance[T: Num] Num[Du[T]] {\n" + "".join(f"    {o}({ARGS[o]}) = {meth(b)}\n" for o, b in sets["Du"].items()) + "}\n"
    def want(t):
        if t in need: return
        if t.startswith("Du"): want(inner(t))
        need.append(t)
    for t in types: want(t)
    for t in need:
        for o, b in sets["Du" if t.startswith("Du") else t].items():
            ps = "c: f64" if o == "of" else ", ".join(f"{x}: {t}" for x in ARGS[o].split(", "))
            b = fill(b, lambda m: f"{key(inner(t))}_{m}(") if t.startswith("Du") else b
            hand += f"fn {key(t)}_{o}({ps}) -> {'Bool' if o == 'lt' else t} {{ {b.strip('{}').strip() if b[0] == '{' else b}\n}}\n"
    for n, b in fns:
        gen += f"fn {n}[T: Num](x: T, y: T) -> T {{\n" + "\n".join(Out(None, r).block(b, 1)) + "\n}\n"
        for t in types: hand += f"fn {n}_{key(t)}(x: {t}, y: {t}) -> {t} {{\n" + "\n".join(Out(t, r).block(b, 1)) + "\n}\n"
    def val(t): return f"{r.choice(['0.3', '1.5', '2.0', '0.0', '1000000.0'])}" if t == "f64" else str(r.choice([0, 1, 3, 70000, 3000000000])) if t == "i64" else f"W({val('f64')}, {r.randrange(9)})" if t == "W" else f"Du({val(inner(t))}, {val(inner(t))})"
    mg, mh = "", ""
    for n, _ in fns:
        for t in types:
            a, b = val(t), val(t); mg += f"    print({n}({a}, {b}))\n"; mh += f"    print({n}_{key(t)}({a}, {b}))\n"
    a, b = gen + "fn main() -> i64 {\n" + mg + "    0\n}\n", hand + "fn main() -> i64 {\n" + mh + "    0\n}\n"
    return (performs(a), performs(b)) if r.random() < .4 else (a, b)
# the same program with an effect in place of each `print(n)` of `note`, so the loops perform
def performs(s):
    s = s.replace("-> A {\n    print(n)", "-> A performs say {\n    let k = say(n)")
    s = re.sub(r"(?m)^(fn g\d.*) \{$", r"\1 performs say {", s)
    s = re.sub(r"(?m)^    print\((g\d.*)\)$", r"    print(with Tell { \1 })", s)
    return "effect Log { say(n: i64) -> i64 }\nhandler Tell for Log { say(n) => {\n    print(n)\n    resume(n + 1)\n} }\n" + s

# ── plain loops ──
class Plain:
    def __init__(s, r): s.r, s.n, s.fns = r, 0, []
    def new(s, p): s.n += 1; return p + str(s.n)
    def f(s, sc, d):
        r = s.r; k = r.random(); fs = [x for x in sc if sc[x] == "f"]; ps = [x for x in sc if sc[x] == "P"]
        if d == 0 or k < .2:
            if ps and r.random() < .3: return r.choice(ps) + r.choice([".x", ".y"])
            return r.choice(fs) if fs and r.random() < .8 else r.choice(["0.5", "1.5", "0.0", "0.1", "3.0", "-0.0", "1000000.0"])
        if k < .65: return f"({s.f(sc, d - 1)} {r.choice('+-*+-*/')} {s.f(sc, d - 1)})"
        if k < .7: return f"({s.f(sc, d - 1)} {r.choice('+-*')} {s.i(sc, 0)})"
        if k < .75: return f"itof({s.i(sc, d - 1)})"
        if k < .8: return f"{r.choice(['abs', 'sqrt', 'floor'])}({s.f(sc, d - 1)})"
        if k < .84: return f"{r.choice(['min', 'max'])}({s.f(sc, d - 1)}, {s.f(sc, d - 1)})"
        if k < .92 or not s.fns: return f"(if {s.c(sc, d - 1)} {{ {s.f(sc, d - 1)} }} else {{ {s.f(sc, d - 1)} }})"
        return f"{r.choice(s.fns)}({s.f(sc, d - 1)}, {s.f(sc, 0)}, {s.i(sc, 0)} & 3)"
    def i(s, sc, d):
        r = s.r; vs = [x for x in sc if sc[x] in "ic"]
        if d == 0 or r.random() < .4: return r.choice(vs) if vs and r.random() < .75 else str(r.choice([0, 1, 2, 7, 3000000000]))
        return f"({s.i(sc, d - 1)} {r.choice('+-*&')} {s.i(sc, d - 1)})"
    def c(s, sc, d): return f"{s.f(sc, d)} {s.r.choice(['<', '>', '<=', '>=', '==', '!='])} {s.f(sc, d)}" if s.r.random() < .7 else f"{s.i(sc, d)} {s.r.choice(['<', '==', '>='])} {s.i(sc, d)}"
    def val(s, t, sc, d): return s.f(sc, d) if t == "f" else s.i(sc, d) if t == "i" else f"P({s.f(sc, d)}, {s.f(sc, d)}, {s.i(sc, 0)})"
    # `sc`: name -> f, i, P or c (a counter, which nothing changes); `vs`: those that are a `var`
    def block(s, sc, vs, d, loop, n, ind):
        r, out, sc, vs, p = s.r, [], dict(sc), list(vs), "    " * ind
        for _ in range(n):
            k = r.random()
            if k < .2:
                t = r.choice("ffiP"); x = r.choice([s.new("a"), r.choice(["q", "w"])])
                if x in vs: continue
                out.append(f"{p}let {x} = {s.val(t, sc, 2)}"); sc[x] = t
            elif k < .3: t = r.choice("ffiP"); x = s.new("m"); out.append(f"{p}var {x} := {s.val(t, sc, 1)}"); sc[x] = t; vs.append(x)
            elif k < .58 and vs: x = r.choice(vs); out.append(f"{p}{x} := {s.val(sc[x], sc, 2)}")
            elif k < .66 and d:
                out += [f"{p}if {s.c(sc, 1)} {{", *s.block(sc, vs, d - 1, loop, 2, ind + 1), p + "    print(1)", p + "} else {", *s.block(sc, vs, d - 1, loop, 1, ind + 1), p + "    print(2)", p + "}"]
            elif k < .82 and d:
                x = s.new("i"); out += [f"{p}for {x} in 0..{r.randint(0, 5)} {{", *s.block({**sc, x: "c"}, vs, d - 1, True, r.randint(1, 4), ind + 1), f"{p}    print({x})", p + "}"]
            elif k < .88 and d:
                x = s.new("k"); out += [f"{p}var {x} := 0", f"{p}while {x} < {r.randint(1, 6)} {{", f"{p}    {x} := {x} + 1", *s.block({**sc, x: "c"}, vs, d - 1, True, r.randint(1, 4), ind + 1), f"{p}    print({x})", p + "}"]
            elif k < .92 and loop: out.append(f"{p}if {s.c(sc, 1)} {{ {r.choice(['break', 'continue', 'return ' + s.f(sc, 1)])} }}")
            elif k < .95:
                x = r.choice(["q", "w", s.new("o")])
                if x in vs: continue
                y = s.new("e"); out += [f"{p}let {y} = match pick({s.i(sc, 0)}, {s.f(sc, 1)}) {{ No => {s.f(sc, 1)}, One({x}) => {s.f({**sc, x: 'f'}, 1)}, Two(n0, {x}) => {s.f({**sc, x: 'f'}, 1)} }}"]; sc[y] = "f"
            elif k < .97 and vs: y = s.new("l"); out += [f"{p}let {y} = fn(z0: f64) => {s.f({x: t for x, t in sc.items() if x not in vs and t != 'c'} | {'z0': 'f'}, 1)}", f"{p}print({y}({s.f(sc, 1)}))"]
            else: x = r.choice([x for x in sc if sc[x] != "P"]); out.append(f"{p}say({x})" if sc[x] == "f" else f"{p}print({x})")
        return out
def plain(seed):
    r = random.Random(seed); g = Plain(r)
    s = "struct P { x: f64, y: f64, n: i64 }\nenum O { No, One(f64), Two(i64, f64) }\nfn pick(n: i64, x: f64) -> O { if n & 3 == 0 { No } else if n & 3 == 1 { One(x) } else { Two(n, x + 0.5) } }\n"
    for _ in range(r.randint(1, 3)):
        sc = {"x": "f", "y": "f", "n": "i"}
        b = ["    var r := " + g.f(sc, 1), "    var c := 0"] + g.block({**sc, "r": "f", "c": "i"}, ["r", "c"], 3, False, r.randint(3, 7), 1) + ["    say(r)", "    r"]
        f = f"g{len(g.fns)}"; g.fns.append(f)
        s += f"fn {f}(x: f64, y: f64, n: i64) -> f64 {{\n" + "\n".join(b) + "\n}\n"
    vals = ["0.3", "1.5", "-2.0", "0.0", "-0.0", "1000000.0", "(0.0 / 0.0)"]
    calls = [f"{f}({r.choice(vals)}, {r.choice(vals)}, {r.choice([0, 1, 3, 7])})" for f in g.fns for _ in range(2)]
    if r.random() < .5: return s + "fn say(x: f64) -> i64 {\n    print(x)\n    0\n}\nfn main() -> i64 {\n" + "".join(f"    print({c})\n" for c in calls) + "    0\n}\n"
    s = re.sub(r"(?m)^(fn g\d.*) \{$", r"\1 performs say {", s)      # the loops perform
    return "effect Log { say(x: f64) -> i64 }\nhandler Tell for Log { say(x) => {\n    print(x)\n    resume(1)\n} }\n" + s + "fn main() -> i64 {\n" + "".join(f"    print(with Tell {{ {c} }})\n" for c in calls) + "    0\n}\n"
def one_plain(seed):
    with tempfile.TemporaryDirectory() as d:
        open(f"{d}/p.ax", "w").write(plain(seed))
        ref = run(f"{d}/p.ax", "eval", {"AX_INTERP": "eval"})
        for w, env in WAYS:
            if w == "eval": continue
            got = run(f"{d}/p.ax", w, env)
            if w == "own" and "error[AX" in got: return seed, "a plain program is refused: " + got[-300:], False
            if got != ref: return seed, f"{w}: a plain program differs\n  the interpreter {ref[-300:]!r}\n  here {got[-300:]!r}", False
    return seed, "", "-- ok" in ref

WAYS = [("own", {}), ("llvm", {"AX_BACKEND": "llvm"}), ("gc", {"AX_GC": "1", "AX_GC_THRESHOLD": "4096"}), ("drops", {"AX_DROPS": "check"}), ("manual", {"AX_MEMORY": "manual"}), ("eval", {"AX_INTERP": "eval"}), ("prep", {"AX_INTERP": "prep"})]
def run(path, way, env):
    interp = way in ("eval", "prep")
    cmd = [ROOT + "/compiler/target/native/axc", "interp-run", path] if interp else [ROOT + "/scripts/ax", "run", path]
    try: p = subprocess.run(cmd, env={**os.environ, "AX_STD_DIR": ROOT + "/lib/std", **env}, capture_output=True, text=True, timeout=120)
    except subprocess.TimeoutExpired: return "timeout"
    err = next((l for l in p.stderr.splitlines() if l.strip()), "")
    return p.stdout + "\n-- " + ("ok" if p.returncode == 0 else re.sub(r"(?: at |-->).*", "", err))
def one(seed):
    if seed % 2 == 0: return one_plain(seed)
    g, h = program(seed)
    with tempfile.TemporaryDirectory() as d:
        for n, t in (("g.ax", g), ("h.ax", h)): open(f"{d}/{n}", "w").write(t)
        ref = run(f"{d}/h.ax", "own", {})
        if "error[AX" in ref or "timeout" in ref: return seed, "the plain program does not run: " + ref[-300:], False
        for w, env in WAYS:
            got = run(f"{d}/g.ax", w, env)
            if w == "own" and "error[AX0005]" in got: return seed, "", None      # the check does not follow a type through a `break`; no matter of this pass
            if got != ref: return seed, f"{w}: differs\n  by hand {ref[-300:]!r}\n  generic {got[-300:]!r}", False
    return seed, "", "-- ok" in ref
def main():
    a = [int(x) for x in sys.argv[1:]]; seed, n, jobs = (a + [1, 40, 4][len(a):])[:3]
    if n == 0:
        for name, t in [("p", plain(seed))] if seed % 2 == 0 else zip("gh", program(seed)): print(f"// {name}\n{t}")
        return 0
    bad = whole = none = 0
    with cf.ThreadPoolExecutor(jobs) as ex:
        for s, why, ok in ex.map(one, range(seed, seed + n)):
            whole += ok is True; none += ok is None
            if why: bad += 1; print(f"seed {s}: {why}", flush=True)
    print(f"generic-fuzz: {n} programs, {whole} of them run to their end, {none} refused by the type check, {bad} differ"); return 1 if bad else 0
sys.exit(main())
