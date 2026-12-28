# Inventory of compilers

Written 2026-12-27/28. This file only records what exists. Comparison and advice are in `analysis.md`.

## How to read this file

- **(V)** = a claim by the maker. **(I)** = measured by someone else. **(M)** = from the writer's memory, no source opened; check before use.
- "not found" = looked for, or not listed by the sources opened. It does not mean "does not have".
- Dates and versions of GitHub projects come from the GitHub API, read 2026-12-27/28. "Active" = pushed to in the last month.
- Speed numbers from different rows were taken on different machines. Do not divide one by another.

Contents: 1. FTLC. 2. C and C++. 3. Rust. 4. Linkers. 5. Fast-compile and self-hosted languages. 6. Functional, effect and proof languages. 7. JIT and tiered systems. 8. Back ends and frameworks. 9. Array, tensor and GPU. 10. Compact table of the rest. 11. Speed numbers in one place. 12. How the search was done and where it is thin.

---

## 1. FTLC, the new fast C and C++ compiler

**Found, under exactly that name.** "Faster Than Light Compiler", by Rysana Inc. Sources: [repository](https://github.com/rysana-os/ftlc), [site](https://rysana.com/ftlc). There is a look-alike, `RysanaOS/FTLC`, a JavaScript toy that turns a C subset into wasm. It is not this one.

| Field | Finding |
|---|---|
| Status | Repository public since 2026-12-25; 0.4.28 on 2026-12-27; MIT with a runtime exception |
| Written in | C++23. Self-hosting: stage 2 equals stage 3 byte for byte; first build needs GCC 14+ |
| Size | About 177k lines of compiler; about 256k with its own C/C++ library and runtime (counted from the 0.4.28 source) |
| Front end | One process, whole program, each header read once. The library is embedded in the binary as an image and loaded on demand |
| IR | One SSA IR, about 100 operations, values up to 512 bits |
| Back ends | x86-64, AArch64, WebAssembly. Writes ELF, Mach-O, PE and wasm itself |
| Register allocation | Linear scan with live-range holes and splitting, plus a quick block-local scan |
| Optimiser | About 100 passes: inliner, scalar replacement, value numbering, loop-invariant motion, unrolling, loop and straight-line vectorisers, if-conversion, jump threading, PGO. Each pass has a cheap test first and is skipped if the function has no loops, no floats and so on |
| Parallelism | Work is split by function, largest first; an estimate of the work decides how many threads are worth starting |
| Caching | A function memo: machine code is reused when a 128-bit hash of the function's IR, the facts about its callees, its globals and the options match. The shipped binary carries precompiled runtime functions this way. Optional disk cache (`--cache`) |
| Linking | None in the usual sense. Its `.o` files hold source; code is made at "link" time. Static executables only; no shared libraries, no foreign `.o` or `.a` |
| Diagnostics and tools | JSON errors with fix-its, `--fix`; `--facts` writes per-function JSON (sizes, inlining decisions with reasons, loops vectorised); `ftlc run`; plugins |
| Safety | UBSan only. No ASan, no OpenMP, no coverage |
| JIT / tiers | None. `ftlc run` compiles and runs |
| Best-known idea | Everything in one process, streamed function by function, and never compiling the same function twice |

Numbers:

- **(V)** Builds 405x faster than GCC 16 -O3 (geometric mean, GCC on one thread), run time 1.21x faster, binaries 1.74x smaller ([site](https://rysana.com/ftlc)). A [Hacker News comment](https://news.ycombinator.com/item?id=51066178) says part of the run-time lead is its own malloc.
- **(I)** [Lemire, 2026-12-26](https://lemire.me/blog/2026/12/26/a-c-compiler-that-is-40-times-faster-than-gcc/), v0.4.24, 13 C++ libraries on a Xeon Gold 6548N: one core, GCC 16.2 169 s against 4.1 s (**41x**); all cores 75 s against 2.4 s. GCC -O0 took 78 s. Its code was about **8% slower** on average, and one CRoaring kernel 20x slower. It failed part of three test suites (CRoaring 15 of 27 pass, ada 386 of 462, simdjson 156 of 180). "I would not ship software compiled with FTLC today."
- **(I)** [Pedersen](https://seanpedersen.github.io/posts/c-plus-plus/), v0.4.22, i7-8550U: SQLite in 1.0 s, against 23 s Clang and 68 s GCC; run time about equal.
- **(I)** [Box3D test](https://github.com/steviewee/ftlc-box3d-repro): its code 2.1 to 4.8x slower than GCC's, because vector structs are copied 8 bytes at a time.
- **(I)** [Bend C showdown](https://github.com/Lyamc/bend-c-compiler-showdown), v0.4.28, Windows: 13.8 to 23.4x faster than Clang -O3 to compile; TCC still 1.2 to 1.3x faster than FTLC; ignores `musttail`.

So the vendor's "405x" and the independent "41x" differ by ten times. The project had been public for three days when this was written.

---

## 2. C and C++ compilers

### GCC
- Status: 16.2 exists, 16.1 released 2026-04-30; active ([changes](https://gcc.gnu.org/gcc-16/changes.html)). C++; self-hosting (three-stage bootstrap) (M). About 2.4M lines are needed for x86-64 C alone, by [Makarov's estimate](https://github.com/vnmakarov/mir).
- IRs: GENERIC, GIMPLE (SSA), RTL (M). Front end: one process per file; no query system; precompiled headers and modules (M). Not incremental, except incremental LTO (M).
- Back ends: dozens of targets. Register allocator: LRA, graph colouring with local reload (M). Instruction selection by machine-description patterns (M).
- Optimisations: the full classic set, LTO, PGO, Graphite, loop and SLP vectorisers. GCC 16 vectorises loops with unknown trip count and more early-exit loops.
- Safety: ASan, UBSan, TSan, `-fanalyzer`. Diagnostics: fix-its, SARIF. GCC 16 also gained an experimental Algol 68 front end and C++26 reflection.
- JIT: `libgccjit` library. Linking: external ld, gold, lld, mold.
- Speed: see section 11. Best known for: breadth of targets and mature optimiser.

### Clang / LLVM
- Status: 23.1.8, 2026-12-15; active. C++; Clang can build itself. "Over 20 million lines" for LLVM as a whole, by [Cranelift's page](https://cranelift.dev/).
- IRs: Clang AST, LLVM IR (SSA), SelectionDAG or GlobalISel, Machine IR; ClangIR (an MLIR dialect) in progress. Front end: one process per file; precompiled headers, modules.
- Back ends: about 20 targets. Register allocators: greedy (optimised), fast (-O0). Selection: FastISel, SelectionDAG, GlobalISel. On AArch64 -O0, GlobalISel is still 9.39% slower to compile than FastISel ([Engelke](https://aengelke.net/llvm23-ct.html)).
- Optimisations: full set, ThinLTO, PGO, BOLT. JIT: ORC. Safety: all the sanitizers, static analyser, clang-tidy.
- Compile speed: LLVM 23 is 6.75% faster than 22 at -O3 (sqlite3 10.53%). The gains came from data structures: hash tables without tombstones (1.27%), out-of-line vector growth (0.50%), dominator tree in bump-allocated nodes (0.50%), arrays indexed by block number in place of hash maps ([same source](https://aengelke.net/llvm23-ct.html), by an LLVM developer).
- Best known for: a reusable library design and typed SSA IR.

### MSVC
- Status: Build Tools 14.52, long-term release, in Visual Studio 2026 18.12 ([what's new](https://learn.microsoft.com/en-us/cpp/overview/what-s-new-for-msvc)). Closed source. Written in C++ (M); size not found.
- IRs: front end `c1xx`, back end `c2`; an SSA optimiser (M). Parallelism: `/MP` for files, multi-threaded code generation under LTCG (M). Incremental linking and incremental LTCG (M).
- Targets: x86, x64, ARM64, ARM64EC. 14.52 adds Intel APX for production and SVE/SME work; 14.51 has sample-based PGO in preview.
- Safety: `/analyze`, Control Flow Guard, ASan. Tools: "C++ Dynamic Debugging" recompiles only the function being debugged without optimisation; generally available in 14.52.
- Speed: (V) up to 6% better render-thread time in one Epic sample, 14.50 against 17.14 ([blog](https://devblogs.microsoft.com/cppblog/whats-new-for-cpp-developers-in-visual-studio-2026-version-18-0/), read through a search summary). Compile-time numbers: not found.
- Best known for: PDB debugging, edit-and-continue, LTCG.

### Intel ICX / DPC++
- LLVM-based with Intel's own optimiser additions, SYCL and OpenMP offload (M). Closed product, open SYCL branch. The product page could not be read. Version and numbers: not found.

### TinyCC (tcc)
- Status: old releases, but the `mob` branch is active (2026-12-27). C, self-hosting. No IR: one pass from parser to machine code with a value stack (M). Targets: i386, x86-64, ARM, ARM64, RISC-V 64 (M). Own assembler and linker; `tcc -run` runs C as a script; `libtcc` for JIT use; optional bounds checks (M).
- Speed: still the fastest compile in all three outside tables found (sections 1 and 11). Its code is 0.40 to 0.46 of GCC -O2 speed ([MIR table](https://github.com/vnmakarov/mir)).
- Best known for: one pass, tiny size, run-from-memory.

### chibicc, slimcc, widcc
- chibicc: C11 in C, written as a teaching compiler; last push 2023-10. Emits assembly from the AST with no register allocation (M).
- [slimcc](https://github.com/fuhsnn/slimcc): grew from chibicc, about 85% new code; C89 to C23 and parts of C2Y, `defer`. Can bootstrap a small Linux user space. Needs binutils. Active. widcc is its smaller sibling.

### cproc with QBE
- [cproc](https://sr.ht/~mcf/cproc/): C11 and much of C23, in C99. Needs QBE, an assembler, a linker and an outside preprocessor. Bootstraps on x86-64 and AArch64, Linux and FreeBSD. Speed of code: 0.68 to 0.71 of GCC -O2 ([MIR table](https://github.com/vnmakarov/mir)). QBE is in section 8.

### Kefir
- [Kefir](https://kefir.protopopov.lv/): C17/C23 in C, one author. 0.5.2, 2026-09-15. **Public development has been halted**; bug fixes only by email. An optimising x86-64 compiler with an SSA IR (M). Compile 190 ms and run 640 ms in [rcc's table](https://github.com/rurban/rcc); that is slow to compile for its class.

### lacc
- C89 in C, self-hosting (M). Last push 2022-05. In rcc's table: 23 ms compile, 831 ms run.

### CompCert
- 3.18, 2026-08-30. Written in Rocq and OCaml. 15 compilation passes, each proved to keep the meaning of the program. Targets PowerPC, ARM, x86, RISC-V. Code runs at about 90% of GCC 11 -O1 on 64-bit ARM ([manual](https://compcert.org/man/manual001.html)) (V). Free for research, paid for commercial use (M).
- Register allocation: graph colouring in untrusted OCaml, then checked by a proved validator (M). Best known for: the first realistic verified C compiler, and "check the answer, not the algorithm".

### SDCC
- [4.6.0, 2026-06-22](https://sdcc.sourceforge.net/). C89 to C23 for 8-bit chips: 8051, Z80 family, STM8, HC08, 6502, Padauk, PIC. Global common subexpressions, loop optimisations, a global register allocator, a rule-driven peephole pass. Own assembler and linker. Best known for: optimal register allocation by tree decomposition (M).

### Open64 family and other research C compilers
- Open64, Path64, ORC: five levels of one IR, WHIRL (M). Inactive. libFirm/cparser: graph SSA, SSA-based register allocation without a global interference graph (M); last release 2016. LCC: small, retargetable, described in a book (M); last push 2024. LLVM's Polly and GCC's Graphite carry on the polyhedral work (M).

### New C compilers of the last two years
| Name | What it is | Numbers |
|---|---|---|
| [buster](https://github.com/buster14a/buster) (C) | C17 for AVX-512 chips. "Wavefront": each phase runs over whole arrays with vector instructions. Output file is mapped memory, huge pages | (V) SQLite source, 9.5 MB, to an unoptimised object in 9.8 ms on one Ryzen 9700X thread, 2026-12-14 |
| [cppgm](https://github.com/vishvananda/cppgm) | C and C++11 to 17 for x86-64, AArch64, wasm; boots Linux; runs in a browser | not recorded here |
| [Mucc](https://github.com/Dom-Yan/Mucc) (C) | 1.4.1, 2026-10-27. C17/C23 in one file, with assembler, linker, musl and headers inside; self-hosting, reproduces itself | not found |
| [rcc](https://github.com/rurban/rcc) (C) | 1.2.5, 2026-12-26. C11, x86-64 and arm64, own linker, SSA at -O2 | table in section 11 |
| [CCC](https://github.com/anthropics/claudes-c-compiler) (Rust) | Written by AI agents, Feb 2026. Own SSA IR, 15 passes, assembler, linker, DWARF. x86-64, i686, AArch64, RISC-V. The authors advise against use | 0.37 to 0.44 of GCC -O2 speed (MIR table) |
| [fastcc](https://github.com/moonbit-community/fastcc) | tcc-style compiler in MoonBit | (V) 138k-line v.c: 0.425 s; tcc 0.113 s; clang 1.592 s |
| [xcc](https://github.com/tyfkda/xcc) (C) | Self-hosting; x86-64, arm64, rv64, wasm | rcc table |
| [shecc](https://github.com/sysprog21/shecc) (C) | Self-hosting C subset with an SSA phase; teaching | not found |
| [Cuik / TB](https://github.com/RealNeGate/Cuik) (C) | C11 front end and a sea-of-nodes back end; "unfinished and buggy" | not found |
| [Headerless C](https://github.com/PascalBeyer/Headerless-C-Compiler) (C) | C where declaration order does not matter | not found |
| [cake](https://github.com/thradams/cake) (C) | C23 to C89 translator with ownership checks | rcc table |
| [arocc](https://github.com/Vexu/arocc) (Zig) | C front end, used by Zig for `translate-c` (M) | not found |
| [EDG](https://github.com/edgcpp/compiler) (C) | The well-known commercial C++ front end, now open source | not found |

---

## 3. Rust compilers

### rustc
- Status: 1.101.0, 2026-12-24. Rust; self-hosting (built by the previous release).
- IRs: AST, HIR, THIR, MIR, then LLVM IR or a back end's own ([overview](https://rustc-dev-guide.rust-lang.org/overview.html)). Monomorphisation is collected on MIR; MIR is also optimised while still generic, so the work is done once.
- Front end: **queries**. Each fact ("type of X") is a function with a memo and recorded dependencies. Results are kept on disk; "red-green" marking re-uses a result whose inputs did not change. Parallel front end on by default on nightly since [2026-11-14](https://blog.rust-lang.org/2026/11/16/enabling-parallel-frontend-on-nightly/): with 2 threads a check takes 22% less time, a debug build 14%, an optimised build 12.5%, an incremental build only 3 to 5%.
- Back ends: LLVM; [Cranelift](https://github.com/rust-lang/rustc_codegen_cranelift) and [GCC](https://github.com/rust-lang/rustc_codegen_gcc) as options. [2026 goals](https://goals.rust-lang.org/2026/roadmap-fast-builds.html): a TPDE option, "relink, don't rebuild", Wild.
- Safety: ownership and borrow checking on MIR; Miri interpreter finds undefined behaviour (M). Diagnostics: error codes, fix-its as JSON.
- Linking: rust-lld by default on x86-64 Linux since 1.90 (Rust Performance Book).
- Best known for: borrow checking, the query system, error messages.

### Others for Rust
- [gccrs](https://github.com/Rust-GCC/gccrs) (C++): Rust front end for GCC; active, not complete.
- [mrustc](https://github.com/thepowersgang/mrustc) (C++): emits C; skips borrow checking and assumes the input is right; bootstraps rustc 1.90.0 from source with an identical binary. Kept so that Rust can be built without a Rust binary.
- [forge](https://github.com/0xtlt/forge) (Rust): 0.2.4, 2026-12-25. A non-LLVM optimising back end for rustc plus a content-addressed build store shared by projects. SSA with block parameters, 32-bit handles, 32-byte instructions, direct encoding, merging of equal functions, a function cache per codegen unit. x86-64, AArch64, wasm. **(V)**, Apple M4 Pro ([benchmarks](https://github.com/0xtlt/forge/blob/main/docs/benchmarks.md)): code generation about 5x faster than LLVM; regex-automata at -O3 8.63 s down to 1.93 s CPU; programs run at 0.955x the time of LLVM's; binaries 20 to 52% smaller; the compiler library is 89 MB against 232 MB. No outside check was seen.

---

## 4. Linkers

| Linker | Status | Notes |
|---|---|---|
| [mold](https://github.com/rui314/mold) | 3.1.0, 2026-12-24, **now written in Rust** | Every phase is data-parallel; copies input to output while relocating. macOS and Windows in beta. (V) 4.9x lld, 1.9x wild (median, Aug 2026) |
| [wild](https://github.com/wild-linker/wild) | 0.11.0, 2026-10-24, Rust | Aims to be incremental; not yet |
| lld | with LLVM 23 | Default for Rust on Linux; one binary for ELF, COFF, Mach-O, wasm (M) |
| GNU ld, gold | binutils | gold is deprecated (M) |
| Apple ld, MSVC link | proprietary | MSVC links incrementally (M) |
| Zig's own ELF linker | 0.16+ | Incremental: patches the executable in place |

---

## 5. Fast-compile and self-hosted languages

### Go (gc)
- 1.27.4, Nov 2026; 1.28 in development. Written in Go, self-hosting since 1.5 (M).
- IRs: syntax tree, "unified IR" (also the package export format and the source for inlining), then SSA with generic and per-machine rules written in a small rule language ([README](https://github.com/golang/go/blob/master/src/cmd/compile/README.md)).
- Front end: packages compiled in parallel, a build cache keyed by content; export data carries only what importers need (M). Back end: functions compiled in parallel, largest first (M).
- Optimisations: inlining, devirtualisation, escape analysis, bounds-check removal, PGO. Register allocator: linear-scan style (M). Own assembler and linker; drops unreachable functions; easy cross-compiling (M).
- Memory: concurrent collector; "Green Tea" by default since 1.26. 1.27 calls allocators specialised by size: up to 30% cheaper small allocations, about 1% overall, 60 KB larger binary ([1.27 notes](https://go.dev/doc/go1.27)).
- 1.27 also gives a closure the same name whether or not its parent is inlined, and shares the code. Compile speed: numbers not found.
- Best known for: language and import design that keep builds fast.

### Zig
- 0.17.0, 2026-10-02 (0.17.1 per Wikipedia). Written in Zig, self-hosting. IRs: AST, ZIR (untyped, per file, cached), AIR (typed, per function), MIR per machine (M). Flat arrays and 32-bit indexes (M).
- Back ends: own x86-64 (default for Debug since 0.15), own AArch64 in progress, LLVM for release, C back end.
- 0.15: own back end about 5x faster than LLVM for Debug; type checking, code generation and linking run side by side; compiler builds itself in 10.0 s, down from 13.8 s ([notes](https://ziglang.org/download/0.15.1/release-notes.html)).
- 0.16: the dependency graph between declarations was made free of cycles, which makes incremental builds exact. A one-line change to the compiler: 14 s cold, about 65 ms incremental ([notes](https://ziglang.org/download/0.16.0/release-notes.html)). 0.17: `-fincremental --watch` expected to work for everyone on x86-64 Linux ([notes](https://ziglang.org/download/0.17.0/release-notes.html)). All (V).
- Best known for: comptime, cross-compiling, patching the binary in place.

### Jai
- Closed beta (community reports, Nov 2026). Written in C++ (M). Own x64 back end for quick builds, LLVM for release. (V, old) about 250k lines a second. Full compile-time execution through a bytecode interpreter; the build script is a Jai program (M).

### Odin
- dev-2026-12a. Written in "C++ in a very C style"; not self-hosting by choice; LLVM back end; amd64, arm64, wasm ([FAQ](https://odin-lang.org/docs/faq/)). The grammar can be parsed without a symbol table. Best known for: array-of-structs to struct-of-arrays types.

### V
- weekly.2026.50. Written in V, self-hosting in 0.5 s on an M5 (V). Emits C (then tcc or Clang), and native code. (V) about 100k lines/s through Clang, 700k lines/s through its arm64 back end or tcc ([site](https://vlang.io/)). Best known for: using tcc for debug builds.

### Nim
- 2.4.4. Written in Nim, self-hosting. Emits C, C++ or JavaScript ([site](https://nim-lang.org/)). Memory: ORC, reference counting with cycle collection and moves (M). Nimony ("Nim 3") is a rewrite around a token-stream file format that allows incremental and parallel builds (M).

### D
- DMD 2.114.0 (2026-10-31): written in D, own fast x86 back end (AArch64 in progress (M)). LDC 1.43.0: the same front end with LLVM. GDC: with GCC. Best known for: very fast DMD debug builds; compile-time execution. Compile numbers: not found.

### Hare
- 0.26.3; the site also has a "Hare 1.0 is released!" item ([site](https://harelang.org/)). Compiler in C, self-hosted one in progress (M). QBE back end. Manual memory. Best known for: staying small on purpose.

### C3
- 0.8.7, 2026-12-09. In C (moving to C3 by the GitHub language count), LLVM. Contracts that are checked at compile and run time; full C ABI.

### Vale and Valen
- [Vale](https://github.com/ValeLang/Vale) (Scala), last push 2026-09; [Valen](https://github.com/valen-lang/Valen) is the successor in Rust. Generational references: each object has a number that is checked on use. LLVM.

### Carbon
- Active, experimental; C++, LLVM. Front end built on flat arrays with integer IDs and no pointers. Goals (second-hand): 10M lines/s for lexing and parsing, 1M for checking, 0.1M for lowering. Reported in pull requests: parsing 2.9 to 3.9M, checking 0.96 to 0.99M lines/s.

### Mojo
- 1.3.0; compiler open-sourced 2026-08-18. C++ with MLIR and LLVM (M). Python-like syntax, ownership, compile-time parameters, SIMD types. Elaborates generics in parallel on its own MLIR dialect (KGEN).

### Swift
- 6.4.4, 2026-12-16. C++ and Swift. IRs: AST, SIL (its own SSA with ownership), LLVM IR (M). Request evaluator with dependency tracking for incremental builds (M). Compile-time numbers for 6.4: not found. Memory: reference counting with ownership passes. Best known for: SIL and stable ABI for generics without monomorphisation.

### Roc
- 0.1.0, 2026-11-30, compiler rewritten in Zig. (V) cold debug builds 398 to 874 ms for 10k to 66k lines ([post](https://rtfeldman.com/roc-0.1.0)). Own debug back ends, LLVM for release. Reference counting with in-place update when unique. Whole-program specialisation of closures (lambda sets) (M).

### Virgil
- Active; [written in Virgil](https://github.com/titzer/virgil), self-hosting. Whole-program optimiser; writes x86-64, wasm and JVM output itself, with no C or assembler. Has an interpreter for debug runs. It runs program initialisers at compile time and stores the heap in the binary (M). **Closest neighbour of Artex in shape.**

### Oberon family
- Wirth's [Project Oberon 2013](https://people.inf.ethz.ch/wirth/ProjectOberon/index.html): one-pass compiler for his own RISC5 chip, a few thousand lines, self-hosting (M). [OBNC](http://miasap.se/obnc/): Oberon to C. Others: Active Oberon, Component Pascal/BlackBox, Vishap Oberon (M). Best known for: a compiler small enough to read, and symbol-file fingerprints that decide what must be recompiled (M).

### Free Pascal
- [3.2.4](https://www.freepascal.org/). Written in Pascal, self-hosting. Own back ends for many chips, own assembler and linker on several targets (M). Unit files (`.ppu`) give fast separate builds (M).

### Delphi
- RAD Studio 13.2, 2026-09-17. Closed. The classic Intel compiler is its own; Linux64 and Arm64EC use LLVM (20.1 since 13.2) and gained parallel code generation. (V) best internal rebuild 14x faster than before for those two targets ([copy of press release](https://www.publicnow.com/view/039823178300955EC139E9D07E68394D443FC3A5)). Best known for: speed of its one-pass classic compiler; no number found.

### Ada / GNAT
- Part of GCC; a version with LLVM exists ([guide](https://gcc.gnu.org/onlinedocs/gnat_ugn/)). Front end in Ada, self-hosting. SPARK proves contracts with SMT provers. The binder checks unit consistency and start-up order.

### blood
- [0.0.25, 2026-12-27](https://github.com/anomalyco/blood). Very new. Effects declared as "needs"; service calls resolved at compile time; uses Clang. (V) a one-line change in 3.6M lines is checked in about 0.2 s; unaffected tests are skipped.

### Others in this class
Crystal 1.22.3 (self-hosting, LLVM, whole-program inference), Pony 0.78.2 (actors, reference capabilities, LLVM), Beef 0.43.5 (hot reload), Inko (Rust, LLVM, single ownership), Hylo (value semantics), Austral (linear types, one small OCaml compiler), [kova](https://github.com/kovalang-org/kova) (no LLVM), TypeScript 7.1.2 (below), Red/Rebol, HolyC, Haxe 4.3.7.

**TypeScript 7**: the checker was ported from TypeScript to Go. VS Code check 125.7 s down to 10.6 s, 7.51 s with 8 checkers (secondary source: InfoQ). Files are split among several checkers, which repeat some work but share no locks.

---

## 6. Functional, effect and proof languages

### GHC (Haskell)
- 9.14.2, 2026-12-01; 10.0.1-rc1. Haskell, self-hosting. IRs: Core (typed lambda calculus), STG, Cmm; own code generators, LLVM, JS, wasm (M). Modules in parallel; interface files with fingerprints decide recompilation (M). Rewrite rules written by library authors drive list fusion (M). Best known for: a small typed core and optimisation as many small rewrites. Compile numbers: not found.

### OCaml and OxCaml
- OCaml 5.5.2, 2026-10-23; self-hosting. Two compilers: bytecode and native. Closure or [Flambda](https://ocaml.org/manual/5.5/flambda.html) optimiser. Interface files allow separate builds (M). [OxCaml](https://github.com/oxcaml/oxcaml) (Jane Street): Flambda 2, a new CFG back end, stack allocation by mode, unboxed layouts. Best known for: fast simple native compiler; tagged 63-bit integers like Artex's.

### MLton
- 20241230; pushed 2026-12-22. Standard ML in Standard ML. **Whole program**: removes functors, makes types concrete, control-flow analysis, unboxing, flattening ([guide](https://github.com/MLton/mlton)). Untagged native integers. Own x86/amd64, C and LLVM back ends. Best known for: whole-program compiling as the design. MPL adds parallel fork-join with a collector per task. MLKit uses regions.

### Chez Scheme and nanopass; Racket
- Chez 10.4.1; Scheme, self-hosting. About 50 small passes, each between two precisely described languages; the [nanopass framework](https://nanopass.org/) writes the boilerplate. Direct machine code; no assembler or linker. The older compiler was 1.5 to 2x faster but the new one makes better code (M, from the 2013 paper). Racket 9.4 runs on Chez, with an interpreter for very large forms (M).

### SBCL and other Lisps
- [SBCL 2.6.11](https://www.sbcl.org/), 2026-11-29; in Lisp, self-hosting. Compiles each form to machine code at the prompt; type inference with notes that say what could not be optimised and why. CCL 1.14: known for fast compiling (M).

### Koka
- [3.2.9, 2026-09-17](https://koka-lang.github.io/koka/doc/book.html); Haskell; emits C. Effect types with handlers. **Perceus**: exact reference counts placed by the compiler; **reuse** turns a match-and-rebuild into an update in place. **Evidence passing**: handlers are passed as arguments, so performing an effect is an indirect call. Tail recursion modulo cons.

### Effekt
- 0.90.0, 2026-12-21; Scala. [Lexical handlers](https://effekt-lang.org/), light effect polymorphism. Back ends: JS, Chez, LLVM (M). Best known for: handlers passed as capabilities and second-class functions.

### Lean 4
- 4.37.1; self-hosting; emits C, optional LLVM (M). Reference counts with borrowed parameters ([paper](https://arxiv.org/abs/1908.05647)). New code generator written in Lean (M). 4.36 fixed a quadratic slowdown. Best known for: a proof assistant that is also a compiled language.

### Idris 2
- 0.8.0, 2025-10-31; self-hosting. [Back ends](https://idris2.readthedocs.io/en/latest/backends/index.html): Chez (default), Racket, Gambit, JavaScript, C with reference counts. Quantities 0, 1, many on every binder; quantity 0 is erased.

### CakeML
- v3757; HOL4 and Standard ML. [Verified back end](https://cakeml.org/) for six targets, bootstrapped inside the logic; a verified collector and register allocator (M). Best known for: a compiler whose own binary is proved.

### Unison
- 2.0.2, 2026-11-22; Haskell. [Every definition is named by a hash of its syntax tree](https://www.unison-lang.org/docs/the-big-idea/), with names of dependencies replaced by their hashes. Type checks and test results are kept by hash; there is no build. Runs on Chez or Racket back end (M).

### Others
- Futhark 1.0.1 (section 9). Agda 2.9.0, Rocq 9.3.1 (extraction to OCaml), F* 2026.12.20 (Low* to C; Z3), Dafny 4.11.0 (contracts, Z3; compiles to C#, Go, Java, JS, Python (M)), Verus (Rust with Z3), Liquid Haskell, ATS, Mercury (last push 2025-11), SML/NJ, Poly/ML, Alice, PureScript 0.15.17, Elm 0.19.3, ReScript 12.3.1, Gleam 1.19.2, Grain 0.7.3, MoonBit 1.0 rc (OCaml; wasm, JS, native), Scala 3.10.1, Scala Native 0.5.14, Kotlin 2.5.0, Erlang OTP 28 (BeamAsm JIT), [Bend 2](https://github.com/bendlang/bend) (proofs plus GPU), HVM.

---

## 7. JIT and tiered systems

| System | Tiers | Register allocation / IR | Point of interest |
|---|---|---|---|
| **HotSpot** (Java) | [0 interpreter; 1 C1 plain; 2 C1 light profile; 3 C1 full profile; 4 C2](https://github.com/openjdk/jdk/blob/master/src/hotspot/share/compiler/compilationPolicy.hpp) | C1 linear scan; C2 sea of nodes, graph colouring (M) | Thresholds scale with the length of the compile queue. Calls and loop back-edges counted apart. The AOT cache keeps profiles between runs (JDK 24 to 26); JEP 544 adds machine code |
| **Graal / Native Image** | JIT in Java, or ahead of time | Graph IR, linear scan (M) | Closed world, points-to analysis, start-up heap in the binary |
| **OpenJ9** 0.63 | [cold, warm, hot, very hot, scorching](https://eclipse.dev/openj9/docs/jit/) | Testarossa trees (M) | Methods over 1% of samples go to hot; over 12.5% to scorching after a profiling step. Shared cache holds code; JITServer compiles on another machine |
| **V8** | Ignition, Sparkplug, Maglev, Turbofan | Maglev: SSA on a CFG, one-pass linear allocation | [Left sea of nodes](https://v8.dev/blog/leaving-the-sea-of-nodes): compile time halved. [Maglev](https://v8.dev/blog/maglev) builds specialised SSA straight from feedback |
| **JavaScriptCore** | LLInt, Baseline, DFG, FTL | [B3](https://webkit.org/docs/b3/) SSA then Air; iterated register coalescing in 1,300 lines | [Replaced LLVM](https://webkit.org/blog/5852/introducing-the-b3-jit-compiler/): compile 4.7x faster at equal throughput (V, 2016). IR nodes hold no use lists |
| **SpiderMonkey** | [Baseline interpreter, Baseline, Warp](https://firefox-source-docs.mozilla.org/js/index.html) | MIR, LIR | Inline caches written in a small IR (CacheIR); Warp compiles *that*, so the caches are the profile |
| **LuaJIT** 2.1 | interpreter in assembly, trace compiler | SSA, backward linear allocation (M) | [Traces](https://en.wikipedia.org/wiki/LuaJIT) start at hot loops and calls; everything inlined to a line; allocation sinking (M) |
| **PyPy** | RPython-generated meta-tracing JIT | trace IR | You write an interpreter and get a JIT |
| **Julia** 1.13.5 | interpreter, LLVM JIT per type tuple | LLVM | Code cached per package. 1.13: precompile 30% less time than 1.12. `juliac --trim` |
| **.NET RyuJIT** 10/11 | Tier 0, Tier 1 with dynamic PGO, on-stack replacement | linear scan (M) | [.NET 11](https://devblogs.microsoft.com/dotnet/performance-improvements-in-net-11/): escape analysis, runtime async |
| **CPython 3.15 JIT** | specialising interpreter, copy-and-patch | none | [7 to 8% x86-64 Linux, 11 to 12% AArch64 macOS](https://docs.python.org/3/whatsnew/3.15.html). Secondary posts say it may leave the main branch; not confirmed |
| **Luau, QuickJS, Hermes** | interpreter; Luau and Hermes have native modes | | [Hermes](https://github.com/facebook/hermes) compiles ahead to bytecode |
| **Ruby 4.1** | YJIT, ZJIT (M) | | YJIT: lazy basic block versioning (M) |
| **MIR** (Makarov) | library | section 8 | lazy basic block versioning planned for dynamic languages |
| **TornadoVM, jeandle, Truffle, dex2oat, Mono, BeamAsm, PHP JIT** | | | see section 10 |

One outside measurement of start-up ([ej-technologies, Sept 2026](https://www.ej-technologies.com/blog/2026/09/hotspot-strikes-back-jep-544-and-the-end-of-the-graalvm-startup-monopoly/)): plain JVM 280.5 ms; AOT cache 195.1; with kept machine code 131.6; native image 50.1. (I)

---

## 8. Back ends and frameworks

### QBE
- [Site](https://c9x.me/compile/): "70% of the performance of industrial compilers in 10% of the code". C, about 10k lines (Makarov's count). amd64, arm64, riscv64. SSA; separate spiller and allocator. Emits assembly text. No inliner. Users: cproc, Hare.

### MIR (Makarov)
- [1.1.0, 2026-12-24](https://github.com/vnmakarov/mir). C, 24.3k lines for the x86-64 generator. x86-64, AArch64, ppc64le, s390x, riscv64. Inlining, value numbering, loop-invariant motion, conditional constants, linear scan with splitting (M in part). Has an interpreter for the same IR.
- (V) Ryzen 9900X: a small function in 0.28 ms, 43x faster than gcc -O2; code at 81% of gcc -O2 speed on x86-64, 90 to 92% on two other machines. **Best published ratio of code quality to size.**

### Cranelift
- With Wasmtime 52.0.1. Rust, [about 200k lines](https://cranelift.dev/). CLIF (SSA with block parameters), aegraph mid-end, ISLE rules for selection, regalloc2. Compiles about 10x faster than LLVM; code 14% slower than LLVM's (from a paper on wasm). The aegraph gives about 2% faster code for 7 to 8% compile time, and keeping several forms gives 0.1% ([Fallin, 2026-04](https://cfallin.org/blog/2026/04/09/aegraph/)). Selection rules are partly verified (M).

### TPDE
- [Paper, CGO 2026](https://home.cit.tum.de/~engelke/pubs/2602-cgo1.pdf); C++. One analysis pass, then **one** pass that selects, allocates and encodes. 8 to 26x faster than LLVM -O0 with similar run speed. 4.94x faster than Cranelift; code 1.58x slower than Cranelift's. ELF x86-64 and AArch64.

### Copy-and-patch
- [Paper](https://dl.acm.org/doi/pdf/10.1145/3485513). Machine-code templates are made ahead of time by Clang; the JIT copies and fills holes. The TPDE paper measured it at 19.56x faster than LLVM -O0 on x86-64, code 2.32x slower and 4.27x larger. (I)

### Others
- **MLIR** ([site](https://mlir.llvm.org/)): a framework for many IRs ("dialects") in one. **[libgccjit](https://gcc.gnu.org/onlinedocs/jit/)**: GCC as a library, also ahead of time. **[DynASM](https://luajit.org/dynasm.html)**: assembler templates in C source. **asmjit**: machine-code library with an optional register allocator. **LIBJIT**: 80k lines, quiet. **Binaryen** 134: wasm optimiser, IR made for parallel work. **libFirm**, **MimIR** (formerly Thorin; higher-order graph IR). **GNU lightning**, **sljit**, **Xbyak**, **B3**, **NanoJIT**, **DirectEmit** in Umbra (M).

### E-graph compilers
- [egg and egglog](https://egraphs-good.github.io/): libraries for equality saturation. [eggcc](https://arxiv.org/abs/2609.31887) (OOPSLA 2026) is the full test of the idea: on average **7.9 s plus 1.5 s extraction, against 0.83 s for LLVM -O3**, and slower code (PolyBench 0.571 of the -O0 time, LLVM 0.326). One case study wins by 6.5x.

---

## 9. Array, tensor and GPU

| System | Status | IR and method | Best known for |
|---|---|---|---|
| [ISPC](https://ispc.github.io/ispc.html) | 1.32.0 | own front end on LLVM | "Single program, multiple data" on CPU vector units; `foreach`, `uniform` / `varying` |
| [Halide](https://halide-lang.org/) | 22.1.0 | functional pipeline, LLVM | The *schedule* is apart from the *algorithm*; autoschedulers |
| [TVM](https://tvm.apache.org/docs/) | 0.27.0 | Relax (graph), TensorIR (loops) | Tuning by search with learned cost |
| [XLA](https://openxla.org/xla/architecture) | active | StableHLO, HLO; LLVM or Triton out | Fusion and whole-graph memory planning |
| Triton | 3.9.0 | MLIR dialects, LLVM | Block-level GPU programs in Python |
| [CUDA nvcc](https://docs.nvidia.com/cuda/cuda-compiler-driver-nvcc/index.html) | proprietary | front end split, [NVVM = LLVM](https://developer.nvidia.com/cuda-llvm-compiler), PTX, ptxas | PTX as stable IR, final code by driver JIT; `--threads` |
| [Slang](https://shader-slang.org/) | 2026.24.2 | own IR | Shader modules, generics, automatic derivatives; D3D12, Vulkan, Metal, CUDA, CPU |
| [Taichi](https://docs.taichi-lang.org/docs/overview) | 1.7.4 (2025-07) | CHI IR (M), LLVM, SPIR-V | Data layout declared apart from the computation |
| [IREE](https://iree.dev/) | 3.15.0 | MLIR end to end | Whole models to one small runtime; scheduling is compiled too |
| [Futhark](https://futhark-lang.org/) | 1.0.1 | functional array IR | Fusion and flattening of nested parallelism; uniqueness types for in-place update |
| [Booth](https://github.com/Zaneham/Booth) | 0.6.1 | C, no LLVM | CUDA, Triton and HIP to several GPUs in a small compiler |
| [OpenAssembler](https://github.com/lucialuka/OpenAssembler) | 1.0 | Python | NVIDIA machine code (SASS) assembler |
| tinygrad | 0.15.0 | UOp graph, rewrite rules | Whole ML stack with one tiny IR |
| Others | | | JAX 0.12.2, PyTorch 2.16 (Inductor), Warp 1.20.1, rust-gpu, wgpu/naga 31, DXC, glslang, CUDA Tile IR, SCALE, taco, weld, Dex, Accelerate, Chapel 2.11.0, Codon 0.20.9, Numba 0.68.1 |


---

## 10. Compact table of the rest

Date is the last push; version is the latest release GitHub lists. "-" = no release listed there. One-line descriptions are from the project README or (M).

### C family, small and special

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [8l/scc](https://github.com/8l/scc) | - | - | 2017-03-23 | C | small C compiler (snapshot; suckless scc is separate) |
| [rui314/8cc](https://github.com/rui314/8cc) | - | - | 2024-05-02 | C | C11 teaching compiler, forerunner of chibicc |
| [rswier/c4](https://github.com/rswier/c4) | - | - | 2023-12-26 | C | C in four functions; compiles itself; bytecode |
| [jserv/amacc](https://github.com/jserv/amacc) | - | - | 2025-08-05 | C | small ARM JIT C compiler |
| [libfirm/cparser](https://github.com/libfirm/cparser) | cparser-1.22.0 | 2016-01-02 | 2025-01-09 | C | C front end of libFirm |
| [drh/lcc](https://github.com/drh/lcc) | - | - | 2024-10-06 | C | the book compiler; tree-pattern selection |
| [jyn514/saltwater](https://github.com/jyn514/saltwater) | 0.11.0 | 2020-07-25 | 2025-02-04 | Rust | C in Rust on Cranelift; archived |
| [cc65/cc65](https://github.com/cc65/cc65) | V2.19 | 2020-11-20 | 2026-12-18 | C | 6502 C |
| [z88dk/z88dk](https://github.com/z88dk/z88dk) | v2.5 | 2026-11-11 | 2026-12-28 | Assembly | Z80 C tool set |
| [llvm-mos/llvm-mos](https://github.com/llvm-mos/llvm-mos) | - | - | 2026-12-25 | LLVM | LLVM for 6502 |
| [open-watcom/open-watcom-v2](https://github.com/open-watcom/open-watcom-v2) | - | - | 2026-12-28 | C | DOS, Windows, OS/2; own back end and linker |
| [oriansj/M2-Planet](https://github.com/oriansj/M2-Planet) | Release_1.13.1 | 2025-08-17 | 2026-12-22 | C | C subset for bootstrapping from almost nothing |
| [oriansj/stage0](https://github.com/oriansj/stage0) | Release_0.4.0 | 2020-11-14 | 2026-06-17 | Assembly | hex loader up to a C compiler; auditable start |
| [windelbouwman/ppci](https://github.com/windelbouwman/ppci) | - | - | 2025-10-03 | Python | C, Pascal, wasm and back ends in pure Python |
| [hsutter/cppfront](https://github.com/hsutter/cppfront) | v0.8.1 | 2025-01-31 | 2026-10-28 | C++ | new syntax for C++, to C++ |
| [bext-lang/b](https://github.com/bext-lang/b) | - | - | 2025-10-29 | Rust | modern B compiler |
| [emscripten-core/emscripten](https://github.com/emscripten-core/emscripten) | 7.0.5 | 2026-12-11 | 2026-12-24 | C++ | C and C++ to wasm and JS |
| [andrewchambers/minias](https://github.com/andrewchambers/minias) | - | - | 2026-06-24 | C | tiny assembler for QBE output |

### Systems and general languages

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [beefytech/Beef](https://github.com/beefytech/Beef) | 0.43.5 | 2025-03-19 | 2026-12-23 | C++ | C#-like, LLVM, hot reload |
| [inko-lang/inko](https://github.com/inko-lang/inko) | - | - | 2026-12-26 | Rust | single ownership, LLVM |
| [hylo-lang/hylo-old](https://github.com/hylo-lang/hylo-old) | - | - | 2026-12-15 | Swift | mutable value semantics |
| [austral/austral](https://github.com/austral/austral) | v0.2.0 | 2023-06-27 | 2025-07-28 | OCaml | linear types, small spec, to C |
| [ponylang/ponyc](https://github.com/ponylang/ponyc) | 0.78.2 | 2026-11-12 | 2026-12-28 | C++ | actors, data-race freedom by types |
| [crystal-lang/crystal](https://github.com/crystal-lang/crystal) | 1.22.3 | 2026-11-13 | 2026-12-25 | Crystal | Ruby-like, whole-program inference, LLVM |
| [tinygo-org/tinygo](https://github.com/tinygo-org/tinygo) | v0.45.0 | 2026-12-01 | 2026-12-28 | Go | Go for small chips, LLVM |
| [HaxeFoundation/haxe](https://github.com/HaxeFoundation/haxe) | 4.3.7 | 2025-05-09 | 2026-12-27 | Haxe | one source to many languages; OCaml compiler |
| [borgo-lang/borgo](https://github.com/borgo-lang/borgo) | - | - | 2024-10-27 | Rust | Rust-like, to Go |
| [graydon/rust-prehistory](https://github.com/graydon/rust-prehistory) | - | - | 2024-11-29 | C | the first Rust compiler, in OCaml |

### Functional and proof

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [gleam-lang/gleam](https://github.com/gleam-lang/gleam) | v1.19.2 | 2026-10-12 | 2026-12-27 | Rust | typed, to Erlang and JS |
| [grain-lang/grain](https://github.com/grain-lang/grain) | grain-v0.7.3 | 2026-11-16 | 2026-12-26 | Reason | functional, wasm first |
| [moonbitlang/moonbit-compiler](https://github.com/moonbitlang/moonbit-compiler) | v1.0.0-rc3+59b6157b9 | 2026-12-23 | 2026-12-23 | OCaml | fast builds; wasm, JS, native |
| [purescript/purescript](https://github.com/purescript/purescript) | v0.15.17 | 2026-11-13 | 2026-11-15 | Haskell | Haskell-like, to JS |
| [elm/compiler](https://github.com/elm/compiler) | 0.19.3 | 2026-10-02 | 2026-12-07 | Haskell | best known for friendly errors |
| [rescript-lang/rescript](https://github.com/rescript-lang/rescript) | v12.3.1 | 2026-08-24 | 2026-12-27 | OCaml | typed JS, fast incremental builds |
| [ats-lang/ats-lang.github.io](https://github.com/ats-lang/ats-lang.github.io) | - | - | 2025-06-29 | HTML | dependent and linear types, to C (site) |
| [smlnj/smlnj](https://github.com/smlnj/smlnj) | - | - | 2026-12-25 | Standard ML | continuation-based ML compiler |
| [melsman/mlkit](https://github.com/melsman/mlkit) | v4.7.27 | 2026-11-20 | 2026-12-26 | Standard ML | ML with region memory |
| [MPLLang/mpl](https://github.com/MPLLang/mpl) | v0.5.3 | 2025-01-14 | 2026-12-26 | Standard ML | parallel ML on MLton |
| [agda/agda](https://github.com/agda/agda) | v2.9.0 | 2026-11-13 | 2026-12-27 | Haskell | dependent types |
| [rocq-prover/rocq](https://github.com/rocq-prover/rocq) | V9.3.1 | 2026-12-15 | 2026-12-24 | OCaml | proof assistant with extraction and bytecode |
| [FStarLang/FStar](https://github.com/FStarLang/FStar) | v2026.12.20 | 2026-12-20 | 2026-12-27 | F* | effects and SMT proofs; Low* to C |
| [dafny-lang/dafny](https://github.com/dafny-lang/dafny) | v4.11.0 | 2025-08-25 | 2026-12-28 | C# | contracts and SMT |
| [verus-lang/verus](https://github.com/verus-lang/verus) | release/0.2026.12.20.7c69201 | 2026-12-21 | 2026-12-27 | Rust | proofs for Rust code |
| [ucsd-progsys/liquidhaskell](https://github.com/ucsd-progsys/liquidhaskell) | v0.9.14.1 | 2026-05-07 | 2026-12-28 | Haskell | refinement types by SMT |
| [MercuryLANG/Mercury](https://github.com/MercuryLANG/Mercury) | - | - | 2025-11-08 | Python | logic language with modes; path is a mirror |
| [gluon-lang/gluon](https://github.com/gluon-lang/gluon) | v0.18.4 | 2026-08-06 | 2026-11-02 | Rust | typed embedded script language |
| [clojure/clojure](https://github.com/clojure/clojure) | - | - | 2026-12-26 | Java | JVM |
| [clojurenative/clojurenative](https://github.com/clojurenative/clojurenative) | - | - | 2026-12-26 | C++ | Clojure on LLVM with C++ interop (was jank) |
| [jolt-lang/jolt](https://github.com/jolt-lang/jolt) | v0.8.37 | 2026-12-25 | 2026-12-28 | Scheme | Clojure on Chez Scheme |
| [Clozure/ccl](https://github.com/Clozure/ccl) | v1.14 | 2026-10-28 | 2026-12-24 | Common Lisp | Common Lisp |
| [HigherOrderCO/HVM1](https://github.com/HigherOrderCO/HVM1) | - | - | 2026-09-16 | Cuda | interaction-net runtime |
| [bendlang/bend](https://github.com/bendlang/bend) | - | - | 2026-12-18 | TypeScript | proofs and GPU |

### Dynamic languages compiled ahead or in place

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [matz/spinel](https://github.com/matz/spinel) | 2026.12.22.1 | 2026-12-23 | 2026-12-28 | C | Ruby ahead of time; whole-program inference, to C |
| [PerryTS/perry](https://github.com/PerryTS/perry) | v0.5.1665 | 2026-11-05 | 2026-12-28 | Rust | TypeScript to native, LLVM |
| [vercel-labs/scriptc](https://github.com/vercel-labs/scriptc) | v0.6.0 | 2026-12-15 | 2026-12-28 | TypeScript | TypeScript to native |
| [CanadaHonk/porffor](https://github.com/CanadaHonk/porffor) | alpha-30 | 2026-12-27 | 2026-12-27 | JavaScript | JS ahead of time, own back end |
| [AssemblyScript/assemblyscript](https://github.com/AssemblyScript/assemblyscript) | v0.28.21 | 2026-11-29 | 2026-12-12 | WebAssembly | TypeScript subset to wasm |
| [exaloop/codon](https://github.com/exaloop/codon) | v0.20.9 | 2026-12-13 | 2026-12-24 | Python | static Python on LLVM |
| [Nuitka/Nuitka](https://github.com/Nuitka/Nuitka) | - | - | 2026-12-27 | Python | Python to C, full compatibility |
| [cython/cython](https://github.com/cython/cython) | 3.3.2-1 | 2026-11-25 | 2026-12-27 | Cython | typed Python to C |
| [mypyc/mypyc](https://github.com/mypyc/mypyc) | - | - | 2023-04-17 | - | typed Python to C (issue tracker) |
| [numba/numba](https://github.com/numba/numba) | 0.68.1 | 2026-10-27 | 2026-12-17 | Python | Python numeric JIT, LLVM |
| [php/php-src](https://github.com/php/php-src) | php-8.6.1 | 2026-12-17 | 2026-12-27 | C | PHP; its JIT uses the IR library (M) |
| [ruby/ruby](https://github.com/ruby/ruby) | v4.1.0 | 2026-12-25 | 2026-12-28 | Ruby | Ruby; YJIT, ZJIT (M) |
| [erlang/otp](https://github.com/erlang/otp) | OTP-28.5.0.11 | 2026-12-21 | 2026-12-24 | Erlang | BeamAsm template JIT (M) |
| [dart-lang/sdk](https://github.com/dart-lang/sdk) | - | - | 2026-12-28 | Dart | JIT for development, AOT for release |
| [luau-lang/luau](https://github.com/luau-lang/luau) | 0.751 | 2026-12-18 | 2026-12-18 | C++ | typed Lua, optional native code |
| [bellard/quickjs](https://github.com/bellard/quickjs) | - | - | 2026-12-26 | C | small JS engine |
| [meta/hermes](https://github.com/meta/hermes) | - | - | 2026-12-28 | JavaScript | JS to bytecode ahead of time |
| [oven-sh/bun](https://github.com/oven-sh/bun) | bun-v1.5.0 | 2026-12-18 | 2026-12-28 | Rust | bundler and compiler around JavaScriptCore; now Rust |
| [yuin/gopher-lua](https://github.com/yuin/gopher-lua) | v1.1.2 | 2026-04-01 | 2026-04-01 | Go | Lua in Go |

### JVM, CLR and managed

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [JetBrains/kotlin](https://github.com/JetBrains/kotlin) | v2.5.0 | 2026-12-02 | 2026-12-27 | Kotlin | JVM, JS, native, wasm |
| [barteo/kotlin-compiler-go](https://github.com/barteo/kotlin-compiler-go) | 2.5.0-1 | 2026-12-09 | 2026-12-27 | Go | Kotlin compiler ported to Go |
| [scala/scala3](https://github.com/scala/scala3) | 3.10.1 | 2026-11-11 | 2026-12-27 | Scala | Dotty; fused mini-phases (M) |
| [scala-native/scala-native](https://github.com/scala-native/scala-native) | v0.5.14 | 2026-12-20 | 2026-12-28 | Scala | Scala on LLVM |
| [dotnet/roslyn](https://github.com/dotnet/roslyn) | v4.0.1 | 2021-12-14 | 2026-12-28 | C# | C# compiler as a library; incremental |
| [graalvm/mandrel](https://github.com/graalvm/mandrel) | mandrel-25.0.5.1-Final | 2026-11-22 | 2026-12-24 | - | native image for Quarkus |
| [jeandle/jeandle-jdk](https://github.com/jeandle/jeandle-jdk) | - | - | 2026-12-25 | Java | LLVM JIT inside HotSpot |
| [eclipse-openj9/openj9](https://github.com/eclipse-openj9/openj9) | openj9-0.63.1.1 | 2026-12-17 | 2026-12-25 | Java | IBM JVM |

### Web and bundling

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [evanw/esbuild](https://github.com/evanw/esbuild) | v0.28.2 | 2026-08-08 | 2026-08-09 | Go | parallel, few passes over the tree |
| [swc-project/swc](https://github.com/swc-project/swc) | v1.16.32 | 2026-12-20 | 2026-12-27 | Rust | JS and TS in Rust |
| [oxc-project/oxc](https://github.com/oxc-project/oxc) | oxlint_v1.99.0 | 2026-12-21 | 2026-12-28 | Rust | JS tools in Rust, arena trees |
| [microsoft/typescript-go](https://github.com/microsoft/typescript-go) | typescript/v7.0.2 | 2026-07-08 | 2026-08-31 | Go | merged; archived |
| [WebAssembly/binaryen](https://github.com/WebAssembly/binaryen) | version_134.a | 2026-12-03 | 2026-12-23 | WebAssembly | wasm optimiser |

### Data, query and science

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [duckdb/duckdb](https://github.com/duckdb/duckdb) | - | - | 2026-12-24 | C++ | vectorised query engine, no JIT |
| [PRQL/prql](https://github.com/PRQL/prql) | 0.13.14 | 2026-07-24 | 2026-12-28 | Rust | query language to SQL |
| [souffle-lang/souffle](https://github.com/souffle-lang/souffle) | 2.5 | 2025-03-24 | 2026-10-31 | C++ | Datalog to C++ |
| [fortran-lang/fpm](https://github.com/fortran-lang/fpm) | v0.14.0 | 2026-11-20 | 2026-12-26 | Fortran | Fortran package manager |
| [lfortran/lfortran](https://github.com/lfortran/lfortran) | v0.71.0 | 2026-12-16 | 2026-12-28 | C++ | interactive Fortran; ASR, own and LLVM back ends |
| [flang-compiler/flang](https://github.com/flang-compiler/flang) | - | - | 2026-07-15 | C | classic Flang; the new one is in LLVM |
| [chapel-lang/chapel](https://github.com/chapel-lang/chapel) | 2.11.0 | 2026-12-10 | 2026-12-21 | Chapel | parallel language |
| [weld-project/weld](https://github.com/weld-project/weld) | - | - | 2026-04-13 | Rust | IR across libraries |
| [tensor-compiler/taco](https://github.com/tensor-compiler/taco) | first-taco | 2019-05-30 | 2025-04-14 | C++ | sparse tensor code |
| [grame-cncm/faust](https://github.com/grame-cncm/faust) | 2.95.5 | 2026-11-28 | 2026-12-27 | C++ | audio signals to many targets |
| [AcademySoftwareFoundation/OpenShadingLanguage](https://github.com/AcademySoftwareFoundation/OpenShadingLanguage) | v1.16.2.0 | 2026-12-17 | 2026-12-24 | C++ | shader JIT, LLVM |

### Hardware

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [llvm/circt](https://github.com/llvm/circt) | firtool-1.166.1 | 2026-12-18 | 2026-12-24 | C++ | MLIR for chips |
| [verilator/verilator](https://github.com/verilator/verilator) | - | - | 2026-12-27 | SystemVerilog | Verilog to fast C++; parallel |
| [ghdl/ghdl](https://github.com/ghdl/ghdl) | v6.1.0 | 2026-11-28 | 2026-12-28 | VHDL | VHDL; own, GCC, LLVM back ends |

### GPU and tensor

| Project | Version | Released | Last push | Main language | What it is |
|---|---|---|---|---|---|
| [KhronosGroup/glslang](https://github.com/KhronosGroup/glslang) | 16.7.0 | 2026-12-01 | 2026-12-24 | C++ | GLSL reference front end |
| [microsoft/DirectXShaderCompiler](https://github.com/microsoft/DirectXShaderCompiler) | v1.10.2611 | 2026-12-02 | 2026-12-21 | C++ | HLSL, old LLVM fork |
| [Rust-GPU/rust-gpu](https://github.com/Rust-GPU/rust-gpu) | v0.11.0 | 2026-10-13 | 2026-12-27 | Rust | Rust to SPIR-V |
| [gfx-rs/wgpu](https://github.com/gfx-rs/wgpu) | v31.0.1 | 2026-12-05 | 2026-12-28 | Rust | contains naga shader compiler |
| [NVIDIA/warp](https://github.com/NVIDIA/warp) | v1.20.1 | 2026-12-12 | 2026-12-22 | Python | Python kernels to CUDA and CPU |
| [jax-ml/jax](https://github.com/jax-ml/jax) | - | - | 2026-12-27 | Python | tracing to XLA |
| [pytorch/pytorch](https://github.com/pytorch/pytorch) | v2.16.0 | 2026-12-17 | 2026-12-28 | Python | Dynamo and Inductor |
| [modular/modular](https://github.com/modular/modular) | max/v26.8.0 | 2026-12-17 | 2026-12-27 | Mojo | Mojo and MAX |

### Known, not looked up one by one

Listed so the count is honest. All (M) unless a source is named above.

- **C and C++**: scc (suckless), antcc, bcc, co2cc, aburi, LC3 tools, Movfuscator, ORCA/C, TenDRA, Norcroft, IAR, Keil armcc, Green Hills, HighTec, Cosmic, Cray CCE, NVIDIA HPC (PGI), IBM Open XL, Oracle Studio, AOCC, Fujitsu, NEC, Digital Mars C++, Borland/Embarcadero C++, Zapcc, ellcc, Circle, vast, acwj, TCC forks, GNU Mes (MesCC), stage0-posix, HolyC.
- **Ada, Pascal, Modula, Fortran, COBOL, Algol, BASIC, PL/I**: PTC and Green Hills Ada, Janus/Ada, Turbo Pascal, MoonCompiler, tunnelpascal, Mad-Pascal, GNU Modula-2, ga68 (GCC 16), Algol 68 Genie, gfortran, flang (LLVM), ifx, NAG, GnuCOBOL, gcobol, FreeBASIC, PureBasic, PowerBASIC, Iron Spring PL/I, Eiffel Studio, Liberty Eiffel.
- **Scheme, Lisp, Prolog**: Gambit, Chicken, Bigloo, Guile, Gerbil, Stalin, Ikarus, Larceny, ECL, Clasp, ABCL, LispWorks, Allegro, ClojureWasm, SWI-Prolog, GNU Prolog.
- **Array and maths**: Dyalog APL, Co-dfns, BQN, J, K, SaC, Accelerate, Dex, Halide forks, Tiramisu, Pluto, Triton forks, MATLAB Coder, Octave, R bytecode, Triton-MLIR, CUDA Tile IR, SCALE.
- **Smart contracts**: solc, solx, resolc, Vyper, Sway, Leo, Cairo, Noir, Move, Aiken.
- **Dynamic and other**: elephc, typephp, NetWasm, csharpc, pon, Tov, Red, Rebol, Lisette, ts-rust, Raku/MoarVM, Perl, Tcl TDBC, Factor, GForth, SwiftForth, Pharo/Cog, Self, Strongtalk, Io, Rakudo, HHVM, Pythran, Pyston, GraalPy, TruffleRuby, TornadoVM, Artemis, dex2oat, R8/D8, Mono, NativeAOT, IL2CPP, Burst, Cosmos.
- **Research with a lasting idea**: Self (types from inline caches), Jikes RVM, Trimaran, SUIF, Open64/Path64, Phoenix, Testarossa, Umbra (Flying Start), Tapir/OpenCilk, Alive2 (checks LLVM rewrites), Souper and STOKE (superoptimisers), Vellvm, seL4 binary check, Links, Eff, Frank, Granule, PolyMage.

---

## 11. Speed numbers in one place

**A. One table of 18 C compilers, run by the author of rcc** ([source](https://github.com/rurban/rcc); Linux; compile ms / run ms of the test program). (V for rcc, a fair outside view of the rest)

| Compiler | Compile | Run | | Compiler | Compile | Run |
|---|---|---|---|---|---|---|
| TCC | 5 | 548 | | CCC | 34 | 598 |
| xcc | 8 | 398 | | slimcc | 34 | 557 |
| rcc | 17 | 780 | | scc | 36 | 609 |
| rcc -O3 | 19 | 384 | | GCC -O0 | 57 | 535 |
| **FTLC** | **20** | **142** | | Clang -O0 | 83 | 516 |
| lacc | 23 | 831 | | cake | 92 | 533 |
| antcc | 24 | 460 | | Clang -O2 | 138 | 199 |
| bcc | 29 | 621 | | GCC -O2 | 160 | 196 |
| | | | | Kefir / -O1 | 190 / 198 | 640 / 343 |

**B. Speed of the code made, GCC -O2 = 1.00** ([MIR](https://github.com/vnmakarov/mir), geometric mean of 15 small C programs, Ryzen 9900X): Clang 0.96, MIR 0.81, cproc/QBE 0.68, GCC -O0 0.50, tcc 0.44, CCC 0.41.

**C. Compile speed claims in lines a second.** tcc about 1.2M (138k lines in 0.113 s, fastcc table). V 700k. Carbon parsing 2.9 to 3.9M, checking about 1M. Jai 250k (old). Roc about 25k to 76k for cold debug builds. These use different languages, machines and stages.

**D. Edit and rebuild.** Zig, a compiler of its own size: 14 s cold, 65 ms after a one-line change. blood: 0.2 s for a check in 3.6M lines. rustc parallel front end: 3 to 5% less on incremental builds. (All V.)

---

## 12. How the search was done, and where it is thin

Sources swept:
1. GitHub topic searches: compiler, c-compiler, jit-compiler, optimizing-compiler, compiler-backend, aot-compiler, self-hosted-compiler, transpiler. About 950 rows.
2. GitHub searches limited to repositories made recently, to find new projects.
3. Wikipedia's "List of compilers", both halves, for historic and commercial ones.
4. The compiler list of Compiler Explorer: 7,471 entries, about 517 name families.
5. Web searches per class, and links inside the READMEs opened.

Late searches returned projects already listed, apart from teaching compilers and thin LLVM front ends. That is the sign used for "near the end". It is near-exhaustive for **open-source compilers that people use or discuss**. It is not for these:

- **Closed compilers**: MSVC, ICX, nvcc, Delphi, Jai, IAR, Keil, Green Hills, HighTec, Cray, NEC, IBM XL, Oracle Studio. Few public facts. Rows for them are short.
- **Historic compilers**: hundreds on Wikipedia's list. Only the ones with a lasting idea are here.
- **Teaching compilers**: thousands on GitHub. A few are listed.
- **Compile-speed numbers for functional languages**: none found from a primary source.
- Items marked (M) were not checked. Most are well-known internals (register allocators, IR names).
- No compiler was run. Every number is somebody else's.
