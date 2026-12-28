# ADR-0226: Top-level constants, and references inside `${..}`

- Status: Accepted
- Date: 2026-12-27
- Tags: syntax, modules, ADR-0064, ADR-0122, ADR-0108
- Beads: artex-msvc.60, artex-msvc.63, artex-hag
- Changed by ADR-0244 (2026-12-27): a constant may call a `pure fn`. Point 4 still holds for lists and dicts.

## Context

A program had no way to name a value outside a function. The workaround was a function without parameters,
which a pattern and an array length cannot use, and which the prover had to unfold. `1e-7` was a syntax error,
although `print` writes such numbers.

A function that shares its name with one of another module is renamed when the program is put together
(ADR-0122). The rename could not reach `"${f(x)}"`, so it was refused. A program with a function `checksum`
could not use `std::prop`, which calls its own in a string.

## Decision

1. `let NAME = value` at the top level declares a constant, with an optional type and an optional `pub`.
2. The name starts with a capital letter. The language already refuses such a name for a local (AX0017), so
   nothing can shadow a constant, and a use is known by its token.
3. The value is an `i64`, `f64`, `Bool` or `Str`, built from literals, operators, `if`, `${..}` and other
   constants, in any order. The compiler works it out. Overflow, division by zero and a circle are errors.
4. A list, a dict and a call are refused. A constant list would either be made anew at every use or be shared
   and open to `push`. Both would surprise.
5. The literal takes the place of each use before the program is parsed. Every later step sees the literal,
   so patterns, `where` clauses, lengths, the prover and both tiers need no change, and the binary holds no
   trace of the constant.
6. Constants follow the rules of functions between modules: private unless `pub`, imported by name or used by
   path, and renamed when two modules use the same name.
7. A float literal may have an exponent. The lexer writes it out as plain digits, so every reader of a float
   literal still sees digits and one point.
8. A rename now reaches into `${..}`. It is refused only if the same `${..}` also binds that name.

## Consequences

- A name of a constant may not be that of a type, variant, handler or type parameter anywhere in the program.
- A message about a use shows the line with the constant's name, as written.
- A use inside `${..}` is replaced in the text of the literal. A negative number gets parentheses there.

## Alternatives

- **A function without parameters behind the name.** Slower without inlining, and no use in patterns or types.
- **Lowercase names.** A parameter or a field could have the same name, and every pass would need the scopes.
- **`const` as a new keyword.** `let` already means a name that never changes.
