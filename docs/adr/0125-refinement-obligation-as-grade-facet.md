<!-- fable-5 · 2026-08-01 · context: bead artex-ubp5 (VISION §4 Arc 1's critical path). Produced
     by the campaign-planning pass (bead notes), a research dossier (walk-divergence table, cost
     probes, the representation trade study), a design draft, and one adversarial critic that
     verified the merge equivalence arm-by-arm, broke the S1 differential's order contract,
     probe-proved a LIVE soundness bug both walks share (artex-d4hs, filed + sequenced), and
     ratified the two owner forks (soundness fix post-S2; site-sp blame adopted). Seventh
     critic-shaped design of this project. Design ACCEPTED; implemented 2026-08-06 (S0–S3,
     see the Execution note). -->
---
status: implemented
---

# The refinement obligation as a grade facet: one walk yields (R, ε, V)

VISION §1's claim — *proof is one more thing a grade carries* — is not literally true
today: `ugrade.ax::body_grade` computes `(effect-row, ε)` in one walk (ADR-0076), while
the failure/refinement obligation is collected by a structurally-twin second walk,
`verify.ax::fail_sites`, whose three consumers re-walk further (the per-`@fpre`-op
`row_without` re-walk; two `call_site_span` position re-scans) and whose report tier
re-parses the whole unit per function — measured O(n²): 8.7s at 200 fns where `check`
takes 0.19s. The dossier's divergence table shows ~21 of 27 AST arms walk identically;
the difference is V's path conditioning at `AIf`/`AMatch`, the per-facet `$loop$`
context policy, and `ACall`'s callee handling.

## Decision

**The grade value becomes `[rowmap, ε, V]`** — V a conditioned-site list, each site
`[op, path, handled, sp]`, collected at `@mz:`-op leaves (calls and performs):

- `path` = the AE guard list exactly as `fail_sites` builds it (`vpath_add` fresh-copy
  discipline preserved); `handled` = the hset bit baked at collection (positional
  truth; nested re-handling is idempotent — verified); `sp` = the leaf's token span:
  **callee-row sites carry the `ACall` token; `APerform` sites carry `ae_span(capx)`**
  (pinning today's diag_tests:199 observable).
- **Laws**: V concatenates under both ⊗ and ⊕ (union semantics, like R, unlike ε's
  max); identity `[]`; ADR-0076's projection homomorphism holds. **V-emission order is
  pinned to the old accumulator's order** — at `ACall`: args ++ direct-leaf ++
  callee-row ++ `$loop$`; at `APerform`: capx ++ args ++ leaf — legal because R and ε
  are commutative, and required so the S1 differential compares lists, first-site
  blame is deterministic, and diagnostics don't drift.
- **Filtering moves to projection time**: `is_failop`'s declared-row test leaves
  collection (declrow stops being walk state entirely); only the `@mz:` site-ness
  test remains at the leaf (an ftable lookup `ug_call_leaf` already pays for `@op:`).
  Verified equivalent by the critique for declared∧handled and multi-`@fpre` cases.
- Eager VC-IR was **rejected on evidence**: consumers' goals differ (`1<=0`
  reachability vs `@fpre`'s P), `hyps0` is per-fn — eager lowering cannot produce
  finished VCs and discards the guards diagnostics use. Likewise **L is not
  productionized**: the strength lattice is a scalar verdict; the consumers need
  per-site data; L stays derivable post-discharge (`unified.ax` untouched).

### The fused walk (fail_sites dies)

- `AIf`/`AMatch`: V's path conditioning joins as reader state extended per child —
  the same pattern as hset at `AWith`/`ATry`; R/ε ignore it.
- `ACall` of `$loop$`: **one recursion, two context adjustments** — R/ε inherit hset
  (with the `@lseen:` guard, unchanged), V's path resets to the loop invariant (the
  artex-hq2q fix). Probed both directions (try-around-loop accepted; bare loop
  rejected). Dispatch order pinned **`$loop$` before `@row:`** with the invariant
  commented (hoisted helpers never carry `@row:` — verified in parse's hz_loop
  registration). The helper self-transparency double-walk (one raise → "2 site(s)")
  is reproduced and its exact count pinned in S1 (cosmetic fix is bead artex-s7vf,
  decided there).
- `ALam`: ε erased, R kept, V kept (as-if-executed — today's semantics).
- `ACall` `@prow`: R instantiates; **V deliberately preserves the non-instantiation
  asymmetry** — which the critique probe-proved is a live false-accept for raising
  fns passed *by name* (`twice(risky)` checks ok and verifies fail-free; the lambda
  spelling is rejected). Owner-decided: **pinned expected-both-blind in S1; fixed
  after S2** on the fused walk (bead artex-d4hs; sibling artex-wnuk covers the
  native-lowering gap that currently masks it at link time).
- String-equality hygiene: the twin helpers unify on `streq` (the `vh_effect` bare
  `==` dies with the merge); `vh_handler`/`vh_effect` die, `ug_h_handler`/
  `ug_h_effect` go pub.

### Projections and consumers

Pub projections: `ug_vsites` (all), `ug_vundis` (¬handled ∧ ¬declared), `ug_vpre`
(op ∧ ¬handled — replaces the `row_without` re-walk), `ug_vvcs` (VC construction).
- `undischarged_failops` / `fail_pre_reason` / `vcgen_failures_for` read projections;
  the fpre re-walk and both `call_site_span` re-scans die. **Site-sp blame is
  adopted** (owner fork 2): loop-body raises and callee-only `@fpre` diagnostics gain
  real positions (today fn-name-anchored); the one changed observable — mixed
  direct+callee `@fpre` blames the textually-first site — is re-pinned in tests.
- **The report tier rewires onto the ftable** (in scope — the measured O(n²) dies):
  `fr_line` reads per-fn projections off one build; `parse_unit`-per-fn is deleted.
  ftable carries everything needed (names/prefs/ptypes slots; mangled names display
  through `surface_fn`, unchanged). The Z3-freedom split is preserved exactly: check
  tier = `discharge_lia` only; `smt.ax` stays report-tier (verified call graph).
  Ripple: `fail_nsites`/`fail_verdict` signatures change — test callers swept in S2.
- **Grade caching, lazy, in-slice** (owner-ratified): `def_err` computes the grade
  once per fn; safe — all gate keys are parse-time, `@lseen:` is set/restored, entry
  hset is empty in every consumer (verified), and the transparent `$loop$` recursion
  never reuses the cache (its V is hset-context-dependent).

### Unchanged

The SSA spine (`sw_go`/`sw_join`, loop invariants, the `@loopbc` suppression) — a
separate consumer; beads cxmb/xnjp stay unblocked. `strict_walk`/`dperf_walk` —
untouched (they share only hset helpers, never `ug_mk` — verified, which is what
makes S0 byte-identical). Declaration-gating unchanged: selfhost has zero
`@row:/@mz:/@fpre:/@dbound:` keys (grep-verified) — zero cost, verdict-neutral by
construction.

## Slices (gated; per-slice commits; one gate-holder)

- **S0**: `ug_mk` grows the V slot (empty), projections return `[]`. Byte-identical
  fixpoint by construction (no unconditioned path constructs grades — verified).
- **S1 (parallel-run window)**: the fused walk collects V in the pinned order; all
  three consumers compute BOTH old and new and assert list-equality on `[op, path]`
  (+ sp/handled where derivable). Corpus: failure/effect/row/loopinv (incl.
  loopinv_tests:59's f(5)==2, the transparency cases :173-216 with the exact
  "2 site(s)" count, fpre-through-loop), grade, typing, diag:199, stmt,
  std_list/dict, loopdyn/floatdyn, smt, unified, unified_laws.ax under verify —
  PLUS the critic's additions: a notation-declared unit (the parse_unit tier-table
  divergence), the artex-d4hs case pinned expected-both-blind, an istr-hole raise,
  and the fpre blame observables. Gate + re-bless.
- **S2 (flip + delete)**: consumers on projections only; fail_sites, the fpre
  re-walk, both re-scans, vcgen's re-parse die; report tier rewired; test-caller
  signature sweep; diagnostics re-pins (the mixed-fpre change + the two new
  positions); perf pin — `ax verify` at 200 fns ~linear. Gate + re-bless; the
  differential harness retires to pinned regressions.
- **S3**: the claim demonstrated — an in-suite test showing one walk → three
  projections; VISION §3/§4 updated (the critical-path sentence moves); this ADR
  gains its execution note. Then, post-campaign: artex-d4hs fixed on the fused walk.

## Acceptance

One walk computes (R, ε, V); `fail_sites` and its re-walks no longer exist; check is
Z3-free on grade projections; `ax verify` is ~linear in fns; every differential-corpus
verdict identical (except the three owner-ratified diagnostic re-pins, each pinned);
fixpoint byte-for-byte throughout; suite + demos + GC smoke + tree-sitter green.

## Execution note (2026-08-06, artex-ubp5)

Implemented as specified, S0–S3, per-slice commits with re-blessed seeds, fixpoint
byte-for-byte at every slice. S1's parallel-run compared [op, path] on the enumerated corpus
plus the full suite with ZERO mismatches; it retired into `tests/adr0125_tests.ax` (14 pinned
regressions, including the claim-demonstration test: one `body_grade` value, three
projections). The measured O(n²) died as predicted: `ax verify` on synthetic units of
50/100/200/400 fns went 0.30/1.00/3.50/14.6 s (the 400-fn run also segfaulted) →
0.10/0.10/0.20/0.30 s (linear, 400 clean). The three diagnostic re-pins landed exactly as
ratified (`@pos:` pins in the test unit); ordinary-effect row blame keeps its op-site scan —
V never carries non-`@mz:` ops, so that scan is a position *source*, not a re-derivation
(documented at `row_reason`). One boundary sharpened during S1: on a *notation-declared* unit
the report tier's `parse_unit` (no reader pass) yields an EMPTY table — per-fn failure
queries are out of domain there (the old walk segfaulted on the missing key); pinned as the
tier divergence, with the report tier's notation blindness filed as its own bead. The `vh_*`
twins died with the merge; `ug_h_handler`/`ug_h_effect` went pub; the path fragments
(`vcmp_*`, `ae_*_ok`, `vpath_*`, `arm_path`, `loop_hyps`) moved to `ugrade.ax`. Post-campaign
next: artex-d4hs on the fused walk — the pinned expected-both-blind case in the test unit is
the seam, and `ug_crow_sites` (ugrade.ax) is where V deliberately reads the raw declared row.

## Execution note (2026-08-06, artex-d4hs — the asymmetry dies)

The post-campaign fix landed as promised, V-side only. `ug_call_leaf`'s `@row:` branch now
instantiates row variables for V as it always did for R: `ug_pvar_sites` mirrors
`ug_row_inst`'s iteration exactly, and for each `@prow` binding whose argument is a BARE FN
NAME (AVar) emits the argument's `@mz:` ops — `keys(ug_arg_row(arg, hset))`, the identical
instantiation (and depth limits) the row half uses, so V sees neither more nor less than
`fn_escaping` puts in the row — as callee-row-convention sites (caller-side path, caller hset,
the ACall token; the argument fn's internal guards stay invisible, the same coarseness as
declared-callee-row sites). Lambda/expression arguments are excluded: `ug_args` already walks
them directly (V as-if-executed), so instantiating them too would double-count. `twice(risky)`
is now AX0010 at check, positioned at the call; the handled (`try` around the call), declared
(`performs raise` at the caller), and non-raising by-name cases all stay accepted — pinned as
`test_d4hs_rejected` + `test_d4hs_guard_rails` (the S1 expected-both-blind pin retired). The
row half (`ug_row_inst`/`ug_arg_row`) is untouched; every other ADR-0125 pin is unchanged.
Sibling artex-wnuk stays open: the check-time rejection MASKS its link error for undeclared
rows, but a caller *declaring* the op still dies at clang (`undefined @ax_risky`).
