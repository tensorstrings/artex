# ADR-0187: `ax test` checks first, and one test cannot end the run

- Status: proposed
- Date: 2026-12-24
- Extends: ADR-0097, ADR-0102 (the runner), ADR-0148 (positions), ADR-0181 (projects)
- Beads: artex-o9u.9, artex-58f.1

## Context

When the checker rejected a test file, `ax test` ran it on the interpreter after a note and exited 0
if the tests passed (probe `a05`, finding F4 of ADR-0176). Five of this repository's test units had
been rejected for some time, and one of them exists to test the native tier.

A failing `assert(a == b)` printed neither value, and in a test not its place. A test that
died natively ended the run, so the tests after it were not reported. There was no way to run one
test.

## Decision

1. **A rejected file does not run.** `ax test` applies `ax check`'s verdict before any of the file's
   code runs, prints the same diagnostic and exits 1. One difference stays: a test may use a private
   or unimported name of another module. Name collisions, unbound names, reserved names, types,
   effects and grades are all checked, and so is a `main` in the file.
2. **The interpreter is for programs that check.** A unit with no native form still falls back to it,
   after a note.
3. **An opt-out is written in the file.** A unit that tests how the interpreter treats code the
   checker refuses says so among the comments that open the file:

       // ax:test-unchecked: <reason>

   It runs on the interpreter, after a note that repeats the reason. No reason, `--native-only`, or a
   file that passes the checker is an error, so the line cannot outlive its need. It does not turn
   off the borrow checks. No unit in this repository needs it today.
4. **Each test's end is its own.** The runner writes its progress to a state file. If the process ends
   inside a test, the driver reports that test as failed and starts a new process at the next one.
   The run costs nothing extra unless a test dies. Both tiers use the same driver. Tests of one
   file still share a process, so they are not isolated from each other's side effects.
5. **`assert` on a comparison shows both sides.** For `== != < <= > >=` the operands are evaluated
   once, and a failure prints them after the source excerpt as `left` and `right`. A string is
   quoted, escaped and cut at 2000 bytes. This holds in every program, not only in tests. The
   message argument of such an assertion is now evaluated only on failure on both tiers.
6. **Choosing tests.** `--list`, `--only=NAME` (`test_` optional, `*` matches any text) and `--failed`.
   Failed names are kept beside the source in `<unit>__ntest.failed`, which exists only while there
   are some. A selection that matches nothing fails, and so does a file with no tests. In a project a
   file with nothing selected is skipped, and the run fails if every file was. An unknown option
   and a second file are errors; both were ignored.

## Consequences

- A test function that takes parameters or does not return `i64` is now an error that names it. It
  used to send the unit to the interpreter.
- `axc interp-test` still runs a unit unchecked. It is the raw interpreter entry the tier comparison
  uses.
- Positions in test output name the user's file, so the native runner compiles test units the way
  `ax run` compiles programs.
- A user type whose `==` is an instance method is compared by a call, so its assertion shows no sides.

## Rejected

- *Fall back but exit nonzero.* The file's code would still have run.
- *A process per test.* Slower for every run, and tests in one file may rely on a shared start.
- *A command-line opt-out.* It would not be visible in the file, and scripts would set it for all.
- *Expected and actual as names.* Nothing in `a == b` says which is which.
