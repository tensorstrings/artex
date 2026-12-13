# bench/ledger/ref/main.py — reference implementation of `ledger balance FILE` (comparison
# material, not toolchain). The same work as apps/ledger: parse every line into Txn/Posting
# values (validating dates, accounts, amounts, balance), expand split postings, then
# balances -> rollup -> sorted tree report. Plain idiomatic Python, standard library only.
import sys
from dataclasses import dataclass

MAX_AMOUNT = 1_000_000_000_000
WS = " \t\r"
ACCOUNT_CHARS = frozenset("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")


@dataclass(slots=True)
class Posting:
    account: str
    amount: int
    line: int


@dataclass(slots=True)
class Txn:
    date: int
    desc: str
    postings: list
    line: int


@dataclass(slots=True)
class Raw:
    accounts: list
    amount: int
    given: bool
    line: int
    col: int


class ParseError(Exception):
    def __init__(self, line, col, kind, msg):
        super().__init__(msg)
        self.line, self.col, self.kind, self.msg = line, col, kind, msg


def skip_ws(s, i):
    while i < len(s) and s[i] in WS:
        i += 1
    return i


def token_end(s, i):
    while i < len(s) and s[i] not in WS:
        i += 1
    return i


def days_in_month(y, m):
    if m == 2:
        return 29 if (y % 400 == 0 or (y % 100 != 0 and y % 4 == 0)) else 28
    return 30 if m in (4, 6, 9, 11) else 31


def parse_header(s, line):
    shape = (len(s) >= 10 and s[0:4].isdigit() and s[4] == "-" and s[5:7].isdigit()
             and s[7] == "-" and s[8:10].isdigit())
    if not shape:
        raise ParseError(line, 1, "date", "expected a date YYYY-MM-DD at the start of the line")
    if len(s) > 10 and s[10] not in WS:
        raise ParseError(line, 11, "date", "expected a space after the date")
    y, m, d = int(s[0:4]), int(s[5:7]), int(s[8:10])
    if not 1000 <= y <= 9999:
        raise ParseError(line, 1, "date", f"year {y} is out of range (1000-9999)")
    if not 1 <= m <= 12:
        raise ParseError(line, 6, "date", f"month {m} is out of range (01-12)")
    if not 1 <= d <= days_in_month(y, m):
        raise ParseError(line, 9, "date", f"day {d} is out of range for {s[0:7]}")
    return y * 10000 + m * 100 + d, s[10:].strip()


def check_account(name, line, col):
    if not name:
        raise ParseError(line, col, "account", "empty account name")
    seg = 0
    for i, c in enumerate(name):
        if c == ":":
            if seg == 0:
                raise ParseError(line, col + i, "account", f"empty segment in account `{name}`")
            seg = 0
        elif c in ACCOUNT_CHARS:
            seg += 1
        else:
            raise ParseError(line, col + i, "account", f"unexpected character in account `{name}`")
    if seg == 0:
        raise ParseError(line, col + len(name) - 1, "account", f"account `{name}` ends with `:`")
    return name


def parse_amount(tok, line, col):
    i = 0
    neg = False
    if tok and tok[0] in "+-":
        neg = tok[0] == "-"
        i = 1
    if i >= len(tok):
        raise ParseError(line, col, "amount", f"expected digits in amount `{tok}`")
    v = ndig = 0
    prev_us = False
    while i < len(tok):
        c = tok[i]
        if "0" <= c <= "9":
            dg = ord(c) - 48
            if v > (MAX_AMOUNT - dg) // 10:
                raise ParseError(line, col, "range", f"amount `{tok}` is larger than {MAX_AMOUNT} minor units")
            v = v * 10 + dg
            ndig += 1
            prev_us = False
        elif c == "_" and ndig > 0 and not prev_us:
            prev_us = True
        elif c == ".":
            raise ParseError(line, col + i, "amount", "amounts are integers in minor units")
        else:
            raise ParseError(line, col + i, "amount", f"unexpected character in amount `{tok}`")
        i += 1
    if prev_us:
        raise ParseError(line, col + len(tok) - 1, "amount", f"amount `{tok}` ends with `_`")
    return -v if neg else v


def parse_posting(s, line):
    a0 = skip_ws(s, 0)
    a1 = token_end(s, a0)
    accounts = []
    start = a0
    for i in range(a0, a1 + 1):
        if i == a1 or s[i] == ",":
            accounts.append(check_account(s[start:i], line, start + 1))
            start = i + 1
    k = skip_ws(s, a1)
    if k >= len(s):
        return Raw(accounts, 0, False, line, a0 + 1)
    k1 = token_end(s, k)
    rest = skip_ws(s, k1)
    if rest < len(s):
        raise ParseError(line, rest + 1, "syntax", f"unexpected text after the amount: `{s[rest:]}`")
    return Raw(accounts, parse_amount(s[k:k1], line, k + 1), True, line, a0 + 1)


def split_amount(total, n):
    q = total // n
    r = total - q * n
    return [q + 1 if i < r else q for i in range(n)]


def fmt_amount(n):
    m = abs(n)
    return f"{'-' if n < 0 else ''}{m // 100}.{m % 100:02d}"


def close_txn(date, desc, hdr, raws):
    if len(raws) < 2:
        raise ParseError(hdr, 1, "postings", f"a transaction needs at least two postings, this one has {len(raws)}")
    total = 0
    elided = 0
    for r in raws:
        if r.given:
            total += r.amount
        else:
            elided += 1
            if elided > 1:
                raise ParseError(r.line, r.col, "elided", "only one posting per transaction may leave its amount out")
    if elided == 0 and total != 0:
        raise ParseError(hdr, 1, "unbalanced", f"transaction does not balance: its postings sum to {fmt_amount(total)}")
    fill = -total
    if abs(fill) > MAX_AMOUNT:
        raise ParseError(hdr, 1, "range", f"the inferred amount {fill} is too large")
    postings = []
    for r in raws:
        amt = r.amount if r.given else fill
        if len(r.accounts) <= 1:
            postings.append(Posting(r.accounts[0], amt, r.line))
        else:
            for a, sh in zip(r.accounts, split_amount(amt, len(r.accounts))):
                postings.append(Posting(a, sh, r.line))
    return Txn(date, desc, postings, hdr)


def parse_journal(src):
    out = []
    raws = []
    cur = None
    for idx, raw_line in enumerate(src.split("\n")):
        lineno = idx + 1
        c = raw_line.find(";")
        s = (raw_line if c < 0 else raw_line[:c]).rstrip()
        if not s or s[0] == "#":
            continue
        b0 = s[0]
        if "0" <= b0 <= "9":
            if cur is not None:
                out.append(close_txn(*cur, raws))
            date, desc = parse_header(s, lineno)
            cur = (date, desc, lineno)
            raws = []
        elif b0 in WS:
            if cur is None:
                raise ParseError(lineno, 1, "syntax", "a posting must follow a transaction header")
            raws.append(parse_posting(s, lineno))
        else:
            raise ParseError(lineno, 1, "syntax", "expected a date (YYYY-MM-DD) or an indented posting")
    if cur is not None:
        out.append(close_txn(*cur, raws))
    return out


def main():
    path = sys.argv[1]
    try:
        with open(path) as f:
            src = f.read()
    except OSError:
        print(f"{path}: cannot read the journal", file=sys.stderr)
        sys.exit(2)
    try:
        txns = parse_journal(src)
    except ParseError as e:
        print(f"{path}:{e.line}:{e.col}: error[{e.kind}]: {e.msg}", file=sys.stderr)
        sys.exit(1)
    bal = {}
    for t in txns:
        for p in t.postings:
            bal[p.account] = bal.get(p.account, 0) + p.amount
    tree = {}
    for name, amt in bal.items():
        parts = name.split(":")
        for i in range(1, len(parts) + 1):
            a = ":".join(parts[:i])
            tree[a] = tree.get(a, 0) + amt
    for t in txns:
        s = sum(p.amount for p in t.postings)
        if s != 0:
            print(f"transaction at line {t.line} does not balance (sum {s})", file=sys.stderr)
            sys.exit(101)
    out = []
    for name in sorted(tree):
        depth = name.count(":")
        out.append(f"{fmt_amount(tree[name]):>16}  {'  ' * depth}{name.rsplit(':', 1)[-1]}")
    out.append("-" * 16)
    out.append(f"{fmt_amount(0):>16}")
    print("\n".join(out))


main()
