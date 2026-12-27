# ADR-0217: Struct update and struct patterns

- Status: Accepted
- Date: 2026-12-27
- Tags: syntax, structs, patterns, ADR-0112, ADR-0149, ADR-0159
- Beads: artex-k26e, artex-xw0n, artex-8ek8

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
6. A `|` may stand inside any pattern and may bind names, in every match. The alternatives must bind the same
   names. The first one that matches binds them, and a guard is tried once, with those values. A name with
   two types is a `Dyn`.
7. A match without a struct pattern need not cover its payloads or tuple fields. When no arm matches, the
   program stops with the error of a scalar match (ADR-0154), at the position of the matched value, on every
   tier (artex-xw0n). Before, native code ran the last arm and the interpreters gave 0.

The spelling is that of construction (ADR-0112), so a condition needs no special rule: `if p == P(x: 1, ..p) {`.

## How

The parser does not know the structs, so an update and a pattern with a `field:` or a `..` use the marker of a
named literal. `P(x, y)` parses like an enum's pattern. The pass that resolves named arguments then turns every
struct pattern into one by position (`structform.ax`) and does the check of 5. An update becomes a match on
`p` with one arm that builds the new struct. Everything after that, on every tier, sees forms it had already.

When all arms take the same struct, the last arm needs no test, and a `Dyn` is checked to be that struct first.

For 7 the pass that inserts the Casts of ADR-0159 runs the same coverage check, with the kinds it knows
(`ck_last` in `typeck.ax`). A declared type is known, because every value that enters it is checked: a typed
parameter, `let`, field, payload or list element, and a function's result. A `Dyn` is not known, nor is a type
parameter, nor the elements of a tuple type, whose Cast tests only the arity. Only `_` or a name covers an
unknown value (artex-8ek8). If the arms cover everything, the last one has no test, as before. If not, it is
tested, and a failure block follows. (A match with a guard, or with a literal or a `|` as a whole pattern,
always had both.) A `|` that binds names stores into slots that its alternatives share, so the arm is compiled
once.

## Consequences

- A program that uses neither form, and whose matches cover every value, compiles to the same code as before.
- `is_ok(None)` and the other `std::option` predicates relied on the last arm. They now end with `_`, so a
  predicate of the other enum is false (`is_none(Ok(1))` was true natively).
- An update of a `lin` parameter is refused, like any other use of it as a field value. A pattern moves each
  field once, and `..` cannot drop one.
- `ax check` does not report a payload that no arm covers in a match without a struct pattern.
- A match on a `Dyn` without a `_` costs one more test, for the last arm only. In the compiler that is 94 of
  873 matches, and no measurable time.
- `ok`, `err` and `map_err` of `std::option` stop when given an `Option`. They used to run their `Err` arm.

## Alternatives

- **Braces, `P { x: 5, ..p }`.** There would be two ways to write a struct value.
- **Keep patterns by position when the names are not fields.** Renaming a field would then change what a
  pattern means, without a message.
