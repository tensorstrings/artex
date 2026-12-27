# ADR-0219: No C compiler and no linker on x86-64 Linux; LLVM's own tools for optimized programs

- Status: Accepted
- Date: 2026-12-27
- Tags: backend, linking, bootstrap, LLVM, ADR-0068, ADR-0212, ADR-0213

## Context

clang did five jobs: it compiled the seed, linked axc, compiled and linked every program, made the JIT's shared
objects, and compiled the array kernels that MLIR wrote. None of the five needs a C compiler: the input is always
LLVM IR. ADR-0212 gave us a backend and a way to write executables. The rest is this decision.

## Decision

On x86-64 Linux nothing runs clang, another C compiler, an assembler or a linker.

1. **`ax build`, `run` and `test` use our own backend by default.** It builds a small program in about 10 ms.
2. **`--backend=llvm` (or `AX_BACKEND=llvm`) is for programs that have to be fast.** LLVM's `opt -O2` and `llc -O2`
   compile the same IR to an object. `link.ax` puts the object on the runtime. The runtime under it is compiled by LLVM
   too. The tools are looked for on the PATH, also as `opt-21` and so on, or in `AX_LLVM_BIN`.
3. **`link.ax` is our linker for objects that LLVM writes.** It reads their sections, symbols and relocations into the tables
   that `own.ax` fills from IR, so `elf.ax` writes the program the same way for both. It knows the nine relocation
   types that `llc` uses for our IR, and refuses everything else by name. It takes several objects.
4. **The seed stays LLVM IR text.** LLVM's `lli` runs it, and it compiles itself into a program: one run, about
   a minute, once per seed. After that the chain is ours. LLVM 18 and 21 gave the same program, byte for byte.
5. **The JIT is our own backend** for `AX_JIT=1` as for `AX_JIT=own`: in memory, with no cache and no files.
6. **MLIR's kernels** go through `opt` and `llc` for the machine at hand, and `link.ax`.
7. `--backend=clang` is an error that names the two others.

**Apple Silicon still uses clang for all of it.** Our backend has no arm64 code yet (artex-afz0.5).

## What it costs

Our backend has no optimizer. The programs measured in ADR-0212 run between as fast and 2.1 times slower than from
clang; a compute-heavy program should be built with `--backend=llvm`. axc itself is built by our backend: it
needs 7.5 s to emit the compiler, against 5.2 s when clang built it, but making it takes 0.8 s and not 30 s.

## What checks it

- `ax-own-test.py` compares our backend with LLVM's over the snippets, demos, benches and apps.
- `--part self` builds the compiler with LLVM and `link.ax`; it must emit the same compiler. Programs are built in every
  memory mode with both backends while every C compiler, assembler and linker is a program that fails.
- The full gate runs the test suite and the fuzzers with both backends.

Two things are weaker than before. Both backends now use our ELF code, so a mistake there no longer shows as a
difference between them; `readelf` still reads every program. And the runtime's own objects are not made by clang any more.

## Why not another way

- **A seed that is an executable** would need no LLVM at all. Nobody can read one in a review.
- **`ld` or `lld` in place of clang's driver** still needs libc's development files and is one more thing to install.
- **Keeping clang as the optimizing backend.** It is the same LLVM, plus a C compiler that is not used.
