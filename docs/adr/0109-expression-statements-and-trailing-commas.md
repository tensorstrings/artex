<!-- fable-5 · 2026-07-29 · context: artex-y0yw.6 (developer ergonomics epic) — blocks were
     let* + mandatory tail, so every side-effecting call needed a `let u = insert(...)` dummy
     binding; the corpus had accreted ~840 of them. This makes sequencing first-class. -->
---
status: accepted
---

# Expression statements and trailing commas

A block was `'{' (let-stmt)* tail '}'` — nothing but `let` could precede the tail, so pure
sequencing (`insert`, `push`, `print`, …) forced a dummy binding: `let u = insert(m, k, v)`.
The idiom metastasized — ~840 ignored binders across the corpus (73 over `insert` alone, 392
over `push`) — and every one was a lie: a name that exists to be ignored. Separately,
comma-separated lists mostly *already* tolerated a trailing comma (an accident of the
`skip_comma` + closer-check loop idiom), but nothing blessed or pinned that. Two independent
grammar decisions, both parser-only.

## Decision

**1. A non-tail expression in a block is an expression statement.** `parse_stmts`
(`compiler/selfhost/parse.ax`): after parsing a non-`let` expression, if the next token is
*not* the block's `}`, the expression desugars to the exact ALet chain `let` builds, under
the binder **`$stmt$<tokidx>`** — the `$mac$` hygiene trick: `$` is not a legal surface byte
(it is not in `is_known_punct`, so `lex_err` rejects it outside strings), which makes the
binder unspellable and collision-proof, and the start-token index makes it unique per unit.

- **No new AE node.** typeck/grade/eval/emit and all three execution tiers see only the
  ALet they always saw. A discarded value is *bound-and-unused*, so grade semantics come out
  right for free: dropping a `lin` value in statement position trips the linear checker's
  unused-binder rule, exactly as the hand-written dummy did.
- **Blocks stay expressions: the tail is still required.** An empty block (or a `let` with
  no tail) is the same positioned `expected expression, got '}'` (ADR-0111) it always was.
- The `j < n` guard keeps malformed input terminating (the `@perr:` sentinel of artex-v68u
  advances unconditionally; without the guard an unclosed block would recurse past EOF).
- **Known gluing wart, unchanged from expression grammar:** a statement followed by a line
  starting with `[`, `(`, `.`, or a binary operator parses as one continued expression
  (postfix/operator munch), not two statements. The corpus conversion verified no such
  adjacency exists; a formatter/lint can warn later.

**2. Trailing commas are legal wherever a comma list meets its closing delimiter:** call
and ctor arguments, fn params, array literals, match arms, ctor-pattern subpatterns, enum
variant/payload decls, struct field decls, effect op decls, handler clause binders, and
`use m::{a, b,}` selectors. The survey found every one of these positions *already*
accepted the comma — the `skip_comma` + closer-check idiom is trailing-comma tolerant by
construction — so the decision is to **bless and pin** the behavior (`stmt_tests.ax`), with
one real fix: `op_commas` no longer counts a comma directly before `)`, which would have
inflated the `"@oa:"` arity metadata the try-clause lowering trusts.

The rollout was fixpoint-disciplined (the ADR-0105 pattern): the grammar edit first, using
no new forms, blessed (gen2 == gen3); then the corpus rewritten under the new seed and
re-blessed.

## Consequences

- **The dummy bindings are retired corpus-wide**: 841 `let <ignored> = call(...)` sites
  across 33 files became bare expression statements, applied by a mechanical survey that
  proved each binder unused (word-boundary scan to end of function), required the call to
  close on its own line, and rejected any conversion whose next token could glue (zero such
  sites existed). Same-name shadow chains converged over five survey/apply passes.
  `history/` untouched; 6 multiline RHS sites conservatively kept their `let`.
- **Corpus-wide trailing commas are deliberately NOT added** — grammar acceptance only;
  house style stays the formatter's future call.
- **`stmt_tests.ax`** pins both surfaces: statement discards value, statement sequences,
  let/statement interleaving, `if` in statement position, statements in nested block
  expressions, tail-still-required (both positioned diagnostics), and a trailing comma in
  every list position above — including this unit's own `use lexer::{is_digit,}`.
- `axc test`, `ax check` of all 25 examples, and the full 31-unit suite stay green; the
  pre-existing `ax check` resolution failures on demo/test entry files (selector-import
  strictness) are unchanged by this ADR.

Cross-references: ADR-0105 (fixpoint-disciplined rollout), ADR-0106 (the `$mac$`-style
unspellable-name precedent lives in parse.ax's hygiene), ADR-0111 (positioned diagnostics
the tail-required rule keeps), ADR-0093/0110 (`performs <=` op lists ride `strict_ops`,
comma-skipping and so already tolerant), `artex-y0yw.6`.
