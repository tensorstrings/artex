# Performing functions kept in a struct, list or dict, natively (C7)

**2026-12-30: built, with way A, see ADR-0295.** The text below is the plan as it was.

Written 2026-12-29. Not built then: by the estimate below it is above the 400 lines set as the limit for doing it at once.
How to read it: **(V)** checked in the source or by a run. **(I)** inferred. Sizes are estimates.

## What happens today

- A function that performs has no code of its own. Its operations are resolved where it is called: a tail-resuming clause is a direct call,
  other handlers get an extra parameter or an abort cell (`llvm.ax`, keys `@osh:`, `$ms`, `@abop:`) (V).
- A call through a value does not know which function it reaches, so there is nothing to resolve against. The program goes to the interpreter
  with a note. The answer is right, and 2 to 100 times slower (V).
- A function *passed* to a function is native, as the callee is copied for it (ADR-0215, ADR-0265). So `run(f)`, `timeout(ms, f)` and `map(xs, f)` are
  no part of this. A route table (`[("/", home), ("/users", users)]`) is.

## Proposal: one cell for each operation that a kept function performs

1. **Which operations.** Walk every function reference and lambda that stays a value after specialization, and collect what it performs. Only those operations
   get a cell. A program without such functions gets none, so its code does not change.
2. **The cell** is a global word: a closure of the clause that answers now, or 0.
3. **A `with` of tail-resuming clauses** that handles an operation with a cell saves the old word, stores a closure of its clause (with the values of its
   handler), runs the body and puts the old word back. The clause runs with the cells of outside its own `with`.
4. **A kept function** is compiled once, with each operation as a call through its cell. A word of 0 is the named end "unhandled effect op", with the place.
5. **Failures.** A `try` whose effect has a cell stores the address of its abort record. Raising from a kept function sets the result and leaves by the unwinding
   that calls through values already use for `return`. Every `try` restores the cells to their values at its start, as it does with the depth of regions.
6. **Handlers that run the body again, or work on after `resume`,** keep the interpreter at first. The second kind can follow with the closures of `csplit.ax`.
7. **The check.** A value of type `() -> T performs Net` that is called performs `Net`. For a field or an element without a row the call is not checked today, and
   that stays so: the named end of point 4 is what is left.

## The decision that comes first

A cell holds the *innermost* handler. That is what ADR-0265 says for a passed function, but a kept lambda keeps the handlers of its creation (ADR-0139).

| Way | Price |
|---|---|
| **A. The innermost handler always** (my advice) | One rule, and the cell is all that is needed. Reverses ADR-0139 for kept lambdas; one pinned test changes its answer (`test_v2_capture_wins_signature`). The interpreters lose about 60 lines |
| B. Keep both rules | The lambda also stores the cell values of its creation, and a call puts them back around it: about 80 lines more, one save and restore for each operation and call |

A route table needs neither: its handlers are installed around the server, outside creation and call.

## Sizes

| Part | Lines |
|---|---|
| which functions stay values and what they perform, through what they call | 60 |
| cells, and saving them in a `with` | 70 |
| code for a kept function, clause closures with values, the named end | 90 |
| Failures: raise through a cell, unwinding, restoring | 80 |
| refusing the shapes of point 6 with a reason; the note to the user | 30 |
| both interpreters to rule A | 40 |
| tests, fuzzer (kept functions in lists, structs and dicts), reference | 130 |
| **together** | **500** (370 in the compiler) |

Half of it is useful alone: without Failures (80) and with rule A it is about 290 lines in the compiler, and gives route tables whose functions perform but do not raise.

## Risks

- Threads: a cell must be one per thread or task as soon as there are any (ADR-0255, ADR-0256). A switch of stacks must swap the cells.
- A clause that performs its own operation must see the outer cell, or it calls itself without end. Test this first.
- The collector must see the cells as roots.
