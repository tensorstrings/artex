<!-- opus-4.8 · 2026-07-12T21:50-0400 (EDT) · context: rh1a slice (b), built directly after slice (a)
     ADR-0089; the higher-order half of effect-row typing. -->
---
status: accepted
---

# Effect-row polymorphism: row variables that forward through higher-order code

Realizes **slice (b)** of `artex-rh1a`, completing the effect-row typing keystone's higher-order
story (the last gap noted in ADR-0073 / `effect-keystone-typed-half-unbuilt`). Before this, an
effectful higher-order function (`map`, `compose`, `twice`) could not be *declared* — it performs
whatever its function argument performs, which no fixed row can express — so it was stuck undeclared
(dynamic). Row variables let it climb.

## Decision

A function may abstract a **function-typed parameter's effect row** as a type parameter (a *row
variable*), and forward it in its own declared row:

```
fn twice[E](f: () -> i64 performs E) -> i64 performs E { f() + f() }
```

**Surface (`parse.ax`).** A parameter type may now be a **function type** `(..) -> T performs E`.
`skip_type` became paren-aware so the param's own `()` no longer terminates the parse at the inner
`)`; `param_type_at` reports such a param as type `"fn"`; and `param_frow_at` captures the row
variable after the param type's `performs`. Row variables per function are recorded **sparsely** under
`@prow:<fn>` → `[[param_index, row_var], ..]` (like `@bounds:`/`@row:`), so a function with no
row-variable parameter gets no key and the row-free selfhost unit — and the bootstrap fixpoint — are
unchanged. Native-only surface (ADR-0071).

**Checking (`ugrade.ax`).**
- The polymorphic function checks against its variable: the declared row `{E}` is opaque, so a body
  performing only through `f()` (or nothing) satisfies it, while performing a *concrete* op outside
  the row is still rejected.
- **Call-site instantiation.** When a callee has `@prow`, `ug_call_leaf` instantiates its declared row
  (`ug_row_inst`): each row variable is replaced by the **effect row of the matching argument**
  (`ug_arg_row` — a lambda's body row, a bare fn-name's declared/inferred row, else the argument's own
  row, reusing slice-(a)'s `irow_walk`); concrete ops are kept, minus the ambient handled set. So
  `twice(fn() => ask())` contributes exactly `{ask}`, and under `with Cpu { .. }` it contributes `{}`.
  A monomorphic callee (no `@prow`) keeps the plain declared row — fixpoint-neutral.

Deterministic, scoped-label, **no subtyping** — consistent with ADR-0003/0073.

## Consequences

- Higher-order effectful code can now **climb the gradient**: `twice`/`map`/`compose` are declarable
  and their callers stay precise. Verified end-to-end on the shipped native `axc` and by
  `self_hosted_row_polymorphism_rh1a_b`: the polymorphic fn parses + typechecks; a caller passing an
  `ask`-performing lambda **typechecks iff it declares/handles `ask`**, and the rejection names the
  **instantiated** op `ask` (not the variable `E`); a pure argument forwards nothing; a handled
  argument is discharged. Gates: lib 360/0, integration green, fixpoint byte-for-byte (seed re-blessed).
- Instantiation is wired into the **enforcement** walk (`ug_call_leaf`); the slice-(a) advisory deep
  walk (`irow_call`) did not yet instantiate, so a *surfaced* deep row through a polymorphic call could
  still show the variable — advisory-only imprecision, not an enforcement gap. **Resolved in ADR-0092**
  (`irow_call` now instantiates via the same `ug_row_inst`).
- **Shared variables across parameters work**: one row variable labelling several parameters
  (`compose[E](f: ..E, g: ..E)`) forwards the **union** of all its arguments' rows — instantiation
  iterates every `@prow` entry bound to the variable, not just the first (`ug_var_rows`). Verified e2e
  on `axc` and by `self_hosted_row_polymorphism_rh1a_b` (a pure `f` + an `ask`-performing `g` requires
  the caller to account for `ask`).
- Nested row polymorphism (a row variable instantiated by *another* polymorphic call) and the slice-(a)
  advisory walk instantiating too are **resolved in ADR-0092** (nesting held with no enforcement change;
  the advisory walk now instantiates). Still future: directional row *unification*/subsumption beyond
  forward union. The covered shape is single- and shared-variable forwarding and its nesting — the
  common `map`/`compose`/`twice` case.

Cross-references: ADR-0089 (slice (a) — gradual inference; `irow_walk` reused here), ADR-0073 (the
row-typing tracer this completes), ADR-0076 (the unified grade `ug_call_leaf` feeds), ADR-0071
(native-only surface), `artex-rh1a` / `artex-rh1a.1`.
