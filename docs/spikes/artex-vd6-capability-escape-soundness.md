# Spike (vd6) — escape soundness for first-class capabilities

**Result: grades cover "how many times" (E2) but NOT "when" (E1); sealing gives unforgeability, not lifetime. Artex needs a hybrid — graded + a lightweight scope-tag (boxing-grade, NOT a full modality) + a gated runtime trap at the Cast boundary.** Informs `artex-vd6` and ADR-0009. Confidence ≈ 0.8.

## The bug everything must rule out

A capability captured into a value that outlives its handler, then invoked when the handler is off the stack (System C's `try { exc => return (() => exc.throw("Unsound!")) }`; Koka's escaped named handler; OCaml-5 `Effect.Unhandled`). It is the **dual of an escaping multi-shot resumption** — both governed by "the prompt must be on the stack when the bound capability is used." Two sub-obligations, requiring *different* machinery:

- **E1 — handler-frame liveness:** the capability's prompt must still be live. A *scope* property.
- **E2 — resumption multiplicity:** invoked the right number of times. A *count* property.

**Grades natively express E2; they do NOT express E1.** This is the spine of the finding.

## Why graded + sealed is insufficient alone

A `lin` capability used *exactly once* still crashes if that one use is *after* the handler returns — the grade is satisfied, soundness isn't. Linearity constrains count, not lifetime (Austral confirms: it has linear capabilities and *still* needs regions/borrowing). Sealing prevents *forgery* (the ocap/authority axis), not use-after-exit (a temporal axis) — orthogonal; you need both.

### Each Artex grade → escape behaviour it should permit
- **`ghost` (gr[0], erased):** never invoked at runtime → escape vacuously safe, permit freely.
- **`aff` (gr[0..1]) / `lin` (gr[1]):** strongest *multiplicity* guarantee but says nothing about *when* — permit escape only with an E1 witness (boxed-with-live-capabilities or scope-tagged); the single use must land in the handler's extent.
- **`ω` (default ambient / second-class):** never reified, never a value → can't escape, sound by construction (the `with H {}` default).

## Taxonomy of escape-prevention (and what transfers)

| strategy | E1 | E2 | permits return/store | new machinery | runtime |
|---|---|---|---|---|---|
| second-class (Effekt) | ✅ forbids forming it | ✅ | ✗ | second-class category | none |
| **boxing (System C)** | ✅ unbox needs scope | via grades | ✅ but inert outside | capability-set at box sites | none |
| modal effect types | ✅ | via grades | ✅ incl. into data types | full MTT modal system | none |
| region / rank-2 (`runST`, Koka scoped) | ✅ | ✗ | ✅ to *ancestor* scope | rank-2 + region var | none |
| linear/affine (Affect, Austral) | ✗ (only with a region) | ✅ | ✅ but wrong-*time* use possible | substructural (Artex has it) | flag if dynamic |
| runtime trap (OCaml 5) | ✅ dynamically | ✅ dynamically | ✅ | none | prompt-check + flag |

## Recommendation: graded + scope-tag + boundary trap

1. **Grades carry multiplicity (E2) program-wide** — the existing `lin`/`aff`/`ghost`/`ω` semiring, shared with continuation-multiplicity (sound per de Vilhena–Pottier: *multiplicity is the property that decides whether modular reasoning survives* — one-shot preserves the SL bind/frame rule, multi-shot breaks it).
2. **A scope/region tag on sealed first-class capabilities carries frame-liveness (E1) in the typed world** — `Cap[H, s] @ grade`; instance-directed `h.op(args)` requires `s` statically live. This is **boxing-grade machinery (Coq-proven in System C), NOT a full modality** — no mode theory. It must allow **ancestor-escape** (Kiselyov–Shan: regions nest, lifetimes needn't) or it needlessly forbids the headline DI "return a configured handler" use case.
3. **A gated runtime prompt-liveness trap at the Cast boundary** — *novel territory: no surveyed system handles capability escape across a dynamic↔typed trust boundary.* When a sealed capability crosses a Cast, the static `s` is erased/unenforceable, so attach a runtime prompt-presence check + one-shot flag to the sealed handle → out-of-scope invocation **Panics** instead of corrupting. Sealing makes the trap unforgeable. You pay the runtime check *only* where static reasoning was surrendered — exactly the gradient's philosophy ("proof is one more thing a grade carries; the Cast re-checks dynamically").

**Side-conditions:** never treat `lin`/`aff` as a standalone escape license; `ghost` is the only grade exempt from an E1 witness; the scope-tag must support ancestor-escape. **Merits its own ADR**, cross-linked to ADR-0009 and the multi-shot work (shares the semiring), because it adds a *new type-level component* (scope-tag) + a *new runtime obligation* (boundary trap) — neither a corollary of resumption handling.

## Adversarial checks

- **Needlessly forbidden if strict-nesting:** a DI container returning a configured `Cap[Log,s] @ aff` to its caller is *safe* but rejected under naive `runST` nesting → mitigated by the Kiselyov–Shan ancestor-escape rule (load-bearing).
- **Escapes safely under graded+modal but shouldn't:** a `lin` capability cast to an untrusted plugin that returns immediately but stashes it and invokes it next tick — grade satisfied, sealing satisfied, static `s` erased at the Cast → caught *only* by the boundary runtime-trap. This single case is the decisive argument that Artex **cannot ship graded-only or even graded+modal** — the Cast forces a runtime component.

## Key sources

- **Brachthäuser, Schuster, Lee & Boruch-Gruszecki, *Effects, Capabilities, and Boxes*, OOPSLA 2022** — *decisive*: starts from the exact second-class default ADR-0009 chose, exhibits the escape program, gives a Coq-proven boxing mechanism that safely permits first-class escape without a full modality.
- de Vilhena & Pottier, *A Separation Logic for Effect Handlers*, POPL 2021 (+ *Affect*, POPL 2025) — multiplicity is the reasoning-preservation property.
- Tang et al., *Modal Effect Types*, OOPSLA 2025 (arXiv:2407.11816) — the heavier modality if the *ergonomic* win is later wanted.
- Xie, Cong, Ikemori & Leijen, *First-Class Names for Effect Handlers*, OOPSLA 2022 — scoped handlers + the unscoped runtime-trap (and its koka #356 implementation gap).
- Kiselyov & Shan, *Lightweight Monadic Regions*, Haskell 2008; Borretti, *Austral* (linear capabilities + region borrowing); OCaml 5 `Effect`.
