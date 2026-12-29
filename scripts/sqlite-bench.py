#!/usr/bin/env python3
"""sqlite-bench.py - the same queries in C, Rust and Artex: time, processor time, memory and size of the program.

    scripts/sqlite-bench.py [--file big.db] [--runs 7] [--only TEXT] [--build] [--c] [NAME=COMMAND...]
    scripts/sqlite-bench.py --build --c command="sqlite3 -batch -csv" rust=/path/to/shell --copy rust

  --build   builds apps/sqlite with both back ends in each memory mode: own own-gc own-manual own-drops, llvm llvm-gc ..
  --c       compiles the small program below (cc -O2) on the libsqlite3 of the system: `c`
  --copy N  gives N a file of its own, for a program that may write beside the file (Turso opens it for writing)

Python's sqlite3 module makes the file, with a fixed seed, unless it is there already. Each COMMAND gets the file as its last
argument and the queries on its standard input, and writes the rows as CSV to /dev/null. The file is read once before.

All programs run one query in turn, in another order each round, so that a busy machine is busy for all of them. A cell shows
the median of the time, the least and the most, the median of the processor time (user and system), and the most memory.

WHAT IS NOT FAIR. SQLite writes a real with 15 digits and the others with as many as it takes to read it back. `command` also
sets up a shell. Rust here means an engine written in Rust; it is younger than SQLite and made for more than reading. The programs in
Artex read only one table and know less SQL. `c` uses the library of the system, whose code does not count for its size."""
import argparse, os, random, shutil, sqlite3, statistics, subprocess, sys, tempfile, time

WORDS = 'alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu'.split()
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# What a program on the C library does for such a shell: prepare, step, write.
C = r'''
#include <sqlite3.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void field(const char *s, int n) {
    int quote = n == 0;
    for (int i = 0; i < n && !quote; i++) quote = s[i] == ',' || s[i] == '"' || s[i] == '\n' || s[i] == '\r';
    if (!quote) { fwrite_unlocked(s, 1, n, stdout); return; }
    putchar_unlocked('"');
    for (int i = 0; i < n; i++) { if (s[i] == '"') putchar_unlocked('"'); putchar_unlocked(s[i]); }
    putchar_unlocked('"');
}

int main(int argc, char **argv) {
    sqlite3 *db;
    if (sqlite3_open_v2(argv[1], &db, SQLITE_OPEN_READONLY, 0)) return 2;
    static char out[65536];
    setvbuf(stdout, out, _IOFBF, sizeof out);
    char *line = 0;
    size_t room = 0;
    while (getline(&line, &room, stdin) > 0) {
        sqlite3_stmt *q;
        if (sqlite3_prepare_v2(db, line, -1, &q, 0)) { fprintf(stderr, "%s\n", sqlite3_errmsg(db)); return 1; }
        int n = sqlite3_column_count(q), r;
        while ((r = sqlite3_step(q)) == SQLITE_ROW) {
            for (int i = 0; i < n; i++) {
                if (i) putchar_unlocked(',');
                if (sqlite3_column_type(q, i) != SQLITE_NULL) { const char *s = (const char *)sqlite3_column_text(q, i); field(s, sqlite3_column_bytes(q, i)); }
            }
            putchar_unlocked('\n');
        }
        if (r != SQLITE_DONE) return 1;
        sqlite3_finalize(q);
    }
    return 0;
}
'''

MODES = [('', {}), ('-gc', {'AX_GC': '1'}), ('-manual', {'AX_MEMORY': 'manual'}), ('-drops', {'AX_DROPS': '1'})]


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
        ('sum of two columns', ['SELECT sum(id), sum(b) FROM t']),
        ('filter on an integer', ['SELECT count(*), sum(a) FROM t WHERE a % 7 = 3']),
        ('longest text', ['SELECT max(length(c)) FROM t']),
        ('filter on real and LIKE', ["SELECT count(*), avg(b) FROM t WHERE b > 0.5 AND c LIKE '%mu%'"]),
        ('all rows written out', ['SELECT * FROM t']),
        ('GROUP BY, 1000 groups', ['SELECT a % 1000, count(*), sum(b) FROM t GROUP BY a % 1000']),
        ('GROUP BY, 1 million groups', ['SELECT count(*) FROM t GROUP BY c LIMIT 1']),
        ('ORDER BY, LIMIT 10', ['SELECT id, b FROM t ORDER BY b LIMIT 10']),
        ('ORDER BY, LIMIT 10000', ['SELECT id, c FROM t ORDER BY b LIMIT 10000']),
        ('ORDER BY, all rows', ['SELECT id FROM t ORDER BY b']),
        ('ORDER BY a text, whole rows', ['SELECT * FROM t ORDER BY c, id']),
        ('20000 lookups by rowid', ['SELECT c FROM t WHERE id = %d' % r.randint(1, rows) for _ in range(20000)]),
        ('20000 lookups by index', ['SELECT id, c FROM t WHERE a = %d' % r.randint(0, 10**6) for _ in range(20000)]),
        ('range of an index', ['SELECT count(*), sum(b) FROM t WHERE a BETWEEN 100000 AND 110000']),
    ]


def measure(cmd, path, text):
    """Seconds, seconds of the processor, megabytes."""
    text.seek(0)
    with tempfile.NamedTemporaryFile('r') as peak:
        t = time.monotonic()
        # a child of Python itself would begin with the memory of Python
        p = subprocess.Popen(['/usr/bin/time', '-o', peak.name, '-f', '%M'] + cmd + [path], stdin=text, stdout=subprocess.DEVNULL)
        _, status, use = os.wait4(p.pid, 0)
        t = time.monotonic() - t
        p.returncode = os.waitstatus_to_exitcode(status)
        if p.returncode != 0: sys.exit('%s: exit %d' % (cmd, p.returncode))
        return t, use.ru_utime + use.ru_stime, int(peak.read().split()[-1]) / 1024


def build(home):
    made = []
    for back, flag in [('own', []), ('llvm', ['--backend=llvm'])]:
        for mode, env in MODES:
            out = os.path.join(home, back + mode)
            subprocess.run([ROOT + '/scripts/ax', 'build', *flag, '-o', out, ROOT + '/apps/sqlite/main.ax'], env={**os.environ, **env}, check=True, stdout=subprocess.DEVNULL)
            made.append((back + mode, [out, '--csv']))
    return made


def compile_c(home):
    out = os.path.join(home, 'c')
    subprocess.run(['cc', '-O2', '-D_GNU_SOURCE', '-x', 'c', '-', '-o', out, '-lsqlite3'], input=C.encode(), check=True)
    return [('c', [out])]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('programs', nargs='*', metavar='NAME=COMMAND')
    ap.add_argument('--rows', type=int, default=1000000)
    ap.add_argument('--file', default='sqlite-bench.db')
    ap.add_argument('--runs', type=int, default=7)
    ap.add_argument('--only', default='')
    ap.add_argument('--build', action='store_true')
    ap.add_argument('--c', action='store_true')
    ap.add_argument('--copy', default='')
    a = ap.parse_intermixed_args()
    if not os.path.exists(a.file): make(a.file, a.rows)
    with tempfile.TemporaryDirectory(prefix='sqlite-bench-') as home:
        programs = [(n, c.split()) for n, c in (s.split('=', 1) for s in a.programs)]
        programs = (compile_c(home) if a.c else []) + programs + (build(home) if a.build else [])
        files = {n: a.file for n, _ in programs}
        if a.copy: files[a.copy] = shutil.copy(a.file, os.path.join(home, 'copy.db'))
        for f in set(files.values()):
            with open(f, 'rb') as g:
                while g.read(1 << 20): pass
        print('%s: %d MB, %d rounds; the library of Python is SQLite %s' % (a.file, os.path.getsize(a.file) >> 20, a.runs, sqlite3.sqlite_version))
        for n, c in programs: print('  %-12s %8.2f MB  %s' % (n, os.path.getsize(shutil.which(c[0])) / 1e6, ' '.join(c)))
        for name, qs in queries(a.rows):
            if a.only not in name: continue
            got = {n: [] for n, _ in programs}
            with tempfile.TemporaryFile() as text:
                text.write((';\n'.join(qs) + ';\n').encode())
                text.flush()
                for i in range(a.runs):
                    for n, c in random.Random(i).sample(programs, len(programs)): got[n].append(measure(c, files[n], text))
            print('\n%s\n  %-12s %8s %17s %9s %9s' % (name, '', 'seconds', 'least .. most', 'cpu', 'MB'))
            for n, _ in programs:
                t, cpu, mb = zip(*got[n])
                print('  %-12s %8.3f %8.3f .. %.3f %9.3f %9.1f' % (n, statistics.median(t), min(t), max(t), statistics.median(cpu), max(mb)), flush=True)


if __name__ == '__main__': main()
