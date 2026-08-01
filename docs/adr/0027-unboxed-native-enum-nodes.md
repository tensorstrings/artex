---
status: superseded by ADR-0028 (the arena layout broke composition — enums stored in collections — and was reverted)
---

# Unboxed native enum layout: heap tagged nodes, not `Value::Enum`

Compiled enums move from a boxed `Value::Enum` (an interpreter value held in the
crossing's box table, addressed by an index) to an **unboxed native node**: a heap
allocation `[i64 tag, i64 field…]` addressed by its raw pointer. Construction, tag-read,
and field-projection become pointer operations on raw words — no interpreter `Value`,
no per-field marshalling on the hot path. The node arena shares the crossing scope's
lifetime, so there is no leak.

## Context

ADR-0026 made enums boxed `Value::Enum` handles. That was correct and general (recursive,
multi-field) but heavy on the hot path: every `artex_ctor` built a `Value::Enum` (a Rust
enum with a `Vec`, plus a box-table push) marshalling each field; every `artex_field` /
`artex_variant_tag` cloned a `Value` out of the box table and (for `ctor`) scanned the
program for the variant. For the self-hosted parser, which builds and walks an `Expr` AST
node-by-node, that indirection is the dominant cost. Unboxing it is the perf win.

## Decision

- **A variant value is a native node** `[tag, field0, field1, …]` (`Box<[i64]>`) allocated
  in the active crossing scope's **arena** (`alloc_node`), addressed by its raw data
  pointer as the i64 handle. The arena owns the nodes and frees them when the crossing
  scope pops — same lifetime discipline as boxed `Str`/`List` handles, so **no leak**.
- **The hot path is raw word ops**: `artex_ctor(idx, …)` stores `[tag, args…]` directly
  (the args are already compiled words — a raw i64, a `Str` box-index, or a child node
  pointer — so there is *no* per-field marshalling); `artex_variant_tag(p)` is `node[0]`;
  `artex_field(p, i)` is `node[1+i]`. Tag and arity come from precomputed per-constructor
  tables (no `program.variant` scan).
- **The Cast (boundary) does the heavy lifting**, where crossings are rare: `marshal_in`
  recursively *builds* nodes from a `Value::Enum` (field-by-field by declared type, still
  raising `CastFail` on a shape mismatch); `marshal_out` recursively *reads* a node back
  into a `Value::Enum`. So a compiled function works on unboxed nodes internally, and the
  dynamic↔compiled translation happens only at the edge.
- **Recursion just works**: a child field is a node pointer (an i64), so `Add(Expr, Expr)`
  is a node whose two field words point to child nodes in the same arena.

## Consequences

- `parser.ax` runs natively as before (`→ 14`), now building/walking its `Expr` AST as
  unboxed native nodes — no `Value::Enum`, no box-table churn, no program scan on the hot
  path. All enum tests (Option/Sign/Result, enum values crossing the Boundary both ways,
  `CastFail`) pass on the new representation.
- One value model still spans the pole, with two handle *kinds*: a box-table **index**
  for `Str`/`List`/`Dyn` (interpreter values that don't yet have a native layout) and a
  raw **pointer** for enum nodes. They coexist as i64; the codegen routes each by the
  operation it performs.
- **Limits / next**: nodes are freed per crossing (no cross-crossing escape — fine: the
  parser builds + consumes its AST within one crossing). The helpers are still FFI calls;
  inlining the loads/alloc as LLVM `getelementptr`/`load`/`alloca` (no call) is the next
  perf rung. An enum *field* that is a `Str` holds a box-index (crossing-scoped), so such
  a node must not outlive its crossing — not a pattern the self-hosted front end uses.
  `raw`-pointer `node_load` is `unsafe`; its invariants (arena-alive, in-bounds index)
  hold for all codegen/marshalling uses.
