// bench/ledger/ref/main.js — reference implementation of `ledger balance FILE` (comparison
// material, not toolchain). The same work as apps/ledger: parse every line into Txn/Posting
// objects (validating dates, accounts, amounts, balance), expand split postings, then
// balances -> rollup -> sorted tree report. Plain JS (node and bun), no packages.
const fs = require("fs");

const MAX_AMOUNT = 1000000000000;

class ParseError extends Error {
  constructor(line, col, kind, msg) {
    super(msg);
    this.line = line;
    this.col = col;
    this.kind = kind;
  }
}

const isWs = (c) => c === 32 || c === 9 || c === 13;
const isDigit = (c) => c >= 48 && c <= 57;
const isAcct = (c) => (c >= 97 && c <= 122) || (c >= 65 && c <= 90) || isDigit(c) || c === 95 || c === 45;

function skipWs(s, i) {
  while (i < s.length && isWs(s.charCodeAt(i))) i++;
  return i;
}
function tokenEnd(s, i) {
  while (i < s.length && !isWs(s.charCodeAt(i))) i++;
  return i;
}
function daysInMonth(y, m) {
  if (m === 2) return y % 400 === 0 || (y % 100 !== 0 && y % 4 === 0) ? 29 : 28;
  return m === 4 || m === 6 || m === 9 || m === 11 ? 30 : 31;
}

function parseHeader(s, line) {
  const d = (i) => i < s.length && isDigit(s.charCodeAt(i));
  const shape = s.length >= 10 && d(0) && d(1) && d(2) && d(3) && s[4] === "-" && d(5) && d(6) && s[7] === "-" && d(8) && d(9);
  if (!shape) throw new ParseError(line, 1, "date", "expected a date YYYY-MM-DD at the start of the line");
  if (s.length > 10 && !isWs(s.charCodeAt(10))) throw new ParseError(line, 11, "date", "expected a space after the date");
  const y = parseInt(s.slice(0, 4), 10), m = parseInt(s.slice(5, 7), 10), dd = parseInt(s.slice(8, 10), 10);
  if (y < 1000 || y > 9999) throw new ParseError(line, 1, "date", `year ${y} is out of range (1000-9999)`);
  if (m < 1 || m > 12) throw new ParseError(line, 6, "date", `month ${m} is out of range (01-12)`);
  if (dd < 1 || dd > daysInMonth(y, m)) throw new ParseError(line, 9, "date", `day ${dd} is out of range for ${s.slice(0, 7)}`);
  return [y * 10000 + m * 100 + dd, s.slice(10).trim()];
}

function checkAccount(name, line, col) {
  if (name.length === 0) throw new ParseError(line, col, "account", "empty account name");
  let seg = 0;
  for (let i = 0; i < name.length; i++) {
    const c = name.charCodeAt(i);
    if (c === 58) {
      if (seg === 0) throw new ParseError(line, col + i, "account", `empty segment in account \`${name}\``);
      seg = 0;
    } else if (isAcct(c)) seg++;
    else throw new ParseError(line, col + i, "account", `unexpected character in account \`${name}\``);
  }
  if (seg === 0) throw new ParseError(line, col + name.length - 1, "account", `account \`${name}\` ends with \`:\``);
  return name;
}

function parseAmount(tok, line, col) {
  let i = 0, neg = false;
  if (tok[0] === "-" || tok[0] === "+") { neg = tok[0] === "-"; i = 1; }
  if (i >= tok.length) throw new ParseError(line, col, "amount", `expected digits in amount \`${tok}\``);
  let v = 0, ndig = 0, prevUs = false;
  for (; i < tok.length; i++) {
    const c = tok.charCodeAt(i);
    if (isDigit(c)) {
      const dg = c - 48;
      if (v > Math.floor((MAX_AMOUNT - dg) / 10)) throw new ParseError(line, col, "range", `amount \`${tok}\` is too large`);
      v = v * 10 + dg;
      ndig++;
      prevUs = false;
    } else if (c === 95 && ndig > 0 && !prevUs) prevUs = true;
    else if (c === 46) throw new ParseError(line, col + i, "amount", "amounts are integers in minor units");
    else throw new ParseError(line, col + i, "amount", `unexpected character in amount \`${tok}\``);
  }
  if (prevUs) throw new ParseError(line, col + tok.length - 1, "amount", `amount \`${tok}\` ends with \`_\``);
  return neg ? -v : v;
}

function parsePosting(s, line) {
  const a0 = skipWs(s, 0), a1 = tokenEnd(s, a0);
  const accounts = [];
  let start = a0;
  for (let i = a0; i <= a1; i++) {
    if (i === a1 || s.charCodeAt(i) === 44) {
      accounts.push(checkAccount(s.slice(start, i), line, start + 1));
      start = i + 1;
    }
  }
  const k = skipWs(s, a1);
  if (k >= s.length) return { accounts, amount: 0, given: false, line, col: a0 + 1 };
  const k1 = tokenEnd(s, k), rest = skipWs(s, k1);
  if (rest < s.length) throw new ParseError(line, rest + 1, "syntax", `unexpected text after the amount: \`${s.slice(rest)}\``);
  return { accounts, amount: parseAmount(s.slice(k, k1), line, k + 1), given: true, line, col: a0 + 1 };
}

function splitAmount(total, n) {
  const q = Math.floor(total / n), r = total - q * n;
  const out = [];
  for (let i = 0; i < n; i++) out.push(i < r ? q + 1 : q);
  return out;
}

function fmtAmount(n) {
  const m = Math.abs(n);
  const cents = m % 100;
  return `${n < 0 ? "-" : ""}${Math.floor(m / 100)}.${cents < 10 ? "0" : ""}${cents}`;
}

function closeTxn(date, desc, hdr, raws) {
  if (raws.length < 2) throw new ParseError(hdr, 1, "postings", `a transaction needs at least two postings, this one has ${raws.length}`);
  let sum = 0, elided = 0;
  for (const r of raws) {
    if (r.given) sum += r.amount;
    else if (++elided > 1) throw new ParseError(r.line, r.col, "elided", "only one posting per transaction may leave its amount out");
  }
  if (elided === 0 && sum !== 0) throw new ParseError(hdr, 1, "unbalanced", `transaction does not balance: its postings sum to ${fmtAmount(sum)}`);
  const fill = -sum;
  if (Math.abs(fill) > MAX_AMOUNT) throw new ParseError(hdr, 1, "range", `the inferred amount ${fill} is too large`);
  const postings = [];
  for (const r of raws) {
    const amt = r.given ? r.amount : fill;
    if (r.accounts.length <= 1) postings.push({ account: r.accounts[0], amount: amt, line: r.line });
    else {
      const shares = splitAmount(amt, r.accounts.length);
      r.accounts.forEach((a, i) => postings.push({ account: a, amount: shares[i], line: r.line }));
    }
  }
  return { date, desc, postings, line: hdr };
}

function parseJournal(src) {
  const out = [];
  let raws = [], cur = null;
  const lines = src.split("\n");
  for (let idx = 0; idx < lines.length; idx++) {
    const lineno = idx + 1;
    const raw = lines[idx];
    const c = raw.indexOf(";");
    const s = (c < 0 ? raw : raw.slice(0, c)).trimEnd();
    if (s.length === 0 || s[0] === "#") continue;
    const b0 = s.charCodeAt(0);
    if (isDigit(b0)) {
      if (cur) out.push(closeTxn(cur[0], cur[1], cur[2], raws));
      const [date, desc] = parseHeader(s, lineno);
      cur = [date, desc, lineno];
      raws = [];
    } else if (isWs(b0)) {
      if (!cur) throw new ParseError(lineno, 1, "syntax", "a posting must follow a transaction header");
      raws.push(parsePosting(s, lineno));
    } else throw new ParseError(lineno, 1, "syntax", "expected a date (YYYY-MM-DD) or an indented posting");
  }
  if (cur) out.push(closeTxn(cur[0], cur[1], cur[2], raws));
  return out;
}

const path = process.argv[2];
let src;
try {
  src = fs.readFileSync(path, "utf8");
} catch (e) {
  console.error(`${path}: cannot read the journal`);
  process.exit(2);
}
let txns;
try {
  txns = parseJournal(src);
} catch (e) {
  if (!(e instanceof ParseError)) throw e;
  console.error(`${path}:${e.line}:${e.col}: error[${e.kind}]: ${e.message}`);
  process.exit(1);
}
const bal = new Map();
for (const t of txns) for (const p of t.postings) bal.set(p.account, (bal.get(p.account) ?? 0) + p.amount);
const tree = new Map();
for (const [name, amt] of bal) {
  for (let i = 0; i < name.length; i++) {
    if (name.charCodeAt(i) === 58) {
      const a = name.slice(0, i);
      tree.set(a, (tree.get(a) ?? 0) + amt);
    }
  }
  tree.set(name, (tree.get(name) ?? 0) + amt);
}
for (const t of txns) {
  let s = 0;
  for (const p of t.postings) s += p.amount;
  if (s !== 0) {
    console.error(`transaction at line ${t.line} does not balance (sum ${s})`);
    process.exit(101);
  }
}
const names = [...tree.keys()].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
const out = [];
for (const name of names) {
  const depth = name.split(":").length - 1;
  out.push(`${fmtAmount(tree.get(name)).padStart(16)}  ${"  ".repeat(depth)}${name.slice(name.lastIndexOf(":") + 1)}`);
}
out.push("-".repeat(16));
out.push(fmtAmount(0).padStart(16));
console.log(out.join("\n"));
