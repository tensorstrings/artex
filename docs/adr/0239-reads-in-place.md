# ADR-0239: Bytes and elements are read in place

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, code generation, ADR-0169, ADR-0212, ADR-0221
- Beads: artex-quas

## Context

`l[i]` of a known List and `ord(s[i])` of a known Str were calls of `@ax_rt_at` and `@ax_rt_byte`, which LLVM inlines.
Our own backend inlines nothing. `s[i] == "x"` was a call as well, and it read the byte of the literal from memory.
In the ledger app these calls were about 30% of the time.

## Decision

`ll_read_at` in `llvm.ax` writes the read itself: one unsigned compare of the index with the length, then the load. An index
outside goes to the same cold function as before, so the message and its place are the same. `s[i] == "x"` compares the
byte with a constant. `char_at(s, i) == "x"` is false outside of the text, as before.

## Consequences

- Processor time with our own backend: ledger about 10% less, `strscan` 14% less. With LLVM nothing changes.
- The IR of ledger is 4.5% larger, and its program 4 KB larger with our own backend.

## Alternatives

- **An inliner in `own.ax`.** It would serve every small helper. It needs a pass over the IR of the callee at each call
  and makes every build slower. These reads are the calls that are run most.
