# ADR-0193: An outer operation inside a replayed body happens once

- Status: Accepted (owner ruling 2026-12-25; amends ADR-0082)
- Date: 2026-12-25
- Tags: effects, codegen, interpreter, ADR-0045, ADR-0082, ADR-0084, ADR-0168, ADR-0185
- Beads: artex-aqy, artex-8lw, artex-v8nf

## Context

A handler that resumes in non-tail position, or more than once, re-runs its body from the top
(ADR-0045). The body may perform operations of handlers outside it. Three things went wrong.

1. Natively, a helper, closure or clause received one frame, the innermost. An operation of the outer
   handler performed there went to the wrong frame and gave a silent wrong value. `@msop:` marks were
   also never cleared, so an operation some other region had driven was sent to an unrelated frame.
2. On both tiers, a re-run performed the outer operation again. If its clause wrote a file or printed,
   that happened again.
3. ADR-0082 made the re-run consistent for outer multi-shot operations by resetting the outer frame's
   cursor. That also reused a decision for a *different* operation performed after the inner decision.

## Decision

1. Helpers and closures receive the frame of each operation they can perform, as one `$msf$<op>`
   parameter or capture per operation. A perform is driven only if its frame is in scope.
2. **A replaying frame records the result of every outer operation its body performs, in order with its
   own decisions. A re-run reads the result back.** The cursor reset of ADR-0082 is removed.
   Consequences:
   - an outer clause runs once per operation, on both tiers;
   - an outer multi-shot operation performed *after* an inner decision is decided once per resumption.
     With `ch() => resume(10) + resume(20)` and `amb() => resume(1) + resume(2)`,
     `with Twice { with Tens { ch() + amb() } }` is 132; it was 66. An operation performed *before* the
     inner decision is unchanged. This is what a deep handler means: each resumption runs the rest of
     the body, and an operation in it is a new operation.
3. A recorded result obeys the region law of ADR-0153: a value born in an open region dies named.
4. A program without a replaying handler is emitted without any of this.

## What stays

- The body's own effects, and those of a handler installed *inside* the replayed body, still repeat.
  Decision 2 makes this easier to meet: an outer multi-shot handler can now make more decisions, and each
  one re-runs the prefix, inner clauses included (`abortclause_tests`,
  `test_outer_choice_leaves_the_inner_clause`). For one-shot handlers, clause splitting (ADR-0168, second round;
  `docs/design/native-capture-2026-12-19/design.md`) removes the replay altogether.
- Replay is still quadratic in the number of performs (artex-yona).

## Evidence

A separate free-monad model of deep handlers, with no replay, gives the same values as both tiers: 132 and
660 for the two orders above, 4012 for a clause that performs the outer operation, 85248 for three nested
handlers that each resume twice, and 222 for the first abort in that program.

## Alternatives

- Refuse, in `ax check`, an outer operation whose clause does I/O. It rejects useful programs and does
  not repair the wrong decisions.
- Keep the cursor reset and record only one-shot operations. The two rules then disagree about positions
  in the same trail as soon as two resumptions perform different operations.
