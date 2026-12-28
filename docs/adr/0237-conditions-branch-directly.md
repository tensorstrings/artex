# ADR-0237: A condition branches directly

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, code generation, ADR-0172, ADR-0212
- Beads: artex-quas

## Context

`if a < b && c { .. }` built a Bool word from `a < b`, tested it, stored the answer of the `&&` in a slot, loaded it
and tested it again. LLVM removes all of that. Our own backend, which is the default, has no optimizer and ran it.
The ledger app tested about 1,000 words that had been built one line before.

## Decision

1. `ll_br` takes a condition and two labels. `&&` and `||` branch on each side by themselves, and `!e` swaps the labels.
   `if`, the guard of a match arm and the left side of `&&` and `||` use it.
2. A Bool word that the last emitted lines built from an `i1`, and that is only tested, is not built: those lines are
   taken back and the branch uses the `i1`.

The order of evaluation and the sides that are skipped are the same.

## Consequences

- The IR of ledger is 4% smaller, and so is the work of either backend. Its program is 2.4 KB smaller with our own backend.
- Processor time of ledger with our own backend: 2 to 5% less, close to the noise.
