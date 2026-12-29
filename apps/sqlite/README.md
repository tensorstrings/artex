# sqlite: a shell for SQLite files, in Artex

It opens a SQLite file and answers queries over one table. It only reads. The work is done by the package
[lib/sqlite](../../lib/sqlite), whose README lists the SQL that is known and what is refused.

```
AX_GC=1 scripts/ax build -o sqlite apps/sqlite/main.ax
./sqlite music.db "SELECT title, year FROM album ORDER BY year LIMIT 5"
./sqlite --csv music.db "SELECT * FROM album" > album.csv
./sqlite music.db .schema
./sqlite music.db                    # commands and queries, line by line; a query ends with ;
```

| Option | |
|---|---|
| `--table` | columns side by side (the default); all rows are kept in memory first |
| `--csv`, `--json` | one row after the other |
| `--quote` | values as SQL would write them, which keeps the types apart |
| `--cache KB` | size of the page cache, 2048 otherwise |

Commands: `.tables`, `.schema [NAME]`, `.mode MODE`, `.stats`, `.help`, `.quit`.

Exit status: 0, or 1 when a query failed, or 2 when the file cannot be opened or the command line is wrong.

`AX_GC=1` keeps memory small on large files. Without it the shell is faster and uses hundreds of megabytes for a million rows.

Tests: `cd apps/sqlite && ../../scripts/ax test`.
