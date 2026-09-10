# 07 — The differentiators as a USER experiences them (audit at HEAD 1fe8ef9, 2026-09-08)

Method: ~87 small programs under `/tmp/artex-audit/diff/` (logs beside them, `p.sh` = native
`scripts/ax` wrapper, `pi.sh` = `axc interp-run` wrapper), written from the docs alone
(VISION/CONTEXT/README, tour 06/07, `docs/memory-modes.md`, `lib/std/{region,ad}.ax`
headers, `compiler/examples/*`). Every invocation ran under `timeout 120` + `ulimit -v 8GB`.
No z3 on this machine (`which z3` → not found); clang present. Nothing tracked was modified.

Reading the counts: "silent-wrong" = check clean AND run exits 0 with a wrong value or a
wrong verdict; "divergence" = native and interpreter disagree on the same source.

---

## (a) Per-differentiator usability table

| Differentiator | Discoverable | Writable from docs | Error quality | Both tiers | Value delivered | Grade |
|---|---|---|---|---|---|---|
| **Effects** (declare/perform/handle/resume, rows, try/handle, multi-shot) | A — tour 06 + 5 examples cover every form | A — State/Reader/Log/Exception/generator/mock-IO/row-poly HOF all wrote first try; multi-shot `gr[*]` native | C — the checked half (AX0010/AX0027/AX0025) is excellent with `help:`; but a Str resumed into an i64 op is check-clean and natively prints `<value>` exit 0 (e7b); missing handler clause (e19) and clause/op arity mismatch (e18) pass check; local `handler` inside a fn gives "a loop is a statement" (e1b); struct-payload field read in `handle` gives "type error in try" at `fn main` (e10) | B — 20/22 probes native; interp agrees except e7b (interp dies named, native garbage) | A — the logging/mock-IO/generator idioms are genuinely nicer than exceptions + DI | **B-** |
| **Usage grades** lin/aff/ghost/gr[n] | A — tour 07 | B — trivially, but a realistic resource is NOT expressible: no `let lin`, `lin` return type / struct field parse and are ignored | A — every violation inside a body is named with a caret (double use, drop-on-path, loop, capture, ceiling, ghost use) | A (check-tier) | D — the realistic mistake (double-close / leak of a `let`-bound handle, g3/g3b) passes check and runs | **C** |
| **Verification** (`where`, `ax verify`) | A — tour 07, README | B — the where syntax is easy, but which predicates are *discharged* is invisible | F — a FALSE postcondition is silently uncounted ("0 refinement(s) proved", `ok`, exit 0 — v3/v3b/v3d); garbage `where result blorp 0` passes check+verify (v3c); `len(xs)` in a where silently drops the call-site obligation (v5b/v5c); a REFUTED call-site prints but exit 0 + `ok` (v2); no message that z3 is absent (v4) | n/a | D — the ct6w fix is real (v2 REFUTED at the site), but a user cannot tell "proved" from "ignored" | **D** |
| **Regions / memory** (ADR-0153) | B — `docs/memory-modes.md` covers knobs only; the pattern lives in `lib/std/region.ax`'s header + bench | A — r1 wrote from docs, correct on GC=0, GC=1, interp | B — AX0032 catches the tail escape AND the var-rebind escape (docs claim the latter is uncovered — better than documented) | B — bracket is a documented no-op off GC=1 | C — the win is real (bench: 3.28s/0.47GB) but r2/r6 (a std helper or a called fn allocates the escaping value) are check-clean and under AX_GC=1 read freed memory (r2) or SIGSEGV (r6) | **C+** |
| **Autodiff** (`lib/std/ad.ax`, effect-handler modes) | C — no tour chapter; teaching path is 3 examples + a 40-line header map | B — Dual-by-hand (a1b) and `grad(f,x)` over a lambda (a2) worked; nested `d2*` carrier has no documented arithmetic (a5 guessed `d2mul`, absent) | B — the `did you mean dfmul?` help is good; but `use std::ad` + a user `fn f` collides with ad.ax's local `let f = a.bp` (a4/a1/a3: AX0005 "in `bpull`" at a non-existent path `…/diff/std/ad.ax:140`) | C — `grad` over a lambda and nested AD demote to the interpreter silently (stdout note) | B — forward/reverse/higher-order all compute correct numbers | **C+** |
| **Dynamic tier / Dyn** | B — README/VISION sell it; CONTEXT defines it | B — `Dyn` mixes freely; `var x: Dyn := 0` is refused with a misleading AX0018 | C — `Dyn` is "statically unknown", not duck-typed (`p.x` on Dyn → AX0005 with a good help); a Str flowing through Dyn into `i64 +` natively yields `<value>` exit 0 (d1) while interp dies named | C — native Dyn ints are as fast as typed (9ms = 9ms); the SAME loop on the interpreter tier >120s (>13000×); demotion is a stdout `note:` and exit 0 | C — REPL: `let`/`fn` don't work (`@perr:9:expected expression`, `$abort(-1, 0)` leak) — a calculator | **C-** |
| **Quantum / ZK packs** | inventory only — see (c) | | | | | n/a |

---

## (b) Ranked gap list

Severity: BLOCKER = thesis feature unusable/unsafe for a user; MAJOR; MINOR; POLISH.
Size: S ≤ 1 day, M ≤ 1 week, L > 1 week. Tracking: bead id or NEW.

1. **BLOCKER — `ax verify` says `ok` (exit 0) for a FALSE refinement and for an unparsed one.**
   Evidence: `v3b_post_wrong.ax` (`fn dec(x where 0<=x) -> i64 where 0 <= result { x - 1 }`) → `refine 0 fn refinement(s) proved`, `ok`, rc 0; `v3d` (one true, one false fn) → `1 proved`, the false one simply absent; `v3c` (`where result blorp 0`) → check AND verify `ok`. Root: `smt.ax:verify_proved_smt` counts successes only (REFUTED/UNKNOWN/no-z3 all fall to `acc`); the predicate is not type-checked. Recommendation: per-fn line for every refinement (PROVED / REFUTED / UNDECIDED-no-z3), parse+typecheck `where` predicates at `check`, nonzero exit on REFUTED. S/M. Tracked partially: artex-bxnr.15 (REFUTED vocabulary), artex-jict (positions); the silent-drop of failures is NEW.
2. **BLOCKER — native tier computes garbage where the interpreter dies named (the ADR-0128 loud-death is interp-only).** `e7b` (handler resumes `"seven"` into `ask() -> i64`; `ask()+1` → `v=<value>`, exit 0) and `d1` (`add_typed(z: Dyn="str", 1)` → `w=<value>`, exit 0); interp on both: `error: arithmetic on a non-numeric value … (artex-s580; ADR-0128 loud-death)`. The tier that ships silently produces a wrong value. Recommendation: either type the resume value against the op's declared return at check (e7 is statically visible) and box-check Dyn→i64 at the call boundary natively, or mirror the interp death. M. Tracked adjacent: artex-hyyi (fs_dyn gap), artex-bxnr (gradual-edge census); this native-vs-interp pair is NEW as a user-facing divergence.
3. **BLOCKER (documented-unsafe) — a check-clean region program crashes under AX_GC=1.** `r6_escape_interproc.ax` (`let xs = with Region { mk() }`, `mk` = `range_list`) → check ok, GC=0 correct, GC=1 native SIGSEGV; `r2` (std helper's list as the block value) → check ok, reads freed memory (correct by luck). The region header names interprocedural births as uncovered; the user has no way to know which helpers are safe. Recommendation: at minimum a check-tier *warning* when a `with Region` block's value is a call whose return type is heap (Dyn/list/struct) and not `region_result`; better, an interprocedural birth summary per fn. M/L. Tracked: ADR-0153 rung jzbq.4's stated residual; a bead for the warning is NEW.
4. **MAJOR — usage grades cannot express a resource.** `g3_handle.ax` (open → close_file(h: lin Handle) twice) passes check and runs (rc 14); `g3b` (`-> lin Handle` return, never closed) passes; `g3c` (`let lin h = …`) is a parse error AX0002; `g11` (`struct Conn { tok: lin i64 }`) accepted and ignored. Grades are per-parameter within one body only; the tour's "double-use / drop is a compile error" is true only for params. Recommendation: `let lin`/graded return types (or refuse the ignored spellings named). M/L. Tracked: VISION §"per-binding usage, not yet a general coeffect semiring"; the ignored-spelling refusals are NEW.
5. **MAJOR — handler contracts are not checked at the check tier: missing clause and arity mismatch.** `e19` (handler covers `rd` not `wr`) → check ok, silent interp demotion, then runtime "unhandled effect op `wr`"; `e18` (op `ask(n)`, clause `ask()`) → check ok, runs, arg silently ignored (rc 8 both tiers). S. NEW.
6. **MAJOR — silent tier demotion, and its cost.** Demotion prints `note: effect shape not AOT-native yet — running on the dynamic tier (interpreter)` to **stdout** with exit 0 (`e1c`, `e19`, `a2`, `autodiff_nested`). Cost measured: `d2d_dyn_only` 5M-iteration loop native 9ms, interpreter >120s (timeout); `r1` 0.41s vs 31.6s. Recommendation: note to stderr, an `AX_STRICT_NATIVE=1`/`--no-demote` flag that fails the build, and `ax check` reporting "would demote: <reason>". S. Tracked adjacent: artex-bxnr.7 (interp slowness policy); the flag/stderr is NEW.
7. **MAJOR — module-local names are captured by the importer's top-level fns.** `a4_collision.ax`: `use std::ad::{dvar}` + `fn f(x: i64)` → std/ad's `bpull` (`let f = a.bp  f(d)`) resolves `f` to the user's fn (AX0005 "type error in `bpull`" when arities differ, silently calls the wrong fn when they match); the diagnostic path `…/diff/std/ad.ax:140` does not exist. Any importer of std::ad naming something `f` is broken. M. NEW.
8. **MAJOR — the REPL does not hold bindings or definitions.** `let x = 5` → `error: interpreter: unknown fn `@perr:9:expected expression, got '}'``; `fn sq(..)` same; `x` afterwards unbound with `$abort(-1, 0)` printed. README/VISION promise "a REPL at the bottom of the gradient". M. Tracked: artex-0tb (epic); the let/fn gap is NEW.
9. **MINOR — effect op names silently shadow builtins.** `e1c` declares `get`/`put` ops; `get(cell)` in the body resolved to the builtin dict `get`, check ok, runtime "dict key must be a Str" after demotion. Recommendation: refuse an effect op that shadows a builtin, or resolve ops first with a warning. S. NEW.
10. **MINOR — misleading diagnostics on three effect shapes.** `e1b` (handler declared inside a fn) → AX0019 "a loop is a statement, not an expression"; `e10` (`handle Throw(e) => 0 - e.code` with a struct payload) → AX0005 "type error in try" caret on `fn main`; `d2_perf` (`var s: Dyn := 0`) → AX0018 "no `var s` in scope". S each. NEW.
11. **MINOR — verify has no positions/guidance for refinements, and does not say z3 is absent.** `v4b` (`x*x >= 0`, nonlinear) → "0 proved", no "z3 not found"; the `callsite` REFUTED line has a position but no `help:`. S. Tracked: artex-jict, artex-bxnr.15.
12. **MINOR — out-of-memory dies as SIGSEGV, and `ax check` of a ~500-line test unit peaks at 8GB.** Under `ulimit -v 8GB`, `ax check compiler/selfhost/tests/grade_tests.ax` and `lia.ax` SIGSEGV at ~8.9s; uncapped, grade_tests check = 6.5s, **7.99GB max RSS**. A named "out of memory" would beat a core dump. S for the message; the footprint belongs to the perf axis. NEW (message).
13. **MINOR — `smt.ax` shells `z3 -smt2 /tmp/axc_vc.smt2`** (fixed path: concurrent verifies race; `system()` string). S. NEW.
14. **POLISH — every `ax run` prints clang's `warning: overriding the module target triple … [-Woverride-module]` + `1 warning generated.`** S. NEW.
15. **POLISH — AD discoverability.** No tour chapter; `d2*` nesting carrier has no documented arithmetic (`a5`); `dl*/d2*/j*` are `Dyn`-typed so field reads need the helper fns. Recommendation: a tour 12_autodiff.ax. S. Tracked: artex-v9ch (epic).
16. **POLISH — memory-modes doc is knobs-only.** The user-facing region pattern (`with Region { region_result(..) }`, what may escape) is only in a source-file header comment and a bench file. S. Tracked: ADR-0153 / msvc W5 reference manual.
17. **POLISH — runtime "unhandled effect" wording differs per tier** (`error: \`main\` reaches an effect op with no enclosing handler … See artex-5ccu, artex-17n0` vs `error: interpreter: unhandled effect op \`ask\``), both without a source position; the native one cites bead ids at the user. Tracked: artex-bxnr.4, artex-msvc.20.

Not gaps (probed, fine): `performs` rows are inferred and opt-in (e3 check-clean without a row; e3b/e8 named with `help:` once declared); row-polymorphic user HOFs (`each[E](xs, f: (i64)->i64 performs E)`) work natively (e13); clause performing an outer op (e15) native; stored/escaping resumption refused AX0027 (e16); capability escape AX0025 with an excellent message (e14); multi-shot `gr[*]` native (nondet.ax, rc 12); generator via non-tail resume native (e5); typo in an op name is AX0004 (e17); `--json` diagnostics are complete objects; the `explain` catalogue covers all 35 codes.

---

## (c) Packs inventory (neutral)

| Cluster | Files | Lines | Importers | Classification |
|---|---|---|---|---|
| ZK proving stack: `compiler/selfhost/{stark,cstark,fri,fri_prover,poseidon,acir,air,air_fri,air_stark,merkle,ntt,field,transcript,mtrace}.ax` | 14 | 1,528 | each other, `demos/stark_demo.ax`, 12 `tests/*_tests.ax` (959 lines); **not** imported by lexer/parse/typeck/eval/llvm/rt | a self-contained library + test corpus living under `compiler/selfhost/` (the compiler's own directory), not a compiler dependency |
| `compiler/selfhost/demos/` | 12 | 784 | — | demos (ZK-heavy: stark_demo, proofck_demo, jit/emit probes) |
| Quantum: `lib/std/quantum.ax` + `compiler/examples/quantum.ax` + `tests/quantum{,dyn}_tests.ax` | 4 | 1,037 | tests + the example; the `effect Quantum` cannot live in std (no pub/import story for effect ops — the module header says so) | a user-facing statevector library whose effect surface must be re-declared per program; interpreter is its home tier (`// quantum.ax on the dynamic tier`) |
| Verification core: `lia, smt, verify, proofck, eps, laws, units, admit, legible` | 9 | 3,606 | `llvm.ax`, `smt.ax` (the `ax verify` path) | compiler-internal — belongs |

Focus note (stated neutrally): the ZK stack is 1.5k lines of library plus ~1.7k of tests/demos
(≈9% of `compiler/selfhost/*.ax`'s 36.7k lines) that the compiler does not use, sitting in
the compiler's source tree and its test sweep. It is exercised by CI (ADR-0102 exists because
these units OOM'd the interpreter) and is evidence for the "one language down to the proof
system" thesis, but it is not reachable by `use std::…`, so a user cannot reuse it either. The
owner's choice is between (i) moving it to `lib/zk/` as a shipped library with a `use` path,
(ii) an examples/showcase tree outside the test sweep, or (iii) leaving it as-is and
labelling it. The quantum pack is already a std library but is blocked from being a clean one
by the effect-ops-across-modules gap (AX0007) — the same gap that forces every AD program to
re-declare `effect Diff` locally.

---

## (d) Genuinely good

- **The checked effect half is the best diagnostic surface in the language.** AX0010 ("unhandled effect `ask` not in declared effect row" + `help: add `ask` … or install a handler with `with H { .. }``), AX0027 (realized `[2..2]` vs ceiling `[0..1]`, and `[0..*]` for a stored resume), AX0025 (capability escape, explains region-scoping) are precise, positioned, and teach the model.
- **Effects run natively for real programs.** Logging + Reader over a loop (e2), mock-able IO (e6), generators by non-tail resume (e5), effects inside lambdas passed to std `map` (e4), user-written row-polymorphic HOFs (e13), multi-shot collect-all (nondet.ax) — all AOT, 0.2s builds, no demotion. A 300k-iteration effectful loop runs as fast as the plain one (e12).
- **Grade checking inside a body is exhaustive and instant**: double use, drop-on-a-path (with the branch caret), use in a loop, ghost-not-erased, lin captured by a lambda passed to an ungraded fn, `gr[2]` ceiling — every one named at the right token.
- **Call-site refinement discharge is real (ct6w closed for real)**: `pos(0 - 5)` and a `pos(k)` under a branch both print `REFUTED (a caller value reaching this site violates the callee's where)` with a position, in 0.1s, with no z3.
- **Regions are safe in the common shapes**: tail escape AND `keep := range_list(..)` var-rebind both refuse AX0032 (the docs undersell this); the pattern written from the header alone was correct on all three tiers; `region_result` is one obvious hatch.
- **Native Dyn is free**: a `Dyn`-typed integer loop runs at typed speed (9ms/9ms for 5M iterations).
- **The tour cannot rot** (CI-swept), `ax explain` covers all 35 codes, `--json` diagnostics are LSP-ready, and check/build/run of a probe is ~0.1–0.3s.

---

## (e) Counts

| | |
|---|---|
| Probe programs written | 74 new + 12 repo units = **86** (≈170 `axc` invocations) |
| Crashes (SIGSEGV) | **1 real** (r6, check-clean region program under AX_GC=1) + **6 OOM-as-SIGSEGV** under the 8GB cap (lia.ax ×3, grade_tests ×2, interp-run r1 GC-off ×1; all attributed — uncapped they complete or error named) |
| Silent-wrongs | **12 instances / 9 classes**: e7b, d1 (native `<value>`), e18 (arity), v2 (REFUTED yet `ok` rc 0), v3/v3b/v3d (false postcondition uncounted), v3c (garbage where), v5b/v5c (`len(xs)` obligation dropped), v4/v4b (no-z3 silent), v6 (`forall` accepted), r2 (UAF read), g3/g3b/g11 (ignored `lin` spellings) |
| Native↔interp divergences | **3 semantic** (e7b, d1: garbage vs named death; r3: interp-run runs what check refuses — by design of interp-run's no-front-end) + **1 wording** (unhandled-op message; tracked bxnr.4) |
| Silent interp fallbacks (stdout note, exit 0) | **4** (e1c, e19, a2, autodiff_nested) + quantum.ax by design; cost ≥13,000× on a tight loop, ~80× on the region bench shape |
| Verify wall | 0.10–0.31s on every small unit; 6.4s on smt_tests.ax; z3 absent → no message |

Logs: `/tmp/artex-audit/diff/*.log` (one per invocation, named `<probe>_<cmd>.log`).
