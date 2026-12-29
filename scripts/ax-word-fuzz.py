#!/usr/bin/env python3
"""Fuzz of arithmetic in 32 bits (ADR-0285): what llvm.ax finds out about ranges, words without a tag, rotates and four byte reads as one.
Each program is six functions of random `let`s over masks, shifts, rotates in five spellings, sums, products and reads from a text, called with
edge values and random ones. This script calculates the same with integers of any size and knows which calls must end the program: a number past
63 bits, a place outside of the text. Our own backend, LLVM and the interpreter must all answer that.

usage: ax-word-fuzz.py [seed] [programs] [jobs]"""
import concurrent.futures as cf, os, random, re, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LO, HI, M = -2**62, 2**62 - 1, 2**32 - 1
EDGE = [0, 1, -1, 2, 127, 128, 255, 256, 2**31 - 1, 2**31, 2**31 + 1, M - 1, M, M + 1, M + 2, 2**33 - 1, -2**31, -M, 2**61, HI, HI - 1, LO, LO + 1, -2]
TEXT = bytes(random.Random(7).randrange(1, 128) for _ in range(40))

class Ends(Exception): pass
def wrap(n): return (n - LO) % 2**63 + LO
def rot(x, n): x &= M; return (x >> n | x << (32 - n)) & M

# an expression is (text, function of the environment); every text has its own parentheses
def lit(n): return str(n) if n >= 0 else f"({n})" if n > LO else f"({LO + 1} - 1)"
def num(n): return lit(n), lambda e: n
def bits(o, a, b): f = {"&": lambda x, y: x & y, "|": lambda x, y: x | y, "^": lambda x, y: x ^ y}[o]; return f"({a[0]} {o} {b[0]})", lambda e: f(a[1](e), b[1](e))
def arith(o, a, b):
    f = {"+": lambda x, y: x + y, "-": lambda x, y: x - y, "*": lambda x, y: x * y}[o]
    def g(e):
        r = f(a[1](e), b[1](e))
        if not LO <= r <= HI: raise Ends
        return r
    return f"({a[0]} {o} {b[0]})", g
def shift(o, a, n): return f"({a[0]} {o} {n})", lambda e: wrap(a[1](e) << n) if o == "<<" else a[1](e) >> n
def mask(a, m=M): return bits("&", a, (hex(m), lambda e: m))
def read(at, k):
    def g(e):
        i = at[1](e) + k
        if not LO <= i <= HI or not 0 <= i < len(TEXT): raise Ends
        return TEXT[i]
    return f"ord(s[{at[0]} + {k}])", g

class Gen:
    def __init__(s, r): s.r = r; s.words, s.all = [], []
    def var(s, word=False): v = s.r.choice(s.words if word and s.words else s.all); return v, lambda e: e[v]
    def four(s):
        r = s.r; at = s.var() if r.random() < .3 else ("(i & 31)", lambda e: e["i"] & 31) if r.random() < .5 else ("i", lambda e: e["i"])
        k = r.choice([0, 0, 1, 4, 9]); ps = [(k + j, 24 - 8 * j) for j in range(4)]
        if r.random() < .4: ps = [(p, 24 - q) for p, q in ps]
        if r.random() < .15: a, b = r.sample(range(4), 2); ps[a], ps[b] = (ps[b][0], ps[a][1]), (ps[a][0], ps[b][1])      # another order: not one read
        if r.random() < .15: r.shuffle(ps)
        if r.random() < .1: ps[r.randrange(4)] = (k + r.randrange(6), r.choice([0, 8, 16, 24]))
        xs = [shift("<<", read(at, p), q) if q else read(at, p) for p, q in ps]
        t = xs[0]
        for x in xs[1:]: t = bits("|", t, x)
        return t
    def turn(s):
        r = s.r; v = s.var(True) if r.random() < .8 else s.var(); n = r.choice([1, 2, 7, 13, 16, 25, 31, r.randint(1, 31)]); k = r.random()
        if k < .4:
            a, b = shift(">>", v, n), shift("<<", v, 32 - n if r.random() < .9 else r.randint(1, 31))
            t = bits("|", *((a, b) if r.random() < .5 else (b, a)))
            return mask(t) if r.random() < .8 else t
        x = v if r.random() < .5 else s.ex(1); n = r.choice([n, n, n, 0, 32])
        if k < .6: return f"rotr32({x[0]}, {n})", lambda e: rot(x[1](e), n % 32)
        if k < .8: return f"rotl32({x[0]}, {n})", lambda e: rot(x[1](e), -n % 32)
        if k < .9: return f"mine({x[0]}, {n})", lambda e: rot(x[1](e), n % 32)
        c = s.var(); return f"rotr32({x[0]}, {c[0]} & 31)", lambda e: rot(x[1](e), c[1](e) & 31)
    def ex(s, d):
        r = s.r; k = r.random()
        if d == 0 or k < .1: return s.var(r.random() < .7) if r.random() < .8 else num(r.choice(EDGE + [r.randint(0, M), r.randint(0, 99)]))
        if k < .25: return mask(s.ex(d - 1), r.choice([M, M, M, M, 255, 65535, 2**31 - 1, 2**33 - 1, 2**40 - 1]))
        if k < .45: return bits(r.choice("&|^^"), s.ex(d - 1), s.ex(d - 1))
        if k < .60: return s.turn()
        if k < .75: return arith("+", s.ex(d - 1), s.ex(d - 1))
        if k < .80: return arith("-", s.ex(d - 1), s.ex(d - 1))
        if k < .85: return arith("*", s.ex(d - 1), num(r.choice([0, 1, 3, 5, 255, 65599, 2**30, 2**31])) if r.random() < .7 else s.ex(d - 1))
        if k < .93: return shift(r.choice(["<<", ">>", ">>"]), s.ex(d - 1), r.choice([0, 1, 3, 8, 24, 30, 31, 32, 33, 61, 62]))
        return s.four()
    # a function: its text, and what it answers
    def fn(s, k):
        r = s.r; s.words, s.all = [], ["x", "y", "i"]; out, steps = [], []; loop = r.random() < .3
        if loop: out.append("    var a := x & 0xffff_ffff\n    for j in 0..3 {"); steps.append(("a", mask(("x", lambda e: e["x"])))); s.all.append("a")
        for n in range(r.randint(2, 7)):
            e = s.ex(r.randint(1, 4)); word = r.random() < .75
            if word: e = mask(e)
            old = [v for v in s.all if v.startswith("v")]
            if old and r.random() < .3: v = r.choice(old); out.append(f"    {v} := {e[0]}")
            else: v = f"v{n}"; out.append(f"    var {v} := {e[0]}"); s.all.append(v)
            s.words = [w for w in s.words if w != v] + ([v] if word else []); steps.append((v, e))
        last = s.ex(2)
        if loop: a = mask(last) if r.random() < .8 else last; out += [f"    a := {a[0]}", "    }"]; body = steps[1:] + [("a", a)]; last = ("a", lambda e: e["a"])
        def go(x, y, i):
            e = {"x": x, "y": y, "i": i}
            for v, f in steps[:1] + body * 3 if loop else steps: e[v] = f[1](e)
            return last[1](e)
        return f"fn f{k}(s: Str, x: i64, y: i64, i: i64) -> i64 {{\n" + "\n".join(out) + f"\n    let z = {last[0]}\n    z\n}}\n", go

HEAD = """use std::bits::{rotl32, rotr32}
fn mine(a: i64, b: i64) -> i64 { let w = a & 0xffff_ffff  0xffff_ffff & (w >> b | w << (32 - b)) }
"""
def sh(cmd, env=None, t=120):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=t, env={**os.environ, **(env or {})}); return p.returncode, p.stdout, p.stderr

def one(seed):
    r = random.Random(seed); g = Gen(r); fs = [g.fn(k) for k in range(6)]; calls, want = [], []
    pick = lambda: r.choice([r.choice(EDGE), r.randint(0, M), r.randint(LO, HI)])
    for k, (t, go) in enumerate(fs):
        for _ in range(12):
            a = pick(), pick(), r.choice([0, 1, 3, 20, 27, 31, 36, 37, 39, 40, -1, -3, r.randint(0, 40), pick()])
            calls.append(f"f{k}(t, {', '.join(map(lit, a))})")
            try: want.append(str(go(*a)))
            except Ends: want.append("ends")
    text = "".join(f"\\x{b:02x}" for b in TEXT)
    src = HEAD + "".join(t for t, go in fs) + "fn main() -> i64 {\n    let t = \"" + text + "\"\n    let from = str_to_int(getenv(\"FROM\"))\n" \
        + "".join(f"    if from <= {n} {{ print(\"{n} ${{{c}}}\") }}\n" for n, c in enumerate(calls)) + "    0\n}\n"
    red = []
    with tempfile.TemporaryDirectory() as d:
        open(d + "/p.ax", "w").write(src)
        ways = [(b, [d + "/" + b]) for b in ("own", "llvm")] + [("interp", [ROOT + "/compiler/target/native/axc", "interp-run", d + "/p.ax"])]
        for name, cmd in ways:
            env = {"AX_STD_DIR": ROOT + "/lib/std", "AX_INTERP": "prep"}
            if name != "interp":
                q = sh([ROOT + "/scripts/ax", "build", "--native-only", d + "/p.ax", "-o", d + "/" + name], {"AX_BACKEND": name})
                if q[0]: red.append(f"{name}: not built: {(q[1] + q[2])[-600:]}"); continue
            at, got = 0, []
            while at < len(want):
                c, out, err = sh(cmd, {**env, "FROM": str(at)})
                got += [m[1] for m in re.finditer(r"^\d+ (-?\d+)$", out, re.M)]
                if c == 0 or len(got) >= len(want): break
                if not re.search("overflow|out of (range|bounds)|out-of-bounds|index", err + out): red.append(f"{name}: ended with {c} {err[-300:]}"); break
                got.append("ends"); at = len(got)
            for n, (w, q) in enumerate(zip(want, got + ["nothing"] * len(want))):
                if w != q: red.append(f"{name}: call {n} {calls[n]}: {q}, should be {w}"); break
    return seed, src, len(want), want.count("ends"), red

if __name__ == "__main__":
    a = [int(x) for x in sys.argv[1:4]] + [None] * 3
    seed, count, jobs = a[0] or 1, a[1] or 40, min(a[2] or 4, 16); bad = n = ends = 0
    with cf.ThreadPoolExecutor(jobs) as pool:
        for s, src, k, e, red in pool.map(one, range(seed, seed + count)):
            n += k; ends += e
            if red:
                bad += 1
                if bad <= 3: print(flush=True, *[f"RED seed {s}\n{src}" + "\n".join(red)])
    print(f"{count} programs, {n} calls on 3 engines, {ends} of them end the program; {bad} RED")
    sys.exit(bad > 0)
