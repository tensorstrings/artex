<!-- opus-4.8 · 2026-07-13T02:30-0400 (EDT) · context: artex-872l "extend path conditions" thread,
     directly after ADR-0094 (axc verify). -->
---
status: accepted
---

# Match-arm `if`-guards in the failure-surface path conditions

Extends the path-sensitive failure-reachability discharge (ADR-0091) with `match`-arm **`if`-guards** —
one of the `artex-872l` "extend path conditions" items. Before this, `verify.ax::arm_path` added only an
integer-literal pattern's equality (`scrut == n`); an arm's guard clause (`match x { n if n < 0 => … }`)
was ignored, so a `raise` unreachable only by its guard could not be discharged.

## Decision

An arm body's path is its full **reachability condition** — `pattern ∧ guard` — restricted to the linear
(L1) fragment:

- **binding pattern** `PVar(x)`: add `x == scrut`, so a guard or body referencing the bound name links
  to the scrutinee and thus to the precondition's variables (the linear solver can relate `x` and `n`);
- **integer pattern** `PInt(n)`: add `scrut == n` (unchanged, ADR-0091);
- the arm's **`if`-guard**, when it is a comparison (`vcmp_is`), is conjoined onto that path — exactly as
  `AIf` already threads its condition; a non-comparison guard adds nothing (conservative → reachable).

So `fn f(x: i64 where x >= 0) performs { match x { n if n < 0 => raise(0), _ => x } }` discharges: the
raise runs under `{x >= 0, n == x, n < 0}`, which is UNSAT, so the Failure is proven unreachable and the
fn typechecks without declaring `raise`. A guard the precondition does not rule out (`n > 0` under
`x >= 0`) stays satisfiable → reachable → still rejected.

Only the arm's **own** condition is added — never prior arms' negations (`!=` is outside the conjunctive
L1 fragment). Each conjunct is a *necessary* condition of reaching the arm, so a strictly-tighter path
discharges only genuinely-unreachable raises — sound; omitting prior-arm negation is merely conservative.
Non-linear operands (e.g. a call scrutinee) degrade to `unsupported` in `vterm` and are ignored, as the
`PInt` path already relied on.

## Consequences

- `match`-arm guards join `if`-guards and int-literal arms as discharged path fragments. Verified by the
  extended `self_hosted_failure_surface_verify_r3ui` (binding-guard discharged; guard-not-ruled-out stays
  Invalid; wildcard-arm guard on the scrutinee var discharged) and end-to-end on native `axc`
  (`ax verify` reports the guarded raise provably fail-free; `ax check` rejects the reachable one).
- **Fixpoint-neutral**: the selfhost unit's own `match` arms carry no Failure surface, so `arm_path`'s
  new conjuncts change no discharge outcome during self-compile; `scripts/rebuild-native.sh` holds
  byte-for-byte (seed re-blessed). Gates: lib 364/0, integration green.
- Still open on `artex-872l`: **declared-Failure pre/post** (contracts over a Failure that IS in the row)
  and the **ADR-0003 temporal horizon** (φμ/φν) — both larger design pieces, deferred to their own
  sessions.

Cross-references: ADR-0091 (the failure-surface obligation + the `AIf`/`PInt` path conditions this
extends), ADR-0003 (the effect-row temporal horizon this inches toward), ADR-0094 (the `axc verify`
surface that reports the verdict), `artex-872l`.
