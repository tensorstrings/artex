# The Artex Tour

Eleven small, runnable programs that teach the language as it exists today. Every chapter
compiles and runs in CI (`scripts/ax-test.sh` sweeps this directory): its `main` returns 0
on success, so a green build means every snippet on these pages still works. Stale docs
are how trust dies pre-1.0; this tour cannot rot silently.

## Install

One prerequisite: LLVM 17 or newer (the package `llvm`; on macOS see the [quick start](../../README.md#quick-start)). From the repo root:

```bash
scripts/rebuild-native.sh     # builds the self-hosted compiler `axc` from the checked-in seed
```

## The 60-second loop

```bash
scripts/ax check  file.ax     # typecheck + grade-check — names the error, with position
scripts/ax run    file.ax     # compile to a native exe and execute (exit code = main's i64)
scripts/ax test   file.ax     # run a *_tests.ax unit's test_* fns
scripts/ax fmt    file.ax     # zero-config formatter (--check to verify, not rewrite)
scripts/ax verify file.ax     # prove `where` refinements + the failure surface (chapter 07)
```

## Chapters

| Chapter | What it teaches |
|---|---|
| [01_hello.ax](01_hello.ax) | functions, named and default arguments, `let`, constants, blocks as expressions, statements, `main` and exit codes |
| [02_control.ax](02_control.ax) | `if`/`else if` as expressions, `match` with guards and or-patterns, prefix `!`, early `return` |
| [03_data.ax](03_data.ax) | enums, structs with named construction `P(x: 3, y: 4)`, changed copies `P(x: 0, ..p)`, lists and arrays, patterns |
| [04_strings.ax](04_strings.ax) | `${..}` interpolation (holes render any value), `s[i]` indexing, `s[a:b]` slices, escapes (incl. `\${`), the `std::str` vocabulary |
| [05_numbers.ax](05_numbers.ax) | `1_000_000`, `0xFF`, `1e-7`, floats and their arithmetic/compare, printing them and `fmt_fixed`, `itof`/`ftoi` |
| [06_effects.ax](06_effects.ax) | `effect`/`handler`/`with`/`resume`, `performs` rows, `try`/`handle`, checked `gr[n]` op ceilings, `strict effect` |
| [07_grades.ax](07_grades.ax) | `lin`/`aff`/`ghost`, counted `gr[n]`/`gr[a..b]`, `where` refinements, the `defect` grade |
| [08_modules/](08_modules/main.ax) | `use`, selector imports, `pub`, private-by-default, qualified paths, same-name coexistence |
| [09_loops.ax](09_loops.ax) | `var`/`:=` rebindable locals, `while`/`for`/ranges, `break`/`continue`, `for (a, b) in ..`, lists built by a loop |
| [10_collections.ax](10_collections.ax) | the standard library (`use std::list`/`dict`/`str`/`time`, ADR-0117), shipped as source in `lib/std/`; dict literals, the pipe |
| [11_options.ax](11_options.ax) | `Option`/`Result`, `if let`, `unwrap_or`/`map`/`and_then`, `?`, and the boundary with the effect ROW (ADR-0149) |

Read them in order — each leans on the previous. Chapter 08 is a two-file program
(`main.ax` + `shapes.ax`); run its `main.ax`.

## Going deeper

- **`docs/style-guide.md`** — naming, casing, and the canonical builtin vocabulary.
- **`CONTEXT.md`** — the language's locked glossary (Grade, Effect row, Cast, Boundary, …).
- **`ARCHITECTURE.md`** — how the self-hosted compiler itself is put together.
- **`compiler/examples/`** — the wider example corpus the tour distills.
