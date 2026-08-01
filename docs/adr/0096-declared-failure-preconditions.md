<!-- opus-4.8 · 2026-07-13T03:20-0400 (EDT) · context: artex-872l "declared-Failure pre/post" thread,
     after ADR-0095 (arm if-guards). Syntax picked with the owner (performs raise where P). -->
---
status: accepted
---

# Declared-Failure preconditions: `performs raise where P`

The second `artex-872l` "extend path conditions" thread. ADR-0091 discharges an *un-declared* Failure by
proving its site unreachable; a *declared* Failure (in the row) carried **no** obligation — the fn admits
it can fail, unconditionally. This adds a contract on *when* a declared Failure may fire.

## Decision

A function may attach a **precondition** to a declared Failure op in its row:

```
fn f(x: i64) -> i64 performs raise where x < 0 { if x < 0 { raise(0) } else { x } }
```

`performs raise where P` declares `raise` (so `f` may fail) **and** asserts it fires **only when P**. The
checker proves, for every `raise` site, that its path implies `P` — `hyps ∧ path ⇒ P` (the VC goal is
`P`, versus ADR-0091's trivial `1<=0` for the unreachable obligation). A site that can fire outside `P`
(e.g. an unconditional `raise` under `where x < 0`) is a **type error**. The op stays in the row — the
precondition bounds *when* it fails, it does not excuse the failure.

**Surface (`parse.ax`).** In the `performs` clause, an op may be followed by `where PRED`; the predicate
is parsed with `parse_expr` and recorded sparsely under `@fpre:<fn>` → `[[op, predAE], ..]`. `collect_row`
skips the `where` predicate (so the row still lists just op names); `collect_fpre` collects the pairs.
Native-only; no `performs .. where` in the selfhost unit → no `@fpre` key → the bootstrap fixpoint is
unchanged.

**Checking (`verify.ax` + `typeck.ax`).** `fail_pre_reason` surfaces each op's raise sites (via
`fail_sites` with the op removed from the declared row, so `is_failop` records their paths), then for
each proves `hyps ∧ path ⇒ P` with `discharge_lia` (L1, Z3-free); the first unprovable site is the
violation. It joins `bounds`/`def`/`row`/`strict` as a per-fn gate (`fail_pre_ok`) and the `def_err`
diagnostic path. Reuses the ADR-0095 arm-guard paths, so a guarded `match`-arm raise proves `P` too.

## Consequences

- A declared Failure can now carry a proven precondition — the first rung of *conditional* failure
  contracts (toward ADR-0003's horizon). Verified by `self_hosted_failure_precondition_adr0096` (holds /
  unconditional-violated / fn-precondition-combines / match-arm-guard / bare-`raise`-unchanged) and
  end-to-end on native `axc` (`ax check` rejects the violation naming the precondition).
- **Baseline unchanged**: a bare `performs raise` (no `where`) keeps carrying no obligation. **Gradual-safe
  and fixpoint-neutral** (selfhost has no `@fpre`); gates lib 365/0, integration green, fixpoint
  byte-for-byte (seed re-blessed).
- **Scope / not yet**: only a **precondition** (a POSTcondition — a property of the normal-return path —
  is the natural sibling, deferred). Only direct + declared-callee raise sites are covered (an undeclared
  callee's op is not in the escaping row, ADR-0089). The `ax verify` report does not yet print a
  "precondition proved" line for declared-Failure fns (the gate enforces it at `check`); optional polish.
  The remaining `artex-872l` item — the ADR-0003 temporal horizon (φμ/φν) — is a separate design session.

Cross-references: ADR-0091 (the un-declared-Failure unreachable obligation this complements), ADR-0095
(the arm-guard paths reused), ADR-0003 (the temporal horizon this inches toward), ADR-0089 (the gradual
row that bounds which sites carry the op), `artex-872l`.
