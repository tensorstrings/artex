---
status: accepted
---

# Boxed sum types (recursive / multi-field); the self-hosted parser runs natively

Enums in the compiled scalar core move from a **word-packed** representation to a
**boxed handle** to a heap `Value::Enum` — construction, tag-dispatch, and field
projection go through runtime helpers (`artex_ctor`/`artex_variant_tag`/`artex_field`).
This lifts the ≤1-field / ≤8-variant limits and admits **recursive, multi-field** sum
types. With native **string equality** added, the real `examples/selfhost/parser.ax`
(`use lexer`) — recursive-descent parser → recursive-enum AST → tree-walk evaluator —
compiles to native code: `axr parser.ax → 14`.

## Context

Word-packing (ADR-0019/0020) fit a small enum in one `i64`: a 3-bit tag plus a single
`i64` payload. That can't represent `parser.ax`'s `Expr` (`Add(Expr, Expr)` — recursive,
two fields) or `Parse` (`Res(Expr, i64)` — two fields). To compile the next rung of the
self-hosted front end, enums need a heap representation — the same boxed-handle model
already used for `Str`/`Dyn`/`List`.

## Decision

- **An enum value is a boxed handle** to a `Value::Enum` (like `Str`/`Dyn`/`List`).
  `marshal_in`/`marshal_out` box/unbox it (the climbing Cast still type-checks the
  variant, preserving `CastFail`). Word-packing — `TAG_BITS`, the shift/mask codegen — is
  removed.
- **Three runtime helpers** drive enums, reading the active frame for the program +
  constructor-name table: `artex_ctor(idx, a0, a1, a2)` builds a `Value::Enum`, marshalling
  each arg by the variant's declared field type (so `Num(i64)` takes a word, `Add(Expr,
  Expr)` takes handles); `artex_variant_tag(h)` returns the variant's index for `match`
  dispatch; `artex_field(h, i)` projects field `i` to a word (raw i64/Bool, else a handle).
- **Limits relax**: any number of variants; up to **3 payload fields** per variant (the
  helper ABI); patterns bind up to 3 fields. Nested sub-patterns beyond one binder level
  remain unsupported.
- **Native string equality** (`artex_str_eq`): `==` lowers to integer `cmpi`, which would
  compare *handle indices* for strings. When either operand is syntactically a string (a
  literal or a string-returning builtin), `==` instead calls `artex_str_eq` (content
  compare) and truncates to `i1` so it composes like any comparison.

## Consequences

- `parser.ax` runs natively: `main → interp("2 + 3 * 4") = 14`, with `eval`, `parse`,
  `parse_expr`/`parse_term`/`parse_factor`, and `lex` all confirmed native kernels. The
  parser builds a **recursive boxed `Expr` AST** in compiled code, `match`es it
  recursively in `eval`, compares tokens with native string `==`, and reads the `Dyn`
  token list via `get` — all on the hardware stack.
- One representation (boxed) now covers every non-scalar value at the compiled pole —
  `Str`, `Dyn`, `List`, and sum types — unifying the boxed↔unboxed boundary model.
- **Cost**: enums are heap `Value::Enum`s (an interpreter value reused under a handle),
  not unboxed structs — correctness/generality over the word-packing micro-optimization.
  A genuinely unboxed native struct layout for enums is a future optimization.
- The string-`==` routing is a syntactic heuristic (operand is a literal / string
  builtin); two `Str` *variables* compared with no literal aren't detected — not a pattern
  the self-hosted front end uses, but a real limit pending expression typing.
