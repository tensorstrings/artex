# ADR-0217: Struct update and struct patterns

- Status: Accepted
- Date: 2026-12-27
- Tags: syntax, structs, patterns, ADR-0112, ADR-0149, ADR-0159
- Beads: artex-k26e

## Context

A changed copy of a struct had to name every field: `P(x: 5, y: p.y)`. `match` could take a struct apart only
by position, `P(a, b)`, which the reference said was refused, and `let` could not. Two fields of the same type
were easy to swap. Such a match also did not have to cover every value: `match p { P(0, b) => b }` ran its
only arm for every `p`.

## Decision

1. `P(x: 5, ..p)` is a copy of `p` with a new `x`, and `P(..p)` is a plain copy. `..p` is the last entry and
   there is one. The written values are evaluated in the order written, then `p`, once. `p` must have type
   `P`; a `Dyn` is checked when the program runs. The type argument of a generic struct may change.
2. `P(x: 0, y, ..)` is a pattern, in `match`, `if let`, `while let` and inside other patterns. `y` alone
   stands for `y: y`, and `..` ignores the fields not named. Without `..` every field must be named.
3. A name in a struct pattern is always a field, never a position. `P(a, b)` is refused when `a` is not a
   field, and the message lists the fields. A struct can no longer be matched by position.
4. `let P(x, y) = p` takes a struct apart. A pattern that could fail is refused there.
5. A match with a struct pattern must cover every value, also inside fields. The message names a value that
   no arm covers. A guarded arm does not count.
6. A `|` in such a match may stand inside a struct or a constructor and may bind names.

The spelling is that of construction (ADR-0112), so a condition needs no special rule: `if p == P(x: 1, ..p) {`.

## How

The parser does not know the structs, so an update and a pattern with a `field:` or a `..` use the marker of a
named literal. `P(x, y)` parses like an enum's pattern. The pass that resolves named arguments then turns every
struct pattern into one by position (`structform.ax`) and does the check of 5. An update becomes a match on
`p` with one arm that builds the new struct. Everything after that, on every tier, sees forms it had already.

When all arms take the same struct, the last arm needs no test, and a `Dyn` is checked to be that struct first.
Where a `Dyn` could hold something else further inside, the last arm is tested too, and the match stops with
a message if nothing fits.

## Consequences

- A program that uses neither form compiles to the same code as before.
- An arm whose `|` binds names, or has names beside it, is compiled once for each alternative.
- An update of a `lin` parameter is refused, like any other use of it as a field value. A pattern moves each
  field once, and `..` cannot drop one.
- Matches without a struct pattern keep their old rules: a payload that no arm covers is not reported.

## Alternatives

- **Braces, `P { x: 5, ..p }`.** There would be two ways to write a struct value.
- **Keep patterns by position when the names are not fields.** Renaming a field would then change what a
  pattern means, without a message.
