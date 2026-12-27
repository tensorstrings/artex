# ADR-0212: Our own backend for fast builds

- Status: Proposed (bead artex-afz0; first step of the backend ADR-0068 names as the end of the road)
- Date: 2026-12-26
- Tags: backend, x86-64, ELF, linking, ADR-0068, ADR-0116, ADR-0144, ADR-0202

## Context

`ax build` spends its time outside our code. For a small program the front-end check takes 5 ms and writing
the LLVM IR 3 ms. Then clang needs 25 to 40 ms to compile and 25 ms to link. During development that is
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
   `rebuild-native.sh` therefore makes a complete program of the runtime once, the *base* (`own.exe`, `owngc.exe`
   with the collector, `owninterp.exe` with the interpreter too; see "The base"). A build copies the base and appends its own code and data as two more
   segments. All addresses are fixed, so every reference is settled while writing.
6. **Where that does not fit, an object file goes to the linker driver:** a runtime or an MLIR kernel given as an
   object file, or a libc function the base has no entry for. Manual memory and a runtime newer than the base get
   a base made on the spot, in 30 ms.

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

### The JIT (`AX_JIT=own`)

`AX_JIT=1` runs `clang -shared` on the whole unit once a function has been called 8 times. `AX_JIT=own` uses our
backend in the same place, and is opt-in in the same way.

- **In memory, no file.** Code and constants are written into fresh pages, which are then made executable and
  no longer writable, before the first call. Data stays in pages that cannot be executed. So no page is ever both.
  There is no cache, no temporary file, and no directory whose owner has to be checked.
- **A region is the hot function and what it calls**, not the whole unit. The unit is parsed and checked once;
  every region is emitted from that.
- **Names of the runtime** are looked up in the running process. Each gets a jump and its address behind the code, so
  the distance to the runtime does not matter.
- **Warmup is 32 calls** (loops: at the first entry). `AX_JIT_WARMUP=n` changes it; 1 compiles everything, which is
  what the tests use. A unit larger than 100 KB must first have run about as long as preparing it takes.
- **Deaths** in compiled code have their position, as in `ax build`. With `AX_DEATH_JSON=1` the JIT is off, because
  compiled code prints a death as text only.
- **A refused region stays interpreted.** `AX_JIT_STATS=1` prints every region with its time, or the reason for the
  refusal; `ax-own-test.py` counts a refusal as an error.
- When the compiler is itself interpreted (a test that imports it), the inner JIT compiles nothing and says so:
  the backend builds strings from raw memory, which an interpreter does not see as strings.

## What is trusted

A wrong answer can come from the three modules, from the three jumps patched into the base, and from the
assumption that our emitter's IR has no undefined behaviour. Checked against outside programs:

- each instruction form against `objdump` (129,086 instructions);
- the files against `readelf` and, for objects, the system's linker;
- the behaviour against clang: output, error output and exit status, without the collector and with it under
  stress, on 266 snippets, demos, benches and apps (264 under the collector). No difference, no refusal. Four more
  programs have undefined behaviour on purpose and differ; clang's own `-O0` and `-O2` differ on them too.
  The test suite and the three program generators also run with `AX_BACKEND=own`;
- two errors planted in the backend were both noticed by that comparison.

## What is refused

Inline assembly other than the one text that saves the registers for the collector, vectors, `switch`, `invoke`,
atomics, unsigned division, arithmetic on i8 (it can be loaded, stored and widened), most uses of i16, wider types than
i64 except the pair of an overflow check, intrinsics other than the three overflow checks and the frame address, a
`getelementptr` with two variable indices, and module-level assembly. No program of ours needs these today. On a platform other than x86-64 Linux the option is refused.

## Measurements

One x86-64 Linux machine that was also doing other work; the least of 15 interleaved builds and of 5 to 9
interleaved runs.

| Milliseconds | calls | loops | list | string |
|---|---|---|---|---|
| `ax build`, clang | 57 | 67 | 74 | 71 |
| **`ax build`, own** | **9.0** | **9.3** | **10.2** | **10.0** |
| of it: the front-end check (both) | 4.4 | 4.6 | 4.6 | 4.7 |
| compile, `clang -O2 -c` | 25 | 30 | 40 | 34 |
| compile, `clang -O0 -c` | 14 | 15 | 17 | 18 |
| link by the clang driver | 25 | 26 | 26 | 27 |
| compile and write the executable, own | 1.0 | 1.1 | 1.1 | 1.1 |
| run, `clang -O2` | 85 | 37 | 45 | 86 |
| run, `clang -O0` | 122 | 199 | 154 | 150 |
| run, own | 94 | 78 | 52 | 87 |
| code and constants, `-O2` / `-O0` / own, bytes | 1827 / 2018 / 1972 | 1875 / 2412 / 2009 | 4282 / 3934 / 3471 | 2787 / 2764 / 2549 |

*calls* is a function that calls itself four times (tak), *loops* a nested loop with division (Collatz), *list*
builds and filters lists, *string* builds strings and walks over them. Plain `fib` is no measure of a backend: the
compiler turns it into a table (ADR-0205), and it runs in 0.4 ms with every backend. With `-O0` the programs
*loops*, *list* and *string* crash on the usual 8 MB stack; the times are with an unlimited one.

Larger programs:

| | clang `-O2` | clang `-O0` | own |
|---|---|---|---|
| ledger (34,000 lines of IR), whole `ax build` | 1.18 s | | 0.26 s |
| the compiler (33 MB of IR), IR to object | 19.0 s | 1.9 s | 0.27 s |
| the compiler, code size | 3.4 MB | 6.0 MB | 4.3 MB |
| that compiler emits its own IR | 2.99 s | 6.03 s | 3.15 s |

The compiler built by our backend writes the same IR for itself, byte for byte.

Linking costs as much as compiling, so an own compiler with the usual linker would still need about 35 ms.
This is why the executable is written directly.

The JIT, one region: clang 50 to 65 ms (then cached), own 0.3 to 0.9 ms, plus once per unit 0.1 ms for a
small one, 10 to 20 ms for 50 to 70 KB of source, and over 2 s for a test that imports the compiler. Whole runs in
milliseconds, warmup 32:

| | reference evaluator | with clang, no cache | with own | default evaluator, no JIT |
|---|---|---|---|---|
| hot scalar loop | 362 | 71 | 12 | 16 |
| merkle tests | 485 | 369 | 219 | 34 |
| std_json tests | 96 | 334 | 107 | 33 |
| algebra tests | 364 | 194 | 47 | 36 |
| air_fri tests | 1943 | 1021 | 828 | 93 |

Warmup 1 to 32 gives the same times where something is hot; at 128 and 512 the hot loop takes 19 and 56 ms.
The last column matters: the JIT belongs to the reference evaluator (`eval.ax`), and the default one (`prep.ax`,
ADR-0198) is faster without a JIT except for hot scalar loops.

## Why not another way

- **A cheaper clang setting.** `clang -O0` halves the compile time but not the linking, and its programs are
  slower than ours. It also does not turn tail calls into jumps, so loops can use up the stack.
- **A faster linker** still is a process that reads the runtime and libc's symbols for every build.
- **Copy-and-patch** needs clang to make its templates and gives slower code. **Cranelift** and **QBE** are good, but
  a dependency in Rust or C is what ADR-0068 wants to remove.
- **Our own IR instead of LLVM's text.** Reading the text and compiling it takes 0.27 s for the whole compiler and
  about a millisecond for a small program. In exchange clang can check every program. This can be changed later.

## Consequences

- `llvm.ax` is now the interface of two backends. A new kind of IR line has to be added to `own.ax` too;
  `scripts/ax-own-test.py` in CI shows it when it is missing.
- An executable of this kind is about 110 KB, because it holds the whole runtime.
- It has no unwind tables and no debug information, as before.
- axc grows by about 120 KB (3%).
- The CI step (`ax-own-test.py -j 4`) takes 3.5 minutes on the machine above and at most 6.5 GB of memory. Two probes
  allocate until they are stopped, so every program may have at most 2 GB.

## No JIT on the default evaluator (measured 2026-12-26)

The next idea was to give `prep.ax` the same JIT. It was measured first, and not built. A copy of `prep.ax` timed every
outermost call of a function that a JIT could take. *Scalar* is today's set: integers, Bools and strings. *Wide* is
any first-order function without effects, closures, input or output, whatever its values. Both are upper bounds, as if
compiled code took no time.

| Programs | whole process | running | of it scalar | of it wide |
|---|---|---|---|---|
| the 29 that really run there (native code has no form for their effects) | 5695 ms | 424 ms | 5 ms | 298 ms |
| of these without `std_hashdict_tests` | 5196 ms | 78 ms | 5 ms | 22 ms |
| ledger, `balance` on 1000 transactions, forced onto it | about 370 ms | 140 ms | 5 ms | 56 ms |
| 184 test files, forced onto it (`ax-test.sh` does this to compare) | | 64 s | 20 s | 49 s |

So a scalar JIT saves at most 0.1% of the time of the programs that use this evaluator, and a wide one 5%, nearly all
of it in one test file. In the test suite the bounds are 1% and 2% of its processor time. The scalar gain there comes from
field arithmetic (`acirmod`, `acir`, `cstark`, `algebralaws`), which `ax test` runs natively anyway.

The time goes elsewhere: 93% of those 5695 ms is reading, checking and preparing. A test that imports the compiler is
read and parsed once to look for refusals and again to run, 2.3 s each time (artex-afz0.7).
Since then it is parsed once: `dynarithdyn_tests` takes 2.7 s there and not 4.9 s (ADR-0206, addition).

This would change with programs that compute much in pure functions and also need a handler that native code refuses.
None in this repository does. Default-on would then still need: the wide set, because the scalar set misses most
functions; a table built from the parse the evaluator already has; and deaths as JSON from compiled code.

## The compiler for the edit cycle

`scripts/rebuild-native.sh --dev` builds axc from source with this backend in 8 s; neither clang nor a linker runs.
The compiler of the last full build emits the source. There is no fixpoint check, and such an axc never becomes a
seed. The gate before a commit is still clang and the fixpoint. One full run of the test suite on such an axc passed.

## The base (2026-12-27, artex-afz0.2)

At first the system's linker made the base from clang's object of the runtime. Now `elf_base` (`elf.ax`) writes it:
`axc own-base out.exe in.ll ..` compiles the IR of the runtime, the collector and the interpreter as one text.

- It is a program with fixed addresses that asks for libc and libm by name. It has the loader's tables and nothing
  else: a hash table, the symbols, one address word per libc function, a start routine that calls `__libc_start_main`.
- All of the runtime's functions and variables are symbols of it, because code from the JIT looks them up by name.
- A linker lets a strong definition win over a weak one. Here the texts come in that order, strong first, and a
  weak definition after another one of the same name is skipped. Two strong ones are an error.
- String constants have the same names in every module. A name that starts with a dot belongs to its module.
- A name that no module and no library defines is an error when the base is made. Otherwise the program would only
  fail when it starts.

A program goes on top of a base as before. axc is such a program: `rebuild-native.sh --own` makes it without clang
and without a linker, runtime included.

| axc | made by clang | made by itself |
|---|---|---|
| compile and link, from its IR | 28 s of processor time | 1.2 s |
| emit the compiler, no collector | 5.0 s | 6.6 s |
| size | 4.3 MB | 5.4 MB |

(The first two rows are from different runs on the same machine; the 28 s is for clang's `-O2` with nothing cached.)

`--own` starts from the compiler of the last build, not from the checked-in seed. The seed is IR text, and
something has to compile it: on a new machine that is clang, once. A seed that is an executable would remove that,
but nobody can read one in a review, and each platform would need its own. So the seed stays text, for now.
`ax-own-test.py --part self` runs `--own` where every C compiler, assembler and linker is a program that fails.

## Next stages (beads under artex-afz0)

1. Done 2026-12-27 (artex-afz0.2): the backend reads the one assembly text that saves the callee-saved registers,
   and refuses it in a function that has already changed one of them. The compiler, the runtime and the collector, all
   from this backend, emit the compiler byte for byte as clang's build does, with and without the collector. The
   base is made without a linker. Still clang's: the default of `ax build`, the first build from the seed, the
   restricted launcher, `AX_JIT=1`, and the last step of an MLIR kernel.
2. Code speed where it is cheap: loop variables kept in registers across calls, division by any constant.
3. arm64 for Apple Silicon.
