#!/usr/bin/env python3
"""Compare lib/sqlite with the real SQLite library (Python's sqlite3 module).

  scripts/ax build -o /tmp/shell apps/sqlite/main.ax
  scripts/sqlite-compare.py /tmp/shell [--seed 1] [--dbs 60] [--queries 60] [--damaged 300]

The library makes files with random tables: all page sizes and encodings, deep trees, large blobs, deleted
rows, vacuumed files, a WAL file left behind. Both answer the same random queries, and the answers must be
the same, with their types and every bit of a real. Then files are damaged: whatever is in them, the shell
must answer or name a fault, in time. Last, the library writes while the shell reads. The same seed gives
the same queries, and the same files but for the rowids that the library picks at random. Exit status 1
when anything differs. The files stay in a new directory under $TMPDIR; its name is printed.
"""
import argparse, collections, math, os, random, re, shutil, sqlite3, struct, subprocess, sys, tempfile, threading, time

KINDS = 'open format corrupt journal changed syntax name refused value closed temp'.split()
PAGES = [512, 1024, 2048, 4096, 8192, 16384, 32768, 65536]
MARK = 'mark-of-the-comparison'


# ── the shell ────────────────────────────────────────────────────────────────────────────────────────
def literals(s):
    """The rows of `--quote` output."""
    rows, row, i, n = [], [], 0, len(s)
    while i < n:
        if s[i:i + 1] == b"'":
            out = bytearray()
            i += 1
            while True:
                j = s.index(b"'", i)
                out += s[i:j]
                if s[j + 1:j + 2] == b"'":
                    out += b"'"
                    i = j + 2
                else:
                    i = j + 1
                    break
            row.append(('t', bytes(out)))
        elif s[i:i + 2] == b"X'":
            j = s.index(b"'", i + 2)
            row.append(('b', bytes.fromhex(s[i + 2:j].decode())))
            i = j + 1
        else:
            j = i
            while j < n and s[j:j + 1] not in (b'|', b'\n'):
                j += 1
            w = s[i:j].decode()
            row.append(('n',) if w == 'NULL' else ('r', float(w)) if any(c in w for c in '.eInf') else ('i', int(w)))
            i = j
        if s[i:i + 1] == b'\n':
            rows.append(row)
            row = []
        elif s[i:i + 1] != b'|':
            raise ValueError('cannot read %r' % s[max(0, i - 40):i + 40])
        i += 1
    return rows


def ask(shell, db, queries, timeout=60, cache=None, sort=None):
    """The answer to each query: a list of rows, or the text of the error."""
    text = '\n'.join("%s;\nSELECT '%s %d';" % (q, MARK, i) for i, q in enumerate(queries)) + '\n'
    cmd = [shell, '--quote'] + (['--cache', str(cache)] if cache else []) + (['--sort', str(sort)] if sort else []) + [db]
    p = subprocess.run(cmd, input=text.encode(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    out, rest = [], p.stdout
    for i in range(len(queries)):
        end = ("'%s %d'\n" % (MARK, i)).encode()
        k = rest.find(end)
        if k < 0:
            raise RuntimeError('exit %d, no answer to %r: %r' % (p.returncode, queries[i], rest[-600:]))
        part, rest = rest[:k], rest[k + len(end):]
        e = part.rfind(b'error: ') if part.startswith(b'error: ') or b'\nerror: ' in part else -1
        out.append(part[e:].decode('utf-8', 'replace') if e >= 0 else literals(part))
    return out


def typed(v):
    if v is None: return ('n',)
    if isinstance(v, int): return ('i', v)
    if isinstance(v, float): return ('r', v)
    if isinstance(v, str): return ('t', v.encode())
    return ('t', bytes(v)) if isinstance(v, Text) else ('b', bytes(v))


class Text(bytes):
    pass


def truth(con, q):
    try:
        return [[typed(v) for v in r] for r in con.execute(q)]
    # a message with a damaged name in it is no text for Python, and a damaged length can ask for all memory
    except (sqlite3.Error, UnicodeDecodeError, MemoryError) as e:
        return 'error: ' + str(e)


def by_rowid(path, q):
    """What the library says when it has no index to go through, so that it visits the rows as they are in the table."""
    con, copy = connect(path), sqlite3.connect(':memory:')
    con.backup(copy)
    con.close()
    for (n,) in copy.execute("SELECT name FROM sqlite_master WHERE type = 'index' AND sql IS NOT NULL").fetchall(): copy.execute('DROP INDEX "%s"' % n)
    copy.text_factory = Text
    w = truth(copy, q)
    copy.close()
    return w


def agree(g, w, fixed):
    """The same rows, and in the same order when the query fixes it."""
    if isinstance(w, str): return False
    return bits(g) == bits(w) if fixed else sorted(bits(g)) == sorted(bits(w))


def with_exact(path, q):
    """What the library says when each real in the query comes to it as a number: from a text it sometimes takes the neighbour."""
    vals, con = [], connect(path)

    def number(m):
        if m[0][0] == "'": return m[0]
        vals.append(float(m[0]))
        return '?'

    q = re.sub(r"'(?:[^']|'')*'|(?<![\w.])\d+(?:\.\d+(?:e[+-]?\d+)?|e[+-]?\d+)", number, q)
    try: return [[typed(v) for v in r] for r in con.execute(q, vals)]
    except sqlite3.Error: return []
    finally: con.close()


def bits(rows):
    return [[('r', struct.pack('>d', c[1])) if c[0] == 'r' else c for c in r] for r in rows]


def near(w, g):
    """Equal but for the last two bits of reals? The library rounds a text of many digits less exactly than strtod."""
    if len(w) != len(g) or any(len(x) != len(y) for x, y in zip(w, g)): return False
    for x, y in zip(w, g):
        for (k, *a), (l, *b) in zip(x, y):
            if k != l or a != b and (k != 'r' or abs(int.from_bytes(a[0], 'big') - int.from_bytes(b[0], 'big')) > 2): return False
    return True


def same_groups(w, g):
    """Equal when 1 is 1.0 and 'A' is 'a'? Which of the values that are equal DISTINCT shows depends on the way to the rows."""
    def plain(c):
        if c[0] == 'r': return ('i', float(struct.unpack('>d', c[1])[0]) + 0.0)
        return ('i', float(c[1])) if c[0] == 'i' else (c[0], c[1].rstrip(b' ').lower()) if c[0] == 't' else c
    return sorted([[plain(c) for c in r] for r in w]) == sorted([[plain(c) for c in r] for r in g])


# ── files ────────────────────────────────────────────────────────────────────────────────────────────
WORDS = ['', 'a', 'A', 'b', 'B', 'abc', 'ABC', 'Abc ', 'abc  ', 'zoo', '10', '9', ' 12 ', '1e2', '0x10', '-3', '3.50', '1.0', '12abc', 'é', 'É', '日本', '😀 x', 'a%b', 'a_b', '[x]', "it's",
         '9223372036854775807', '9223372036854775808', '-9223372036854775808', '4611686018427387904', '.5', '5.', '1e400', 'inf', 'nan', '+7', '--1', '1 2']
INTS = [0, 1, -1, 2, 3, 7, 10, 127, 128, -128, -129, 255, 32767, 32768, -32769, 8388607, 8388608, 2**31 - 1, 2**31, -2**31 - 1, 2**47 - 1, 2**47, -2**47 - 1, 2**53, 2**53 + 1, 2**61, 2**62 - 1, 2**62,
        -2**62, -2**62 - 1, 2**63 - 1, -2**63]
REALS = [0.0, -0.0, 0.5, 1.5, 2.5, -2.5, 1 / 3, 0.1, 0.1 + 0.2, 1e15, 123456789012345.6, 1e16, 1e-4, 1e-5, 1.5e300, 5e-324, 2.0**53, 2.0**62, 2.0**63, -2.0**63, 1e19, 100.0, 1e100, 9.995, 2.675, 1.005, 0.125]


def value(r, kind=None):
    k = kind or r.choice('niiiirrttttb')
    if k == 'n': return None
    if k == 'i': return r.choice(INTS) if r.random() < .3 else r.randint(-20, 20) if r.random() < .6 else r.randint(-10**6, 10**12)
    if k == 'r': return r.choice(REALS) if r.random() < .4 else r.randint(-40, 40) / 4 if r.random() < .5 else r.uniform(-1e6, 1e6) * 10.0**r.randint(-12, 12)
    if k == 't': return r.choice(WORDS) if r.random() < .6 else ''.join(r.choice('abcABC xyz019é') for _ in range(r.randint(0, 12)))
    return bytes(r.randint(0, 255) for _ in range(r.randint(0, 9)))


def tame(v):
    """In a file of UTF-16 the library passes the bytes of a blob that is no UTF-16 on as they are; ours are UTF-8 inside."""
    return bytes(b & 127 for b in v + v) if isinstance(v, bytes) else v


def lit(v):
    if v is None: return 'NULL'
    if isinstance(v, bytes): return "x'%s'" % v.hex()
    if isinstance(v, str): return "'%s'" % v.replace("'", "''")
    if isinstance(v, float): return repr(v) if math.isfinite(v) else '9e999'
    return str(v)


TYPES = ['', 'INTEGER', 'INT', 'TEXT', 'VARCHAR(20)', 'REAL', 'DOUBLE', 'NUMERIC', 'DECIMAL(5,2)', 'BLOB', 'DATE']
Table = collections.namedtuple('Table', 'name cols key rowid values wide')


def make_table(r, con, name, small):
    n = r.randint(1, 6)
    cols = ['c%d' % i for i in range(n)]
    defs, key = [], None
    for c in cols:
        defs.append('%s %s%s' % (c, r.choice(TYPES), r.choice(['', '', '', ' COLLATE NOCASE', ' COLLATE RTRIM'])))
    form = r.choice(['alias', 'alias', 'rowid', 'without', 'text', 'pair'])
    tail = ''
    if form == 'alias':
        cols, key = ['id'] + cols, 'id'
        defs.insert(0, 'id INTEGER PRIMARY KEY')
    elif form in ('without', 'text'):
        cols, key = ['id'] + cols, 'id'
        defs.insert(r.randint(0, len(defs)), 'id %s PRIMARY KEY%s' % (r.choice(['INTEGER', 'INT', 'TEXT']) if form == 'without' else 'TEXT', r.choice(['', ' DESC'])))
        cols = [d.split()[0] for d in defs]
        tail = ' WITHOUT ROWID' if form == 'without' else ''
    elif form == 'pair':
        cols = ['k1', 'k2'] + cols
        defs = ['k1 INT', 'k2 TEXT%s' % r.choice(['', ' COLLATE NOCASE'])] + defs
        r.shuffle(defs)
        cols = [d.split()[0] for d in defs]
        defs.append('PRIMARY KEY (k2%s, k1)' % r.choice(['', ' DESC']))
        tail = r.choice(['', ' WITHOUT ROWID'])
    if r.random() < .2: defs.append("CHECK (1 < 2 AND ',' <> ')')")
    con.execute('CREATE TABLE %s (%s)%s' % (name, ', '.join(defs), tail))
    rows = r.choice([0, 1, 7, 40]) if small else r.choice([0, 3, 60, 400, 2500])
    pool = {c: [value(r) for _ in range(12)] for c in cols}
    if r.random() < .5:
        # columns of one kind, as in real tables
        for c in cols: pool[c] = [value(r, r.choice('irt')) for _ in range(30)] + [None]
    big = r.random() < .3
    # The library reads a blob as a text or number in the encoding of the file, but in UTF-8 when it lies
    # on overflow pages: there are no such blobs in the files of UTF-16.
    wide = con.execute('PRAGMA encoding').fetchone()[0] != 'UTF-8'
    if wide:
        for c in cols: pool[c] = [tame(v) for v in pool[c]]
    seen = 0
    for i in range(rows):
        row = [r.choice(pool[c]) for c in cols]
        for j, c in enumerate(cols):
            if c == 'id' and form == 'alias': row[j] = r.choice([None, None, None, r.randint(-1000, 10**6), r.choice(INTS)])
            elif c in ('id', 'k1', 'k2'): row[j] = i if r.random() < .5 else 'k%d' % r.randint(0, 10**6)
            elif big and r.random() < .15: row[j] = r.choice([lambda b: b.hex() if wide else b, lambda b: b.hex()])(r.randbytes(r.choice([100, 400, 2000, 5000, 70000 if r.random() < .1 else 900])))
        try:
            con.execute('INSERT INTO %s VALUES (%s)' % (name, ','.join('?' * len(cols))), row)
            seen += 1
        except sqlite3.IntegrityError: pass
    if r.random() < .3:
        c, v = 'late', r.choice([5, -2.5, "'x'", 'NULL', "x'01'" if not wide else "'y'", '1e3', "'7'"])
        con.execute('ALTER TABLE %s ADD COLUMN late %s DEFAULT %s' % (name, r.choice(TYPES), v))
        cols = cols + ['late']
        pool['late'] = [5, None, 'x']
        for i in range(min(rows, 9)):
            try: con.execute('INSERT INTO %s (%s) VALUES (%s)' % (name, ','.join(cols), ','.join('?' * len(cols))), [r.choice(pool[c]) if c not in ('id', 'k1', 'k2') else 10**7 + i for c in cols])
            except sqlite3.IntegrityError: pass
    for i in range(r.randint(0, 3)):
        some = r.sample(cols, min(len(cols), r.randint(1, 3)))
        spec = ', '.join('%s%s%s' % (c, r.choice(['', '', ' COLLATE NOCASE', ' COLLATE BINARY']), r.choice(['', '', ' DESC'])) for c in some)
        con.execute('CREATE INDEX %s_i%d ON %s (%s)%s' % (name, i, name, spec, r.choice(['', '', '', ' WHERE %s IS NOT NULL' % some[0]])))
    if r.random() < .15: con.execute('CREATE INDEX %s_e ON %s (length(%s), %s)' % (name, name, cols[0], cols[-1]))
    if r.random() < .5:
        con.execute('DELETE FROM %s WHERE %s' % (name, r.choice(['1', '%s IS NULL' % cols[-1], 'length(%s) %% 3 = 1' % cols[0]] if r.random() < .3 else ['length(%s) %% 3 = 1' % cols[0]])))
    rowid = 'WITHOUT' not in tail
    order = 'rowid' if rowid else 'id' if form == 'without' else 'k1, k2'
    vals = {c: [x[0] for x in con.execute('SELECT DISTINCT %s FROM %s LIMIT 40' % (c, name)).fetchall() if not isinstance(x[0], (bytes, str)) or len(x[0]) < 30] + pool.get(c, []) for c in cols}
    return Table(name, cols, order, rowid, vals, wide)


def make_db(r, path, small=False):
    """Write a random file; the tables in it and a word on its form."""
    page, enc = r.choice(PAGES), r.choice(['UTF-8', 'UTF-8', 'UTF-8', 'UTF-16le', 'UTF-16be'])
    form = r.choice(['plain', 'plain', 'vacuum', 'wal', 'wal', 'auto'])
    if small: form, page = r.choice(['plain', 'wal']), r.choice([512, 1024, 4096])
    work = path + '.work'
    con = sqlite3.connect(work, isolation_level=None)
    con.execute('PRAGMA page_size=%d' % page)
    con.execute("PRAGMA encoding='%s'" % enc)
    if form == 'auto': con.execute('PRAGMA auto_vacuum=1')
    if form == 'wal':
        con.execute('PRAGMA journal_mode=WAL')
        con.execute('PRAGMA wal_autocheckpoint=%d' % r.choice([0, 0, 20]))
    con.execute('BEGIN')
    tables = [make_table(r, con, 't%d' % i, small) for i in range(r.randint(1, 3))]
    if r.random() < .3: con.execute('CREATE VIEW v AS SELECT 1')
    con.execute('COMMIT')
    if form == 'vacuum': con.execute('VACUUM')
    if form == 'wal':
        # some pages in the file, some twice in the WAL
        if r.random() < .5: con.execute('PRAGMA wal_checkpoint(%s)' % r.choice(['PASSIVE', 'RESTART']))
        for t in tables:
            con.execute('UPDATE %s SET %s = 77 WHERE length(%s) %% 2 = 1' % (t.name, t.cols[-1], t.cols[-1])) if t.cols[-1] not in ('id', 'k1', 'k2') else None
        shutil.copy(work + '-wal', path + '-wal')
    shutil.copy(work, path)
    con.close()
    return tables, '%s/%d/%s' % (form, page, enc)


# ── queries ──────────────────────────────────────────────────────────────────────────────────────────
class Gen:
    def __init__(self, r, t):
        self.r, self.t = r, t

    def col(self):
        return self.r.choice(self.t.cols + (['rowid'] if self.t.rowid else []))

    def const(self, c=None):
        vs = self.t.values.get(c or self.r.choice(self.t.cols), [])
        v = self.r.choice(vs) if vs and self.r.random() < .7 else value(self.r)
        return lit(tame(v) if self.t.wide else v)

    def expr(self, d=0):
        r = self.r
        k = r.random()
        # a COLLATE deep inside may count for the whole
        if d > 2 or k < .4: return self.col() + r.choice([''] * 12 + [' COLLATE NOCASE', ' COLLATE RTRIM', ' COLLATE BINARY'])
        if k < .55: return self.const()
        if k < .7:
            a, op, b = self.expr(d + 1), r.choice(['+', '-', '*', '/', '%', '||', '&', '|', '<<', '>>']), self.expr(d + 1)
            # In a file of UTF-16 the library reads '1.5é' as 1 but '1.5e' as 1.5: such texts come from `||`.
            return ('hex(%s %s %s)' if op == '||' and self.t.wide else '(%s %s %s)') % (a, op, b)
        if k < .74: return '%s(%s)' % (r.choice(['-', '+', '~']), self.expr(d + 1))
        if k < .78: return 'CAST(%s AS %s)' % (self.expr(d + 1), r.choice(['INTEGER', 'TEXT', 'REAL', 'NUMERIC', 'BLOB']))
        if k < .82: return '(%s)' % self.cond(d + 1)
        if k < .86: return 'CASE WHEN %s THEN %s ELSE %s END' % (self.cond(d + 1), self.expr(d + 1), self.expr(d + 1))
        if k < .88: return 'CASE (%s) WHEN %s THEN %s END' % (self.expr(d + 1), self.const(), self.expr(d + 1))
        a, b, c = self.expr(d + 1), self.expr(d + 1), self.expr(d + 1)
        i, j = r.randint(-5, 5), r.randint(-3, 6)
        return r.choice(['length(%s)' % a, 'upper(%s)' % a, 'lower(%s)' % a, 'typeof(%s)' % a, 'coalesce(%s, %s, %s)' % (a, b, c), 'ifnull(%s, %s)' % (a, b), 'nullif(%s, %s)' % (a, b), 'substr(%s, %d)' % (a, i),
                         'substr(%s, %d, %d)' % (a, i, j), 'round(%s, %d)' % (a, abs(j)), 'round(%s)' % a, 'min(%s, %s)' % (a, b), 'max(%s, %s, %s)' % (a, b, c), 'hex(%s)' % a, "CASE typeof(%s) WHEN 'real' THEN 1 ELSE quote(%s) END" % ((self.col(),) * 2), 'trim(%s)' % a,
                         "ltrim(%s, 'ab ')" % a, "rtrim(%s, 'xc')" % a, "instr(%s, %s)" % (a, self.const()), "replace(%s, 'a', %s)" % (a, self.const()), 'unicode(%s)' % a, 'iif(%s, %s, %s)' % (self.cond(d + 1), a, b),
                         'abs(%s)' % self.col(), 'sign(%s)' % a, 'octet_length(%s)' % a, 'char(%d, %d)' % (abs(i) + 60, abs(j) + 900)])

    def cond(self, d=0):
        r = self.r
        k = r.random()
        op = r.choice(['=', '==', '<>', '!=', '<', '<=', '>', '>=', 'IS', 'IS NOT'])
        if d < 3 and k < .2: return '(%s %s %s)' % (self.cond(d + 1), r.choice(['AND', 'AND', 'OR']), self.cond(d + 1))
        if d < 3 and k < .25: return 'NOT (%s)' % self.cond(d + 1)
        c = self.col()
        if k < .55: return '%s %s %s' % (c, op, self.const(c))
        if k < .6: return '%s %s %s' % (self.const(c), op, c)
        if k < .65: return '%s %s %s' % (c, op, self.col())
        if k < .7: return '%s %sBETWEEN %s AND %s' % (c, r.choice(['', 'NOT ']), self.const(c), self.const(c))
        if k < .78: return '%s %sIN (%s)' % (c, r.choice(['', '', 'NOT ']), ', '.join(self.const(c) for _ in range(r.randint(0, 5))))
        if k < .82: return '%s %s' % (c, r.choice(['IS NULL', 'NOT NULL', 'ISNULL', 'IS TRUE', 'IS NOT FALSE']))
        if k < .87: return '%s %sLIKE %s' % (c, r.choice(['', 'NOT ']), r.choice(["'a%'", "'%b%'", "'_b%'", "'%1%'", "'ABC%'", "'a!%b' ESCAPE '!'", "'%é%'", "'%'", "''", "'1_'"]))
        if k < .9: return '%s GLOB %s' % (c, r.choice(["'a*'", "'*[0-9]*'", "'[^a]*'", "'?b*'", "'[a-c]*'", "'*'"]))
        if k < .94: return '%s %s %s COLLATE %s' % (c, op, self.const(c), r.choice(['NOCASE', 'RTRIM', 'BINARY']))
        return '%s %s %s' % (self.expr(d + 1), op, self.expr(d + 1))

    def where(self):
        k = self.r.random()
        if k < .2: return ''
        # what an index may serve
        if k < .45: return ' WHERE ' + ' AND '.join('%s %s %s' % (c, self.r.choice(['=', '=', '=', '<', '>=', '>', 'IS']), self.const(c)) for c in [self.col() for _ in range(self.r.randint(1, 3))])
        return ' WHERE ' + self.cond()

    def query(self):
        """(query, are the rows in a fixed order)"""
        r, t = self.r, self.t
        k = r.random()
        if k < .3:
            aggs = ['count(*)'] + [r.choice(['count(%s)', 'sum(%s)', 'min(%s)', 'max(%s)', 'avg(%s)', 'total(%s)', 'count(DISTINCT %s)', 'sum(DISTINCT %s)']) % (self.col() if r.random() < .8 else self.expr(1)) for _ in range(r.randint(0, 3))]
            r.shuffle(aggs)
            if r.random() < .4: return 'SELECT %s FROM %s%s' % (', '.join(aggs), t.name, self.where()), True
            g = [self.col() if r.random() < .7 else self.expr(1) for _ in range(r.randint(1, 2))]
            having = ' HAVING %s' % r.choice(['count(*) > 1', 'min(%s) IS NOT NULL' % self.col(), 'sum(%s) > 0' % self.col()]) if r.random() < .3 else ''
            # which of several equal values stands for a group is not fixed, so only its type-free form is asked for
            return 'SELECT %s FROM %s%s GROUP BY %s%s' % (', '.join(aggs), t.name, self.where(), ', '.join(g), having), False
        cols = '*' if r.random() < .3 else ', '.join(self.expr() for _ in range(r.randint(1, 4)))
        if k < .4: return 'SELECT DISTINCT %s FROM %s%s' % (', '.join(self.col() for _ in range(r.randint(1, 2))), t.name, self.where()), False
        q = 'SELECT %s FROM %s%s' % (cols, t.name, self.where())
        if k < .6: return q, False
        terms = ['%s%s%s%s' % (self.col() if r.random() < .7 else self.expr(1), r.choice(['', '', '', ' COLLATE NOCASE']), r.choice(['', ' ASC', ' DESC']), r.choice(['', '', '', ' NULLS FIRST', ' NULLS LAST'])) for _ in range(r.randint(0, 2))]
        q += ' ORDER BY ' + ', '.join(terms + [t.key])
        if r.random() < .6: q += ' LIMIT %d' % r.choice([0, 1, 3, 10, 100, -1])
        if ' LIMIT' in q and r.random() < .4: q += ' OFFSET %d' % r.choice([0, 1, 5, 50])
        return q, True


def connect(path):
    # `mode=ro` leaves the file and its WAL as they are
    con = sqlite3.connect('file:%s?mode=ro' % path, uri=True)
    con.text_factory = Text
    return con


def while_written(shell, home, mode, seconds):
    """Ask for a sum that every transaction leaves at 0, while the library writes. How the answers were."""
    path, r, stop, done = os.path.join(home, 'written-' + mode), random.Random(3), threading.Event(), collections.Counter()
    con = sqlite3.connect(path, isolation_level=None, check_same_thread=False)
    con.execute('PRAGMA journal_mode=' + mode)
    con.execute('PRAGMA synchronous=OFF')
    con.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, v INT, pad TEXT)')
    con.execute('BEGIN')
    con.executemany('INSERT INTO t VALUES (?, 0, ?)', ((i, 'x' * 200) for i in range(4000)))
    con.execute('COMMIT')

    def write():
        while not stop.is_set():
            con.execute('BEGIN')
            for _ in range(r.randint(1, 30)):
                k = r.randint(1, 99)
                for n in (k, -k): con.execute('UPDATE t SET v = v + ? WHERE id = ?', (n, r.randrange(4000)))
            con.execute('COMMIT')
            done['transactions'] += 1
            if done['transactions'] % 50 == 0 and mode == 'WAL': con.execute('PRAGMA wal_checkpoint(TRUNCATE)')
            time.sleep(r.random() * .004)

    writer = threading.Thread(target=write)
    writer.start()
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        p = subprocess.run([shell, '--quote', path], input=b'SELECT sum(v), count(*) FROM t;\n' * 500, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        out = p.stdout.decode().splitlines() + ['']
        for a, b in zip(out, out[1:]):
            # a row that a fault follows is taken back by it
            if a.startswith('error: '): done[' '.join(a.split()[:2])] += 1
            elif not b.startswith('error: changed'): done['right' if a == '0|4000' else 'wrong'] += 1
    stop.set()
    writer.join()
    con.close()
    return done


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('shell')
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--dbs', type=int, default=60)
    ap.add_argument('--queries', type=int, default=60)
    ap.add_argument('--damaged', type=int, default=300)
    ap.add_argument('--writer', type=float, default=5, help='seconds for each journal mode with a program that writes')
    ap.add_argument('--show', type=int, default=10)
    a = ap.parse_args()
    a.shell = os.path.abspath(a.shell)
    home = tempfile.mkdtemp(prefix='sqlite-compare-')
    # The package follows SQLite 3.46 and older. Newer ones write a real with 17 digits as text and read the text 'inf' as a number,
    # so some answers differ: then a difference is shown, and only many of them fail.
    newer = sqlite3.connect(':memory:').execute('SELECT CAST(0.24659930398692631 AS TEXT)').fetchone()[0] != '0.246599303986926'
    print('files in %s, SQLite %s%s' % (home, sqlite3.sqlite_version, ', which turns numbers into text in a newer way' if newer else ''))
    count, shown = collections.Counter(), 0

    def bad(kind, what):
        nonlocal shown
        count[kind] += 1
        shown += 1
        if shown <= a.show: print('%s: %s' % (kind, what))

    for i in range(a.dbs):
        r = random.Random('%d/%d' % (a.seed, i))
        path = os.path.join(home, 'db%d' % i)
        tables, form = make_db(r, path)
        count['files'] += 1
        count['form ' + form.split('/')[0]] += 1
        qs = [('SELECT %s FROM %s' % (', '.join(t.cols), t.name), False) for t in tables]
        qs += [Gen(r, r.choice(tables)).query() for _ in range(a.queries)]
        con = connect(path)
        want = [truth(con, q) for q, o in qs]
        con.close()
        try: got = ask(a.shell, path, [q for q, o in qs], cache=r.choice([None, 1, 64]), sort=r.choice([None, 1, 40]))
        except (RuntimeError, subprocess.TimeoutExpired, ValueError) as e:
            bad('DIED', '%s (%s): %s' % (path, form, e))
            continue
        for (q, fixed), w, g in zip(qs, want, got):
            count['queries'] += 1
            if isinstance(w, str) or isinstance(g, str):
                if isinstance(w, str) and isinstance(g, str): count['both refuse'] += 1
                elif isinstance(g, str) and 'overflow' in g and ' LIMIT ' in q: count['ours refuses for a row that LIMIT leaves out'] += 1
                # the way to the rows decides in which order a sum adds, and only some orders stay within 64 bits
                elif isinstance(g, str) and 'overflow in sum' in g and 'overflow' in str(by_rowid(path, q)): count['ours refuses a sum that leaves 64 bits in the order of the rowids'] += 1
                elif isinstance(w, str) and 'integer overflow' in w and agree(g, by_rowid(path, q), fixed): count['sqlite refuses a sum that leaves 64 bits in the order of its index'] += 1
                # `c IN () AND x` is 0 before it is looked at as a place in the result
                elif isinstance(w, str) and 'term out of range' in w: count['sqlite refuses a condition that it folds to a number in GROUP or ORDER BY'] += 1
                else: bad('ONE REFUSES', '%s (%s)\n    %s\n    sqlite %s\n    ours   %s' % (path, form, q, str(w)[:300], str(g)[:300]))
                continue
            count['rows'] += len(w)
            answer = g
            w, g = bits(w), bits(g)
            if not fixed: w, g = sorted(w), sorted(g)
            if w == g: count['equal'] += 1
            elif 'DISTINCT' in q and same_groups(w, g): count['equal but for which of equal values stands for all'] += 1
            elif near(w, g): count['equal but for the last bits of a real'] += 1
            elif agree(answer, with_exact(path, q), fixed): count['equal but for a real that sqlite reads as its neighbour'] += 1
            elif agree(answer, by_rowid(path, q), fixed): count['equal when sqlite goes through the table and not an index'] += 1
            # as a place to go to, it takes this real for no rowid
            elif '-9.223372036854776e+18' in q and agree(answer, by_rowid(path, re.sub(r'\b(rowid|id)\b', r'+\1', q)), fixed): count['equal but for the row -2^63, which sqlite does not find by a real'] += 1
            else:
                d = next((x for x in zip(w, g) if x[0] != x[1]), (len(w), len(g)))
                bad('DIFFERENT', '%s (%s)\n    %s\n    sqlite %s\n    ours   %s' % (path, form, q, str(d[0])[:300], str(d[1])[:300]))

    for i in range(a.damaged):
        r = random.Random('%d/damaged/%d' % (a.seed, i))
        path = os.path.join(home, 'bad%d' % i)
        tables, form = make_db(r, path, small=True)
        hit = path + '-wal' if form.startswith('wal') and r.random() < .5 else path
        data = bytearray(open(hit, 'rb').read())
        way = r.choice(['flip', 'flip', 'flip', 'cut', 'fill', 'swap', 'heads'])
        if way == 'flip':
            for _ in range(r.choice([1, 3, 20, 200])): data[r.randrange(len(data))] = r.randint(0, 255)
        elif way == 'cut': del data[r.randrange(len(data)):]
        elif way == 'fill':
            k, n = r.randrange(len(data)), r.randint(1, 600)
            data[k:k + n] = bytes([r.choice([0, 255, 128, r.randint(0, 255)])]) * len(data[k:k + n])
        elif way == 'swap' and len(data) > 2048:
            x, y = r.randrange(len(data) // 512), r.randrange(len(data) // 512)
            data[x * 512:x * 512 + 512], data[y * 512:y * 512 + 512] = data[y * 512:y * 512 + 512], data[x * 512:x * 512 + 512]
        else:
            # where it hurts most: the first bytes of pages, with their counts and pointers
            page = struct.unpack('>H', data[16:18])[0] if hit == path else 512
            for _ in range(r.randint(1, 6)):
                k = r.randrange(len(data) // max(page, 512)) * page + r.randint(0, 40) + (100 if r.random() < .2 else 0)
                if k < len(data): data[k] = r.choice([0, 1, 2, 5, 10, 13, 127, 128, 255, r.randint(0, 255)])
        open(hit, 'wb').write(data)
        count['damaged'] += 1
        qs = []
        for t in tables:
            g = Gen(r, t)
            qs += ['SELECT %s FROM %s' % (', '.join(t.cols), t.name), 'SELECT count(*) FROM %s' % t.name] + [g.query()[0] for _ in range(4)]
        try:
            p = subprocess.run([a.shell, '--quote', path, 'SELECT 1'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=20)
            if p.returncode == 2:
                e = p.stdout.decode('utf-8', 'replace')
                if e.split(': ')[1:2] and e.split(': ')[1] in KINDS: count['damaged, not opened'] += 1
                else: bad('DIED', '%s: %s' % (path, e[:300]))
                continue
            got = ask(a.shell, path, qs, timeout=20)
        except (RuntimeError, subprocess.TimeoutExpired, ValueError) as e:
            bad('DIED', '%s (%s, %s): %s' % (path, form, way, e))
            continue
        con = connect(path)
        for q, g in zip(qs, got):
            w = truth(con, q)
            if isinstance(g, str):
                if g.split(': ')[1] not in KINDS: bad('DIED', '%s: %s: %s' % (path, q, g))
                count['damaged queries, a fault' + (' from both' if isinstance(w, str) else ' from ours alone')] += 1
            elif isinstance(w, str): count['damaged queries, a fault from sqlite alone'] += 1
            else:
                same = sorted(bits(w)) == sorted(bits(g))
                count['damaged queries, ' + ('same answer' if same else 'other answer')] += 1
                if not same and shown < a.show: print('OTHER: %s (%s, %s) %s: %d and %d rows' % (path, form, way, q, len(w), len(g)))
        con.close()
    for mode in ['DELETE', 'PERSIST', 'TRUNCATE', 'WAL'] if a.writer > 0 else []:
        done = while_written(a.shell, home, mode, a.writer)
        if done['wrong']: bad('WRONG', '%d answers while another program wrote' % done['wrong'])
        for k in done: count['while written, %s: %s' % (mode, k)] += done[k]
    for k in sorted(count): print('%8d  %s' % (count[k], k))
    if newer and count['DIFFERENT'] * 20 <= count['queries']: shown -= count['DIFFERENT']
    return 1 if shown else 0


if __name__ == '__main__': sys.exit(main())
