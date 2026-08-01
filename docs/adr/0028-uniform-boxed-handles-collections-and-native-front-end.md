---
status: accepted
---

# Uniform boxed handles for all non-scalars; the self-hosted front end runs natively

Every non-scalar value at the compiled pole — `Str`, `Enum`, `List`, `Map` — is a **boxed
handle** (an index into the crossing scope's value table). This single, composable
representation lets enums live inside lists/maps, lists/maps be enum payloads, and any of
them cross the Boundary, all as one i64. With native **maps** and a runtime-dispatched
`get`, the *whole* self-hosted front end — `lexer.ax`, `parser.ax`, `fmt.ax`, `lang.ax`,
`tc.ax` — now compiles to native code.

## Context

ADR-0027 tried *unboxed* enum nodes (heap `[tag, field…]` behind a raw pointer) for
speed. But the pole's collections hold boxed `Value`s, so an arena-pointer enum pushed
into a list isn't a valid box handle — `lang.ax`, which stores `Arm` values in a list,
**segfaulted**. Unboxing broke composition. Meanwhile `lang.ax`/`tc.ax` thread their
environments and symbol tables as **maps**, which didn't compile at all; and a
compile-time heuristic for the `get` overload (list-index vs map-key) mis-routed lookups
keyed on `match`-bound variables, leaving `tc.ax`'s rt fixpoint non-terminating.

## Decision

- **Revert ADR-0027.** Enums are boxed `Value::Enum` handles again (construct/tag/field
  via `artex_ctor`/`artex_variant_tag`/`artex_field` over the box table). Uniform with
  every other non-scalar, so an enum composes anywhere a handle does.
- **Lists and maps are boxed `Value::List`/`Value::Map`** of values (each element/value
  stored as its word — a handle or a raw scalar — recovered by `value_to_word`). `map`/
  `insert`/`has`/`map_copy`/`keys` operate on the boxed map.
- **`get` dispatches on the container at runtime** (`artex_get`): a `Value::List` is
  indexed by an int, a `Value::Map` is keyed by a `Str` handle. No compile-time
  type-guessing — this removes the fragile heuristic that mis-routed `match`-bound keys.
- **Match-arm bodies may be `Expr::Block`** (lets + tail) — lowered into the current block
  with a block-local name scope.
- **Constructor/function name dedup**: a unioned program (`use`d modules) may define a
  name twice (`lang.ax` and `tc.ax` both define `is_prim`); the interpreter resolves
  `program.function` first-wins, so codegen keeps only the first too (emitting two
  `func.func @name` is invalid MLIR).

## Consequences

- The whole self-hosted front end runs natively: `fmt.ax` → `"(2 + 3) * 4"`, `lang.ax`
  (a toy-language interpreter with env + function-table maps) → `6`, `tc.ax` (a
  typechecker with a type env + rt fixpoint) → `"Data"` — `eval`/`interp`/`tc`/`tc_var`/
  `check_with` and the rest confirmed native kernels. The self-hosted compiler, written in
  `.ax`, now executes as machine code on the hardware stack.
- One representation (boxed handle) covers all non-scalars and composes universally;
  scalars (`i64`/`Bool`) stay unboxed in registers. The boxed↔unboxed boundary is clean.
- The earlier unboxing perf direction is *not* abandoned in principle — but a real
  unboxed layout must compose with collections (a uniform tagged-word value, or
  type-directed marshalling at every collection op). That's a larger design; the boxed
  model is the correct, general baseline.
- `Str`/`List`/`Map` values are still backed by interpreter `Value`s under a handle; truly
  native string/collection storage (and an inline-LLVM enum/struct layout) remain
  perf-only follow-ups.
