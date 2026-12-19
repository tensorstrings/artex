# Skill-pack test tasks

Five tasks of increasing difficulty, each solved using only the files in `docs/skills/` (not the
reference manual), then built and run on both tiers, and verified where relevant. They test the
instruction packs: every place a pack was missing or wrong while solving them was fixed in the
pack (listed per task). Solved and run on 2026-12-19 against commit `e65c34a`.

| Task | Skills exercised | Pack corrections it forced |
|---|---|---|
| [01 word frequency](01-word-frequency/TASK.md) | language (typed collections, `std::str`, `sort_by`, modules, tests), toolchain | 2: `ax run` does not pass program arguments; string ordering with `<` was not stated |
| [02 expression parser](02-expression-parser/TASK.md) | language (enums, structs, effects for errors, nested `try`), toolchain | 0 |
| [03 odd squares](03-odd-squares/TASK.md) | proofs (`spec fn`, inductive `lemma`, contracts, `decreases`, `assert`) | 2: a loop invariant needing a product step is refused, use a recursive helper; `i == n` does not give `i * i == n * n` without a bridging `assert` |
| [04 level crossing](04-level-crossing/TASK.md) | machines (`std::mc`, invariant, broken variant, deadlock, eventually) | 0 |
| [05 fix from diagnostics](05-fix-from-diagnostics/TASK.md) | language (`errors.md`) | 1: only the first error is shown, syntax errors first; fixing `+=` also needs `var` |

Two more corrections were found before the tasks, while running the packs' own examples: a block
whose last line is `-1` continues the previous line (`print(m) - 1`), and an example function
named `clamp` collides with a builtin. Seven corrections in all from this lane's own solving.

Then a fresh agent that had never seen Artex, given only `docs/skills/` (not these examples and
not the reference manual), solved two new tasks: a score-totalling program with an effect for
parse errors and tests (passed the checklist on both tiers after one rename), and a proof of
`triangle(n) == n * (n + 1) / 2` (PROVED natively on the first try). Its report forced ten more
corrections, all applied: `AX0031` covers runtime exports beyond the builtins (`render`); the
harmless clang warning on every build; `pub struct`/`pub effect` and importing the effect name for
`handle`; the plain recursive definition with `decreases` as the first thing to try for a
recursive proof; the `AX0022` message dropping parentheses (a compiler bug, now in `limits.md`);
`interp-run` passes program arguments; the behaviour of `lines`, `parse_int`, `split` and
`sort_by`; the checklist for programs that take arguments and for multi-file programs; `print`
adds the newline; an empty typed list in a handler arm. Seventeen corrections in total.

## Re-running

Copy a task directory outside the repository (build products land next to the source), then from
the repository root, under the caps the `artex-toolchain` skill gives:

```
cp -r docs/skills/examples/01-word-frequency "$TMPDIR/ex01"
bash -c 'ulimit -v 6000000; timeout 120 scripts/ax run "$TMPDIR/ex01/main.ax"'
bash -c 'ulimit -v 6000000; timeout 120 env AX_STD_DIR=lib/std compiler/target/native/axc interp-run "$TMPDIR/ex01/main.ax"'
```

Each `TASK.md` lists its commands and the exact expected output.
