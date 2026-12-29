#!/usr/bin/env python3
"""The gate of our own backend (ADR-0212, ADR-0224). LLVM (opt and llc) and binutils are the independent judges.

  scripts/ax-own-test.py                all parts, over the docs snippets, demos, benches and apps
  scripts/ax-own-test.py FILE.ax ..     only compare these programs
  options: -j N (default 8), --part forms|refuse|divide|self|jit|agree|planted, --gc-only, --no-gc, -v

forms    every instruction form the encoders write: x86-64 disassembled by objdump, arm64 against LLVM's assembler
refuse   IR outside the subset is refused by name, and `ax build` does not fall back to another one
divide   division and remainder by constants, against Python
self     the compiler as LLVM compiles it, linked by link.ax, emits the compiler that our own backend built;
         programs build in every memory mode and with the interpreter in them, with both backends, where
         every C compiler, assembler and linker is a program that fails
jit      each program on the reference evaluator, with and without AX_JIT=own compiling every function
agree    each program built by `ax build` with --backend=llvm and with --backend=own gives the same output, error
         output and exit status, without the collector and with it under stress; and readelf accepts
         every executable
planted  a backend with a wrong instruction in it must be noticed by the same comparison

A program is counted as one of: agree, agree (death), interpreter (it has no native form: a wrapper
around the interpreter is compared), not a program (the build with LLVM fails too), uses freed memory (built, not compared), unsteady (two runs
of the LLVM build differ), timeout (both, after 20 s), LLVM -O0 differs from -O2 (undefined behaviour: our result differs from -O2,
and so does that of LLVM without its optimizer), REFUSED, DIFFER. The last two are printed; DIFFER fails the gate, and so does
REFUSED, because every program here is inside the subset."""
import collections, concurrent.futures as cf, os, random, re, resource, shutil, signal, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AX, NATIVE = ROOT + "/scripts/ax", ROOT + "/compiler/target/native"
SELF = "compiler/selfhost/"
MODULES = ["x64.ax", "a64.ax", "elf.ax", "own.ax", "cpusha.ax"]


def limits(gb=2):
    resource.setrlimit(resource.RLIMIT_AS, (gb << 30, gb << 30))      # some probes allocate until they are stopped
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))


def run(cmd, seconds=60, cwd=None, cap=2, **env):
    """(status, output, error output); status "timeout" after killing the whole group"""
    e = {k: v for k, v in os.environ.items() if not k.startswith("AX_") or k == "AX_HOST"}
    p = subprocess.Popen(cmd, cwd=cwd, env={**e, **env}, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, start_new_session=True, preexec_fn=lambda: limits(cap))
    try:
        out, err = p.communicate(timeout=seconds)
        return p.returncode, out, err
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        p.communicate()
        return "timeout", b"", b""


def tools(tmp, mutate=None):
    """own_cc and x64_forms, built from (a changed copy of) the backend's modules"""
    d = tempfile.mkdtemp(dir=tmp)
    for m in MODULES:
        s = open(f"{ROOT}/{SELF}{m}").read()
        if mutate and m == mutate[0]:
            assert s.count(mutate[1]) == 1, f"planted: {mutate[1]!r} is not once in {m}"
            s = s.replace(mutate[1], mutate[2])
        open(f"{d}/{m}", "w").write(s)
    names = ["own_cc"] if mutate else ["own_cc", "x64_forms", "a64_forms"]
    for n in names:
        shutil.copy(f"{ROOT}/{SELF}tests/{n}.ax", d)
        r = run([AX, "build", "--native-only", f"{d}/{n}.ax"], 300)
        if r[0] != 0: sys.exit(f"cannot build {n}: {r[1].decode()}")
    return d


def forms(d):
    r = run([d + "/x64_forms", d + "/f.bin"])
    want = r[1].decode().split("\n")[:-1]
    o = subprocess.run("objdump -D -b binary -m i386:x86-64 -M intel --no-show-raw-insn".split() + [d + "/f.bin"],
                       capture_output=True, text=True, check=True).stdout
    got = [re.sub(r" +", " ", m[1]).split(" #")[0].strip() for m in re.finditer(r"^ *[0-9a-f]+:\t(.*)$", o, re.M)]
    bad = [(w, g) for w, g in zip(want, got) if w != g]
    for w, g in bad[:10]: print(f"  wanted {w!r}, objdump says {g!r}")
    ok = not bad and len(want) == len(got) > 100000
    print(f"forms: {len(want)} instructions, {len(got)} disassembled, {len(bad)} differ")
    return forms_arm(d) and ok


def forms_arm(d):
    """the instructions for Apple Silicon, against LLVM's assembler"""
    r = run([d + "/a64_forms", d + "/a.bin"])
    want = r[1].decode().split("\n")[:-1]
    o = subprocess.run([llvm_tool("llvm-mc"), "-triple=arm64-apple-macosx", "-mattr=+sha2", "-show-encoding"], input="\n".join(want), capture_output=True, text=True)
    asm = [bytes(int(x, 16) for x in m.split(",")) for m in re.findall(r"encoding: \[(.*?)\]", o.stdout)]
    code = open(d + "/a.bin", "rb").read()
    ours = [code[i:i + 4] for i in range(0, len(code), 4)]
    bad = [(w, a.hex(), b.hex()) for w, a, b in zip(want, asm, ours) if a != b]
    for w, a, b in bad[:10]: print(f"  {w!r}: LLVM {a}, ours {b}")
    if o.stderr: print(o.stderr[:500])
    print(f"forms: {len(want)} arm64 instructions, {len(asm)} assembled, {len(bad)} differ")
    return r[0] == 0 and not bad and not o.stderr and len(want) == len(asm) == len(ours) > 40000 and mac_files(d)


def mac_files(d):
    """LLVM reads the program and the library we write for a Mac, and each looks for our names in the right place"""
    env, ok = {"AX_HOST": "darwin-arm64"}, True
    open(d + "/m.ax", "w").write("fn lsum(n: i64) -> i64 { let l = [n, 2]  l[0] + l[1] }\nfn main() -> i64 { print(lsum(4))  0 }\n")
    for out, emit, link, src in (("m.exe", "emit", "mac-exe", [ROOT + "/" + SELF + "rt.ax"]), ("m.dylib", "emit-applib", "mac-lib", [])):
        lls = []
        for how, f in [(emit, d + "/m.ax")] + [("emit-lib", f) for f in src]:
            lls.append(f"{d}/{out}.{len(lls)}.ll")
            open(lls[-1], "wb").write(run([NATIVE + "/axc", how, f], 60, **env)[1])
        r = run([NATIVE + "/axc", link, f"{d}/{out}", *lls], 60)
        o = subprocess.run([llvm_tool("llvm-objdump"), "--macho", "--private-headers", "--bind", "--exports-trie", f"{d}/{out}"], capture_output=True, text=True)
        lost = [x for x in o.stdout.split("\n") if re.search(r"libSystem +_(ax|g)_", x)]
        good = r[0] == 0 and o.returncode == 0 and not o.stderr and not lost and "LC_BUILD_VERSION" in o.stdout and "_ax_lsum" in o.stdout
        if not good: print(f"  {out}: link {r[0]} {r[1][-200:]}, objdump {o.returncode} {o.stderr[:300]}", *lost[:5], sep="\n    ")
        ok &= good
    print("mac files:", "read by LLVM" if ok else "WRONG")
    return ok


# how the collector takes the registers (llvm.ax ll_gc_linux_roots); compiled when nothing is changed before
REGS = ('declare i64 @g(i64)\ndefine i64 @f(i64 %b) nounwind {\nCALL%q = inttoptr i64 %b to i64*\ncall void asm "movq %rbx, 0(%rdi); movq %rbp, 8(%rdi); '
        'movq %r12, 16(%rdi); movq %r13, 24(%rdi); movq %r14, 32(%rdi); movq %r15, 40(%rdi)", "{di},~{memory},~{dirflag},~{fpsr},~{flags}"(i64* %q)\nret i64 17\n}\n')
REFUSED = [
    ("inline assembly", 'define i64 @f() nounwind {\n%a = call i64 asm "nop", "=r"()\nret i64 %a\n}\n', "inline assembly"),
    ("other registers saved", REGS.replace("CALL", "").replace("%rbx, 0", "%rax, 0"), "inline assembly"),
    ("registers saved after a change", REGS.replace("CALL", "%c = call i64 @g(i64 %b)\n%d = call i64 @g(i64 %b)\n"), "already changed one"),
    ("vector type", "define i64 @f(<2 x i64> %a) nounwind {\nret i64 0\n}\n", "type is not supported"),
    ("unknown instruction", "define i64 @f(i64 %a) nounwind {\n%b = frobnicate i64 %a, 1\nret i64 %b\n}\n", "instruction is not one"),
    ("addition of bytes", "define i64 @f(i64 %a) nounwind {\n%x = trunc i64 %a to i8\n%y = add i8 %x, 1\n%r = zext i8 %y to i64\nret i64 %r\n}\n", "type is not supported here: `%y = add i8 %x, 1`"),
    ("128 bits", "define i64 @f(i64 %a) nounwind {\n%x = zext i64 %a to i128\n%r = trunc i128 %x to i64\nret i64 %r\n}\n", "type is not supported here: `%x = zext"),
    ("unsigned division", "define i64 @f(i64 %a) nounwind {\n%r = udiv i64 %a, %a\nret i64 %r\n}\n", "instruction is not one"),
    ("two variable indices", "define i64 @f([4 x i64]* %p, i64 %a) nounwind {\n%q = getelementptr [4 x i64], [4 x i64]* %p, i64 %a, i64 %a\n%r = load i64, i64* %q\nret i64 %r\n}\n", "more than one variable index"),
    ("unknown line", "define i64 @f() nounwind {\nret i64 0\n}\n!llvm.module.flags = !{}\nmodule asm \"nop\"\n", "line is not one"),
    ("missing block", "define i64 @f() nounwind {\nbr label %x\n}\n", "block that does not exist"),
    ("open function", "define i64 @f() nounwind {\nret i64 0\n", "without a closing brace"),
    ("defined twice", "define i64 @f() nounwind {\nret i64 0\n}\ndefine i64 @f() nounwind {\nret i64 1\n}\n", "defined twice"),
]


def refuse(d):
    ok = True
    for name, ir, want in REFUSED:
        open(d + "/r.ll", "w").write(ir)
        r = run([d + "/own_cc", d + "/r.ll", d + "/r.o"])
        good = r[0] == 1 and b"own backend: refused" in r[1] and want.encode() in r[1] and not os.path.exists(d + "/r.o")
        ok &= good
        if not good: print(f"  {name}: {r}")
    open(d + "/r.ll", "w").write(REGS.replace("CALL", ""))
    r = run([d + "/own_cc", d + "/r.ll", d + "/r.o"])
    if r[0] != 0:
        ok = False
        print(f"  saving the registers first: {r}")
    # what the IR of no program contains, so the command line is tried with a broken setting instead
    open(d + "/p.ax", "w").write("fn main() -> i64 { print(1)  0 }\n")
    r = run([AX, "build", d + "/p.ax"], AX_BACKEND="none")
    s = run([AX, "build", "--backend=none", d + "/p.ax"])
    if r[0] != 1 or b"unknown AX_BACKEND=none" not in r[2] or s[0] != 1 or os.path.exists(d + "/p"):
        ok = False
        print(f"  an unknown backend: {r} {s}")
    print(f"refuse: {len(REFUSED)} texts and an unknown backend, {'all by name' if ok else 'NOT all as expected'}")
    return ok


def divide(d):
    """division and remainder by constants, against Python: powers of two have code of their own"""
    r = random.Random(1)
    xs = [s * (1 << k) + e for k in range(63) for s in (1, -1) for e in (-1, 0, 1)] + [-1 << 63, (1 << 63) - 1]
    xs += [r.randint(-1 << 63, (1 << 63) - 1) for _ in range(100)]
    ds = [1 << k for k in range(33)] + [3, 10, 1000003, -2, -4]
    fns, tests, n = "", "", 0
    for op in ("sdiv", "srem"):
        for i, y in enumerate(ds):
            fns += f"define i64 @{op}{i}(i64 %a) noinline nounwind {{\n%r = {op} i64 %a, {y}\nret i64 %r\n}}\n"
            for x in xs:
                q = abs(x) // abs(y) * (1 if (x < 0) == (y < 0) else -1)
                w = q if op == "sdiv" else x - q * y
                tests += f"%a{n} = call i64 @{op}{i}(i64 {x})\n%c{n} = icmp ne i64 %a{n}, {w}\nbr i1 %c{n}, label %bad, label %n{n}\nn{n}:\n"
                n += 1
    fns += "define i64 @ax_args_n() nounwind {\nret i64 0\n}\ndefine i64 @ax_args_p() nounwind {\nret i64 0\n}\n"
    open(d + "/d.ll", "w").write(fns + "define i32 @main(i32 %x, i8** %y) nounwind {\n" + tests + "ret i32 0\nbad:\nret i32 1\n}\n")
    a = run([d + "/own_cc", d + "/d.ll", d + "/d", NATIVE + "/own.exe"])
    b = run([d + "/d"]) if a[0] == 0 else a
    print(f"divide: {n} results, {'all right' if b[0] == 0 else f'WRONG: {b}'}")
    return b[0] == 0


MODES = [{}, {"AX_GC": "1"}, {"AX_MEMORY": "manual"}, {"AX_MEMORY": "manual-debug"}]
PLAIN = 'fn main() -> i64 { let xs = [40.0, 9.0]  print(sqrt(xs[0] + xs[1]))  0 }\n'
FALLBACK = """effect Ask { gr[2] ask() -> i64 }
handler H for Ask { ask() => resume(1) + resume(100) }
fn body() -> i64 performs ask { print("start")  let a = ask()  a + 1 }
fn main() -> i64 { print(with H { body() })  get([1], 4) }
"""


def llvm_tool(name):
    d = os.environ.get("AX_LLVM_BIN")
    names = [f"{d}/{name}"] if d else [name + v for v in ("", "-22", "-21", "-20", "-19", "-18", "-17")]
    return next((n for n in names if shutil.which(n)), None) or sys.exit(f"ax-own-test: LLVM's {name} not found")


def self_build(tmp):
    """the compiler by LLVM, and programs without a C compiler and without a linker"""
    t, no = tempfile.mkdtemp(dir=tmp), tempfile.mkdtemp(dir=tmp)
    for n in ("clang", "gcc", "cc", "c99", "as", "ld", "ld.lld", "ld.gold", "ld.bfd", "lld"):
        open(f"{no}/{n}", "w").write(f"#!/bin/sh\necho {n} was started >> {no}/started\nexit 99\n")
        os.chmod(f"{no}/{n}", 0o755)
    env, ok = {"PATH": no + ":" + os.environ["PATH"]}, True

    def expect(what, good, text=b""):
        nonlocal ok
        if not good: print(f"  self: {what}\n" + text.decode(errors="replace")[-1500:])
        ok &= good

    open(t + "/gcoff.ll", "w").write("@ax_gc_default = global i64 0\n")
    for cmd in ([NATIVE + "/axc", "llvm-base", t + "/base", t + "/gcoff.ll", NATIVE + "/gc.ll", NATIVE + "/rt.ll"],
                [llvm_tool("opt"), "-O2", NATIVE + "/gen2.ll", "-o", t + "/gen2.bc"],
                [llvm_tool("llc"), "-O2", "-relocation-model=static", "-filetype=obj", t + "/gen2.bc", "-o", t + "/gen2.o"],
                [NATIVE + "/axc", "link-exe", t + "/axc", t + "/base", t + "/gen2.o"]):
        r = run(cmd, 600, cap=16, **env)
        expect(f"{cmd[:2]}: status {r[0]}", r[0] == 0, r[1] + r[2])
    if ok:
        r = run(["bash", "-c", "ulimit -s unlimited; exec \"$0\" emit selfhost/artex.ax axc_main", t + "/axc"], 300, ROOT + "/compiler", cap=16, AX_RT_INLINE="0", AX_STD_DIR=ROOT + "/lib/std", **env)
        expect("the compiler built by LLVM emits another compiler", r[0] == 0 and r[1] == open(NATIVE + "/gen2.ll", "rb").read(), r[2])
    for b in ("own", "llvm"):
        for src, want, status, modes in ((PLAIN, b"7.0\n", 0, MODES), (FALLBACK, b"start\nstart\nstart\n103\n", 1, MODES[:2])):
            for e in modes:
                if e.get("AX_MEMORY") == "manual-debug": status = 1      # it reports the list as a leak
                open(t + "/p.ax", "w").write(src)
                m = run([AX, "build", "p.ax"], 60, t, AX_BACKEND=b, **env, **e)
                p = run([t + "/p"], 20, t, **e) if m[0] == 0 else (None, b"", b"")
                expect(f"{b} {e or 'plain'}: build {m[0]}, run {p[0]}, {p[1]!r}", m[0] == 0 and p[0] == status and p[1].startswith(want), m[1] + m[2] + p[2])
                if os.path.exists(t + "/p"): os.remove(t + "/p")
    expect("a C tool ran", not os.path.exists(no + "/started"), open(no + "/started", "rb").read() if os.path.exists(no + "/started") else b"")
    print("self: " + ("the compiler by LLVM and by itself are the same in what they emit; no C tool ran" if ok else "FAILED"))
    return ok


def compare(d, a, b, seconds, env):
    """run the two executables as the same path in two fresh directories, the first one twice"""
    out = []
    for k, exe in enumerate((a, b, a)):
        w = tempfile.mkdtemp(dir=d)
        os.link(exe, w + "/prog")
        os.mkdir(w + "/at")
        r = run([w + "/prog"], seconds, w + "/at", **env)
        out.append(tuple(x.replace(w.encode(), b"DIR") if isinstance(x, bytes) else x for x in r))
        shutil.rmtree(w)
        if k == 1 and out[0][0] == "timeout": break
    if "timeout" in (out[0][0], out[-1][0]):
        return ("timeout (both)" if out[1][0] == "timeout" else "unsteady"), ""
    if out[0] != out[2]: return ("unsteady" if out[0][0] == out[1][0] else "DIFFER"), f"the exit status: llvm {out[0][0]} | own {out[1][0]}"
    if out[0] == out[1]: return ("agree" if out[0][0] == 0 else "agree (death)"), ""
    return "DIFFER", f"llvm {out[0][0]} {out[0][1][-200:]} {out[0][2][-200:]} | own {out[1][0]} {out[1][1][-200:]} {out[1][2][-200:]}"


# these use a block after they freed it, so two runs of one executable can end differently
FREED = ("docs/design/ownership-2026-12-19/m2.ax", "docs/trust/probes/m02_memtok.ax")


def one(tree, f, gc):
    src, stem = f"{tree}/{f}", f"{tree}/{f}"[:-3]
    env = {"AX_GC": "1"} if gc else {}
    a = run([AX, "build", "--backend=llvm", src], 600, **env)
    if a[0] != 0: return "not a program", ""
    os.rename(stem, stem + ".llvm")
    b = run([AX, "build", "--backend=own", src], 600, **env)
    if b[0] != 0: return ("REFUSED" if b"refused" in b[1] + b[2] else "DIFFER"), (b[1] + b[2]).decode("latin1")[-400:]
    os.rename(stem, stem + ".own")
    e = subprocess.run(["readelf", "-aW", stem + ".own"], capture_output=True, text=True)
    if e.returncode or "arning" in e.stderr or "rror" in e.stderr: return "DIFFER", "readelf: " + e.stderr[:200]
    if f in FREED: return "uses freed memory", ""
    s, m = compare(os.path.dirname(stem), stem + ".llvm", stem + ".own", 20, {**env, **({"AX_GC_STRESS": "20000"} if gc else {})})
    if s == "DIFFER" and ("llvm timeout" in m) != ("own timeout" in m):
        # a slow program near the limit on a busy machine: one longer try. One that hangs still differs.
        s, m = compare(os.path.dirname(stem), stem + ".llvm", stem + ".own", 90, {**env, **({"AX_GC_STRESS": "20000"} if gc else {})})
    if s == "DIFFER" and gc and "out of memory" in m:
        # stress never reuses freed memory, so many regions use up the 2 GB, and where that ends is chance
        s, m = compare(os.path.dirname(stem), stem + ".llvm", stem + ".own", 20, env)
    if s == "DIFFER":
        # code with undefined behaviour (a raw access outside its block) is no evidence either way
        run([llvm_tool("llc"), "-O0", "-relocation-model=static", "-filetype=obj", stem + ".ll", "-o", stem + ".o0"], 600)
        base = [NATIVE + "/" + n + ("gc.exe" if gc else ".exe") for n in ("llvm", "own")]     # the full gate takes LLVM's away
        run([NATIVE + "/axc", "link-exe", stem + ".O0", next(x for x in base if os.path.exists(x)), stem + ".o0"], 600)
        if os.path.exists(stem + ".O0") and compare(os.path.dirname(stem), stem + ".llvm", stem + ".O0", 20, env)[0] == "DIFFER": s = "LLVM -O0 differs from -O2"
    if s.startswith("agree") and b"note: not AOT-native" in a[1]: s = "interpreter"
    return s, m


def copy_tree(tmp):
    tree = tempfile.mkdtemp(dir=tmp)
    names = subprocess.run(["git", "ls-files", "-z", "--", "*.ax", "docs", "bench", "apps"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    for n in names.split("\0"):
        if n and os.path.isfile(f"{ROOT}/{n}"):
            os.makedirs(os.path.dirname(f"{tree}/{n}"), exist_ok=True)
            shutil.copy(f"{ROOT}/{n}", f"{tree}/{n}")
    return tree


def agree(tmp, files, gc, jobs, verbose):
    tree = copy_tree(tmp)
    count = collections.Counter()
    with cf.ThreadPoolExecutor(jobs) as ex:
        for f, (s, m) in zip(files, ex.map(lambda f: one(tree, f, gc), files)):
            count[s] += 1
            if s in ("REFUSED", "DIFFER"): print(f"  {s} {f}: {m}")
            elif verbose or s.startswith("LLVM -O0"): print(f"  {s} {f}")
    print(f"agree ({'collector under stress' if gc else 'no collector'}): {len(files)} programs: {dict(count)}")
    return tree, not count["DIFFER"] and not count["REFUSED"] and count["agree"] > 0


def jitted(tree, f):
    """one program on the reference evaluator, then with every function compiled by the JIT (AX_JIT=own)"""
    src = f"{tree}/{f}"
    if run([AX, "check", src], 120)[0] != 0: return "not a program", "", 0
    env = {"AX_STD_DIR": ROOT + "/lib/std", "AX_RT_CACHE": NATIVE, "AX_GC": "1"}
    out = []
    for e in ({"AX_INTERP": "eval"}, {"AX_JIT": "own", "AX_JIT_WARMUP": "1", "AX_JIT_STATS": "1", "AX_GC_STRESS": "300000"}):
        w = tempfile.mkdtemp(dir=tree)
        r = run([NATIVE + "/axc", "interp-run", src], 20, w, **env, **e)
        # the reference ended in time: a busy machine gets one more, longer try before this is a finding
        if r[0] == "timeout" and out and out[0][0] != "timeout": r = run([NATIVE + "/axc", "interp-run", src], 200, w, **env, **e)
        out.append(r)
        shutil.rmtree(w)
        # it fills memory on purpose: with a collection every 300000 bytes the other run may never get that far
        if b"error: out of memory" in out[0][1] + out[0][2]: return "out of memory", "", 0
    a, b = out
    notes = [l for l in b[2].split(b"\n") if l.startswith(b"jit: ")]
    n = sum(int(m[1]) for l in notes if (m := re.match(rb"jit: (\d+) of (\d+) functions", l)))
    err = b"\n".join(l for l in b[2].split(b"\n") if not l.startswith(b"jit: "))
    if any(b"refused" in l for l in notes) or any(m[1] != m[2] for l in notes if (m := re.match(rb"jit: (\d+) of (\d+)", l))): return "REFUSED", str(notes), n
    if a[0] == "timeout": return "timeout", "", n
    if (a[0], a[1], a[2]) != (b[0], b[1], err): return "DIFFER", f"evaluator {a[0]} {a[1][-200:]} | jit {b[0]} {b[1][-200:]} {err[-200:]}", n
    return ("agree" if a[0] == 0 else "agree (nonzero exit)"), "", n


def jit(tree, files, jobs):
    count, fns = collections.Counter(), 0
    with cf.ThreadPoolExecutor(jobs) as ex:
        for f, (s, m, n) in zip(files, ex.map(lambda f: jitted(tree, f), files)):
            if s.startswith("agree") and n == 0: s = "agree, nothing to compile"
            count[s] += 1
            fns += n
            if s in ("REFUSED", "DIFFER"): print(f"  {s} {f}: {m}")
    print(f"jit: {len(files)} programs, {fns} functions compiled: {dict(count)}")
    return not count["DIFFER"] and not count["REFUSED"] and fns > 0


# errors that still give a program that links and starts
PLANTED = [
    ("signed less-than compiled as less-or-equal", "own.ax", '"slt ") { 12 }', '"slt ") { 14 }'),
    ("a value left in a register that calls destroy", "own.ax", "if cross && ow_saved(c, r) == false {", "if cross && r < 0 {"),
]


def planted(tmp, tree, files):
    ok = True
    for name, *change in PLANTED:
        d, seen, tried = tools(tmp, change), 0, 0
        for f in files:
            stem = f"{tree}/{f}"[:-3]
            if tried == 20 or not os.path.exists(stem + ".own") or not os.path.exists(stem + ".ll"): continue
            if run([d + "/own_cc", stem + ".ll", stem + ".bad", NATIVE + "/own.exe"])[0] != 0: continue
            tried += 1
            seen += compare(os.path.dirname(stem), stem + ".llvm", stem + ".bad", 5, {})[0] == "DIFFER"
        print(f"planted: {name}: noticed in {seen} of {tried} programs")
        ok &= seen > 0
    return ok


def main():
    a, files, part, jobs, gcs = sys.argv[1:], [], None, 8, [False, True]
    while a:
        x = a.pop(0)
        if x == "-j": jobs = int(a.pop(0))
        elif x == "--part": part = a.pop(0)
        elif x == "--gc-only": gcs = [True]
        elif x == "--no-gc": gcs = [False]
        elif x == "-v": pass
        elif x.startswith("-"): sys.exit(__doc__)
        else: files.append(os.path.relpath(os.path.abspath(x), ROOT))
    if not os.path.exists(NATIVE + "/own.exe"): sys.exit("ax-own-test: x86-64 Linux only, after scripts/rebuild-native.sh")
    if files and not part: part = "agree"
    if not files:
        files = subprocess.run(["git", "ls-files", "--", "docs/*.ax", SELF + "demos/*.ax", "bench/*.ax", "apps/*.ax"], cwd=ROOT,
                               capture_output=True, text=True, check=True).stdout.split()
        files.remove("docs/trust/probes/authority/a11_flood.ax")   # endless output, until the memory is used up
    tmp, ok = tempfile.mkdtemp(prefix="ax-own."), True
    try:
        if part in (None, "forms", "refuse", "divide"):
            d = tools(tmp)
            for name, f in (("forms", forms), ("refuse", refuse), ("divide", divide)):
                if part in (None, name): ok &= f(d)
        if part in (None, "self"): ok &= self_build(tmp)
        if part in (None, "jit"):
            # this one writes into a string literal, and what it then prints depends on the heap
            ok &= jit(copy_tree(tmp), [f for f in files if f != "docs/trust/probes/h25_raw_literal_store.ax"], jobs)
        if part in (None, "agree", "planted"):
            tree = None
            for gc in gcs:
                t, good = agree(tmp, files, gc, jobs, "-v" in sys.argv)
                tree, ok = tree or t, ok & good
            if part != "agree": ok &= planted(tmp, tree, files)
    finally:
        shutil.rmtree(tmp)
    print("ax-own-test: " + ("OK" if ok else "FAILED"))
    sys.exit(0 if ok else 1)


main()
