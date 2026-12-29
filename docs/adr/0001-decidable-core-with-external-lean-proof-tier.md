---
status: accepted
---

# Decidable indexed-refinement Core, with full dependency via promotion to an external Lean proof tier

> **Changed by [ADR-0257](0257-the-kernel-reaches-leans-strength.md) (2026-12-29):** hard proofs are checked by a kernel in Artex. Lean checks behind it. The decidable core stays.

> **Amended by [ADR-0039](0039-prover-agnostic-vc-ir-with-a-discharger-lattice.md):** Promotion's
> target is widened from "a Lean term" to a **prover-neutral VC IR** with a modality-classified
> discharger set (SMT/Lean universal; ZK existential, at a Cast). Lean stays the default universal
> backend; this ADR's Core/Promotion semantics are otherwise unchanged.

> **Partially superseded by [ADR-0054](0054-native-proof-tier-trusted-kernel-checker-boundary.md)
> (proposed):** the proof tier's *external-Lean-only* stance is revised toward a native,
> self-hosted kernel checker; the decidable-Core half of this ADR stands.

Artex's bottom type system (the **Core**) is **decidable**: values may appear in types only as **Index**es from restricted decidable domains (e.g. `Nat` tensor shapes, **Quantale** grade elements) plus SMT-checked refinement predicates. It deliberately contains **no full dependent types**. Deep obligations that SMT cannot discharge are **Promoted** — a one-way, shared-vocabulary handoff — to an **external Lean proof tier**, rather than proved inside Artex's own kernel. Graduality and the everyday dynamic→typed gradient live entirely in the Core; the proof tier is a separate, pure, non-gradual layer.

## Considered options

- **(a) Decidable indexed-refinement Core + external Lean proof tier (chosen).**
- **(b) Native dependent bottom** — Artex's own kernel is dependently typed (Lean/Agda-shaped), undecidable, with tactics built in.
- **(c) Simply-typed + refinements only** — rejected immediately: cannot even type `Tensor[_, [N,3]]` (needs value indices), so it can't express Artex's numeric core or **Defect bound**s.

## Why (a) over (b)

Two proven results from the type-theory literature make a native dependent bottom actively costly, and both are *avoided for free* by keeping the deep proof tier external:

- **Fire Triangle of Graduality** (Lennon-Bertrand, Maillard, Tabareau & Tanter, TOPLAS 2022): no type theory can simultaneously have graduality, normalization, and conservativity/universe-closure — "no costless way to combine gradual typing with dependent types." A native dependent **and** gradual kernel must sacrifice one.
- **Wildcard trivialization** (GRIP, Maillard et al., ICFP 2022): a gradual *dependent* theory is logically unsound as a proof assistant — `error`/unknown terms inhabit every type, proving any theorem — unless stratified into an impure gradual sort and a pure non-gradual sort.

If the deep proof tier is **external Lean** (already normalizing, consistent, non-gradual), Artex's kernel never becomes a gradual dependent type theory, so it never has to make a Fire-Triangle sacrifice or perform GRIP stratification internally. The hard problems become Lean's already-solved problems. Option (b) would force Artex to solve both *and* build a trustworthy dependent kernel from scratch — explicitly out of scope.

This is the **same gradient discipline** used elsewhere in Artex (dynamic→typed, boxed→unboxed, CPU→exotic): decidable and fast by default, with full power reached by an explicit, opt-in descent — here, **Promotion** to Lean.

## Consequences

- The gradient is sound to build at the refinement/index tiers using proven gradual-guarantee machinery (Lehmann & Tanter POPL 2017; Vazou et al. OOPSLA 2018 — *use the redesigned-for-soundness lift, the naive AGT lift is unsound*; GDTL/GrInd for the technique of **approximate normalization** = total-but-approximate compile-time normalization + exact-but-may-diverge runtime, the lever for Artex's compile/runtime split).
- **Verification is opt-in and never mandatory** — unverified code runs; a SciPy-port pays zero verification tax.
- **Design for SMT instability from day one** (proof caching, explicit hints, fuel/instantiation limits): empirically, pure-SMT proofs succeed 0–53% across solver seeds vs 100% with tactic canonicalization (Meta-F*, ESOP 2019).
- **Promotion is a static, marker-based, shared-VC handoff** (modeled on Meta-F*'s SMT+tactic division of labor and Trellys/Zombie **PCCθ**'s per-term classifier with one-way `A@θ` promotion) — **not** a smooth **Cast** across a gradual dependent boundary, and not dynamic runtime tier-escalation.
- **Novelty (confirmed, run `wugeidq2z`):** a **Grade indexing verification level / proof-obligation strength** has *no prior art* — all graded/quantitative grades index resource use (QTT usage/erasure, Fuzz sensitivity, coeffect context). A **quantale carrying a defect/ε bound** is partially anticipated (Dahlqvist & Neves' V-equations, MFPS 2023; Quantitative Equational Logic, Bacci et al.) but only on equations/propositions, *never in a type's grade*. So Artex's fusion ("the grade carries proof obligation + a quantale defect bound") is genuinely novel; closest baseline to position against is Dahlqvist & Neves (who keep semiring-grade and quantale-equation *separate* — Artex fuses them). New open risk: a possible categorical/substitution obstruction to one quantale serving *both* roles — verify before betting the core on it.
- **L3 temporal verification (runs `wpg0el41h`, `wgvckks01`):** two-tier and better-supported than first thought. **Primary path is precedented:** temporal safety+liveness can be carried *as effects* on the row — `(Φμ, Φν)` least/greatest-fixpoint predicates over finite/infinite event sequences — and **discharged by the same CHC/SMT constraint solvers as L1 refinement types** (Nanjo, Unno, Koskinen & Terauchi, LICS 2018; Kobayashi et al., SAS 2019 → Mu-Arithmetic → CHC). So L1 and L3 are one constraint-solving substrate, not two backends — the core "one gradient" claim holds for temporal too. **Secondary path** (for protocol/concurrency-shaped properties): extract a behavioural model and model-check (Scalas & Yoshida POPL 2019 + mCRL2; the proposed pluggable mCRL2 + TLA+/Quint merge) — *unconfirmed* (Part B not verified; only the mCRL2 leg is precedented for type-system integration).
- Full cited reports + caveats: `memory/artex-verification.md` (runs `wful42naw`, `wpg0el41h`, `wugeidq2z`).
