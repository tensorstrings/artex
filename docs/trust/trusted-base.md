# The trusted computing base

Measured on 2026-12-19 against commit `e65c34a`. Five compiler lanes were editing the compiler
while this was written; line counts and gate numbers are those of `e65c34a`.

"Trusted" here means: if this part is wrong, a result the toolchain reports can be wrong and no
current check would notice. Sizes are lines in the file, then code lines (lines that are not blank
and not `//` comments), measured with `wc -l` and `grep -cv -e '^\s*//' -e '^\s*$'`.

Two facts apply to every item written in Artex:

- It is compiled by the same compiler (item 1), runs on the same runtime (item 9), and is written
  mostly over `Dyn` values. A miscompile or a runtime bug can make any of them wrong, including the
  certificate checker.
- None of it is verified. No theorem about the language's core (types, grades, effects, the
  gradual boundary) has been stated (VISION §3, "Not started").

The gate numbers quoted were measured by running each gate alone on 2026-12-19 (outcomes in
[`probes/EXPECTED.md`](probes/EXPECTED.md#gates)). The full suite `scripts/ax-test.sh` was not
run for this page. The tracker records that hosted CI runs have not passed (`artex-msvc.70`, open,
last updated 2026-09-08; not re-measured): the gates are run by hand on the development machine.

## Summary

| # | Item | Size | Checked by today |
|---|---|---|---|
| 1 | Seed compiler and the fixpoint | `axc.ll.gz` 538,750 lines of LLVM IR; `rt.ll.gz` 18,945 | the fixpoint (self-reproduction only) |
| 2 | The obligation walk, `verify.ax` | 3,755 / 2,942 | verify-walk fuzz gate, replay check (part of the language) |
| 3 | Native solver `lia.ax` (untrusted for verdicts) and certificate checker `cert.ax` (trusted) | 2,149 / 1,712 and 809 / 672 | `cert.ax` checks `lia.ax`; `cert_tests`, Lean replay check `cert.ax` |
| 4 | Translations to SMT-LIB (`smt.ax`) and Lean (`certio.ax`) | 864 / 667 and 517 / 452 | each other, partly; a shared mistake passes |
| 5 | Z3, Lean, Quint and Apalache | external | nothing inside Artex |
| 6 | Front end: lexer, parser, resolver, type checker, grade, effect and purity checks | 17,095 / 12,268 | test units, fuzz gate for crashes |
| 7 | Code generator, our backend and LLVM | `llvm.ax` 10,313 / 7,497; clang 21.1.8 | difftier gate (evidence, not proof) |
| 8 | Interpreter | `eval.ax` 2,796 / 1,725 | difftier gate |
| 9 | Runtime and collector | `rt.ax` 2,485 / 1,659; `gc.ax` 538 / 357 | test units, GC smoke |
| 10 | Boundary casts | part of `typeck.ax`, `rt.ax`, `eval.ax` | `castbound*_tests`, `tieragree_tests` |
| 11 | Standard library | 21 modules, 4,781 lines | `std_*` test units |
| 12 | Operating system, libc, hardware | external | nothing |

## 1. The seed compiler and the fixpoint

**What it is.** `compiler/seed/axc.ll.gz` (2.83 MB gzipped; 538,750 lines, 18.6 MB of LLVM IR) and
`compiler/seed/rt.ll.gz` (18,945 lines) are the only bootstrap anchor. There is no other compiler:
the Rust host that first built Artex was deleted (ADR-0068/0099). `scripts/rebuild-native.sh`
runs the seed with LLVM's `lli`, which makes it compile itself (`axc_seed`; macOS: clang), uses it to compile the current source (gen1), uses gen1
to compile the source again (gen2), and gen2 again (gen3), and requires gen2 and gen3 to be byte
for byte equal. At `e65c34a` the checked-in seed is itself byte-identical to gen2 (measured with
`cmp`).

**Why it is trusted.** Every binary in the toolchain descends from it. The IR is generated, not
written; nobody reviews half a million lines of it.

**What the fixpoint shows.** That the current source, compiled by itself, reproduces itself: the
compiler is deterministic and its output does not depend on which earlier compiler built it, as
far as compiling its own source goes.

**What it does not show.** That the compiler is correct. A miscompile that the compiler's own
source never triggers is invisible to it. A bug in gen1 that reproduces itself when gen1 compiles
the compiler (the "trusting trust" shape) survives the fixpoint: gen2 and gen3 both carry it and
are equal. Diverse double compilation would need a second, independent compiler; none exists (the
deleted Rust host is in git history; rebuilding it to cross-check was not tried).

**What would catch a bug today.** The fixpoint catches a codegen change that changes the
compiler's own output. The test units and the difftier gate catch miscompiles that show up in a
test (item 7). Nothing catches a self-reproducing bug.

**Plan to shrink.** None recorded. The re-bless rule (`CLAUDE.md`) keeps the seed current.

## 2. The obligation walk (`verify.ax`)

**What it is.** The code that reads a function and builds its verification conditions:
hypotheses from parameter `where`s, branch conditions, earlier `let`s, callee contracts, lemma
facts and asserts, then the goal. It also does the bookkeeping around verdicts: which contracts
are "good" (a greatest fixpoint), the `modulo` and `assuming termination` labels, the termination
entries for ghost uses, the profile classification (`OUTSIDE PROFILE` versus `UNDECIDED`), the
memory-token walk for raw memory, and the receipt. 3,755 lines, 2,942 code.

**Why it is trusted.** It is not verified, and everything downstream sees only what it built. The
solver, the certificate checker, Z3 and Lean all judge the obligation they are handed. If the walk
drops a hypothesis, the verdict can be a false REFUTED; if it invents one or drops a path, the
verdict can be a false PROVED, and the certificate of a wrong obligation is a good certificate.
On 2026-12-13 the first application (`apps/ledger`) found correct code reported
`REFUTED [native, checked]`: the walk lost conditions written with `&&`, `||`, `!` or a Bool
`let`, read a branch that never returns as a value, and lost the facts of nested `if`s (ADR-0164,
"the replay check and the fuzz gate"). No engine could have noticed.

The bookkeeping verdicts carry no certificate at all: the taint and the good-contract fixpoint,
"no recursive call" for a `decreases`, the termination entries, the ε-law lines and the
memory-token lines (ADR-0164 "Open"). The receipt lists the last kinds under "assumed".

**What would catch a bug today.**

- *The replay check* (inside `ax verify`): every REFUTED postcondition of a function whose
  parameters are all `i64` is run on its counterexample by a small evaluator; if the run satisfies
  the postcondition or does not return, the verdict is withdrawn as an `INTERNAL ERROR`. Not
  covered: call-site, `assert` and lemma refutations; functions with a parameter of any other type
  (Bool, lists, records); any false PROVED.
- *The verify-walk fuzz gate* (`scripts/ax-verify-fuzz.sh`): a generator writes branchy integer
  functions (nested `if`/`match`, `&&`/`||`/`!`, early panics, `-> Never` calls, contracts) and
  loops with invariants, runs them natively over a grid of inputs in -4..4, and compares with
  `ax verify --no-z3`. Red on a PROVED with a violating grid input, a REFUTED with none, a
  withdrawn refutation or a rejected certificate. Measured 2026-12-19: 19 batches, 379 functions,
  150 PROVED, 49 REFUTED, 180 UNDECIDED, 0 red, 52 s. Not covered, by construction: call-site
  obligations, Bool parameters, collections, lemmas, `spec fn` and `unfold`, effects, and inputs
  outside the grid (a property that fails only at large values is not seen).
- Test units pin the known shapes (`proof_tests`, `specfn_tests`, `purity_tests`,
  `receipt_tests`, `cert_tests`).

**Plan to shrink.** None recorded beyond growing the fuzzer. A semantics for the core IR, against
which the walk could be proved, is listed as very large (`docs/design/rattle-comparison-2026-12-19.md`
item 8).

## 3. The native solver (`lia.ax`) and the certificate checker (`cert.ax`)

**`lia.ax` — untrusted for PROVED and REFUTED.** 2,149 lines, 1,712 code. Fourier–Motzkin with
case splits, exact lowering of `/` and `%` by constants, product facts, a bounded counterexample
search, and a certificate producer. Every native PROVED and REFUTED that the report uses is
re-checked by `cert.ax`; a missing or rejected certificate is an `INTERNAL ERROR` and fails the
run. So a bug in `lia.ax` can make it answer UNDECIDED wrongly (harmless: nothing is claimed), but
cannot make a wrong PROVED or REFUTED reach the report unless `cert.ax` also accepts it.

**`cert.ax` — trusted, small.** 809 lines, 672 code (about 60 of the comment lines document the
format). It imports nothing from `lia.ax` (one string helper from `ast.ax`) and does its own
lowering. Every integer is bounded by 2^60 and every sum and product is range-checked; an overflow
rejects. It checks: definitions of fresh names (quotients, products), the items (hypotheses, the
negated goal, division side conditions, length and square facts, McCormick bounds, bounded splits,
nested lemmas), a case split of at most 4,096 cases, and for each case a derivation of a positive
constant `<= 0` by non-negative integer combinations and integer rounding (cuts). For function
terms it rebuilds the plain obligation from the definitions and requests it was given. A REFUTED
certificate is a counterexample it re-evaluates.

What it trusts: the obligation (item 2); that a `len(..)` is non-negative and only grows; the
runtime's own integer operations; and that the certificate has the expected shape (a string where
an integer belongs traps rather than rejects: ADR-0164 "Open").

**What would catch a bug in `cert.ax`.** `cert_tests` (12 tests of tampered certificates); the Lean
oracle, which replays the same certificates independently: measured 2026-12-19, 268 replays
accepted, 0 rejected. The oracle corpus is 13 files, 307 obligations.

**Plan to shrink.** Retire the older overlapping checkers in `lia.ax` and `proofck.ax`
(184 lines; it is a demo kernel, not on any verdict path) (ADR-0164 "Open").

## 4. The translations to SMT-LIB and Lean

**What they are.** `smt.ax` (864 lines, 667 code) writes an obligation as an SMT-LIB query for Z3,
including Artex's truncating `/` and `%` (Euclidean in SMT-LIB, translated with `ite`), and reads
the answer. `certio.ax` (517 lines, 452 code) writes the `--cert` JSON and the `--lean` export: each
obligation as a Lean 4 theorem over `Int` (`Int.tdiv`, `Int.tmod`) plus the certificate replay.

**Why they are trusted.** They sit on the oracle side: a z3-only verdict is only as good as the
query, and Lean judges the theorem `certio.ax` wrote. Both read the same obligation from item 2, so
a wrong obligation reaches both. A mistake both translations share (the same misreading of an
operator, written by the same authors) makes the oracles agree with a wrong verdict. History: until
2026-12-12 every `!=` was sent to Z3 with one `)` too many, so Z3 never decided a `!=` obligation
and nobody noticed (ADR-0162).

**What would catch a bug.** The oracle gates compare the native verdict with each oracle per
obligation (`scripts/ax-oracle.sh`: 307 obligations, 295 agree, 0 red, 2 worklist;
`scripts/ax-lean-oracle.sh`: 282 agree, 0 red, 13 that Lean's automation could not prove, all
replays accepted). Artex's division semantics were measured against Lean's `Int.tdiv`/`Int.tmod`
(ADR-0164).

**Plan to shrink.** None recorded.

## 5. External tools: Z3, Lean, Quint and Apalache

None of these is needed to build or run a program, or for any `[native, checked]` verdict.

- **Z3 4.13.3** (`/usr/bin/z3`, subprocess, `-T:5`). Checks satisfiability of the query it is
  given. Trusted only for `PROVED by z3 only` and `REFUTED by z3 only`. Its query file is
  `$TMPDIR/axc_vc.<pid>.smt2`, removed after use.
- **Lean 4.36.0, core only** (no Mathlib offline). For each exported obligation Lean tries its own
  automation (`omega`, `decide`, `grind`) and replays the certificate. The replay is weaker than a
  kernel-checked proof of the certificate: Lean's kernel checks the replay's structure (which facts,
  which case split, which premises per step), but each arithmetic step is closed by Lean's own
  decision procedures searching for a proof, not by checking the certificate's multipliers and cuts
  as explicit terms. So Lean confirms each step is valid, not that the certificate's numbers are
  the right ones. Rewriting the steps as explicit `Int.add_le_add` terms is listed as open
  (ADR-0164). The replay is also of the theorem `certio.ax` wrote (item 4).
- **Quint 0.35.0** with the TypeScript simulator. The model gate runs each Artex machine's
  hand-written Quint twin: random simulation (2,000 runs of at most 20 steps) against a native
  HOLDS, step-by-step replay of every native counterexample, and a coverage check that every state
  Quint reached is one the native search found. The simulator can only fail to contradict a HOLDS;
  it never proves one. The twins are matched by review, not by a check. Measured 2026-12-19:
  24 properties, 23 agree, 0 red, 1 native-only (liveness, which the simulator cannot check).
- **Apalache 0.62.4** was installed on 2026-12-19 (ADR-0164 owner rulings) so `quint verify` can
  decide bounded properties. The gate does not use it yet.

## 6. The front end: lexer, parser, resolver, type checker, grade, effect and purity checks

**What it is.** `lexer.ax` 568 / 359, `parse.ax` 6,273 / 4,377, `resolve.ax` 947 / 731,
`typeck.ax` 6,135 / 4,442, `grade.ax` 1,568 / 1,144, `ugrade.ax` 575 / 402, `ast.ax` 1,029 / 813,
and the purity walk in `verify.ax` (`proof_err_ft`). About 17,000 lines, 12,300 code. Both tiers
share it: the native emitter and the interpreter run the same elaborated tree.

**Why it is trusted.** `ax check`'s `ok` is only as good as these checks, and they are not
verified. Grades are sound by refusal: a graded value is refused wherever it could escape counting,
except the holes ADR-0157 lists (a graded value returned from a function is unrestricted in the
caller, probe `h02`). The parser also erases ghost code (`lemma`, `assert p`, `spec fn`); a bug
there could let ghost code run or let run-time code disappear.

**What would catch a bug.** 139 test units; the no-crash fuzz gate (97 hand-written malformed
shapes plus every-token truncations of 10 seed programs) pins that no input crashes the front end
with a signal; it does not check that a well-formed program is judged correctly.

**Plan to shrink.** None recorded. Metatheory is listed as not started.

## 7. The code generator, our own backend and LLVM

**What it is.** `llvm.ax` (10,313 lines, 7,497 code) turns the elaborated tree into LLVM IR text;
`own.ax`, `x64.ax` and `elf.ax` turn that into the program (ADR-0212). With `--backend=llvm` LLVM's `opt` and `llc` compile
it and `link.ax` links it (ADR-0219). On macOS clang does both.

**Why it is trusted.** A PROVED property is about the source as `verify.ax` models it. Nothing
proves that the emitted code implements that semantics, or that the backend preserves it. LLVM may
exploit undefined behaviour in the IR the emitter writes (one such case was found and fixed: a
call marked pure that can die, ADR-0152).

**What would catch a bug.** The difftier gate (ADR-0152): every test unit is run natively and on
the interpreter and the outputs are compared byte for byte. That compares two implementations
written by the same authors, on tests; it is evidence, not proof. 11 units are quarantined
(`compiler/selfhost/tests/difftier_quarantine.txt`): 8 entered because the interpreter timed out
(3 of those now finish with a real divergence still to diagnose), 2 with known divergences, 1
marked flaky. Timeout entries are skipped by default. Silent miscompiles have been found by hand after every gate was
green (an address-ordered `sort_by`, ADR-0152; field reads at slot 0, ADR-0164 step 3).

**Plan to shrink.** None. The direction is MLIR (ADR-0068); a verified backend is not planned.

## 8. The interpreter

**What it is.** `eval.ax` (2,796 lines, 1,725 code), with its own value representation. It runs
`ax repl`, `axc interp-run`, and any program whose effect shape the native tier cannot compile
(after a `note:` line).

**Why it is trusted.** A program that falls back runs only here. `axc interp-run` does not run the
type checker: an ill-typed program (`if 1 { .. }`) runs there and prints a result (probe `h21`).

**What would catch a bug.** The difftier gate, as above.

## 9. The runtime and the collector

**What it is.** `rt.ax` (2,485 lines, 1,659 code) is the value model (strings, lists, dicts,
closures, enums), the named deaths, and the effect runtime, emitted as `rt.ll` and linked into
every program. `gc.ax` (538 lines, 357 code) is a conservative mark-sweep collector, linked into a
native program only with `AX_GC=1`, and on by default on the interpreter tier. Both are written over
raw memory intrinsics and are not covered by the type system's guarantees.

**Why it is trusted.** Every program links the runtime; a bug there is a bug in every program.

**What `AX_GC=1` is meant to guarantee.** That no value reachable from the stack, registers or the
heap is freed. Roots are found conservatively: any word that looks like a pointer to a tracked
cell keeps it alive, so garbage can be retained, never (by design) the reverse.

**What it does not guarantee.** That the design holds. On 2026-12-13 the collector freed reachable
values (commit `901670d`): the mark word was a single bit, so a buffer whose first element was 0,
1 or 2 was read as a cell header and its subtree was freed while reachable; and glibc's `_setjmp`
stores `rbp` pointer-mangled, so a value held only in `rbp` was invisible to the root scan. Both
were fixed; they had shown up as a long-standing flaky crash. `AX_GC=1` also does not make regions
safe: a list born in a `with Region` and stored into an outer list through a helper function is
read back as garbage under `AX_GC=1` (probe `m01`: prints `7` instead of `[11, 22, 33]`, no
error). It does not bound pause times, and without it a native program never frees memory.

**What would catch a bug.** The `AX_GC=1` smoke in the suite (a build and a forced-collection run),
the collector families of test units, the interpreter arm of the difftier gate (it runs with the
collector on), and the gen3 stage of `rebuild-native.sh`, which runs the compiler under the
collector.

**Plan to shrink.** ADR-0168 proposes ownership and three memory modes (Collected, Owned, Manual);
design pass only, nothing built. A raw-word type separate from `Dyn` for the runtime floor is
`artex-l6u5` (open).

## 10. The boundary casts

**What they are.** Where a `Dyn` value meets a declared type (a typed parameter, `let`, result,
field, payload, condition, `x as T`, a function used as a value, an element read from a declared
container), a check is inserted and a mismatch dies named on both tiers (ADR-0159, three rounds).

**What a passed cast guarantees.** The outer kind only: an `i64` is a fixnum, a `Bool` is exactly
0 or 1, a `Str` is a string, a list is a list, a struct value has a constructor of the declared
type. Elements are not walked: a `Dyn` list of strings passes a `List[i64]` parameter (probe
`h12b`), and each element is checked only when it is read out of a container whose type was
*declared* (probe `h12`). A container whose element type was inferred is never checked on read
(`docs/reference/snippets/pitfalls_15.ax`). Not checked at all: type parameters, `f32`, `Array[..]`, unannotated lambda
parameters, and in-place writes of a `Dyn` value into an inferred container (a write whose value
type is known is refused at check time, ADR-0167). The legacy bytecode VM lowers casts
unchecked.

## 11. The standard library

**What it is.** `lib/std/`, 21 modules, 4,781 lines, written in Artex. Of 292 public function
headers (`pub fn` lines), 178 mention `Dyn`; 225 of 382 functions are declared `pure fn`.

**Why it is trusted.** Programs call it; it has no contracts beyond `pure` (no function
postconditions), and its `Dyn` signatures mean the boundary casts check little at its edges. Some
modules use raw memory (`sb`, `wire`, `net`, `vec`, `mat`).

**What would catch a bug.** The `std_*` test units.

## 12. The operating system, libc and hardware

Programs call `malloc`, `read`, `write`, `system`, `dlopen` and the clock through `extern`
declarations. The toolchain runs on x86-64 Linux; no other target was measured. Everything here is
trusted and nothing checks it.

## Not in the base, and why

- `proofck.ax` (184 lines): an older proof kernel, wired to no verdict.
- The ε (defect) quantity: a declared integer the grade checker adds up; nothing computes it.
- The JIT (`AX_JIT=1`): off by default. When on, it compiles in memory with our own backend. On macOS it
  compiles with clang and loads a shared object from a content-addressed path in a private per-user directory (or `$AX_JIT_DIR`), reusing an existing file; see the
  threat model.
