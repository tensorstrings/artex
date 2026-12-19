# Task 2: a parser for a tiny expression language

**Task.** Parse and evaluate integer expressions with `+ - * /`, unary minus and parentheses,
with the usual precedence. Report a parse error with its byte position, and division by zero as
a separate error. Use effects for both errors, not sentinel values. Keep it native.

**Files.** `calc.ax` (`ParseError`, effects `ParseFail` and `EvalFail`, the `Expr` enum, a
recursive-descent parser, `eval`, and `run` which renders a value or an error), `main.ax`,
`calc_tests.ax`, `artex.pkg`.

**Commands and expected output** (on a copy outside the repository):

```
$ scripts/ax check calc.ax            # also main.ax, calc_tests.ax: ok
$ scripts/ax check --native main.ax
ok: .../main.ax compiles natively
$ scripts/ax run main.ax              # axc interp-run main.ax prints the same
1 + 2 * 3 => 7
(1 + 2) * 3 => 9
-(4 - 10) / 3 => 2
2 * (3 +  => error at 9: expected a number, `(` or `-`, found the end
7 / (2 - 2) => error: division by zero
8 $ 2 => error at 2: unexpected `$` after the expression
  42   => 42
$ scripts/ax test calc_tests.ax       # axc interp-test: identical
  PASS test_errors
  PASS test_precedence
  PASS test_unary_and_division
  3 passed, 0 failed
$ scripts/ax fmt --check calc.ax main.ax calc_tests.ax   # exit 0
```

**Shapes worth copying.**

- A helper `fn fail_at(pos: i64, msg: Str) -> Never performs parse_fail` that wraps the operation.
- A parser function returning a small struct (`Parsed(e: .., pos: ..)`) for "value and where it
  ended".
- Two effects handled by nested `try`: the inner one for evaluation errors, the outer one for
  parse errors.

**What the pack was missing.** Nothing; it went through on the first build.
