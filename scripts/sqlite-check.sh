#!/usr/bin/env bash
# The SQLite package and its shell (ADR-0264): their tests, then random files, queries and damaged files against Python's sqlite3.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
for d in lib/sqlite apps/sqlite; do ( cd "$root/$d" && "$root/scripts/ax" test ); done
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
AX_GC=1 "$root/scripts/ax" build -o "$t/sqlite" "$root/apps/sqlite/main.ax"
python3 "$root/scripts/sqlite-compare.py" --seed 1 --dbs 12 --queries 50 --damaged 300 --writer 1 "$t/sqlite"
# --table writes while it reads: the widths come from the first 1000 rows, and a wider value further on only moves its own line
python3 - "$t" <<'PY'
import sqlite3, subprocess, sys
db = sys.argv[1] + '/long.db'
con = sqlite3.connect(db)
con.execute('CREATE TABLE t (n INTEGER, s TEXT)')
con.executemany('INSERT INTO t VALUES (?, ?)', ((i, 'x' * (i % 5 + (20 if i == 2500 else 0))) for i in range(3000)))
con.commit()
got = subprocess.run([sys.argv[1] + '/sqlite', db, 'SELECT n, s, n FROM t'], stdout=subprocess.PIPE, check=True, text=True).stdout.split('\n')
want = ['%3s  %-4s  %3s' % x for x in [('n', 's', 'n'), ('---', '----', '---')] + [(i, 'x' * (i % 5 + (20 if i == 2500 else 0)), i) for i in range(3000)]] + ['']
assert got == want, next(x for x in zip(got, want) if x[0] != x[1])
# a primary key with a collation of the program that made the file: rows are found without it, and only the column itself is refused
db = sys.argv[1] + '/own.db'
con = sqlite3.connect(db)
con.create_collation('own', lambda a, b: (a > b) - (a < b))
con.execute('CREATE TABLE t (a INT, k TEXT COLLATE own, n INT, PRIMARY KEY (a, k)) WITHOUT ROWID')
con.execute('CREATE INDEX tn ON t (n)')
con.executemany('INSERT INTO t VALUES (?, ?, ?)', ((i % 3, 'k%d' % i, i) for i in range(9)))
con.commit()
for q, want, code in [('count(*) FROM t', '9\n', 0), ('n FROM t WHERE a = 1 ORDER BY n', '1\n4\n7\n', 0), ('a FROM t WHERE n = 5', '2\n', 0), ("n FROM t WHERE k = 'k5'", 'no collation', 1)]:
    p = subprocess.run([sys.argv[1] + '/sqlite', '--csv', db, 'SELECT ' + q], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    assert want in p.stdout and (p.returncode != 0) == code, (q, p)
PY
