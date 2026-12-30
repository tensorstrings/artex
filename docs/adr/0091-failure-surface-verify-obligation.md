<!-- opus-4.8 · 2026-07-12T22:36-0400 (EDT) · context: artex-r3ui, wiring the effect row's mult-0
     Failure surface into the verify path — the Arc-1→Arc-4 bridge (effects meet proof). -->
---
status: accepted; how the row check finds what is impossible is replaced by ADR-0296, `ax verify` is as here
---

# The Failure surface as a checked verify obligation

Realizes the first step of `artex-r3ui`: the effect row's **mult-0 Failure surface** (ADR-0008 — an
operation whose resume type is `Never`) becomes a **checked, Z3-free verification obligation**, not just
a diagnostic classification (ADR-0073). This is where the effect row (the R factor of the unified
grade, ADR-0076) meets the proof stack — "proof is one more thing a grade carries" made concrete for
the error surface (VISION.md, Arc 1 → Arc 4).

## Decision

A Failure that a function **does not declare** in its row becomes a **reachability obligation**: prove
its perform site is unreachable under the preconditions, or the function genuinely can fail.

- **Generation (`verify.ax::vcgen_failures_for`).** Walk the body collecting each un-declared Failure
  perform (an `@mz:` op absent from the fn's `@row:`) with its accumulated **linear path guards** — an
  `if` guard is added to the then-path and its negation (`vcmp_neg`) to the else-path; a
  non-comparison guard adds nothing (conservative → the site reads as reachable). Each site yields the
  VC `[ hyps ∪ path, 1 <= 0 ]`. Because `¬(1<=0)` is trivially true, discharge reduces to checking
  `sat(hyps ∪ path)`: **VALID iff unsatisfiable** (the guard can't hold given the precondition, so the
  Failure never fires), **INVALID iff satisfiable** (the fn can fail).
- **Discharge (`lia.ax::fail_verdict`).** Discharges every site's VC through the existing L1
  Fourier–Motzkin path (`discharge_lia`) and takes the **min** verdict (0 Invalid < 1 Unknown < 2
  Valid, starting Valid): `2` = provably fail-free (every un-declared Failure unreachable, or none),
  `0` = some Failure reachable, `1` = undecidable. No Z3 for the linear fragment.

A **declared** Failure carries no obligation (the fn admits it can fail). This is the discharge path
that lets *proof* refine the row check: a fn whose `raise` is provably unreachable is genuinely
fail-free and need not list it — the pre/post-over-the-effect the bead asked for.

## Consequences

- Verified (`self_hosted_failure_surface_verify_r3ui`, discharged live by the self-hosted `lia.ax`):
  `raise` guarded by `x < 0` under precondition `x >= 0` is **proven unreachable (Valid)**; the same
  body with no precondition is **Invalid** (reachable); a Failure-free fn is vacuously Valid; a
  **declared** `raise` is excused. Gates: lib 361/0, integration 411/0, fixpoint byte-for-byte (seed
  re-blessed), shipped `axc` 0 `ax_eff`.
- Two implementation notes (both are the recurring in-place-mutation gotcha): branch path-conditions
  must be built on a **fresh copy** of the path (`vpath_add`) — `push` mutates in place, so sharing one
  list leaks the else-guard into the then-path (a real bug: it made an unsafe `raise` look unreachable).
  And cross-module helper refs trip the visibility lint, so membership is a local `vrow_has`.
- **Proof refines the type check (landed).** `typeck.ax::row_reason` now consults
  `undischarged_failops` (verify.ax): an un-declared Failure that is *provably unreachable* — every
  direct perform site AND every declared-callee call site is unsatisfiable given the preconditions — is
  **discharged**, so the row check accepts the function without it. Verified e2e on the shipped `axc`:
  `fn f(x: i64 where x >= 0) performs {} { if x < 0 { raise(0) } else { x } }` now `check`s `ok` (was
  rejected), while a reachable direct/callee raise is still rejected. Direct and declared-callee
  Failures ride the *same* reachability analysis (a callee call proven dead is discharged too). This is
  Z3-free — the check path uses only the L1 Fourier–Motzkin decision, no external solver — and
  fixpoint-neutral (the selfhost unit declares no rows, so `row_reason` returns before the prover runs).
  Surfacing the verdict as a standalone `ax verify` report is the remaining rung.
- **Sound + precise coverage.** `fail_sites` walks EVERY AE node (binops, `match` arms via `fail_arms`,
  ctor/field/lambda, `with`/`try`), so no Failure site is missed (a `raise` in a `match` arm or a `&&`
  used to be silently skipped → falsely fail-free). It threads a **handled-set**: a Failure discharged
  by an enclosing `with H` (its `@h:H:op` ops) or `try`/`handle E` (the effect's ops) carries no
  obligation. Both verified (a `try`-handled `raise` is Valid; a `match`-arm `raise` is found Invalid).
- **Path conditions:** the linear fragment — `if`-guards (then/else, negated), and **integer-literal
  `match` arms** (an arm for pattern `n` runs under `scrut == n`, so a `raise` in a specific-value arm
  is discharged when the precondition excludes that value — verified: `match x { 0 => raise(0), _ => x }`
  under `x >= 1` typechecks). Only the arm's own equality is added (not prior arms' `!=`, which is
  outside the conjunctive-L1 fragment) — sound for unreachability. A non-comparison `if` guard or a
  non-literal pattern adds nothing (conservatively reachable). Future: arm `if`-guards, declared-Failure
  *preconditions* (pre/post over a Failure that IS in the row), and the temporal (φμ/φν) horizon
  (ADR-0003) this seeds.

Cross-references: ADR-0073 (the row-typing tracer — the error surface this now *checks*), ADR-0089/0090
(the row inference/polymorphism that feed `@row:`/`@mz:`), ADR-0039 (the VC IR + L1 discharge this
reuses), ADR-0003/0008 (the row/multiplicity model), ADR-0076 (the unified grade), `artex-r3ui`,
`artex-cgr` (CL-condition lineage).
