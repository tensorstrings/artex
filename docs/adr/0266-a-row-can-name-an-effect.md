# ADR-0266: A row can name an effect

- Status: Accepted (2026-12-29)
- Tags: effects, check, packages
- Changes: ADR-0008 (operations are the labels of a row)
- Tests: `libgaps_tests.ax`, `declck_tests.ax`, `api_tests.ax`

## Context

A library with an effect of ten operations had to list all ten in every signature. A new operation changed every signature.

## Decision

1. `performs Net` means all operations of the effect `Net`. The parser replaces the name once all declarations are read, so the check, `ax publish`
   and the compiler still see operations only, and nothing about soundness changes.
2. **Order of meanings:** a parameter in brackets (`[E]`), then an operation, then an effect. So a program that names an operation keeps its meaning.
3. An effect of another module needs no import to be named, as a type needs none. Two effects with one name in two modules stay apart.
4. A name that is none of these is refused, with its place.
5. Messages name the operation that escapes: it is what the reader must find in the code.
6. A row with several names in a parameter stands in parentheses, `f: () -> T performs (Net, E)`. A comma alone still ends the parameter.
7. Calling a parameter that has a row performs that row. What the function handles around the call is taken off for its caller.
8. `ax publish` compares rows by their sorted operations. Writing `Net` for its operations is no change. A new operation in `Net` changes every
   signature that names `Net`, and it is reported there.

## Alternatives

| Way | Why not |
|---|---|
| a mark, `performs Net.*` | one more thing to learn. The order above already keeps old programs |
| an effect wins over an operation of its name | changes the meaning of programs that exist |
| messages that name the effect | `Net` would not say which call is at fault |
| the row as a set of effects in the type system | an effect is all or nothing then: `performs recv` could not be said |
| commas without parentheses in a parameter | `f: () -> T performs a, b: i64` cannot be read without looking ahead, and gives bad messages |
