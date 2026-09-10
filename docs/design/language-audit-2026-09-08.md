<!-- fable-5 · 2026-09-08 · context: THE WHOLE-LANGUAGE AUDIT — owner directive verbatim:
     "take a step back and assess across the language ... language completeness, overall
     quality, what is really missing to make it a complete and production ready reusable nice
     language ... and then we keep going on the benchmarking and optimization stories."
     A RE-CENSUS at HEAD 1fe8ef9 (nine days after the completeness census at 34f9be0,
     docs/design/completeness-census-options.md / ADR-0149; W0-W3 landed, W4/W5 partial) run
     as seven parallel probe lanes, one per axis, each probe-backed (~500 programs, ~900
     axc invocations, flood law respected). The seven per-axis reports — feature matrices,
     scorecards, every probe path — are archived verbatim in docs/design/audit-2026-09-08/
     (probe sources under /tmp/artex-audit/, local). House pattern: measured floor -> forks
     with recommendations -> ladder -> §-for-the-critic. Nothing was committed, no beads were
     created by the lanes; the bead filing is a separate, listed step (§6). -->

# The whole-language audit, 2026-09-08 — what stands between Artex and "production-ready"

## 0. The verdict in one paragraph

The typed core, the effect system's checked half, and the inner development loop are
genuinely good — better than the August census suggested. Generics with bounded dispatch,
nested/guarded/or-patterns with named exhaustiveness, tuples, closures with correct capture
and TCO, structural equality with a user hook, methods and operator overloading, a clean
module system, State/Reader/Log/mock-IO/generator idioms via effects — all tier-identical,
all first-try from the tour. `check` 0.10s, `build` 0.20s, 93KB binaries, rustc-grade
positioned diagnostics with stable codes, `--json`, complete `explain`, an idempotent
formatter, a protocol-correct LSP, and a clang-only fixpoint bootstrap. **What is missing is
not features; it is the floor under them.** Ordinary partial operations return garbage
instead of dying (integer overflow corrupts the tagged word, native `/0` prints `<value>`,
list OOB is `0`, `true` in a match arm is a binder), a shipped binary never frees by default
and dies SIGSEGV at OOM and at stack overflow, `ax verify` says `ok` to a false refinement,
a program with effects can silently demote to a tier 10⁴× slower with a note on stdout,
there is no `return`/statement-`if`/`panic`, no stderr, no stdin EOF, no version, no
dependency story, no reference manual, zero concurrency, and the GitHub CI has never once
been green. None of the blockers are architectural. The distance is ~40 S/M beads across
five waves plus three long poles (concurrency, packages, the manual) — and roughly 60% of
what the lanes found had no bead before today.

## 1. The measured floor (headline numbers, all from the archived reports)

| Lane | Probes | Crashes | Silent-wrong | Tier-divergent | Report |
|---|---|---|---|---|---|
| 01 surface & semantics | 142 programs / ~420 invocations | 6 | 14 | 9 | `audit-2026-09-08/01-surface-semantics.md` |
| 02 stdlib & builtins | 38 units + 149 name census | 5 (4 roots) | 14 | 10 | `02-stdlib.md` |
| 03 tooling & DX | 27 error probes + tool sweep | — | 6 native ops | 1 | `03-tooling-dx.md` |
| 04 runtime & systems | ~30 | OOM/stack = SIGSEGV | overflow, /0 | /0 | `04-runtime-systems.md` |
| 05 docs & spec | 26 doc snippets | — | 5 fail (19%) | — | `05-docs-spec.md` |
| 06 quality engineering | fuzz replica + 5 new shapes | 1 new (36KB literal) | 1 silent accept | — | `06-quality-engineering.md` |
| 07 differentiators | 86 programs / ~170 invocations | 1 real + 6 OOM | 12 (9 classes) | 3 semantic | `07-differentiators.md` |

Cross-lane convergences (found independently by ≥3 lanes — the strongest signals):

- **Silent integer overflow** (lanes 01/02/03/04): `4611686018427387903 + 1` prints `-,`; the
  result is no longer a fixnum and can be dereferenced. `str_to_int` of 20 digits wraps;
  `ftoi(1e19)`/`ftoi(NaN)` → 0. Literals past 2⁶²-1 are refused named (AX0030) — arithmetic
  is not.
- **Division by zero** (01/02/03/04): native prints `<value>` (constant) or `0`
  (`1/len(list())`), exit 0; interp SIGFPE rc 136 with no message. rt.ax:229's "tiers cohere
  on the trap" is false at -O2.
- **Partial ops answer sentinels, not deaths** (01/02/03/07): `get([1,2,3],10)` → 0,
  `Array[i64]` OOB → 0, `"abc"[9]` → `""`, dict miss → 0, `read_file` missing → `""`,
  tuple `t[0]` → 0, non-exhaustive int/Str match → 0. Yet `Array[f32]` OOB dies named and
  positioned on both tiers — the ADR-0148 death machinery exists and is wired to one type.
- **Native computes garbage where interp dies named** (01/03/07): Str through `Dyn` into
  `i64 +`, a handler resuming `"seven"` into an `i64` op, Dyn arithmetic (`<value>`, raw
  pointers) — the ADR-0128 loud-death rule holds on the interpreter only. (Adjacent: hyyi.)
- **Shipped binaries never free by default** (03/04): a 1M alloc-and-drop loop is 938MB
  RSS under plain `ax build`, 19.7MB with `AX_GC=1` at build, 7.5MB with a Region; runtime
  `AX_GC=1` on a GC-less binary does nothing. OOM = bare SIGSEGV (malloc null unchecked,
  llvm.ax:680), both tiers.
- **Silent interpreter demotion** (03/04/07): when `print`-in-`try`-shaped effects
  survive, `ax build` embeds the 1.8MB interpreter on a `note:` printed to **stdout**, exit
  0; the same 5M-iteration loop is 9ms native vs >120s demoted. That binary also carries
  the xsl7 exit-0-on-effect-death hole.
- **REPL cannot bind `let`** (03/05/07) and leaks `@perr:9:expected expression` /
  `$abort(-1, 0)`; **`ax doc` drops every type signature** (03/05) — both claimed for W4,
  neither landed, neither beaded.
- **Internal jargon leaks into user-facing strings** (03/05): 68 distinct diagnostic/help
  strings cite `ADR-0nnn` or `artex-xxxx`; one interp death cites four bead ids; one
  diagnostic names the *closed* bead artex-x7d9 as the open gap.

## 2. The gaps, by axis (top items only — the reports carry the full ranked lists)

**01 — surface & semantics.** BLOCKERS: `true`/`false` in pattern position are binders
(`match b { true => 1 }` matches `false`; both tiers); `/0` and overflow (above); native
emitter produces invalid IR (`load i64, i64* 0`) for `try { map(xs, fn(x) => risky(x)) }`
where the lambda calls a *named* performing fn — interp runs it; `for x in <Str|dict|struct>`
passes check — Str error-prints per iteration exit 0, struct SIGSEGVs natively; **no
`return`, no bare `if cond { .. }` statement** (every guard needs `else { 0 }`); **no
`panic`/`assert`/`exit`** short of declaring an effect. MAJOR: no `?` operator and `unwrap`
outside `try` refuses natively while interp runs (17n0 class); `List[i64]`/`Dict[Str,i64]`
annotations accepted and silently unchecked (a `Str` passes as `List[i64]`); struct fields
on list elements unreachable (`get(pts,2).y` refused); **mutability model undefined** —
builtin `push`/`set` mutate in place through `let` aliases while the tour says std returns a
NEW list; `p.x := 10` and functional update absent with misleading diagnostics; no
top-level constants. Runners-up: no default/keyword args; `print()` native SIGSEGV; float
exponent literals absent; `\r \0 \u{}` escapes verbatim; labeled break/`loop`, negative/
list/`@` patterns, `use … as`, enum-receiver methods absent or misdiagnosed. Tracked
already: bit-ops (v4dh.2), the byte char model (msvc.36).

**02 — stdlib & builtins.** BLOCKER: **stdin EOF is undetectable** (`read_line` returns
`""` for EOF *and* blank lines — `cat`/`wc` cannot be written correctly), no `read_all`, no
`eprint`/stderr; `read_line`/`argv` unknown on the interp tier. MAJOR: `read_file` on a
directory **corrupts the heap** (Str len -1, glibc abort on next alloc, both tiers);
**no float formatting/precision** (`1.0/3.0` → 17 digits, no `%.2f`, `1e-7` lexes as `1`
then variable `e`); **`sort` is O(n²) insertion** (5000 reversed ints = 683ms — foye.3
will hit this); list aggregates missing (sum/min/max/first/last/dedup/chunk/group_by/
partition) and worse, `min([3,1,2])`/`max`/`concat([[1],[2]])` pass check then answer
garbage or **SIGSEGV** (builtins take Dyn with no shape check); Unicode is bytes everywhere
(`len("héllo")`=6, `to_upper("é")` no-op, `chr(0x1F600)`=space — msvc.36 is a decision
bead only); no sleep, no date formatting, no program-level assert/dbg. MINOR: hashing/
encoding absent; dict `len` 3 native / 0 interp; `print(d)` renders `{3 keys}`; tour 10
still says dict is an O(n) list. API smells: a two-track sentinel/Option surface (`find`
-1 vs `find_opt`, `str_to_int` 0 vs `parse_int`), clashing naming regimes (`str_to_int`/
`fval`/`itof` vs `parse_int`/`to_str`; `sb_`/`net_` prefixes vs module qualification),
inconsistent mutation (builtin push in-place, std dict `delete` copies, set `add` mutates /
`remove` copies), booleans render 1/0. Good: 268/273 std fns carry `///` docs with cost/
tier/mutation laws; Option/Result/json/if-let identical both tiers; TCP round-trip works
both tiers.

**03 — tooling & DX.** BLOCKERS: the silent-wrong native ops (above); **no stack-overflow
death and no stack trace** (runaway recursion hangs >60s under the wrapper's `ulimit -s
unlimited`; a shipped binary SIGSEGVs at ~250k frames); **no dependency story**
(`artex.pkg` is a content-ignored marker, a library = copy a directory, `use nothere` is
silently `ok`; ADR-0061 still proposed, 0tb.3 open). MAJOR: `ax --version` is "unknown
command", 0 tags over 336 commits, no changelog, bare `axc` loses std (ski9); **no warning
class at all** (unused vars, duplicate `fn` (0tb.2), missing `main`, stray `@` all pass
`check`); `use std::lst::{reverse}` misdiagnosed as "`reverse` is not pub"; `gr[1]` ceiling
breach = exit 14, zero output, both tiers; `ax test` has no `std/test`, no filter/timing/
JSON; `ax doc` leaks `std__option__map` and prints imported docs first; LSP is
`textDocumentSync`-only. Hygiene: **`bench/binary_trees` (93KB ELF) + `.ll` + `.rt.ll` are
committed** (bench/.gitignore exists but they landed first); every build drops a 373KB
`.rt.ll` beside the source with no `-o`; clang's "overriding the module target triple"
warning on every build/run/test; repo not `fmt --check` clean (json.ax, trace.ax,
11_options.ax); 9 of 21 `AX_*` knobs undocumented. Scorecard: 27 errors → 6 A / 10 B /
2 C / 4 D / 5 F; remedy rate 1/16 (census) → ~9/27; AX0005 is a catch-all for 8 of 27.

**04 — runtime & systems.** BLOCKERS: **zero concurrency and no lane toward it** (ADR-0143
blocks yield/async/channels on one-shot storable resumption, puxf.3 P3; epic 30d9 P1 has
no open children; what exists: sequential `Nursery`, `std/proc` fork/waitpid, `std/wire`
pipes, `poll(2)`); shipped binaries never free (above); silent overflow (above). MAJOR: `/0`
(above); stack overflow (above); silent demotion (above); **no resource cleanup story** (no
RAII/defer/finalizers; fds and `mem_alloc` buffers are hand-closed raw i64s; ADR-0153
defers drop insertion); **Linux/glibc/x86_64 only by construction** (`libc.so.6` ×8,
`pthread_getattr_np`, `--export-dynamic`, no target triple; closed wasm rungs targeted the
deleted C runtime); **~190–300B per ctor node, mechanism now named** — `ll_ctor`
(llvm.ax:1515) emits `ax_str_new(<variant name>)` on every construction plus a 48B cell,
nullary `Nil` allocates too: 3 mallocs/node (msvc.39, now actionable: intern names, static
nullary singletons); compile cost at scale (`ax check` of parse.ax = 8.7s/7.95GB GC=0 or
69s/767MB GC=1). MINOR: FFI works (dlopen+call3, parity-clean) but undocumented, ungated,
int-only, no callbacks; no signal handling (SIGPIPE kills a net server). Good: hello links
libc+libm only, 0.20s build, `-static` works, three-tier memory triangle real and the
region config beats no-free on both axes.

**05 — docs & spec.** BLOCKERS: **no language reference** — the spec is 152 ADRs (16,164
lines; 18 still `proposed`, one marked superseded, ADR-0083 missing, no index) plus 12,717
lines of design briefs; no grammar, no precedence table outside three ADRs, no `==` law
outside the contributor style-guide, no integer/string semantics page; ADR-0149 W5 said
"the manual after W1", W1 closed, no bead exists; **CONTEXT.md (README: "the language
glossary") misdescribes the shipped surface** — `x as T`/`via`/`schema_of[T]` fail, the row
alias `type Parse = <peek, fail, choice>` still refuses (the census item was re-worded, not
fixed, and the re-wording "type aliases do not parse today" is itself now false). MAJOR: 12
of 30 surveyed features have no user-facing home (tuples/typed let/aliases/while-let/
methods/regions/verify ladder/int model/binary literals/extern/env vars), 10 more live only
in examples or std headers; no getting-started path/FAQ/cheatsheet/comparison; integer
semantics undocumented. MINOR: style-guide test recipe `use tests/prelude` does not parse;
README says "ten" chapters (eleven); CONTRIBUTING points at GitHub issues while work is in
`bd`. Counts: 26 snippets tested, 5 fail; tour 11/11 check+run (ch05 `%` fixed); `explain`
34/34 complete.

**06 — quality engineering.** BLOCKERS: **CI has never been green — 0 successes in 131
runs, ever**; every run dies at step 2 (`build-demos.sh`) with exit 143 on the 16GB hosted
runner; only the fixpoint step has ever passed in CI; docs/ADRs claim "CI-gated"; **the
gate is single-machine** (~56s rebuild + ~20min suite at J=4, 40min with
`AX_DIFFTIER_FULL=1`; one unit peaks 7.8GB; a 32KB string literal costs `ax check` 6.4GB
RSS) — no contributor can run it. MAJOR: the interpreter-tier memory-safety class is open
(ezm0 P1, bxnr.12 P1, bxnr.13, ljsx, s7u2); NEW crash — `scan_string` (lexer.ax:381) is
per-char concat-accumulate, a ≥36KB literal under an 8GB cap SIGSEGVs in memcpy (no named
OOM anywhere); parity gate covers ~68% of units (16 interp-timeout skips, 20 interp-only);
exit-code honesty (xsl7 P2, 17n0, wnuk, 3ps7); bare `axc` misbehaves (ski9, msvc.38, s7u2).
MINOR: `match 3 { }` checks ok and runs to 0; zero coverage for `ax doc`/`spec`/`repl`;
no perf/memory regression gate; ARCHITECTURE.md 2 of 5 spot-checked claims stale. The
**pre-existing-crash discovery rate: 8 of the last 60 commits (13%, a 5-day window) report
unmasking a pre-existing defect**; 10 bugs filed Sep 1–5 (~2/day). Good: 112 units, 1,312
tests, 4,096 assertions, fuzz 352 inputs + truncation expansion, two-way beaded quarantine,
fixpoint blessed at HEAD, 128 closed bugs, forensic commit messages.

**07 — differentiators.** BLOCKERS: **`ax verify` prints `ok`/exit 0 for a false refinement
and for an unparsed one** — `verify_proved_smt` (smt.ax) counts successes only, so a fn
whose obligation fails is silently omitted from "N refinement(s) proved"; predicates are not
type-checked (`where result blorp 0` passes check AND verify) — partially bxnr.15/jict, the
silent drop is new; **native garbage where interp dies named** (above); **check-clean region
program SIGSEGVs under AX_GC=1** (`let xs = with Region { mk() }` where `mk` calls
`range_list`; the region header names this residual but a user cannot tell which helpers
are safe). MAJOR: **grades cannot express a resource** — double-close of a `let`-bound
handle passes check and runs; `-> lin Handle` and `struct { tok: lin i64 }` parse and are
ignored; `let lin` is a parse error; grades are per-parameter only; **handler contracts
unchecked at check** — a missing clause is a silent demotion then a runtime unhandled, an
op/clause arity mismatch runs with the arg ignored; silent demotion cost (above);
importer's top-level `fn f` captures a module's local `let f` (breaks std/ad's `bpull`,
diagnostic points at a non-existent path); REPL (above). MINOR: effect ops silently shadow
builtins (`get`/`put`); z3 absence never reported; fixed `/tmp/axc_vc.smt2`. Packs: the ZK
stack is 14 files / 1,528 lines in `compiler/selfhost/` + 959 test + 784 demo lines,
imported only by each other — not by the compiler, not reachable via `use std::`; quantum
is 1,037 lines whose `effect` must be re-declared per program (AX0007 — the same gap that
hits AD; bead 0vlh). Grades: effects **B-** (the tour is accurate, idioms write first try,
AX0010/0027/0025 are the best diagnostics in the language), verification/grades/regions/
Dyn-demotion **C/D**.

## 3. What is genuinely good (so the picture is fair)

- The typed core is complete enough to write real programs tier-identically (lane 01's
  matrix: generics, patterns, tuples, closures/TCO, equality, methods, modules all green).
- The effect system's checked half is product-grade: idioms first-try, full native speed,
  the language's best diagnostics.
- The inner loop: 0.10s check, 0.20s build, 93KB binaries, ~0ms startup, `--json`,
  `explain` 34/34, idempotent `fmt`, protocol-correct LSP, clang-only bootstrap with a
  blessed fixpoint at HEAD.
- Error messages moved from 1/16 remedies (census) to ~9/27; exhaustiveness names the
  variant; did-you-mean; chained-compare named refusal; the dict key law; AX0030.
- The stdlib core (str/list/dict/set/option/json/rand/time) is at peer parity on the happy
  path with near-total doc contracts stating cost, tier and mutation.
- The memory triangle is real and the region config wins on both axes (bench ledger).
- Local quality machinery is above hobby grade: fixpoint under GC, fuzz with truncation,
  the beaded quarantine ratchet, exit-code pins, forensic commits, 128 closed bugs.
- The call-site REFUTED discharge works (ct6w is really closed); region escape checking
  covers more than the docs claim.

## 4. The forks (owner decisions the ladder depends on)

**F1 — Integer arithmetic semantics.** Today: silent 63-bit wrap into tag corruption.
Options: (a) trap always (named death, both tiers) — the ADR-0128 loud-death rule
extended to arithmetic; costs an overflow check per tagged add/sub/mul on the hot int loop
(today 1.28× C — the cost is measurable on bench and is exactly a foye rung-4 axis);
(b) wrap documented (the C/Rust-release posture) — cheapest, but wrap into a non-fixnum
is not "wrap", it's corruption, so (b) still needs the tag preserved; (c) trap by default
with a `wrapping_*` surface. **Recommendation: (a) with (c)'s escape hatch**, measured on
the bench before signing. Division by zero traps named on both tiers regardless.

**F2 — Partial-op law: sentinel vs death vs Option.** bxnr.9 named `ax_set` OOB as a
"parity'd, not blessed" no-op; lane 01/02/03 found the sentinel posture on `get`, `s[i]`,
dict miss, `read_file`, tuple `.N`, non-exhaustive scalar match. Options: (a) death
everywhere (ADR-0148 named, positioned — the machinery exists for `Array[f32]`) with
`_opt` twins as the total surface; (b) Option everywhere (a migration of the builtin
surface); (c) document sentinels as the law. **Recommendation: (a)** — it is one wiring
sweep, matches the effect row's "errors are loud" thesis, and the `_opt` twins already
exist for the find-class.

**F3 — The imperative floor: `return`, statement-`if`, `panic`/`assert`/`exit`, top-level
constants, default args, `?`.** Each is a small parser/typeck slice but `return` interacts
with effects/handlers/TCO and `?` with the Option/Result-vs-effect-row boundary (ADR-0149
decision 3). **Recommendation:** ship statement-`if` (no-else = unit), `panic`/`assert`/
`exit` (rt deaths over the existing floor), and top-level `let` constants without an ADR;
write ONE short ADR for `return` (early-exit as a sugar over the block result, refused
inside `handle` clauses if the lowering can't carry it) and `?` (sugar over `match` on
Option/Result only, never over the effect row).

**F4 — The mutation model.** Today builtin `push`/`set` mutate in place through aliases
while std "returns a NEW list"; no field assignment, no functional update. Options: (a)
value semantics everywhere (copy-on-write); (b) reference semantics documented, with `var`
as the mutation gate and `p.x := v` / `S(x: 5, ..p)` added; (c) grades decide (lin = in
place, else copy) — the ADR-0059 answer. **Recommendation: (b) now as the written law +
the two syntaxes; (c) stays the research direction.**

**F5 — Shipped-binary memory default.** Today `ax build` = never-free. Options: (a) flip
the AOT default to GC-linked (`AX_GC=0` becomes the opt-out; the bench ledger shows
gc1 at 4× wall on binary-trees but 6% RSS); (b) keep never-free and make `ax build` print
the mode. **Recommendation: (a)** — a language whose shipped default leaks to SIGSEGV is
not shippable; the perf story then owes the GC=1 wall on the bench (already a jzbq program).

**F6 — Interp demotion visibility.** **Recommendation, no fork needed:** the `note:` goes
to stderr, `ax build --native-only` refuses demotion, and xsl7's exit-0 hole closes in the
same slice.

**F7 — Concurrency.** Zero implemented, zero lane. The thesis (ADR-0143) makes it an
effects question blocked on storable resumption (puxf.3). **Recommendation:** run the C3
design session now (brief → critic → walkthrough), and ship `par_map` over the existing
fork/wire seam as the tracer so the bench's "single-threaded until 30d9" gets a first
multi-process point — this also unblocks foye rung 4's parallel variants.

**F8 — The reference manual.** Options: (a) generate from the tour + style-guide + std
headers (one document, ~2k lines, L); (b) an ADR index with "current rule" pointers (S,
does not help a newcomer); (c) both. **Recommendation: (c)** — the index is a day, the
manual is the W5 deliverable ADR-0149 already promised.

**F9 — The packs' home.** The ZK stack (1,528 lines) lives in `compiler/selfhost/` but
the compiler does not import it; quantum re-declares its effect per program. Options: (a)
move ZK to `lib/zk/` as a std pack behind `pub effect` (0vlh); (b) leave. Neutral: this is
a focus/reusability call, not a bug.

## 5. The ladder (waves, interleaved with bench/optimization per the lane discipline)

- **Wave A — the soundness floor ("no silent garbage"), P1, main gate-holder.** F1 + F2 +
  the check-clean crashes: overflow-checked tagged arithmetic; `/0` named both tiers;
  OOB/dict-miss/`s[i]`/tuple-`.N`/non-exhaustive-scalar-match → ADR-0148 deaths; Bool
  literal patterns; `for` over non-list refused at check; Dyn-arith and handler-resume
  type garbage → interp-parity deaths; builtin shape checks (`min`/`max`/`concat`);
  `read_file` on a directory; the `try { map(xs, fn => named_performing) }` invalid IR;
  `print()` native SIGSEGV; `scan_string` OOM; verify's silent-drop + predicate
  type-check. Every item S/M; ~15 beads. **The bench measures F1's cost as a rung-4 axis.**
- **Wave B — the imperative floor (F3, F4), P1/P2.** statement-`if`, `panic`/`assert`/
  `exit`, top-level constants, `eprint`, stdin EOF as Option + `read_all`, `sleep`, float
  formatting + exponent literals, the mutation law + `p.x := v` + functional update; then
  the `return`/`?` ADR and slices; default args. ~12 beads.
- **Wave C — runtime posture (F5, F6), P1/P2.** GC-linked AOT default; named OOM and
  stack-overflow deaths; demotion to stderr + `--native-only` + xsl7; ctor-name interning +
  static nullary ctors (msvc.39); O(n log n) `sort`; a scoped-resource handler on the
  Region bracket (defer/close) as the cleanup story. ~7 beads.
- **Wave D — ship & trust, P2.** `ax --version` + a tag + CHANGELOG; a CI profile that goes
  green (fixpoint + a J=2 suite subset, demos skipped) or a self-hosted runner; a warning
  class (unused/duplicate/missing-main); `fmt --check` clean + un-commit `bench/binary_trees*`
  artifacts + `-o` for build outputs + silence the clang triple warning; `std/test` with
  filter/timing; jargon sweep of the 68 diagnostic strings; the ADR-0061 package story
  design session. ~8 beads.
- **Wave E — docs (F8), P2.** The ADR index; CONTEXT.md shipped/planned pass (fix the
  cast/alias rows); five tour chapters (tuples+binding forms, Option/Result+`?`, dict/set/
  json/time/rand, methods, regions+memory modes) + an AD chapter; `ax doc` signatures +
  `performs` rows; REPL `let`/`fn` + sentinel hygiene; the reference manual. ~7 beads.
- **Long poles (own sessions):** concurrency (F7, 30d9 gets children); the unicode law
  (msvc.36 → implementation); aarch64/macOS (a target triple + CI matrix); grades as a
  resource story (`lin` on locals/fields/returns — the ADR-0059 spine); the package story.

**Interleaving with the bench/optimization stories:** foye.1 resumes first (interp
decision = runs=1 at n=17 or an annotated n=14 point; harvest the lane transcript's
findings), then foye.2 (FP family — will hit float formatting/exponent literals, Wave B)
and foye.3 (integer/array/hash — will hit the O(n²) sort, Wave C, and bit-ops v4dh.2).
Wave A's overflow check and Wave C's GC-default flip are both *bench-measured* decisions:
land them behind the harness so the ledger records the cost. The ADR-0150 ladder residue
(C(a) ax_get cold-path split, K(a) content-hash check-skip, C(c) `--lto`) is unaffected
and stays on hsa6.

## 6. Bead filing (the step after this brief)

The lanes recommended ~60 beads; the filing pass dedupes against the 55 open beads and
files (a) the unambiguous bugs of Wave A as P1/P2 under artex-msvc (they are bugs
regardless of any fork), (b) one bead per Wave B–E slice that needs no fork, and (c) one
bead per fork (F1/F3/F4/F5/F7/F8/F9) as a design-session task pointing here. The epic
artex-msvc records this brief as its second census; artex-30d9 gets its first child.

## §-for-the-critic

1. Lane 01 counted `true` as a binder — confirm the census's "bare uppercase is bind" law
   (memory `ax-pattern-bare-uppercase-is-bind`) was not *intended* to cover the Bool
   literals; if it was, F2's "death" posture needs the literal-vs-binder rule written.
2. F1(a)'s cost was NOT measured here — the int-loop 1.28× number is the only baseline;
   an overflow-checked add may be free under `llvm.sadd.with.overflow` + branch-on-flag
   or may cost 20%. Measure before signing.
3. The "CI never green" finding was read from `gh run list`; confirm the exit-143 root is
   the 16GB runner (memory) and not the 6h wall, since the fix differs.
4. Lane 04's 938MB RSS is under plain `ax build`; the `ax run` path forks the interp child
   with `AX_GC=1` — verify which default a user actually gets from `ax run` vs the binary
   they ship, since the doctrine (ADR-0119) says the tier-split default.
5. Lane 07's region SIGSEGV (`range_list` inside `with Region`) may be the documented
   "helpers allocate ambient" residual — decide whether the fix is a refusal (the helper is
   not region-safe) or a promotion.
6. The verify silent-drop: confirm whether `verify_proved_smt` skips *failures* or
   *unparsed predicates* only — the report says both; the fix for each is different.
7. Lane 02's "read_file on a directory corrupts the heap" — reproduce under AX_GC=1;
   the len -1 Str may be the same class as ml7n's mark-walk roulette.
8. Several findings cite the interp tier as the *correct* one; the two-tier floor
   (ADR-0152) makes interp the oracle — but interp has its own P1 memory-safety class
   (ezm0, bxnr.12). Which tier is the reference when they disagree is itself undecided.

## 4b. The forks widened (2026-09-09, owner asked for the full option space + the thesis lens)

**The lens.** VISION.md §2's invariants decide more than the §4 list suggests. "Honest floor,
tracked slack" forbids every silent-wrong posture (silent wrap, sentinel 0, leak-to-SIGSEGV):
the unpaid part must be NAMED. "No cliffs" says the fix must be reachable incrementally; "one
thing, many facets" says resist a second mechanism where the graded binder or the effect row
already expresses it. So the real question per fork is: where on the gradient does the check
live, what does turning the grade up buy, and what is the named remainder at grade zero.
F1/F2/F5 have the same shape under that lens; F3/F4 each have a thesis-native answer the
plain list misses. None of the lists below is exhaustive — the "also possible" lines name
what was considered and not recommended.

**F1 integer arithmetic** (today: overflow corrupts the tag — not any semantics).
(a) trap always, both tiers — one `sadd.with.overflow`+branch per tagged op, measured +21% tagged / +51% unboxed (08-measurements.md §Q1 — the original "0–~15%" estimate was wrong) on the
1.28× int loop, bench-measured; (b) documented i63 wrap (mask, keep the tag) — cheapest,
violates tracked-slack, defensible only as a `wrapping_*` family; (c) trap default +
`wrapping_*` — the Rust/Swift floor; (d) the gradient version of (c): trap at grade zero, a
discharged refinement on the operands ELIDES the check (ADR-0125 proof-as-facet), unproven
arithmetic carries Defect>0 (ADR-0074); (e) promote-to-bignum on overflow — dynamic-pole
spirit, but needs v4dh.1 on BOTH tiers or it breaks the ADR-0152 parity floor. Also
possible, not recommended: checked-in-debug-only (a semantics-changing build mode = a cliff);
untagged i64 on typed paths (a value-model change). LEAN: (d) built as (c) first. `/0` traps
named both tiers regardless.

**F2 partial-op law** (today: get/s[i]/dict-miss/tuple .N/read_file/non-exhaustive scalar
match answer sentinels). (a) named death everywhere + `_opt` twins (machinery exists for
Array[f32]); (b) Option everywhere — honest, heavy, duplicates the row; (c) sentinels as
law — the status quo made explicit, fails the floor rule; (d) death by default, refinement
elides — ADR-0075 already does this for Array[T,N]; F2 = extend to List/Str/Dict; (e)
partial ops PERFORM a ghost Fail-class effect — `unwrap` outside `try` already works this way
(OptFail, msvc.15); death = unhandled at main, a handler can catch locally, evidence-passing
(ADR-0133) compiles it away unhandled. Also possible: clamping/total ops (the sentinel
posture renamed). LEAN: (e) semantics + (d) optimization + `_opt` twins (ADR-0149 d.3).
RISK to probe before signing: annotation spread — does `performs` creep into every signature
that calls `get`? Ghost effects were designed to prevent this; verify.

**F3 return + `?`** (two questions). `?`: Artex mostly doesn't need it — the row IS the
propagation, `performs` is the annotation. (a) Rust sugar over Option/Result only; (b) `?` =
the lift from value-level Option into the row (what unwrap-inside-try already is) — one
mechanism, two spellings; (c) no `?`, teach the row. LEAN (b). Decide whether the row is the
taught path and Option the interop shape (ADR-0149 d.3 says both, boundary stated — keep).
`return`: (a) statement-level jump lowered like `break` (the in-language precedent), allowed
in fn bodies, refused NAMED inside handler clauses/lambdas where continuation semantics are
thorny; (b) a control effect handled at the fn boundary — pure, expensive unless optimized;
(c) none, stay expression-oriented (OCaml). Tension: no-cliffs (a Python programmer's guard
clause on day one) vs one-mechanism. LEAN (a). Statement-`if` without else has no fork.

**F4 mutation model** (today: builtins mutate through aliases; tour says std returns new).
(a) value semantics / COW (Swift) — predictable, slow unless uniqueness is proven, which is
what grades are FOR; (b) reference semantics documented, `var` the gate, + `p.x := v` +
`S(x: 5, ..p)` (Python/Java) — cheap, honest, aliasing is the user's problem; (c)
grade-directed: `lin` = unique = in-place unobservable, shared = copy — the ADR-0059 coeffect
doing semantic work; long pole (lane 07: lin ignored on let/fields/returns today); (d)
mutation as an effect — a `Mut` row label, `var` cells as State handlers; complementary to
(c) (effect = THAT it mutates, grade = WHO can see). Also possible: document each builtin and
leave the model implicit (status quo + docs). LEAN: (b) now as the written law, (c) named as
where the gradient leads. Not (a): it commits to copying by default exactly where the
differentiator is proving copies unnecessary.

**F5 shipped-binary memory default** (today: `ax build` never frees). ADR-0153: Alloc is one
row with THREE handlers (GC-ambient / regions / proved-manual); never-free is the ABSENCE of
a handler, no doctrine row. (a) flip to GC-linked (the ambient handler IS the default per
doctrine; 4× wall on binary-trees today, less elsewhere, jzbq keeps cutting it); (b) keep
never-free, print the mode — floor still SIGSEGV; (c) make never-free a real row: process-
as-one-region, spelled `ax build --region=process` — legitimizes gc0 as a CHOICE for
short-lived tools; (d) row-decided: link no collector when the Alloc row is fully discharged
by regions/proved-manual — the collector is what you pay for unpaid memory obligations. LEAN
(a) now, (c) the named opt-out, (d) the destination. The ledger already says the Artex speed
story is regions (fastest AND smallest), not gc0.

**The join.** F1(d), F2(d)/(e), F5(d) are one sentence three times: check at grade zero, name
the remainder, let proof or a handler remove the check. Signed once, Wave A becomes a single
doctrine slice. F3/F4: the conventional answer now, the thesis answer named as follow-on —
the alternative is teaching effects before a guard clause. UNMEASURED before any signing:
(i) ghost-effect cost on hot `get` after evidence-passing; (ii) the overflow check's cost on
the int loop. Half a day each; they belong in the design session.

## 4c. Owner decisions on the forks (walkthrough 2026-09-09)

- **F1 — (d) SIGNED as the posture, built as (c) first** (trap at grade zero + `wrapping_*`
  family now; proof-elision of the check as the follow-on rung). **Owner question: can (e)
  bignum-promotion live at the DYNAMIC end of the gradient?** Answer recorded: yes, as a
  grade, not a tier. The tiers must agree (ADR-0152), so the interpreter may not promote
  where native traps. But the *type* can: an untyped/`Dyn` integer at the dynamic pole is
  unbounded (promotes to bignum, never wrong, slower — the Lisp/Python posture, both tiers
  once v4dh.1 lands on both), a typed `i64` is a fixnum that traps named, and a *refined*
  `i64` is a fixnum whose check is elided by proof. That is the gradient in one row:
  Dyn-int → i64 → refined i64 = never-wrong → loud → proven-and-fastest, one source, no
  rewrite. Prerequisite: bignum on both tiers (v4dh.1); until then Dyn-int traps like i64.
  The `i64` name for a 63-bit fixnum is itself a smell the reference manual must state.
- **F2 — the lean SIGNED: (e) partial ops perform a ghost Fail-class effect (death =
  unhandled at main), (d) refinement elides the check, `_opt` twins as the value-level
  idiom.** Owner asks for an EXPLORATION of totality-by-clamping and how it might fit —
  lane dispatched; the hypothesis to test is that clamping is one *handler* of the
  partial-op effect (and saturating arithmetic the F1 analogue), not a competing law.
- **F3 `?` — (b) SIGNED:** `?` is the lift from value-level Option/Result into the row (what
  `unwrap`-inside-`try` already is). **The row is the taught path; Option/Result is the
  interop shape.** This refines ADR-0149 decision 3's "both, boundary stated".
- **F3 `return` — OPEN, owner torn between (a) jump and (b) control effect;** asks for a
  deeper research/design exploration on broader implications and the language's flavor —
  lane dispatched.
- **F4 — (b) now SIGNED** (reference semantics as the written law, `var` the gate, `p.x :=
  v` + functional update). **Destination: work up to BOTH (c) grade-directed uniqueness AND
  (d) mutation-as-effect** — owner wants more thought here. Sketch for later: they are
  orthogonal facets of the one binder — (d) the effect row records THAT a binding mutates
  (so a handler can observe, log, mock, or forbid it; `var` cells are State handlers), (c)
  the usage grade records WHO ELSE can see the cell (so `lin` licenses in-place without a
  copy). A `var` at grade zero performs `Mut` ambiently and copies-on-share; turn the grade
  up and the copy disappears; handle the effect and the mutation becomes observable. Not
  yet a design — a direction.
- **F5 — SIGNED as leaned:** (a) GC-linked AOT default now, (c) never-free spelled as an
  explicit process-region choice, (d) row-decided linking as the destination.
- **Measurements dispatched (owner-directed, Opus lane):** (i) ghost-effect cost on hot
  `get` after evidence-passing; (ii) the overflow check's cost on the int loop. The ADR for
  the shared doctrine sentence (F1/F2/F5) is written after these land, this session.
