# ADR-0242: A cut of a text is a view

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, memory, runtime, ADR-0168, ADR-0218, ADR-0235, ADR-0240
- Beads: artex-lj0z, artex-ynwy

## Context

`substr(s, a, n)` made a new cell of 24 bytes and copied the n bytes to a second block. A Str never changes, and its cell
holds the address of its bytes, so that address may as well lie inside the bytes of `s`.

## Decision

In a build that frees no value, a cut of two bytes or more is a cell of its own that points into the bytes of `s`. The empty
text and single bytes stay constants (ADR-0169), and the whole text stays `s` itself (ADR-0235).

`ax_rt_keeps` tells the runtime whether it is such a build: true in the runtime's own allocator, false in the one of the
collector and Manual mode. There a cut is still a copy.

This is safe because nothing in the language can change a Str, no text grows in place, and what is given to C is copied first,
with a zero after it. A program that writes to the bytes of a Str through raw memory now changes the texts cut from it too;
that was never allowed.

## Result

Ledger, 35,000 transactions, against the build before:

| | processor time | memory |
|---|---|---|
| our backend | 0.070 -> 0.069 s | 53 -> 44 MB |
| LLVM | 0.047 -> 0.045 s | 53 -> 45 MB |

The programs keep their size. The compiler compiles itself in the same time and memory.

## Under the collector and in Manual mode

A prototype with views under the collector took the ledger from 0.204 to 0.175 s and from 127 to 83 MB, more than any other
change to the layout is expected to give. Two things are open (artex-ynwy):

- The scans of the stack and of regions skip odd words, which are integers. The bytes of a view can start at an odd address, so
  that address alone would not keep them. No program was found that fails.
- Ten bytes cut from a file of 100 MB keep all of it. The build that frees nothing does not care.

Where single values are freed, a view has to be a borrow, a counted reference or a copy. Until that is decided it is a copy.

## Alternatives

- **Views only for long cuts.** Without a collector a view is never larger than a copy: 24 bytes against 24 + n.
- **Copy, with the bytes in the cell (ADR-0240, step 4).** 16 + n bytes against 24, so it wins for cuts of up to 8 bytes only.
