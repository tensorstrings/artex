# ADR-0230: A `for` over a range takes an invariant

- Status: Accepted
- Date: 2026-12-27
- Tags: loops, verification, ADR-0116, ADR-0194

## Context

`while c where inv` could state an invariant, `for` could not. A counting loop that needed one had to be written
as a `while` with its own counter, which is longer and easy to get wrong.

## Decision

1. `for i in a..b where inv { body }` and the same with `a..=b`.
2. In `inv`, `i` is the counter: the next number to visit. It is `a` on entry and, if the loop runs to its end, the
   first number not visited. So `s == 2 * i && i <= n` gives `s == 2 * n` after `for i in 0..n`.
3. The parser makes the `while` loop out of it: `var c := a  while c < b where inv { let i = c  c := c + 1  body }`.
   The counter moves before the body, so a `continue` cannot skip that. Nothing new reaches the
   prover or the backends.
4. `a` and `b` are still evaluated once. If `b` is a sum, difference or product of numbers and names that the body
   does not assign, the condition uses `b` itself, and the proof can speak of it.
5. If `a` is a number, `a <= i` is part of the invariant without being written.
6. A loop over a list takes no `where`: it has no counter to speak of. The message says to loop over `0..len(xs)`.

## Consequences

- `i <= n` after the loop is not free: it is false when `n` is below `a`. Write it, with a `where` on `n`.
- As for `while`, an invariant did not prove when the loop had `break`, `continue` or `return`; ADR-0234 changed that.

## Alternatives

- **`i` as the number the body just used.** It would have no value on entry and none for an empty range.
- **A second kind of invariant in the prover for `for`.** More code for the same proofs.
