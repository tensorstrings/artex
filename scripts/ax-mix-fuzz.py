#!/usr/bin/env python3
"""ax-mix-fuzz: random well-typed programs in which features meet: names that collide on purpose, closures, loops with
early exits, var state, ints beside floats, Dyn, generics, structures, effects, handlers and several modules (artex-hon0).

Each program runs natively with our own backend, natively with LLVM and in the interpreter, every third one natively with
the collector too. Two copies of it must print the same: one in which every local has a fresh name (artex-9g6l), one in
which some expressions stand in a lambda that is called at once, or in a `let` of their own. A difference in output, exit
status or error message, a crash of the compiler, and a program that `ax check` accepts and a tier refuses are failures.

usage: ax-mix-fuzz.py [seed] [programs] [jobs] [options]
  --seconds=N   stop after N seconds            --reduce    shrink each failure (written beside it as small/)
  --keep=DIR    where failures go               --show      print the program of [seed] and stop
  --own-only    without LLVM                    --refused   print why programs were refused"""
import random, re, subprocess as S, sys, os, tempfile, shutil, time, resource
from collections import Counter
from concurrent.futures import ThreadPoolExecutor, as_completed
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AXC = R + "/compiler/target/native/axc"
pos = [a for a in sys.argv[1:] if not a.startswith("--")]
opt = dict((a[2:].split("=", 1) + [""])[:2] for a in sys.argv[1:] if a.startswith("--"))
seed, count, jobs = [int(a) for a in pos + ['1', '100', '4'][len(pos):]]

# ── types: 'i' i64, 'f' f64, 'g' f32, 'b' Bool, 's' Str, ('L',t), ('D',t), ('T',(t,..)), ('F',(args),ret), ('S',name),
# ('E',name), ('B',t) Box[t], ('O',t) Opt[t], ('Y',t) a Dyn that holds a t
BASE = {'i': 'i64', 'f': 'f64', 'g': 'f32', 'b': 'Bool', 's': 'Str'}
def ty(t):
    if t in BASE: return BASE[t]
    k = t[0]
    if k == 'L': return f"List[{ty(t[1])}]"
    if k == 'D': return f"Dict[Str, {ty(t[1])}]"
    if k == 'T': return "(" + ", ".join(ty(x) for x in t[1]) + ")"
    if k == 'F': return "(" + ", ".join(ty(x) for x in t[1]) + ") -> " + ty(t[2])
    if k in 'SE': return t[1]
    if k == 'B': return f"Box[{ty(t[1])}]"
    if k == 'O': return f"Opt[{ty(t[1])}]"
    return "Dyn"
def has_fn(t):   # a function somewhere inside: such a value is not printed or compared
    return isinstance(t, tuple) and (t[0] == 'F' or any(has_fn(x) for y in t[1:] for x in (y if isinstance(y, tuple) and y and not isinstance(y[0], str) else [y])))

# Names are written as tokens: a local is \x01id:name\x02, a struct pattern's short form \x03id:field\x04, an expression
# that may be wrapped \x05kind \x06. `render` turns them into text.
PLAIN = ["x", "y", "n", "i", "acc", "a", "k", "v", "r", "s"]
OPNAMES = ["ask", "tell", "flip", "raise", "peek", "bad", "tick"]
METHODS = ["area", "tag", "label", "add", "zero"]
BUILTINS = ["len", "get", "push", "max", "min", "abs", "itof", "ftoi", "to_str", "keys", "set", "has", "insert", "sqrt", "list", "ord",
            "concat", "dict", "floor", "get_or", "clamp", "print", "bool_to_int", "wrapping_add", "substr", "chr", "pow", "str_to_int"]
STDFN = ["map", "filter", "fold", "sort", "reverse", "append"]
FNAMES = ["at", "go", "mix", "txt", "fl", "pick", "mk", "run", "f", "g", "h", "step", "wt", "sum", "loop", "body", "val", "dyn"]

def render(src, rename=False, wrap=None):
    if rename:
        src = re.sub("\x01(\\d+):(\\w+)\x02", r"v\1_", src)
        src = re.sub("\x03(\\d+):(\\w+)\x04", r"\2: v\1_", src)
    else:
        src = re.sub("[\x01\x03]\\d+:(\\w+)[\x02\x04]", r"\1", src)
    if wrap is None: return re.sub("[\x05\x06][cb]?", "", src)
    n = [0]
    def one(m):
        n[0] += 1; k, e = m.group(1), m.group(2); c = wrap.random()
        if c < .3: return e
        if k == 'c' and c < .65: return f"(fn() => {e})()"
        return f"({{ let w{n[0]}_ = {e}  w{n[0]}_ }})"
    was = ""
    while was != src: was = src; src = re.sub("\x05([cb])([^\x05\x06]*)\x06", one, src)
    return re.sub("[\x05\x06][cb]?", "", src)

class Local:
    def __init__(s, id, name, t, var=False, locked=False, fresh=False):
        s.id, s.name, s.t, s.var, s.locked, s.fresh = id, name, t, var, locked, fresh
    def __str__(s): return f"\x01{s.id}:{s.name}\x02"

class Ctx:
    """What is in scope at a point of a body."""
    def __init__(s, effs=(), ret=None):
        s.scope = []; s.effs = frozenset(effs); s.mult = 1; s.loop = False; s.ret = ret
        s.lam = 0       # locals before this index that are `var` cannot be used: we are in a lambda
        s.asg = 0       # those before this one cannot be assigned: the body may run more than once
        s.grow = True   # pushing onto a list is fine here
        s.flips = [0]   # multi-shot operations this body may still perform
        s.top = 10**9   # functions with a lower number may be called
        s.hole = 0      # how many `${ }` we are in
    def sub(s, **kw):
        c = Ctx.__new__(Ctx); c.__dict__.update(s.__dict__); c.scope = list(s.scope); c.__dict__.update(kw); return c
    def lambda_(s, **kw):
        a = dict(lam=len(s.scope), effs=frozenset(), ret=None, loop=False, mult=s.mult * 4, flips=[0]); a.update(kw); return s.sub(**a)
    def last(s):
        d = {}
        for i, l in enumerate(s.scope): d[l.name] = (i, l)
        return d
    def usable(s): return [l for i, l in s.last().values() if not (l.var and i < s.lam)]
    def free(s, name): return all(l.name != name for l in s.scope)

class Fn:
    def __init__(s, name, params, ret, effs, cost, mod=None, generic=False, flips=0, dyn=False, defaults=0):
        s.name, s.params, s.ret, s.effs, s.cost, s.mod, s.flips, s.dyn, s.defaults = name, params, ret, effs, cost, mod, flips, dyn, defaults

class Gen:
    def __init__(g, s):
        g.r = random.Random(s); g.n = 0; g.hits = Counter(); g.cost = 0; g.varuse = 0; g.effuse = 0
        g.fns = []; g.decl = []; g.mod = None
        r = g.r
        g.multi = r.random() < .25
        g.std = r.random() < .5
        g.names = r.sample(PLAIN, 5) + r.sample(FNAMES, 5) + r.sample(OPNAMES, 2) + r.sample(BUILTINS, 4) + r.sample(METHODS, 1) + r.sample(STDFN, 1)
        g.fnames = [x for x in g.names if x in FNAMES] + r.sample(PLAIN, 2) + r.sample(FNAMES, 4)
        g.size = r.choice([0, 0, 0, 1, 1, 2, 3])
        g.fnames = list(dict.fromkeys(g.fnames)); r.shuffle(g.fnames)
    def hit(g, *f): g.hits.update(f)
    def ch(g, xs): return g.r.choice(xs)
    def p(g, x): return g.r.random() < x
    def pickw(g, c):
        ks = [k for k, w in c if w > 0]; return g.r.choices(ks, [w for k, w in c if w > 0])[0]

    # ── names
    def bind(g, c, t, var=False, locked=False, fresh=False, name=None, param=False):
        rebound = {l.name for l in c.scope[c.lam if param else 0:] if l.var}     # only a parameter of a lambda may have the name of a `var`
        if t[0] == 'F' and not name and g.p(.5):       # a closure with the name of a function that returns something else
            o = [f.name for f in g.fns if f.ret != t[2]]
            if o: name = g.ch(o)
        if name in rebound: name = None
        for _ in range(9):
            if name: break
            name = g.ch(g.names); name = None if name in rebound else name
        g.n += 1; name = name or f"u{g.n}"
        l = Local(g.n, name, t, var, locked, fresh)
        if not c.free(name): g.hit("shadows an outer local")
        if name in BUILTINS: g.hit("local named as a builtin")
        if any(f.name == name for f in g.fns): g.hit("local named as a function")
        if name in OPNAMES and any(name == o for e in g.effects for o in e['ops']): g.hit("local named as an operation")
        if name in METHODS: g.hit("local named as a method")
        if name in STDFN: g.hit("local named as a library function")
        c.scope.append(l); return l
    def bi(g, c, name): return c.free(name)

    # ── types
    def scalar(g): return g.ch(['i', 'i', 'i', 'f', 'f', 'b', 's', 's'])
    def rty(g, d=2):
        r = g.r.random()
        if d <= 0 or r < .55: return g.scalar()
        k = g.pickw([('L', 5), ('D', 1.5), ('T', 1.5), ('S', 3), ('E', 3), ('B', 1), ('O', 2), ('Y', 3), ('F', 2)])
        if k == 'L': return ('L', g.rty(d - 1) if g.p(.4) else g.scalar())
        if k == 'D': return ('D', g.scalar())
        if k == 'T': return ('T', tuple(g.scalar() for _ in range(g.ch([2, 2, 3]))))
        if k == 'S': return ('S', g.ch(list(g.structs)))
        if k == 'E': return ('E', g.ch(list(g.enums)))
        if k == 'B': return ('B', g.scalar())
        if k == 'O': return ('O', g.scalar())
        if k == 'Y': return ('Y', g.ch(['i', 'f', 's', 'b', ('L', 'i')]))
        return ('F', tuple(g.scalar() for _ in range(g.ch([1, 1, 1, 2]))), g.scalar())

    # ── expressions
    def expr(g, t, c, d):
        v0, e0 = g.varuse, g.effuse
        if c.asg < len(c.scope) or c.ret: c = c.sub(asg=len(c.scope), ret=None)      # an assignment and a `return` are statements
        e = g.expr0(t, c, d)
        if d > 0 and g.p(.12) and t != 'g' and not (isinstance(t, tuple) and t[0] == 'F'):
            k = 'c' if (v0, e0) == (g.varuse, g.effuse) else 'b'
            return f"\x05{k}{e}\x06"
        return e
    def use(g, l):
        if l.var: g.varuse += 1
        return str(l)
    def expr0(g, t, c, d):
        us = c.usable(); same = [l for l in us if l.t == t or (t == 'f' and l.t == 'g')]
        if d <= 0 or g.p(.18):
            if same and g.p(.8): return g.use(g.ch(same))
            return g.leaf(t, c)
        if same and g.p(.25): return g.use(g.ch(same))
        if g.p(.3) and any(l.t[0] == 'F' and l.t[2] == t for l in us): return g.x_local(t, c, d - 1)
        opts = [('own', 9), ('if', 1.5), ('block', .7), ('match', 1.6), ('call', 4), ('local', 5), ('lam', .8), ('generic', 1.3), ('get', 1.8),
                ('with', 1.6), ('try', .9), ('run', 1.6), ('op', 2.5), ('cast', 1.0), ('method', 1.3)]
        for _ in range(4):
            k = g.pickw(opts); e = getattr(g, 'x_' + k)(t, c, d - 1)
            if e is not None: return e
        return g.leaf(t, c)
    def lit(g, t):
        r = g.r
        if t == 'i':
            if g.p(.02): g.hit("edge integers"); return g.ch(["4611686018427387903", "(-4611686018427387903)", "4611686018427387904 / 2".replace("4611686018427387904", "4611686018427387902")])
            n = r.randrange(-4, 12); return str(n) if n >= 0 else f"({n})"
        if t in 'fg': x = g.ch([0.5, 1.5, 2.0, 0.25, 3.75, 10.0, 0.1, 1.0]); return f"({-x})" if g.p(.15) else str(x)
        if t == 'b': return g.ch(["true", "false"])
        if t == 's': return g.ch(['"a"', '"bc"', '""', '"xyz"', '"k1"', '"7"'])
    def leaf(g, t, c):
        if t in BASE:
            if t == 'i' and g.consts and g.p(.12): g.hit("constants"); return g.ch(g.consts)
            return g.lit(t)
        k = t[0]; L = lambda x: g.leaf(x, c)
        if k == 'L':
            n = g.r.randrange(1, 4); return g.listlit([g.expr(t[1], c, 0) for _ in range(n)])
        if k == 'D': return "{" + ", ".join(f'"{x}": {g.expr(t[1], c, 0)}' for x in g.r.sample(["a", "bc", "k1"], g.r.randrange(1, 3))) + "}"
        if k == 'T': return "(" + ", ".join(g.expr(x, c, 0) for x in t[1]) + ")"
        if k == 'S': return g.mkstruct(t[1], c, 0)
        if k == 'E': return g.mkenum(t[1], c, 0)
        if k == 'B': return f"Box(len: {g.expr(t[1], c, 0)}, n: {g.expr('i', c, 0)})"
        if k == 'O': return "Non" if g.p(.2) else f"Yes({g.expr(t[1], c, 0)})"
        if k == 'Y':
            return f"dy_({g.expr(t[1], c, 0)})"
        if k == 'F': return g.lam(t, c, 1)
    def mkstruct(g, n, c, d):
        fs = g.structs[n]
        if g.p(.25): return f"{n}(" + ", ".join(g.expr(t, c, d) for _, t in fs) + ")"
        fs = list(fs); g.r.shuffle(fs)
        if d > 0 and len(fs) > 1 and g.p(.3):
            g.hit("struct update"); keep = fs[:-1]; return f"{n}(" + ", ".join(f"{f}: {g.expr(t, c, d)}" for f, t in keep) + f", ..{g.expr(('S', n), c, d - 1)})"
        return f"{n}(" + ", ".join(f"{f}: {g.expr(t, c, d)}" for f, t in fs) + ")"
    def mkenum(g, n, c, d):
        v, ps = g.ch(g.enums[n]); fs = g.vfields.get(v)
        if fs and g.p(.6): g.hit("variant built by name"); q = list(zip(fs, ps)); g.r.shuffle(q); return f"{v}({', '.join(f'{f}: {g.expr(t, c, d)}' for f, t in q)})"
        return f"{v}({', '.join(g.expr(t, c, d) for t in ps)})" if ps else v
    def lam(g, t, c, d, effs=False):
        """a function value of type t"""
        if d > 0 and not effs:
            fs = [f for f in g.callable(c) if tuple(p.t for p in f.params) == t[1] and f.ret == t[2] and not f.effs and f.cost < 60 and not f.mod and not f.defaults]
            if fs and g.p(.4): g.hit("function name as a value"); return g.ch(fs).name
        k = c.lambda_(effs=c.effs if effs else frozenset(), flips=[0]); ps = []
        g.hit("lambda")
        for a in t[1]:
            taken = {l.name for l in k.scope[len(c.scope):]}; nm = g.ch([x for x in g.names if x not in taken])
            if g.p(.6): l = g.bind(k, a, param=True, name=nm); ps.append(f"{l}: {ty(a)}")
            else: l = g.bind(k, ('Y', a), param=True, name=nm); ps.append(str(l)); g.hit("untyped lambda parameter")
        if g.p(.25):
            k.ret = t[2]; b = g.block(t[2], k, max(d, 1), n=2)
            return f"fn({', '.join(ps)}) => {b}"
        return f"fn({', '.join(ps)}) => {g.expr(t[2], k, d)}"
    def callable(g, c): return [f for f in g.fns if (f.mod == g.mod or f.mod is None or f.pub) and (c.free(f.name) or f.mod != g.mod)]
    def x_own(g, t, c, d):
        if isinstance(t, tuple): return getattr(g, 't_' + t[0])(t, c, d)
        return getattr(g, 't_' + t)(c, d)
    def t_i(g, c, d):
        E = lambda t='i': g.expr(t, c, d)
        k = g.r.randrange(19)
        if k <= 1: return f"({E()} + {E()})"
        if k == 2: return f"({E()} - {E()})"
        if k == 3: return f"({E()} * {E()} % 1009)"
        if k == 4: return f"({E()} {g.ch('/%')} {g.ch(['2', '3', '7', '(-3)'] + ([E()] if g.p(.1) else []))})"
        if k == 5 and g.bi(c, "len"): return f"len({E(g.ch(['s', ('L', 'i'), ('L', 's'), ('L', 'f')]))})"
        if k == 6 and g.bi(c, "bool_to_int"): return f"bool_to_int({E('b')})"
        if k == 7 and g.bi(c, "ftoi") and g.bi(c, "clamp"): g.hit("float to int"); return f"ftoi(clamp({E('f')}, -1000.0, 1000.0))"
        if k == 8 and g.bi(c, "abs"): return f"abs({E()})"
        if k == 9:
            m = g.ch(["min", "max"])
            if g.bi(c, m): return f"{m}({E()}, {E()})"
        if k == 10:
            m = g.ch(["wrapping_add", "wrapping_mul", "wrapping_sub"])
            if g.bi(c, m): g.hit("wrapping"); return f"({m}({E()}, {E()}) % 1009)"
        if k == 11 and g.bi(c, "ord"): return f'ord({E("s")} + "q")' if g.p(.5) else f'ord(({E("s")} + "q")[0])'
        if k == 12 and g.std and g.bi(c, "fold") and c.mult < 60:
            g.hit("fold"); k2 = c.lambda_(effs=c.effs); a = g.bind(k2, ('Y', 'i')); x = g.bind(k2, ('Y', 'i'))
            if a.name == x.name: return None
            return f"(fold({g.expr(('L', 'i'), c, d)}, {E()}, fn({a}, {x}) => {g.expr('i', k2, d)}) as i64)"
        if k == 13 and c.free("u8_"): g.hit("narrow integers"); return f"u8_({E()} % 100 + 110)"
        if k == 14 and g.bi(c, "str_to_int"): return f"str_to_int({E('s')})"
        if k == 15: return f"(-{E()})"
        if k >= 17:
            g.hit("bit operators"); o = g.ch(["&", "|", "^", "<<", ">>", "~"])
            if o == "~": return f"(~{E()})"
            if o in ("<<", ">>"): return f"({E()} {o} {g.ch(['0', '1', '5', '62', f'({E()} & 31)'])}" + (" >> 40)" if o == "<<" else ")")
            return f"({E()} {o} {E()})"
        return f"({E()} + {E()})"
    def t_f(g, c, d):
        E = lambda t='f': g.expr(t, c, d)
        k = g.r.randrange(12)
        if k <= 1: return f"({E()} {g.ch('+-*')} {E()})"
        if k == 2: return f"({E()} / {g.ch(['2.0', '4.0', E()])})"
        if k in (3, 4): g.hit("int beside float"); return f"({E('i')} {g.ch('+-*')} {E()})"
        if k == 5: g.hit("int beside float"); return f"({E()} {g.ch('+-*/')} {E('i')})"
        if k in (6, 7) and g.bi(c, "itof"): return f"itof({E('i')})"
        if k == 8 and g.bi(c, "sqrt") and g.bi(c, "abs"): return f"sqrt(abs({E(g.ch('fi'))}))"
        if k == 9:
            m = g.ch(["min", "max"])
            if g.bi(c, m): g.hit("int beside float"); return f"{m}({E()}, {E(g.ch('ffi'))})" if g.p(.5) else f"{m}({E('i')}, {E()})"
        if k == 10 and g.bi(c, "floor"): return f"floor({E(g.ch('fi'))})"
        if k == 11 and c.free("arr_"): g.hit("f32 array"); return f"arr_({E('g')}, {E('g')})[{g.r.randrange(3)}]"
        return f"({E()} + {E()})"
    def t_g(g, c, d): return g.lit('g')
    def t_b(g, c, d):
        E = lambda t='b': g.expr(t, c, d)
        k = g.r.randrange(9)
        if k <= 2: t = g.ch(['i', 'i', 'f']); return f"({E(t)} {g.ch(['<', '<=', '>', '>=', '==', '!='])} {E(t)})"
        if k == 3: g.hit("int beside float"); return f"({E('i')} {g.ch(['<', '>=', '=='][:2])} {E('f')})"
        if k == 4: return f"({E()} {g.ch(['&&', '||'])} {E()})"
        if k == 5: return f"(!{E()})"
        if k == 6:
            t = g.ch(['s', ('S', g.ch(list(g.structs))), ('E', g.ch(list(g.enums))), 'b', ('L', 'i'), ('O', 'i'), ('T', ('i', 's'))])
            if t not in BASE: g.hit("structural equality")
            if t == ('S', 'Vec2') : t = 's'
            return f"({E(t)} {g.ch(['==', '!='])} {E(t)})"
        if k == 7 and g.bi(c, "has"): return f"has({E(('D', 'i'))}, {E('s')})"
        return f"({E('s')} {g.ch(['<', '>='])} {E('s')})"
    def t_s(g, c, d):
        E = lambda t='s': g.expr(t, c, d)
        k = g.r.randrange(9)
        if k <= 3:
            if c.hole > 2 or c.hole and g.p(.4): return g.lit('s')
            n = g.ch([1, 1, 2]); g.hit("interpolation", *(["string in a hole"] if c.hole else [])); c = c.sub(hole=c.hole + 1); E = lambda t='s': g.expr(t, c, d)
            return '"' + "".join(g.ch(["", "-", "z=", "\\${", "}"]) + "${" + g.ch(["", "", "", "", '/* } " ${ */ ']) + E('s' if g.p(.35) else g.printable()) + "}" for _ in range(n)) + g.ch(["", "", "}", "\\\"", " // no"]) + '"'
        if k == 4: return f"({E()} + {E()})"
        if k == 5 and g.bi(c, "to_str"): return f"to_str({E(g.printable())})"
        if k == 6: a = g.r.randrange(3); return f"{E()}[{a}:{a + g.r.randrange(4)}]"
        if k == 7 and g.bi(c, "concat"): return f"concat({E()}, {E()})"
        return f"({E()} + {E()})[0:9]"
    def printable(g):
        for _ in range(9):
            t = g.rty(1)
            if not has_fn(t): return t
        return 'i'
    def listlit(g, xs):      # `[0.5, x]` is an f32 array where no type says List: a first element in parentheses makes it a list
        return "[" + ", ".join([f"({xs[0]})" if re.match(r"\d", xs[0]) and "." in xs[0] else xs[0]] + xs[1:]) + "]"
    def t_L(g, t, c, d):
        e = t[1]; k = g.r.randrange(8)
        if k <= 1: return g.listlit([g.expr(e, c, d) for _ in range(g.r.randrange(1, 4))])
        if k == 2 and c.mult < 60 and not has_fn(e):
            g.hit("comprehension"); s = g.scalar(); src = g.expr(('L', s), c, d); k2 = c.sub(mult=c.mult * 3, ret=None, loop=False, flips=[0]); x = g.bind(k2, s)
            cond = f" if {g.expr('b', k2, d - 1)}" if g.p(.5) else ""
            return f"[{g.expr(e, k2, d)} for {x} in {src}{cond}]"
        if k == 3 and c.mult < 60 and not has_fn(e):
            g.hit("comprehension"); k2 = c.sub(mult=c.mult * 3, ret=None, loop=False, flips=[0]); a = g.r.randrange(3); x = g.bind(k2, 'i')
            return f"[{g.expr(e, k2, d)} for {x} in {a}..{a + g.r.randrange(4)}]"
        if k == 4: a = g.r.randrange(2); return f"{g.expr(t, c, d)}[{a}:{a + g.r.randrange(1, 4)}]"
        if k in (5, 6) and c.mult < 60 and c.free("map_") and not has_fn(e):
            s = g.scalar(); g.hit("generic higher-order call")
            return f"map_({g.expr(('L', s), c, d)}, {g.lam(('F', (s,), e), c, d, effs=g.p(.5))})"
        if k == 7 and g.std and g.bi(c, "reverse") and e in BASE:
            return f"({{ let {g.bind(c.sub(), t, name='rv')}: {ty(t)} = reverse({g.expr(t, c, d)})  rv }})".replace("  rv }", f"  \x01{g.n}:rv\x02 }}") if False else None
        return None
    def t_D(g, t, c, d):
        if g.bi(c, "insert") and g.p(.5): return f"insert({g.expr(t, c, d)}, {g.expr('s', c, d)}, {g.expr(t[1], c, d)})"
        return "{" + ", ".join(f'"{x}": {g.expr(t[1], c, d)}' for x in g.r.sample(["a", "bc", "k1", "z"], g.r.randrange(1, 3))) + "}"
    def t_T(g, t, c, d): return "(" + ", ".join(g.expr(x, c, d) for x in t[1]) + ")"
    def t_S(g, t, c, d):
        if t[1] == 'Vec2' and g.p(.4): g.hit("operator on a struct"); return f"({g.expr(t, c, d)} + {g.expr(t, c, d)})"
        return g.mkstruct(t[1], c, d)
    def t_E(g, t, c, d): return g.mkenum(t[1], c, d)
    def t_B(g, t, c, d): return f"Box(len: {g.expr(t[1], c, d)}, n: {g.expr('i', c, d)})"
    def t_O(g, t, c, d): return "Non" if g.p(.2) else f"Yes({g.expr(t[1], c, d)})"
    def t_F(g, t, c, d): return g.lam(t, c, d)
    def t_Y(g, t, c, d):
        g.hit("Dyn"); u = t[1]; E = lambda x: g.expr(x, c, d)
        if u in ('i', 'f') and g.p(.5):
            g.hit("arithmetic on Dyn"); a, b = (t, t) if g.p(.5) else ((t, u) if g.p(.5) else (u, t))
            if u == 'f' and g.p(.4): b = ('Y', 'i')
            if b == u and a == u: a = t
            if ('Y', 'i') not in (a, b) and t not in (a, b): a = t
            return f"({E(a)} {g.ch('+-')} {E(b)})"
        if u == 's' and g.p(.3): return f"({E(t)} + {E(t)})"
        if g.p(.25) and g.bi(c, "get") and u in BASE:
            g.hit("mixed Dyn list"); xs = [E(u)]; o = g.scalar(); return f"get(dy_([{E(o)}, {xs[0]}]), 1)"
        return f"dy_({E(u)})" if c.free("dy_") else None

    def x_if(g, t, c, d):
        e = c.sub(ret=None)
        return f"(if {g.expr('b', e, d)} {{ {g.expr(t, c, d)} }} else {{ {g.expr(t, c, d)} }})"
    def x_block(g, t, c, d):
        if c.mult > 60: return None
        g.hit("block as an expression"); return "(" + g.block(t, c.sub(ret=None, loop=False), d, n=1) + ")"
    def pat(g, t, k, d):
        """a pattern for t, its names bound in k; and whether it takes every value"""
        if t in BASE or t[0] in 'YDFL' or d <= 0 or g.p(.35):
            if t in ('i', 's', 'b') and g.p(.35):
                if t == 'i' and g.p(.2): g.hit("or-pattern"); return f"{g.r.randrange(4)} | {g.r.randrange(4, 9)}", False
                return (g.ch(["0", "1", "2", "5"] + g.consts) if t == 'i' else g.lit(t)), False
            if g.p(.2): return "_", True
            return g.binder(t, k), True
        g.hit("nested pattern" if d < 2 else "pattern")
        if t[0] == 'S':
            ps = []; full = True; fs = g.structs[t[1]]; part = g.p(.2)
            if part: fs = [g.ch(fs)]
            for f, u in fs:
                if g.p(.25) and f not in k.pn and f in g.names and not any(l.name == f and l.var for l in k.scope):
                    k.pn.add(f); g.bind(k, u, name=f); ps.append(f"\x03{g.n}:{f}\x04")
                else: q, a = g.pat(u, k, d - 1); full &= a; ps.append(f"{f}: {q}")
            if part: return f"{t[1]}({ps[0]}, ..)", full
            return f"{t[1]}({', '.join(ps)})", full
        if t[0] == 'E':
            v, us = g.ch(g.enums[t[1]]); fs = g.vfields.get(v)
            if us and g.p(.1): return f"{v}(..)", False
            if fs and g.p(.6):      # names alone go by position, so the order may only change beside a `field:` or a `..`
                g.hit("variant matched by name"); q = list(zip(fs, us)); part = g.p(.3); ps = []; said = part
                if part: g.r.shuffle(q); q = q[:g.r.randrange(1, len(q) + 1)]
                for f, u in q:
                    if g.p(.3) and f not in k.pn and f in g.names and not any(l.name == f and l.var for l in k.scope):
                        k.pn.add(f); g.bind(k, u, name=f); ps.append(f"\x03{g.n}:{f}\x04")
                    else: ps.append(f"{f}: {g.pat(u, k, d - 1)[0]}"); said = True
                if said: g.r.shuffle(ps)
                return f"{v}({', '.join(ps + ['..'] * part)})", False
            ps = [g.pat(u, k, d - 1) for u in us]
            return (f"{v}({', '.join(q for q, _ in ps)})" if us else v), False
        if t[0] == 'O': return ("Non" if g.p(.3) else f"Yes({g.pat(t[1], k, d - 1)[0]})"), False
        return "_", True
    def x_match(g, t, c, d, stmt=None):
        s = g.pickw([('i', 2), ('s', 1), ('b', .5), ('e', 5), ('S', 2), ('O', 2), ('f', .4), ('y', 1)])
        s = {'e': ('E', g.ch(list(g.enums))), 'S': ('S', g.ch(list(g.structs))), 'O': ('O', g.scalar()), 'y': ('Y', 'i')}.get(s, s)
        g.hit("match"); arms = []; e = c.sub(ret=None); full = False
        head = g.expr(s, e, d); body = stmt or (lambda k: g.expr(t, k, d))
        if s[0] == 'E' and g.p(.4):     # every variant by name
            for v, us in g.enums[s[1]]:
                k = c.sub(); k.pn = set(); ps = [g.pat(u, k, 0)[0] if False else g.binder(u, k) for u in us]
                arms.append((f"{v}({', '.join(ps)})" if us else v) + f" => {body(k)}")
            full = True
        else:
            for _ in range(g.r.randrange(1, 4)):
                k = c.sub(); k.pn = set(); q, a = g.pat(s, k, 2)
                if g.p(.35) and "|" not in q: g.hit("guard"); q += f" if {g.expr('b', k.sub(ret=None, effs=frozenset(), flips=[0]), d - 1)}"; a = False
                arms.append(f"{q} => {body(k)}")
                if a: full = True; break
        if not full: arms.append(f"_ => {body(c.sub())}")
        if g.p(.08) and len(arms) == 2 and not stmt and s[0] in 'EO':
            q, b = arms[0].split(" => ", 1)
            if " if " not in q: g.hit("if let"); return f"(if let {q} = {head} {{ {b} }} else {{ {arms[1].split(' => ', 1)[1]} }})"
        m = f"match {head} {{ " + ", ".join(arms) + " }"
        return m if stmt else f"({m})"
    def binder(g, t, k):
        for _ in range(9):
            n = g.ch(g.names)
            if n not in k.pn and not any(l.name == n and l.var for l in k.scope): k.pn.add(n); return str(g.bind(k, t, name=n))
        return "_"
    def args(g, f, c, d):
        n = len(f.params) - (g.r.randrange(f.defaults + 1) if f.defaults else 0)
        a = [g.expr(p.t, c, d) for p in f.params[:n]]
        if n > 1 and g.p(.12): g.hit("named arguments"); i = g.r.randrange(1, n); a[i:] = g.r.sample([f"{p}: {x}" for p, x in zip(f.params[i:n], a[i:])], n - i)
        return a
    def docall(g, f, c, d):
        g.cost += c.mult * f.cost; c.flips[0] -= f.flips
        if f.effs: g.effuse += 1; g.hit("call that performs")
        q = f.name
        if f.mod != g.mod and f.mod:
            if not (f.imp and g.mod is None and c.free(f.name)): q = f"{f.mod}::{f.name}"; g.hit("qualified call")
            else: g.hit("imported call")
        a = g.args(f, c, d)
        if a and g.p(.05) and ':' not in a[0] and c.free(f.name) and q == f.name: g.hit("pipe"); return f"({a[0]} -> {q}({', '.join(a[1:])}))"
        return f"{q}({', '.join(a)})"
    def can(g, f, c): return f.effs <= c.effs and c.mult * f.cost < 1500 and g.cost < 6000 and f.flips <= c.flips[0]
    def x_call(g, t, c, d):
        fs = [f for f in g.callable(c) if f.ret == t and g.can(f, c)]
        return g.docall(g.ch(fs), c, d) if fs else None
    def x_local(g, t, c, d):
        ls = [l for l in c.usable() if isinstance(l.t, tuple) and l.t[0] == 'F' and l.t[2] == t]
        if ls:
            l = g.ch(ls); g.hit("closure call", *(["closure call in a loop"] if c.loop or c.mult > 1 else []))
            if any(f.name == l.name for f in g.fns): g.hit("called local named as a function")
            if l.name in BUILTINS: g.hit("called local named as a builtin")
            return f"{g.use(l)}({', '.join(g.expr(a, c, d) for a in l.t[1])})"
        mk = [f for f in g.callable(c) if f.ret[0] == 'F' and f.ret[2] == t and g.can(f, c)]
        if mk: f = g.ch(mk); g.hit("returned closure"); return f"{g.docall(f, c, d)}({', '.join(g.expr(a, c, d) for a in f.ret[1])})"
        return None
    def x_lam(g, t, c, d):
        a = g.scalar(); g.hit("lambda called at once")
        return f"({g.lam(('F', (a,), t), c, d)})({g.expr(a, c, d)})"
    def x_generic(g, t, c, d):
        if has_fn(t): return None
        g.hit("generic call"); k = g.r.randrange(4)
        if k == 0 and c.free("id_"): return f"id_({g.expr(t, c, d)})"
        if k == 1 and c.free("sel_"): return f"sel_({g.expr('b', c, d)}, {g.expr(t, c, d)}, {g.expr(t, c, d)})"
        if k == 2 and t in BASE and t != 'g': return f"{g.expr(('B', t), c, d)}.len"
        if k == 3 and t in BASE and t != 'g' and c.free("or_"): return f"or_({g.expr(('O', t), c, d)}, {g.expr(t, c, d)})"
        return None
    def x_get(g, t, c, d):
        o = []
        for l in c.usable():
            u = l.t
            if u == ('L', t): o.append((l, 'L'))
            elif u == ('D', t): o.append((l, 'D'))
            elif u[0] == 'S':
                for f, w in g.structs[u[1]]:
                    if w == t: o.append((l, f))
            elif u[0] == 'T':
                for i, w in enumerate(u[1]):
                    if w == t: o.append((l, str(i)))
            elif u[0] == 'B' and t == 'i': o.append((l, 'n'))
            elif u == ('B', t): o.append((l, 'len'))
        if not o: return None
        l, k = g.ch(o); x = g.use(l)
        if k == 'L':
            if has_fn(t) or not g.bi(c, "get_or"): return f"{x}[0]" if g.p(.3) else None
            g.hit("list read")
            if g.p(.4) and g.bi(c, "len"): return f"{x}[abs({g.expr('i', c, d)}) % len({x})]" if g.bi(c, "abs") else None
            return f"get_or({x}, {g.expr('i', c, d)}, {g.expr(t, c, d)})"
        if k == 'D': g.hit("dict read"); return f"get_or({x}, {g.expr('s', c, d)}, {g.expr(t, c, d)})" if g.bi(c, "get_or") else None
        g.hit("field read"); return f"{x}.{k}"
    # effects
    def handler(g, t, c, d, need=None):
        hs = [h for h in g.handlers if (h['ans'] is None or h['ans'] == t) and set(h['needs']) <= c.effs]
        if not hs: return None
        h = g.ch(hs); e = h['eff']; args = f"({', '.join(g.expr(p.t, c, d) for p in h['params'])})" if h['params'] else ""
        multi = e['multi']; g.hit("handler that " + h['kind'], *(["handler with parameters"] if args else []))
        k = c.sub(effs=c.effs | set(e['ops']))
        if multi: k.asg = len(k.scope); k.mult = c.mult * 6; k.flips = [2]
        if h['kind'] == 'aborts' or multi: pass
        cap = ""
        if g.p(.15) and not multi:
            g.hit("named handler"); l = g.bind(k, ('C', e['name'])); cap = f"{l} = "
        return f"with {cap}{h['name']}{args} ", k
    def inregion(g, c): return c.sub(ret=None) if c.ret and has_fn(c.ret) else c.sub()      # documented: a `return` cannot take a closure out
    def x_with(g, t, c, d):
        if c.mult > 40: return None
        if g.p(.4) and t in ('i', 'b'): g.hit("region"); return f"(with Region {g.block(t, g.inregion(c), d, n=2)})"
        w = g.handler(t, c, d)
        if not w: return None
        k = w[1]
        if g.p(.5): return f"({w[0]}{{ {g.expr(t, k, d + 1)} }})"
        return f"({w[0]}{g.block(t, k, d, n=2)})"
    def runners(g):
        """functions that install a handler around a function they are given, as a library does"""
        o = []; g.runs = []
        def add(eff, ps, ans, needs, head, tail, dflt=""):
            n = f"run{len(g.runs)}_"; k = Ctx(); f = g.bind(k, 'i'); a = [g.bind(k, p.t) for p in ps]
            while len({x.name for x in [f] + a}) <= len(a): k = Ctx(); f = g.bind(k, 'i'); a = [g.bind(k, p.t) for p in ps]
            T = ty(ans) if ans else "T"; gen = "[E]" if ans else "[T, E]"; row = "".join(f", {x}" for x in needs)
            arg = f"({', '.join(map(str, a))})" if a else ""; pre = "".join(f"{x}: {ty(x.t)}, " for x in a)
            sty = g.r.randrange(4); body = f"{head}{arg} {{ {f}() }}{tail}"
            if sty == 0 and not needs: o.append(f"pub fn {n}({', '.join(map(str, a + [f]))}) {{ {body} }}"); T = "Dyn"; g.hit("runner without types")
            else: o.append(f"pub fn {n}{gen}({pre}{f}: () -> {T} performs ({eff['name'] if sty < 3 else ', '.join(eff['ops'])}, E)) -> {T} performs E{row} {{ {body} }}")
            g.runs.append(dict(name=n, eff=eff, params=ps, ans=ans, needs=needs, dyn=T == "Dyn"))
        for h in g.handlers:
            if not h['eff']['multi']: add(h['eff'], h['params'], h['ans'], h['needs'], f"with {h['name']}", "")
        for e in g.effects:
            if e['fail']: add(e, [], 'i', [], "try", f" handle {e['name']}(z) => " + ("z + 100" if list(e['ops'].values())[0][0] == ['i'] else "7"))
        return o
    def x_run(g, t, c, d):
        if c.mult > 40 or has_fn(t): return None
        hs = [h for h in g.runs if h['ans'] in (None, t) and set(h['needs']) <= c.effs and (not h['dyn'] or t in ('i', 's', 'b'))]
        if not hs: return None
        h = g.ch(hs); g.hit("function run by a library", *(["with a clause that raises"] if h['needs'] else []))
        a = "".join(g.expr(p.t, c, d) + ", " for p in h['params'])
        k = c.lambda_(effs=c.effs | set(h['eff']['ops']), mult=c.mult)
        b = f"fn() => {g.block(t, k, max(d, 1), n=2)}" if g.p(.4) else f"fn() => {g.expr(t, k, d + 1)}"
        if g.p(.3): g.hit("lambda with a name for a library"); g.n += 1; l = Local(g.n, "fq_", t); e = f"({{ let {l} = {b}\n{h['name']}({a}{l}) }})"
        else: e = f"{h['name']}({a}{b})"
        return f"({e} as {ty(t)})" if h['dyn'] else e
    def x_try(g, t, c, d):
        e = g.ch([x for x in g.effects if x['fail']]); g.hit("try"); k = c.sub(effs=c.effs | set(e['ops'])); op = list(e['ops'].items())[0]
        b = f"{{ {g.expr(t, k, d + 1)} }}" if g.p(.5) else g.block(t, k, d, n=2)
        h = c.sub(); x = g.bind(h, op[1][0][0])
        return f"(try {b} handle {e['name']}({x}) => {g.expr(t, h, d)})"
    def x_op(g, t, c, d):
        o = []
        for e in g.effects:
            for n, (ps, r) in e['ops'].items():
                if n in c.effs and (r == t or (r is None and g.p(.25))) and (not e['multi'] or c.flips[0] > 0): o.append((e, n, ps))
        if not o: return None
        e, n, ps = g.ch(o); caps = [l for l in c.usable() if l.t == ('C', e['name'])]
        if not c.free(n) and not caps: return None
        g.effuse += 1
        if e['multi']: c.flips[0] -= 1; g.hit("multi-shot operation")
        g.hit("operation", *(["operation in a loop"] if c.loop else [])); a = ", ".join(g.expr(p, c, d) for p in ps)
        if caps and not e['fail'] and (g.p(.5) or not c.free(n)): return f"{g.ch(caps)}.{n}({a})"
        if not c.free(n): return None
        if e['fail']: g.hit("raise"); return f"(if {g.expr('b', c.sub(ret=None), d)} {{ {n}({a}) }} else {{ {g.expr(t, c, d)} }})"
        return f"{n}({a})"
    def x_cast(g, t, c, d):
        if has_fn(t) or t == 'g' or t[0] == 'Y': return None
        g.hit("cast from Dyn"); y = g.expr(('Y', t), c, d)
        if t in BASE or t[0] in 'SE': return f"({y} as {ty(t)})"
        g.n += 1; l = Local(g.n, "q", t); return f"({{ let {l}: {ty(t)} = {y}  {l} }})"
    def x_method(g, t, c, d):
        o = {'f': 'area', 'i': 'tag', 's': 'label'}.get(t)
        if o:
            u = g.ch(['i', 'f', 'b', 's', ('L', 'i'), ('L', 'f')] + [('S', s) for s in g.structs] + [('E', s) for s in g.enums])
            g.hit("structure operation")
            if g.p(.25) and c.mult < 60 and c.free("tot_") and t == 'f': g.hit("bounded generic"); return f"tot_({g.expr(('L', u), c, d)})"
            g.n += 1; q = f"\x01{g.n}:{g.ch(['q', 'self', o if c.free(o) else 'q'])}\x02"
            return f"(fn({q}: {ty(u)}) => {q}.{o}())({g.expr(u, c, d)})" if g.p(.3) else f"({{ let {q}: {ty(u)} = {g.expr(u, c, d)}  {q}.{o}() }})"
        return None

    # ── statements
    def block(g, t, c, d, n=3):
        c = c.sub(); out = g.stmts(c, d, g.r.randrange(1, n + 1)); out.append(g.expr(t, c, d))
        return "{\n" + "\n".join(out) + "\n}"
    def stmts(g, c, d, n): return [s for _ in range(n) for s in [g.stmt(c, d)] if s]
    def body(g, c, d, n):
        """the body of a loop or of an `if` statement"""
        k = c.sub(); out = g.stmts(k, d, n)
        if not out or out[-1].startswith("let"): out.append("0")
        return "{\n" + "\n".join(out) + "\n}"
    def vars_(g, c): return [l for i, l in c.last().values() if l.var and not l.locked and i >= c.lam and i >= c.asg]
    def stmt(g, c, d):
        k = g.pickw([('let', 6), ('var', 3), ('asg', 6 if g.vars_(c) else 0), ('for', 2.2), ('while', 1.6), ('if', 2), ('exit', 2.5 if c.loop else 0),
                     ('ret', 1 if c.ret else 0), ('print', .8 if c.free("print") else 0), ('push', 1.2), ('destr', 1), ('match', .7), ('withs', .9), ('fnlet', 2.2), ('defer', .9 if c.free("print") else 0)])
        return getattr(g, 's_' + k)(c, d)
    def s_let(g, c, d, t=None):
        t = t or g.rty(); e = g.expr(t, c, d); l = g.bind(c, t, fresh=(e[0] == '['))
        if "fn(" in e and re.search(rf":{l.name}\x02|\b{l.name}\(", re.sub("\x05[cb]", " ", e)): l.name = f"u{l.id}"       # `let f = fn(..) => .. f ..` is a recursive function
        a = f": {ty(t)}" if g.p(.4) else ""
        return f"let {l}{a} = {e}"
    def s_fnlet(g, c, d):
        t = ('F', tuple(g.scalar() for _ in range(g.ch([1, 1, 2]))), g.rty(1) if g.p(.3) else g.scalar())
        if has_fn(t[2]): t = t[:2] + ('i',)
        s = g.s_let(c, d, t); l = c.scope[-1]
        if g.p(.4) and c.mult < 30 and c.free("print") and t[2] in BASE:
            k = c.sub(mult=c.mult * 2, loop=True, ret=None); i = g.bind(k, 'i')
            if i.name not in (l.name, "print"):
                g.hit("closure call in a loop", *(["called local named as a function"] if any(f.name == l.name for f in g.fns) else []))
                e = f"{l}({', '.join(g.expr(a, k, 1) for a in t[1])})"; op = {'i': f"({e} - {g.expr('i', k, 1)})", 'f': f"({e} * {g.expr('f', k, 1)})"}.get(t[2], e)
                s += f"\nfor {i} in 0..2 {{\nprint({op})\n}}"
        return s
    def s_var(g, c, d):
        t = g.rty()
        if g.p(.12): t = 'g'; g.hit("f32 variable")
        g.hit("var " + (t if t in BASE else {'Y': 'Dyn', 'F': 'closure', 'L': 'List', 'D': 'Dict', 'S': 'struct', 'E': 'enum'}.get(t[0], 'other')))
        e = g.expr(t if t != 'g' else 'f', c, d); l = g.bind(c, t, var=True)
        if "fn(" in e and re.search(rf":{l.name}\x02|\b{l.name}\(", re.sub("\x05[cb]", " ", e)): l.name = f"u{l.id}"
        a = f": {ty(t)}" if t == 'g' or g.p(.35) else ""
        return f"var {l}{a} := {e}"
    def s_asg(g, c, d):
        l = g.ch(g.vars_(c)); t = l.t if l.t != 'g' else 'f'
        if c.loop: g.hit("assignment in a loop")
        e = g.expr(t, c, d)
        if g.p(.5) and t in ('i', 'f', 's'): e = f"({l} + {e})"
        if t == 's': e = f"({e})[0:12]"
        elif t == ('Y', 's'): return None
        elif t[0] == 'L': e = f"({e})[0:7]" if g.p(.5) else e
        return f"{l} := {e}"
    def s_for(g, c, d):
        if c.mult > 30: return g.s_let(c, d)
        k = c.sub(mult=c.mult * 4, loop=True)
        if g.p(.5): a = g.r.randrange(3); x = g.bind(k, 'i'); h = f"for {x} in {a}..{g.ch(['', '='])}{a + g.r.randrange(1, 5)}"; g.hit("for over a range")
        elif g.p(.2):
            g.hit("for over tuples"); u, w = g.scalar(), g.scalar(); src = g.expr(('L', ('T', (u, w))), c.sub(ret=None), d); k.pn = set()
            h = f"for ({g.binder(u, k)}, {g.binder(w, k)}) in {src}"; k.grow = False
        else:
            t = g.rty(1); src = g.expr(('L', t), c.sub(ret=None), d); x = g.bind(k, t); h = f"for {x} in {src}"; k.grow = False; g.hit("for over a list")
        return f"{h} " + g.body(k, d - 1, 3)
    def s_while(g, c, d):
        if c.mult > 30: return g.s_let(c, d)
        g.hit("while"); i = g.bind(c, 'i', var=True, locked=True); k = c.sub(mult=c.mult * 4, loop=True); m = g.r.randrange(1, 5)
        more = f" && {g.expr('b', k.sub(ret=None, loop=False), d - 1)}" if g.p(.25) else ""
        k2 = k.sub(); step = f"{i} := {i} + 1\n"; b = g.body(k2, d - 1, 3)
        return f"var {i} := 0\nwhile {i} < {m}{more} {{\n{step}" + b[2:]
    def s_if(g, c, d):
        s = f"if {g.expr('b', c.sub(ret=None), d)} " + g.body(c, d - 1, 2)
        return s + (" else " + g.body(c, d - 1, 2) if g.p(.5) else "")
    def s_exit(g, c, d):
        k = g.ch(["break", "continue"]); g.hit(k); g.effuse += 1; return f"if {g.expr('b', c.sub(ret=None), d)} {{ {k} }}"
    def s_ret(g, c, d):
        g.effuse += 1; g.hit("early return", *(["return out of a loop"] if c.loop else [])); return f"if {g.expr('b', c.sub(ret=None), d)} {{ return {g.expr(c.ret, c, d)} }}"
    def s_print(g, c, d):
        if c.mult > 20: return None
        if c.hole > 2: return f"print({g.expr(g.printable(), c, d)})"
        return f'print("{g.ch("pqr")} ${{{g.expr('s' if g.p(.3) else g.printable(), c.sub(hole=c.hole + 1), d)}}}")'
    def s_defer(g, c, d):
        """prints when the block is left, whichever way (ADR-0267); a lambda's rules hold inside"""
        if c.mult > 20: return None
        g.hit("defer", *(["defer in a loop"] if c.loop else [])); k = c.lambda_(mult=c.mult); block = g.p(.4)
        out = g.stmts(k, d - 1, 2) if block else []
        if not k.free("print"): return None
        e = g.expr(g.printable(), k.sub(hole=c.hole + 1), d - 1)
        out.append(f"print({e})" if c.hole > 2 else f'print("{g.ch("def")} ${{{e}}}")')
        return "defer {\n" + "\n".join(out) + "\n}" if block else f"defer {out[0]}"
    def s_push(g, c, d):
        ls = [l for l in c.usable() if l.t[0] == 'L' and l.fresh and c.grow]
        if not ls or not g.bi(c, "push"): return None
        l = g.ch(ls); g.hit("push"); return f"push({g.use(l)}, {g.expr(l.t[1], c, d)})"
    def s_destr(g, c, d):
        g.hit("destructuring let"); k = c.sub(); k.pn = set()
        if g.p(.5): t = ('T', (g.scalar(), g.scalar())); e = g.expr(t, c, d); q = f"({g.binder(t[1][0], k)}, {g.binder(t[1][1], k)})"
        else:
            n = g.ch(list(g.structs)); e = g.expr(('S', n), c, d); q = f"{n}(" + ", ".join(f"{f}: {g.binder(t, k)}" for f, t in g.structs[n]) + ")"
        c.scope = k.scope; return f"let {q} = {e}"
    def s_match(g, c, d): return g.x_match(None, c, d - 1, stmt=lambda k: g.body(k, d - 1, 1))
    def s_withs(g, c, d):
        """a `with` or `try` block that assigns variables from outside"""
        if c.mult > 40: return None
        t = 'i'; o = c.sub()
        if g.vars_(c): g.hit("assignment in a with block")
        if g.p(.2): g.hit("region"); e = "with Region " + g.block(t, g.inregion(o), d, n=3)
        elif g.p(.4): e = g.x_try(t, o, d)[1:-1]
        else:
            w = g.handler(t, o, d)
            if not w: return None
            e = w[0] + g.block(t, w[1], d, n=3)
        l = g.bind(c, t); return f"let {l} = {e}"

    # ── declarations
    def types(g):
        r = g.r; fn = ["len", "n", "x", "get", "v", "at"]; r.shuffle(fn); g.structs = {}; g.enums = {}
        g.structs['P'] = [(fn[0], 'i'), (fn[1], 'f')]
        g.structs['Q'] = [(fn[2], g.scalar()), (fn[3], g.ch([('S', 'P'), ('L', 'i'), 's'])), (fn[4], g.scalar())]
        g.structs['Vec2'] = [("x", 'f'), ("n", 'i')]
        g.enums['E1'] = [("A0", []), ("A1", [g.scalar()]), ("A2", [g.scalar(), g.ch([('S', 'P'), 'f', 's'])])]
        g.enums['E2'] = [("B0", []), ("B1", [('E', 'E1')]), ("B2", [g.scalar(), g.scalar()])]
        g.vfields = {v: r.sample(["len", "n", "x", "get", "v", "at", "a", "s"], len(ps)) for vs in g.enums.values() for v, ps in vs if ps and g.p(.6)}
        o = [f"pub struct {n} {{ {', '.join(f'{f}: {ty(t)}' for f, t in fs)} }}" for n, fs in g.structs.items()]
        o += [f"pub enum {n} {{ {', '.join(v + (f'({chr(44).join(f + ty(t) for f, t in zip([x + ": " for x in g.vfields[v]] if v in g.vfields else [""] * len(ps), ps))})' if ps else '') for v, ps in vs)} }}" for n, vs in g.enums.items()]
        o += ["pub struct Box[T] { len: T, n: i64 }", "pub enum Opt[T] { Non, Yes(T) }"]
        return o
    def effs(g):
        r = g.r; g.effects = []; g.handlers = []; o = []
        ns = r.sample(OPNAMES, 5)
        spec = [("Ask", [(ns[0], ['i'], 'i')], False), ("Say", [(ns[1], [g.scalar(), 'i'][:g.ch([1, 2])], g.scalar())], False), ("Ch", [(ns[2], [g.ch(['i', 'b'])], g.ch(['i', 'i', 'b', 'f']))], True),
                ("Fail", [(ns[3], ['i'], None)], False), ("Bad", [(ns[4], [g.ch(['s', 'f'])], None)], False)]
        for n, ops, multi in spec:
            g.effects.append(dict(name=n, ops={a: (p, q) for a, p, q in ops}, multi=multi, fail=ops[0][2] is None))
            o.append(f"pub effect {n} {{ " + "\n".join(f"{'gr[2] ' if multi else ''}{a}({', '.join(f'p{i}: {ty(x)}' for i, x in enumerate(p))}) -> {ty(q) if q else 'Never'}" for a, p, q in ops) + " }")
        return o
    def handlers_(g):
        o = []; k0 = 0
        for e in g.effects:
            if e['fail']: continue
            for kind in (['resumes twice', 'resumes twice'] if e['multi'] else g.r.sample(['tail-resumes', 'tail-resumes', 'raises or resumes', 'aborts', 'works after resume', 'resumes sometimes'], 3)):
                k0 += 1; name = f"H{k0}"; c = Ctx(); ps = []; head = ""
                c.top = 0; c.mult = 30
                if g.p(.3):
                    l = g.bind(c, g.scalar()); ps.append(l); head = f"({l}: {ty(l.t)})"
                cl = []; needs = []; ans = None if kind in ('tail-resumes', 'raises or resumes') else g.ch(['i', 'i', 'i', 's', 'f']); 
                if kind == 'resumes twice': ans = g.ch(['i', 'i', 'f'])
                for op, (pt, rt) in e['ops'].items():
                    k = c.sub(); k.pn = set(); bs = [g.binder(t, k) for t in pt]; E = lambda t, kk=k, d=1: g.expr(t, kk, d)
                    if kind == 'tail-resumes': b = g.ch([f"resume({E(rt)})", f"if {E('b')} {{ resume({E(rt)}) }} else {{ resume({E(rt)}) }}", f"{{ {g.s_let(k, 1)}\nresume({E(rt)}) }}"])
                    elif kind == 'raises or resumes':
                        q = next((x for x in g.effects if x['fail'] and not any(l.name in x['ops'] for l in k.scope)), None)
                        if not q: b = f"resume({E(rt)})"; cl.append(f"{op}({', '.join(bs)}) => {b}"); continue
                        no = f"{list(q['ops'])[0]}({E('i')})"; needs = list(q['ops'])
                        b = g.ch([f"{{ if {E('b')} {{ {no} }}\nresume({E(rt)}) }}", f"if {E('b')} {{ {no} }} else {{ resume({E(rt)}) }}"])
                    elif kind == 'aborts': b = E(ans)
                    else:
                        x = k.sub(); res = f"resume({E(rt)})"; l = g.bind(x, ('Y', ans)); pre = f"let {l} = "
                        use = {'i': f"({l} % 100003 + {E('i', x)})", 'f': f"({l} + {E('f', x)})", 's': f'"<${{{l}}}>"'}[ans]
                        if kind == 'resumes twice':
                            a2 = E(rt, x); m = g.bind(x, ('Y', ans), name=g.ch([z for z in g.names if z != l.name])); two = f"let {m} = resume({a2})"
                            b = f"{{ {pre}{res}\n{two}\n({l} {g.ch('+-')} {m}) }}"
                        elif kind == 'resumes sometimes': b = f"if {E('b')} {{ {pre}{res}\n{use} }} else {{ {E(ans)} }}"
                        else: b = f"{{ {pre}{res}\n{use} }}"
                    cl.append(f"{op}({', '.join(bs)}) => {b}")
                g.handlers.append(dict(name=name, eff=e, params=ps, ans=ans, kind=kind, needs=needs)); o.append(f"pub handler {name}{head} for {e['name']} {{ " + "\n".join(cl) + " }")
        return o
    def insts(g):
        o = ["pub structure Shape {\narea(a: T) -> f64\ntag(a: T) -> i64\nlabel(a: T) -> Str = \"<${a.tag()}>\"\n}", "pub structure Plus { add(a: T, b: T) -> T\nzero() -> T }",
             f"instance Plus[Vec2] {{ add(a, b) = Vec2(a.x + b.x, a.n + b.n)\nzero() = Vec2(0.5, 1) }}", "instance Plus[i64] { add(a, b) = a + b\nzero() = 3 }", "instance Plus[f64] { add(a, b) = a + b\nzero() = 0.5 }"]
        for t in ['i', 'f', 'b', 's'] + [('S', s) for s in g.structs] + [('E', s) for s in g.enums]:
            def op(n, u):
                c = Ctx(); c.top = 0; c.mult = 30; l = g.bind(c, t); return f"{n}({l}) = {g.expr(u, c, g.ch([0, 1, 1, 2]))}"
            g.nometh = True; ls = [op("area", 'f'), op("tag", 'i')] + ([op("label", 's')] if g.p(.4) else []); o.append(f"instance Shape[{ty(t)}] {{ " + "\n".join(ls) + " }")
        o.append("instance[T: Shape] Shape[List[T]] { area(xs) = {\nvar s := 0.0\nfor x in xs { s := s + x.area() }\ns }\ntag(xs) = len(xs) }")
        return o
    def helpers(g):
        k = Ctx(); N = lambda: str(g.bind(k, 'i')); o = []
        def two(n=2):
            while True:
                a = [g.bind(Ctx(), 'i') for _ in range(n)]
                if len({x.name for x in a}) == n and not any(x.name in ("push", "list", "get", "len") for x in a): return a
        a = two(1)[0]; o.append(f"pub fn dy_({a}: Dyn) -> Dyn {{ {a} }}")
        a = two(1)[0]; o.append(f"pub fn id_[T]({a}: T) -> T {{ {a} }}")
        a, b, c = two(3); o.append(f"pub fn sel_[T]({a}: Bool, {b}: T, {c}: T) -> T {{ if {a} {{ {b} }} else {{ {c} }} }}")
        a, b, c = two(3); o.append(f"pub fn or_[T]({a}: Opt[T], {b}: T) -> T {{ match {a} {{ Yes({c}) => {c}, Non => {b} }} }}")
        a, b, c, x = two(4); o.append(f"pub fn map_[A, B, E]({a}: List[A], {b}: (A) -> B performs E) -> List[B] performs E {{\nlet {c}: List[B] = list()\nfor {x} in {a} {{ push({c}, {b}({x})) }}\n{c} }}")
        a, b, c = two(3); o.append(f"pub fn tot_[T: Shape]({a}: List[T]) -> f64 {{\nvar {b} := 0.25\nfor {c} in {a} {{ {b} := {b} + {c}.area() }}\n{b} }}")
        a = two(1)[0]; o.append(f"pub fn u8_({a}: u8) -> i64 {{ {a} + 1 }}")
        a, b = two(2); o.append(f"pub fn arr_({a}: f32, {b}: f32) -> Array[f32, 3] {{ [{a}, 2.5, {b}] }}")
        return o
    def func(g, name, mod):
        r = g.r; effs = frozenset(); fl = 0; c = Ctx()
        if g.p(.4):
            es = r.sample(g.effects, g.ch([1, 1, 2])); effs = frozenset(o for e in es for o in e['ops'])
            if any(e['multi'] for e in es): fl = 1
        c.effs = effs; c.flips = [fl]; ps = []; c.pn = set()
        for _ in range(r.randrange(1, 4)):
            n = next((x for x in (g.ch(g.names) for _ in range(20)) if x not in c.pn), None)
            if not n: continue
            c.pn.add(n); ps.append(g.bind(c, g.rty(), name=n))
        ret = g.rty(); c.ret = ret; g.cost = 1; kind = r.random(); dyn = False
        psig = [f"{p}: {ty(p.t)}" for p in ps]; pre = ""; nd = 0
        if kind < .12 and not fl:       # recursion with fuel
            g.hit("recursion"); n = next(x for x in ["fuel", "n", "k", "i"] if x not in c.pn); q = g.bind(c, 'i', name=n); ps.append(q); psig.append(f"{q}: i64"); q.t = 'fuel'
            me = Fn(name, ps, ret, effs, 1, mod)
            base = g.expr(ret, c, 1); inner = c.sub(mult=2); pre = f"if {q} <= 0 {{ return {base} }}\n"
            q.t = 'i'
            if c.free(name):
                a = ", ".join(g.expr(p.t, inner, 1) for p in ps[:-1]); a += (", " if a else "") + f"{q} - 1"
                l = g.bind(inner, ret); call = f"let {l} = {name}({a})\n"; b = g.block(ret, inner, 2, n=2)[2:]; g.cost *= 5
                body = "{\n" + pre + call + b
            else: body = "{\n" + pre + g.block(ret, inner, 2, n=2)[2:]
            rec = True
        else:
            rec = False; body = g.block(ret, c, min(3, g.size + 1), n=g.size * 2 or 3)
            if ps and g.p(.15) and ps[-1].t in ('i', 'f', 's', 'b'): nd = 1; psig[-1] += f" = {g.lit(ps[-1].t).strip('()')}"; g.hit("default argument")
        row = f" performs {', '.join(e['name'] if g.p(.5) else ', '.join(e['ops']) for e in g.effects if set(e['ops']) <= effs)}" if effs else ""
        f = Fn(name, ps, ret, effs, min(g.cost, 5000), mod, flips=fl, defaults=nd); f.rec = rec; f.pub = True; f.imp = False
        if not effs and g.p(.1) and not any(has_fn(p.t) for p in ps) and ret in ('i', 'f'):    # without any annotation: the result is a Dyn
            g.hit("unannotated function"); f.ret = ('Y', ret); f.defaults = 0; psig = [str(p) for p in ps]; sig = ""
        else: sig = f" -> {ty(ret)}"
        g.fns.append(f); return f"pub fn {name}({', '.join(psig)}){sig}{row} {body}"
    def program(g):
        T = g.types(); g.consts = []; cs = []
        if g.p(.5): g.consts = ["KA", "KB"]; cs = [f"pub let KA = {g.r.randrange(2, 9)}", "pub let KB = KA * 2 - 5"]
        E = g.effs(); H = g.helpers(); g.handlers = []; g.runs = []; g.fnsave = g.fns; I = g.insts(); W = g.handlers_(); W += g.runners()
        files = {}; mods = []; names = list(g.fnames)
        std = "use std::list::{map, filter, fold, sort, reverse, append}\n" if g.std else ""
        if g.std: g.hit("std::list")
        base = cs + T + E + H + I + W
        exp = [h['name'] for h in g.handlers + g.runs]; safe = [h for h in g.handlers if not h['needs']]
        if g.multi:
            g.hit("several modules"); vs = [v for x in g.enums.values() for v, _ in x]
            use = "use ty::{" + ", ".join(["dy_", "id_", "sel_", "or_", "map_", "tot_", "u8_", "arr_", "Box", "Opt", "Non", "Yes", "Shape", "Plus"] + list(g.structs) + list(g.enums) + vs + [e['name'] for e in g.effects] + exp + g.consts) + "}\n"
            files["ty.ax"] = std + "\n".join(base) + "\n"
            for m in ["m1", "m2"][:g.ch([1, 2])]:
                g.mod = m; keep = g.fns; fs = [g.func(n, m) for n in g.r.sample(names, g.ch([1, 2, 3]))]; files[m + ".ax"] = std + use + "".join(f"use {q}\n" for q in mods) + "\n".join(fs) + "\n"; mods.append(m)
            g.mod = None; head = use; base = []; main = g.r.sample(names, 4)
            for m in mods:
                im = [f for f in g.fns if f.mod == m and f.name not in main and not any(h.imp and h.name == f.name for h in g.fns)][:1]
                for f in im: f.imp = True
                head += f"use {m}" + ("::{" + ", ".join(f.name for f in im) + "}" if im else "") + "\n"
        else: head = ""; main = names[:g.ch([4, 5, 6])]
        main = main[:g.size + 1]
        fs = [g.func(n, None) for n in main]; out = []
        c = Ctx()
        g.cost = 0
        for j, f in enumerate(g.fns):
            for v in range(3 if f.cost < 1000 else 1):
                g.cost = 0
                args = [str(g.r.randrange(0, 4)) if f.rec and p is f.params[-1] else g.expr(p.t, Ctx(), 1) for p in f.params]
                q = f.name if f.mod is None or f.imp else f"{f.mod}::{f.name}"; call = f"{q}({', '.join(args)})"; t = f.ret; k = 0
                if has_fn(t) and t[0] == 'F': call += f"({', '.join(g.lit(a) for a in t[1])})"; t = t[2]
                for e in g.effects:
                    if not f.effs & set(e['ops']): continue
                    if e['fail']: call = f"(try {{ {call} }} handle {e['name']}(z) => {g.expr(t, Ctx(), 0)})"
                    else:
                        hs = [h for h in safe if h['eff'] is e and (h['ans'] is None or h['ans'] == t or t == 'i' and h['ans'] is None)]
                        if not hs:
                            hs = [h for h in safe if h['eff'] is e and h['ans'] == 's'] ; call = f"to_str({call})" if not has_fn(t) else call; t = 's'
                            hs = hs or [h for h in safe if h['eff'] is e and h['ans'] is None]
                        if not hs:
                            h = g.ch([h for h in safe if h['eff'] is e]); call = f"len({call})"; t = 'i'
                            if h['ans'] == 'f': call = f"itof({call})"; t = 'f'
                            hs = [h]
                        h = g.ch(hs); a = f"({', '.join(g.lit(p.t) if p.t in BASE else g.leaf(p.t, Ctx()) for p in h['params'])})" if h['params'] else ""
                        g.hit("handler that " + h['kind']); call = f"(with {h['name']}{a} {{ {call} }})"
                out.append(f'print("{q}{v}")\nprint({call})' if not has_fn(t) else f'{{ let u = {call}  0 }}')
        if g.p(.5): g.r.shuffle(out)
        files["p.ax"] = head + std + "\n".join(base) + "\n" + "\n".join(fs) + "\nfn main() -> i64 {\n" + "\n".join(out) + f"\n{g.r.randrange(3)}\n}}\n"
        return prune(files)

DECL = re.compile(r"(?:pub )?(?:gr\[2\] )?(fn|handler|effect|struct|enum|(?<=pub )let|instance(?:\[T: Shape\])?|structure) (\w+)")
def prune(files):
    """without the declarations that nothing uses: a small program runs faster and is easier to read"""
    parts = {}
    for n, t in files.items():
        cur = parts[n] = []
        for l in t.split("\n"):
            if DECL.match(l) or not cur or l.startswith("use "): cur.append([l])
            else: cur[-1].append(l)
    word = lambda t: set(re.findall(r"\w+", re.sub("[\x01\x03]\\d+:\\w+[\x02\x04]|\x05[cb]|\x06", " ", t)))
    items = [(n, i, DECL.match(p[0]), word("\n".join(p))) for n, ps in parts.items() for i, p in enumerate(ps)]
    live = set(); seen = {"main"}; grew = True
    while grew:
        grew = False
        for n, i, m, ws in items:
            if (n, i) in live or not m: continue
            k, x = m.group(1), m.group(2)
            if k == "effect": use = (ws - {"i64", "Str", "f64", "Bool", "Never", "gr", "pub", "effect", "p0", "p1", "2"}) & seen
            elif k.startswith("instance"): use = x in seen and (x != "Shape" or {"area", "tag", "label"} & seen)
            elif k == "structure": use = x in seen or {"Shape": {"area", "tag", "label", "tot_"}, "Plus": {"Vec2"}}[x] & seen
            elif k == "enum": use = (ws - {"i64", "Str", "f64", "Bool", "P", "Q", "Vec2", "List", "T"} - (set() if x == "E1" else {"E1"})) & seen
            else: use = x in seen
            if use: live.add((n, i)); seen |= ws; grew = True
    out = {}
    for n, ps in parts.items():
        keep = []
        for i, p in enumerate(ps):
            if not DECL.match(p[0]) or (n, i) in live: keep.append("\n".join(p))
        out[n] = "\n".join(keep)
        if "use ty::{" in out[n]:
            body = word(re.sub(r"use ty::\{.*?\}", "", out[n])); names = re.search(r"use ty::\{(.*?)\}", out[n]).group(1).split(", "); have = {items_m.group(2) for a, i, items_m, _ in items if a == "ty.ax" and items_m and (a, i) in live}
            vs = {w for a, i, m, ws in items if m and m.group(1) == "enum" and (a, i) in live for w in ws}
            ne = [x for x in names if x in have or x in vs]; out[n] = re.sub(r"use ty::\{.*?\}", "use ty::{" + ", ".join(ne) + "}" if ne else "", out[n])
    return out

# ── running
ENV = {k: v for k, v in os.environ.items() if not k.startswith("AX_")}
ENV.update(AX_STD_DIR=R + "/lib/std", AX_STACK="65536")
def limits(): resource.setrlimit(resource.RLIMIT_AS, (3 << 30, 3 << 30)); resource.setrlimit(resource.RLIMIT_CORE, (0, 0)); resource.setrlimit(resource.RLIMIT_FSIZE, (1 << 28, 1 << 28))
QUICK = [1]      # reducing: a candidate that has lost its loop counter must not cost much
def sh(cmd, d, env={}, t=20):
    t /= QUICK[0]
    try: p = S.run(cmd, cwd=d, env=dict(ENV, **env), stdin=S.DEVNULL, stdout=S.PIPE, stderr=S.PIPE, timeout=t, preexec_fn=limits)
    except S.TimeoutExpired: return "timeout", "", ""
    return p.returncode, p.stdout.decode("latin1"), p.stderr.decode("latin1")
def first_err(e, posn=True):
    ls = e.split("\n"); i = next((i for i, l in enumerate(ls) if l.startswith("error") or l.startswith("panic") or "assert" in l), None)
    if i is None: return "\n".join(l for l in ls if l and not l.startswith("note:"))[:300]
    return ls[i] + ("\n" + ls[i + 1] if posn and i + 1 < len(ls) and ls[i + 1].strip().startswith("-->") else "")
def put(files, d):
    os.makedirs(d, exist_ok=True)
    for n, t in files.items(): open(f"{d}/{n}", "w").write(t)
def tier(d, how):
    """(outcome kind, exit status, output, message, message without place)"""
    if how == "interp":
        rc, o, e = sh([AXC, "interp-run", "p.ax"], d, {"AX_GC": "1"}, 40); k = "ran"
        if rc not in ("timeout", 0) and "error[AX" in e: k = "refused"
        return k, rc, o, first_err(e), first_err(e, False), e
    out = "x_" + how; env = {"AX_GC": "1"} if how == "gc" else {}
    rc, o, e = sh([R + "/scripts/ax", "build", "-o", out] + (["--backend=llvm"] if how == "llvm" else []) + ["p.ax"], d, env)
    if rc == "timeout": return "build timeout", rc, "", "", "", e
    if rc != 0 or not os.path.exists(f"{d}/{out}"): return ("refused" if "error[AX" in e + o else "build failed"), rc, "", first_err(e + o), first_err(e + o, False), e + o
    slow = "not AOT-native" in e + o; b = e + o
    rc, o, e = sh([f"./{out}"], d, env); os.unlink(f"{d}/{out}")
    return "slow" if slow else "ran", rc, o, first_err(e), first_err(e, False), b if slow else e
WHO = lambda s: "" if s[1] not in (0, 1, 101, "timeout") and not s[2] else ""
def same(a, b, posn=True):
    if "timeout" in (a[1], b[1]): return True          # the interpreter may just be slow
    if all(re.search("stack is full|out of memory", z[3]) for z in (a, b)): return True      # which limit an endless recursion meets first
    if a[1:3] != b[1:3]: return False
    x, y = (a[3], b[3]) if posn else (a[4], b[4])
    if not posn: x, y = [re.sub(r"\bv\d+_|`[^`]*`", "`", z) for z in (x, y)]
    return x == y
KNOWN = [r"a region-born value escapes"]                      # artex-rv79: a call of a local named as a builtin that allocates
def known(m): return any(re.search(k, m) for k in KNOWN)
def judge(raw, d, wseed, quick=None):
    """None, or (what differs, details); the second value is the outcome of the plain program"""
    put({n: render(t) for n, t in raw.items()}, d)
    own = tier(d, "own")
    if own[0] == "refused":
        rc, o, e = sh([R + "/scripts/ax", "check", "p.ax"], d)
        if rc == 0: return ("check accepts, build refuses", own[3]), own
        for mode in ["rename"]:      # a refusal that depends on the names is a capture in the checker
            m = d + "/" + mode; put({n: render(t, rename=True) for n, t in raw.items()}, m)
            r2, o2, e2 = sh([R + "/scripts/ax", "check", "p.ax"], m)
            if r2 == 0 and "rebindable" not in own[3] and not known(own[3]): return ("refused only with colliding names", own[3]), own
        return ("refused", own[3]) if "refusals" in opt else None, own
    if own[0] == "build failed" and "out of memory" in own[3]: own = ("build timeout",) + own[1:]
    if own[0] == "build timeout" and "timeouts" not in opt: return None, own      # loops in loops that each `break`: the time doubles with every level
    if own[0] not in ("ran", "slow"): return (own[0], own[3] or own[5][:300]), own
    if own[1] == "timeout": return None, own
    if own[1] not in (0, 1, 2, 101): return ("crash", f"status {own[1]} {own[3]}"), own
    for how in ["interp"] + ([] if "own-only" in opt else ["llvm"]) + (["gc"] if wseed % 3 == 0 else []):
        if quick and quick not in (how, how + " refuses"): continue
        t = tier(d, how)
        if t[0] == "build timeout": continue
        if t[0] in ("refused", "build failed"): return (how + " refuses", t[3] or t[5][:300]), own
        if not same(own, t): return (how, diff(own, t)), own
    for mode in ("rename", "wrap"):
        if quick and not quick.startswith(mode): continue
        m = d + "/" + mode
        put({n: render(t, rename=mode == "rename", wrap=random.Random(wseed) if mode == "wrap" else None) for n, t in raw.items()}, m)
        t = tier(m, "own")
        if t[0] == "build timeout": continue
        if t[0] == "refused" and known(t[3]): continue
        if t[0] not in ("ran", "slow"): return (mode + " refuses", t[3] or t[5][:300]), own
        if not same(own, t, False): return (mode, diff(own, t)), own
    return None, own
def diff(a, b):
    x, y = a[2].split("\n"), b[2].split("\n")
    for p, q in zip(x, y):
        if p != q: return f"{p[:120]!r} | {q[:120]!r}"
    return f"{a[1]} {(x[len(y)-1:] or [''])[0][:80]!r} {a[3][:200]!r} | {b[1]} {(y[len(x)-1:] or [''])[0][:80]!r} {b[3][:200]!r}"

# ── reducing: drop whole statements and declarations, then replace parenthesised parts by simple values
def chunks(ls):
    """for each line, the end of the balanced piece that starts there"""
    out = []
    bal = [sum(1 if ch == '{' else -1 if ch == '}' else 0 for ch in re.sub(r'"[^"$]*"', '', l)) for l in ls]
    for i in range(len(ls)):
        n = 0
        for j in range(i, len(ls)):
            n += bal[j]
            if n <= 0 and (j == i or n == 0): break
        if n == 0: out.append((i, j + 1))
    return out
def key(v): return v[0], (re.sub(r"`[^`]*`|\d+|:.*?:", "", v[1].split("\n")[0])[:70] if "refuse" in v[0] or v[0] == "build failed" else "")
def flatten(files):
    """the modules as one file; a function `f` of `m1` becomes `m1_f`. Locals are tokens, so a bare word is no local."""
    out = []; std = ""; own = {}
    for n in [x for x in files if x != "p.ax"] + ["p.ax"]:
        m = n[:-3]; t = files[n]; own[m] = re.findall(r"^pub fn (\w+)", t, re.M) if m not in ("ty", "p") else []
        here = {f: f"{m}_{f}" for f in own[m]}
        for q, fs in re.findall(r"^use (m\d)::\{(.*)\}$", t, re.M): here.update({f: f"{q}_{f}" for f in fs.split(", ") if f})
        std = std or next((l for l in t.split("\n") if l.startswith("use std")), "")
        t = "\n".join(l for l in t.split("\n") if not l.startswith("use "))
        t = re.sub(r"\b(m\d)::(\w+)", r"\1_\2", t)
        t = re.sub(r"(?<![\w:.\x01$])(\w+)", lambda k: here.get(k.group(1), k.group(1)) if t[k.start() - 6:k.start()] != "instan" else k.group(1), t)
        out.append(t)
    return {"p.ax": std + "\n" + "\n".join(out)}
def reduce_(raw, d, wseed, v0, budget=float(opt.get("budget") or 100)):
    kind = v0[0]; QUICK[0] = 8
    end = time.time() + budget; raw = dict(raw); tries = [0]
    def ok(x):
        if time.time() > end: return False
        tries[0] += 1
        if "trace" in opt: print(f"{time.time() - end:.1f} {sum(map(len, x.values()))}", flush=True)
        shutil.rmtree(d, True)
        try: v = judge(x, d, wseed, None if kind in ("build failed", "crash", "build timeout") else kind)[0]
        except Exception: return False
        return v is not None and key(v) == key(v0)
    def tidy(x):
        try: y = prune(x)
        except Exception: return x
        return y if y != x and ok(y) else x
    if len(raw) > 1:
        x = flatten(raw)
        if ok(x): raw = x
    # the statements of `main` first, by halves: what they do not call goes with them
    ls = raw["p.ax"].split("\n"); m = next(i for i, l in enumerate(ls) if l.startswith("fn main")); top = []; i = m + 1; cs = dict(chunks(ls))
    while i < len(ls) - 2: j = cs.get(i, i + 1); top.append(ls[i:j]); i = j
    k = len(top)
    while k and time.time() < end:
        i = 0
        while i < len(top):
            t = top[:i] + top[i + k:]; x = {**raw, "p.ax": "\n".join(ls[:m + 1] + [l for c in t for l in c] + ls[-2:])}
            if ok(x): top = t; raw = x
            else: i += k
        k //= 2
    raw = tidy(raw); again = True
    while again and time.time() < end:
        again = False
        for n in list(raw):                      # names of a `use`
            for m in re.findall(r"^use \w+::\{.*\}$", raw[n], re.M):
                h, names = m[:-1].split("{"); names = names.split(", "); k = len(names)
                while k:
                    for i in range(0, len(names), k):
                        keep = names[:i] + names[i + k:]; new = f"{h}{{{', '.join(keep)}}}" if keep else ""; old = f"{h}{{{', '.join(names)}}}"
                        if ok({**raw, n: raw[n].replace(old, new, 1)}): raw[n] = raw[n].replace(old, new, 1); names = keep; again = True; break
                    else: k = k // 2
                    if not names: break
        for n in list(raw):
            ls = raw[n].split("\n"); cs = sorted(chunks(ls), key=lambda c: c[0] - c[1])
            done = set()
            for a, b in cs:
                if n == "p.ax" and b >= len(ls) - 2 and a > 0 and "fn main" not in ls[a]: continue      # the result of `main`
                if any(i in done for i in range(a, b)): continue
                if b < len(ls) and ls[b].startswith("}") and ls[b - 1] != "0" and "while" not in ls[max(a - 1, 0)] and not ls[a].startswith(("if ", "for ", "while ", "match ", "print")) and " := " not in ls[a]: continue      # the value of a block
                t = [l for i, l in enumerate(ls) if i not in done and not a <= i < b]
                if ok({**raw, n: "\n".join(t)}): done |= set(range(a, b)); again = True
            raw[n] = "\n".join(l for i, l in enumerate(ls) if i not in done)
        raw = tidy(raw)
        for n in list(raw):
            i = 0
            while i < len(raw[n]) and time.time() < end:
                s = raw[n]
                if s[i] not in "({[\x05": i += 1; continue
                o = s[i]; q = {'(': ')', '{': '}', '[': ']', '\x05': '\x06'}[o]; k = 0; j = i
                while j < len(s):
                    k += (s[j] == o) - (s[j] == q)
                    if k == 0: break
                    j += 1
                if j >= len(s): i += 1; continue
                b = i
                line = s[s.rfind("\n", 0, i) + 1:i]
                if re.match(r"pub (struct|enum|effect)", line): i += 1; continue
                head = re.match(r"(pub |use |instance)", line) and not re.search(r"= |=> |\{ ", line)
                if head and not (o == '{' and "fn " in line) or o == '[' and re.search(r"\b[A-Z]\w*$", line): i += 1; continue
                while o == '(' and b > 0 and (s[b - 1].isalnum() or s[b - 1] in "_\x02:.") : b -= 1
                inner = s[i + 1 + (o == '\x05'):j]; cand = [inner, "1", "0", "true", '"a"', "1.5", "[1]"]
                if o == '{': cand = ["{ " + x + " }" for x in (inner.split("\n")[-1].strip() or inner.split("\n")[-2] if "\n" in inner else "0", "1", "true", '"a"', "1.5")]
                for x in cand:
                    if len(x) < j + 1 - b and ok({**raw, n: s[:b] + x + s[j + 1:]}): raw[n] = s[:b] + x + s[j + 1:]; again = True; break
                else: i += 1
    return raw, tries[0]

def run(s):
    g = Gen(s)
    try: raw = g.program()
    except RecursionError: return s, None, None, g, None
    if "show" in opt:
        for n, t in render_all(raw).items(): print(f"// ── {n}\n{t}")
        sys.exit()
    d = tempfile.mkdtemp(prefix="axmix"); v, own = judge(raw, d + "/w", s)
    if v and not v[1] or v and re.search("refuses|build", v[0]): v, own = judge(raw, d + "/w", s)      # a build that ran out of time on a loaded machine says nothing
    if v and "reduce" in opt:
        small, n = reduce_(raw, d + "/w2", s, v); QUICK[0] = 1; put(render_all(small), d + "/small"); put({k + ".raw": t for k, t in small.items()}, d + "/small")
    if v:
        to = f"{opt.get('keep') or tempfile.gettempdir()}/mix{s}"; shutil.rmtree(to, True); shutil.rmtree(d + "/w2", True); shutil.copytree(d, to); v = v + (to,)
    shutil.rmtree(d, True); return s, v, own, g, None
def render_all(raw): return {n: render(t) for n, t in raw.items()}
if __name__ == "__main__":
    # the usual stack, also where the caller took the limit away: an endless recursion then ends the same way on every tier
    resource.setrlimit(resource.RLIMIT_STACK, (8 << 20, resource.getrlimit(resource.RLIMIT_STACK)[1]))
    sys.setrecursionlimit(5000); t0 = time.time(); st = Counter(); hits = Counter(); why = Counter(); bad = Counter(); limit = float(opt.get("seconds") or 1e9)
    if "show" in opt: run(seed)
    with ThreadPoolExecutor(jobs) as pool:
        it = iter(range(seed, seed + count)); live = {pool.submit(run, s) for s in [x for _, x in zip(range(jobs * 2), it)]}
        while live:
            f = next(as_completed(live)); live.discard(f); s, v, own, g, _ = f.result(); st["programs"] += 1
            if own is None: st["not generated"] += 1
            else:
                if own[0] in ("ran", "slow"):
                    st["accepted"] += 1; hits.update(set(g.hits)); st["on the interpreter"] += own[0] == "slow"
                    st["ends in an error"] += own[1] in (1, 101) and bool(own[3]); st["timeout"] += own[1] == "timeout"
                    if own[0] == "slow": why["slow: " + re.sub("`[^`]*`", "`..`", own[5][:260])] += 1
                    elif own[3]: why["dies: " + re.sub("`[^`]*`|\\d+", "..", own[4][:110])] += 1
                elif own[0] == "build timeout": st["timeout"] += 1
                elif own[0] == "refused": 
                    k = re.sub("`[^`]*`|\\d+", "..", own[4])[:150]; why[k] += 1
                    if "refused" in opt and why[k] <= 3: i = own[5].find("error["); print(f"seed {s} refused:\n" + "\n".join(l[:220] for l in own[5][i:].split("\n")[:5]))
            if v:
                bad[v[0]] += 1; print(f"seed {s}: {v[0]}: {v[1]}\n   {v[2]}", flush=True)
            if time.time() - t0 < limit and not (bad and "first" in opt):
                for x in it: live.add(pool.submit(run, x)); break
    if "refused" in opt:
        for k, n in why.most_common(40): print(f"{n:5} {k}")
    a = max(st["accepted"], 1)
    print("features (programs that ran): " + ", ".join(f"{k} {100 * n // a}%" for k, n in hits.most_common()))
    print(f"{st['programs']} programs in {time.time() - t0:.0f} s: accepted {st['accepted']} ({100 * a // max(st['programs'], 1)}%), on the interpreter {st['on the interpreter']}, "
          f"end in a named error {st['ends in an error']}, timeouts {st['timeout']}, features {len(hits)}, failures {sum(bad.values())} {dict(bad) if bad else ''}")
    sys.exit(1 if bad or st["accepted"] * 10 < st["programs"] * 6 else 0)
