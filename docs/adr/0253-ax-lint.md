# ADR-0253: `ax lint`

- Status: Accepted (2026-12-29)
- Date: 2026-12-28
- Tags: tooling, diagnostics, agents, static analysis, ADR-0111, ADR-0123, ADR-0206, ADR-0244
- Beads: artex-dzto
- Research: [linters and agent mistakes](../research/linters-2026-12-28.md), [static analysis](../research/static-analysis-2026-12-28.md)

## Context

The compiler checks types, effect rows, usage grades and contracts. It says nothing about code that is legal and wrong or careless: a result
thrown away, an error replaced by a fixed value, a test that asserts nothing. Coding agents make these mistakes often, and they also clear a warning
while they keep the bug. The search for rules found real cases here: seven test checks whose failure was printed and not counted, and a
formatter that did not notice a failed write.

## Decision

### The engine

A module `lint.ax` in `axc`, written in Artex, that reads the parse the check has already made (ADR-0206). The command is `ax lint`, apart from
`ax check`. The language server shows its findings too. The parser keeps the tree as it was written, before `var`, loops and `return` are rewritten: rules
need it, and a prototype showed no measurable cost.

*Rejected:* a separate program over a dumped tree (a second format to keep stable, and no types); rules over tokens only (they cannot judge meaning,
nor make safe fixes).

### Rules

A rule is on by default only when nearly all of its findings are right. When it is not sure, it is silent: "not proved" belongs to `ax verify`.

| First version | Level |
|---|---|
| `dropped-check`: the result of a test check is thrown away | error |
| `test-asserts-nothing` | error |
| `stub`: a placeholder left in place | error |
| `leading-minus`: a line that begins with `-` continues the one before | error |
| `bad-suppression`: no rule, no reason, or nothing to suppress | error |
| `ignored-outcome`: a `Result` or the status of a write or a command is ignored | error for `Result`, else warning |
| `silent-parse`: `str_to_int` on unchecked text, which gives 0 for `junk` | warning |
| `unread`: a name, a parameter or a stored value that nothing reads | warning |
| `unused-import`, `unreachable`, `repeated-condition` | warning |
| `raw-memory` outside the modules that are listed for it | warning |

Then `weakened`: with `--since REV`, a test, contract, type or effect row that asks for less than before. Then `swallowed-failure`, `known-dyn`, and the
deeper analyses: conditions that are already decided (with the solver of `ax verify`), effects that are declared and not performed, loops that cannot
end, indices out of range, use after `free`, input that reaches a shell.

Not linted: layout (`ax fmt`), what `ax check` refuses, and comments, where most findings were useful comments.

### Output

- Errors make the exit status 1. Warnings do not, except with `--deny-warnings`, which the gate and CI use. `weakened` never does, not even then:
  it cannot know whether a test was removed for a good reason, so it only asks a person to look.
- At most 20 findings, 3 for each rule and file, then a count. `--json` gives all.
- Each finding has its place, the rule, what is wrong, and the ways out. "Suppress it" is never offered as one.
- `--since REV` reports only on functions that changed.

### Suppression

`// ax:allow rule: reason`, for the next line. One rule each. Without a reason it is an error, and so is one that suppresses nothing. There is no way to
turn off everything in a file. `let _ = f()` discards a plain value, but not a `Result` or the status of a write.

### Fixes

`ax lint --fix` applies only fixes that keep the meaning, checks the result, and writes the file only if it passes.

### Our own source

The compiler has about 2,300 cases of `let u = push(..)`. `unread` is off there until `--fix` can change them in one step. Findings that exist today are
stored as a count for each file and rule; only new ones fail.

### Rules by projects

Later, as patterns in the project's own directory. Never from packages.

### Budget

At most 25 % more time and memory than `ax check`, and 100 KB in the compiler; a test holds it. The prototype with ten rules took 16 % and 20 %, and 39 KB.

## Stages

1. The kept tree, positions, `ax lint`, suppression, JSON, the editor, and the rules of the first version.
2. `--since REV`, `weakened`, decided conditions, unperformed effects, loops that cannot end; the gate and CI use it.
3. `--fix`.
4. Rules that need types, and the deeper analyses.
5. Patterns by projects.

## Stage 1 as built (2026-12-29)

- `dropped-check` also reports a check bound to `_` or to a name that nothing reads: the count is lost all the same.
- `ignored-outcome` knows a `Result` by the declared result type of the function that is called. In test files it reports only a `Result`; a clean-up
  (`rm`, `rmdir`, `kill`) and a file that is read back afterwards count as looked at.
- `silent-parse` reports text from outside (`argv`, `getenv`, input) and parameters that are text, unless the function tests the text. For text the
  program made itself it was mostly wrong.
- `raw-memory` gives one finding for each function. The modules are listed by `raw-memory = a.ax, b.ax` in `artex.pkg`.
- The stored counts are `lint.baseline` beside `artex.pkg`: `<count> <rule> <file>`, and `off <rule>`. Every project can have one. `scripts/lint-own.sh`
  lints our own source and, with `--update`, writes the counts.
- A unit with a notation has other token positions in its tree, so only the rules on tokens and comments run there. Code a macro made, methods of
  instances, and names bound by a pattern or a lambda are not judged by `unread`.

## Settled by the user (2026-12-29)

1. Only errors fail by hand; the gate and CI deny warnings too.
2. Every suppression needs a reason, and one that suppresses nothing is an error.
3. In the compiler's own source only new findings fail.
4. `weakened` is a warning for a person, and does not fail CI either.
