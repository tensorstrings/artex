# Threat model

Measured on 2026-12-19 against commit `e65c34a`. Five compiler lanes were editing the compiler
while this was written. Every "dies named" and every hole below was reproduced by a probe on both
tiers (native `scripts/ax run`, interpreter `axc interp-run`) unless the line says otherwise;
probes are in [`probes/`](probes/), outcomes in [`probes/EXPECTED.md`](probes/EXPECTED.md).

**Update (artex-820.1 and artex-820.7):** the `e09` and `e09b` examples in this
snapshot now fail `ax check`. The checker also rejects unknown names inside
annotations such as `List[Strng]`. See [type name checks](../reference/types.md#dyn)
for coverage and the limits of runtime checks through `Dyn`.

**Update (artex-820.2, artex-820.8 and artex-820.9):** `m01` now fails with `AX0032` before
execution. The checker follows named helpers, including returned aliases
and stores of freshly allocated cells under known Boolean guards. It can
miss stores inside helpers when it cannot resolve the guard.
See [region limits](../reference/stdlib.md#stdregion).

Artex is a pre-1.0 research language. Nothing here has been security-audited. This page says what
the existing mechanisms are meant to stop, what they do not stop, and what is out of scope.

## 1. Bugs in your own program

What each mechanism catches, and when:

| Mechanism | Catches | When | Does not catch |
|---|---|---|---|
| Type checker (`ax check`) | a mismatch between two statically known types (`double("five")`, `true + 3`, `if 5`, a wrong field name on a typed receiver, a non-exhaustive `match` on an enum, a wrong builtin arity for most builtins) | compile time | anything typed `Dyn` or unannotated; a misspelled type name, which is accepted and checks nothing (probe `e09b`); `print("a", 1)` (probe `h30`) |
| Effect rows (`performs`) | an operation escaping a function that declares its row | compile time | functions without a `performs` clause (opt-in); an operation with no handler at all (probe `p15`); a handler missing a clause (probe `h31`); an unknown handler name (probe `h09`) |
| Usage grades (`lin`, `aff`, `gr[n]`) | using a graded parameter the wrong number of times, or passing, storing or rebinding it where uses cannot be counted | compile time | a graded value returned from a function (probe `h02`); repetition by replay |
| `pure fn` | effects, I/O, mutation of arguments in a function marked pure | compile time | nothing outside functions marked `pure` |
| Loop invariants (`while c where inv`) | an invariant not established or not preserved | compile time | loops without one |
| `ax verify` | a false postcondition, call-site precondition, `assert p`, lemma or termination measure, within the profile `artex-verify-1` | only when you run it; never at build or run time | overflow (PROVED is over unbounded integers); anything outside the profile (strings, list contents, records, effects, function values); a wrong obligation (see [trusted-base.md](trusted-base.md#2-the-obligation-walk-verifyax)) |
| The run-time floor | overflow, division by zero, out-of-range index, missing key, failed `Dyn` boundary, no matching `match` arm, unhandled operation, out of memory (list below) | run time, both tiers | the holes table below |
| `std::mc` | a reachable state of a machine you wrote that breaks an invariant; a deadlock; a lasso for "eventually" | when your program or test calls it | anything about code that is not the machine |
| `ax test` | whatever your `test_*` functions check | when you run it | the other tier unless you run it there too |

## 2. Malicious or malformed input to a compiled program

The goal (ADR-0154): every partial operation either works or stops the program with a named,
positioned error, the same on both tiers. Never a sentinel value, never a silent wrap. This holds
for the classes below; the next list is where it does not.

### Dies named (probed, both tiers, same text and exit code unless noted)

| Class | Probe | Exit |
|---|---|---|
| integer overflow in `+`, `-`, `*`, typed or `Dyn` | `p01`, `p02`, `p20` | 1 |
| integer division or remainder by zero | `p03`, `p04` | 1 |
| list index out of range (negative included) | `p05` | 1 |
| string index out of range | `p06` | 1 |
| missing dict key | `p07` | 1 |
| a dict key that is not a `Str` | `p08` | 1 |
| scalar `match` with no matching arm (also in a function's result position) | `p09` | 1 |
| `Dyn` value of the wrong kind meeting a declared type | `p10`, `h11`, `h12`, `h06b` | 1 |
| `Dyn` non-Bool used as a condition | `p11` | 1 |
| ordering a `Str` against a number, or two compound values | `p12`, `p13` | 1 |
| `read_file` of a missing or unreadable path | `p14` | 1 |
| an operation with no handler | `p15` (no position on either tier) | 1 |
| a field read on a value that has no such field | `p16` | 1 |
| a tuple index past the arity of a `Dyn` tuple | `p18` (no position natively; the interpreter prints one) | 1 |
| `panic(msg)`, failed run-time `assert(c, msg)` | `p17`, `p19` | 101 |
| out of memory (malloc fails) | `h28` (native, 300 MB cap) | 1 |

Named deaths are printed on standard output, not standard error (ADR-0170).

### Known ways to get a wrong answer or a crash instead

Each was reproduced; tracker references are in the holes table.

- Ordering a list or dict against a number through `Dyn` (`[1] < 5`): native compares an
  address, the interpreter reads the compound as 0. The two tiers print different answers
  (probe `h01`).
- A narrow integer inside a declared tuple or a generic type argument (`-> (u8, u8)`,
  `Option[u8]`) is not range-checked there. Other declared narrow places are (probe `h04`).
- A list whose element type was inferred (`let xs = [1, 2]`) accepts a pushed `Str`, and reads
  come back unchecked (probe `h06`).
- `set(xs, i, v)` with `i` out of range does nothing, silently (probe `h32`).
- `char_at(s, i)` and `argv(i)` past the end answer `""` (probe `h05`). This is their documented
  total contract, unlike `s[i]`.
- A stack overflow (deep non-tail recursion) is a bare `SIGSEGV`, exit 139, no message, on both
  tiers (probe `h29`). `scripts/ax` raises the stack limit to unlimited, so under `ax run` the same
  program grows memory instead of crashing.
- Under `AX_GC=1`, a list born in a `with Region { .. }` and stored into an outer list through a
  helper function is read back as garbage after the next region: probe `m01` prints `7` instead
  of `[11, 22, 33]`, no error. A use-after-free in code with no raw-memory call.
- A native program built without `AX_GC=1` never frees memory; a long-running program on large
  input runs out of memory (it then dies named, as above).
- A function declared `-> Never` whose body returns a value passes `ax check` and returns it
  (probe `h14`).
- A handler that resumes in non-tail position re-runs the body from its start for each resume,
  so side effects before the operation happen again (probe `h07`). This is the defined semantics
  of the replay lowering on both tiers, not a crash, but it surprises.
- `print` with extra arguments prints only the first, with different bytes per tier (probe `h30`).

## 3. Malicious source code given to the toolchain

Do not run the toolchain on source you do not trust without a sandbox. In more detail:

- **`ax check`** parses and type-checks in the same process. By reading `axc_check`
  (`llvm.ax`) it calls no shell command and runs no user code; this was not audited exhaustively.
  The no-crash fuzz gate (97 malformed shapes plus truncations of 10 programs at every token)
  shows the front end exits 0 or 1, never with a signal, on those inputs. It does not bound time
  or memory: `scripts/ax` sets `ulimit -s unlimited`, and a hostile input can exhaust memory. Run
  it under `ulimit -v` and `timeout`.
- **`ax verify`** does what `ax check` does, then writes a query file to
  `$TMPDIR/axc_vc.<pid>.smt2` and runs `z3` as a subprocess for what the built-in solver leaves
  undecided (`--no-z3` turns that off). The replay check runs your integer functions inside an
  evaluator of the integer fragment (capped at 200,000 steps), not as native code. `--cert`,
  `--lean`, `--receipt` write the files you name; `--receipt` also runs `sha256sum`, `git` in the
  binary's checkout, and looks up `lean` and `quint` on the machine.
- **`ax run`, `ax test`, `ax repl`** execute the program. They are as dangerous as running any
  program.
- **`ax build`** compiles with clang and does not run the program.
- **File names are passed to a shell.** `ax run`, `ax build`, `ax test`, `ax check --native` and
  the interpreter child pass the source path unquoted to `system()`. A file named
  `a$(touch PWNED).ax` makes `ax run` execute `touch PWNED` (probe `inj`, reproduced; `ax check`
  is not affected). Never run these commands on a file name you did not choose. Not tracked in
  the issue tracker as of this writing.
- **The JIT** (`AX_JIT=1`, off by default) writes generated IR to `/tmp/ax_jit_<hash>.so.ll`,
  compiles it with clang, and `dlopen`s `/tmp/ax_jit_<hash>.so`, reusing an existing file of that
  name. The hash is a function of the source, so on a machine shared with other users, another
  user can plant that file. Set `AX_JIT_DIR` to a directory only you can write. (From reading
  `jit.ax`; not probed.)
- **`ax lsp`** runs `axc check` on each edit in a child process, with the same exposure as
  `ax check`.

## 4. A compromised or buggy toolchain dependency

| Dependency | What it could do if compromised or wrong | What would notice |
|---|---|---|
| clang/LLVM | anything: it compiles the compiler and every program | nothing inside Artex |
| the checked-in seed `axc.ll.gz` | a self-reproducing change survives the fixpoint ([trusted-base.md](trusted-base.md#1-the-seed-compiler-and-the-fixpoint)) | nothing; no second compiler exists |
| libc, the kernel | anything | nothing |
| Z3 | a wrong `PROVED by z3 only` / `REFUTED by z3 only` | the receipt lists z3-only verdicts as assumed; `--no-z3` excludes Z3 |
| Lean, Quint, Apalache | a wrong oracle verdict in the test gates (a missed disagreement) | nothing; no verdict depends on them |

## 5. Supply chain

- **A clean build** needs `clang` and this repository: `scripts/rebuild-native.sh` builds `axc`
  from the checked-in seed with clang alone, no network, no package manager. It took 4 min 12 s
  wall and 2.3 GB peak RSS on 2026-12-19 on a shared, heavily loaded machine.
- **The oracles** need Z3 (`z3` on the path), a Lean 4 toolchain under `~/.elan/toolchains/` (the
  scripts call the binary directly and never go through the `elan` proxy, which can download), and
  Quint (Node.js; its Rust evaluator is avoided because it downloads on first use). Apalache 0.62.4
  is installed but unused by the gates. Each oracle script skips, loudly, with exit 0 when its tool
  is missing, so a machine without them passes the suite with those gates skipped.
- **The benchmarks** (`bench/`) need rustc, python3, node and bun for the comparison programs. They
  are not part of any build or test path.
- There is no package manager; `artex.pkg` is only a root marker.

## 6. Concurrency and memory exhaustion

- There is no concurrency beyond the eager nursery (ADR-0143); data races, deadlocks and memory
  ordering are not addressed. All measurements are single-threaded.
- Memory: see §2. Without `AX_GC=1` a native program frees nothing. With it, the collector is
  conservative and costs 2-3x on allocation-heavy work (bench/README.md). Out of memory dies
  named; a stack overflow does not.
- The toolchain itself has no internal memory cap. The compiler compiling itself peaks at about
  2.3 GB; test units that import the compiler can peak near 8 GB. Always run it under a cap.

## 7. Escape hatches: raw memory and foreign calls

The raw-memory intrinsics (`mem_alloc`, `mem_free`, `mem_realloc`, `load8`/`load64`,
`store8`/`store64`, `tag`, `untag`, `cell_val`), the `sys_*` family, and the foreign-function seam
(`dlopen`, `dlsym`, `call3`, `call6`) are unchecked. Once a program uses them, every guarantee
above is off for the memory they touch: no bounds, no types, no named deaths, and the two tiers
may disagree. A read 100 MB past a 16-byte block printed `0` natively and crashed the interpreter
(probe `h26`); a store into a string literal's cell printed different text per tier (probe `h25`).

What the verifier covers: `ax verify` runs a token walk over functions that call `mem_free`
(`verify.ax memtok_obls`). Inside one function it follows blocks born by `mem_alloc` through
`let` aliases, branches and loops, and reports a double free or a use after free with positions.
A pointer that came from a parameter, a call result or a loaded address is reported as foreign,
not checked. The report does not fail the run: `ax verify` prints the `manual … use of p after
free` line and still exits 0 with headline `ok` (probe `m02`; artex-biky). The receipt lists raw
and foreign builtins that a proved function calls under "assumed".

The runtime and collector (`rt.ax`, `gc.ax`) and the libraries `std::sb`, `std::wire`,
`std::net`, `std::vec` and `std::mat` are written over these intrinsics; they are part of the
trusted base.

## 8. Out of scope

- Side channels and timing: nothing in Artex addresses them. Named deaths, the collector and the
  interpreter fallback all make timing depend on data.
- Hardware faults, and any target other than x86-64 Linux.
- Denial of service against the compiler (see §3: run it capped).
- Proof of the toolchain itself (VISION §3: self-verification and metatheory are not started).

## Known holes

Severity: **high** = a silent wrong answer, memory unsafety, or code execution, reachable from
ordinary code; **medium** = a check that says ok about something wrong, where the program later
dies named or the documentation warns; **low** = text, diagnostics, or a documented sharp edge.

Lane: the rules this page was written under do not name the concurrent lanes' areas, so "not
known" means only that; an issue marked `in_progress` in the tracker would be named.

| Hole | Minimal example | Tiers | Severity | Tracker | Lane |
|---|---|---|---|---|---|
| Region escape through a helper is a use-after-free under `AX_GC=1` | `fn stash(o, x) { push(o, x) }` called inside `with Region { let xs = [11, 22, 33] .. }`, then a second region; `get(outer, 0)` prints `7` (probe `m01`) | native with `AX_GC=1` | high | artex-x42m (P0, open); artex-msvc.52 | not known |
| Shell injection through source file names | `ax run 'a$(touch PWNED).ax'` creates `PWNED` (probe `inj`) | toolchain | high (for untrusted file names) | none found | not known |
| Compound ordered against a scalar through `Dyn` | `fn lt(a, b) { a < b }`, `lt([1], 5)`: native `0`, interp `1` (probe `h01`) | both, different answers | high (silent, tiers disagree) | none found; ADR-0156 "not decided" | not known |
| An unknown type name is accepted and checks nothing | `fn f(x: Strng) -> Strng { x + 1 }` checks; `f(1)` prints 2 (probes `e09`, `e09b`) | both | medium (a typo turns checking off silently) | none found (ownership design pass, finding 2) | not known |
| A second definition of a function silently replaces the first | two `fn f` in one flat file: check ok, the last wins (probe `e26`); modules.md says AX0009 | both | low | none found | not known |
| An untyped `main` returning a non-integer | `fn main() { print("hi") }` prints `hi` twice natively, once interpreted; `fn main() { "result" }` prints `result` natively only (probes `e17`, `e17b`) | both, differ | low | none found | not known |
| Narrow integers unchecked inside tuples and generic arguments | `fn f(n: i64) -> (u8, u8) { (n, 1) }`, `f(300)` holds 300; `add8(200, 100)` now dies named (probe `h04`) | both | low | artex-o9u.3 (the declared-slot check) | not known |
| Inferred container elements unchecked | `let xs = [1, 2]`, `push(xs, "three")`, `get(xs, 2)` is `three` (probe `h06`) | both | medium | artex-w8oo | not known |
| A mismatched `push` into a declared list passes `ax check` | `let ys: List[Str] = list()`, `push(ys, 3)`: check ok, run dies named (probe `h06b`); ADR-0167 ruled it should be a check error | both | low | ADR-0167 owner ruling (not yet built) | not known |
| A graded value returned from a function is unrestricted | `fn pass(x: lin i64) -> i64 { x }`, `let u = pass(t)`, `u + u` (probe `h02`) | both | medium | artex-ek33 | not known |
| `var`s updated in a `break`/`continue` loop are `Dyn` after it | `flag + 1` with `flag: Bool` after a `break` loop checks and prints 2 (probe `h03`) | both | medium | artex-i40t (related) | not known |
| A `-> Never` function that returns | `fn bug() -> Never { 5 }`, `print(bug())` prints 5 (probe `h14`); `ax verify` does not trust it (probe `v05`) | both | medium | none found | not known |
| `set` out of range is a silent no-op | `set([1, 2, 3], 10, 99)` (probe `h32`) | both | medium | artex-bxnr.9 | not known |
| Stack overflow is a bare `SIGSEGV` | non-tail recursion to depth 10^7 under `ulimit -s 8192`: rc 139 (probe `h29`) | both | medium | artex-msvc.66 | not known |
| PROVED does not mean "cannot overflow" | `fn inc(x: i64 where x >= 0) -> i64 where result > x { x + 1 }` PROVED; `inc(2^62 - 1)` dies (probe `h08`) | both | medium (by design; misread) | ADR-0154 F1 item 4, ADR-0167 | not known |
| The memory-token report does not fail `ax verify` | `mem_free(p)` then `load64(p, 0)`: a `manual` line, headline `ok`, exit 0 (probe `m02`) | verify | medium | artex-biky | not known |
| Non-tail resume repeats side effects (replay) | `ask() => { let r = resume(1)  r + 100 }` with `print("start")` before `ask()` prints `start` twice (probe `h07`) | both (native falls back) | medium (documented) | artex-puxf.3 (ADR-0087) | not known |
| An operation with no handler, or a handler missing a clause, passes `ax check` | probes `p15`, `h31`: dies named at run time | both | low | artex-msvc.54 | not known |
| An unknown handler name in `with` is ignored | `with NoSuchHandler { 1 }` prints 1 (probe `h09`) | both | low | none found | not known |
| `print` arity unchecked; extra arguments dropped, bytes differ per tier | `print("a", 1)`: native `a` without newline, interp `a\n` (probe `h30`) | both, differ | low | artex-msvc.49 | not known |
| Casts are shallow | a `Dyn` `["a", "b"]` passes a `List[i64]` parameter; `len` works (probe `h12b`); elements die only when read from a declared container (`h12`) | both | low (documented) | ADR-0159 | not known |
| Some native deaths have no position | `t.2` on a `Dyn` pair (probe `p18`); a wrong-arity function value (probe `h13`): the interpreter prints a position and other wording | native | low | artex-rvv3 (related) | not known |
| `AX0022` prints an invariant without its parentheses | `2 * s == i * (i + 1)` is shown as `2 * s == i * i + 1` (probe `q02`) | check | low | none found | not known |
| `ax verify` names the wrong construct | `get(xs, 0)` against `result > 0` reads UNDECIDED about `len(xs)`, not OUTSIDE PROFILE (probe `v07`) | verify | low | artex-b29k (related) | not known |
| `axc interp-run` skips the type checker | `if 1 { print("x") }` fails `ax check` but runs on `interp-run` (probe `h21`) | interpreter | low | none found | not known |
| A Bool whose type is lost prints `1`/`0` | `print(pass(true))` with `pass(x: Dyn)`, `print([true])`, an `==` overloaded by `instance` (probes `h15`, `h23`) | both | low (documented) | ADR-0160 addendum | not known |
| JIT loads a shared object from a predictable `/tmp` path | `AX_JIT=1` reuses `/tmp/ax_jit_<hash>.so` if present (from reading `jit.ax`; not probed) | interpreter with JIT | medium on shared machines | none found | not known |
| Raw memory is unchecked and the tiers differ | probes `h25`, `h26` | both, differ | by design (escape hatch) | artex-msvc.91, artex-l6u5 | not known |
