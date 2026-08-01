---
status: accepted
---

# Native value representation: fixnum tagging

The self-hosted compiler's native backend (`emit_ll`, artex-bj6.11) represents a dynamic
value as a **fixnum-tagged `long`**: low bit `1` ⇒ an integer (`n = v >> 1`); low bit `0` ⇒
a pointer to a tagged heap cell. This is the load-bearing choice everything native builds on,
so it gets a deliberate decision.

## Context

The self-hosted compiler is dynamically typed — `emit_ll` sees every value as an `i64`, with
no static knowledge of whether a given value is an integer or a string/list/enum. But
polymorphic operations need that distinction *at runtime*: `==` (ints by value, strings by
contents), `get` (list-index vs map-key), and any `match`/print path. So the bits of an `i64`
value must encode which it is. (This is the same int-vs-handle ambiguity ADR-0032 fixed for
the boxed-handle JIT, now for native pointers.)

## Options

- **Box everything** — ints are heap cells too. Trivial to emit (every op is a runtime call),
  uniform, but every arithmetic op allocates ⇒ requires a GC and is catastrophic for a
  compiler that does heavy integer work (indices, slots, char codes, offsets).
- **Fixnum tagging** — ints unboxed in the value word, pointers tagged by the low bit. Ints
  stay fast and allocation-free; only heap values allocate. Cost: a few extra instructions of
  tag-math per arithmetic op in the emitted IR. This is the classic Lisp/OCaml/JS-fixnum rep.

## Decision

**Fixnum tagging.**
- `int n`  → `(n << 1) | 1`  (low bit 1).
- `pointer` → the `malloc`'d address (≥2-byte aligned ⇒ low bit 0), pointing at a cell whose
  first word is a type tag (`T_STR`/`T_LIST`/`T_MAP`/`T_ENUM`).
- `emit_ll` does the int tag-math **inline**: `add` = `a+b-1`, `sub` = `a-b+1`,
  `mul`/`sdiv`/`srem` = untag (`ashr 1`) → op → retag (`shl 1` ; `or 1`), ordered comparisons
  compare tagged operands directly (the tag is order-preserving) then retag the boolean,
  `if` tests `cond != 1` (since `(0<<1)|1 == 1`), and the `@main` wrapper untags the result to
  the process exit code.
- Polymorphic `==`/`!=` are **runtime calls** (`ax_eq`/`ax_ne`) that branch on the tag.
- The heap helpers live in a small native runtime (`selfhost/runtime.c`, linked by clang),
  taking/returning tagged values.

## Consequences

- Integers are unboxed and fast; the existing native integer programs (fib/fact/let) keep
  working, now tagged, untagged once at the exit boundary.
- **No GC (yet).** Heap cells are malloc'd and leaked; a compiler run is short and the leak is
  bounded by input size. A collector / arena reset is a later rung.
- **ASCII / byte strings.** The native runtime is byte-based; the self-hosted compiler's source
  is ASCII, so byte length == char length. Full UTF-8 (char vs byte indexing) is future work.
- 63-bit integers (one bit is the tag) — irrelevant for the compiler's index/offset arithmetic.
