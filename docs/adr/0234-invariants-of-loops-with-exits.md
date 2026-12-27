# ADR-0234: Invariants of loops with `break`, `continue` and `return`

- Status: Accepted
- Date: 2026-12-27
- Tags: verification, loops. Amends ADR-0116 and ADR-0230

## Context

A loop with `break`, `continue` or `return` could not have an invariant: every one was refused as "not preserved". The
body of such a loop runs under a `try`, and each way out of it hands the loop's variables and a stop flag to a private
operation. The proof read the variables only behind the `try`, where nothing is known about them.

## Decision

1. The proof reads each exit where it is: the path to it and the values it carries. The end of the body is one of them.
2. An exit that goes on (`continue`, or the end of the body) must keep the invariant. If one does not, that is AX0022, as
   for a loop without exits.
3. A `break` need not keep it. After the loop the invariant is known if every `break` was proved to keep it.
4. "The condition is false" is known after the loop if it has no `break` and no `return`.
5. `return` is a `break` that carries a value. If a loop has only returns, the condition is false in the code after the
   loop, which runs only when nothing was returned.
6. The walk must have met every exit in the body. If it did not, nothing is proved.

## Evidence

A fuzzer made 4800 loops with random exits, invariants and a claim after the loop. 1619 invariants were accepted and 422
claims proved. All of them held when the loops were run for 18 inputs each. With decision 4 broken on purpose the same
fuzzer reports wrong claims.

## Consequences

- Nothing is known yet of the value a `return` inside a loop gives, so a postcondition on it stays UNDECIDED.
- The variable that holds a returned value was named `$r$..`, which the prover reads as the result of a contract. It is
  now `$ev$..`.

## Alternatives

- **Every `break` must keep the invariant.** Simpler, but it refuses `if bad { s := -1  break }`, which is a common way
  to leave a loop.
