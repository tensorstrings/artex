<!-- fable-5 · 2026-07-29 · context: artex-y0yw.4 (developer ergonomics epic) — the proving
     stack filled the corpus with unreadable magic numbers (the BabyBear prime 2013265921, LCG
     moduli, power-of-two windows). This buys `1_000_000` and `0xFF` for one lexer function. -->
---
status: accepted
---

# Numeric literal ergonomics: underscore separators and hex literals

Artex integer literals were bare digit runs. The proving stack made that hurt: the BabyBear
prime `2013265921`, Fermat exponents, LCG moduli `2147483647`, and power-of-two windows like
`1099511627776` (2^40) are unreadable and un-checkable at a glance, and there was no way to
write a bitmask in its natural base. Both fixes are pure lexer ergonomics — no new value
kinds, no downstream surface.

## Decision

**Underscore separators** (`1_000_000`) and **hex integer literals** (`0xFF`,
`0x_dead_beef`), implemented entirely in `compiler/selfhost/lexer.ax`:

- **One separator rule, deliberately simple:** inside a numeric run, `_` is consumed iff the
  *very next* character is a digit of the literal's base — separators sit **between digits
  only**. No leading/trailing/doubled `_`, none adjacent to `.`; the prefix form `0x_FF`
  falls out of the same rule (the `_` there is followed by a hex digit). **Floats keep the
  rule in both parts** (`1_000.5`, `10.2_5`) — the same scanner runs the fractional run, so
  it was free.
- **Separators are stripped and hex is converted before the token exists.** The lexer's
  token model is `"int:<lexeme>"` / `"float:<lexeme>"` strings whose lexeme flows verbatim
  into eval/emit (and `fval` for floats), so `lex_number` normalizes: `strip_seps` drops the
  `_` bytes; `hex_val` folds the hex run to an i64 and re-emits it in decimal via
  `int_to_str`. Downstream (parse/typeck/eval/emit) sees exactly the tokens it always saw —
  `0x78000001` and `2_013_265_921` are byte-identical after the lexer.
- **Hex spelling:** lowercase `0x` prefix only; digits accept both cases (`0xDeadBeef`). A
  bare `0x` with no hex digit keeps the old reading (`0` then an identifier) — no existing
  program changes meaning.
- **A dangling `_` after a numeric run is a lex error**, not a silent split. `lex_num_tail`
  emits the orphan as `punct:_`; 95 is outside `is_known_punct`, so the existing ADR-0111
  gate (`scan_punct_err`/`lex_err`) reports a positioned `unexpected character '_'` for
  `1000_`, `1__0`, and `1_.5` on the compile path. (Identifiers are untouched — a leading
  `_` still lexes as `id:`; only the digit-then-`_` adjacency is claimed.)

The rollout was fixpoint-disciplined (the ADR-0105 pattern): the lexer edit used no new
forms, was blessed first (gen2 == gen3), then the corpus was rewritten under the new seed —
and since normalization makes the new spellings token-identical, the re-emitted `gen2.ll`
stayed byte-for-byte equal to the blessed seed.

## Consequences

- **The structural constants converted** (`refactor(artex-y0yw.4)`): `field.ax`'s BabyBear
  prime and derived values (`2_013_265_921`, Fermat exponent `2_013_265_919`, `p-1`);
  `jit.ax`'s hash window `0x100_0000_0000` (the comment's "under 2^40", now visible);
  `laws.ax`/`typeck.ax`'s LCG `1_103_515_245 … % 0x7FFF_FFFF` (the Mersenne modulus, now
  visible); `vm.ax`'s fuel `50_000_000`.
- **The Poseidon2 tables are deliberately untouched.** `poseidon.ax`'s round-constant and
  diagonal tables are generator output (`scripts/gen-poseidon-params.py`) asserted against
  Plonky3's checked-in decimal constants — regrouping them would break the
  generator-lockstep byte-for-byte diff for zero reading gain (they are opaque LFSR draws).
- **`numlit_tests.ax`** pins the surface: underscored ints, hex (cases, zero, boundary
  `0xFFFF`), prefix-adjacent `0x_FF`, mixed arithmetic, both-spellings equality
  (`0x78000001 == 2_013_265_921`), float separators, and the positioned rejections
  (`1000_`, `1__0`, `1_.5`).
- Writing that test surfaced a **pre-existing** native crash: f64 `==` segfaults for values
  in `[1, 2)` (exponent 0x3FF — a value-model tag collision), reproduced with the HEAD seed
  compiler on plain `1.5 == 1.5`. Filed as its own bead; the test avoids the range.
- Octal/binary literals and digit-grouping lint rules are left unspent; `0x` is the only
  radix prefix.

Cross-references: ADR-0105 (fixpoint-disciplined grammar rollout), ADR-0111 (the positioned
lex gate the `punct:_` trap rides), ADR-0103 (the Plonky3 lockstep that keeps poseidon.ax's
tables decimal), `artex-y0yw.4`.
