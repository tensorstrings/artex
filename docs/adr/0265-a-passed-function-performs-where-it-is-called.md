# ADR-0265: A passed function performs where it is called

- Status: Accepted (2026-12-29); decision 2 replaced by ADR-0295: the handler nearest to the call answers for a kept lambda too
- Tags: effects, closures, interpreter, native code
- Changes: ADR-0139 (a closure keeps the handlers of its creation), ADR-0215 (native only)
- Tests: `libgaps_tests.ax`, `ad_tests.ax`, `scripts/ax-mix-fuzz.py` (runners)

## Context

A library must be able to run a function under a handler of its own: `run(f)`, `timeout(ms, f)`, `spawn(f)`. If a handler for the same
effect is already around the call, one of the two must win. ADR-0139 lets the handler around the *creation* of a lambda win. Native code
made a copy of the callee for the lambda, and there the *innermost* won. So `attempt(f)` inside an outer `try` gave 102 natively and
-1 on the interpreter, and renaming a variable could change an answer.

## Decision

1. A function that is passed to a function performs where it is called: the innermost handler answers. This holds for a named function, a
   lambda, and a lambda with a name (`let f = fn() => ..`, then `run(f)`).
2. *(Replaced by ADR-0295.)* A lambda that is kept as a value and called elsewhere keeps the handlers of its creation, as ADR-0139 says. What they do not handle goes
   to the caller, one operation at a time. Before, one captured handler hid all of the caller's.
3. All evaluators use the same specialization. Where it cannot copy the callee and the callee can handle an operation of the lambda, the lambda
   is marked and takes its handlers from the caller. Such a program runs on the interpreter.

## Alternatives

| Way | Why not now |
|---|---|
| the innermost handler always, also for a kept lambda | one rule instead of two, and the best end. It reverses ADR-0139, which the owner signed, and native code needs the cells of `docs/design/kept-performing-functions-2026-12-29.md` |
| the handler of the creation always | a library's `attempt(f)` or `run(f)` would do nothing inside a handler of the same effect |
| leave it to whether a copy is made | the answer would depend on names and on the compiler |

## Consequences

- A function that stores a passed lambda and calls it later under another handler may see a difference between the two rules. The mark covers
  handlers in the callee and in what it calls, not a handler in a function that finds the lambda in a list later.
- Names do not decide whether a copy is made (artex-h4br). A lambda that reads a name from outside and binds it again (`fn() => { let i = i + 1 .. }`),
  a binding between a named lambda and the call that gets it, and a callee that binds its parameter's name again: the inner name is renamed first.
- *(No longer, ADR-0295.)* A captured lambda whose `with` has already ended, called inside other handlers, still sees only its own.
