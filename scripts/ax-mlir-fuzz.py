#!/usr/bin/env python3
"""Agreement of the MLIR array kernels (ADR-0213) with the other tiers: random elementwise expressions and
matrix products over random shapes (empty ones too) and values (NaN, infinities, -0.0, subnormals), run
three ways: the tree-walking interpreter, a native build, and a native build with AX_MLIR=cpu. Output and
exit code must be the same, every number exactly; a NaN's sign and payload do not count. Each program with
kernels must also contain them, so a silently unused kernel is an error.

usage: ax-mlir-fuzz.py [seed] [programs] [jobs] [--plant swap|fma|zero]
Needs the MLIR tools of LLVM 21 (AX_MLIR_BIN, see compiler/selfhost/mlir.ax); without them it says so, exit 3.
--plant puts one error into every kernel's MLIR text; the run must then fail."""
import concurrent.futures as cf, os, random, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AX, AXC = ROOT + "/scripts/ax", ROOT + "/compiler/target/native/axc"
BIN = os.environ.get("AX_MLIR_BIN") or "/usr/lib/llvm-21/bin"
PLANT = {
    "swap": r"s/arith.subf %x, %y : f32/arith.subf %y, %x : f32/",
    "fma": r"s/arith.\(mulf\|addf\|subf\) %x, %y : f32/arith.\1 %x, %y fastmath<contract> : f32/",
    "zero": r"s/%z = arith.constant 0.0 : f64/%z = arith.constant -0.0 : f64/",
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
fn show(p: Dyn, n: i64) -> i64 { for i in 0..n { print(fstr(load_f32(p, i * 4))) }  print("--")  0 }
"""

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
        fns.append(f"fn twice{i}[L](a: Vec[f32, L]) -> Vec[f32, L] {{ let p = print(\"called\")  a + a }}")
        fns.append(f"fn e{i}[N](a: Vec[f32, N], b: Vec[f32, N], c: Vec[f32, N]) -> Vec[f32, N] {{ {e} }}")
        k = [r.randint(0, 2) for _ in range(3)]
        v = [f"vec_tabulate({n}, fn(i) => val(i, {r.randint(0, 999)}, {x}))" for x in k]
        main.append(f"let r{i} = e{i}({', '.join(v)})  show(r{i}, {n})")
        kernels += 1
    for i in range(2):
        m, k, n = (r.choice([0, 1, 2, 5, 11, 12, 13, 15, 16, 17, 24, 29, 33, 40]) for _ in range(3))
        x, y = r.choice([(0, 0), (1, 1), (2, 1), (1, 2), (3, 0), (3, 1)])
        main.append(f"let a{i} = mat_tabulate({m}, {k}, fn(i, j) => val(i * {k} + j, {r.randint(0, 999)}, {x}))")
        main.append(f"let b{i} = mat_tabulate({k}, {n}, fn(i, j) => val(i * {n} + j, {r.randint(0, 999)}, {y}))")
        main.append(f"let c{i} = matmul(a{i}, b{i})  show(c{i}, {m * n})")
        if r.random() < .5:
            fns.append(f"fn g{i}[M, N](c: Mat[f32, M, N]) -> Mat[f32, M, N] {{ (c {r.choice('+-*')} c) / c }}")
            main.append(f"let d{i} = g{i}(c{i})  show(d{i}, {m * n})")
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
    return p.returncode, p.stdout.decode(errors="replace").replace("-nan", "nan"), p.stderr.decode(errors="replace")[-400:]

def check(name, src, bins, need):
    with tempfile.TemporaryDirectory(prefix="axmx") as d:
        open(d + "/p.ax", "w").write(src)
        i = run([AXC, "interp-run", "p.ax"], {"AX_STD_DIR": ROOT + "/lib/std", "AX_INTERP": "eval", "AX_GC": "1"}, d)
        n = run([AX, "run", "--native-only", "p.ax"], {"AX_MLIR": ""}, d)
        m = run([AX, "run", "--native-only", "p.ax"], {"AX_MLIR": "cpu", "AX_MLIR_BIN": bins}, d)
        syms = subprocess.run(["nm", d + "/p"], capture_output=True, text=True).stdout
        bad = []
        if n[0] in (139, 134) or "error: clang" in n[1] or "error[" in n[1]: bad.append(f"the plain native run is broken: {n}"[:600])
        if m[:2] != n[:2]: bad.append("MLIR and native differ: " + diff(m, n))
        if i[:2] != n[:2]: bad.append("interpreter and native differ: " + diff(i, n))
        if need and not ("T mx_matmul" in syms and "T mx_k0" in syms): bad.append("the kernels are not in the program")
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
    for t in ["mlir-opt", "mlir-translate"]:
        if not os.access(f"{BIN}/{t}", os.X_OK): print(f"ax-mlir-fuzz: SKIPPED, no {BIN}/{t} (set AX_MLIR_BIN)"); return 3
    with tempfile.TemporaryDirectory(prefix="axmxbin") as tb:
        bins = BIN
        if plant:
            bins = tb
            os.symlink(f"{BIN}/mlir-translate", tb + "/mlir-translate")
            open(tb + "/mlir-opt", "w").write(f"#!/bin/sh\n[ \"$1\" = --version ] || sed -i '{PLANT[plant]}' \"$1\"\nexec '{BIN}/mlir-opt' \"$@\"\n")
            os.chmod(tb + "/mlir-opt", 0o755)
        work = [(k, v, bins, False) for k, v in FIXED.items()] + [(f"seed {s}", program(s), bins, True) for s in range(seed, seed + count)]
        failed = 0
        with cf.ThreadPoolExecutor(jobs) as ex:
            for name, bad, src in ex.map(lambda w: check(*w), work):
                if bad:
                    failed += 1
                    print(f"FAIL {name}: " + "\n     ".join(bad))
                    if failed == 1 and not plant: print(src[-3000:])
        print(f"ax-mlir-fuzz: {len(work)} programs, {failed} failed")
        return 1 if failed else 0
sys.exit(main())
