# ADR-0252: A body that runs again runs natively

- Status: Accepted
- Date: 2026-12-28
- Tags: effects, codegen, interpreter, ADR-0045, ADR-0087, ADR-0135, ADR-0166, ADR-0193, ADR-0208, ADR-0215
- Beads: artex-cfuw, artex-cvgn, artex-q1l
- Amends: ADR-0087 (the purity gate of its step 1), ADR-0166 (what the replay driver refuses)

## Context

A handler of an operation that may be resumed more than once runs the body of its `with` again for each `resume` (ADR-0045). A handler of
ordinary operations runs its body once, also when the clause works on after `resume` (ADR-0208). So what was left on the interpreter were
bodies that run again. Of 482 programs in the repository with a `main`, 21 fell back (an earlier count said 23):

| Cause | Programs |
|---|---|
| The body prints or changes a list | 7 |
| The body stores to raw memory | 8 |
| `resume` in a loop of the clause | 1 |
| A `with` for an operation of result `Never` | 1 |
| A handler whose clauses perform on other capabilities (artex-jgnj) | 1 |
| An operation that no visible handler takes (one is a program that shows the error) | 3 |

15 test units fell back for the first cause too.

The gate refused a body with side effects because "replaying them would double" them. But the interpreter repeats them as well: this is the
documented meaning ([pitfalls](../reference/pitfalls.md), item 11). Both tiers have the same driver and run the body the same number
of times. The refusal protected nothing.

## Decision

**Native code runs the body again, side effects included, exactly as the interpreter does.** The existing driver is extended:

1. A body that runs again may print, do I/O and change lists and dicts.
2. A clause that only resumes, in tail position, answers in place and is not recorded, so it answers again in each run. The interpreter did this;
   native code recorded the answer, which nobody could see while bodies had no side effects.
3. `resume` may stand in a loop of the clause or in a function the clause calls. Such a function gets a variant that takes the frame of the clause.
4. A `with` may handle an operation of result `Never`. The innermost `with` or `try` takes the operation, also through a function.
5. A loop in such a body stays a loop: its call of itself asks nothing about the frame. Else a long loop would fill the stack.

**One thing stays refused: a store to raw memory that may come from before the run.** The interpreter stops there (ADR-0135), and native code
cannot see it. The gate finds such stores in the body and in the functions it calls. New: it also counts those behind a function value and in
a clause. Before, five such shapes ran natively and gave an answer where the interpreter stops (a closure passed as an argument or taken
from a list; a clause of an outer handler, a tail clause and a clause that resumes twice).

Two faults of the compiler came to light and are fixed: an operation performed in the handler of its own `try` made it run until memory was
full, and a function whose `try` does that had no native form.

## Alternatives

| Way | Side effects of the body | Cost for programs without such a handler | Why not |
|---|---|---|---|
| Run the body again (chosen) | repeat, as documented | none: the same IR | - |
| Turn the rest of the body into closures | happen once | none, but a second form of each function on the way | changes the meaning; more code |
| Copy a piece of the stack | happen once | none | changes the meaning; assembly for each platform (x86-64, arm64 macOS); the collector must know each copy; ADR-0087 |
| `llvm.coro` | happen once | none | resumes once only; not in our own backend |

Whether the side effects of such a body *should* happen once is a question about the language, not about a backend. All tiers would have to change
together. It is open (ADR-0087).

## Consequences

- 9 of the 21 programs are native now: the 7 of the first cause, the loop and the `Never` operation. The 15 test units are native too, and still
  run on both tiers in the suite. No program lost its native form.
- Of the 461 programs that were native, 460 have the same IR. `autodiff_econ` has loops under such a handler and lost three questions (point 5).
  `axc` grows by 0.4 %.
- Ten queens with `resume` in a loop: 0.10 s natively, 5.5 s on the prepared evaluator. A loop of 20,000 tail operations beside an operation that is
  resumed twice: 3.3 s and 1.6 GB before (each answer was recorded and the body run again), now under 0.01 s and 8 MB.
- 12 stay on the interpreter. 8 test programs of `tests/prep` store to raw memory in a body that runs again; in 6 of them the interpreter must
  stop, and `ok_rawborn` and `gc_raw` are correct programs that the gate cannot tell from those. `autodiff_nested`: artex-jgnj. `q6_tryresume`,
  `split_q10` and `pitfalls_9`: no visible handler.
- A program of ADR-0176, "replayed action" (N6), was stopped only because it needed the interpreter. It is native now and repeats its action, which
  reaches nothing in the sandbox. The broker has to stop it.
- `scripts/ax-replay-fuzz.py` compares random programs of this kind on both evaluators, natively with and without the collector, and through LLVM.
