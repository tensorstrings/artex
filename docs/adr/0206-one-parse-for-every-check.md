# ADR-0206: One Parse for Every Front-End Check

- Status: proposed
- Date: 2026-12-25
- Refines: ADR-0188 (the toolchain's memory), ADR-0119 (when the collector runs)
- Scope: the front end in `parse.ax`, `typeck.ax`, `grade.ax`, `verify.ax`, `resolve.ax`, `visibility.ax`,
  the drivers in `llvm.ax`, name tokens in `lexer.ax`, byte comparison in `rt.ax`

## Context

`use typeck::{..}` brings in the whole compiler, 3.8 MB of source. `ax check` of such a program took 4.3 s
and `axc interp-run` 9.8 s before the program started. A sampled profile found no quadratic pass. The time
went to doing the same work again:

- The assembled unit was parsed five times: for the parser's own errors, for leftover tokens, for names, for
  types and for grades. Its modules were parsed one and a half times more. That is half of `ax check`.
- The unit was lexed for each of seven checks, and each module about eight times.
- The plan that renames colliding functions was made twice, and twice more to print an error.
- In `interp-run` two thirds of the time was the collector. Its first threshold is 4 MB, so it ran 32 times
  while the tables it walked were still being built.

## Decision

1. **`parse_once` parses a unit for all its checks.** The result is read-only. A pass that writes takes
   `parsed_table`, a table of its own that shares the syntax trees. The passes replace records and bodies; the
   one thing written in place is a record's type list, so that list is copied.
2. **Written types are recorded as sites.** Only the type checker resolves them, and only after the syntax
   checks have passed. The shared parse notes where they are; `parsed_types` reads them.
3. **A unit that declares notation is parsed again for the grade checker,** which reads the source without the
   notation rewritten. That is what it did before.
4. **`llvm.ax` keeps a unit's modules, plan, source, tokens, parse and ghost view in one dictionary,** each
   made on first use. The checks and the error printer take that dictionary.
5. **A module carries its tokens and its table.** `[name, source]` still works for callers that have no more.
6. **Equal names are one string in a token list,** and strings of one length are compared last byte first:
   tokens (`punct:(`) and constructor names (`AAdd`, `ASub`) differ at the end.
7. **The interpreter's collector starts at 128 bytes per byte of source.** A unit under 32 KB keeps 4 MB, and
   `AX_GC_THRESHOLD`, `AX_GC_STRESS` and `AX_GC=0` still win.

What is accepted, refused and printed does not change.

## Measurements

Before is 8eb7207. Each figure is the lowest wall time of four runs (15 for the tiny program), the two
binaries run in turn on the same sources. Memory is the highest of those runs. The machine was shared, so
compare the two columns rather than single figures with other documents; the row for `llvm.ax` was taken
under the heaviest load.

| Command | Program | Before | After | Memory before | Memory after |
|---|---|---|---|---|---|
| `check` | tiny | 0.007 s | 0.007 s | 11 MB | 11 MB |
| `check` | imports `typeck` | 4.68 s | 2.16 s | 2787 MB | 829 MB |
| `check` | imports `llvm` | 4.80 s | 2.19 s | 2845 MB | 834 MB |
| `check` | `llvm.ax` | 6.46 s | 2.67 s | 3387 MB | 960 MB |
| `check` | `typeck.ax` | 5.41 s | 2.38 s | 3134 MB | 905 MB |
| `check` | `parse.ax` | 5.26 s | 2.23 s | 3159 MB | 903 MB |
| `check` | `artex.ax` | 4.99 s | 2.28 s | 2828 MB | 838 MB |
| `check` | type error, big import | 5.12 s | 1.90 s | 3159 MB | 785 MB |
| `interp-run` | tiny | 0.008 s | 0.008 s | 11 MB | 11 MB |
| `interp-run` | imports `typeck` | 10.93 s | 3.48 s | 405 MB | 1043 MB |
| `interp-run` | imports `llvm` | 9.38 s | 3.11 s | 397 MB | 1037 MB |
| `build` | tiny | 0.069 s | 0.067 s | 81 MB | 81 MB |
| `build` | imports `typeck` | 19.67 s | 17.07 s | 2787 MB | 1183 MB |
| `build` | imports `llvm` | 7.09 s | 4.21 s | 2844 MB | 891 MB |

Output and exit codes were compared for 7,000 mutated programs (`check`, `check --json`, `check --restricted`,
`interp-test-gate`) and 854 files of the repository (the same without `--restricted`): no difference.

## Consequences

- A new check must not write to `u_parse`, `u_ghost`, `mod_ft` or `mod_toks`. `parseonce_tests.ax` covers the
  known case. To look for others, hash the table before and after the checks; this found none in the 1,873
  units of the comparison that reached the type checker, and did find the type list when it was not copied.
- `interp-run` of a very large unit holds more memory than before, about what `ax check` of it did.
- The rest is spread over many walks of the syntax tree. The largest single costs are the tests of a
  `match` arm, which compare constructor names one arm at a time, and the check that a list element is a
  syntax tree node. A `match` that switches on a number would help every program and is a change to code
  generation.
- `interp-run` parsed the unit once more to run it. The addition below removes that.

## Alternatives

- **A cache on disk.** It must be invalidated, and does not help the first run.
- **Taking the module tables from the unit's parse.** Renaming needs the module tables before the unit exists.
- **Running the front end uncollected in a child process.** It costs every small program a process.

## Addition, 2026-12-26: the interpreter runs the table that was checked

After the decision above, `ax interp-test` still read, planned and parsed a unit twice: once in a gate
process, once in the process that ran the tests. `interp-run` parsed twice in one process.

8. **The process that interprets a unit also runs its gate, on one parse.** `u_run_table` gives the
   preparation passes a `parsed_table` of their own and then drops the unit's modules, plan, tokens and
   parse. The command `interp-test-gate` is gone. A test process that is started again after a crash skips
   the gate, as before.
9. **`test-check` checks names and then types on one parse.** The command `test-types` is gone. `test-scan`
   lexes once, not three times.
10. **The reserved names are read from the runtime's own declaration lines.** Every command used to emit
    two whole modules to find them. A test in `diag_tests.ax` compares the set with the names of emitted
    modules.
11. **Two strings that grew by appending are built from parts**: the runtime's one-byte string constants,
    and the snapshot `type_loops` compares between rounds.

Before is 9334b18, after is this change, least wall time of interleaved runs on a shared machine. Memory is
the peak of the largest process.

| Command | Program | Before | After | Memory before | Memory after |
|---|---|---|---|---|---|
| `check` | tiny | 5.9 ms | 3.6 ms | 11 MB | 6 MB |
| `run` | tiny | 7.3 ms | 4.8 ms | 11 MB | 6 MB |
| `interp-run` | tiny | 7.1 ms | 4.8 ms | 10 MB | 7 MB |
| `run` | `10_collections.ax` | 111 ms | 103 ms | 28 MB | 28 MB |
| `interp-run` | `10_collections.ax` | 43 ms | 37 ms | 21 MB | 21 MB |
| `test` | `std_json_tests.ax` | 422 ms | 422 ms | 90 MB | 91 MB |
| `interp-test` | `std_json_tests.ax` | 33 ms | 32 ms | 17 MB | 21 MB |
| `check` | `dynarithdyn_tests.ax` | 1045 ms | 1043 ms | 677 MB | 677 MB |
| `test` | `dynarithdyn_tests.ax` | 11.64 s | 8.52 s | 1792 MB | 1781 MB |
| `interp-test` | `dynarithdyn_tests.ax` | 4.95 s | 2.66 s | 1010 MB | 1073 MB |

What is left in `interp-test` of the large unit is one garbage collection (about 0.74 s) and linear walks.
The processes of `ax test` still parse separately; ADR-0188 keeps them apart for memory. `type_loops` types
every loop again in each round (artex-cux6).
