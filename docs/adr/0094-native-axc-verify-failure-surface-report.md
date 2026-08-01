<!-- opus-4.8 · 2026-07-13T01:40-0400 (EDT) · context: artex-872l step 1 (wire fail_verdict into the
     CLI); pivoted to full-Artex when the Rust host proved unable to parse `performs`. -->
---
status: accepted
---

# Native `axc verify`: the per-fn failure-surface report, in full Artex

Realizes step 1 of `artex-872l` — surface the failure-surface verdict (ADR-0091's `fail_verdict`,
Z3-free) through the CLI. The wiring exposed a fork: the honest-floor `ax verify` runs on the **Rust
host**, whose parser predates and does not accept the `performs` clause (native-only surface, ADR-0071).
So the host `ax verify` errors on *every* effect program — precisely the programs that have a failure
surface. Wiring the report into the host would only ever reach programs with no Failures.

## Decision

Put the report where effect programs are actually parsed and checked: **native `axc`**, in full Artex —
no Rust in the verify path. `axc` gains a `verify` subcommand (`axc_verify`, `llvm.ax`):

```
$ ax verify safe.ax
ok
  failures   safe: provably fail-free — proved 1 site(s) unreachable (Z3-free)
  refine     0 fn refinement(s) proved (L1, Z3-free)
```

`axc verify` runs the same front end as `axc check` (lex → parse → resolve → typecheck + grade), then
prints:
- **the per-fn failure-surface report** (`fail_report`): one line per function that *has* an
  un-declared-Failure surface — `fail_nsites > 0` (added here) distinguishes a proven-fail-free fn from
  a trivially pure one — with `fail_verdict`'s verdict (2 = provably fail-free / 0 = can fail / 1 =
  undecided), discharged by `lia.ax` (Fourier–Motzkin, Z3-free);
- **an L1-refinement summary** (`verify_all`, the existing .ax refinement pillar): how many functions'
  `where`-refinements are proved Z3-free.

`scripts/ax verify` now routes to native `axc verify` (was `host check`). `fail_verdict`, `fail_nsites`,
and `verify_all` are made `pub` (cross-module use from `llvm.ax`; the flat-namespace visibility lint
requires it). The Rust-host `verify` plumbing drafted first was reverted — the host keeps only the
Z3/Lean escalation residue (`spec`/`repl`/`bootstrap`), which stays transitional.

## Consequences

- **The verify path for effect programs is now Rust-free** (ADR-0068): parse, check, and failure-surface
  discharge all run in the compiled `axc`. Verified end-to-end through `scripts/ax verify` on a
  precondition-guarded raise (reported provably fail-free), a refinement program (L1 count), and a
  reachable un-declared raise (still rejected at the front end by ADR-0091's `row_reason`, before the
  report).
- The report is **informational** and additive: a reachable un-declared Failure already fails the
  front-end row check, so a program reaching the report has its declared rows satisfied; the report
  surfaces *which* functions the prover proved cannot fail (and how many sites).
- **Fixpoint-safe**: the new code runs only under `axc verify`, never during the `emit` self-compile, so
  `scripts/rebuild-native.sh` holds byte-for-byte (seed re-blessed). Gates: lib 364/0, integration green.
- **Not yet** *(superseded — ADR-0099 steps 3/4: the Z3 hand-off went native in `smt.ax`, and the
  Rust host was then deleted entirely; this bullet is history, kept for the record)*: the Z3/Lean
  escalation for lia-undecidable refinements stays on the Rust host (transitional). The remaining `artex-872l` items (arm `if`-guards, declared-Failure pre/post, the
  ADR-0003 temporal horizon) are unaffected. The self-host **test** for this still rides `jit.rs`/
  `eval_fn` on the Rust seed — the harness migration is tracked by `artex-m24g`.

Cross-references: ADR-0091 (the failure-surface obligation + `fail_verdict` this surfaces), ADR-0089
(the gradual row gate the front end applies first), ADR-0071 (the native-only `performs` surface the
Rust parser lacks — the reason this went native), ADR-0068 (full-Artex endgame), ADR-0046 (the
honest-floor host residue), `artex-872l`, `artex-m24g`.
