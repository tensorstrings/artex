<!-- claude-opus-5.5 · 2026-12-13 · context: four front-end/runner bugs fixed in one lane (the
     interpreter test runner's false passes, a trailing `let` crashing a loop body, a line-start
     `[` indexing the line before, `get(fs, 0)(10)` not calling). Two of the fixes are grammar
     decisions; this ADR records them. Proposed until the owner signs it. -->

# ADR-0165: Line-Start Brackets and Postfix Calls

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
- Date: 2026-12-13
- Refines: ADR-0109 (blocks as expressions, expression statements), ADR-0116 (loops as
  statements), ADR-0128 (the `e[i]` surface), ADR-0152 (the two tiers agree)

## Context

Statements are separated by newlines, but the lexer dropped all whitespace and the parser
decided by token adjacency alone. So `let a = f()` followed by a line `[1, 2]` parsed as
`f()[1, 2]`, and `g` followed by a line `(8)` as the call `g(8)`. Call syntax applied only to a
name (`f(x)`): after any other expression the `(` fell out of the postfix chain, and inside an
argument list (which skipped a comma only if present) `print(get(fs, 0)(10))` became
`print(get(fs, 0), 10)` — `<closure>` on the interpreter, nothing natively. The documented
snippet `print(make_adder(2)(40))` printed nothing, and its recorded output omitted the line.

## Decision

1. **A `[` or `(` that opens a line, right after a token that can end an expression, starts a
   new expression.** The lexer records it as a zero-width `nl:` token before the bracket (same
   position, so `lex_pos` stays parallel). The parser's postfix tail stops at it; every
   expression and pattern start skips it (`parse_factor`, `parse_pat_primary`). Binary
   operators keep continuing across lines (`5` newline `- 1` is `4`): only brackets are marked.
2. **Call syntax applies to any expression**: a call result, an index, a parenthesised
   expression. `e(args)` desugars to `let $cf$<tok> = e` and a call of that local — the shape
   every tier already runs — so no AST node is added. `r.f(x)` stays method syntax; the
   no-method error names `(r.f)(x)` when `f` is a field.
3. **One same-line case uses the same marker**: a `(` after a space or tab that follows a `)`.
   The corpus uses two spaces as a same-line statement separator (`let o = ord(c)  (o >= 65 ..)`
   in three compiler sites); those keep their meaning, and a postfix call is written touching
   (`f(x)(y)`). A name followed by `(` is a call with or without a space, as before. A `(`
   after `]`, `}` or a literal is not marked, because type syntax has `gr[1] () -> i64`.
4. **An argument must be followed by `,` or `)`** (named calls and the general argument list).
   `f(a b)` read as `f(a, b)`; it is now a positioned parse error, which is also what a spaced
   non-calling `(` inside an argument list hits.
5. **Calling a local whose static type is a plain value** (`Int`, `Str`, `Bool`, `f64`, a list,
   dict, tuple, array or struct) is a check error. It used to type at the gradual pole and
   segfault natively.

The formatter never joins or splits lines, and its corpus guarantee `lex(x) == lex(fmt(x))` now
compares the markers too, so a reformat cannot move code between the two readings.

## Consequences

- A scan of every tracked `.ax` file found no line-start `[`/`(` after an expression-ending
  token, so no existing file changed meaning; the three spaced `) (` sites keep theirs.
- `ax fmt --check` reports the same files before and after.
- Not decided here: a newline-led `(` after `]` inside a multi-line type would be marked; no
  such type exists in the corpus.

## Flagged at acceptance (2026-12-19)

The rule that `f(x)(y)` is a call while `f(x) (y)` (with a space) is two expressions makes
meaning depend on a space. It exists because the compiler's own source uses two spaces as a
statement separator in three places. It is accepted as the current behaviour, not as settled
design: revisit when statement separation is next touched.
