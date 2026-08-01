---
status: accepted
---

# Adaptive compilation: the scalar core JITs lazily on warmup

Compilation of the scalar core is **deferred from build time to first use**, gated by a
call-count threshold: a compilable function is interpreted while cold and compiled once
it has been called `warmup` times across the Boundary. The gradient is now traversed *at
runtime by hotness* — interpret cold, compile hot — transparently (the result is
identical either way).

## Context

The scalar core was compiled eagerly when the `JitRegion` was built — every compilable
function lowered up front, whether or not it was ever called. That pays the MLIR/JIT cost
unconditionally and fixes the dynamic↔compiled position statically. But the gradient's
spirit is that a program *moves* along the continuum; a natural axis is *time/hotness* —
start interpreted (cheap, flexible), become native when it earns it. This is the classic
JIT warmup tier.

## Decision

- **Lazy, threshold-gated compilation.** `JitRegion` holds the compiled scalar core in a
  `OnceCell<Option<HotScalar>>`, a `Cell<u64>` cold-call counter, the warmup threshold,
  and the cheap-to-compute set of *compilable* names (a classification AST-walk, no
  codegen, done at build). `has_scalar` counts each cold cross-Boundary attempt to a
  compilable function and, on the `warmup`-th, compiles the whole core once (`OnceCell`
  guarantees once) and transitions hot. Until then it returns `false` → the dynamic tier
  interprets.
- **`build` defaults to `warmup = 1`** — deferred to first use (lazy AOT). The whole core
  still compiles as one module (for cross-calls/mutual recursion), on the first crossing.
  `build_with_warmup(n)` raises the threshold so the first `n − 1` calls interpret — the
  interpret-then-compile tier, used to demonstrate the transition.
- **Re-entrancy-safe interior mutability.** A native call may re-enter `has_scalar` /
  `invoke_scalar` (via the compiled→dynamic trampoline → interpreter → another crossing).
  `OnceCell` gives a *stable* `&HotScalar` once set — no borrow is held across the native
  call (unlike a `RefCell`, which would alias-panic on re-entry); the `Cell` counter only
  mutates while cold and stops once hot.

## Consequences

- `scalar_kernels()` is **empty at build** and populates after warmup — the cold→hot
  transition is observable. With `build_with_warmup(3)`, a program calling `sq` four times
  interprets the first two calls, compiles on the third, runs the rest native, and returns
  the same `54` throughout (transparency).
- `axr` is unchanged in behavior: `examples/native_scalar.ax → 181`, with the core now
  compiled on the first crossing rather than at build.
- This is a *coarse* tier (the whole scalar set compiles together, on a global cold-call
  count) — not a profiler or per-function/​per-SCC tiering. Finer policies (per-function
  hotness, deoptimization, recompilation on new types) are future work; the mechanism
  (lazy `OnceCell` + threshold) is the foundation.
