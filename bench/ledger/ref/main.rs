// bench/ledger/ref/main.rs — reference implementation of `ledger balance FILE` (comparison
// material, not toolchain). The same work as apps/ledger: read the journal, parse every line
// into Txn/Posting values (validating dates, accounts, amounts, balance), expand split postings,
// then balances -> rollup into ancestors -> sorted tree report. Straightforward Rust: String
// and Vec everywhere, HashMap/BTreeMap from std, no unsafe, no hand tuning.
use std::collections::{BTreeMap, HashMap};
use std::process::exit;

struct Posting {
    account: String,
    amount: i64,
    #[allow(dead_code)]
    line: usize,
}

struct Txn {
    #[allow(dead_code)]
    date: i64,
    #[allow(dead_code)]
    desc: String,
    postings: Vec<Posting>,
    line: usize,
}

struct Raw {
    accounts: Vec<String>,
    amount: i64,
    given: bool,
    line: usize,
    col: usize,
}

struct ParseError {
    line: usize,
    col: usize,
    kind: &'static str,
    msg: String,
}

type R<T> = Result<T, ParseError>;

const MAX_AMOUNT: i64 = 1_000_000_000_000;

fn fail<T>(line: usize, col: usize, kind: &'static str, msg: String) -> R<T> {
    Err(ParseError { line, col, kind, msg })
}

fn is_ws(b: u8) -> bool {
    b == b' ' || b == b'\t' || b == b'\r'
}

fn skip_ws(s: &[u8], mut i: usize) -> usize {
    while i < s.len() && is_ws(s[i]) {
        i += 1;
    }
    i
}

fn token_end(s: &[u8], mut i: usize) -> usize {
    while i < s.len() && !is_ws(s[i]) {
        i += 1;
    }
    i
}

fn is_leap(y: i64) -> bool {
    if y % 400 == 0 { true } else if y % 100 == 0 { false } else { y % 4 == 0 }
}

fn days_in_month(y: i64, m: i64) -> i64 {
    match m {
        2 => if is_leap(y) { 29 } else { 28 },
        4 | 6 | 9 | 11 => 30,
        _ => 31,
    }
}

fn digits_value(s: &[u8]) -> i64 {
    s.iter().fold(0, |v, &b| v * 10 + (b - b'0') as i64)
}

fn parse_header(s: &str, line: usize) -> R<(i64, String)> {
    let b = s.as_bytes();
    let d = |i: usize| i < b.len() && b[i].is_ascii_digit();
    let shape = b.len() >= 10 && d(0) && d(1) && d(2) && d(3) && b[4] == b'-' && d(5) && d(6) && b[7] == b'-' && d(8) && d(9);
    if !shape {
        return fail(line, 1, "date", "expected a date YYYY-MM-DD at the start of the line".into());
    }
    if b.len() > 10 && !is_ws(b[10]) {
        return fail(line, 11, "date", "expected a space after the date".into());
    }
    let (y, m, dd) = (digits_value(&b[0..4]), digits_value(&b[5..7]), digits_value(&b[8..10]));
    if !(1000..=9999).contains(&y) {
        return fail(line, 1, "date", format!("year {} is out of range (1000-9999)", y));
    }
    if !(1..=12).contains(&m) {
        return fail(line, 6, "date", format!("month {} is out of range (01-12)", m));
    }
    if dd < 1 || dd > days_in_month(y, m) {
        return fail(line, 9, "date", format!("day {} is out of range for {}", dd, &s[0..7]));
    }
    Ok((y * 10000 + m * 100 + dd, s[10..].trim().to_string()))
}

fn check_account(name: &str, line: usize, col: usize) -> R<String> {
    if name.is_empty() {
        return fail(line, col, "account", "empty account name".into());
    }
    let mut seg = 0;
    for (i, b) in name.bytes().enumerate() {
        if b == b':' {
            if seg == 0 {
                return fail(line, col + i, "account", format!("empty segment in account `{}`", name));
            }
            seg = 0;
        } else if b.is_ascii_alphanumeric() || b == b'_' || b == b'-' {
            seg += 1;
        } else {
            return fail(line, col + i, "account", format!("unexpected character in account `{}`", name));
        }
    }
    if seg == 0 {
        return fail(line, col + name.len() - 1, "account", format!("account `{}` ends with `:`", name));
    }
    Ok(name.to_string())
}

fn parse_amount(tok: &str, line: usize, col: usize) -> R<i64> {
    let b = tok.as_bytes();
    let mut i = 0;
    let mut neg = false;
    if i < b.len() && (b[i] == b'-' || b[i] == b'+') {
        neg = b[i] == b'-';
        i += 1;
    }
    if i >= b.len() {
        return fail(line, col, "amount", format!("expected digits in amount `{}`", tok));
    }
    let (mut v, mut ndig, mut prev_us) = (0i64, 0, false);
    while i < b.len() {
        let c = b[i];
        if c.is_ascii_digit() {
            let dgt = (c - b'0') as i64;
            if v > (MAX_AMOUNT - dgt) / 10 {
                return fail(line, col, "range", format!("amount `{}` is larger than {} minor units", tok, MAX_AMOUNT));
            }
            v = v * 10 + dgt;
            ndig += 1;
            prev_us = false;
        } else if c == b'_' && ndig > 0 && !prev_us {
            prev_us = true;
        } else if c == b'.' {
            return fail(line, col + i, "amount", "amounts are integers in minor units".into());
        } else {
            return fail(line, col + i, "amount", format!("unexpected character in amount `{}`", tok));
        }
        i += 1;
    }
    if prev_us {
        return fail(line, col + b.len() - 1, "amount", format!("amount `{}` ends with `_`", tok));
    }
    Ok(if neg { -v } else { v })
}

fn parse_posting(s: &str, line: usize) -> R<Raw> {
    let b = s.as_bytes();
    let a0 = skip_ws(b, 0);
    let a1 = token_end(b, a0);
    let mut accounts = Vec::new();
    let mut start = a0;
    for i in a0..=a1 {
        if i == a1 || b[i] == b',' {
            accounts.push(check_account(&s[start..i], line, start + 1)?);
            start = i + 1;
        }
    }
    let k = skip_ws(b, a1);
    if k >= b.len() {
        return Ok(Raw { accounts, amount: 0, given: false, line, col: a0 + 1 });
    }
    let k1 = token_end(b, k);
    let rest = skip_ws(b, k1);
    if rest < b.len() {
        return fail(line, rest + 1, "syntax", format!("unexpected text after the amount: `{}`", &s[rest..]));
    }
    let amount = parse_amount(&s[k..k1], line, k + 1)?;
    Ok(Raw { accounts, amount, given: true, line, col: a0 + 1 })
}

fn split_amount(total: i64, n: i64) -> Vec<i64> {
    let q = total.div_euclid(n);
    let r = total - q * n;
    (0..n).map(|i| if i < r { q + 1 } else { q }).collect()
}

fn close_txn(date: i64, desc: String, hdr: usize, raws: Vec<Raw>) -> R<Txn> {
    if raws.len() < 2 {
        return fail(hdr, 1, "postings", format!("a transaction needs at least two postings, this one has {}", raws.len()));
    }
    let mut sum = 0;
    let mut elided = 0;
    for r in &raws {
        if r.given {
            sum += r.amount;
        } else {
            elided += 1;
            if elided > 1 {
                return fail(r.line, r.col, "elided", "only one posting per transaction may leave its amount out".into());
            }
        }
    }
    if elided == 0 && sum != 0 {
        return fail(hdr, 1, "unbalanced", format!("transaction does not balance: its postings sum to {}", fmt_amount(sum)));
    }
    let fill = -sum;
    if fill.abs() > MAX_AMOUNT {
        return fail(hdr, 1, "range", format!("the inferred amount {} is too large", fill));
    }
    let mut postings = Vec::new();
    for r in raws {
        let amt = if r.given { r.amount } else { fill };
        if r.accounts.len() <= 1 {
            postings.push(Posting { account: r.accounts.into_iter().next().unwrap(), amount: amt, line: r.line });
        } else {
            let shares = split_amount(amt, r.accounts.len() as i64);
            for (a, sh) in r.accounts.into_iter().zip(shares) {
                postings.push(Posting { account: a, amount: sh, line: r.line });
            }
        }
    }
    Ok(Txn { date, desc, postings, line: hdr })
}

fn parse_journal(src: &str) -> R<Vec<Txn>> {
    let mut out = Vec::new();
    let mut raws: Vec<Raw> = Vec::new();
    let mut cur: Option<(i64, String, usize)> = None;
    for (idx, raw_line) in src.lines().enumerate() {
        let lineno = idx + 1;
        let s = match raw_line.find(';') {
            Some(c) => &raw_line[..c],
            None => raw_line,
        }
        .trim_end();
        if s.is_empty() || s.as_bytes()[0] == b'#' {
            continue;
        }
        let b0 = s.as_bytes()[0];
        if b0.is_ascii_digit() {
            if let Some((date, desc, hdr)) = cur.take() {
                out.push(close_txn(date, desc, hdr, std::mem::take(&mut raws))?);
            }
            let (date, desc) = parse_header(s, lineno)?;
            cur = Some((date, desc, lineno));
        } else if is_ws(b0) {
            if cur.is_none() {
                return fail(lineno, 1, "syntax", "a posting must follow a transaction header".into());
            }
            raws.push(parse_posting(s, lineno)?);
        } else {
            return fail(lineno, 1, "syntax", "expected a date (YYYY-MM-DD) or an indented posting".into());
        }
    }
    if let Some((date, desc, hdr)) = cur.take() {
        out.push(close_txn(date, desc, hdr, raws)?);
    }
    Ok(out)
}

fn fmt_amount(n: i64) -> String {
    let m = n.abs();
    format!("{}{}.{:02}", if n < 0 { "-" } else { "" }, m / 100, m % 100)
}

fn balances(txns: &[Txn]) -> HashMap<String, i64> {
    let mut bal = HashMap::new();
    for t in txns {
        for p in &t.postings {
            *bal.entry(p.account.clone()).or_insert(0) += p.amount;
        }
    }
    bal
}

fn rollup(bal: &HashMap<String, i64>) -> BTreeMap<String, i64> {
    let mut out = BTreeMap::new();
    for (name, &amt) in bal {
        for (i, b) in name.bytes().enumerate() {
            if b == b':' {
                *out.entry(name[..i].to_string()).or_insert(0) += amt;
            }
        }
        *out.entry(name.clone()).or_insert(0) += amt;
    }
    out
}

fn ledger_total(txns: &[Txn]) -> i64 {
    for t in txns {
        let s: i64 = t.postings.iter().map(|p| p.amount).sum();
        if s != 0 {
            eprintln!("transaction at line {} does not balance (sum {})", t.line, s);
            exit(101);
        }
    }
    0
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let path = &args[1];
    let src = match std::fs::read_to_string(path) {
        Ok(s) => s,
        Err(_) => {
            eprintln!("{}: cannot read the journal", path);
            exit(2);
        }
    };
    let txns = match parse_journal(&src) {
        Ok(t) => t,
        Err(e) => {
            eprintln!("{}:{}:{}: error[{}]: {}", path, e.line, e.col, e.kind, e.msg);
            exit(1);
        }
    };
    let tree = rollup(&balances(&txns));
    let mut out = String::new();
    for (name, amt) in &tree {
        let depth = name.bytes().filter(|&b| b == b':').count();
        let leaf = name.rsplit(':').next().unwrap();
        out.push_str(&format!("{:>16}  {}{}\n", fmt_amount(*amt), "  ".repeat(depth), leaf));
    }
    out.push_str(&format!("{}\n{:>16}\n", "-".repeat(16), fmt_amount(ledger_total(&txns))));
    print!("{}", out);
}
