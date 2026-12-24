# ADR-0184: Unary Minus Is Looser Than the Postfix Chain

- Status: **proposed** (implemented; the owner has not confirmed it)
- Date: 2026-12-24
- Refines: ADR-0106 (prefix `!`), ADR-0128 (`e[i]`), ADR-0165 (postfix calls)
- Issue: artex-fd3

## Context

Unary minus took the first atom after it and the postfix chain was applied to the result. So
`-p.a` meant `(-p).a`, which the checker refused as `Int - P`, and `-xs[0]` meant `(-xs)[0]`, which
the checker accepted and which died when run. `!` already bound looser than postfix (ADR-0106).

## Decision

From tight to loose:

1. postfix steps: `.f`, `.op(..)`, `[i]`, `[a:b]`, `(..)`
2. unary `-`
3. `as T`
4. unary `!`
5. `* / %`, then `+ -`, comparisons, `&&`, `||`, pipes, all as before

So `-p.a`, `-xs[0]`, `-f(x)(y)` and `-r.op()` negate the result of the chain, and `--x` is `-(-x)`.

- **`-x as T` stays `(-x) as T`.** It already meant that, and a range-checked cast such as
  `-1 as u8` has to see the negative value. `!x as T` stays `!(x as T)`: it also meant that before.
- **A negative literal follows the same rule**: `-1.abs()` is `-(1.abs())`. Write `(-1).abs()` to call a
  method on the negative number. Only a bare float literal takes the sign into the literal (`-1.5`).
- Binary minus and a line that opens with `-` (it continues the line before, ADR-0165) are
  unchanged. Patterns are not expressions: a `-1` pattern was, and stays, a parse error.

## Consequences

- Every tracked `.ax` file was parsed before and after. Two trees differ, both recorded cases of
  this bug (`tests/tierdiff/check_minus_postfix.ax`, `minus_index_dies.ax`).
- Code outside the repository changes meaning only where a postfix step follows a negated atom. For a
  field, index or call result the old reading could not produce a useful value; for a method on
  a negated name or number (`-x.abs()`) it could, and that is the case to look for.
- The Tree-sitter grammar already had `-` looser than postfix, but looser than `as` too. It now
  agrees with the compiler.

## Alternative considered

Let `-` directly before a number be part of the literal, so that `-1.abs()` is `(-1).abs()`. Rejected:
`-1.abs()` and `-x.abs()` would then group differently.
