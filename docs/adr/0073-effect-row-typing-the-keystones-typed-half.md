---
status: proposed
---

# Effect-row typing: making the keystone a checked type, not just a runtime

**Status: Proposed** — first slice of type-level effects, the tracer bullet `artex-2czn`. Realized
on the native compile path in `compiler/selfhost/parse.ax` (surface) + `typeck.ax` (the checker);
demonstrated by `compiler/examples/effect_rows.ax`. Builds on ADR-0003 (one scoped-label row),
ADR-0008 (rows are labelled by **Operation**s, each with a single **Continuation multiplicity**),
ADR-0045 (the effect *runtime* this now types), and ADR-0071 (native-only surface).

## The gap this closes

The algebraic-effect system is called *the keystone* in the design notes, and it has been fully
**runnable** for some time: `eval.ax` implements `perform`/`resume`/multi-shot/handlers and
`parse.ax` parses `effect`/`handler`/`with`/directed-perform. But on the compile path every effect
operation typed as `TyAny` (`typeck.ax`: `AWith`/`APerform` → dynamic), and the host `typeck.rs`
carried no effect rows at all (`effrow.rs` is only a reentrancy *lint*, ADR-0041). So the **typed
effect row** — the novel mechanism that unifies value/error/capability into one scoped-label row
with deterministic unification — was essentially unbuilt. That left two visible holes:

- the **compilation gradient** (dynamic ↔ typed) had a *cliff*: effectful code could not climb, it
  was stuck at the dynamic pole;
- the **quadruple unification** (ADR-0059) was blocked — its unified binder has the effect-row
  monoid as a factor, and you cannot fuse grade × effects × dependency while effects are `TyAny`.

## Decision

Make a function's **effect row** a checked, type-level object, opt-in and gradual.

**Surface (native-only, ADR-0071).** A function may declare the operations it performs *unhandled*:

```
fn plan(x: i64) -> i64 performs ask, raise { … }
```

`performs op, op` follows the return type / `where` clause. `performs` with no ops (`performs {`)
declares an effect-free surface. Recorded sparsely under `@row:<fn>` — a function with no `performs`
clause gets **no key** and is unchecked, so the row-free selfhost unit adds nothing and the
bootstrap fixpoint (ADR-0033) is unchanged.

**Multiplicity → the error surface.** An operation whose declared resume type is `Never`
(`raise(x) -> Never`) is **multiplicity 0** — a **Failure** (CONTEXT.md). Recorded under `@mz:<op>`.
The row filtered to the mult-0 ops is the function's **error surface**; the checker reads `@mz:` to
classify a violation as an unhandled *failure* vs an unhandled ordinary *effect*.

**Checking (deterministic, no subtyping).** For a function that declares a row, `typeck.ax` infers
the body's row by a structural walk (`row_walk`) that:

- adds an operation when it is performed (a bare op-call or a directed `c.op(..)`);
- unions a *called function's declared row* — transitivity flows through the **declared** contract,
  not by re-inferring callees (so recursion terminates and undeclared callees are a permissive
  Boundary, exactly like a `Dyn` argument);
- **removes** operations discharged by an enclosing `with H { }` / `with c = H { }` (the ops `H`
  handles, read from `@h:H:op`) or a `try { } handle E` (the ops of effect `E`).

The residual escaping row must be ⊆ the declared row; the first operation outside it is a
first-class type error naming the enclosing function and the operation (classified by multiplicity).

## Why these choices

- **Opt-in via `performs`-presence, not a global mode.** This is the same gradual discipline as the
  rest of the language: dynamic code pays nothing, a function that *declares* a row opts into the
  obligation — so the gradient gains **no new cliff** (a function that performs effects without
  declaring is simply unchecked, as before). It also means the fixpoint is untouched: the compiler's
  own source declares no rows.
- **Transitivity through the declared row, not re-inference.** Koka/Effekt-style contracts: a
  callee's advertised row is its interface. This keeps checking local and terminating, and makes the
  permissive edge (an undeclared callee) coincide with the existing dynamic Boundary.
- **`Never` ⇒ mult-0 as the error-surface marker.** Reuses the one true classifier from ADR-0008
  (the row filtered to multiplicity 0 *is* the error surface) rather than inventing a second notion
  of "error effect". The two diagnostics ("unhandled failure" vs "unhandled effect") make the
  multiplicity read load-bearing and observable, not decorative.

## Scope and non-goals (this slice)

- **No row *inference into* undeclared signatures**, no row **polymorphism / row variables**, no
  subtyping. A declared row is checked against the body; that is the whole tracer.
- **No new lowering.** Rows are erased — `effect_rows.ax` compiles and runs identically to the
  untyped version (verified: it returns 15 through native `axc build`).
- **Capabilities are still typed permissively.** `with c = H { }` binds `c` at `TyAny`; only the
  *row* obligation is checked, not capability identity/escape (ADR-0010/0069 remain future work).
- The host stays a differential oracle **only on the shared subset** (ADR-0071): `performs` is
  native-only, so host-parity tests skip these files and the fixpoint + self-hosted checks are the
  gate.

## Consequences

- The keystone is now **load-bearing as a type**, not only at runtime. The gradient's effect cliff
  is gone for any function that opts in: effectful code climbs dynamic → typed like everything else.
- **Unblocks ADR-0059 / `artex-fa6`.** With effects present in the type system, the effect-row
  monoid factor of the unified graded binder is now something real to project onto; `fa6.3` (a
  dependent property in the unified core) is reachable in a way it was not while effects were
  `TyAny`. `artex-fa6.3` now depends on this slice.
- **Next rungs** (filed): row *inference* for undeclared functions; row **polymorphism** (row
  variables) so higher-order code composes; capability-directed rows (tie `c.op` to `c`'s installed
  handler, not just the ambient stack); wiring the row into `ax verify`'s obligations so a mult-0
  Failure surface becomes a checked pre/post (ADR-0003's temporal `(Φμ, Φν)` horizon).

## Amendment (2026-12-24, artex-o9u.2): `main` is closed

Nothing can handle an operation that leaves `main`, so an ordinary operation that `main` performs,
or that the `performs` row of a function it calls declares, must be handled there: `AX0010`
otherwise, with or without a row on `main`. This stays inside the gradual rule of ADR-0089: a callee
with no `performs` clause is not walked, and neither are lambdas, directed performs, row variables
or handler clauses. Those still die named at run time. A Failure (`-> Never`) is exempt, because
ending the program at `main` is its meaning (ADR-0154).
