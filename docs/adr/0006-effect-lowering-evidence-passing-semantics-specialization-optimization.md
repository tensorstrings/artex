---
status: accepted
---

# Effect lowering: evidence-passing is the one semantics; capability-passing specialization is a grade-directed optimization

Artex's **Handler**s compile away (no runtime effect monad). The canonical lowering *and semantics* is **generalized evidence-passing** (Koka; Xie & Leijen, ICFP 2021): one scheme covering the whole continuation-multiplicity grade — `0/1` run in place, `ω` (multi-shot / PPL) via the multi-prompt monad + stack-segment copying, first-class resumptions via boxing — needing no special runtime and targeting all three backends uniformly. **Effekt-style capability-passing + specialization** (Schuster, Brachthäuser & Ostermann, ICFP 2020) is adopted **not as a rival translation but as an optimization** — partial evaluation of the evidence-passing form where the evidence is statically known — applied exactly where the **Grade** permits. The optimization selector is *read off the grade*, so this decision is a corollary of ADR-0002 / 0003 / 0005, not an independent axis.

## Considered options

- **(a) Evidence-passing only (Koka)** — one general scheme, but leaves Effekt's 150×–409× specialization wins on the table for the hot numeric path.
- **(b) Capability-passing only (Effekt)** — maximal specialization, but requires second-class capabilities/resumptions language-wide and doesn't natively cover multi-shot / first-class resumptions (Artex's PPL headline) without boxing retrofits.
- **(c) Naïve hybrid** — two coequal translations (capability-passing where the row is static, evidence-passing elsewhere). Rejected framing: a hard interop seam at every boundary between specialized and boxed regions, and two separate soundness stories.
- **(d) One semantics + specialization optimization (chosen)** — evidence-passing is canonical; specialization is a sound *refinement* applied where the grade allows.

## Decision and rationale

- **Evidence-passing is the meaning of a Handler.** It already spans the multiplicity grade committed in ADR-0002, so the general case — including multi-shot PPL — is covered by the canonical scheme, not bolted on.
- **Specialization is an optimization, not a second semantics.** Effekt-grade direct-call performance is sought as *partial evaluation* of the evidence-passing form. This keeps one soundness story (prove the general scheme; prove specialization is a sound refinement) and turns the dreaded hybrid "seam" into **boxing up to the general representation at a multiplicity-grade change** — already a **Boundary** in Artex, not a new mechanism.
- **The selector is the grade.** Specialize iff (a) the relevant row labels are statically known, (b) multiplicity ≤ 1, and (c) capabilities are used second-class in that scope. No second-class restriction is imposed on the *surface* language; second-classness is an optimizer-side *condition*, and boxing is the fallback.
- **V is the canonical beneficiary.** V is a static-identity capability (ADR-0005) and usually one-shot, so V-graded operations always meet the specialization condition → zero residual dispatch in the numeric core. This is the MVP performance thesis (`artex-7uh`: typed `Array[f32,N]` → SIMD with no handler overhead).

## Consequences

- **Specialization may be tier-adaptive.** The interpreter / JIT tiers can emit the general evidence-passing form cheaply; the AOT (and hot JIT) tier applies specialization where the grade permits. Same semantics, more optimization as code runs hotter — consistent with Artex's gradient identity.
- **Open empirical risk → spike.** Whether Effekt's full 150×–409× wins are recoverable *purely as partial-evaluation of evidence-passing* (vs genuinely needing Effekt's distinct iterated-CPS translation) is unproven. If not fully recoverable, we are pushed back toward a true two-translation hot path (option (c)'s seam cost). Filed as a spike; gates the numeric-core performance story before `artex-7uh` leans on it.
  - **Spike result (artex-wk0.9, 2026-07-06): recoverable — no second translation needed.** The
    partial evaluator (`src/evspike.rs`) rewrites statically-eligible tail-resumptive regions so
    performs become inlined clause bodies and the install disappears; the residual region is
    effect-free and **classifies into the -O3 scalar JIT**. Fold-proof hot loop (modular-multiply
    dependence chain, scaling-verified): capture VM 483 ms → specialized on the *same* VM 71 ms
    (**6.8×**, the pure strategy delta) → specialized native **911 µs (530×)** — inside/above
    Effekt's band. When the residual math is foldable, LLVM closes the whole loop (~84,000× on a
    constant-`ask` countdown) — upside the capture scheme can never see. Option (c)'s seam is not
    needed; the seam is subsumed by "specialized regions reach the scalar Boundary". Coverage
    boundary of the spike: lexically-local performs only — cross-function performs need evidence
    *parameters* (the general scheme), the next rung.
- **Soundness obligation carried over** (ADR-0002): dropped / multiply-invoked continuations × resource/interruption (double-handling, leaks) must be sound in the general scheme; specialization inherits it. (Tracked by `artex-l5p`.)
- **Feeds `artex-e3w`:** the "provided vs performed" capability marker and the exact multiplicity-semiring values interact with where specialization fires.
