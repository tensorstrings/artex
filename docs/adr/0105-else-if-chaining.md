<!-- fable-5 · 2026-07-29 · context: artex-y0yw (developer ergonomics epic) — the mandatory-else
     if grammar had produced 333 `else { if` staircases across the corpus. artex-y0yw.2. -->
---
status: accepted
---

# `else if` chaining: the parser accepts `else if` without braces

Every Artex `if` is an expression, so the `else` arm is mandatory — there is no statement-`if`
that can drop it. The original grammar (`parse_if`) also required the else arm to be a brace
block, so multi-way conditionals could only be written as nested `else { if … }` staircases:
each arm cost a level of indentation and one brace in the closing wall. The corpus had 333 of
them — `parse_cmp_op` alone ended in a five-brace wall, and dispatch tables like `vm_bin`
carried a `} } } } } } } } } } }` tail that no human could audit by eye.

## Decision

After consuming `else`, if the next token is `if`, the parser recurses directly into `parse_if`
instead of requiring a brace block (`parse_else` in `compiler/selfhost/parse.ax`):

- **Pure parse-level desugar.** `if a { x } else if b { y } else { z }` produces exactly the
  nested `AIf(a, x, AIf(b, y, z))` the staircase produced. No AST change, no typeck/grade/eval/
  emit change, no new node — downstream passes cannot tell the two spellings apart.
- **The final `else { … }` stays mandatory.** The chain must terminate in a braced else because
  the whole chain is still one expression; `else if` only elides the braces *between* arms.
  There is no dangling-else ambiguity to resolve — an `if` without `else` never parses.
- **The old spelling remains valid.** `else { if … }` is still an ordinary else-block whose
  content is an if-expression; nothing is deprecated at the grammar level
  (`elseif_tests.ax::test_braced_staircase_still_parses` pins this).

The rollout was fixpoint-disciplined: the parser edit itself was written in the old syntax and
blessed first (gen2 == gen3), then the corpus was rewritten under the new seed and re-blessed.

## Consequences

- **The corpus reads flat.** 418 staircase sites across `compiler/selfhost/` (incl. tests/,
  demos/) and `compiler/examples/` were mechanically converted; the closing-brace walls
  collapsed with them. 30 sites keep the braced form because the else-block carried more than
  the single if (a comment that the rewrite would orphan, before the `if` or after the chain) —
  the sole-content rule. `history/` snapshots were left untouched.
- **`elseif_tests.ax`** covers the chain shapes: 2-arm, multi-arm, chain-as-expression-value,
  nested chains, and the surviving braced staircase.
- A formatter (`ax fmt`, future work in the artex-y0yw epic) is the right home for
  *canonicalizing* the remaining mixed spellings; this ADR only makes the flat spelling legal
  and propagates it where the rewrite was semantics- and comment-preserving.
