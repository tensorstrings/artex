# sqlite: read SQLite files in Artex

A package that opens SQLite database files and answers `SELECT` over one table. It is written in Artex alone and does not use
the C library. It never writes to a file. [apps/sqlite](../../apps/sqlite) is a shell on it. Why it is made this way: ADR-0264 and ADR-0290.

```
// artex.pkg
dep sqlite = ../../lib/sqlite
```

```
use sqlite::{close, open, query}
use sqlite::fault::{show_fault}
use sqlite::value::{VInt, VText, Value}
use std::option::{Err, Ok}

fn main() -> i64 {
    match open("music.db") {
        Err(f) => print(show_fault(f)),
        Ok(db) => {
            match query(db, "SELECT title, year FROM album WHERE year > 1990 ORDER BY year LIMIT 5") {
                Err(f) => print(show_fault(f)),
                Ok(rs) => {
                    for row in rs.rows { print(line(row)) }
                },
            }
            close(db)
        },
    }
    0
}

fn line(row: List[Value]) -> Str {
    match (row[0], row[1]) {
        (VText(t), VInt(y)) => "${y} ${t}",
        _ => "a row of other types",
    }
}
```

| Function | What it does |
|---|---|
| `open(path)`, `open_with(path, cache, sort)` | open a file; the second sets how many bytes the page cache and rows that are sorted may take, 2 MB and 16 MB otherwise |
| `query(db, sql)` | all rows of the answer, in memory |
| `each(db, sql, head, f)` | hand each row to `f` as it is found, until `f` answers `false` |
| `scan(db, sql, head, f)` | the same for many rows: `f` gets one `Row` that is filled again and again |
| `tables(db)`, `schema_items(db)` | names of the tables; everything in `sqlite_schema` |
| `page_counts(db)` | pages read from the file and found in the cache |
| `close(db)` | close it |

## Values

`VNull`, `VInt(i64)`, `VWide(high, low)`, `VReal(f64)`, `VText(Str)`, `VBlob(Str)`. Integers of SQLite have 64 bits and those of
Artex 63. One that does not fit is a `VWide`, which means `high * 2^32 + low`. It is never cut off. Text is UTF-8 whatever the
file holds.

## Many rows

`query` and `each` make a new value for each column. `scan` makes none: a `Row` is a view of the page, good until `f` returns.
The functions of `sqlite::row` read it.

```
use sqlite::{Db, scan}
use sqlite::row::{Row, Text, kind, text}

// how many bytes the texts of the first column have
fn bytes_of(db: Db, sql: Str) -> i64 {
    let sum = alloc[i64](1)
    scan(db, sql, fn(names: List[Str]) => 0, fn(row: Row) => count(sum, row))
    sum[0]
}

fn count(sum: Ptr[i64], row: Row) -> Bool {
    if kind(row, 0) == Text { sum[0] := sum[0] + len(text(row, 0)) }
    true
}
```

`width(row)`, `kind(row, i)`, `text(row, i)`, `value(row, i)` and `values(row)` (copies to keep), `add_number(buf, row, i, numbers)`.

## Faults

Every fault is an `Err(Fault)` with a `kind`, a message, and `at`: the byte of the query, or -1.

| Kind | Meaning |
|---|---|
| `open` | the file cannot be opened or read |
| `format` | it is not a SQLite file, or of a kind that is not known |
| `corrupt` | the file is damaged |
| `journal` | a write was cut off or is going on; SQLite must open the file once |
| `changed` | another program wrote to the file during the query |
| `syntax`, `name` | the query is wrong, or names something that is not there |
| `refused` | SQL that SQLite knows and this package does not |
| `value` | such as an integer sum beyond 64 bits |
| `closed` | the database was closed |
| `temp` | the temporary file for sorting cannot be made, written or read |

## What is there

**Files:** all page sizes, tables and indexes of any depth, overflow pages, all serial types, UTF-8 and UTF-16, `WITHOUT ROWID`,
auto-vacuum, columns added later with their defaults, and a WAL file beside the database with its checksums.

**Queries:** `SELECT [DISTINCT] ... FROM one table [WHERE] [GROUP BY] [HAVING] [ORDER BY] [LIMIT] [OFFSET]`, with three-valued logic,
affinity, the collations `BINARY`, `NOCASE` and `RTRIM`, `CASE`, `CAST`, `BETWEEN`, `IN (list)`, `LIKE`, `GLOB`, and the operators of
SQLite. Functions: `abs char coalesce hex ifnull iif instr length lower ltrim max min nullif octet_length quote replace round rtrim
sign substr trim typeof unicode upper`. Aggregates: `count sum total avg min max group_concat string_agg`, also with `DISTINCT`.
The rowid, a primary key or an index is used where that helps.

**Refused, with the place in the query:** joins, queries inside queries, `UNION` and its like, `WITH`, window functions, `FILTER`,
parameters, JSON operators, `REGEXP` and `MATCH`, views, virtual tables, computed columns, and every statement that writes.
Date functions, `printf` and `random` are not there either.

## Where it differs from SQLite

- Text with very many digits becomes the nearest `f64`. SQLite is sometimes one unit in the last place off.
- Without `ORDER BY` the order of rows can differ. So can which one of several equal values `DISTINCT` shows (`1` or `1.0`).
- A sum of integers that leaves 64 bits on its way is refused. SQLite may add in the order of an index, so it can refuse other sums.
- `rowid = -9223372036854775808.0` finds that row. SQLite does not find it by a real.
- In UTF-16 files SQLite reads a number at the start of a text such as `'1.5é'` as 1. Here it is 1.5.
- A damaged file can give a fault here and rows there, or the other way round. SQLite sometimes answers from an index alone where
  this package reads the table.

## Other programs that write

No locks are taken. The marks that every writer moves are compared before and after a query. `query` runs again when they moved,
up to 20 times. With `each` the rows are out already, so a fault of kind `changed` at the end means: do not trust them.
**A writer with `journal_mode=MEMORY` or `OFF` leaves no mark while it writes.** Do not read a file while such a program writes to it.

## Memory

In every build, also the default one that never gives values back:

| Work | Memory |
|---|---|
| walking over a table, filters, sums, lookups | about 3 MB, and the page cache as it fills |
| `ORDER BY` | the `sort` limit, 16 MB; what is more goes to a temporary file without a name in `$TMPDIR` or `/tmp` |
| `ORDER BY` with `LIMIT` | the wanted rows only, up to the same limit |
| `GROUP BY`, `DISTINCT`, `count(DISTINCT x)` | the groups or the values that are different |

A statement itself leaves about 8 KB behind in the default build, for its text and its plan. A program that asks many thousands of
them should be built with `AX_GC=1`. `query` and `each` give values, which a default build keeps; `scan` does not.
In a default or `AX_GC=1` build each real that is added up takes 16 bytes and more until ADR-0270 is in the compiler.

## Tests

```
cd lib/sqlite && ../../scripts/ax test
scripts/sqlite-compare.py ./sqlite            # random files and queries against Python's sqlite3, damaged files, a writer
scripts/sqlite-bench.py --build --c command="sqlite3 -batch -csv"    # time and memory against C
```

The parts, from below: `bytes.ax` (raw memory and the file), `pager.ax` (pages), `cell.ax` (values outside the heap), `tree.ax`
(rows), `order.ax` and `sort.ax` (sorting), `keys.ax` (groups), `lex.ax`, `parse.ax`, `plan.ax`, `eval.ax`, `funs.ax`, `exec.ax`.
