# ADR-0298: A handler says the type of its effect

- Status: Proposed (2026-12-30); built
- Date: 2026-12-30
- Tags: effects, types, diagnostics, ADR-0008, ADR-0073, ADR-0159, ADR-0216, ADR-0265, ADR-0294
- Tests: `compiler/selfhost/tests/effty_tests.ax`

## Context

`effect State[S] { get_s() -> S  put_s(x: S) -> i64 }` was accepted, and `S` meant nothing. Under `handler Cell(c: List[Str]) for State` the call `put_s(3)` passed the
check and put a number into the list of strings (artex-4582). `resume(1, 2, "x")` passed too, and so did a call of an operation with too few arguments or
with wrong ones, and a clause that ends its block with a value of another type (artex-ftfx). A result of an operation was always `Dyn`, whatever the effect declared.

## Decision

1. **A handler writes the type of its effect**: `handler Cell(c: List[Str]) for State[Str]`. `State[Dyn]` stands for values of any type. Without a type the
   handler is refused, and so is a wrong number of types.
2. **The handler that answers a call decides its types.** Under `with Cell(..) { .. }` the operation `put_s` takes a `Str`. Inside a second `with` of `State[i64]` it takes an
   `i64`. `c.put_s(..)` has the types of the handler that `c` names.
3. **A row can write the type**: `performs State[Str]`, for a function and for a parameter that is a function. A function whose row says `State[i64]` is refused where the state is
   a `Str`, called or passed.
4. **What nobody states is `Dyn` at the call, and is checked when the program runs.** That is so in a function without a row, in one whose row says only
   `State`, and for a capability that is a value. The value is Cast where it reaches the clause, the `resume` or the result, and a wrong one stops the program there with
   both types (ADR-0159).
5. **`resume` takes one value**, of the type that the operation gives. `resume()` is for an operation without a result.
6. **A call of an operation is checked like that of a function**, for all effects: number and types of the arguments, and the declared type of the result.
7. **A `with` whose clause can end it with a value of another type than the block has is `Dyn`.** Before, it had the type of the block, and a wrong value
   went on under that type. `try .. handle` refuses this; here programs that print such a value exist and work, so it is not refused.
8. **`handler H[T]` stays refused** (ADR-0216). Before, `[T]` was skipped without a message.

It is a pass of its own over the parsed unit, `effty.ax`. It writes the types into the program with the marker of a typed `let`, and the checker and the
Casts that exist do the rest. A program whose effects have no type parameter pays only for its clauses.

## What is not checked before the program runs

| Case | What happens |
|---|---|
| a call through a function without a row, or with the row `State` | stops when it runs, if the type is wrong |
| a function value in a variable, a field, a list, or an alias whose row has a type | the same |
| an operation in a function that is kept, not only called: the handler nearest to its call says the types (ADR-0295) | the same |
| a row with a type parameter of its function, `fn f[T](x: T) performs State[T]`, against the types at the call | the same |
| the value of a `with` that a clause ended | `Dyn` if the types differ, checked where a type is stated |
| a payload in `try .. handle` | `Dyn`: operations of different types can end one block |

## Consequences

- Programs with an effect that has a type parameter must add the type to their handlers. No file in this repository had one.
- An argument of an operation is now a boundary like an argument of a function: a `Dyn` that does not fit stops at the call.

## Alternatives

- **Work the type out from the clauses.** Shorter to write. But a handler such as `get_s() => resume(c[0])` fixes it only through the types in its body, some handlers
  leave it open, and the reader of `for State` would have to do the same work. A message could also only point at a clause, not at the line that is wrong.
- **Ask for a type in every row.** Then nothing is left for run time, but a row is optional in Artex (ADR-0089), and old rows would break.
- **Handlers with type parameters**, `handler Cell[T](c: List[T]) for State[T]`. Useful, since one cell would serve all types. It needs the type to be worked out at each `with`, and
  can come later without a change to what is written here.
