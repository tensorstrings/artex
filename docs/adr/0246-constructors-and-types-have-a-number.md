# ADR-0246: Constructors and types have a number

- Status: Accepted
- Date: 2026-12-28
- Tags: performance, runtime, ADR-0152, ADR-0159, ADR-0218
- Beads: artex-0n8i.3

## Context

A value of a struct or enum holds the name of its constructor, and a match arm and a Cast compared that name as text: the
length, then the bytes. A match over an enum with 28 variants did that up to 28 times, and a Cast to an enum searched
a table of the names. In a build of the compiler by itself this took 21 % of the time.

The compiler also paid for a collector that it switches off (ADR-0119). Each cell came from `calloc`, and the system served
a page fault for every 4 KB of 2 GB.

## Decision

1. A constructor has a number, made from its name and its count of fields. A type has one, made from its name. Both are under
   2^31 and even, so they fit an instruction.
2. Every struct or enum value gets its name from a constant that the compiler writes. That constant now holds the two numbers
   behind the name. The layout of the value itself does not change.
3. A match reads the constructor's number once. An arm compares it with a constant.
4. A Cast to a struct or enum compares the type's number. There are no tables of names any more.
5. A region that copies a value out (ADR-0153) keeps its name instead of copying it, as a copy would lack the numbers.
6. With the collector switched off, cells come from the windows of ADR-0218, as in a program built without one. Texts that
   are part of another text are views then too (ADR-0242).

Two names could have one number. The compiler keeps the names of a module by their numbers, and when two clash it stops and
says which one to rename. For 1,000 names the chance is about 1 in 4,000.

## Consequences

The compiler compiling itself (`axc emit`), x86-64 Linux:

| | before | after |
|---|---|---|
| time | 5.46 s | 3.11 s |
| memory | 2.16 GB | 1.55 GB |
| size of `axc` | 3,658,752 | 3,559,104 |
| `axc check` on the compiler | 3.48 s | 2.03 s |
| building a one-line program | 15.0 ms | 13.7 ms |
| an evaluator that matches over 9 constructors: own backend | 67 ms | 34 ms |
| the same, LLVM | 33 ms | 25 ms |

A value made by other means than a constructor expression has no numbers. There is none today. An f32 array is such a cell with no name,
and it answers 0.

## Alternatives

- **The number in the value itself**, in the word of its kind or of its length. One load less, but every reader of these words
  would have to mask it.
- **A jump table.** LLVM makes one from the comparisons when it pays. Our own backend compares in order; a miss is one
  comparison of a register with a constant.
- **A sorted table of numbers per type for the Cast.** The type's own number needs no search.

## Amendment (2026-12-29, ADR-0249 stage 2)

The compiler no longer stops when two names have one number: the second takes the next free number. Nobody can rename a type in a dependency.
