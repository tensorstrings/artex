---
status: accepted
---

# One-shot continuations by default; multi-shot opt-in; continuation multiplicity is a grade

Effect-handler **Resumption**s are **one-shot/affine by default** — a resumption may be invoked at most once. Multi-shot resumptions (invokable many times) are **opt-in** and accept a runtime cost (boxing / stack-segment copying). **Continuation multiplicity** is not a bolted-on annotation: it is a value on the **Grade** semiring — the *same* graded machinery that tracks resource usage tracks how many times a resumption may run.

## Context

Both proven compile-away strategies for algebraic effects make one-shot the cheap, fully-eliminable case: Koka's generalized evidence passing (Xie & Leijen, ICFP 2021) runs tail-resumptive/one-shot ops in place at constant offset, while multi-shot needs stack-segment copying (~5× slower, fresh resumption per op); Effekt's capability-passing (Schuster et al., ICFP 2020) achieves *full* handler elimination only with **second-class** resumptions. Multi-shot is genuinely needed for backtracking, escaping generators, and — notably — **probabilistic-programming inference** (`sample`/`observe` handlers resume a computation many times), which is one of Artex's headline use cases.

## Decision and rationale

- **One-shot/affine default.** The non-PPL ~95% of code stays fast and compiles away with no runtime control machinery.
- **Multi-shot is expressible, opt-in, and paid-for.** PPL and backtracking remain *native* (first-class in the language, not a foreign embedding) — the deliberate trade is "native but not free" rather than "cheap by default at everyone's expense." Making multi-shot the default would tax all effectful code to subsidize the minority that needs it, and would forfeit full compile-away.
- **Multiplicity as a grade.** "How many times may this resume" is the same shape as QTT-style usage multiplicity (0/1/ω). Reusing the grade semiring keeps multiplicity in the one graded substrate rather than as a separate effect-system feature, and lets the row/grade carry it.

## Consequences

- The compiler can fully eliminate one-shot handlers (evidence-passing where the row is statically known; capability-passing/specialization where handlers are known); multi-shot handlers fall back to a boxed representation.
- PPL code visibly pays for multi-shot. Accepted: the goal is that it is *expressible and native*, not zero-cost. Revisit if PPL ergonomics suffer.
- Soundness obligation: resumption ⨯ resource/interruption interaction (dropped or multiply-invoked continuations causing double-handling or resource leaks) must be handled — cf. de Vilhena & Pottier "soundly handling linearity", Affect (Iris, POPL 2025).
- Open: exact grade semiring values for multiplicity and how they compose with usage grades; whether evidence-passing or capability-passing is Artex's primary lowering. See `memory/artex-effects.md` (run `wrr7xw2kv`).
