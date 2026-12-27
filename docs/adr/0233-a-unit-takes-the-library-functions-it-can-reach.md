# ADR-0233: A unit takes the library functions it can reach

- Status: Accepted
- Date: 2026-12-27
- Tags: compile time, modules. Amends ADR-0064 (what a unit is made of)

## Context

A unit is the text of all its modules, one after the other. A program that imports one function of `std::str` was lexed,
parsed, typed, graded and emitted with all of `std::str`, and with what that imports. In a 10-line program, 60 of 581
library functions could be reached. So the library's size set the time of a small `ax check`, and each new library
function made every check slower.

## Decision

1. `libuse.ax` cuts the library modules (`std/*`) of a unit down before they are lexed. A function stays when text that
   stays names it. The start is all text of the program's own modules and every library item that is not a function: types,
   effects, instances, handlers, constants. Words in strings count, because of `${..}`. Words in comments do not.
2. This is a rule on names, not on calls. It keeps too much at times and never too little, and it needs no parse.
3. What goes becomes blanks and newlines of the same length. Offsets, lines and columns of the rest do not move. An import
   loses the names that went.
4. When the short unit has an error, the unit is read again with the whole library, and that verdict counts. So messages
   and "did you mean" hints are the same as before, and a wrong cut costs time, not a wrong answer.
5. The entry file is never cut: `ax check lib/std/str.ax` checks all of it. `ax doc`, `ax spec`, the law report and the
   `emit-lib` commands list or export functions, so they read the whole library.

## Evidence

x86-64 Linux, CPU time and peak memory, both compilers built the same way:

| | before | after |
|---|---|---|
| `check`, 10 lines with `std::str` | 0.070 s, 31 MB | 0.006 s, 8 MB |
| `check apps/ledger` | 0.321 s, 101 MB | 0.182 s, 65 MB |
| emit `apps/ledger` | 0.502 s, 137 MB | 0.308 s, 87 MB |
| `verify apps/ledger` | 1.762 s, 414 MB | 1.311 s, 280 MB |
| `interp-run apps/ledger` | 0.254 s, 59 MB | 0.131 s, 54 MB |

`ax check` gives the same verdict and text for all 797 files compared, and none of them needed the second reading of
decision 4 to pass.

## Consequences

- An error in a library function that a program does not use no longer shows when that program is checked. The library's own
  files and tests still check every function. This also holds for a `std/` directory of a project's own.
- `ax verify` no longer lists obligations of library functions that the program does not reach, so its counts can be lower.
- The names the compiler itself adds to a program must not be library functions, or decision 4 reads the unit twice.
- Library text must keep to the form the cut relies on: a top-level item starts in column 0, and the lines after it do not.
