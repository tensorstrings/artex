---
status: accepted
---

# Tagged box handles: raw ints and handles are distinguishable

A box handle is its scope index with a high tag bit (bit 62) set, so compiled code can tell
a **raw integer** from a **box handle** when neither carries static type info — fixing the
corruption of int-bearing lists in native code (artex-bj6.14).

## Context

Non-scalar values (Str/List/Map/Enum) cross the scalar Boundary as an `i64` *handle* — an
index into a per-crossing box scope (ADR-0028). But a handle and a raw integer were the same
bits, distinguished only by static type information. The generic collection helpers have no
such info per element: `artex_list_push` does `unbox_value(eh).unwrap_or(Value::Int(eh))`,
treating its argument as a handle if `unbox_value` finds *something* at that index. A small
raw int (a slot, a count, a `PushInt` operand) is a valid low index, so it was read back as
some unrelated boxed value.

Existing native code never tripped this because it stored ints only inside *typed enum
fields* (marshalled by declared type). The self-hosted bytecode emitter (bj6.8) was the
first to put raw ints in plain lists, and it corrupted when JIT-compiled — forcing the
compiler onto the interpreter/VM tiers.

## Decision

- **Tag handles.** `box_value` returns `index | (1 << 62)`; `unbox_value` returns `None`
  when the tag bit is absent (a raw int) and otherwise looks up `word & !(1 << 62)`. The
  change is confined to these two functions — every handle is produced and consumed through
  them, so all helpers (`artex_list_push`, `artex_get`, `marshal_in`/`marshal_out`, …) become
  unambiguous for free.

## Consequences

- **Int-bearing lists compile.** A native function builds and reads back a list of raw ints
  correctly; the self-hosted **emitter itself now JIT-compiles** (`emit`/`emit_bin`/… are
  native kernels) and `run_compiled` produces correct results on the native tier — the path
  the bootstrap fixpoint (bj6.10) wants for a *fast* self-compile.
- **More correct in general.** A `Dyn` value that is really a raw int now marshals out as
  `Value::Int` instead of mis-unboxing a collided index.
- **Range limitation.** Bit 62 sits far above any integer the self-hosted code computes
  (indices, slots, char codes, offsets), so it is safe here; a raw `i64` ≥ 2^62 would be
  misread. Closing that fully needs a wider value representation (NaN-boxing / a tagged
  union) — unnecessary for the scalar fragment, noted for when arbitrary 64-bit ints must
  coexist with handles.
