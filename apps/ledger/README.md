# ledger: a double-entry accounting ledger in Artex

A command-line ledger over a plain-text journal: it parses and validates the journal (every
transaction must sum to zero), and prints a balance sheet, the register of one account, a trial
balance and some statistics. It can post transactions: a later edit of a posted one is detected.
It also model-checks the lifecycle of a transaction with `std::mc`.
It is the first application written in Artex that is not the compiler.

## Build and run

From the repository root (after `scripts/rebuild-native.sh`):

```
scripts/ax build apps/ledger/main.ax          # native executable apps/ledger/main
apps/ledger/main balance  apps/ledger/examples/sample.journal
apps/ledger/main register apps/ledger/examples/sample.journal liabilities:card
apps/ledger/main trial    apps/ledger/examples/sample.journal
apps/ledger/main stats    apps/ledger/examples/sample.journal
apps/ledger/main check    apps/ledger/examples/sample.journal
apps/ledger/main gen 35000 7 > big.journal    # a generated journal (~112k postings)
apps/ledger/main model                        # the lifecycle model check
```

`ax build` leaves `main`, `main.ll` and `main.rt.ll` next to the sources. A plain native build
never frees memory: on the 112k-posting journal it peaks at about 2.5 GB. Build with
`AX_GC=1 scripts/ax build apps/ledger/main.ax` for a collected binary (about 340 MB, and about
five times slower).

Exit status: 0 on success, 1 for a usage or journal error or a refusal, 2 when a file cannot be
read or written.

Tests (each unit runs natively; `app_tests` runs on the interpreter tier, see below):

```
scripts/ax test apps/ledger/tests/parse_tests.ax
scripts/ax test apps/ledger/tests/book_tests.ax
scripts/ax test apps/ledger/tests/app_tests.ax
scripts/ax test apps/ledger/tests/lifecycle_tests.ax
scripts/ax test apps/ledger/tests/posting_tests.ax   # posting, reversing, damage, interruptions
scripts/ax test apps/ledger/tests/files_tests.ax     # the same commands on real files
scripts/ax test apps/ledger/tests/conform_tests.ax   # the app against its lifecycle model
scripts/ax verify --no-z3 apps/ledger/main.ax     # the proofs (split, dates, book, posting)
```

## The journal format

```
; a comment; `;` anywhere starts one, and `#` at the start of a line
2024-01-01 Opening balances          <- header: a date, then a description
    assets:bank:checking      250000 <- indented posting: account, amount in minor units
    equity:opening                   <- one posting per transaction may leave the amount out
2024-01-09 Dinner, split three ways
    expenses:food:alice,expenses:food:bob,expenses:food:carol    10000
    liabilities:card                 <- several accounts joined by `,` share the amount
```

Accounts are `:`-separated segments of ASCII letters, digits, `_` and `-`. Amounts are integers
with an optional sign and `_` separators, at most 10^12. A transaction needs two or more posting
lines and must balance. A shared amount is split so that the shares differ by at most one minor
unit and add up exactly (10000 three ways is 3334, 3333, 3333).

Errors name the file, line, column and a stable kind:

```
$ apps/ledger/main check typo.journal
typo.journal:1:1: error[unbalanced]: transaction does not balance: its postings sum to 0.45
```

The kinds are `date`, `account`, `amount`, `range`, `syntax`, `postings`, `elided`,
`unbalanced`.

## Posting

A journal is a text file, so nothing can stop an edit. Posting makes an edit visible:

```
$ ledger post my.journal 8             # the transaction at line 8
posted 1: 2024-01-03 Rent for January
$ ledger check my.journal              # after both amounts were changed in an editor
my.journal: error[edited]: posted transaction 1 (2024-01-03 Rent for January) was edited, at line 8: posting 1 is expenses:rent 1300.00, was expenses:rent 1200.00, posting 2 is assets:bank:checking -1300.00, was assets:bank:checking -1200.00
$ ledger reverse my.journal 1 2024-02-01
reversed 1 with 2: 2024-02-01 Reversal of 1: Rent for January
```

(`ledger` is `apps/ledger/main`; `reverse` refuses while `check` fails, so the edit was undone
first.) A mistake in a posted transaction is corrected by reversing it and writing a new one.
Without a date, the reversal gets the date of the original. A journal that was never posted to
behaves as if none of this existed.

**The files.** `post` and `reverse` append to `my.journal.posted`, the record, and then to the
journal: a comment `; ledger: posted <number> <checksum>`, and for `reverse` the opposite
transaction before it. Neither file is ever rewritten. Keep them together, and keep the newest of
those comments; older ones may go.

**What a transaction is.** Its date, description and postings (accounts and amounts, in order).
Comments, spacing, its place in the file and the way an amount is written do not matter. Two
transactions that agree in all of that are the same one, so `check` reports a copy of a posted
transaction as a duplicate. If it really happened twice, give the second another description.

**What `check` refuses**, besides a journal that does not parse:

| Kind | Meaning |
|---|---|
| `edited`, `removed`, `duplicated` | a posted transaction is not in the journal exactly once; the message says what changed. The likeness that tells `edited` from `removed` is a guess, the failure is not |
| `record` | a line of the record was edited or removed, or is not a possible entry |
| `record-short`, `record-missing` | the journal's comment names more entries than the record has |
| `post-line` | such a comment was edited, or the two files do not belong together |
| `interrupted` | the record is ahead of the journal: run `ledger recover` |

**Interruptions.** The record is written first and holds the whole entry. If the program stops
before the journal is written, `ledger recover` completes the journal from the record. If it stops
inside the record's new line, `recover` cuts that line off, and the command never happened. It
refuses to touch anything else. `post` and `reverse` refuse to run until this is done.

**What is not protected.** The checksums are not signatures: there is no key. Someone who edits
both files on purpose, or removes the record together with the comments in the journal, is not
detected. Nor is an old copy of both files, or a transaction that was never posted. The reports
(`balance`, `register`, ...) do not check the record and include unposted transactions; run
`check` first. There is no lock: run one command at a time, and reload the journal in your editor
after posting (saving an old copy drops the comment, which `check` reports as `interrupted`).

The reasons are in `docs/adr/0190-posted-transactions-are-compared-with-a-record.md`.

## Sample output

For `examples/sample.journal`:

```
$ apps/ledger/main balance examples/sample.journal
         4292.65  assets
         4232.65    bank
         4232.65      checking
           60.00    cash
        -2580.00  equity
        -2580.00    opening
         1387.35  expenses
          187.35    food
           33.34      alice
           33.33      bob
           33.33      carol
         1200.00    rent
        -3100.00  income
        -3100.00    salary
            0.00  liabilities
            0.00    card
----------------
            0.00

$ apps/ledger/main register examples/sample.journal liabilities:card
2024-01-05 Groceries                    liabilities:card                -67.35        -67.35
2024-01-09 Dinner, split three ways     liabilities:card               -100.00       -167.35
2024-01-28 Pay the card                 liabilities:card                167.35          0.00

$ apps/ledger/main trial examples/sample.journal
account                                    debit          credit
assets:bank:checking                     4232.65
assets:cash                                60.00
equity:opening                                           2580.00
expenses:food                              87.35
expenses:food:alice                        33.34
expenses:food:bob                          33.33
expenses:food:carol                        33.33
expenses:rent                            1200.00
income:salary                                            3100.00
liabilities:card
----------------------------------------------------------------
total                                    5680.00         5680.00
```

## Layout

| File | What it is |
|---|---|
| `model.ax` | `Posting`, `Txn`, `ParseError`, the `ParseFail` effect, amount formatting |
| `dates.ax` | dates as yyyymmdd codes; `days_in_month` and `encode_date` carry proved contracts |
| `split.ax` | sharing an amount between accounts; the shares are proved to sum to the amount |
| `parse.ax` | the parser; errors go through the `parse_fail` operation |
| `book.ax` | balances, the account tree, register, trial balance; `ledger_total` is proved to be 0 |
| `posting.ax` | the record's text, what `check` compares, what `post`, `reverse` and `recover` write |
| `files.ax` | appending to a file through the C library |
| `report.ax` | the reports, written through the `Console` effect (`Stdout` and `Capture` handlers) |
| `app.ax` | the command line as `run(args)`, over the `Files` and `Console` effects |
| `gen.ax` | the deterministic journal generator |
| `lifecycle.ax` | the transaction lifecycle model for `std::mc`, with two broken variants |
| `main.ax` | arguments in, real handlers installed |

## What is proved, and what is only checked

`scripts/ax verify --no-z3 apps/ledger/main.ax` proves, with the built-in solver and a checked
certificate for every verdict: the split shares sum to the amount (an inductive lemma over
`spec fn shares_sum`), `days_in_month` is in 28..31, `encode_date`'s last digits are the day and
month, every call to `encode_date` from the parser satisfies its preconditions, and
`ledger_total` can only answer 0. For posting: an entry is only made for a transaction whose
computed sum is 0, whose amounts are not all 0 and which is not in the record; a reversal is only
made of a posting that was not reversed; an amount and its opposite add up to 0; and the checksum
stays within its bounds. One obligation stays UNDECIDED (`days_in_month` in the
generator, explained in `gen.ax`). The solver cannot see inside lists, so "every transaction in
the parsed journal sums to zero" is checked at run time (by the parser, and again by
`ledger_total`), not proved. In the same way, that `check` finds every edit and that `recover`
always succeeds are tested, not proved.

## The app and its lifecycle model

`lifecycle.ax` describes a protocol. `tests/conform_tests.ax` drives it and the app with the same
actions and compares status, booked amounts and balances after every step: over random runs, over
every action in every state of the model, and over the traces `std::mc` finds. `post` and `reverse`
are the functions behind the commands, `balance` is the parser accepting the transaction, and an
edit is made to the journal's text by the test, because the app has no edit command. After each
step the two files must pass `check`. A model search that stops at a cap (BOUND) is reported
INCONCLUSIVE, by name.

The two differ in these cases only. The test keeps the smallest run of each, and fails if one
disappears or a new one turns up:

| Smallest run | The model | The app |
|---|---|---|
| `balance` | refuses amounts 0 and 0 | the parser accepts the transaction (`post` refuses it) |
| `edit_a_up, edit_b_down, post` | refuses to post before `balance` | posts it: there is no separate mark |
| `edit_a_up, edit_b_down, balance, post, edit_a_up` | refuses to edit after posting | cannot refuse; `check` then fails |
| `edit_a_up, edit_b_down, balance, post, reverse, edit_a_up` | refuses to edit after reversing | the same |

So the model's safety rule, "a posted transaction is never edited", holds in the app in a weaker
form: such an edit never passes `check`. The test tries every pair of amounts in the model's range.

A failing run prints a token. To run that one case again:

```
AX_PROP_REPLAY='<token>' scripts/ax test apps/ledger/tests/conform_tests.ax
```

## Workarounds in this code, and why

These are places where the code is not written the obvious way because of the compiler as it
stands (December 2026). Each has a comment at the site.

- No `let x: T = ..` annotations anywhere the parser's `try` reaches, and no `panic` there, and
  no function there that pushes onto a list it was given: each of those makes the whole program
  run on the interpreter tier instead of natively. Elements of lists are typed through small
  accessor functions (`raw_at`) instead of annotated `let`s.
- No `continue` in the parser's main loop, and `load_text(path)` is bound to a name before it is
  matched: in both cases `ax check` passes and `ax build` refuses the program.
- An element read out of a `List[Posting]` is not a `Posting` to the checker, so field access on
  it needs `let p: Posting = ..` (outside the parser) or an accessor (inside it).
- Proof-carrying code is written as `if / else if` chains, because a condition joined with `&&`
  or `||` gives the verifier nothing, and as recursion rather than loops, because a loop
  invariant can only mention variables the loop assigns and is not checked path by path.
- `read_file_opt` of a directory answers a corrupt string (length -1) whose printing aborts the
  process, so the file handler refuses directories first.
- The `Capture` handler resumes in non-tail position, so the tests that use it (`app_tests`)
  run on the interpreter tier (about 15 s instead of under a second). It also runs the program
  again from the start for each line printed, which repeats file writes
  (`repros/replayed_body_repeats_file_writes.ax`), so `files_tests` collects the output in a file.
- Files are written through the C library (`files.ax`): `write_file` empties a file before it
  writes it, and cannot append.
- Names are chosen to differ from those in other modules: a lemma named like a function of another
  module is taken for it there, and a helper named `checksum` breaks `std::prop`.
