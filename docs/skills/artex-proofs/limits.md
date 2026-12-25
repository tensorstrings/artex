# What does not work today, and what to do

Measured at `e65c34a`. When a shape below is the only honest way to state your property, keep
it, report its verdict, and say what is missing; do not replace it by a weaker statement that
proves.

## Out of reach (state the limit honestly)

- **No quantifiers and no collection contents.** "every element is positive", "the list is
  sorted", "the postings sum to zero" cannot be stated so that the solver sees them. A function
  over lists, strings or records may be called in a predicate if it is `pure fn`, but the
  obligation reads OUTSIDE PROFILE. Check such properties at run time (`assert(c, msg)`) or in
  tests, and say so.
- **Strings, floats, records** are not modelled.
- **Overflow.** PROVED is over unbounded integers. Nothing proves a function cannot overflow. If
  it matters, add `where` bounds that keep values far below 2^62 and say that the absence of
  overflow is argued by hand, not checked.
- **Termination of loops and of mutual recursion** is never proved. Only direct self-recursion
  with `decreases` is.
- **Contracts through function values.** A call through a parameter or closure carries no
  contract (OUTSIDE PROFILE "function values").
- **Calls under a `with` handler** assume no contract (a handler may supply the value).

## Restructure (the property is in reach, the shape is not)

| Shape | Verdict you get | Do instead |
|---|---|---|
| an `if`/`match` used as a value inside an expression: `(if a > b { a } else { b }) + 0` | OUTSIDE PROFILE | bind it: `let m = if a > b { a } else { b }`, or make it the function's tail |
| a struct field in the property: `a.balance` | OUTSIDE PROFILE "a record field read" | pass the field's value as an `i64` parameter to a contracted helper |
| a loop's result with no invariant | OUTSIDE PROFILE "the value of s after a loop with no where invariant" | `while c where inv { }`; the solver knows `inv && !c` after the loop |
| a loop with `break`/`continue` whose result you need | OUTSIDE PROFILE | rewrite the loop with the exit in the condition, or as tail recursion with a contract |
| `assert` or a lemma call inside a loop body | `AX0034` refusal | put the fact in the loop's `where` invariant |
| more than about five `/` or `%` in one obligation | UNDECIDED (native) | a lemma that gives linear bounds per division (examples.md, 1) |
| a product fact like `x*x + y*y >= 2*x*y` | UNDECIDED natively, `PROVED by z3 only` | assert the square it needs first: `assert (x - y) * (x - y) >= 0` makes it `PROVED [native, checked]` (measured; examples.md, 7) |
| a loop invariant whose preservation needs a product step (`s == i * i` with `s := s + 2 * i + 1`) | `ax check` refuses: `AX0022 ... loop invariant not preserved` | write the loop as a tail-recursive helper with the invariant as `where`s on its parameters, a postcondition, and `decreases` (examples in `docs/skills/examples/03-odd-squares`); asserts are allowed there and not in loop bodies |
| from `i == n`, a goal about `i * i` and `n * n` | UNDECIDED natively: products are separate atoms, equal arguments do not make them equal | assert the bridge first: `assert (i - n) * (i + n) == 0` then `assert i * i == n * n` (measured: both PROVED [native, checked]) |
| an `AX0022` message about an invariant with parentheses | the message prints `i * (i + 1)` as `i * i + 1` (a printing bug; the invariant itself is read correctly) | read the source, not the message |
| `len(f(xs))` (length of an expression) | OUTSIDE PROFILE | `let ys = f(xs)` then `len(ys)`; only lower bounds on lengths survive calls |
| a `Bool` variable used directly as a predicate | OUTSIDE PROFILE | compare it: `ok == true` |
| a recursive lemma without `decreases` | `AX0034` refusal | add `decreases n` |
| a mutually recursive pair of lemmas | `AX0034` refusal | merge them, or recurse in one |
| a `spec fn` called from run-time code | `AX0034` refusal | declare it `pure fn` instead, or prove a `pure fn` equal to it and `implement` it (ADR-0195) |
| `pure fn` calling `print` or a non-pure function | `AX0034` refusal | keep I/O out of pure code |
| a fact from a lemma called inside one branch of `if` | usable after the `if` only as `(c && fact) || !c` | call the lemma before the `if`, or use the fact inside the branch |
| `unfold f(1)` when the term in scope is `f(n - 1)` | works, costs more case splits | `unfold f(n - 1)` |
| a postcondition with many conjuncts | each conjunct is its own obligation | nothing to do; read each line |
| a constant beyond 2^32 | UNDECIDED "coefficient out of range" | smaller constants |
| a function named like a builtin (`clamp`, `len`, `min`) | `AX0031` | rename |

## Things that look like proofs but are not

- `assert(c, "msg")` (parentheses) is a run-time check, not a proof step. `assert c` is a proof
  step and does nothing at run time.
- A `where` is never checked at run time. A call that violates one runs anyway; only
  `ax verify` complains (REFUTED, exit 1).
- A lemma with an empty body `{ }` is proved only if the solver proves the statement alone; its
  line says so.
- `PROVED … modulo …` and `PROVED (assuming termination …)` are conditional.
