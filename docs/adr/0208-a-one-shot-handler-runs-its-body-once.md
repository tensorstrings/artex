# ADR-0208: A one-shot handler runs its body once

- Status: Accepted (owner ruling 2026-12-19, recorded in ADR-0168, "second round": build the one-shot fix
  for replay now); the mechanism follows `docs/design/native-capture-2026-12-19/design.md`, section 3.4
- Date: 2026-12-25
- Tags: effects, codegen, interpreter, performance, ADR-0045, ADR-0168, ADR-0185, ADR-0193
- Beads: artex-yona

## Context

A handler with a clause such as `ask(x) => { let r = resume(x + 1)  r * 10 }` re-ran its body from the top
for every operation. That costs quadratic time and memory in the number of operations (16,000 took 3 s and
1 GB), it repeats the body's own side effects, and it sent any program with such effects to the interpreter.

An ordinary operation may be resumed at most once, and the checker (AX0027) already refuses a `resume` that is stored,
in a loop or in a lambda. So the rest of the body always runs while the clause waits for it, and only
the clause's own code after `resume` has to wait. The body never has to leave the stack.

## Decision

1. **The clause is split at `resume`** (`csplit.ax`, one rewrite used by all three evaluators). It runs where
   the operation is performed, up to the `resume`, whose value the operation returns. The rest of it becomes a
   closure kept by the `with`. When the block ends, the waiting closures run on its value, the newest first.
2. **A path without `resume` stops the block** with its value; the closures already waiting still run on it.
3. **An abort or an outer decision that leaves the block** takes the waiting closures with it.
4. **Meaning is that of a deep handler**, as before. The visible difference is that the body's side effects happen once.
5. Natively the handler gets the frame that replaying handlers have, without a trail. The body is bound by the
   rules of a `try`, not those of a replay: it may print, and change values that existed before the handler.
   A handler that only resumes in tail position, but needs a frame because an outer handler of the same
   operation has one, is treated the same way.
6. A value that the waiting code keeps, born in a region that is still open, dies with the message of ADR-0153. The
   operation's other arguments are no longer checked: nothing reads them later.

## What still replays

- A handler of an operation declared `gr[2]` or `gr[*]`.
- A clause with `resume` under a `try` or `with` of its own, in a function it calls, in a condition's second
  operand, or next to a `defer`. These were accepted before and keep their meaning.

The checker's rules on graded values in a body that may be replayed (ADR-0157) are unchanged; they are now
stricter than needed for one-shot handlers.

## Evidence

- `scripts/ax-split-fuzz.py` compares random programs, on both evaluators and natively with and without the
  collector, with a model in Python that suspends the body for real.
- `tests/split_tests.ax`.
- One install and one operation: 0.15 s per million, 189 MB without the collector (0.30 s, 283 MB before).
  16,000 operations in one body: under 0.01 s and 4 MB (2.99 s, 1 GB).

## Alternatives

- **A stack per handled computation.** Needed only for stored continuations, which the checker forbids. It
  needs assembly per platform and a collector that knows every stack. The design keeps it as the next stage.
- **A chain of closures instead of a list.** Smaller, but the collector marks a chain by recursion as deep as
  the chain is long.
