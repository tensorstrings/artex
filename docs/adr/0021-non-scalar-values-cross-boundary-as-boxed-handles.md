---
status: accepted
---

# Non-scalar values cross the Boundary as boxed handles (the boxed↔unboxed axis)

A value too big for a register — a `Str` (and, in time, lists, records) — crosses the
dynamic↔compiled Boundary as an opaque **i64 handle** into a thread-local **box scope**
that lives for the duration of one crossing. Compiled code passes handles around
opaquely and hands them to dynamic callees through the trampoline, which unboxes them.
This is the **boxed↔unboxed** gradient axis (CONTEXT) realized at the scalar Boundary.

## Context

ADR-0020 let `i64`/`Bool`/enum cross (everything that fits in a word). Strings don't fit
a register and have no native representation in the scalar core yet. But a compiled
function should still be able to *carry* a string — receive one, pass it to another
function, return it — even if it can't (yet) operate on it natively. The classic answer
is boxing: the value stays at the dynamic pole; the compiled pole holds a handle to it.

## Decision

- **A box scope is a thread-local stack of value tables**, one frame pushed per
  `invoke_scalar` crossing (`with_box_scope`). Boxing appends to the top frame and
  returns the index; unboxing reads it. Handles are valid for exactly that crossing — the
  same stack discipline as the call nesting.
- **`Str` joins the scalar core as a handle.** `scalar_ty`/`mlir_ty` lower `Str` to `i64`;
  a `Str` parameter/return is a boxed handle. A function is still only *compiled* if its
  body is lowerable, so a function that actually uses string builtins stays dynamic — only
  **pass-through** string functions compile (no native string ops yet).
- **The Cast boxes/unboxes.** `marshal_in` (climbing): `Str` ← box the `Value::Str`
  (mismatch ⇒ `CastFail`). `marshal_out` (descending): `Str` → unbox the handle. The
  **trampoline reuses these symmetrically** — it `marshal_out`s the native i64 args to
  dynamic values by the callee's parameter types (unboxing `Str` handles) and `marshal_in`s
  the result back (boxing a returned `Str`). One marshalling vocabulary, both directions.

## Consequences

- Strings span the gradient: a compiled `shout(s: Str)` forwards its handle to a dynamic
  `greet` (string builtins) → `len("hi bob") = 6`; a compiled `pick` selects between two
  `Str` handles and a compiled `choose` forwards the result to a dynamic `size` → 5.
  Handles flow through compiled→compiled and compiled→dynamic calls.
- The boxing generalizes: any `Value` boxes, so lists/maps/records can cross the same way
  once their types are admitted — the Boundary's value representation is now "unboxed
  scalar *or* boxed handle."
- **Limits**: no native string operations — compiled code can only pass strings through
  and trampoline ops to the interpreter; string *literals* in compiled bodies aren't
  lowerable (so such functions stay dynamic). Handles are crossing-scoped (a compiled
  function may not stash a handle for use after its boundary crossing returns). Native
  string ops and broader boxed types are later rungs.
