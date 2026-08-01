<!-- fable-5 · 2026-07-29 · context: artex-y0yw.3 (developer ergonomics epic) — ADR-0014 left
     negation open ("x == false suffices for now"); the corpus had accreted ~44 hand-rolled
     `if b { false } else { true }` sites plus a not_b helper. This claims the sacred `!`. -->
---
status: accepted
---

# Prefix `!` is boolean negation

ADR-0007's sigil budget kept `!` "sacred" for boolean **not**, but never spent it: the lexer
admitted the byte only as half of `!=` (`scan_punct_err` rejected a lone `!`), and ADR-0014
explicitly deferred the operator — "there is no `!` (negation) operator yet — `x == false`
suffices for now." "For now" ran long enough to accrete idiom debt: ~44 hand-rolled
`if b { false } else { true }` negations across the corpus, a `not_b(x)` helper in
`unified.ax`, and `== false` guards — three spellings for one concept. This ADR amends
ADR-0014 by closing its open question: prefix `!` is claimed for boolean negation.

## Decision

**`!e` is prefix boolean negation**, parsed in `parse_factor` (`compiler/selfhost/parse.ax`)
next to unary minus:

- **Pure parse-level desugar.** `!e` produces `AIf(e, false, true)` — the exact AST the
  hand-rolled `if e { false } else { true }` idiom produced. No new AE node, no
  typeck/grade/eval/emit change — downstream passes cannot tell the two spellings apart. In
  particular the AIf wrap preserves the builtin-i64-in-Bool-position i1 coercion (the
  load-bearing `if <builtin call> { … }` behavior), so `!has(m, k)` works on the i64-returning
  builtins exactly as the written-out wrap did.
- **Precedence: above binary, below postfix.** The operand is `parse_postfix`, so `!` takes
  the following factor *plus its postfix chain*: `!has(m, k)` and `!x.f` negate the whole
  chain, while `!x == y` parses as `(!x) == y` and `!x && y` as `(!x) && y`. `!!x` nests by
  the same recursion.
- **`!=` is unchanged.** The two-token glue in `parse_cmp_op` sees `!` `=` adjacency at
  operator position (mirroring `<=`/`==`), and `parse_factor` carries a `punct:=` adjacency
  guard, so `a != b` lexes and parses exactly as before.
- **The lexer gate admits a lone `!`.** `scan_punct_err` (`lexer.ax`) previously required the
  `!` `=` pair; now any `!` is legal and the parser decides `!=` vs prefix by adjacency. `&`
  remains pair-only (`&&`).

The rollout was fixpoint-disciplined (the ADR-0105 pattern): the grammar edit was written
without using `!`, blessed first (gen2 == gen3), then the corpus was rewritten under the new
seed and re-blessed.

## Consequences

- **The idioms are retired corpus-wide.** `if b { false } else { true }` → `!b` (44 sites
  across 12 test units, plus `verify.ax::is_failop` and `demos/mc.ax`'s mutual-exclusion
  property); `x == false` → `!x` (the two `has()` guards in `llvm.ax`); `unified.ax::not_b`
  deleted, its 4 call sites now use `!`. The load-bearing
  `if <builtin i64> { true } else { false }` coercion wraps are *not* negations and stay
  as-is. `history/` snapshots untouched.
- **`negation_tests.ax`** pins the surface: literals, comparisons, double negation, calls,
  postfix-chain binding, `&&`/`||`/`==` precedence, `!=` regression, and equivalence with the
  two old spellings (kept there on purpose as the regression guard).
- **`performs <=` stands.** Prefix `!` removes the lexer obstacle that forced ADR-0093 off
  its first-choice `performs!` — but ADR-0110 already weighed this and kept `performs <=` as
  the canonical strict-row spelling (its "accepted wart" clause names this exact ADR). Cited
  here for the record; deliberately not reopened.
- ADR-0007's other reserved half, `~` (bitwise not), remains unspent.

Cross-references: ADR-0007 (sigil budget: `!` kept sacred), ADR-0014 (amended — the open
negation question closes), ADR-0093/0110 (`performs <=` stays), ADR-0105 (the
fixpoint-disciplined grammar-rollout pattern), `artex-y0yw.3`.
