# ADR-0199: List pipelines as one loop, with replay

- Status: proposed
- Date: 2026-12-25
- Scope: `compiler/selfhost/fuse.ax`, its call in `parse.ax`, the `ax algebra` report in `llvm.ax`

## Context

`fold(filter(map(xs, f), p), z, g)` builds two lists that nobody else sees. One loop could do the work.
But the original runs all of `f` before any of `p`. If `f` traps on element 5 and `p` on element 1, the
plain fused loop dies in `p`, the original in `f`. Deaths must not change (ADR-0154, ADR-0194).

## Decision

1. **Replay.** The fused loop runs first. It answers only if no operator could have trapped. Otherwise
   it reports failure and the original expression runs from the start, unchanged in the source tree, so
   it dies with its own message and position. A stage has no effects, so running it twice is not
   visible. The source list is evaluated once, before both.
2. **Tests, not a trap target.** The loop tests that each element and the accumulator are integers
   inside fixed bounds. The call site tests the captured names, the start value and that the source is a
   list. Inside the bounds no operator can trap, so the emitter needs no second kind of trap. A captured
   divisor is also tested against zero. Failure is the value 2^61, which no accepted accumulator can
   reach, or `0` where the result is a list.
3. **What a stage may be.** A lambda of integers and Bools: arithmetic, comparisons, `&&`, `||`, `let`,
   `if`, and ascriptions to `i64`, `Bool` and `Dyn`. No calls at all. Such a body always finishes.
4. **What fuses.** `map` and `filter` over a list or over `range_list(a, b)`, ending in `fold`, in `len`,
   or in the list itself, when at least one list disappears. The calls may be nested, or each bound by a
   `let` that directly follows the one before.
5. **The std functions are known by definition.** The compiler compares the definition a call reaches,
   and the loop under it, with the text of `map`, `filter`, `fold` and `range_list`. A user's own `map` is
   treated as `map` only if it is the same function. If the std source changes, the pass stops finding
   pipelines; `tests/fuse_tests.ax` then fails.
6. **Order of passes.** It runs first in `elaborate` and `elaborate_run`, so specialization, Casts and
   loop typing treat the new loop as ordinary code, on both tiers. `AX_ALGEBRA=0` turns it off.

## Search and check

The search composes the stages into one step and tries bounds. It may be wrong. The checker reads the
original calls again and evaluates both the stages and the step symbolically. It accepts only if the
normal forms are equal and the largest possible magnitude of every operator, in the original bodies and
in the step, stays below 2^61. Afterwards no intermediate list may still be named in the block.

Trusted code: recognizing the four definitions, reading the stages, the evaluator with its magnitudes,
the two templates (the loop around the step, the code at the call site), the count of uses, and the rule
that only names and literals are evaluated between the old place of a stage and the new one. The purity
walk of `verify.ax` is not used: the evaluator accepts no construct that could have an effect.

## Refused

- an intermediate list that is used twice, returned, or named inside a lambda;
- a stage that calls anything, or is given a named function instead of a lambda;
- a divisor that is an element or an expression, since it may be zero;
- floats, strings and lists as elements: the code is generated, but the first element fails the test and
  the stages run as written;
- a start value that is not a name or a literal, and a statement between the `let`s;
- handler clause bodies.

## What changes for a program

A pipeline that used to run out of memory may finish. When the test fails late, the work until then is
repeated.

## Evidence

- `tests/fuse_tests.ax`, on both tiers: values against hand-written loops, empty lists, values outside
  the bounds; deaths at different stages and elements, with the pass on and off; refusals; user
  functions named `map`, `filter` and `fold`.
- `scripts/ax-algebra-fuzz.py [seed] [programs] [jobs] fuse`: random pipelines with large factors, zero
  divisors, strings, floats and Bools placed at different stages and elements, pass on and off, native
  and interpreted. 700 programs, 2149 fused pipelines, 543 programs that die, 65 not usable, no
  difference. With the bounds removed on purpose, 2 of the first 40 programs differ, so the fuzzer sees
  this kind of error.
- `bench/closures`, median of 5 runs (3 interpreted) on a shared machine with a load of about 23:

  | program | pass off | pass on |
  |---|---|---|
  | typed, 100000 rounds | 1.99 s, 1193 MB | 0.31 s, 2 MB |
  | dyn, 100000 rounds | 2.09 s, 1193 MB | 0.37 s, 2 MB |
  | typed, interpreted, 60 rounds | 2.56 s, 17 MB | 1.08 s, 17 MB |

  The C reference takes 0.10 s.
- The worst case, a list whose last element fails the test, so that everything runs again: 0.72 s to
  0.84 s for 50000 rounds.

## Alternatives

- *A trap target in the emitter.* Every operator would jump to the replay instead of dying. It would
  remove the bounds, but it puts a new kind of trap in the emitter and does nothing for the
  interpreter. The tests cost little, so it was not built.
- *Leaving the exact death unspecified*, as Haskell does for exceptions. Not allowed here.

## Open

- Named functions as stages, `min`, `max` and `abs`, element divisors with a test, other consumers
  (`any`, `all`, `for`), and `flat_map`.
- A float version: floats do not trap, so only the kinds would need a test.

## Correction (2026-12-26, artex-p2eh.11)

A stage bound by `let` is moved to the call that uses it. The rule was that only names and literals may be
evaluated in between, since neither can die. But an argument of a call is also tested against its declared type
(ADR-0159), before the next argument runs. In `let m = map(mk(), f)  g(v, fold(m, 0, h))` with a `v` of the wrong
kind, the fused program died before `mk` ran, so its output was lost and another error could be reported. Now
only literals, and names whose slot is declared `Dyn`, may stand before the stage in a call or a constructor, and
the called name may not be a local value. Operators test their operands after both were evaluated, so there the
old rule stays. Found by reading the code against its claim, not by the fuzzer.
