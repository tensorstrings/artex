# ADR-0229: An unknown capitalised name is an error

- Status: Accepted
- Date: 2026-12-27
- Tags: diagnostics, names, ADR-0113, ADR-0226

## Context

`print(FOO)` passed the check and printed `FOO`, although nothing declared the name. A capitalised name that no enum or
struct declares made a value without a type. Since constants have such names (ADR-0226), a typing mistake in
one would change what a program does, or what a `where` clause says, without a word.

## Decision

1. A capitalised name in an expression must be a constant, a struct, an enum's variant or a length parameter.
   Anything else is `AX0003`, with the nearest declared name as help. This holds in `where` clauses too.
2. `Some`, `None`, `Ok` and `Err` are always known. Programs use them without an import, and so does `std::list`.
3. If the name was bound with `let`, the capital letter there is the error (`AX0017`).

## Consequences

- A program that used an undeclared variant as a bare tag no longer passes. Declare an `enum` for it. No
  program in this repository did so on purpose.
- A pattern with an undeclared variant is not covered: patterns do not carry the place of their names.

## Alternatives

- **A warning.** The check has only errors, and a wrong constant in a proof is not a matter of taste.
- **Require an import for the four.** It would break working programs and find no mistakes.
