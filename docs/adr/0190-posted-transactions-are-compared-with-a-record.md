# ADR-0190: Posted transactions are compared with a record

- Status: proposed
- Date: 2026-12-24
- Bead: artex-06i
- Scope: the example application `apps/ledger`; no language or library change

## Context

The ledger's lifecycle model promises that a posted transaction is never edited. The app had no
notion of posting: its journal is a text file, and changing both amounts of a transaction was
accepted silently. A program cannot stop someone from editing a text file. It can notice.

## Decision

1. **A second file.** `ledger post J LINE` writes the content of the transaction to `J.posted`, one
   line per entry, numbered from 1. `ledger check J` fails unless every entry is in the journal
   exactly once, and names the entry and what changed. The file is only ever appended to. A journal
   without a record and without post lines (4) behaves as before.
2. **Identity is content**: the date, the description, and the accounts and amounts in order, as
   parsed. The number is only a name for people. Layout, comments and position are not content, so
   the file stays freely editable around the posted entries. Two transactions with equal content
   are one transaction: a copy of a posted one is reported, and a real repetition needs another
   description. `post` refuses a transaction that is already recorded or whose amounts are all 0.
3. **A reversal is an entry too.** `ledger reverse J N [DATE]` appends the opposite transaction to
   the journal and records it as `reverse:N`, so it is protected like the original. A second
   reversal of `N`, and a reversal of a reversal, are refused, as in the model. The date is the
   original's unless given: the program does not read a clock.
4. **Post lines.** Each line of the record starts with a checksum of itself and of the checksum
   before it, so an edited or missing line is found. A record cut at a line end is still
   consistent, so its length is also written to the journal, as the comment
   `; ledger: posted N CHECKSUM`. A journal with such a comment and no record fails `check`.
5. **Record first, then journal.** Each write is flushed with `fsync` and read back. The record's
   line is complete before the journal changes and holds everything the journal needs, so the
   states after a stop are:

   | Stopped | `check` | `recover` |
   |---|---|---|
   | before the record's line | passes | nothing to do |
   | inside the record's line | `interrupted` | cuts the partial line: nothing was posted |
   | after it, or inside the journal's addition | `interrupted`, or a parse error for half a reversal | appends the missing rest to the journal |

   `recover` first computes the result and refuses if that would not pass `check`. Repair is a
   separate command, because the same state arises when someone deletes the post line. `post` and
   `reverse` refuse while `check` fails.
6. **The rules are parameters.** The only functions that make an entry take the computed sum, size,
   earlier number and earlier reversal as refined parameters (`sum == 0`, `size >= 1`,
   `known == 0`, `by == 0`), so `ax verify` proves that every path to an entry has tested them.

## What this does not protect

- The checksum is a 31-bit polynomial without a key. It finds accidents and careless edits. Anyone
  who edits both files on purpose, or deletes the record and the post lines, is not detected.
- Old copies of both files, restored together, agree with each other.
- There is no lock. Two commands at once can give two entries the same number, which `check` then
  reports as damage. An editor that saves an old copy of the journal removes the post line.
- `fsync` is as good as the operating system makes it; on macOS a power failure can still lose
  data in the drive's cache. The directory is not flushed after the record is created.
- Reports include unposted transactions and do not check the record.
- That `check` finds every change and `recover` always succeeds is tested (at every byte of both
  files, for four operations), not proved: the solver cannot see into lists or strings.

## Alternatives

- **An identifier written into the transaction.** It would tell an edit from a removal with
  certainty and allow equal transactions. But posting would have to rewrite the middle of a file a
  person may have open, and a rewrite can lose the whole journal where an append cannot.
- **Position as identity.** Inserting a line above would change it.
- **A cryptographic signature.** It needs a key kept from the person who edits the files, which a
  local program run by that person does not have.

## Consequences

- In `tests/conform_tests.ax`, `reverse` runs the app's code. Posting twice and posting zero amounts
  now agree with the model. An edit after posting (and, now that it can be reached, after
  reversing) still differs, because the app sees it only afterwards; none passes `check`.
- `check` prints the same line as before when it succeeds.
- A journal that was posted to and lost its record fails `check`, although it has no record file.
