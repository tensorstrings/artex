# ADR-0202: No unwind tables, packed relocations, size-optimized compiler code

- Status: Accepted
- Date: 2026-12-25
- Tags: codegen, size, ADR-0144, ADR-0169

## Context

The algebra, fusion, table and prepared evaluator work took `axc` from 4.28 MB to 5.04 MB. About 1 MB of
it was not code: 500 KB of load-time relocations and 413 KB of exception-unwind tables. Nothing unwinds
an Artex frame: `raise` and early exits are branches, and a death prints and exits.

## Decision

1. Every function we emit is `nounwind`. Clang then writes no unwind table for it.
2. The compiler's own code is compiled with `optsize`. The runtime, the collector and the interpreter are
   not: programs spend their time there.
3. On Linux, `axc` is linked with packed relocations (`-z pack-relative-relocs`).
4. On Linux, `axc` and user programs are linked with `-z noseparate-code`, which removes the padding
   around the code.

## Measured (x86-64 Linux, clang 21)

| Compiler | Size | Emits itself in |
|---|---|---|
| before | 5.04 MB | 3.56 s |
| no unwind tables | 4.63 MB | 3.58 s |
| and packed relocations | 4.14 MB | 3.56 s |
| and `optsize` | 3.91 MB | 3.51 s |

`-Os` gave 4.01 MB. `-Oz` gave 3.99 MB and was slower. Merging identical functions changed nothing.

## Consequences

- A debugger or profiler cannot walk the stack of an Artex program through unwind tables. If we add DWARF
  debug information, that build must leave out `nounwind`.
- A program with packed relocations needs glibc 2.36 or newer. `axc` is built where it runs, so that is
  fine for it. User programs do not get this option, though it would save them 4 to 8 KB, because it
  would stop them on older systems.
- With `noseparate-code`, constants share pages with code. They are still read-only.
- A new `define` line must end in `) nounwind {`: the inlinable runtime copies cut that ending by length.
