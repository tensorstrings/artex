---
status: accepted
---

# Bare `<` / `>`, `&&` / `||`, `true` / `false`; effect row precedes `where`

> `-> T <Row>` is no longer read: effects are written `performs` (ADR-0294), and the old form is an error since 2026-12-30.

The surface gains the everyday operators self-hosting kept working around: bare `<` and
`>` comparisons, short-circuiting `&&` / `||`, and `true` / `false` literals. The
`<` / effect-row `<>` collision (ADR-0007) is resolved by **parsing the effect row
immediately after the return type, before any `where`-refinement** — so `<` after a type
is unambiguously a row and `<` after that is unambiguously a comparison.

## Context

ADR-0007 spent the angle brackets on the effect row (`<Cost, CastFail>`), so the lexer
emitted `<`/`>` but the parser only accepted `<=`/`>=`/`==`; there were no `&&`/`||` and
no boolean literals. Writing the self-hosted lexer/parser (`artex-5tf`, `artex-jpb`)
this bit hard: ranges nested `>=`/`<=`, conjunction nested `if`, and a boolean had to be
forged as `1 == 1`. With lexer + parser running in Artex, paying these down was the
highest-leverage next step (it cleans up *all* further `.ax`). The blocker was the real
grammar ambiguity the earlier handoffs flagged: in `where p <Row>`, does `p` end before
`<` (comparison) or does the row begin?

## Decision and rationale

- **Effect row before `where`.** Function signatures become `-> T <Row> where pred`
  (was `-> T where pred <Row>`). A row directly follows a *type* — never an expression —
  so its leading `<` is unambiguous; and because nothing after a `where`-predicate parses
  a row, the predicate may freely use bare `<` / `>`. This is a position swap, not a new
  sigil — it stays within ADR-0007's budget and reads as "effects are part of the
  signature; the refinement is a trailing proof obligation." Only `kernel.ax` used the old
  order and was updated.
- **Bare `<` / `>` are comparisons** (precedence with `<=`/`>=`/`==`), on integers and —
  lexically — on strings. Refinement predicates gain strict inequality for free: `0 < x`
  now translates to SMT (`z3` `Int::lt`/`gt`), widening the L1 decidable fragment.
- **`&&` / `||` short-circuit.** Lexed as `AmpAmp`/`PipePipe`; precedence `||` < `&&` <
  comparisons < arithmetic. The runtime evaluates the right operand only when needed —
  essential for the lexer/parser idiom `i < n && char_at(src, i) …`, where the guard must
  protect the access. In SMT they map to `Bool::and`/`or`.
- **`true` / `false` literals** (`Expr::Bool`) — recognized in `atom()` (no new
  keyword/token), typed `Bool`, evaluated to `Value::Bool`, and translated to SMT
  `Bool::from_bool`. They retire the `1 == 1` idiom.

## Consequences / open

- `&&`/`||` are the only multi-char operators introduced; single `&`/`|` remain
  unlexed (no bitwise ops yet — add when a use appears).
- The self-hosted lexer's character classes are now plain ranges
  (`o >= 48 && o <= 57`) and its scanners short-circuit array access; the token stream is
  unchanged (logic-equivalent), so the existing host tests still pin it.
- ADR-0013's note that the parser worked "with only `== <= >=`" is superseded here for the
  `<`/`>` part; the AST/`Parse`-enum decisions there stand.
- Logical connectives are not yet short-circuit-typed against non-`Bool` operands beyond a
  runtime/`typeck` Bool check; there is no `!` (negation) operator yet — `x == false`
  suffices for now.
- Strings compare lexicographically by Rust `String` ordering (byte/UTF-8 order); a
  collation-aware order is out of scope.
