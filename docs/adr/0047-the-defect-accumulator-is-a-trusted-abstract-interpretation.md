---
status: accepted
---

# The defect accumulator is a trusted abstract interpretation

Quantitative refinements (`where defect(e) <= budget`, artex-yiu.5) are discharged by computing a
static upper bound on `e`'s accumulated deviation and asking the solver to prove that bound stays
under the budget. The solver step is sound by construction (it is ordinary real-arithmetic
entailment over the VC IR). The **bound itself is computed by a small abstract interpretation —
the defect accumulator — and that computation is *trusted*, not proved.** This ADR records that
trust boundary explicitly so it isn't mistaken for a verified result, and sketches how to retire it.

## Context

`defect(e)` denotes the accumulated deviation of `e` from its exact value (the `Defect` grade,
ADR-0044: exact values carry defect 0, inexact ones carry defect > 0). To check
`defect(result) <= budget` the compiler must turn the *body* into a real term bounding its defect.
It does so with one syntax-directed rule set (`vc.rs::defect_term`):

- an exact literal contributes defect `0`;
- under `+` / `-`, absolute deviations add: `defect(a ± b) = defect(a) + defect(b)`;
- scaling by an exact constant `c` scales the deviation: `defect(c·a) = |c|·defect(a)`,
  `defect(a / c) = (1/|c|)·defect(a)`;
- a product or quotient of two *approximate* values is nonlinear and is rejected (this slice is
  linear);
- each input's deviation `defect$x` is a free **nonnegative** real (a norm-distance), asserted as a
  background hypothesis.

These rules are standard forward error-propagation, but they are asserted as the *definition* of the
body's defect. The solver then proves `accumulated <= budget` — soundly — **about whatever term the
accumulator produced.** If the accumulator's term does not actually upper-bound the runtime Defect,
a "Verified" badge is wrong even though every solver step was valid.

## The decision: name the trust boundary, keep the rule set conservative and small

1. **The accumulator is part of the trusted computing base for `defect` refinements** — on par with
   the SMT/Lean dischargers, and called out as such (it is *not* itself checked). A `defect`
   "Verified" grade means: *given* the accumulator's propagation rules, the bound holds.

2. **Each rule must be a sound over-approximation** of the concrete deviation semantics in the worst
   case (e.g. `|a ± b|`'s error ≤ sum of the operands' errors; constant scaling is exact). Rules
   that cannot be justified conservatively are not added — the accumulator *refuses* (returns an
   error → the obligation is Skipped) rather than guess. This is why two-approximate products are
   rejected instead of linearized.

3. **No rounding term in the first slice.** Real per-operation rounding contributions (`ρ`, e.g.
   ½ ulp) are deliberately omitted: with no inexact-scalar value model yet, adding a symbolic `ρ`
   would be unsound-by-omission *and* unverifiable. The first slice models *propagation of input
   deviation only*; introducing `ρ` waits on a concrete float/rounding value model.

## Consequences

- A `defect` result carries a **weaker** guarantee than an integer L1 refinement: L1 reduces to a
  decidable solver query end-to-end; `defect` additionally trusts the accumulator. Tooling that
  surfaces verification strength should distinguish them (this is itself "one more thing a grade
  carries").

## Retiring the trust (later rungs)

- **Prove the rules.** Formalize the concrete deviation semantics and prove each accumulator rule a
  sound over-approximation (a Lean obligation, discharged once per rule, not per program) — moving
  the accumulator from *trusted* to *verified*.
- **Self-host + cross-check.** Port the accumulator to `.ax` behind the bootstrap fixpoint; a
  self-hosted, separately-audited implementation reduces the trusted surface.
- **Property-test the bound.** For rules with a runtime Defect to compare against, sample inputs and
  check the computed bound dominates the observed deviation (catches rule regressions cheaply).
