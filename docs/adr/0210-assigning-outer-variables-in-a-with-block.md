# ADR-0210: Assigning outer variables in a `with` block

- Status: Accepted
- Date: 2026-12-26
- Tags: control, effects, ADR-0045, ADR-0116, ADR-0193, ADR-0200, ADR-0208
- Beads: artex-4b1c

## Context

The loop hoist turns `s := e` into a new binding. A statement that assigns gives its value and its variables
together, as a list `[value, s]`, and the code after it takes the list apart. A `with H { }` block did the
same, so the handler saw the list. A clause that computed with the result of `resume` died on it. A clause
that did not resume gave its own value where the list was expected, and the program died there, or, when
one variable was assigned and the block's value was not used, the variable silently took the clause's value.

## Decision

1. **A clause sees the block's real value.**
2. **A block that ends hands its variables out.** After it, each variable has the last value the block gave it.
3. **A block that is abandoned assigns nothing.** The variables keep the values they had before the `with`.
   That holds for a clause that does not resume and for a `raise` that passes through the block. `try` already
   worked this way: the handler and the code after it see the variables as they were before the `try`.
   `break`, `continue` and `return` out of the block keep the assignments made so far, as before.
4. **A clause that may resume more than once is refused** (`AX0018`) when the block assigns an outer variable.
   Such a block can end several times. Each run starts from the same values, so a count kept in the variable
   would hold the count of one run only. The block should return the value instead. A clause of a `gr[2]`
   operation with at most one `resume` on each path, at its end, is accepted.

## How

- The lowering is in the hoist (`hz_wcell` in `parse.ax`), before type checking, so the three evaluators share
  it. The block's last step pushes the variables into a list made before the `with`. If the list is empty
  afterwards, the block was abandoned.
- A handler whose clauses all end in `resume(..)` keeps the old form. It hands the value on unchanged, and the
  old form needs no list for a single variable.
- The choice needs the clauses, and a handler may be declared after its use. A body with such a block is
  therefore hoisted at the end of the parse. No other body is affected; its code is the same as before.

## Correction to `try`

Native code emitted the handler of a `try` with the names in scope at the `raise`. In
`let s = 0  try { let s = 7  raise(1) } handle E(c) => s` the handler gave 7 natively and 0 on the
interpreter, and an assigned `var` differed in the same way. The handler now has the scope of its `try`.

## Consequences

- With a handler that works on after `resume`, a block that assigns costs one list.
- A handler that replays its body for another reason, such as `resume` under a `try`, runs on the interpreter
  when its block assigns an outer variable, because the push is a change to a value from outside.

## Evidence

- `scripts/ax-split-fuzz.py` now makes programs that assign in nested `with` and `try` blocks, branches and
  loops, with `break`, `continue` and `return`, and compares both evaluators and native code with its model.
- `compiler/selfhost/tests/withassign_tests.ax`.

## Alternatives

- **Keep the assignments that ran before the block was abandoned.** A reader may expect this. But `try` drops
  them, and a handler that never resumes is documented to behave like `try`. The two should change together
  or not at all. It would also need a store at each assignment instead of one at the end.
- **For a clause that resumes more than once, the values of the last run.** Well defined, but a program
  that counts or collects over all runs would get a wrong value without a message.
