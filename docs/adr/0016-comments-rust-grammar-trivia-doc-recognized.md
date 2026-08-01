---
status: accepted
---

# Comments: Rust's grammar; all trivia for now, doc forms recognized

Artex adopts **Rust's comment grammar wholesale**: `//` line comments and `/* … */`
block comments (**nestable**, like Rust), plus the four doc forms — `///` (outer line),
`//!` (inner line), `/** … */` (outer block), `/*! … */` (inner block). For now **all
six are lexed as trivia** (discarded), but the doc forms are *recognized as a distinct
shape* so promoting them to load-bearing documentation later is a localized change, not
a re-lex.

## Context

The self-hosted interpreter (`examples/selfhost/artex.ax`) had no way to skip comments,
so the literal `.ax` files — which already use `//` (≈400 occurrences), `//!` module
headers, a `///`, and even a `/*` — could not be fed through it. That was the last
mechanical blocker between `artex.ax` and ingesting real Artex source. The question was
narrow ("how do comments work?") but it's a surface-language decision worth pinning, and
the answer should match the rest of Artex's deliberate Rust-leaning surface.

## Decision

- **Grammar = Rust's.** `//` to end-of-line; `/* */` nested to its matching close; the
  doc forms `///`/`//!` (line) and `/** */`/`/*! */` (block). Block comments **nest**
  (`/* a /* b */ c */` is one comment) — the host's own `.rs` lives by this and the `.ax`
  files should too.
- **All trivia, for now.** Comments — doc forms included — are discarded during lexing.
  Artex has no documentation subsystem (`ax doc`, attribute attachment) yet, so a doc
  comment that "worked" would be a fiction. We don't ship the fiction.
- **Doc forms recognized distinctly.** The lexers tell `///`/`//!`/`/**`/`/*!` apart from
  plain comments structurally, so the eventual upgrade — emit doc tokens, attach to the
  following (outer) or enclosing (inner) item, surface in `ax doc`/`fmt` — touches only
  the trivia handler, not the grammar. That follow-up is its own bead.
- **A bare `/` stays division.** Only `//` and `/*` start comments; a lone `/` is the
  division punct, in both lexers.
- **Kept in lock-step.** The host lexer (`compiler/src/lexer.rs`) and the self-hosted
  lexer (`examples/selfhost/lexer.ax`) implement the same grammar, so the fixpoint goal
  (self-hosted lexer behaves like the host) holds. The host already swallowed `//`-family
  comments; this adds nestable `/* */` to it and the whole grammar to `lexer.ax`.

## Consequences

- `artex.ax` (via `use lexer`) now runs comment-laced programs unchanged — proven
  end-to-end: a `main` peppered with line/block/nested/doc comments evaluates to the same
  value as the bare program.
- Doc comments carry no meaning today. Anyone writing `///` docs in `.ax` should know
  they're currently dropped; making them load-bearing is tracked separately.
- An unterminated block comment is a lex error in the host (`unterminated block
  comment`); the self-hosted scanner stops at EOF (no error surface there yet).
- The self-hosted `scan_line_comment` avoids `!=` (no such operator in Artex) by testing
  `== 10` and recursing in the else — a small reminder that the surface still lacks `!=`.
