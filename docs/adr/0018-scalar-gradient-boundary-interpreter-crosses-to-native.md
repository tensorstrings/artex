---
status: accepted
---

# The scalar gradient Boundary: the interpreter crosses a Cast to native code

The dynamic-tier interpreter now **crosses the gradient Boundary** to call compiled
scalar functions: a `Call` to an `is_scalar` (`i64`/`Bool`) function dispatches to its
**native** (MLIR-lowered, JIT'd) compilation instead of interpreting its body. The same
seam the array kernels already used (`TypedRegion`) carries the scalar core. One program
can now span both Poles — a dynamic caller, a compiled callee, meeting at a Cast.

## Context

Two Poles existed in isolation: the dynamic-tier interpreter (`runtime.rs`, runs
everything, incl. the whole self-hosted front end) and the native scalar core
(`scalar.rs`, ADR-0017, JIT-executes `i64`/`Bool` functions). They did not yet *meet* —
nothing let interpreted code call compiled code as one program. But the dynamic↔compiled
gradient is Artex's founding thesis (CONTEXT: *Gradient / Pole / Boundary / Cast*), and
spanning it is an explicit target of the feature set — not an afterthought.

The machinery for crossing already existed for the `Array[f32,N]` kernels: the
interpreter dispatches a `Call` to an `is_typed_region()` function through
`TypedRegion::invoke`, marshalling values across the Boundary. The scalar Boundary is the
*same pattern*, one notch wider.

## Decision

- **`TypedRegion` grows `invoke_scalar(name, &[i64]) -> i64`**, with a default that
  returns `Unbound` (no kernel). `JitRegion` overrides it: it lowers *all* `is_scalar`
  functions into one module (so cross-calls/mutual recursion resolve, per artex-xpg),
  JITs them, and dispatches `invoke_scalar` by arity to the `_mlir_ciface_<name>` symbol.
- **The interpreter's `Call` dispatch gains a scalar arm**: for an `is_scalar` callee it
  evaluates the args, marshals them dyn→`i64` (`Int` as itself, `Bool` as 0/1 — the
  Cast), calls `region.invoke_scalar`, and **widens the `i64` result back by the declared
  return type** (`Bool` → `Bool(r != 0)`, else `Int`). This marshalling *is* the Cast at
  the Boundary.
- **No kernel ⇒ fall back to interpreting** the body. If `invoke_scalar` returns
  `Unbound` (the region has no compiled version — e.g. the scalar set didn't lower as a
  whole, or a plain interpreter with the default impl), the dynamic tier runs the
  function itself. This is the gradient made concrete: *the same source has the same
  meaning at either Pole*, and a regression test pins that the compiled and interpreted
  results are identical.
- **End-to-end through `axr`** with no new wiring: `axr` already builds a `JitRegion` and
  runs `main` through the interpreter, so a `main` that calls `fact`/`fib`/`is_even`
  transparently crosses to native code (`examples/native_scalar.ax`).

## Consequences

- A program spans the gradient: `examples/native_scalar.ax`'s `main` (dynamic) calls
  `fact`, `fib`, and a `Bool`-returning `is_even` (all native), → 176.
- The Boundary is currently **dynamic → compiled** for whole scalar functions. The
  reverse (compiled code calling back into dynamic code) and finer-grained boundaries
  (per-expression, or compiling a function the moment it is hot) are future work.
- Kernel selection is **all-or-nothing** for the scalar set: if `compile_scalar_program`
  can't lower the whole set (e.g. one `is_scalar`-signature function calls a string
  builtin), *no* scalar kernels are registered and everything interprets. Per-SCC or
  per-function compilation is a later refinement; the fallback keeps it correct meanwhile.
- The Cast here is total for `i64`/`Bool` (no failure mode). When the value model widens
  (sum types, strings), the climbing Cast regains its `CastFail` character (ADR-0007) and
  the Boundary check becomes a real Schema again.
