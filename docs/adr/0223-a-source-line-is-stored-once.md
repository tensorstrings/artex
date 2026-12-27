# ADR-0223: A source line is stored once in a program

- Status: Accepted
- Date: 2026-12-27
- Tags: native, runtime, binary size, ADR-0148, ADR-0154, ADR-0159, ADR-0169, ADR-0220
- Beads: artex-ttxf

## Context

Every operation that can stop a program carried the finished text of its position: path, line, column, the whole
source line and the caret line. A line with six checks was in the program six times. Arithmetic checks also carried
their whole message each time. In `apps/ledger` that was 181 KB of a 497 KB program, for 527 different source lines
that take 35 KB.

The runtime built its own messages in code, seven bytes at a time, because it once could not hold a text constant.
`ax_rt_field_die` alone was 3.9 KB, in every program.

## Decision

1. **One record per source line**: `"\n" path:line "\n" source line "\n"`, a private constant.
2. **A position is one operand**, the address of the character at fault inside that record. `ax_rt_place` looks
   for the newlines around it when the program dies, and builds the text of ADR-0148 from there. The column is how
   far the address is from the start of the line. No position is 0.
3. **The arithmetic and ordering deaths are functions of the runtime** whose only argument is the position. The
   overflow and zero-divisor ones exist once per operator, for example `ax_rt_ovf_43` for `+`. A program has
   no copy of their words.
4. **`rt.ax` uses text literals.** A literal is a constant Str cell (ADR-0169), so it needs no allocation, not
   even in the out-of-memory death. `ax_spack` is gone.
5. **Constants get sections of their own** (`-fdata-sections`), so the linker drops those of dropped functions.

## Consequences

- The text of an error does not change by a byte.
- Programs are about a quarter smaller, and ledger a third. See the pull request for the measurements.
- A death reads backwards from an address in the program. Only the emitter makes such addresses.
- A path that contains a newline gives a wrong position text.

## Alternatives

- **The address of the record and the column as two operands.** It was the first version. LLVM counts the
  arguments of a cold call when it decides what to inline, so `bench/strbuild` lost an inlining and became 23%
  slower. Marking the calls `cold noreturn` did not change that.
- **A table of positions, indexed by a number.** The linker could not drop the entries of dropped functions.
- **No source line in the text, only path and line.** Smaller still, but the text would differ from the one of the
  interpreter and of the check, and the source is not always there when the program runs.
