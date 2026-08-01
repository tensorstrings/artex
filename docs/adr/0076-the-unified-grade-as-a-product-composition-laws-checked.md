---
status: proposed
---

# The unified grade as a product: `Q = U × R × Φ × D`, composition laws machine-checked

**Status: Proposed** — the fusion tracer for the `fa6` epic, discharging (in miniature, for the
product representation) ADR-0059's **primary research obligation**. Realized in
`compiler/selfhost/unified.ax` with the laws machine-checked in-language; test
`jit.rs::self_hosted_unified_grade_product_laws`. Builds on ADR-0059 (the construct), ADR-0002/0008
(U), ADR-0003/0073 (R), ADR-0075 (Φ), ADR-0044/0074 (D), and reuses grade.ax's actual usage algebra.

## The question this answers

ADR-0059 proposed that usage, effects, dependency/phase, and cost/Defect are **projections of one
graded construct** `Q = U × R × Φ × D`, and named the make-or-break obligation precisely:

> Does `Q = U × R × Φ × D` admit a **single associative multiplication** that simultaneously gives
> QTT context arithmetic, effect-row unification, phase erasure, and Defect accumulation? … **The
> composition laws are the make-or-break, and must be verified before betting the core on them.**

Until now the four factors were **four separate checks** — `grade.ax::usage` (U), `typeck.ax::row_walk`
(R), `typeck.ax::tc_index` (Φ, ADR-0075), `grade.ax::defect_of` (D) — each with its own composition
operation and its own annotation surface. Nothing tested whether they are *one* algebra.

## Decision (and the result)

Build `Q` as an explicit **product grade** — a 4-tuple `[U, R, Φ, D]` — with **one** product
multiplication `⊗` (sequential composition) and **one** `⊕` (branch), and **machine-check the
composition laws in-language**. The answer, for the product representation, is **yes**, and *why* it
is yes is the actual content:

**Each factor keeps its own algebra; `Q` is their product, not one quantale serving four roles.**

```
⊗  (sequential):  U by grade.ax::seq   R by union   Φ by the run-absorbing meet   D by +
⊕  (branch):      U by grade.ax::alt   R by union   Φ by the run-absorbing meet   D by max
identity q_one =  [ U(0,0), ∅, spec, 0 ]
```

Because `⊗` is the **componentwise** product of associative operations with units, `Q` is a monoid
by construction — **a product of monoids is a monoid**. `unified.ax` checks this concretely over a
deterministic corpus:

- **`⊗` associativity** — the ADR's headline question, across all four factors at once.
- **`⊗` two-sided identity** (`q_one`).
- **Projection homomorphism** — `proj_X(a ⊗ b) = op_X(proj_X a, proj_X b)` for each factor, so each
  existing per-factor composition **is** a projection of the one product op. (The U factor reuses
  `grade.ax::seq`, so this is true of the *real* usage algebra, not a re-implementation.)
- **Phase no-coercion** — `run` is **absorbing** under every composition: no `⊗` or `⊕` yields a
  `spec` result from a `run` input. This is ADR-0059 §Soundness's `run ↛ spec` law — "the whole
  argument" — made an **algebra fact**: a term is `spec`-usable only if built entirely from `spec`.

The `u_laws()` function returns `""` iff all hold. A `u_demo()` folds three graded steps with the
one `⊗` and reads the four verdicts (uses, effect row, phase, defect) off the **one** resulting
grade — *grade-as-selector made literal* (ADR-0059).

**The collapse, made operational.** Beyond the algebra, `unified.ax` walks a *structured*
computation (`Comp` = step | sequence | branch) **once** with the one `⊗`/`⊕` (`uni_eval`), and
checks that the four **projections of that one walk** equal four **separate single-factor walks**
(`sep_u`/`sep_r`/`sep_phi`/`sep_d` — the shapes of `grade.ax::usage`/`defect_of` and
`typeck.ax::row_walk`). `u_collapse()` returns `""` iff *one traversal recovers every factor* — the
fusion is not just an algebra but a single grade-inference of which the four passes are projections.

**Faithful to the real checker.** The test cross-checks unified's projected `D` and `R` against the
**production passes' own verdicts** on the equivalent program: a body of three `defect 1` steps
performing `log` once has production defect `3` (accepted under `defect <= 3`, rejected under
`<= 2`) and production effect row `{log}` (accepted under `performs log`, rejected under an empty
row) — exactly the `D` and `R` unified projects. So the product grade matches what the four separate
passes *decide*, not merely an isolated model.

## Why this resolves the core algebraic risk

ADR-0001 flagged, and ADR-0059 doubled down on, the danger of **"one quantale serving two roles"**
(the positivity/zero-product conflicts that make a single shared quantale incoherent). The product
construction **sidesteps that risk entirely**: the factors are *not* forced to share a
multiplication — U composes as U always did, D as D always did, etc. Coherence is not something to
engineer per-factor; it is inherited from the product. So the honest finding is: the fusion is
**algebraically coherent, and cheaply so** — the elegance ADR-0059 hoped for is real at the level of
the grade algebra, and the machine-check confirms it rather than asserting it.

## Scope and non-goals (this tracer)

- **The swap is DONE for the two per-body factors.** `ugrade.ax::body_grade` is now the production
  walk: the effect-row check (`typeck.ax`) reads its `ug_row` projection and the defect check
  (`grade.ax`) reads its `ug_eps` projection — the standalone `row_walk` and `defect_of` are
  **deleted**. Behavior is byte-identical (every effect-row/defect test passes unchanged; fixpoint
  holds). So R and D are no longer parallel walks but projections of one construct *in the compiler*,
  not just in `unified.ax`. Usage **U** (per-variable) and phase **Φ** (per-site) stay their own
  checks — they are not per-body accumulations, so folding them in would be unsound, not a collapse.
- **Corpus-checked, not proof-checked.** The laws are verified over a deterministic sample corpus
  (like `laws.ax`), which for these total, finite componentwise operations is decisive for the
  representation — but it is a property-test, not an SMT/Lean proof. Promoting the associativity/
  no-coercion statements to a discharged obligation (ADR-0046/0039) is a later step.
- **D is now the real `L × [0,∞]` quantale; Φ is still a miniature.** `D = [L, ε]` where `L` is a
  verification-**strength** lattice (`unverified ⊑ refined ⊑ proven`, composing by **meet** — you are
  only as strong as your weakest part) and `ε` is the coherence defect in `[0,∞]` (⊗ adds, ⊕ maxes,
  `−1 = ∞`). So a **factor of the product grade is itself a product quantale** — the fusion is
  *compositional*, and the **verification-strength** projection (ADR-0001's headline novelty) is now
  a reading of the grade, with the ADR-0059 *derived* projection `q_vstrength = (Φ=spec) ∧ L` tying
  proof-strength to the phase (a `run`-phase term is never a proof). Φ remains `{spec, run}`; the full
  coeffect is the remaining miniature.
- **Standalone module, fixpoint untouched.** `unified.ax` is a standalone algebra module (like
  `laws.ax` / the fa6.2 spike), *not* part of the `artex.ax` compiler unit — so it is not compiled
  into the compiler and the bootstrap fixpoint is unaffected (866 fns, byte-for-byte). (Placing it in
  the unit tripped two canaries — the vis-lint on cross-module non-`pub` refs and the
  gradient-partition on nullary functions; standalone is the correct home for a proof-of-construct.)

## Consequences

- ADR-0059's **primary obligation is discharged for the product representation**: `Q` admits a single
  associative multiplication with a unit that projects onto all four factor-algebras and preserves
  `run ↛ spec`. The unification is coherent as a **product** — its make-or-break law is checked, in
  language, every build.
- The four `fa6` factors — landed this session as separate checks (usage; effects, ADR-0073; Defect,
  ADR-0074; dependency, ADR-0075) — now have a **common home**: one grade of which each is a
  projection. The epic's premise moves from "four cooperating checks" toward "one construct."
- The collapse is now **demonstrated and verified** (one product-walk equals the four separate walks;
  its projections agree with the production checker's verdicts) — so "one construct" is not just an
  algebra but a checked single grade-inference. The remaining step is engineering, not risk.
- **D has been enriched to the real `L × [0,∞]` quantale** — the verification-strength factor is now
  in the grade, composed by meet and gated by the phase. So the "grade carries proof-obligation
  strength" novelty (ADR-0001) is realized as a projection, not just proposed.
- **The production swap is done** (`ugrade.ax`): the two per-body checks R and D are projections of
  one `body_grade` walk in the real compiler, the parallel walks deleted, behavior byte-identical.
- **The laws are now DISCHARGED, not only property-tested** (`examples/unified_laws.ax`): the ε
  factor's bound-soundness — what justifies `ug_seq`'s defect accumulation over *all* integers —
  is a machine-checked refinement, proved by the self-hosted prover (`lia.ax`, Fourier–Motzkin,
  Z3-free) *and* by host SMT. So ADR-0059's "the composition laws must be VERIFIED before betting the
  core" is satisfied for the unbounded factor (the bounded factors Φ, L stay exhaustively
  corpus-checked, which is decisive for a finite domain).
- **Remaining rungs**: enrich Φ to a full coeffect (the last miniature — arguably its own topic, as
  the phase distinction is essentially binary; a real generalization is multi-stage levels);
  optionally bring per-variable U and per-site Φ under the same grade vocabulary (a representation
  question, not a walk merge); and re-run ADR-0001's prior-art/novelty check on
  "phase-as-a-grade-factor" before any external claim. ADR-0059's open question #1 is answered here;
  #2–#4 remain.
