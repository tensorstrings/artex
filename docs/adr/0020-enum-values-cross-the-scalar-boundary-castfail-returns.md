---
status: accepted
---

# Enum values cross the scalar Boundary; `CastFail` returns

Enum (sum-type) **values** now cross the dynamic↔compiled Boundary. A scalar-core
function may take and return enum-typed values; at the Boundary the interpreter marshals
`Value::Enum` to the compiled word-packing and back. Because that marshalling can fail —
a value whose shape doesn't match the typed parameter — the climbing **Cast** regains its
`CastFail` character (ADR-0007, Schema-as-Cast): the soundness story localized to the
Boundary.

## Context

ADR-0017/0018 made the scalar core and the Boundary, but only `i64`/`Bool` crossed; enums
(ADR-0019's word-packing) lived *inside* compiled functions and never crossed. So the
Boundary's Cast was total — it could never fail — and the gradient's whole reason for the
Cast (localizing unsoundness where two regions meet) wasn't yet exercised. Enum values
crossing is the first richer type at the Boundary, and the natural place for `CastFail`
to reappear.

## Decision

- **The scalar core admits enum types.** `mlir_ty` lowers a named enum to `i64`
  (word-packed); `scalar_ty`/`is_scalar` accept `i64`/`Bool`/enum. `is_scalar` and
  `classify_scalar` take the program's enum-name set (`enum_names`); the interpreter
  caches it on `Interp`.
- **Marshalling is the Cast.** Inbound (`marshal_in`, the *climbing* edge): by the
  parameter's declared type, `Int`→`i64`, `Bool`→0/1, and `Value::Enum`→`(payload << 3)
  | tag` (tag = the variant's index in its enum, recursing on a single payload field). A
  value that doesn't match — wrong shape, a variant not in the enum, an over-wide enum —
  is **`BoundaryError::CastFail`**. Outbound (`marshal_out`, *descending*, total):
  `i64`→`Int`, `Bool`→`Bool`, enum word → `Value::Enum` by unpacking tag + payload.
- **The Cast fires only when actually crossing.** `TypedRegion::has_scalar(name)` gates:
  the interpreter marshals (and may `CastFail`) only when a compiled kernel exists;
  otherwise it interprets the body with the original values — no Cast, no failure.

## Consequences

- A dynamic caller can build an `Opt` and pass it to a compiled `unwrap_or` (→ 16), and a
  compiled `mk` can return an `Opt` the interpreter then matches (→ 5): enum values span
  the gradient in both directions.
- `CastFail` is a real, tested outcome again (an `Int` handed to an `Opt` parameter, or a
  bogus variant) — the Boundary check is no longer vacuous. It surfaces as a recoverable
  `BoundaryError`, not a panic (the dynamic-edge trap of ADR-0010).
- Limits: enums must still word-pack (≤ 8 variants, ≤ 1 `i64`/`Bool`/enum payload field);
  the payload recursion bottoms out in the scalar core. Strings/lists crossing the
  Boundary need a different representation (boxed handles) — a later rung.
