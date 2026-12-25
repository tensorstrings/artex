# ADR-0205: Memo tables for recursions in several dimensions

- Status: proposed
- Date: 2026-12-25
- Scope: `compiler/selfhost/table.ax`, its call at the end of `elaborate` / `elaborate_run`, one line in
  the replay walk of `llvm.ax`, the `ax algebra` report

## Context

WINDOW (ADR-0194) makes `fib(n - 1) + fib(n - 2)` linear, but only for one integer that moves, base cases
that are literals or parameters, and no reads. Grid paths, binomials, longest common subsequence, edit
distance and knapsack are the same kind of recursion and stayed exponential.

**Theorem.** A memo table keeps the value and the first death of a pure, deterministic function. Each
point is first evaluated where it was before; a later evaluation could only repeat a success. This holds
for a table that loses entries too, if a hit compares the whole key.

## Decision

A second pass runs after `algebra`. It replaces a function `f` by

    f        if the arguments are large enough: make a table, f$t(table, ..), release it; else f$slow(..)
    f$t      the body of f with a lookup before each arm that calls f, and a store after it
    f$slow   the original body

1. **What is tabled.** The result is an i64 or a Bool. One to four i64 parameters change between calls
   (the key). All other parameters are passed on unchanged and need no key; they may be of any type.
   Either two self-calls on one path move the key by constants (translations commute, so paths meet),
   or one does and the others move a parameter by a computed amount, as knapsack does.
2. **The second kind may have no overlap** (weights 1, 2, 4, ..). Its table counts hits and is dropped,
   once more than 8192 entries are stored, if fewer than one in eight was found again. This part goes
   beyond "overlap is assured"; without it knapsack would be refused.
3. **Purity.** No effect, handler, lambda, function value or mutual recursion, and only builtins from a
   list of readers, in `f` and in every function it calls. `push` and `insert` are allowed on a
   collection made in the same expression only. So nothing can change a list that `f` reads during the call.
4. **Search and check are separate.** `tb_plan` proposes the key, the entry test and the code. `tb_check`
   proves purity and that the other parameters never change, then erases the table from the new body: the
   result must equal the original node for node, positions included. The entry test must be made of
   operations that cannot die.
5. **One table per outer call.** It is made by the wrapper and passed down, so nested and re-entrant calls
   cannot see each other's. A death ends the evaluation before the store; the table is then garbage.
6. **Memory.** An ordinary list. Natively it has 64 slots at first, grows by 4 when half full, and holds at
   most 2^20 slots: 24 MB for two keys, 40 MB for four, and a quarter more while it grows. It is freed when
   the outer call returns. **When it is full**, a new entry replaces the one at its own slot; recent
   points mostly survive, and those are the ones a recursion needs next. A lost point is computed again.
   On the interpreter the table is a dict and a list, belongs to the collector, and is emptied at 2^20 entries.
7. **Small calls.** The distances of the key from the bounds in the guards give a size. Below 12 in total
   (10 for a parameter that every self-call moves, 40 for a strip 2 wide) the original body runs. Above,
   the first `4 * size` calls are only counted, so a call tree that is really a chain (equal strings) never
   fills a table. A function whose guards give no such distance is refused.

`ax algebra f.ax` lists the tabled functions. `AX_ALGEBRA=0` turns the pass off.

## What is trusted

`tb_check` with `tb_impure`, `tb_reads`, `tb_same` and `tb_erase`; the table's own code (`tb_fast`,
`tb_plain`); and `tb_install`, which puts the checked bodies in place. The native table reads and writes
list items through `load64`/`store64` at offsets that are in range by construction. With `get` and `set`
small calls cost 2 to 3 times as much. No runtime function was added.

## What changes for a program

A recursion that could not finish now may. A tabled call uses heap memory where the original used only
stack. These are the only intended differences in outcome.

## Evidence

- `tests/table_tests.ax`: values against bottom-up programs, deaths with the pass on and off on both
  tiers, a death in the middle of `ax test`, handlers and replay, nested tables, refusals.
- `tests/algebralaws_tests.ax`, `test_table_checker`: the checker refuses a missing key, swapped keys, a
  wrong slow copy and an effect.
- `scripts/ax-algebra-fuzz.py 5000 500 4 table`: 500 random programs with 1449 tabled functions in one to
  three dimensions, 250 of them of the second kind; 134 programs die. Output, exit code and position
  agree with the pass on and off, on both tiers.

Measured 2026-12-25 on a shared 32-core x86-64 machine, native code, best of 3 or 4 runs:

| call | plain | with the table |
|---|---|---|
| grid 16 by 16 | 2.09 s | 30 us |
| common subsequence, 14 by 14 | 10.0 ms | 13 us |
| knapsack, 24 items | 272 ms | 0.49 ms |
| grid 1000 by 1000 | does not finish | 0.24 s |
| grid 3000 by 3000 (9 million points, more than the table holds) | does not finish | 3.3 s |
| common subsequence, 2000 by 2000 | does not finish | 0.84 s |
| grid 5 by 5 (below the threshold) | 1.00 us | 0.99 us |
| grid 6 by 6 | 3.7 us | 1.3 us |
| common subsequence of equal strings, length 10 | 85 ns | 167 ns |
| the same, length 40 | 349 ns | 395 ns |

The equal strings are the case that loses: the size passes the threshold, but the calls form a chain. The
loss is the counting table, about 80 ns at length 10. The program with all the large calls of this table peaked at 74 MB.
The largest grid and a 150-cubed one were compared with a bottom-up program.

## Limits

- A key that is not an i64 (a string suffix, a list tail) is refused, and so is a result that is not an
  i64 or a Bool: a shared list could be changed by its receiver.
- A body whose result position is a `match` is refused, because a missing arm there behaves differently
  on the two tiers today, and a table would change the interpreter's answer.
- Interval recursions (`f(i, k) + f(k + 1, j)` over all k) make their self-calls in a loop: refused.
- A recursion whose recent points do not fit in 2^20 entries can become slow again.
- The recursion keeps its depth: the table does not save stack.

## Alternatives

- *Bottom-up evaluation* needs no lookups, but evaluates points the original may never reach, so it needs
  a proof that none of them can die. A possible second step.
- *A raw memory block instead of a list* was tried first. The collector does not follow a pointer stored
  in such a block, and freed the table while it was in use on the interpreter.
- *One global table per function* would need a rule for lists changed between two calls.
