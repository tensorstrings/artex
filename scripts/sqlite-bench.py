#!/usr/bin/env python3
"""sqlite-bench.py - how long do the shells take for the same queries, and how much memory?

    scripts/sqlite-bench.py [--rows 1000000] [--file big.db] [--runs 3] NAME=COMMAND...
    scripts/sqlite-bench.py own=./sqlite "real=sqlite3 -batch"

Python's sqlite3 module makes the file, with a fixed seed, unless it is there already. Each COMMAND gets the
file as its last argument and the queries on its standard input. The best of the runs counts; memory is the
most that the process had, from /usr/bin/time."""
import argparse, os, random, sqlite3, subprocess, sys, tempfile, time

WORDS = 'alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu'.split()


def make(path, rows):
    r = random.Random(7)
    con = sqlite3.connect(path)
    con.execute('PRAGMA journal_mode=OFF')
    con.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, a INTEGER, b REAL, c TEXT, d TEXT)')
    con.executemany('INSERT INTO t VALUES (?,?,?,?,?)', ((i, r.randint(0, 10**6), r.uniform(-1000, 1000), ' '.join(r.choice(WORDS) for _ in range(6)), 'key%08d' % r.randint(0, 10**8)) for i in range(1, rows + 1)))
    con.execute('CREATE INDEX t_a ON t (a)')
    con.execute('CREATE INDEX t_d ON t (d)')
    con.commit()
    con.close()


def queries(rows):
    r = random.Random(11)
    return [
        ('nothing', ['SELECT 1']),
        ('count(*)', ['SELECT count(*) FROM t']),
        ('scan, sum of two columns', ['SELECT sum(id), sum(b) FROM t']),
        ('scan, longest text', ['SELECT max(length(c)) FROM t']),
        ('scan with a filter', ["SELECT count(*), avg(b) FROM t WHERE b > 0.5 AND c LIKE '%mu%'"]),
        ('all rows written out', ['SELECT * FROM t']),
        ('GROUP BY, 1000 groups', ['SELECT a % 1000, count(*), sum(b) FROM t GROUP BY a % 1000']),
        ('ORDER BY, LIMIT 10', ['SELECT id, b FROM t ORDER BY b LIMIT 10']),
        ('ORDER BY, all rows', ['SELECT id FROM t ORDER BY b']),
        ('20000 lookups by rowid', ['SELECT c FROM t WHERE id = %d' % r.randint(1, rows) for _ in range(20000)]),
        ('20000 lookups by index', ['SELECT id, c FROM t WHERE a = %d' % r.randint(0, 10**6) for _ in range(20000)]),
        ('range of an index', ['SELECT count(*), sum(b) FROM t WHERE a BETWEEN 100000 AND 110000']),
    ]


def measure(cmd, path, qs):
    with tempfile.TemporaryFile() as f, tempfile.NamedTemporaryFile('r') as peak:
        f.write((';\n'.join(qs) + ';\n').encode())
        f.seek(0)
        t = time.monotonic()
        # a child of Python itself would begin with the memory of Python
        p = subprocess.run(['/usr/bin/time', '-o', peak.name, '-f', '%M'] + cmd.split() + [path], stdin=f, stdout=subprocess.DEVNULL)
        t = time.monotonic() - t
        if p.returncode != 0: sys.exit('%s: exit %d' % (cmd, p.returncode))
        return t, int(peak.read().split()[-1])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('shells', nargs='+', metavar='NAME=COMMAND')
    ap.add_argument('--rows', type=int, default=1000000)
    ap.add_argument('--file', default='sqlite-bench.db')
    ap.add_argument('--runs', type=int, default=3)
    ap.add_argument('--only', default='')
    a = ap.parse_args()
    if not os.path.exists(a.file): make(a.file, a.rows)
    shells = [s.split('=', 1) for s in a.shells]
    print('%-26s' % ('%d MB' % (os.path.getsize(a.file) >> 20)) + ''.join('%22s' % n for n, _ in shells))
    for name, qs in queries(a.rows):
        if a.only not in name: continue
        cells = []
        for _, cmd in shells:
            got = [measure(cmd, a.file, qs) for _ in range(a.runs)]
            cells.append('%8.3f s %8.1f MB' % (min(t for t, _ in got), max(m for _, m in got) / 1024))
        print('%-26s' % name + ''.join('%22s' % c for c in cells), flush=True)


if __name__ == '__main__': main()
