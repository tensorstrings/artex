# sqlite: a shell for SQLite files, in Artex

It opens a SQLite file and answers queries over one table. It only reads. The work is done by the package
[lib/sqlite](../../lib/sqlite), whose README lists the SQL that is known and what is refused.

```
scripts/ax build -o sqlite apps/sqlite/main.ax
./sqlite music.db "SELECT title, year FROM album ORDER BY year LIMIT 5"
./sqlite --csv music.db "SELECT * FROM album" > album.csv
./sqlite music.db .schema
./sqlite music.db                    # commands and queries, line by line; a query ends with ;
```

| Option | |
|---|---|
| `--table` | columns side by side (the default). The widths come from the first 1000 rows |
| `--csv`, `--json` | one row after the other |
| `--quote` | values as SQL would write them, which keeps the types apart |
| `--cache KB` | size of the page cache, 2048 otherwise |
| `--sort KB` | memory for rows that `ORDER BY` puts in order, 16384 otherwise; more of them go to a temporary file |

Commands: `.tables`, `.schema [NAME]`, `.mode MODE`, `.stats`, `.help`, `.quit`.

Exit status: 0, or 1 when a query failed, or 2 when the file cannot be opened or the command line is wrong.

A table of any size is read in a few megabytes (see the package). Only a session with many thousands of queries needs `AX_GC=1`, because
each one leaves about 8 KB.

Tests: `cd apps/sqlite && ../../scripts/ax test`.
