---
status: accepted
---

# The compiled pole begins with a native scalar core (i64) via MLIR

Artex pivots from growing the dynamic-pole interpreter to building the **compiled
pole** of the gradient. The first rung is a **native scalar core**: an `i64` function
with arithmetic, comparisons, `if/else`, and calls (including self-recursion) is lowered
to MLIR and JIT-compiled to real machine code (`compile_scalar_function` in
`src/scalar.rs`). `fact`/`fib` run as native code, JIT-executed via the existing
`ExecutionEngine` path — no interpreter, no host stack.

## Context

The self-hosted interpreter reached its conclusion: `artex.ax` runs the entire
self-hosted front end (lexer, parser, fmt, lang, tc). But it does so by *triple/quadruple
interpretation* (host interp → `artex.ax`'s `eval` → the file's `eval` → the object
program's recursion), and the cost is a hard **depth wall** — `tc.ax` needs a 2 GiB
thread stack and ~33 s. Every milestone this session pointed at the same conclusion: the
answer is not more interpreter features, it is **climbing the gradient to compiled code**
(the founding dynamic↔compiled thesis).

A compiled path already existed, but only for the `Array[f32,N]` elementwise kernel
(`compile_function` → `linalg.generic`): exactly two array params, body `p0 <op> p1`, no
control flow, no recursion, no scalars. General logic had *no* compiled path at all.

The fork was: (a) extend the native MLIR path to a general scalar core; (b) build a
bytecode VM tier; (c) design-first. We chose (a) — it is the most faithful to "the
compiled pole" (real machine code, not flatter interpretation), it builds on the native
infrastructure that already exists (`make_context` / `lower` / `JitRegion` /
`ExecutionEngine`), and it is tracer-bullet sized.

## Decision

- **Scalar core = `i64` only, for now.** `is_scalar_i64` gates a function in: every
  param and the return must be `i64`. Sum types, strings, closures, and other widths are
  later rungs — not blockers for `fact`/`fib`.
- **Lower via melior's typed dialect helpers**, not hand-written attribute strings:
  `arith` (`addi`/`subi`/`muli`/`divsi`/`andi`/`ori`, `cmpi`, `constant`, `extui`),
  `scf.if`/`scf.yield` for `if/else` as a value-producing expression, and `func.call`
  (by `@symbol`) for calls — which gives **self-recursion** for free, since the symbol
  resolves inside the JIT'd module.
- **Type-aware values (`i64` + `Bool`).** Each expression lowers to a value carrying its
  MLIR type — `i64` (Artex `i64`) or `i1` (Artex `Bool`). Comparisons produce `i1`
  directly; `&&`/`||` are bitwise on `i1`; an `if` uses an `i1` condition as-is (an `i64`
  truth value is compared `!= 0` for back-compat). `scf.if`'s result type is taken from
  its branches. _(Originally the MVP widened every comparison to `i64` and re-tested `if`
  conditions `!= 0`; the real `Bool`/i1 type — artex-wdv — removed that debt.)_
- **`llvm.emit_c_interface`** on the function so the JIT can call it by the
  `_mlir_ciface_<name>` symbol with the native i64 ABI (scalars pass through directly,
  unlike the memref kernel's struct ABI).
- **Reuse the existing lowering pipeline** (`crate::PIPELINE`: scf→cf, arith→llvm,
  func→llvm, …) and `ExecutionEngine` unchanged.

## Consequences

- The first general recursive function runs as native machine code: `fact(5)=120`,
  `fib(10)=55`, JIT-executed — the depth wall does not apply to compiled code (it uses
  the hardware stack).
- This is a *parallel* path to the dynamic interpreter, not a replacement: a function
  that fits the scalar core can be compiled; everything else still rides the dynamic
  pole. Wiring the gradient boundary (when to compile vs interpret, and how the two
  call each other for general types) is future work.
- **Landed since:** multi-function modules (`compile_scalar_program` — artex-xpg) so
  cross-function calls and mutual recursion JIT as one unit, and the real `Bool`/i1 type
  (artex-wdv) above.
- Next rungs, roughly in order: the big lifts — sum types (tagged unions), strings, and
  eventually closures — each of which widens what the compiled pole can express toward
  the self-hosted AST; and wiring the **gradient boundary** (when a function compiles vs
  interprets, and how compiled and dynamic code call each other).
