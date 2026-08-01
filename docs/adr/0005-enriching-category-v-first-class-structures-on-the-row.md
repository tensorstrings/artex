---
status: accepted
---

# Enriching category V: first-class structures with scoped-implicit resolution carried on the effect row

The swappable **Enriching category V** is supplied as a **first-class structure** — a value (module / dependent record) bundling carrier + operations + law-evidence — instantiated by explicit functor application. Ordinary use rides on a **scoped implicit-elaboration layer** that *desugars into* that explicit application, so there is **one semantics with two surfaces**. Resolution is **scoped, not globally coherent**: many V coexist over the same types, and the implicit V is drawn from the computation's **Effect row as a (static-identity) capability** rather than a global per-type instance table. The explicit form (`using V; …`) is always reachable.

## Considered options

- **(a) Pure ML-style functors** — V is always an explicitly passed value. Decidable, multiple V coexist trivially; but **viral**: every graded signature and call site threads V — brutal for the graded numeric core where every `Array` op carries a grade.
- **(b) Haskell-style global-coherence typeclasses** — clean call sites via one canonical instance per type. But global per-type coherence **structurally forbids** coexisting CPU/TPU cost quantales over the *same* `Array[f32,N]` (forces newtype-per-target — the "silent reinterpretation" friction the value model already rejects), and global overlap resolution is where decidability frays.
- **(a)+(b) combo (chosen)** — first-class-structure substrate (the semantics) + scoped implicit elaboration (the sugar), with the implicit V resolved from the Effect row.

## Why the combo, resolved on the row

- **Coexisting / compositional V is the central use case.** The same `Array[f32,N]` must be enriched under different cost quantales simultaneously (per-hardware: CPU/TPU/photonic), and the **Grade** is itself a *product* quantale `L × [0,∞]` — a strength lattice × an ε-metric line (spike `artex-8rw`). Global per-type coherence (b) fights both; first-class structures compose and coexist for free.
- **Scoped, not global, keeps the Core decidable** (ADR-0001). Resolution is a local, terminating search over in-scope capabilities, not a global instance table with overlap. This is the precise technical reason it is *not* "typeclasses again."
- **Resolving V as a capability reuses the unified Effect row** (ADR-0003) instead of adding a second ambient mechanism. A `with V { … }` region is sugar for installing a **Handler** that provides the V capability. V-flow and effect-flow become the same mechanism — which pins V-lowering to `artex-dcy` (evidence- vs capability-passing): **how V is lowered *is* how effects are lowered.**
- **Laws ride along as proof-evidence fields** of the structure (a dependent record), dischargeable on the **Verification** gradient and **Promotion**-able to Lean. This is the exact sense in which the Haskell "ode" survives *at the type level* (the law-bearing structure) while OCaml's functor provides instantiation and scoping.

## Consequences

- **V's identity is static even when its operations are runtime values.** V appears in types (`@ cost(V)`), so the *provider chosen* must be compile-time-determined: V is a special **static-identity capability** on the row. (Open wart to watch: a type-level citizen on an otherwise runtime-flavored row — revisit if it complicates row unification.)
- **Implicit resolution must be constrained to stay decidable** — no overlapping instances, terminating search — per ADR-0001. A hard constraint on the elaboration layer, not a preference.
- **The desugaring must be specified precisely**, and the formatter / error messages must make "which V resolved here?" legible — the standing cost of two surfaces for one mechanism. (Feeds `artex-8w5` surface syntax.)
- **Bidirectional checking**: V-resolution is an elaboration step folded into checking, consistent with the bidirectional (not global-HM) discipline.
- **Directly gates `artex-dcy`** (effect lowering) and informs `artex-8w5` (surface syntax for `using` / `with` / grade annotations).
