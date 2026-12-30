<!-- opus-4.8 · 2026-07-12T21:30-0400 (EDT) · context: rh1a slice (a), the gradual resolution of the
     undeclared-callee fork, decided in-session against VISION.md §2.1 (no-cliff). -->
---
status: accepted; the gradual rule replaced by ADR-0296
---

> **Replaced in part by [ADR-0296](0296-the-row-of-every-function-is-derived.md)** (2026-12-30): a call of a function without a row now counts, for
> callers with a row and for `main`. `performs` stays optional, and the inferred row is no longer only advice.

# Effect-row inference for undeclared callees: gradual, advisory, no cliff

Realizes **slice (a)** of `artex-rh1a` (row inference for undeclared fns). It resolves a genuine
design fork about what "no `performs` clause" *means* at the typed↔dynamic boundary, and adds the
inference machinery that surfaces a function's complete effect row without ever forcing a cliff.

## The fork

The row checker (ADR-0073) is opt-in and gradual: a function with no `performs` clause is unchecked.
The enforcement walk (`ugrade.ax::body_grade`, the R projection of the unified grade — ADR-0076)
propagates a callee's row only when the callee **declares** one; a call to an **undeclared** helper
contributes nothing. So when a declared caller calls an undeclared helper that performs an unhandled
op, that op is invisible to the caller's row check. Two readings of "fix this":

- **(B) infer-and-enforce** — infer the undeclared helper's row and propagate it into the declared
  caller's check. Sound, but a **cliff**: to put `performs` on one function you must account for its
  entire transitive callee tree.
- **(A) gradual** — treat the undeclared boundary as an unknown row `⋆`: don't reject it (the effect
  runtime's `Unhandled` is the runtime discharge), and instead **surface** the inferred row as
  climbing guidance. Fully consistent with the dynamic↔static gradient.

## Decision

**Resolve gradual (A).** *No-cliff* is the load-bearing invariant of the whole language
(VISION.md §2.1); enforcing undeclared-callee rows would reintroduce the cliff the row typing exists
to remove. Concretely:

1. **Enforcement is unchanged and byte-identical.** `body_grade` / `fn_escaping` / `row_reason` still
   propagate rows only through *declared* callees. An undeclared callee stays a gradual hole for the
   gate; the self-compile fixpoint is untouched (the selfhost unit declares no rows).
2. **A separate, advisory deep inference surfaces the complete row.** `ugrade.ax::body_row_deep` (a
   row-only walk — no ε, so no arithmetic) mirrors `body_grade`'s R projection but **recurses through
   undeclared user-fn callees** (coinductively `seen`-guarded), so it reports every op a function can
   actually perform, including via unchecked helpers. Exposed as `typeck.ax::inferred_row_of` /
   `inferred_row_str`.
3. **The deep row is advisory only** — it guides climbing (and is the substrate row polymorphism's
   call-site row lookup will reuse), and it never feeds the enforcement gate. Kept out of the fused
   walk deliberately, so enforcement cannot silently become eager.
4. **Eager enforcement (B) is reserved as a future opt-in `strict` mode.** Climbing (declaring the
   helper's row) already reaches full soundness through the existing declared-callee propagation, so
   B is the *top* of the gradient, not the default.
5. **Verifiers/optimizers must treat the `⋆` hole pessimistically** (may-perform-anything), the dual
   of the checker's optimism — tracked separately (`artex-r3ui`).

## Consequences

- Verified end-to-end on the shipped native `axc`: a declared `f performs {}` calling an undeclared
  helper that performs `raise` **checks `ok`** (no cliff); making the helper *declare* `raise` makes
  `f` **fail** (`unhandled failure raise not in declared effect row`) — enforcement through declared
  callees is intact (`self_hosted_effect_row_inference_gradual_rh1a`; gates: lib 359/0, integration
  green, fixpoint byte-for-byte, shipped `axc` 0 `ax_eff`).
- The inferred-row surface (`inferred_row_str`) is queryable now; wiring it into `axc check` as a
  non-fatal hint needs a warnings channel the checker does not yet have (it is strictly pass/fail) —
  filed as follow-up.
- **This is slice (a).** Slice (b) — **row polymorphism** (row variables in declared polymorphic
  signatures so `map`/`compose` forward a function-argument's row) — is independent of this fork and
  is the larger higher-order win; it needs function-typed-param parsing (`parse.ax`) plus row-variable
  representation and call-site instantiation, and reuses this deep inference for the call-site lookup.

Two implementation gotchas hit and recorded (`bd memories selfhost-flat-namespace-collision`): the
selfhost modules share a **flat fn namespace** (a new helper named `join_ops` shadowed `llvm.ax`'s
operand formatter, silently emitting type-less `@ax_ctor` args → 5 native-codegen tests failed while
all typeck tests passed); and the Rust-host interpreter has **no `Bool == Bool`** (negate by branching,
never `x == false`).

Cross-references: ADR-0073 (the row-typing tracer this extends), ADR-0076 (the unified grade whose R
projection `body_grade` is), VISION.md §2.1/§5 (no-cliff; the fork as a microcosm), `artex-rh1a`
(slice b: row polymorphism), `artex-r3ui` (pessimistic `⋆` in verification).
