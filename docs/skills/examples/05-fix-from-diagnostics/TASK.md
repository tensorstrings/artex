# Task 5: fix a broken program from its diagnostics

**Task.** `broken.ax` is an inventory report written in a Rust/Python style. Make it compile and
run correctly, using only the diagnostics and `docs/skills/artex-language/errors.md`, changing as
little as possible.

**The rounds.** `ax check` shows one error at a time. Each round below is the first line of the
diagnostic, then the fix applied.

| # | Diagnostic | Fix |
|---|---|---|
| 1 | `error[AX0001]: unexpected character ';'` (line 28) | delete the `;` |
| 2 | `error[AX0002]: expected expression, got '='` at `sum += value(it)` | `var sum := 0` and `sum := sum + value(it)` |
| 3 | `error[AX0002]: expected \`,\` or \`)\` after this argument ...` at `\|it\| it.qty < 5` | `fn(it) => it.qty < 5` (and the same for `map`) |
| 4 | `error[AX0002]: expected expression, got ':'` at `Item { name: "bolt", ... }` | `Item(name: "bolt", qty: 120, price: 2)` |
| 5 | `error[AX0000]: \`if\` used as a value needs an \`else\` branch ...` | add `else { "low" }` |
| 6 | `error[AX0005]: type error in \`main\`: Str + Int` | `"total value: ${total(items)}"` |
| 7 | `error[AX0003]: type error in \`value\`: unbound variable \`return\`` | drop `return`: the last expression is the result |

The `return` on line 11 was reported last although it comes first in the file: syntax errors
(AX0000-AX0002) are reported before type errors.

**Result** (`fixed.ax`, on a copy outside the repository):

```
$ scripts/ax check fixed.ax
ok
$ scripts/ax fmt --check fixed.ax     # exit 0
$ scripts/ax run fixed.ax             # axc interp-run: the same
total value: 360
reorder gear
reorder belt
low
```

**What the pack was missing** (fixed in `errors.md`): it did not say that only the first error is
shown and syntax errors come first, and the `+=` row did not say that the declaration must become
`var` as well.
