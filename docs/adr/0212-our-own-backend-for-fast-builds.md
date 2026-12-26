# ADR-0212: Our own backend for fast builds

- Status: Proposed (bead artex-afz0; first step of the backend ADR-0068 names as the end of the road)
- Date: 2026-12-26
- Tags: backend, x86-64, ELF, linking, ADR-0068, ADR-0116, ADR-0144, ADR-0202

## Context

`ax build` spends its time outside our code. For a small program the front-end check takes 5 ms and writing
the LLVM IR 3 ms. Then clang needs 28 to 43 ms to compile and 30 ms to link. During development that is
the wrong trade: the program is run once and changed again.

ADR-0068 plans a backend of our own. This is its first step: a second backend, chosen by an option, for
fast builds. LLVM stays the default and the one for fast programs. It also is the judge of ours: both compile
the same IR text, so any program is a test.

## Decision

1. **The input is the LLVM IR text that `llvm.ax` already writes.** Nothing before the backend changes, and the
   same file can be given to clang.
2. **Only the subset that our emitter writes is accepted.** It was measured over 370 programs and the compiler
   itself. Every other line, type, constant or instruction is refused with a message that shows the line. The
   build then fails. It never falls back to clang by itself.
3. **One pass per function, no optimizer.** `own.ax` reads a function, lowers it to a short list of machine-like
   instructions, computes live ranges, gives out registers in one linear scan, and writes the code. While
   lowering it does only what costs nothing: copies are followed, constants folded, addresses folded
   into loads and stores, unused results dropped, a comparison joined to its branch, division by a power of two
   made a shift.
4. **`ax build --backend=own`** or `AX_BACKEND=own`, for `build`, `run` and `test`. x86-64 Linux only.
5. **The executable is written directly, without a linker.** The runtime and libc are the same in every build.
   `rebuild-native.sh` therefore links them once into a complete program, the *base* (`own.exe`, and
   `owngc.exe` with the collector). A build copies the base and appends its own code and data as two more
   segments. All addresses are fixed, so every reference is settled while writing.
6. **Where that does not fit, an object file goes to the linker driver:** a program that embeds the interpreter,
   manual memory, a runtime newer than the base, or a libc function the base has no entry for.

The three modules are `x64.ax` (instructions), `elf.ax` (object file and executable) and `own.ax` (IR to code).

### The five traps

- **Tail calls.** ADR-0116 relies on them: a loop must not grow the stack. A call in tail position is a jump
  when its arguments fit the caller's own argument area; a self tail call is a jump to the loop's start.
- **The collector** reads the stack and the registers and treats every word as a possible pointer. A value that
  is needed after a call lies in a callee-saved register or in a stack slot, both of which it reads. No
  pointer is kept only in a changed form.
- **The calling convention** is the System V one, with stack arguments, 16-byte alignment, `al` for a variadic
  call, and small integers extended where they are used.
- **Phi nodes** become a parallel copy on the edge, in an extra block where the edge needs one.
- **Overflow checks** use the flags of the operation itself, and the same message and position follow, because
  they are part of the IR.

## What is trusted

A wrong answer can come from the three modules, from the two values patched into the base, and from the
assumption that our emitter's IR has no undefined behaviour. Checked against outside programs:

- each instruction form against `objdump` (129,086 instructions);
- the files against `readelf` and, for objects, the system's linker;
- the behaviour against clang, on every program of the repository.

## What is refused

Inline assembly (`gc.ll` has some, so the collector itself is always clang's), vectors, `switch`, `invoke`,
atomics, unsigned division, arithmetic on i8 and i16 (they can be loaded, stored and widened), wider types than
i64 except the pair of an overflow check, intrinsics other than the three overflow checks and the frame address, a
`getelementptr` with two variable indices, and module-level assembly. No program of ours needs these today. On a platform other than x86-64 Linux the option is refused.

## Measurements

@@MEASURE@@

## Why not another way

- **A cheaper clang setting.** `clang -O0` halves the compile time but not the linking, and its programs are
  slower than ours. It also does not turn tail calls into jumps, so loops can use up the stack.
- **A faster linker** still is a process that reads the runtime and libc's symbols for every build.
- **Copy-and-patch** needs clang to make its templates and gives slower code. **Cranelift** and **QBE** are good, but
  a dependency in Rust or C is what ADR-0068 wants to remove.
- **Our own IR instead of LLVM's text.** Reading the text costs a third of a second for the whole compiler and
  about a millisecond for a small program. In exchange clang can check every program. This can be changed later.

## Consequences

- `llvm.ax` is now the interface of two backends. A new kind of IR line has to be added to `own.ax` too;
  `scripts/ax-own-test.py` in CI shows it when it is missing.
- An executable of this kind is about 160 KB, because it holds the whole runtime.
- It has no unwind tables and no debug information, as before.
- axc grows by @@GROW@@.

## Next stages (beads under artex-afz0)

1. The JIT: `jit.ax` runs `clang -shared` for each hot region, about 100 ms. The region's code can be written
   into memory in the process. This needs position-independent references to the runtime.
2. The collector's inline assembly (saving the registers), so that the runtime can be ours too.
3. The compiler itself with this backend, for its own edit cycle.
4. Code speed where it is cheap: loop variables kept in registers across calls, division by any constant.
5. arm64 for Apple Silicon.
