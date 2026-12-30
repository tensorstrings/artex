#!/usr/bin/env python3
"""Fuzz of values that are freed by themselves (AX_DROPS, ADR-0261, ADR-0271). Random programs make texts, lists, structs, trees,
dicts and floats, give them two names, put them into each other, read them out again, change them, carry them through loops, copy and count texts (ADR-0293), catch them in
closures, write them into texts with holes, return them early, and pass them through handlers that abort, resume once and resume twice. Each program is built
without drops, with them, and with AX_DROPS=check, where freed memory is filled with a pattern and never used again. All must
print the same. A value that is freed while something can still read it shows as other output, a crash, or the error of a second free.

usage: ax-own-fuzz.py [seed] [programs] [jobs] [--llvm] [--keep=DIR] [--show]
  --llvm   LLVM's backend as well     --keep=DIR  where failures go     --show  print the program of [seed] and stop"""
import concurrent.futures as cf, os, random, re, signal, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TY = {"S": "Str", "L": "List[Str]", "P": "P", "T": "T", "D": "Dict[Str, Str]", "I": "i64", "F": "f64", "M": "List[P]"}
HEAD = '''struct P { n: Str, xs: List[Str], k: i64 }
enum T { Leaf(Str), Fork(T, T), Nil }
effect Give { give(s: Str) -> Str }
effect Many { gr[*] many(s: Str) -> Str }
effect Stop { stop(s: Str) -> Never }
fn cut(s: Str) -> Str { if len(s) > 24 { s[3:20] } else { s } }
fn at(xs: List[Str], i: i64) -> Str { if len(xs) == 0 { "none" } else { xs[abs(i) % len(xs)] } }
fn atp(ps: List[P], i: i64) -> P { if len(ps) == 0 { P(n: "np", xs: list(), k: i) } else { ps[abs(i) % len(ps)] } }
fn first(t: T) -> Str { match t { Leaf(s) => s, Fork(l, r) => first(l), Nil => "nil" } }
fn left(t: T) -> T { match t { Leaf(s) => t, Fork(l, r) => l, Nil => t } }
fn size(t: T) -> i64 { match t { Leaf(s) => len(s), Fork(l, r) => size(l) + size(r) + 1, Nil => 0 } }
fn show(t: T) -> Str { match t { Leaf(s) => s, Fork(l, r) => "(" + show(l) + "," + show(r) + ")", Nil => "-" } }
fn full(d: i64, s: Str) -> T { if d == 0 { Leaf(s + int_to_str(d)) } else { Fork(full(d - 1, s), full(d - 1, s + "x")) } }
fn some(n: i64, s: Str) -> List[Str] { let l: List[Str] = list()  for i in 0..n { push(l, s + int_to_str(i)) }  l }
fn keep(xs: List[Str], s: Str) -> i64 { push(xs, s)  len(xs) }
fn same(s: Str) -> Str { if len(s) > 3 { s } else { s + ".." } }
fn sames(xs: List[Str], s: Str) -> List[Str] { if len(xs) > 2 { xs } else { xs + [s] } }
fn box(s: Str) -> i64 { let t = Fork(Leaf(s + "!"), Leaf(s))  size(t) }
fn wrap(s: Str) -> i64 { let p = P(n: s, xs: ["in"], k: 1)  let n = len(p.n)  n + p.k }
fn tail(xs: List[Str]) -> i64 { let p = P(n: "t", xs: xs, k: 1)  len(p.xs) }
fn both(t: T) -> i64 { let u = Fork(t, t)  size(u) }
fn last(xs: List[Str]) -> Str { var r := ""  for x in xs { r := x }  r }
fn pack(s: Str, xs: List[Str]) -> Str { let p = P(n: s, xs: xs, k: 1)  let o = [p.n + "-", at(p.xs, 0) + "."]  at(o, 1) }
fn hold(s: Str, xs: List[Str]) -> P { P(n: s, xs: xs, k: 2) }
fn lead(s: Str) -> List[Str] { let o: List[Str] = list()  push(o, s)  push(o, "end")  o }
fn junk(i: i64) -> i64 { let a = "takes the place of " + int_to_str(i * 991)  let b = [a, a + "!", int_to_str(i * 123456), int_to_str(i)]  let c = Fork(Leaf(b[1]), Leaf(b[2]))  len(b) + size(c) }
fn grow(t: T, s: Str) -> T { if size(t) > 60 { t } else { Fork(Leaf(s), t) } }
fn dyn(x: Dyn) -> Dyn { x }
struct Q { s: Str, f: f64, b: Bool }
fn qtext(s: Str, x: f64) -> Str { let q = Q(s + "q", x * 1.5, x > 1.0)  let t = "${q.f}"  "${t}/${q.b}/${q.s}/${q.f}" }
fn qlast(s: Str, x: f64) -> Str { let q = Q(s, x + 0.25, false)  "${q.f}" }
fn ptext(p: P) -> Str { "${p.n}/${p.xs}/${p.k}" }
'''

class Gen:
    def __init__(s, r): s.r = r; s.n = 0; s.fns = []; s.perf = (); s.loop = 0; s.ret = None; s.lam = 0
    def new(s, t): s.n += 1; return t.lower() + str(s.n)
    def var(s, vs, t):
        xs = [v for v, u, _ in vs if u == t]
        return s.r.choice(xs[-4:]) if xs and s.r.random() < .8 else (s.r.choice(xs) if xs else None)
    def ex(s, t, d, vs):
        r = s.r; v = s.var(vs, t)
        if t == "S" and r.random() < .12: return s.own(v if v and r.random() < .6 else getattr(s, "eS")(d-1, vs))
        if v and (d <= 0 or r.random() < .38): return v
        if d > 0 and r.random() < .1: return f"(if {s.cond(vs)} {{ {s.ex(t, d-1, vs)} }} else {{ {s.ex(t, d-1, vs)} }})"
        if d > 0 and r.random() < .16:
            fs = [f for f in s.fns if f[2] == t and set(f[3]) <= set(s.perf)]
            if fs: f = r.choice(fs); return f"{f[0]}({', '.join(s.ex(u, d-1, vs) for u in f[1])})"
        if d > 0 and r.random() < .06 and not s.lam:
            x = s.new(t); u = r.choice("SLPT"); return f"{{ let {x}: {TY[u]} = {s.ex(u, d-1, vs)}  let {x}r: {TY[t]} = {s.ex(t, d-1, vs + [(x, u, 0)])}  {x}r }}"
        return getattr(s, "e" + t)(d, vs)
    def own(s, x): return f"{s.r.choice(['copy', 'shared', 'shared'])}({x})"          # ADR-0293
    def eI(s, d, vs):
        r = s.r; k = r.random()
        if d <= 0 or k < .3: return str(r.randint(0, 9))
        if k < .5: return f"len({s.ex('S', d-1, vs)})"
        if k < .65: return f"len({s.ex('L', d-1, vs)})"
        if k < .75: return f"size({s.ex('T', d-1, vs)})"
        if k < .85: return f"{s.ex('P', 0, vs)}.k"
        return f"({s.ex('I', d-1, vs)} {r.choice('+-*')} {r.randint(1, 5)}) % 97"
    def eF(s, d, vs):
        r = s.r
        if d <= 0 or r.random() < .4: return f"{r.randint(0, 9)}.{r.choice([0, 25, 5, 75])}"
        return f"({s.ex('F', d-1, vs)} {r.choice(['+', '-', '*'])} {r.choice(['0.5', '1.5', '0.25'])})"
    def eS(s, d, vs):
        r = s.r; k = r.random()
        if d <= 0: return '"' + r.choice(["a", "bc", "def", "longer text", ""]) + '"'
        i = s.ex("I", 0, vs)
        if d > 0 and r.random() < .15: return f"cut({s.text(d, vs)})"
        if k < .12: return f'"${{{i}}}-${{{s.ex("S", 0, vs)}}}"' if '"' not in (e := s.ex("S", 0, vs)) and s.var(vs, "S") else f'int_to_str({i} + 1000)'
        if k < .34: return f"cut({s.ex('S', d-1, vs)} + {s.ex('S', d-1, vs)})"
        if k < .42: a = r.randint(0, 3); return f"{s.ex('S', d-1, vs)}[{a}:{a + r.randint(0, 9)}]"
        if k < .52: return f"at({s.ex('L', d-1, vs)}, {i})"
        if k < .58: return f"{s.ex('P', 0, vs)}.n"
        if k < .64: return f"first({s.ex('T', d-1, vs)})"
        if k < .70: return f"get_or({s.ex('D', 0, vs)}, {s.ex('S', d-1, vs)}, {s.ex('S', d-1, vs)})"
        if k < .75: return f"to_str({s.ex(r.choice('SLIF'), d-1, vs)})"
        if k < .80: return f"match {s.ex('T', d-1, vs)} {{ Leaf(q) => q, Fork(l, m) => {s.ex('S', d-1, vs + [('l', 'T', 0), ('m', 'T', 0)])}, Nil => {s.ex('S', d-1, vs)} }}"
        if k < .84 and s.perf and not s.lam: return f"{r.choice([p for p in s.perf])}({s.ex('S', d-1, vs)})" if "stop" not in s.perf or r.random() < .5 else f"give({s.ex('S', d-1, vs)})" if "give" in s.perf else f"cut({s.ex('S', d-1, vs)})"
        if k < .92 and not s.lam and not s.perf: return s.handle(d, vs)
        return f"cut({s.ex('S', d-1, vs)})"
    def text(s, d, vs):
        """a text of one to eleven pieces: constants, holes of every kind of value, and texts joined with + (ADR-0297)"""
        r = s.r; o = []
        for _ in range(r.choice([1, 1, 2, 2, 2, 3, 3, 4, 5, 6, 8, 9, 11])):
            k = r.random(); t = r.choice("SSSIIIFFLPTDM")
            if k < .3: o.append(r.choice(["k", "user-", ": ", "", "\u00e9"]))
            elif k < .4: o.append(f"${{{s.cond(vs)}}}")
            elif k < .5: o.append(f"${{dyn({s.ex(t, 0, vs)})}}")
            elif k < .55: o.append(f"${{{r.choice(['-1', '0', '4611686018427387903', '-4611686018427387903 - 1', '-10', '9999', '10000', '1.0e300', '0.1 + 0.2'])}}}")
            elif k < .62: o.append(f"${{{r.choice(['qtext', 'qlast'])}({s.ex('S', 0, vs)}, {s.ex('F', 1, vs)})}}" if r.random() < .6 else f"${{Q({s.ex('S', 0, vs)}, {s.ex('F', 1, vs)}, {s.cond(vs)}){r.choice(['', '.f', '.b', '.s'])}}}")
            else: o.append(f"${{{s.ex(t, d-1 if r.random() < .4 else 0, vs)}}}")
        x = '"' + "".join(o) + '"'
        return x if r.random() < .7 else f"({x} + {s.ex('S', d-1, vs)} + int_to_str({s.ex('I', 0, vs)}))"
    def handle(s, d, vs):
        r = s.r; e = r.choice(["give", "many", "stop"]); f, s.perf = s.perf, (e,)
        b = s.ex("S", d-1, vs) if r.random() < .3 else f"{{ let w: Str = {e}({s.ex('S', d-1, vs)})  {s.ex('S', d-1, vs + [('w', 'S', 0)])} + {e}({s.ex('S', 0, vs + [('w', 'S', 0)])}) }}" if e != "stop" else f"{{ if {s.cond(vs)} {{ stop({s.ex('S', d-1, vs)}) }}  {s.ex('S', d-1, vs)} }}"
        if r.random() < .5:                            # variables from outside go into containers that die in the body
            v, w = s.ex("S", 0, vs), s.ex("L", 0, vs); x = s.new("X")
            y = r.choice([f"len(P(n: {v}, xs: {w}, k: 1).xs)", f"size(Fork(Leaf({v}), Leaf({v})))", f"len([{v}, \"-\"])", f"len(hold({v}, {w}).n)", f"box({v})", f"len(P(n: {v}, xs: [{v}], k: 2).n)"])
            b = f"{{ let {x} = {y}  let {x}r: Str = {b}  if {x} > 1 {{ {x}r }} else {{ {v} }} }}"
        s.perf = f; h = {"give": "Once", "many": "Twice", "stop": "Halt"}[e] + str(r.randint(0, 1))
        return f"(with {h} {{ {b} }})"
    def eL(s, d, vs):
        r = s.r; k = r.random()
        if d <= 0: return '["u", "vw"]' if r.random() < .5 else "some(2, \"z\")"
        if k < .3: return f"[{', '.join(s.ex('S', d-1, vs) for _ in range(r.randint(1, 3)))}]"
        if k < .45: return f"some({r.randint(0, 5)}, {s.ex('S', d-1, vs)})"
        if k < .6: return f"({s.ex('L', d-1, vs)} + {s.ex('L', 0, vs)})[0:6]"
        if k < .75: return f"{s.ex('P', d-1, vs) if r.random() < .5 else s.ex('P', 0, vs)}.xs"
        if k < .85: return f"keys({s.ex('D', 0, vs)})"
        return f"{s.ex('L', d-1, vs)}[{r.randint(0, 2)}:{r.randint(2, 5)}]"
    def eP(s, d, vs):
        r = s.r; p = s.var(vs, "P")
        if d > 0 and p and r.random() < .25: return f"P(n: {s.ex('S', d-1, vs)}, ..{p})"
        if d > 0 and r.random() < .2: return f"atp({s.ex('M', d-1, vs)}, {s.ex('I', 0, vs)})"
        return f"P(n: {s.ex('S', d-1, vs)}, xs: {s.ex('L', d-1, vs)}, k: {s.ex('I', 0, vs)})"
    def eM(s, d, vs): return f"[{', '.join(s.ex('P', d-1, vs) for _ in range(s.r.randint(1, 2)))}]"
    def eT(s, d, vs):
        r = s.r; k = r.random()
        if d <= 0 or k < .3: return f"Leaf({s.ex('S', d-1, vs)})"
        if k < .7: return f"Fork({s.ex('T', d-1, vs)}, {s.ex('T', d-1, vs)})"
        if k < .8: return f"full({r.randint(0, 3)}, {s.ex('S', d-1, vs)})"
        if k < .9: return f"left({s.ex('T', d-1, vs)})"
        return f"match {s.ex('T', d-1, vs)} {{ Fork(l, m) => Fork(m, {s.ex('T', d-1, vs + [('l', 'T', 0), ('m', 'T', 0)])}), Leaf(q) => Leaf(q + \"'\"), Nil => Nil }}"
    def eD(s, d, vs): return f"dic({s.ex('S', d-1, vs)}, {s.ex('S', d-1, vs)})"
    def cond(s, vs):
        r = s.r; k = r.random()
        if k < .5: return f"{s.ex('I', 1, vs)} % {r.randint(2, 3)} == 0"
        return f"{s.ex('S', 1, vs)} {r.choice(['==', '<', '!='])} {s.ex('S', 1, vs)}" if k < .8 else f"len({s.ex('L', 1, vs)}) > {r.randint(0, 3)}"
    def out(s, v, t): return f"print({v})" if t in "SLIF" else f"print(ptext({v}))" if t == "P" else f"print(show({v}))" if t == "T" else f"print(len({v}))" if t == "M" else f"print(keys({v}))"
    def carry(s, vs):
        """a loop whose variables go into each other from turn to turn, while older values are still read"""
        r = s.r; t = r.choice("SSSSLT"); xs = [s.new(t) for _ in range(r.choice([1, 1, 2, 3]))]; i = s.new("I"); o = [f"var {x}: {TY[t]} := {s.ex(t, 1, vs)}" for x in xs]; b = []; seen = []
        for _ in range(r.randint(2, 6)):
            x, y, k = r.choice(xs), r.choice(xs + seen), r.random(); g = r.choice([f"int_to_str({i} * 1111)", s.ex("S", 1, vs), f"int_to_str({i} + 7) + \"/\""])
            if k < .12: z = s.new(t); b.append(f"let {z}: {TY[t]} = {y}"); seen.append(z)
            elif k < .24:                              # the old value is read after the new one was made from it
                z = s.new(t); b.append(f"let {z}: {TY[t]} = {x}"); b.append(f"{x} := " + {"S": r.choice([f"{x} + {g}", f"{g} + {x}", f"same({x})", f"{x}[1:]"]), "L": f"sames({x}, {g})", "T": f"grow({x}, {g})"}[t]); b.append(s.out(z, t))
            elif k < .35: b.append(s.out(y, t))
            elif k < .45: b.append(f"{x} := {y}")
            elif k < .52: b.append(f"if {i} % 2 == {r.randint(0, 1)} {{ {r.choice(['continue', 'break', x + ' := ' + y, x + ' := ' + y])} }}")
            else: b.append(f"{x} := " + r.choice({"S": [f"cut({y} + {g})", f"{y} + \"-\"", f"{y}[1:]", f"{y}[0:4]", f"same({y})", f"to_str({y})", g, f"cut({x} + {y})"],
                "L": [f"sames({y}, {g})", f"[{g}]", f"{y}[1:]", f"({y} + {x})[0:4]", f"some({i}, {g})"], "T": [f"Leaf({g})", f"left({y})", f"grow({y}, {g})", f"Fork(Leaf({g}), Leaf(first({y})))", f"full(1, {g})"]}[t]))
        if r.random() < .3 and s.ret == t and not s.perf: b.append(f"if {i} == 2 {{ return {r.choice(xs + seen)} }}")
        return "\n".join(o + [f"for {i} in 0..{r.randint(2, 6)} {{"] + b + ["0 }"] + [s.out(x, t) for x in xs]), [(x, t, 1) for x in xs]
    def block(s, d, vs, n):
        r = s.r; vs = list(vs); o = []; I = "    "
        for _ in range(n):
            k = r.random(); t = r.choice("SSSLLLPTTDIFM")
            if k < .27: x = s.new(t); o.append(f"let {x}: {TY[t]} = {s.ex(t, 2, vs)}"); vs.append((x, t, 0))
            elif k < .42: x = s.new(t); o.append(f"var {x}: {TY[t]} := {s.ex(t, 2, vs)}"); vs.append((x, t, 1))
            elif k < .60:
                m = [v for v in vs if v[2] == 1]
                if m: x, t, _ = r.choice(m[-5:]); o.append(f"{x} := {s.ex(t, 2, vs)}")
            elif k < .70:
                m = [v for v in vs if v[1] in "LDM"]
                if m:
                    x, t, _ = r.choice(m[-4:])
                    if t == "L": o.append(r.choice([f"push({x}, {s.ex('S', 2, vs)})", f"if len({x}) > 0 {{ set({x}, {s.ex('I', 0, vs)} % len({x}), {s.ex('S', 1, vs)})  0 }}", f"keep({x}, {s.ex('S', 1, vs)})"]))
                    elif t == "M": o.append(f"push({x}, {s.ex('P', 1, vs)})")
                    else: o.append(f"insert({x}, {s.ex('S', 1, vs)}, {s.ex('S', 1, vs)})")
            elif k < .78 and d > 0: o.append(f"if {s.cond(vs)} {{\n{s.block(d-1, vs, r.randint(1, 3))}\n0 }}" + (f" else {{\n{s.block(d-1, vs, r.randint(1, 2))}\n0 }}" if r.random() < .5 else ""))
            elif k < .83 and d > 0: a, b = s.carry(vs); o.append(a); vs += b
            elif k < .85 and d > 0: o.append(s.owned(vs))
            elif k < .87 and d > 0 and not s.perf:       # a handler in a loop
                m = [v for v in vs if v[1] == "S" and v[2] == 1]; i = s.new("I")
                if m: x = r.choice(m)[0]; o.append(f"for {i} in 0..{r.randint(1, 4)} {{ {x} := cut({s.handle(2, vs)} + int_to_str({i}))  print({x}) }}")
            elif k < .94 and d > 0:
                s.loop += 1; x = s.new("I"); y = r.random()
                if y < .5: o.append(f"for {x} in 0..{r.randint(1, 5)} {{\n{s.block(d-1, vs + [(x, 'I', 0)], r.randint(1, 4))}\n0 }}")
                elif y < .8: x = s.new("S"); o.append(f"for {x} in {s.ex('L', 1, vs)}[0:5] {{\n{s.block(d-1, vs + [(x, 'S', 0)], r.randint(1, 3))}\n0 }}")
                else: o.append(f"var {x}: i64 := 0\nwhile {x} < {r.randint(1, 4)} {{\n{x} := {x} + 1\n{s.block(d-1, vs + [(x, 'I', 2)], r.randint(1, 3))}\n0 }}")
                s.loop -= 1
            elif k < .955 and s.ret and not s.perf: o.append(f"if {s.cond(vs)} {{ return {s.ex(s.ret, 1, vs)} }}")
            elif k < .965 and s.loop: o.append(f"if {s.cond(vs)} {{ {r.choice(['break', 'continue'])} }}")
            elif k < .985:
                t = r.choice("SLT"); g = s.new("G"); s.lam += 1; b = s.ex(t, 2, [(v, u, 0) for v, u, m in vs if not m] + [("z", "S", 0)]); s.lam -= 1
                x = s.new(t); o.append(f"let {g} = fn(z: Str) => {b}\nlet {x}: {TY[t]} = {g}({s.ex('S', 1, vs)})"); vs.append((x, t, 0))
            else: x = s.r.choice(vs) if vs else None; x and o.append(s.out(x[0], x[1]))
        for v, t, _ in vs[-2:]: o.append(s.out(v, t))
        return "\n".join(o)
    def fn(s, i):
        r = s.r; ps = [r.choice("SSLLPTDIM") for _ in range(r.randint(1, 3))]; t = r.choice("SSLLPTID"); s.ret = t
        s.perf = r.choice([(), (), (), ("give",), ("many",)]); vs = [(f"p{j}", u, 0) for j, u in enumerate(ps)]
        b = s.block(2, vs, r.randint(2, 6)); s.fns, f = s.fns, s.fns
        e = s.ex(t, 2, vs); p = s.perf; s.fns = f + [(f"f{i}", ps, t, p)]; s.perf = ()
        return f"fn f{i}({', '.join(f'p{j}: {TY[u]}' for j, u in enumerate(ps))}) -> {TY[t]}{' performs ' + ', '.join(p) if p else ''} {{\n{b}\nlet e: {TY[t]} = {e}\ne\n}}\n"
    def owned(s, vs):
        """a value is made, put into containers that die here, and perhaps read again; or a part of a container is read when it is gone"""
        r = s.r; v = s.new("S"); w = s.new("L"); c = s.new("X"); d = s.new("X"); I = s.new("I"); n = r.randint(1, 9999)
        any1 = lambda: r.choice([v, v, v, f"{v}[2:]", f"{v} + \"+\"", f"same({v})", f"to_str({v})", f"{w}[0]", "\"const\"", f"int_to_str({n} + {I})", s.ex("S", 1, vs)])
        fresh = lambda: r.choice([f"int_to_str({n} + {I})", f"(\"new\" + int_to_str({I} * 77))", f"int_to_str({I} + 1000)", "\"const\""]); left = [1]
        clean = r.random() < .6                        # all parts new but one: else some other part keeps the container from being freed
        def one():
            x = one0(); return s.own(x) if r.random() < .3 else x
        def one0():
            if not clean: return any1()
            if left[0] and r.random() < .5: left[0] = 0; return r.choice([v, f"{v}[2:]", f"{v}[0:99]", f"same({v})", f"to_str({v})", f"{w}[0]", f"at({w}, 1)"])
            return fresh()
        lst = lambda: r.choice([f"[{one()}]", f"lead({one()})", f"[{one()}, {one()}]"]) if clean else r.choice([w, w, f"[{one()}]", f"[{one()}, {one()}]", f"lead({one()})", f"{w} + [{one()}]", f"{w}[0:1]", f"some(2, {one()})"])
        def box(x):
            k = r.randint(0, 5); o = [f"let {x} = " + [f"P(n: {one()}, xs: {lst()}, k: {n})", f"hold({one()}, {lst()})", f"Fork(Leaf({one()}), Leaf({one()}))", f"Fork(full(1, {one()}), Leaf({one()}))", f"[{one()}, {one()}]", f"lead({one()})"][k]]
            part = [f"{x}.n", f"{x}.xs[0]", f"first({x})", f"first(left({x}))", f"{x}[0]", f"at({x}, 1)"][k if k != 1 else r.randint(0, 1)]
            if k > 3 and r.random() < .5: o.append(r.choice([f"push({x}, {one()})", f"set({x}, 0, {one()})"]))
            if k < 2 and r.random() < .4: o.append(f"push({x}.xs, {one()})")
            return o, part
        o = [f"let {v} = \"own\" + int_to_str({I} * {n} + 1000)", f"let {w} = [int_to_str({I} + {n}), \"w\"]"]; ps = []
        for x in (c, d)[:r.randint(1, 2)]: a, q = box(x); o += a; ps.append(q); o += [r.choice([f"print({q})", f"print(len({q}))", "junk(3)"])]
        if r.random() < .5: o.append(r.choice([f"print(box({v}))", f"print(pack({v}, {w}))", f"print(len(hold({v}, {w}).n))", f"print(wrap({v}))", f"print(tail({w}))"]))
        k = r.random(); e = s.new("X"); g = s.new("G"); z = s.new("S")
        if k < .2: o.append(f"let {e} = Leaf({one()})\nlet {e}f = Fork({e}, {e})\nprint(size({e}f))\njunk(4)")
        elif k < .3: o.append(f"let {e} = Leaf({one()})\nprint(both({e}))\njunk(4)\nprint(show({e}))")
        elif k < .5: o.append(f"let {g} = fn(y: List[Str]) => y[0]\nlet {e} = [{one()} + \"g\", {one()}]\nlet {z} = {g}({e})\njunk(4)\nprint({z})")
        elif k < .7: o.append(f"let {e} = [{one()}, {one()} + \"f\"]\nvar {z} := \"\"\nfor {z}y in {e} {{ {z} := {z}y }}\njunk(4)\nprint({z})")
        elif k < .8: o.append(f"let {z} = last([{one()}, {one()} + \"l\"])\njunk(4)\nprint({z})")
        if r.random() < .35:                           # a closure keeps a text, dies here, lies in a list, or gives the text back
            y = s.new("S"); f = s.new("G"); u = r.choice([y, f"{y} + z", f"{y}[1:]", f"at([{y}, z], len(z))", f"{y} + {w}[0]"])
            o.append(f"let {y}: Str = {one()}\nlet {f} = fn(z: Str) => {u}")
            o.append(r.choice([f"print({f}(\"q\"))", f"let {f}l = [{f}, fn(z: Str) => z + \"!\"]\njunk(3)\nprint({f}l[{r.randint(0, 1)}](\"q\"))", f"let {f}r: Str = {f}(\"rr\")\njunk(6)\nprint({f}r)", f"print({f}({y}))\njunk(2)\nprint({y})"]))
        q = s.new("S"); o.append(f"let {q} = {r.choice(ps)}"); o.append(f"junk({I} + 5)")
        for x in r.sample([v, w, q, ps[0]], r.randint(0, 2)): o.append(f"print({x})")
        return f"let {q}o = {{\nvar {I}o := \"\"\nfor {I} in 0..{r.randint(1, 4)} {{\n" + "\n".join(o) + f"\n{I}o := {r.choice([q, q, v, f'{I}o + {q}', chr(34) + 'x' + chr(34)])}\n0 }}\njunk(8)\n{I}o }}\nprint({q}o)"
    def walk(s):
        """a function that hands a grown value or a part of the old one on to itself, so that both share one owner"""
        r = s.r; t = r.choice("SSL"); w = lambda: r.choice(['" and more words that are handed on"', 'int_to_str(i * 1111)', 'z', '"-"'])
        if t == "S": new = lambda: r.choice([f"x + {w()}", f"x + {w()}", f"x[{r.randint(1, 3)}:]", f"x[{r.randint(0, 2)}:{r.randint(4, 40)}]", "x", "same(x)", f"cut(x + {w()})", f"{w()} + x", "z + z"])
        else: new = lambda: r.choice([f"x + [{w()}]", f"x + [{w()}]", f"x[{r.randint(0, 2)}:]", "x", f"sames(x, {w()})", "some(i, z)"])
        o = []
        for k in range(r.randint(1, 3)):
            o.append(r.choice([s.out("x", t), f"let y{k} = \"${{i}} takes the place of what was freed\"\nprint(y{k})", "print(z)"]))
            o.append(f"if i % {r.randint(2, 4)} == {r.randint(0, 1)} {{ return walk({new()}, {r.choice(['z', 'z', w(), 'cut(z)'])}, i + 1, n) }}")
        return f"fn walk(x: {TY[t]}, z: Str, i: i64, n: i64) -> i64 {{\nif i >= n {{\n{s.out('x', t)}\nreturn i }}\n" + "\n".join(o) + f"\nwalk({new()}, z, i + 1, n)\n}}\n", t
    def program(s):
        r = s.r; o = [HEAD, "fn dic(a: Str, b: Str) -> Dict[Str, Str] { let d: Dict[Str, Str] = dict()  insert(d, a, b)  insert(d, b, a)  d }\n"]
        q = [("s", "S", 0)]
        for h in "01":
            o.append(f"handler Once{h} for Give {{ give(s) => resume({s.ex('S', 1, q)}) }}\nhandler Halt{h} for Stop {{ stop(s) => {s.ex('S', 1, q)} }}\n")
            o.append(f"handler Twice{h} for Many {{ many(s) => cut(resume({s.ex('S', 1, q)}) + resume({s.ex('S', 1, q)})) }}\n")
        for i in range(r.randint(2, 4)): o.append(s.fn(i))
        s.ret = None; s.perf = ()
        m = s.block(2, [], r.randint(4, 8))
        calls = "\n".join(f"let r{j}: {TY[f[2]]} = {f[0]}({', '.join(s.ex(u, 1, []) for u in f[1])})\n{s.out('r' + str(j), f[2])}" for j, f in enumerate(s.fns) if not f[3])
        f, t = s.walk(); o.append(f); calls += f"\nprint(walk({s.ex(t, 1, [])}, {s.ex('S', 1, [])}, 0, {r.randint(4, 14)}))"
        return "".join(o) + f"fn main() -> i64 {{\n{m}\n{calls}\n0\n}}\n"

def run(cmd, env, cwd, t=40):                              # a program that reads freed memory can print without end: 2 MB at most
    with open(cwd + "/out", "w+", errors="replace") as f:
        p = subprocess.Popen(["bash", "-c", 'ulimit -v ${MEM:-2500000}; ulimit -c 0; ulimit -f ${LIM:-unlimited}; exec "$@"', "x", *cmd], cwd=cwd, env={**os.environ, **env}, stdout=f,
                             stderr=subprocess.STDOUT, start_new_session=True, stdin=subprocess.DEVNULL)
        try: p.wait(t)
        except subprocess.TimeoutExpired: os.killpg(p.pid, signal.SIGKILL); p.wait(); return "timeout", ""
        f.seek(0); return p.returncode, f.read(2000000)

def one(a):
    seed, llvm = a; src = Gen(random.Random(seed)).program()
    with tempfile.TemporaryDirectory() as d:
        open(d + "/p.ax", "w").write(src); res = {}; n = 0
        for t, env in [("off", {"AX_DROPS": "0"}), ("on", {"AX_DROPS": "1"}), ("check", {"AX_DROPS": "check"})] + ([("llvm", {"AX_DROPS": "check", "AX_BACKEND": "llvm"})] if llvm else []):
            c, o = run([ROOT + "/scripts/ax", "build", "--native-only", "p.ax"], {**env, "AX_GC": "0", "AX_DROPS_SHOW": "1"}, d)
            if c != 0:
                if t == "off": return seed, src, None, {}, 0, o
                res[t] = ("nobuild", o[-600:]); continue
            n = max([n] + [int(x) for x in re.findall(r"sites with a drop: (\d+)", o)])
            res[t] = run(["./p"], {"LIM": "2000", "MEM": "1500000"}, d, 10)
        return seed, src, res.pop("off"), res, n, ""

if __name__ == "__main__":
    pos = [int(a) for a in sys.argv[1:] if not a.startswith("--")] + [None] * 3; opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[1:] if a.startswith("--"))
    seed, count, jobs = pos[0] or 1, pos[1] or 100, min(pos[2] or 6, 8)
    if "show" in opt: print(Gen(random.Random(seed)).program()); sys.exit()
    bad = lines = drops = no = died = 0; why = {}
    with cf.ThreadPoolExecutor(jobs) as pool:
        for s, src, want, res, n, w in pool.map(one, [(x, "llvm" in opt) for x in range(seed, seed + count)]):
            if want is None: no += 1; w = re.sub(r"\x1b\[[0-9;]*m", "", w); why.setdefault((re.findall(r"error.*|fallback.*", w) or [w])[0][:160], []).append(s); continue
            lines += want[1].count("\n"); drops += n; died += want[0] != 0
            red = [t for t, x in res.items() if x != want]
            if red:
                bad += 1
                if opt.get("keep"): os.makedirs(opt["keep"], exist_ok=True); open(f"{opt['keep']}/{s}.ax", "w").write(src)
                if bad <= 3:
                    print(f"RED seed {s} {red}: status {want[0]} without drops")
                    for t in red: print(f"  {t}: status {res[t][0]}, {next((i for i, (a, b) in enumerate(zip(want[1].split(chr(10)), res[t][1].split(chr(10)))) if a != b), 'shorter')} is the first other line; ends {res[t][1][-200:]!r}")
    for w, n in sorted(why.items(), key=lambda x: -len(x[1]))[:6]: print(f"not built ({len(n)}, seed {n[0]}): {w}")
    print(f"{count} programs, {lines} lines of output, {drops} sites with a drop, {no} not built, {died} end in an error, {bad} RED")
    if no * 4 > count: print("FAIL: more than a quarter of the programs were not built")
    sys.exit(bad > 0 or no * 4 > count)
