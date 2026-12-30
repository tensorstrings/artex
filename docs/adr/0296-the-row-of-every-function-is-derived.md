# ADR-0296: The row of every function is derived

- Status: Accepted (2026-12-30); built
- Date: 2026-12-30
- Tags: effects, types, diagnostics, tooling, ADR-0089, ADR-0090, ADR-0091, ADR-0092, ADR-0253, ADR-0265, ADR-0294
- Beads: artex-ao2i
- Tests: `compiler/selfhost/tests/derive_tests.ax`, `rows_tests.ax`, `row_tests.ax`, `reach_tests.ax`

## Context

A row was checked against the calls that state rows. A function without a row was a hole (ADR-0089): `go` with an empty row could call `plain`, and
`plain` could log. So a row was true only if everybody below wrote one too. The other way round, an operation counted that could not happen:
`half(n)` was refused where `n >= 0` was known, if `half` was one call further away. The owner decided that the row follows from the
program, through all calls, and that an effect is left out when it is impossible.

## Decision

1. **Every function has a derived row**: what its body performs, and what everything it calls performs. Recursion gives the least row that fits.
   `performs` is optional. Where it is written it is a promise, checked against the derived row.
2. **A call of a function without a row counts**, for callers that state a row and for `main`. This replaces that part of ADR-0089.
3. **An operation is left out only for a proven reason**: a handler answers it, or it cannot happen in this call. Unknown means that it stays.
4. **A parameter whose type states no row performs what the function given performs**, filled in at each call. `each(xs, square)` performs nothing.
   The same holds for a function that is given back: to build `f` after `g` performs nothing, to call it does.
5. **A stated row is what callers see.** An operation that is stated and that the body never performs still counts: it is the author's word, and the body
   may change. If the body performs it under a condition, a call in which the condition cannot hold leaves it out.
6. **A function that is kept** (in a list, a field or a place whose type states no row, or given to code that is not known) counts for a
   function that states a row, where it is kept. For `main` it does not count, since it may be called under a handler later.
7. **`ax effects f.ax [function]`** shows the derived rows, the way to each operation with lines, and what was left out and why; `--json` for programs.
   A refusal shows what the row allows, the operation, the way to it and the line of each step.
8. **`unstated-row`** in `ax lint`: a public function of a library that performs something should state it.

## What can be proved impossible

The compiler keeps, for each operation, the conditions under which a function performs it, over the function's own parameters. At a call the
arguments are put in, with what is known there, and its own linear arithmetic decides (`lia.ax`; no Z3 in `ax check`). At most five conditions of six
facts each are kept for an operation of a function; beyond that it counts always.

| Known | Not known |
|---|---|
| `i64` parameters, numbers, `Bool` parameters, `let`, `+ - * / %`, comparisons, `&&`, `\|\|`, `!` | text, floats, `Dyn`, fields, elements, lengths, what a call gives back |
| `if`, `match` on numbers and `Bool` with guards, statements that leave, `assert`, invariants of loops | `is_some(x)` and then `unwrap(x)`: constructors are not facts |
| a function's own `where`, in its body | the `where` of a function that is called: `ax check` does not refuse a caller that breaks it, so it is no proof |
| the counter of `for i in a..b`, and values that a loop does not change | the range of another value that a loop changes, or that two branches give |

**Overflow.** `+`, `-` and `*` stop the program outside their range (ADR-0154), they never wrap. So reasoning over whole numbers without a bound is right:
after `n * n` the value is not negative, or the program has stopped.

**A mistake this repaired.** The old check compared conditions by the names of variables. After `if n < 0 { let n = 5 .. }` it took the new `n` for the old one
and called an operation impossible that happened. A value now has a name of its own.

## How

`rows.ax` walks each body once and writes down its calls with their conditions, arguments and handlers. `derive.ax` first finds the rows without
conditions, which is quick, and looks at conditions only where an operation is not allowed, or is asked about. A unit that declares no operation does
neither. The older walks that asked the same (`main_reach_reason`, `row_undeclared`, `undis_scan`) are gone.

Before and now, in turns on a busy machine:

| | before | now |
|---|---|---|
| check of the compiler, mean of 12 | 4.80 s | 4.77 s |
| check of `apps/sqlite`, mean of 20 | 0.58 s | 0.59 s |
| compiler to LLVM IR, best of 2 | 6.83 s | 6.79 s |
| size of `axc` | 4,645 KB | 4,698 KB |

Of 1,087 files in this repository one was refused, rightly: a handler in `apps/ledger/tests/host_tests.ax` had no clause for `append_text`. No public
function of `lib/std` that performs something was without a row.

## Which handler answers

The nearest one around the call (ADR-0295). So a handler answers in a row only where it stands around a call. The body of a function that is made inside
`with H { .. }` performs the operations of `H` as before, wherever the function goes: `let f = with H { fn() => op() }` and then `f()` performs `op`, and
`with H { f() }` does not. A function that is kept, or given to an operation or to code that is not known, counts without the handlers around that place,
since nothing says that they stand around its call. If the type of the parameter states a row, the function is compared with that row instead.

## Alternatives

- **Rows as advice only** (ADR-0089). Nobody could rely on a stated row.
- **Ask for a row on every function.** The same safety with much more to write, and small helpers would copy long rows.
- **Z3 in `ax check`.** It proves more, but the verdict of a check would depend on a program that may be missing, and on time.
- **Count what `main` keeps.** Programs that build a table of functions and call them under a handler would be refused.

## Effects that are never performed

`performs !Net` (artex-ajzp) was read as a row that allows `Net`. It says now that the function never performs an operation of `Net`, and
the derived row decides it, with the same reasons for leaving an operation out. A parameter whose type states no row is refused
there, since what it performs is not known. A function type cannot say it: a type states what may happen.
