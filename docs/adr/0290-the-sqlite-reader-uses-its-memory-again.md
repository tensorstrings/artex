# ADR-0290: The SQLite reader uses its memory again

- Status: Proposed (2026-12-29); built
- Date: 2026-12-29
- Tags: library, packages, storage, memory, ADR-0258, ADR-0264, ADR-0270

## Context

The first reader (ADR-0264) made a value for each column of each row. A default build never gives values back, so a scan of a million rows
took 200 to 900 MB, and sorting them more than 1 GB. The collector kept that small and made everything slower. Owned memory
(ADR-0258) will free such values one day, but making and freeing five of them for each row still costs time.

## Decision

1. **A row is read into cells.** A cell is an `extern struct` outside the heap: a kind, a number or a place, and a length. All cells of a query are made
   before its first row. They begin with the three words of a `Str`, so the text in one can be read as a `Str` without a copy.
2. **What a row needs besides goes into a pool** that is emptied for the next row. What must live longer is copied: the least and largest value, the
   keys of groups, rows that wait for their order.
3. **Keys are bytes.** For groups and `DISTINCT`, two keys have the same bytes when SQL calls them equal. For `ORDER BY`, the order of
   the bytes is the order of the rows: descending columns are turned round, collations are applied, integers and reals share one form. So
   sorting knows nothing of types, and quicksort looks at 7 bytes at a time.
4. **Sorting has a limit**, 16 MB unless told otherwise. Beyond it, sorted runs go to one temporary file without a name. With `LIMIT` only the wanted rows are kept.
5. **Rare work still uses values** (`value.ax`): 64-bit integers, conversions, functions such as `hex`. It is written once, inside `with Region`, and
   correct before it is fast.
6. **`--table` takes its widths from the first 1000 rows** and writes the others while it reads them. The other way was a second pass over the table: twice the time, and the file may
   change between the two.
7. **`scan` is public.** `each` and `query` keep giving values.

## Consequences

- Memory no longer grows with the table in a default build, but for sums of reals until ADR-0270 is in the compiler. A statement leaves about 8 KB
  for its text and its plan. `scripts/sqlite-bench.py --build --c` shows time and memory beside the C library in each mode.
- A mistake in a pool is a wrong answer and not a fault: a cell may point to bytes that were given up. The rules are in the heads of `cell.ax` and `tree.ax`, the
  cursor keeps a copy of its page, and `sqlite-compare.py` runs with a cache of 1 KB and a sort limit of 1 KB for a part of its files.
- `bytes.ax` stays. `std::sys::read_at` takes twice the time for a page that the system has in memory and leaves 77 bytes for each call, and
  `std::bytes::u32be` takes 1.3 (own back end) to 1.8 times (LLVM) as long as `be32` (artex-6jlh).

## Alternatives

| Way | Why not |
|---|---|
| Wait for owned memory | it frees the values, but a scan would still make five million of them |
| Ask for `AX_GC=1` | time, and a library cannot choose the build of the program |
| Compile the query to closures or bytecode | most of the time goes to pages, varints and cells; the tree of the expression is a small part |
| Map the file into memory | a file cut during the read would end the process (ADR-0264) |
