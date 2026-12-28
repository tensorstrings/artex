# The Artex language reference

A reference for the language as it behaves today, one page per area. It complements the
[tour](../tour/README.md) (eleven runnable chapters that teach the language in order): read the
tour to learn, use these pages to look things up. Where documentation elsewhere and the
compiler disagree, these pages describe the compiler.

The pages reflect behaviour as of **2026-12-13** (`490c59b`).

## How to read

- Every code block labelled `Snippet:` is a complete program kept under
  [`snippets/`](snippets/). Each was checked with `scripts/ax check` and run with
  `scripts/ax run`, and the output quoted on the page is what it printed. Snippets named
  `*_err.ax` are expected to fail `ax check`; the page quotes the diagnostic. Snippets named
  `*_die.ax` pass `ax check` and are expected to stop at run time with a named error; the page
  quotes the message. A snippet named `*_bug.ax` documents a known compiler bug (there is none
  at the moment: `pitfalls_9` was one until ADR-0166).
- Run any of them from the repository root: `scripts/ax run docs/reference/snippets/types_1.ax`.
  A run leaves build products (`.ll` files and an executable) next to the source.
- Plain `print` output is shown without quotes. A Bool prints as `true` or `false`, in every
  position (ADR-0172).
- Each page ends with a **Not yet available** list: things you might expect that do not work
  today. Where a page ends with a "Design notes" line, it points at the decision records that
  explain why, in `docs/adr/`.
- A few terms have exact meanings: **effect row** (the operations a function may perform),
  **operation** and **handler**, **resumption** (what `resume` continues), **grade** (a
  usage or multiplicity annotation), **Failure** (a recoverable error expressed as an operation
  that never resumes) versus **Panic** (an unrecoverable stop), **Dyn** (the dynamic type), and
  **Cast** (the run-time check where a `Dyn` value meets a declared type, see [types](types.md)).

## Pages

| Page | Contents |
|---|---|
| [lexical.md](lexical.md) | comments, literals, escapes, interpolation, identifiers, operators, newline-separated statements |
| [types.md](types.md) | `i64` (63-bit, overflow and division by zero die), `f64`/`f32`, `Bool`, `Str` as bytes, `Dyn`, lists, dicts, tuples, generics, what annotations enforce |
| [bindings.md](bindings.md) | `let`, `var`, `:=`, shadowing, blocks |
| [functions.md](functions.md) | `fn`, no `return`, tail recursion, function references vs closures, the `->` pipe |
| [macros.md](macros.md) | `macro`: code with holes, names that never mix, `ax expand` |
| [control.md](control.md) | `if`, `match` and exhaustiveness, `while`, `for`, `break`, `continue`, ending the program |
| [data.md](data.md) | structs, enums, patterns, field access, what cannot be updated |
| [effects.md](effects.md) | `effect`, `handler`, `with`, `resume`, `performs`, row polymorphism, `try ... handle`, multiplicity, `strict`, capabilities |
| [grades.md](grades.md) | `lin`, `aff`, `ghost`, `gr[n]`, `defect`, and where a graded value may not go |
| [verification.md](verification.md) | `where` refinements, loop invariants, `ax verify` verdicts (PROVED / REFUTED / UNDECIDED) and exit status, what it does and does not prove |
| [modules.md](modules.md) | `use`, `artex.pkg`, `pub`, flat versus module dialect |
| [stdlib.md](stdlib.md) | builtins and one table per `lib/std` module |
| [tooling.md](tooling.md) | every `scripts/ax` verb, environment variables, diagnostic codes |
| [pitfalls.md](pitfalls.md) | sharp edges, known holes and tier differences, and lists of what changed on 2026-12-12 and 2026-12-13 |

## A first program

```
fn main() -> i64 {
    print("hello")
    0
}
```

`main` returns an `i64` that becomes the exit status. Save it as `hello.ax` and run
`scripts/ax run hello.ax`.

## Stubs and gaps

Nothing is left as an unwritten stub. Known gaps in coverage:

- The numeric and systems library modules (`std::vec`, `mat`, `t3`, `ad`, `quantum`, `trace`,
  `net`, `wire`, `proc`) are listed by function name in [stdlib.md](stdlib.md) but were not
  exercised with snippets.
- The `ax lsp` server and `ax repl` were not documented beyond one line each.
- Generic functions with structure/instance overloading of `==` (`structure`/`instance`) are
  described in the style guide but not covered here.
- Schema casts (`x as T via s`), `Schema`, and capability-sealing modes are language ideas that are largely
  unimplemented; see "Not yet available" on each page.
