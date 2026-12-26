# ADR-0207: The prepared evaluator boxes a raw word that is no fixnum

- Status: Accepted (follows the owner's ruling on ADR-0198; bead artex-zxa5)
- Date: 2026-12-25
- Tags: interpreter, raw memory, collector, ADR-0135, ADR-0152, ADR-0186, ADR-0198

## Context

`prep.ax` runs a program on native values. It refused raw memory and foreign calls, because an address or a
loaded word is any 64 bits. Such a word can equal the word 8, which means "a signal is leaving", or the null
word, which means "a self tail call". It can equal `true` (6). And it can look like a cell: every function
that asks for a value's kind reads the word it points to.

`eval.ax` has no such problem: each of its values is a cell, and a raw word is the payload of an `AVInt`.

## Decision

1. **A raw word that is no fixnum is boxed where it is made** (`pw_raw`): a cell `[7, word]`. The memory
   operations open it. An odd word already is a fixnum and stays bare. So no variable, frame slot, list element,
   captured value or trail entry ever holds a raw word, and the rest of the evaluator does not change.
2. **Every other operation sees an integer.** `==`, a pattern, a Cast, an index, `print`: the cold path gives
   `eval.ax`'s own function an `AVInt` of the word, so the answer or the death is the reference's.
3. **Common operands have a short path; everything else calls `eval.ax`'s memory functions** on the same
   machine words.
4. **An f32 array held in a value** is a cell `[8, address, count, element kind]`. `eval.ax`'s functions get it as
   the `$buf` they know.
5. **The collector follows the word in cells 7 and 8** as it follows a word on the stack: the block is live and
   its words are tried as values (`rt.ax` `ax_gc_mark_word`). In the compiled program the address would be on
   the stack.
6. **Stores while a body runs again** follow the rule of ADR-0135. The effect context carries the set of
   buffers made in this run, under the same key that `eval.ax` uses, and only in programs that use raw memory.

## Why not another way

- **Signals outside the value channel.** Every node would read the run state after every operand. That costs all
  programs, for the few that use raw words. It also solves only one of three problems: kinds and the collector
  remain.
- **Only the memory nodes treat raw words specially.** The word then goes through `let`, calls and lists, and all
  of them test for the signal.
- **The box as an ordinary constructor cell.** The collector would need no change, but every use of a constructor
  would have to test for it, and the collector marks a buffer reached from a cell without looking inside. A
  string stored only in a raw buffer was then freed.

## Consequences

- A program without raw words runs the same code as before, with two exceptions: an effect context is one word
  longer, and `resume` in a replaying clause tests one flag. The runtime's collector makes one more comparison
  for a float or a raw buffer.
- Making an address or loading an even word costs a 16-byte cell. `eval.ax` allocates one for every value.
- `eval.ax` still has the fault that point 5 avoids: with the collector on it can free a value that only a raw
  buffer holds. `tests/prep/gc_raw.ax` therefore compares with `eval.ax` running without a collector.
- `eval.ax` changed in two places, where it was wrong: `==` on two raw words compared what they point to, and a
  `main` that returns a raw word died instead of giving its status.
- Where `eval.ax` differs from native code, `prep.ax` follows `eval.ax`: `isfix` is true for a raw word, and a
  list, dict, constructor or closure has no address (`tag` answers 1; storing one stores the integer 0).
