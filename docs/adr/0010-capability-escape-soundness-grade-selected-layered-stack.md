---
status: accepted
---

# Capability escape soundness: a grade-selected layered stack

A first-class **Capability** must never be used after its **Handler**'s scope ends (use-after-handler-exit — the dual of an escaping multi-shot resumption). Escape soundness is delivered not by one mechanism but by a **layered stack selected by the Grade and gradient position**: a static **scope-tag** in the typed region, a runtime prompt-liveness trap at the **Cast** **Boundary**, and (as the committed end-state) full modal effect types — with the **Grade** choosing the layer, the same *grade-as-universal-selector* pattern used across ADRs 0005/0006/0008/0009.

## Context

ADR-0009 reified Capabilities (a first-class handle to an installed Handler instance) and left escape soundness open. The escape-soundness spike (`docs/spikes/artex-vd6-capability-escape-soundness.md`) found the load-bearing distinction: there are **two** obligations needing **different** machinery — **E2** (multiplicity: *how many times* a capability/resumption is used) and **E1** (frame-liveness: *when/where* — is its **Handler** still on the stack). **Grades natively express E2 but not E1; sealing gives unforgeability, not lifetime.** So "graded + sealed" alone is unsound for the first-class cases (a `lin` capability used *exactly once* still crashes if that one use lands after its handler returned).

## Decision and rationale

- **Escape-safety is a grade-selected layered stack riding the gradient, not a single mechanism.** Three layers, with the **Grade** + gradient position selecting which applies:
  1. **Runtime prompt-liveness trap** — the dynamic fallback (a stack/evidence check that the capability's prompt is still installed).
  2. **Static scope-tag `Cap[H, s]`** — boxing-grade region tracking (System C "Effects, Capabilities, and Boxes", Coq-proven); instance-directed use requires `s` statically live.
  3. **Full modal effect types** (MET) — the ergonomic ceiling.
- **All three are the committed end-state; the build order is forced.** Layers 1 & 2 first; layer 3 last, because 2's box/unbox core *is* the floor of 3 — the modality is a **conservative extension** that adds typeable programs without breaking layer-2 code. (You cannot build 3 without 2.)
- **The selector mapping** (grade-as-universal-selector, one notch over):
  - **second-class / anonymous default** (ADR-0009) → no escape machinery and *cannot* escape (never a value).
  - **`ghost`** Capability → erased, no runtime use → escape is vacuously free.
  - **`lin`/`aff`/default, first-class, in the typed world** → static **scope-tag**; use requires the scope live, and **ancestor-escape is permitted** (Kiselyov–Shan: regions nest, lifetimes needn't) so "return a configured handler" (the DI / plugin use case) type-checks.
  - **any Capability crossing a Cast** → the static `s` erases → the **runtime trap** takes over.
- **Pay-as-you-go surface.** The scope-tag `s` is **inferred** (you write `Cap[H]`); modal annotations appear **only at reification sites** (`box`/`unbox`, i.e. `with h = H { }` install and instance-directed `h.op`); the anonymous default carries **zero** machinery. The common case (code that never reifies a capability) is syntactically unchanged — the machinery's visibility tracks the feature's use, like `gr[*]`'s weight tracks multi-shot's.
- **Decidability preserved.** The scope-tag + modal layer stays inside the decidable **Core** (ADR-0001) — a region/modal discipline decidable via bidirectional elaboration (MET), *not* dependent types; consistent with ADR-0005's scoped + terminating resolution.
- **Trap classification follows the Boundary thesis** (ADR-0004 taxonomy):
  - **typed world** — out-of-scope use is a **compile-time type error** (the scope-tag); it never reaches runtime.
  - **across a Cast** — an out-of-scope use from dynamic/untrusted code is a **recoverable Failure** the trusted host catches (a sibling of `CastFail` — but see ADR-0069: the trap is the `Unhandled` variant, fired at the *use* site, not `CastFail` at the cast site), **not** a process **Panic** — so untrusted code has no crash/DoS vector. This extends the Cast's role of "localize unsoundness to the Boundary" from *type*-unsoundness to *temporal* (capability-lifetime) unsoundness.
  - **Panic** remains only for the should-be-impossible residual.
- **The resumption is the dual.** A reified **Resumption** is a capability-like value; resumption escape (the multi-shot/`artex-l5p` concern) reuses the **same** scope-tag + multiplicity-grade machinery. One mechanism governs both — justified because multiplicity is precisely the property that decides whether modular reasoning survives (de Vilhena–Pottier).

## Consequences

- **Grades are necessary but not sufficient** — never treat `lin`/`aff` as a standalone escape license; pair with the scope-tag (typed) or the runtime trap (across a Cast). `ghost` is the only grade exempt from a frame-liveness witness.
- The bidirectional typechecker (`artex-5cw`) gains scope-tag region inference; the boundary runtime gains the prompt-liveness trap → boundary-`Failure`.
- **The Cast-boundary trap is genuinely novel** — no surveyed system handles capability escape across a dynamic↔typed trust boundary, because none has one. It is the decisive reason the stack cannot be static-only.
- Open / follow-up (`artex-vd6` impl, `artex-l5p` soundness): the MET internals for layer 3 (absolute vs relative modalities); ~~the runtime trap's exact representation~~ — **resolved by ADR-0069**: reuse `BoundaryError::Unhandled` (use-site/temporal), and across a Cast only E1 (frame-liveness) transports while E2 (multiplicity) does not; the shared resumption/capability soundness proof.
- Decisive sources: Brachthäuser et al., *Effects, Capabilities, and Boxes* (OOPSLA 2022) — boxing (layer 2); Tang et al., *Modal Effect Types* (OOPSLA 2025) — layer 3; de Vilhena & Pottier (POPL 2021) — multiplicity as the reasoning-preservation property; Kiselyov & Shan (Haskell 2008) — ancestor-escape.
