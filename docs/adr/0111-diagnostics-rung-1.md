<!-- fable-5 · 2026-07-29 · context: artex-y0yw.8 (developer ergonomics epic) — until this ADR
     no diagnostic anywhere carried a file, line, column, span, or excerpt; every error was a
     bare one-liner (`ax: parse error: expected expression, got '}'`). This is rung 1 of the
     diagnostics ladder: positions + rustc anatomy for lex/parse errors. -->
---
status: accepted
---

# Diagnostics rung 1: file:line:col, excerpt and caret for lex/parse errors

The self-hosted front end rejected bad input with prose only — no file path, no line, no
column, no source excerpt. Fine for a compiler compiling itself; hostile to anyone else. The
prior art is settled: rustc's anatomy (headline, `--> file:line:col`, gutter, excerpt, caret)
and Elm's insistence that an error is a *pointer into the source*, not a sentence about it.
Two constraints shaped the mechanism:

- **Tokens are strings.** The lexer emits `"kind:lexeme"` strings and the whole parser
  pattern-matches on them (`get(toks, i) == "id:let"`). Making tokens carry positions would
  rewrite every match site — maximally invasive, for no user-visible gain.
- **Errors surface far from where they are detected.** The parser has no error channel; its
  `@perr:` call sentinel (artex-v68u) rides the AST and surfaces during the unbound-fn scan.
  And the gates run over the *assembled unit* — every module concatenated — so a raw byte
  offset does not name a file.

## Decision

**Positions ride beside the tokens, indices ride inside the errors, and the driver renders.**

- **A parallel positions list** (`lexer.ax::lex_pos`): same index as `lex(src)`'s token list,
  each entry the token's start byte offset. The token representation is untouched; the
  position threading lives in the one shared `lex_at` walk, and only the diagnostic path pays
  for the second scan.
- **Positioned errors are `"@pos:<tokidx>:<headline>"`.** `lex_err`, `parse_err`, and
  `parse_tail_err` return this form ("" still means clean); the `@perr:` sentinel becomes
  `@perr:<tokidx>:<msg>` and `ub_diff` surfaces it as `@pos:`. Two precision upgrades came
  with the index plumbing:
  - `parse_err`'s bracket scan keeps a parallel *index stack* (8-digit zero-padded entries on
    a string — a string is the only stack we have), so `unclosed delimiter` points at the
    unmatched **opener**, rustc-style, not end-of-file.
  - A new gate, `verify.ax::parse_sentinel_err`, surfaces `@perr:` sentinels *before* the
    coarse stranded-token gate (`parse_tail_err`). A partial parse strands its leftover
    tokens far downstream — even in the next module of the concatenated unit — and the old
    ordering blamed the stranded token instead of the fault. Gate order is now
    lex → brackets → sentinel → tail → resolve → type/grade.
- **The driver renders** (`llvm.ax`, the `dg_*` family): token index → byte offset
  (`lex_pos`) → module + local offset (the assembled unit is `dep_modules_of`'s pairs, each
  module contributing `src + "\n"` — byte-identical to the `dep_sources` layout by
  construction) → line, column, excerpt, caret:

  ```
  error: expected expression, got '}'
   --> /tmp/axmod/broken.ax:3:1
    |
  3 | }
    | ^
  ```

  Headlines are lowercase with no trailing period (rustc's rule, docs/style-guide.md
  vocabulary). **`error: ` replaces the `ax: ` prefix** on every diagnostic; advisory tier
  lines (`effect shape not AOT-native yet …`) become `note: `. The caret pad is
  source-derived — each pre-caret tab is copied into the pad, so tabbed excerpts stay
  aligned (columns are 1-based bytes; multibyte UTF-8 before the caret will over-count,
  accepted at this rung).
- **Resolution/visibility/duplicate errors name their file**: the driver resolves the
  `in \`module\`` qualifier against the unit root and appends ` --> <path>` (file only —
  their line/col is not cheaply derivable yet). Messages that qualify by *fn* name
  (type/grade/unbound) are left verbatim behind `error: `.
- **Interpolation holes position at the literal.** A `${..}` hole's expression is a re-lex of
  raw text with no offsets of its own, so its `@perr:` carries the *outer* `istr:` token's
  index — the caret lands on the string literal's opening quote, not the hole.

The rollout was fixpoint-disciplined: one phase (no new surface syntax), seed re-blessed,
`rebuild-native.sh` byte-for-byte and `ax-test.sh` green; `tests/diag_tests.ax` pins the
exact anatomy, the gate indices, the tab pad, and an end-to-end `file:line:col`.

## Consequences

- Lex and parse errors are now pointers into the source, across module boundaries — the
  first diagnostic in the language's history to name a file.
- The `@pos:`/`@perr:<idx>:` forms are internal protocol between gates and driver; anything
  matching the old bare messages (there was exactly one grep-visible consumer, the tests)
  must match headlines, not prefixes.
- **Rung 2 is AST spans for type/grade errors + did-you-mean** (bead artex-y0yw.9): the AST
  carries no positions, so typeck/grade messages remain positionless prose — that rung needs
  span-carrying nodes (or a node→token-index side table), and can then also upgrade the
  resolve messages from file-only to file:line:col. *(Realized: ADR-0113 — atom-variant
  spans + `@mpos:` module-local positions + did-you-mean.)*
- Future rungs, noted not designed: stable error codes (`E0xxx`-style) and a `--json`
  diagnostic stream for editors/LSP.
