#!/usr/bin/env python3
"""Agreement of the compiled f32 array code (ADR-0213) with the other tiers. Random programs: elementwise
trees, sums, loops written by hand, index expressions that may leave the array, matrix products; random
shapes (empty ones too) and values (NaN, infinities, -0.0, subnormals); raw buffers, Lists and handles.
Each runs on both interpreters (eval, prep), on the old native path (AX_F32_LOOPS=0), on the default native
path, and with AX_MLIR=cpu when the MLIR tools are there. Output (positions of deaths included) and exit
code must be the same, every number exactly; a NaN's sign and payload do not count. A program must also
contain the fast loops it is meant to test.

usage: ax-array-fuzz.py [seed] [programs] [jobs] [--plant NAME]
--plant puts one error into the compiled code (see PLANT); the run must then fail. The error comes in through a false `opt`, so that run is always LLVM's."""
import concurrent.futures as cf, os, random, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AX, AXC = ROOT + "/scripts/ax", ROOT + "/compiler/target/native/axc"
BIN = os.environ.get("AX_MLIR_BIN") or "/usr/lib/llvm-21/bin"
MLIR = all(os.access(f"{BIN}/{t}", os.X_OK) for t in ["mlir-opt", "mlir-translate"])
# sed scripts over the program's LLVM IR (over the MLIR text for mlir-zero)
PLANT = {
    "swap": r"s/\(%f[le][0-9.]* = fsub double\) \(%[a-z0-9.]*\), \(%[a-z0-9.]*\)/\1 \3, \2/",   # b - a
    "round": r"/%fe[0-9.]* = fpext float %fe[0-9]*\./{s/fpext float/fadd double 0.0, 0.0 ;/;s/;.*//}",  # an inner value lost
    "bound": r"s/\(%fl[0-9]* = icmp\) ult/\1 ule/",                                              # one element too far
    "guard": r"s/\(%fl[0-9]* = and i64 %fl[0-9]*\), -3/\1, 0/;s/\(%fl[0-9]* = icmp\) ne \(i64 %fl[0-9]*, 0\)/\1 uge \2/",  # Lists read as buffers
    "last": r"s/\(%fe[a-z]*[0-9]* = icmp\) slt/\1 sle/;s/\(%fl[0-9]* = icmp\) slt/\1 sle/",       # one iteration too many
    "mlir-zero": r"s/%z = arith.constant 0.0 : f64/%z = arith.constant -0.0 : f64/",
}
VALUES = """
fn sc(x: f32, e: i64) -> f32 { if e == 0 { x } else { if e < 0 { sc(fdiv(x, 2.0), e + 1) } else { sc(fmul(x, 2.0), e - 1) } } }
fn val(i: i64, s: i64, kind: i64) -> f32 {
    let h = ((i + 1) * 7919 + s * 104729) % 1000003
    let g = (h * 48271 + s) % 2147483647
    let m = itof(g % 16777216)
    let v = if g % 2 == 0 { m } else { fsub(0.0, m) }
    let r = h % 23
    if kind == 0 { itof(h % 7 - 3) }
    else if kind == 1 { sc(v, 0 - 24 + h % 9 - 4) }
    else if r == 0 { fdiv(0.0, 0.0) }
    else if r == 1 { fdiv(1.0, 0.0) }
    else if r == 2 { fdiv(0.0 - 1.0, 0.0) }
    else if r < 5 { fmul(0.0, 0.0 - 1.0) }
    else if r == 5 { 0.0 }
    else if kind == 3 { fmul(0.0, 0.0 - 1.0) }
    else { sc(v, h % 250 - 160) }
}
fn same(x: Dyn) -> Dyn { x }
fn aslist(p: Dyn, n: i64) -> Dyn { let l = list()  for i in 0..n { push(l, load_f32(p, i * 4)) }  l }
fn show(p: Dyn, n: i64) -> i64 { for i in 0..n { print(fstr(load_f32(p, i * 4))) }  print("--")  0 }
"""

# loops by hand: an index expression may leave the array, so a bounds check must die at the same iteration
def loops(r, i, n, safe):
    idx = lambda: "i" if safe else r.choice(["i", "i", "i", f"i + {r.randint(0, 2)}", "i - 1", "i * 2", f"{r.randint(0, 9)} - i", "i % 3", "N - 1 - i"])
    ex = lambda d: r.choice(["a[%s]" % idx(), "b[%s]" % idx(), "itof(i)", "0.1", "acc"]) if d == 0 else f"{r.choice(['fadd', 'fsub', 'fmul', 'fdiv'])}({ex(d - 1)}, {ex(d - 1)})"
    op = lambda: r.choice(["fadd", "fsub", "fmul"])
    lim = "N" if safe else r.choice(["N", "N", "N", "N", f"N + {r.randint(1, 2)}", "3"])
    ld = lambda: r.choice(["load_f32(a, i * 4)", "load_f32(b, i * 4)", "load_f32(a, (N - 1 - i) * 4)", "s", "itof(i)", "2.5"])
    fns = [
        f"fn s{i}[N](a: Vec[f32, N], b: Vec[f32, N], s: f32) -> f32 {{ var acc := 0.0  for i in 0..N {{ acc := {op()}(acc, {op()}({ld()}, {ld()})) }}  acc }}",
        f"fn m{i}[N](a: Vec[f32, N], b: Vec[f32, N], s: f32) -> Dyn {{ let d = mem_alloc(N * 4 + 4)  for i in 0..N {{ store_f32(d, i * 4, {op()}({ld()}, {op()}({ld()}, load_f32(a, i * 4)))) }}  d }}",
        f"fn p{i}[N](a: Vec[f32, N], b: Vec[f32, N]) -> i64 {{ for i in 1..N {{ store_f32(a, i * 4, {op()}(load_f32(a, i * 4 - 4), load_f32(b, i * 4))) }}  0 }}",
        f"fn r{i}[N](a: Vec[f32, N], b: Vec[f32, N], i: i64, acc: f32) -> f32 {{ if i < {lim} {{ r{i}(a, b, i + {r.choice([1, 1, 1, 2])}, fadd(acc, {ex(2)})) }} else {{ acc }} }}",
        f"fn q{i}[N](a: Vec[f32, N], b: Vec[f32, N], d: Dyn, i: i64) -> i64 {{ if i < {r.choice(['N', 'N', 'N / 2'] + ['3'] * (not safe))} {{ let acc = a[{idx()}]  let w = store_f32(d, i * 4, {ex(1)})  q{i}(a, b, d, i + 1) }} else {{ 0 }} }}",
        f"fn t{i}[M, N](a: Mat[f32, M, N], i: i64, j: i64, acc: f32) -> f32 {{ if i < M {{ if j < N {{ t{i}(a, i, j + 1, {op()}(acc, a[i * N + j{'' if safe else r.choice(['', '', '', ' + 1'])}])) }} else {{ t{i}(a, i + 1, 0, acc) }} }} else {{ acc }} }}",
    ]
    k = [r.randint(0, 2) for _ in range(2)]
    how = r.choice(["raw", "raw", "raw", "list", "handle"])
    main = []
    for v, kind in zip("xy", k):
        g = f"vec_tabulate({n}, fn(i) => val(i, {r.randint(0, 999)}, {kind}))"
        main.append(f"let {v}{i}: Vec[f32, {n}] = {g}")
    if how == "list": main.append(f"let z{i}: Vec[f32, {n}] = aslist(x{i}, {n})")
    elif how == "handle": main.append(f"let h{i} = same(x{i})  let z{i}: Vec[f32, {n}] = h{i}")
    else: main.append(f"let z{i} = x{i}")
    main.append(f"print(fstr(s{i}(z{i}, y{i}, 1.5)))  show(m{i}(z{i}, y{i}, 0.3), {n})")
    if how == "raw": main.append(f"p{i}(x{i}, y{i})  show(x{i}, {n})")
    last = [f"let d{i} = mem_alloc({n * 4 + 4})  q{i}(z{i}, y{i}, d{i}, 0)  print(\"stored\")", f"print(fstr(r{i}(z{i}, y{i}, {0 if safe else r.choice([0, 0, 0, 1, -1])}, 0.0)))"]
    last.append(f"print(fstr(t{i}(mat_tabulate({n % 7}, 3, fn(i, j) => val(i * 3 + j, 5, 1)), 0, 0, 1.0)))")
    r.shuffle(last)
    return fns, main, last

def program(seed):
    r = random.Random(seed)
    fns, main, kernels = [], [], 0
    def tree(d, leaves):
        if d == 0 or r.random() < .2: return r.choice(leaves)
        return f"({tree(d - 1, leaves)} {r.choice('+-*/')} {tree(d - 1, leaves)})"
    for i in range(4):
        n = r.choice([0, 1, 2, 3, 5, 15, 16, 17, 31, 33, 64, 100, 257])
        e = f"({tree(r.randint(0, 3), 'abc')} {r.choice('+-*/')} {tree(r.randint(0, 3), 'abc')})"
        call = r.random() < .2
        if call: e = f"twice{i}(a) {r.choice('+-*/')} {e}"
        d = r.choice("NL")   # the caller's dim name too (artex-q54.4)
        fns.append(f"fn twice{i}[{d}](a: Vec[f32, {d}]) -> Vec[f32, {d}] {{ let p = print(\"called\")  a + a }}")
        fns.append(f"fn e{i}[N](a: Vec[f32, N], b: Vec[f32, N], c: Vec[f32, N]) -> Vec[f32, N] {{ {e} }}")
        k = [r.randint(0, 2) for _ in range(3)]
        v = [f"vec_tabulate({n}, fn(i) => val(i, {r.randint(0, 999)}, {x}))" for x in k]
        main.append(f"let e{i}r = e{i}({', '.join(v)})  show(e{i}r, {n})")
        kernels += 1
    for i in range(2):
        m, k, n = (r.choice([0, 1, 2, 5, 11, 12, 13, 15, 16, 17, 24, 29, 33, 40]) for _ in range(3))
        x, y = r.choice([(0, 0), (1, 1), (2, 1), (1, 2), (3, 0), (3, 1)])
        main.append(f"let ma{i} = mat_tabulate({m}, {k}, fn(i, j) => val(i * {k} + j, {r.randint(0, 999)}, {x}))")
        main.append(f"let mb{i} = mat_tabulate({k}, {n}, fn(i, j) => val(i * {n} + j, {r.randint(0, 999)}, {y}))")
        main.append(f"let mc{i} = matmul(ma{i}, mb{i})  show(mc{i}, {m * n})")
        if r.random() < .5:
            fns.append(f"fn g{i}[M, N](c: Mat[f32, M, N]) -> Mat[f32, M, N] {{ (c {r.choice('+-*')} c) / c }}")
            main.append(f"let md{i} = g{i}(mc{i})  show(md{i}, {m * n})")
    last, safe = [], r.random() < .5
    for i in range(3):
        f, m, l = loops(r, i, r.choice([1, 2, 3, 4, 7, 8, 9, 16, 33, 100]), safe)
        fns += f; main += m; last += l
    main += last
    return "use std::mat::{matmul}\n" + VALUES + "\n".join(fns) + "\nfn main() -> i64 {\n    " + "\n    ".join(main) + "\n    7\n}\n"

# array arguments that are not raw buffers, and deaths: the kernel must step aside
FIXED = {
    "list argument": "fn f[N](a: Vec[f32, N], b: Vec[f32, N]) -> Vec[f32, N] { (a + b) * a }\nfn main() -> i64 { let ps = list()  push(ps, [1.0, 2.0, 3.0])  let v: Vec[f32, 3] = get(ps, 0)  let r = f(v, [4.0, 5.0, 6.0])  print(fstr(r[2]))  4 }\n",
    "short list": "fn f(a: Vec[f32, 4], b: Vec[f32, 4]) -> Vec[f32, 4] { (a + b) * a }\nfn main() -> i64 { let ps = list()  push(ps, [1.0, 2.0])  let v: Vec[f32, 4] = get(ps, 0)  print(\"before\")  let r = f(v, [4.0, 5.0, 6.0, 7.0])  print(fstr(r[1]))  4 }\n",
    "handle": "fn id(x: Dyn) -> Dyn { x }\nfn f[N](a: Vec[f32, N], b: Vec[f32, N]) -> Vec[f32, N] { (a - b) / a }\nfn main() -> i64 { let a: Vec[f32, 3] = [1.0, 2.0, 3.0]  let h = id(a)  let v: Vec[f32, 3] = h  let r = f(v, a)  print(fstr(r[2]))  4 }\n",
    "short handle": "fn id(x: Dyn) -> Dyn { x }\nfn f(a: Vec[f32, 9], b: Vec[f32, 9]) -> Vec[f32, 9] { (a - b) / a }\nfn main() -> i64 { let a: Vec[f32, 3] = [1.0, 2.0, 3.0]  let h = id(a)  print(\"before\")  let v: Vec[f32, 9] = h  let r = f(v, v)  print(fstr(r[2]))  4 }\n",
    "matmul of a short handle": "use std::mat::{matmul}\nfn id(x: Dyn) -> Dyn { x }\nfn f(a: Mat[f32, 3, 3]) -> Mat[f32, 3, 3] { matmul(a, a) }\nfn main() -> i64 { let a: Vec[f32, 4] = [1.0, 2.0, 3.0, 4.0]  let h = id(a)  print(\"before\")  let v: Mat[f32, 3, 3] = h  let r = f(v)  print(fstr(r[8]))  4 }\n",
    "index out of bounds of a result": "fn f[N](a: Vec[f32, N], i: i64) -> f32 { let r = a + a  r[i] }\nfn main() -> i64 { let a: Vec[f32, 3] = [1.0, 2.0, 3.0]  print(fstr(f(a, 2)))  print(fstr(f(a, 3)))  4 }\n",
    "another function called matmul": "fn matmul[M, K, N](a: Mat[f32, M, K], b: Mat[f32, K, N]) -> f32 { a[0] - b[0] }\nfn main() -> i64 { print(fstr(matmul([1.0, 2.0, 3.0, 4.0] as Mat[f32, 2, 2], [5.0, 6.0, 7.0, 8.0] as Mat[f32, 2, 2])))  4 }\n",
}

def run(cmd, env, cwd):
    lim = "ulimit -v 8000000; ulimit -s unlimited 2>/dev/null || ulimit -s 1000000; ulimit -c 0; exec \"$@\""
    p = subprocess.run(["bash", "-c", lim, "x", *cmd], cwd=cwd, env={**os.environ, **env}, capture_output=True, timeout=120)
    err = p.stderr.decode(errors="replace")
    died = err[err.find("error"):] if "error" in err else ""   # what stopped the program is compared too
    return p.returncode, p.stdout.decode(errors="replace").replace("-nan", "nan") + died, err[-400:]

def check(name, src, plant, wrap, need):
    with tempfile.TemporaryDirectory(prefix="axarr") as d:
        open(d + "/p.ax", "w").write(src)
        std = {"AX_STD_DIR": ROOT + "/lib/std", "AX_GC": "1"}
        native = lambda env: run([AX, "run", "--native-only", "p.ax"], {"AX_MLIR": "", **env}, d)
        r = {"eval": run([AXC, "interp-run", "p.ax"], {**std, "AX_INTERP": "eval"}, d), "prep": run([AXC, "interp-run", "p.ax"], {**std, "AX_INTERP": "prep"}, d),
             "old path": native({"AX_F32_LOOPS": "0"})}
        r["default"] = native({"AX_LLVM_BIN": wrap, "AX_BACKEND": "llvm"} if plant and plant != "mlir-zero" else {})
        syms = ""
        if MLIR:
            r["MLIR"] = native({"AX_MLIR": "cpu", "AX_MLIR_BIN": wrap if plant == "mlir-zero" else BIN})
            syms = subprocess.run([AX, "emit", "p.ax"], cwd=d, capture_output=True, text=True, env={**os.environ, "AX_MLIR": "cpu", "AX_MLIR_BIN": BIN}).stdout
        bad = []
        n = r["default"]
        if n[0] in (139, 134) or "did not build" in n[1] or "error[" in n[1]: bad.append(f"the native run is broken: {n}"[:600])
        for t in r:
            if r[t][:2] != r["eval"][:2]: bad.append(f"{t} and eval differ: " + diff(r[t], r["eval"]))
        if need and not plant:
            ir = subprocess.run([AX, "emit", "p.ax"], cwd=d, capture_output=True, text=True, env={**os.environ, "AX_MLIR": ""}).stdout
            for f in ["$loop$m0$1", "mm_fill", "t0"]:
                i = ir.find(f"define i64 @ax_{f}(")
                if i < 0 or "flslow:" not in ir[i:ir.find("\n}", i)]: bad.append(f"{f} has no fast loop")
            if MLIR and "call void @mx_matmul(" not in syms: bad.append("the MLIR kernel is not in the program")
        return name, bad, src

def diff(a, b):
    x, y = a[1].split("\n"), b[1].split("\n")
    for i, (p, q) in enumerate(zip(x, y)):
        if p != q: return f"line {i + 1}: {p!r} / {q!r}"
    return f"exit {a[0]} / {b[0]}, {len(x)} / {len(y)} lines {a[2]!r}"

def main():
    av = sys.argv[1:]
    plant = av[av.index("--plant") + 1] if "--plant" in av else ""
    if plant: del av[av.index("--plant"):av.index("--plant") + 2]
    seed, count, jobs = (int(av[i]) if len(av) > i else x for i, x in enumerate([1, 40, 4]))
    with tempfile.TemporaryDirectory(prefix="axarrbin") as tb:
        def tool(name, script):
            open(f"{tb}/{name}", "w").write("#!/bin/sh\n" + script); os.chmod(f"{tb}/{name}", 0o755)
        if plant == "mlir-zero":
            if not MLIR: print("ax-array-fuzz: --plant mlir-zero needs the MLIR tools"); return 2
            os.symlink(f"{BIN}/mlir-translate", tb + "/mlir-translate")
            tool("mlir-opt", f"[ \"$1\" = --version ] || sed -i '{PLANT[plant]}' \"$1\"\nexec '{BIN}/mlir-opt' \"$@\"\n")
        elif plant:
            real = next((shutil.which(f"opt{v}") for v in ("", "-22", "-21", "-20", "-19", "-18", "-17") if shutil.which(f"opt{v}") and shutil.which(f"llc{v}")), None)
            if not real: print("ax-array-fuzz: --plant needs LLVM's opt and llc"); return 2
            os.symlink(shutil.which(os.path.basename(real).replace("opt", "llc")), tb + "/llc")
            tool("opt", f"for x in \"$@\"; do case \"$x\" in */p.ll|p.ll) sed -i '{PLANT[plant]}' \"$x\";; esac; done\nexec {real} \"$@\"\n")
        work = [(k, v, plant, tb, False) for k, v in FIXED.items()] + [(f"seed {s}", program(s), plant, tb, True) for s in range(seed, seed + count)]
        failed = 0
        with cf.ThreadPoolExecutor(jobs) as ex:
            for name, bad, src in ex.map(lambda w: check(*w), work):
                if bad:
                    failed += 1
                    print(f"FAIL {name}: " + "\n     ".join(bad))
                    if failed == 1 and not plant: print(src[-5000:])
        print(f"ax-array-fuzz: {len(work)} programs, {failed} failed ({'with' if MLIR else 'without'} AX_MLIR=cpu)")
        return 1 if failed else 0
sys.exit(main())
