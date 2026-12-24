# ledger: a double-entry accounting ledger in Artex

A command-line ledger over a plain-text journal: it parses and validates the journal (every
transaction must sum to zero), and prints a balance sheet, the register of one account, a trial
balance and some statistics. It also model-checks the lifecycle of a transaction with `std::mc`.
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

Exit status: 0 on success, 1 for a usage or journal error, 2 when the journal cannot be read.

Tests (each unit runs natively; `app_tests` runs on the interpreter tier, see below):

```
scripts/ax test apps/ledger/tests/parse_tests.ax
scripts/ax test apps/ledger/tests/book_tests.ax
scripts/ax test apps/ledger/tests/app_tests.ax
scripts/ax test apps/ledger/tests/lifecycle_tests.ax
scripts/ax test apps/ledger/tests/conform_tests.ax   # the app against its lifecycle model
scripts/ax verify --no-z3 apps/ledger/main.ax     # the proofs (split.ax, dates.ax, book.ax)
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
`ledger_total` can only answer 0. One obligation stays UNDECIDED (`days_in_month` in the
generator, explained in `gen.ax`). The solver cannot see inside lists, so "every transaction in
the parsed journal sums to zero" is checked at run time (by the parser, and again by
`ledger_total`), not proved.

## The app and its lifecycle model

`lifecycle.ax` describes a protocol; the app has no lifecycle code. `tests/conform_tests.ax` drives
both with the same actions and compares status, booked amounts and balances after every step: over
random runs, over every action in every state of the model, and over the traces `std::mc` finds.
`balance` is the parser accepting the transaction, `post` is the app accepting a journal with the
transaction added to it, and an edit is made to the journal's text by the test, because the app
has no edit command. `reverse` has no counterpart in the app: a run that needs it is
reported INCONCLUSIVE, by name, and so is a model search that stops at a cap (BOUND).

Where both sides can be compared, they differ in these cases only. The test keeps the smallest
run of each, and fails if one disappears or a new one turns up:

| Smallest run | The model | The app |
|---|---|---|
| `balance` | refuses amounts 0 and 0 | accepts the transaction |
| `post` | refuses amounts 0 and 0 | accepts the transaction (the books do not change) |
| `edit_a_up, edit_b_down, post` | refuses to post before `balance` | books it: there is no separate mark |
| `edit_a_up, edit_b_down, balance, post, post` | posts once | books it twice: equal transactions are not duplicates to it |
| `edit_a_up, edit_b_down, balance, post, edit_a_up` | refuses to edit after posting | reads the edited text: it refuses the unbalanced journal, and accepts it once the other posting is edited too |

So the model's safety rule, "a posted transaction is never edited", is not something this app
enforces; its journal is a text file that it only reads.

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
  run on the interpreter tier (about 40 s instead of under a second).
