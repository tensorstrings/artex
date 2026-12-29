# ADR-0264: SQLite files are read by a package in Artex

- Status: Proposed (2026-12-29); steps Q1 and Q2 built
- Date: 2026-12-29
- Tags: library, packages, storage, ADR-0068, ADR-0249, ADR-0258

## Context

Real programs meet SQLite files. `docs/design/std-for-real-programs-2026-12-29.md` section 7 weighs calling the C library against reading the format
natively, and the owner chose the second. This record is about the reader and the queries over one table.

## Decision

1. **A package, not a part of `std`.** `lib/sqlite` is used with a `dep` line. A program that does not name it stays as it was, and `std` stays small. The shell
   in `apps/sqlite` uses it as any other program would.
2. **An integer that needs 64 bits is a value of its own**, `VWide(high, low)`. Comparison, sorting and arithmetic know it. Refusing it would make whole
   tables unreadable, and rounding it would be wrong.
3. **Every fault is a value.** Inside, faults are one effect, `sq_fail`; the public functions turn it into `Err(Fault)`. Page numbers, sizes and
   offsets from the file are tested before use, and every walk through a tree has a budget, so a page that points to itself ends in a fault.
4. **What is not known is refused by name**, with the place in the query. No clause is skipped in silence.
5. **An index only picks candidates.** `WHERE` is tested again on every row.
6. **No locks.** The change counter, the size, the journal and the WAL header and tail are compared before and after each query. `query` tries again.
7. **Raw bytes sit in one module**, `bytes.ax`, so that a `Bytes` type of the library can replace its inside.
8. **SQLite is the test.** `scripts/sqlite-compare.py` makes random files and queries with a fixed seed and compares values and their types.

## Consequences

- Programs can read SQLite files with no C at all. The shell is one file of about 0.7 MB.
- A writer with `journal_mode=MEMORY` or `OFF` leaves no mark while it writes, so a query beside it can be wrong unseen. The test found 3 such answers in about
  10,000. Only SQLite's own file locks (`fcntl`) close this gap. Writing (Q3, Q4) needs them anyway.
- The default build keeps all memory. Large files want `AX_GC=1` until owned memory (ADR-0258) is there.

## Alternatives

| Way | Why not |
|---|---|
| Call the C library | the runtime has no C (ADR-0068), and a fault in it ends the program |
| A module of `std` | every release of `std` would carry an engine that few programs need |
| Map or read the whole file | memory grows with the file, and a file cut during the read would end the process |
| Refuse 64-bit integers | hashes and identifiers of other programs use them |
