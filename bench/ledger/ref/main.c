// bench/ledger/ref/main.c — reference implementation of `ledger balance FILE` (comparison
// material, not toolchain). The same work as apps/ledger: read the journal, parse every line
// into Txn/Posting structs (validating dates, accounts, amounts, balance), expand split
// postings, then balances -> rollup into ancestors -> sorted tree report. Straightforward C:
// malloc'd strings and growable arrays, a small FNV-1a open-addressing table (C has no
// standard map), qsort for the key order. No hand tuning.
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_AMOUNT 1000000000000L

typedef struct { char *account; long amount; long line; } Posting;
typedef struct { long date; char *desc; Posting *postings; size_t np; long line; } Txn;
typedef struct { char **accounts; size_t na; long amount; int given; long line, col; } Raw;

static const char *g_path;

static void die(long line, long col, const char *kind, const char *msg) {
    fprintf(stderr, "%s:%ld:%ld: error[%s]: %s\n", g_path, line, col, kind, msg);
    exit(1);
}

static void *xrealloc(void *p, size_t n) {
    void *q = realloc(p, n);
    if (!q) { perror("realloc"); exit(70); }
    return q;
}

static char *dupn(const char *s, size_t n) {
    char *d = malloc(n + 1);
    memcpy(d, s, n);
    d[n] = 0;
    return d;
}

static int is_ws(int c) { return c == ' ' || c == '\t' || c == '\r'; }
static size_t skip_ws(const char *s, size_t n, size_t i) { while (i < n && is_ws(s[i])) i++; return i; }
static size_t token_end(const char *s, size_t n, size_t i) { while (i < n && !is_ws(s[i])) i++; return i; }

static int days_in_month(long y, long m) {
    if (m == 2) return (y % 400 == 0 || (y % 100 != 0 && y % 4 == 0)) ? 29 : 28;
    return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31;
}

static long digits_value(const char *s, size_t a, size_t b) {
    long v = 0;
    for (size_t i = a; i < b; i++) v = v * 10 + (s[i] - '0');
    return v;
}

static long parse_header(const char *s, size_t n, long line, char **desc) {
    int shape = n >= 10 && isdigit((unsigned char)s[0]) && isdigit((unsigned char)s[1]) &&
                isdigit((unsigned char)s[2]) && isdigit((unsigned char)s[3]) && s[4] == '-' &&
                isdigit((unsigned char)s[5]) && isdigit((unsigned char)s[6]) && s[7] == '-' &&
                isdigit((unsigned char)s[8]) && isdigit((unsigned char)s[9]);
    if (!shape) die(line, 1, "date", "expected a date YYYY-MM-DD at the start of the line");
    if (n > 10 && !is_ws(s[10])) die(line, 11, "date", "expected a space after the date");
    long y = digits_value(s, 0, 4), m = digits_value(s, 5, 7), d = digits_value(s, 8, 10);
    if (y < 1000 || y > 9999) die(line, 1, "date", "year is out of range (1000-9999)");
    if (m < 1 || m > 12) die(line, 6, "date", "month is out of range (01-12)");
    if (d < 1 || d > days_in_month(y, m)) die(line, 9, "date", "day is out of range");
    size_t a = skip_ws(s, n, 10), b = n;
    while (b > a && isspace((unsigned char)s[b - 1])) b--;
    *desc = dupn(s + a, b - a);
    return y * 10000 + m * 100 + d;
}

static char *check_account(const char *s, size_t a, size_t b, long line) {
    if (a == b) die(line, (long)a + 1, "account", "empty account name");
    long seg = 0;
    for (size_t i = a; i < b; i++) {
        unsigned char c = (unsigned char)s[i];
        if (c == ':') {
            if (seg == 0) die(line, (long)i + 1, "account", "empty segment in account");
            seg = 0;
        } else if (isalnum(c) || c == '_' || c == '-') {
            seg++;
        } else {
            die(line, (long)i + 1, "account", "unexpected character in account");
        }
    }
    if (seg == 0) die(line, (long)b, "account", "account ends with `:`");
    return dupn(s + a, b - a);
}

static long parse_amount(const char *s, size_t a, size_t b, long line) {
    size_t i = a;
    int neg = 0;
    if (i < b && (s[i] == '-' || s[i] == '+')) { neg = s[i] == '-'; i++; }
    if (i >= b) die(line, (long)a + 1, "amount", "expected digits in amount");
    long v = 0, ndig = 0;
    int prev_us = 0;
    for (; i < b; i++) {
        char c = s[i];
        if (c >= '0' && c <= '9') {
            if (v > (MAX_AMOUNT - (c - '0')) / 10) die(line, (long)a + 1, "range", "amount is too large");
            v = v * 10 + (c - '0');
            ndig++;
            prev_us = 0;
        } else if (c == '_' && ndig > 0 && !prev_us) {
            prev_us = 1;
        } else if (c == '.') {
            die(line, (long)i + 1, "amount", "amounts are integers in minor units");
        } else {
            die(line, (long)i + 1, "amount", "unexpected character in amount");
        }
    }
    if (prev_us) die(line, (long)b, "amount", "amount ends with `_`");
    return neg ? -v : v;
}

static Raw parse_posting(const char *s, size_t n, long line) {
    Raw r = {0};
    size_t a0 = skip_ws(s, n, 0), a1 = token_end(s, n, a0), start = a0;
    for (size_t i = a0; i <= a1; i++) {
        if (i == a1 || s[i] == ',') {
            r.accounts = xrealloc(r.accounts, (r.na + 1) * sizeof(char *));
            r.accounts[r.na++] = check_account(s, start, i, line);
            start = i + 1;
        }
    }
    r.line = line;
    r.col = (long)a0 + 1;
    size_t k = skip_ws(s, n, a1);
    if (k >= n) return r;
    size_t k1 = token_end(s, n, k), rest = skip_ws(s, n, k1);
    if (rest < n) die(line, (long)rest + 1, "syntax", "unexpected text after the amount");
    r.amount = parse_amount(s, k, k1, line);
    r.given = 1;
    return r;
}

static Txn close_txn(long date, char *desc, long hdr, Raw *raws, size_t nr) {
    if (nr < 2) die(hdr, 1, "postings", "a transaction needs at least two postings");
    long sum = 0, elided = 0;
    for (size_t i = 0; i < nr; i++) {
        if (raws[i].given) sum += raws[i].amount;
        else if (++elided > 1) die(raws[i].line, raws[i].col, "elided", "only one posting per transaction may leave its amount out");
    }
    if (elided == 0 && sum != 0) die(hdr, 1, "unbalanced", "transaction does not balance");
    long fill = -sum;
    if (fill > MAX_AMOUNT || fill < -MAX_AMOUNT) die(hdr, 1, "range", "the inferred amount is too large");
    Txn t = { date, desc, NULL, 0, hdr };
    size_t cap = 0;
    for (size_t i = 0; i < nr; i++) {
        Raw *r = &raws[i];
        long amt = r->given ? r->amount : fill;
        long n = (long)r->na;
        long q = amt / n;
        if (amt - q * n < 0) q--;
        long rem = amt - q * n;
        for (long k = 0; k < n; k++) {
            if (t.np == cap) { cap = cap ? cap * 2 : 4; t.postings = xrealloc(t.postings, cap * sizeof(Posting)); }
            t.postings[t.np++] = (Posting){ r->accounts[k], n == 1 ? amt : (k < rem ? q + 1 : q), r->line };
        }
        free(r->accounts);
    }
    return t;
}

// ---- a string -> long map (FNV-1a, open addressing) ----
typedef struct { char *key; long val; } Slot;
typedef struct { Slot *slots; size_t cap, len; } Map;

static uint64_t fnv1a(const char *s) {
    uint64_t h = 1469598103934665603ULL;
    for (; *s; s++) { h ^= (unsigned char)*s; h *= 1099511628211ULL; }
    return h;
}
static Slot *map_find(Map *m, const char *k) {
    size_t i = fnv1a(k) & (m->cap - 1);
    while (m->slots[i].key && strcmp(m->slots[i].key, k) != 0) i = (i + 1) & (m->cap - 1);
    return &m->slots[i];
}
static void map_add(Map *m, const char *k, long v) {
    Slot *s = map_find(m, k);
    if (!s->key) {
        if ((m->len + 1) * 2 > m->cap) {
            Slot *old = m->slots;
            size_t oc = m->cap;
            m->cap *= 2;
            m->slots = calloc(m->cap, sizeof(Slot));
            for (size_t i = 0; i < oc; i++) if (old[i].key) *map_find(m, old[i].key) = old[i];
            free(old);
            s = map_find(m, k);
        }
        s->key = strdup(k);
        s->val = 0;
        m->len++;
    }
    s->val += v;
}
static Map map_new(void) { return (Map){ calloc(16, sizeof(Slot)), 16, 0 }; }

static void fmt_amount(long n, char *buf, size_t bn) {
    long m = n < 0 ? -n : n;
    snprintf(buf, bn, "%s%ld.%02ld", n < 0 ? "-" : "", m / 100, m % 100);
}

static int cmp_slot(const void *a, const void *b) {
    return strcmp(((const Slot *)a)->key, ((const Slot *)b)->key);
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: ledger FILE\n"); return 1; }
    g_path = argv[1];
    FILE *f = fopen(g_path, "rb");
    if (!f) { fprintf(stderr, "%s: cannot read the journal\n", g_path); return 2; }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *src = malloc((size_t)sz + 1);
    if (fread(src, 1, (size_t)sz, f) != (size_t)sz) { fprintf(stderr, "%s: cannot read the journal\n", g_path); return 2; }
    src[sz] = 0;
    fclose(f);

    Txn *txns = NULL;
    size_t nt = 0, tcap = 0;
    Raw *raws = NULL;
    size_t nr = 0, rcap = 0;
    int in_txn = 0;
    long date = 0, hdr = 0;
    char *desc = NULL;
    long lineno = 0;
    for (char *p = src; p < src + sz;) {
        char *e = memchr(p, '\n', (size_t)(src + sz - p));
        if (!e) e = src + sz;
        lineno++;
        size_t n = (size_t)(e - p);
        char *semi = memchr(p, ';', n);
        if (semi) n = (size_t)(semi - p);
        while (n > 0 && isspace((unsigned char)p[n - 1])) n--;
        if (n > 0 && p[0] != '#') {
            unsigned char b0 = (unsigned char)p[0];
            if (b0 >= '0' && b0 <= '9') {
                if (in_txn) {
                    if (nt == tcap) { tcap = tcap ? tcap * 2 : 64; txns = xrealloc(txns, tcap * sizeof(Txn)); }
                    txns[nt++] = close_txn(date, desc, hdr, raws, nr);
                }
                date = parse_header(p, n, lineno, &desc);
                hdr = lineno;
                nr = 0;
                in_txn = 1;
            } else if (is_ws(b0)) {
                if (!in_txn) die(lineno, 1, "syntax", "a posting must follow a transaction header");
                if (nr == rcap) { rcap = rcap ? rcap * 2 : 8; raws = xrealloc(raws, rcap * sizeof(Raw)); }
                raws[nr++] = parse_posting(p, n, lineno);
            } else {
                die(lineno, 1, "syntax", "expected a date (YYYY-MM-DD) or an indented posting");
            }
        }
        p = e + 1;
    }
    if (in_txn) {
        if (nt == tcap) { tcap = tcap ? tcap * 2 : 64; txns = xrealloc(txns, tcap * sizeof(Txn)); }
        txns[nt++] = close_txn(date, desc, hdr, raws, nr);
    }

    Map bal = map_new();
    for (size_t i = 0; i < nt; i++)
        for (size_t j = 0; j < txns[i].np; j++) map_add(&bal, txns[i].postings[j].account, txns[i].postings[j].amount);
    Map tree = map_new();
    char buf[4096];
    for (size_t i = 0; i < bal.cap; i++) {
        const char *name = bal.slots[i].key;
        if (!name) continue;
        size_t len = strlen(name);
        for (size_t k = 0; k < len; k++) {
            if (name[k] == ':') {
                memcpy(buf, name, k);
                buf[k] = 0;
                map_add(&tree, buf, bal.slots[i].val);
            }
        }
        map_add(&tree, name, bal.slots[i].val);
    }
    for (size_t i = 0; i < nt; i++) {
        long s = 0;
        for (size_t j = 0; j < txns[i].np; j++) s += txns[i].postings[j].amount;
        if (s != 0) { fprintf(stderr, "transaction at line %ld does not balance (sum %ld)\n", txns[i].line, s); return 101; }
    }
    Slot *rows = malloc(tree.len * sizeof(Slot));
    size_t nrow = 0;
    for (size_t i = 0; i < tree.cap; i++) if (tree.slots[i].key) rows[nrow++] = tree.slots[i];
    qsort(rows, nrow, sizeof(Slot), cmp_slot);
    char amt[64];
    for (size_t i = 0; i < nrow; i++) {
        const char *name = rows[i].key;
        int depth = 0;
        const char *leaf = name;
        for (const char *c = name; *c; c++) if (*c == ':') { depth++; leaf = c + 1; }
        fmt_amount(rows[i].val, amt, sizeof amt);
        printf("%16s  %*s%s\n", amt, 2 * depth, "", leaf);
    }
    fmt_amount(0, amt, sizeof amt);
    printf("----------------\n%16s\n", amt);
    return 0;
}
