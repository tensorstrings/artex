#!/usr/bin/env python3
"""Fuzz of `ax verify` on contracts with bit operators (ADR-0260). Each program is ten small functions with random bodies and
contracts, about half of them true, and four lemmas, which hold for integers of any size or not at all. The verdicts of the native solver are held against three others: the function and its contract
evaluated here on edge values and random ones; z3, asked by this script with an encoding of its own; and z3 as the compiler asks it
(`ax verify --oracle`). A PROVED with a counterexample, a REFUTED that z3 proves, or two engines that disagree is RED.

usage: ax-bits-fuzz.py [seed] [programs] [jobs]"""
import concurrent.futures as cf, os, random, re, shutil, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LO, HI, W = -2**62, 2**62 - 1, 320                         # W: wide enough for every number a contract makes here
BIT = {"&": "bvand", "|": "bvor", "^": "bvxor"}
PREC = {"|": 4, "^": 5, "&": 6, "<<": 7, ">>": 7, "+": 8, "-": 8, "*": 9, "/": 9, "%": 9}
WIDE = [2**62, 2**63 - 1, 2**63, 2**64, 2**64 + 5, -2**62 - 1, -2**63, -2**64 - 1, 2**90, -2**90 + 3, 3 * 2**62]
EDGE = [0, 1, -1, 2, -2, 3, 7, 8, 62, 63, 64, 255, 256, 2**31, 2**32 - 1, 2**32, 2**61, -2**61, HI, HI - 1, LO, LO + 1]

SKIP = re.compile("0..62|more than 63 bits")               # UNDECIDED because only such inputs break it
class Ends(Exception): pass                                # the program ends: a number past 63 bits, a count outside 0..62
def wrap(n): return (n - LO) % 2**63 + LO
def tdiv(a, b): q = abs(a) // abs(b); return q if (a < 0) == (b < 0) else -q
def cmp(o, a, b): return {"<": a < b, "<=": a <= b, ">": a > b, ">=": a >= b, "==": a == b, "!=": a != b}[o]

def ev(e, env, body):
    t = e[0]
    if t == "n": return e[1]
    if t == "v": return env[e[1]]
    if t == "~": return ~ev(e[1], env, body)
    if t == "if": return ev(e[2] if ev(e[1], env, body) else e[3], env, body)
    if t == "&&": return ev(e[1], env, body) and ev(e[2], env, body)
    if t == "||": return ev(e[1], env, body) or ev(e[2], env, body)
    a, b = ev(e[1], env, body), ev(e[2], env, body)
    if t in ("<", "<=", ">", ">=", "==", "!="): return cmp(t, a, b)
    if t in ("<<", ">>"):
        if not 0 <= b <= 62: raise Ends
        return wrap(a << b) if t == "<<" else a >> b
    r = {"&": lambda: a & b, "|": lambda: a | b, "^": lambda: a ^ b, "+": lambda: a + b, "-": lambda: a - b, "*": lambda: a * b,
         "/": lambda: tdiv(a, b), "%": lambda: a - b * tdiv(a, b)}[t]()
    if body and not LO <= r <= HI: raise Ends
    return r

def tx(e, up=0):
    t = e[0]
    if t == "n": return str(e[1]) if e[1] >= 0 else f"({e[1]})" if e[1] > LO else f"({LO + 1} - 1)"
    if t == "v": return e[1]
    if t == "~": return "~" + tx(e[1], 10)
    if t == "if": return f"if {tx(e[1])} {{ {tx(e[2])} }} else {{ {tx(e[3])} }}"
    p = PREC.get(t, {"||": 1, "&&": 2}.get(t, 3))
    s = f"{tx(e[1], p)} {t} {tx(e[2], p + 1)}"
    return f"({s})" if p < up else s

# (text, what holds when it does not end)
def bv(n): return f"(_ bv{n % 2**W} {W})"
def sm(e, body):
    t = e[0]
    if t == "n": return bv(e[1]), "true"
    if t == "v": return e[1], "true"
    a, p = sm(e[1], body)
    if t == "~": return f"(bvnot {a})", p
    b, q = sm(e[2], body)
    if t == "if": c, r = sm(e[3], body); return f"(ite {a} {b} {c})", f"(and {p} (ite {a} {q} {r}))"
    if t in ("&&", "||"): return f"({'and' if t == '&&' else 'or'} {a} {b})", f"(and {p} {q})"
    ok = f"(and {p} {q})"
    if t in ("<", "<=", ">", ">="): return f"({'bvslt' if t == '<' else 'bvsle' if t == '<=' else 'bvsgt' if t == '>' else 'bvsge'} {a} {b})", ok
    if t == "==": return f"(= {a} {b})", ok
    if t == "!=": return f"(distinct {a} {b})", ok
    if t in ("<<", ">>"):
        r = f"((_ sign_extend {W - 63}) ((_ extract 62 0) (bvshl {a} {b})))" if t == "<<" else f"(bvashr {a} {b})"
        return r, f"(and {ok} (bvsle {bv(0)} {b}) (bvsle {b} {bv(62)}))"
    r = f"({BIT.get(t) or {'+': 'bvadd', '-': 'bvsub', '*': 'bvmul', '/': 'bvsdiv', '%': 'bvsrem'}[t]} {a} {b})"
    return r, f"(and {ok} (bvsle {bv(LO)} {r}) (bvsle {r} {bv(HI)}))" if body and t in "+-*/" else ok

class Gen:
    def __init__(s, r): s.r = r
    def num(s): r = s.r; return ("n", r.choice([0, 1, 2, 3, 5, 7, 8, 15, 16, 31, 63, 255, 256, 1023, 65535, 2**32 - 1, 2**32, HI, LO, -1, -2, -8, r.randint(-99, 99)]))
    def count(s, vs): return ("n", s.r.choice([0, 1, 2, 3, 4, 7, 8, 16, 31, 32, 33, 61, 62, 63, -1])) if s.r.random() < .75 else ("v", s.r.choice(vs))
    def ex(s, d, vs):
        r = s.r; k = r.random()
        if d == 0 or k < .12: return ("v", r.choice(vs)) if r.random() < .75 else s.num()
        if k < .57: return (r.choice("&|^"), s.ex(d-1, vs), s.ex(d-1, vs))
        if k < .67: return (r.choice(["<<", ">>"]), s.ex(d-1, vs), s.count(vs))
        if k < .73: return ("~", s.ex(d-1, vs))
        if k < .87: return (r.choice("+-"), s.ex(d-1, vs), s.ex(d-1, vs))
        if k < .91: return ("*", s.ex(d-1, vs), ("n", r.choice([2, 3, 4, 5, -1, -3, 10, 256])))
        return (r.choice("/%"), s.ex(d-1, vs), ("n", r.choice([1, 2, 3, 4, 7, 16, 1000, -1, -2, -5, HI, LO])))
    # the same number said in another way, now and then a wrong one
    def same(s, e):
        r = s.r; t = e[0]
        if t in "nv": return e if r.random() < .9 else ("~", ("~", e)) if r.random() < .7 else s.num()
        a = s.same(e[1]); b = None if len(e) < 3 else e[2] if t in "/%" else s.same(e[2])
        if r.random() < .4: return (t, a) if b is None else (t, a, b)
        if r.random() < .04: return (r.choice("&|^+-"), a, b or a)
        N = lambda n: ("n", n)
        if t == "~": return r.choice([("-", ("-", N(0), a), N(1)), ("^", a, N(-1)), ("-", N(-1), a)])
        if t == "&": return r.choice([("~", ("|", ("~", a), ("~", b))), ("-", ("+", a, b), ("|", a, b)), ("&", b, a)])
        if t == "|": return r.choice([("~", ("&", ("~", a), ("~", b))), ("+", ("^", a, b), ("&", a, b)), ("|", b, a)])
        if t == "^": return r.choice([("-", ("|", a, b), ("&", a, b)), ("|", ("&", a, ("~", b)), ("&", ("~", a), b)), ("^", b, a)])
        if t == "+": return r.choice([("+", ("^", a, b), ("*", ("&", a, b), N(2))), ("+", b, a)])
        if t == "-": return ("+", ("+", a, ("~", b)), N(1))
        if t == "<<" and b[0] == "n" and 0 <= b[1] <= 5: return ("*", a, N(2 ** b[1]))
        if t == ">>" and b[0] == "n" and 0 <= b[1] <= 8: k = 2 ** b[1]; return ("/", ("-", a, ("&", a, N(k - 1))), N(k))
        return (t, a, b)
    def fn(s):
        r = s.r; vs = ["x", "y", "n"][:r.randint(1, 3)]; pre = []
        for v in vs:
            k = r.random()
            if v == "n" and k < .7: pre.append(("&&", ("<=", ("n", 0), ("v", v)), ("<=", ("v", v), ("n", r.choice([8, 62, 62, 63])))))
            elif k < .3: pre.append((r.choice([">=", "<="]), ("v", v), s.num()))
            elif k < .4: pre.append(("&&", ("<=", ("n", 0), ("v", v)), ("<=", ("v", v), ("n", r.choice([1, 9, 255, 2**31])))))
            else: pre.append(None)
        body = s.ex(r.randint(1, 3), vs); R = ("v", "result"); k = r.random()
        if r.random() < .15: body = ("if", (r.choice(["<", "<=", "==", "!=", ">"]), s.ex(1, vs), s.num()), body, s.ex(2, vs)); k = .5 + k / 2
        seen = [q for q in (run(vs, pre, body, i) for i in s.inputs(vs, 60)) if q is not None]
        if k < .5: post = (r.choice(["==", "==", "==", "<=", ">="]), R, s.same(body))
        elif k < .8 and seen: post = ("&&", ("<=", ("n", min(min(seen) + r.choice([0, 0, 0, 1]), HI)), R), ("<=", R, ("n", r.choice([max(seen), max(seen), max(HI >> r.randint(0, 61), max(seen))]))))
        elif k < .9: post = (r.choice(["==", "!="]), ("&", R, ("n", r.choice([1, 2, 7, 8, LO]))), ("n", r.choice([0, 0, 1])))
        else: post = ("||", (r.choice(["<=", ">="]), R, s.ex(1, vs)), (r.choice(["<", "!="]), ("v", vs[0]), s.num()))
        return vs, pre, body, post
    def lemma(s):
        vs = ["x", "y"][:s.r.randint(1, 2)]; e = s.ex(s.r.randint(1, 2), vs)
        pre = [("&&", ("<=", ("n", s.r.choice([0, -5, LO])), ("v", v)), ("<=", ("v", v), ("n", s.r.choice([9, 255, HI])))) if s.r.random() < .25 else None for v in vs]
        if s.r.random() < .3:                              # a name past the edge of 63 bits, and what its low bits say then
            pre = [(s.r.choice(["<", "<=", ">", ">="]), ("v", v), ("n", s.r.choice([HI, HI, LO, LO, 0, HI - 1, LO + 1]))) for v in vs]
            low = ("<<", s.r.choice([("v", "x"), ("v", "x"), s.ex(1, vs)]), ("n", s.r.choice([0, 0, 0, 1, 2, 61, 62])))
            low = s.r.choice([low, low, (s.r.choice("&|^"), low, s.ex(1, vs)), (">>", low, ("n", s.r.choice([1, 61, 62])))])
            return vs, pre, None, (s.r.choice(["<", "<=", ">", ">=", "!=", "=="]), low, s.r.choice([("n", 0), ("n", 0), ("n", -1), s.num(), s.ex(1, vs)]))
        if s.r.random() < .3: return vs, pre, None, s.r.choice([("<=", e, ("n", HI)), (">=", e, ("n", LO))])   # true of 63 bits only
        return vs, pre, None, (s.r.choice(["==", "==", "==", "<=", ">="]), e, s.same(e))
    def inputs(s, vs, k, wide=False):
        r = s.r; one = lambda: r.choice([r.choice(WIDE), r.randint(-2**80, 2**80), r.choice(EDGE)] if wide and r.random() < .6 else [r.choice(EDGE), r.randint(-9, 70), r.randint(LO, HI), r.randint(LO, HI) >> r.randint(1, 60)])
        return [{v: one() for v in vs} for _ in range(k)] + ([{"x": e} for e in EDGE] if len(vs) == 1 else [])

def run(vs, pre, body, i):
    if not all(ev(p, i, False) for p in pre if p): return None
    if body is None: return 0
    try: return ev(body, i, True)
    except Ends: return None
def broken(f, i):                                          # does the input break the contract?
    vs, pre, body, post = f; q = run(vs, pre, body, i)
    if q is None: return False
    try: return not ev(post, {**i, "result": q}, False)
    except Ends: return False                              # nothing is said about such a contract
def sh(cmd, env=None, t=600):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=t, env={**os.environ, **(env or {})}); return p.stdout + p.stderr

def ask(f, d):                                             # is there an input that breaks it? "sat", "unsat" or neither
    vs, pre, body, post = f; b, ok = sm(body or ("n", 0), True); q, okq = sm(post, False)
    n = 63 if body else 96                                 # a lemma's names can be any integer; 96 bits stand for that
    t = "".join(f"(declare-const {v}0 (_ BitVec {n}))(define-fun {v} () (_ BitVec {W}) ((_ sign_extend {W - n}) {v}0))\n" for v in vs)
    t += "".join(f"(assert {sm(p, False)[0]})\n" for p in pre if p)
    t += f"(define-fun result () (_ BitVec {W}) {b})\n(assert {ok})\n(assert {okq})\n(assert (not {q}))\n(check-sat)\n"
    open(d + "/q.smt2", "w").write(t)
    return sh(["z3", "-T:10", "-memory:2000", d + "/q.smt2"]).split("\n")[0]

def one(seed):
    g = Gen(random.Random(seed)); fs = [g.fn() for _ in range(10)] + [g.lemma() for _ in range(4)]
    src = "".join(f"{'fn' if body else 'lemma'} f{k}({', '.join(v + ': i64' + (' where ' + tx(p) if p else '') for v, p in zip(vs, pre))}){' -> i64' * bool(body)} where {tx(post)} {{ {tx(body) if body else ''} }}\n" for k, (vs, pre, body, post) in enumerate(fs)) + "fn main() -> i64 { 0 }\n"
    n = {k: 0 for k in ("proved", "refuted", "range", "open", "runs", "z3", "z3none", "missed", "pairs")}; red = []
    with tempfile.TemporaryDirectory() as d:
        open(d + "/p.ax", "w").write(src)
        out = sh([ROOT + "/scripts/ax", "verify", "--no-z3", d + "/p.ax"])
        got = {m[1]: m[2] for m in re.finditer(r"(?:refine|lemma) +(f\d+): .* — ([A-Z][^\n]*)", out)}
        if len(got) != len(fs) or "INTERNAL" in out: red.append(f"no verdicts, or an internal error:\n{out[-1500:]}")
        for k, f in enumerate(fs):
            v = got.get(f"f{k}", ""); w = v.split(" ")[0]; ins = g.inputs(f[0], 400, not f[2]); n["runs"] += len(ins)
            hit = next((i for i in ins if broken(f, i)), None)
            n["proved" if w == "PROVED" else "refuted" if w == "REFUTED" else "range" if SKIP.search(v) else "open"] += 1
            z = ask(f, d) if shutil.which("z3") else "none"
            n["z3" if z in ("sat", "unsat") else "z3none"] += 1
            if hit and z == "unsat": red.append(f"f{k}: this script is wrong: z3 says it holds, but not for {hit}")
            if os.environ.get("SHOW") and w == "UNDECIDED" and not SKIP.search(v): print(z, src.split("\n")[k], v)
            if w == "PROVED" and (hit or z == "sat"): red.append(f"f{k}: PROVED, but {hit or 'z3 has a counterexample'}")
            if w == "REFUTED" and z == "unsat": red.append(f"f{k}: REFUTED, but z3 proves it")
            if SKIP.search(v) and (hit or z == "sat"): n["missed"] += 1; os.environ.get("SHOW") and print("missed", hit, src.split("\n")[k])
        if shutil.which("z3"):
            for l in sh([ROOT + "/scripts/ax", "verify", "--oracle", d + "/p.ax"]).split("\n"):
                c = l.split("\t")
                if c[0] != "oracle" or len(c) < 5: continue
                n["pairs"] += "U" not in c[2:4] and "-" not in c[2:4]
                if {c[2], c[3]} == {"P", "R"} or c[4] == "REJECTED": red.append(l)
    return seed, src, n, red

if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 60, min(a[2] or 4, 16); bad = 0; tot = {}
    with cf.ThreadPoolExecutor(jobs) as pool:
        for s, src, n, red in pool.map(one, range(seed, seed + count)):
            for k in n: tot[k] = tot.get(k, 0) + n[k]
            if red:
                bad += 1
                if bad <= 4: print(flush=True, *[f"RED seed {s}\n{src}" + "\n".join(red)])
    print(f"{count * 14} contracts: {tot['proved']} proved, {tot['refuted']} refuted, {tot['range']} broken only by a run that ends or a number past 63 bits "
          f"({tot['missed']} of them by others too), {tot['open']} open; {tot['runs']} runs, {tot['z3']} answers of z3, {tot['pairs']} pairs of engines; {bad} RED")
    if tot["open"] * 5 > count * 14: print("FAIL: more than a fifth of the contracts are open")
    sys.exit(bad > 0 or tot["open"] * 5 > count * 14)
