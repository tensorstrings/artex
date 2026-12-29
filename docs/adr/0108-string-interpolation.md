<!-- fable-5 · 2026-07-29 · context: artex-y0yw.5 (developer ergonomics epic) — the corpus paid
     heavily for having no interpolation: llvm.ax grew cc3/cc4/cc5/cc7 concat helpers with 202
     call sites for its IR templates, resolve.ax/typeck.ax/verify.ax assembled diagnostics as
     3-to-5-deep concat nests, and every message edit meant re-balancing parentheses. -->
---
status: accepted (ADR-0283 replaces the `istr:` token and allows an interpolated string in a hole)
---

# String interpolation: `"${expr}"` desugars to concat

Artex strings had exactly one composition tool — the two-argument `concat` builtin — so every
templated string was a nest. The debt was quantified before this ADR: llvm.ax carried ~200
IR-template call sites behind hand-rolled `cc3/cc4/cc5/cc7` concat helpers, resolve.ax's
diagnostic assembly ran 5 concats deep on one line, and typeck.ax/verify.ax/parse.ax spelled
every error message as a right-leaning concat chain. This ADR adds string interpolation as a
**pure parse-level desugar** — the ADR-0105/0106 grammar-rollout pattern, third time through.

## Decision

**`"a ${e} b"` is an interpolated string literal**, desugared in the parser to
`concat("a ", concat(e, " b"))` — the exact right-nested chain the corpus wrote by hand.

- **Spelling: `${expr}`, chosen by collision scan.** The corpus is saturated with literal
  braces inside strings (`"punct:{"`, LLVM IR templates like `"{ i64, ptr }"`, `"@perr:"`
  sentinels), so a bare `{expr}` would have been a breaking disaster. The scan over every
  `.ax` string literal in `compiler/` (excluding `target/` and `history/`) found **zero**
  occurrences of `${`, and `$` is only ever followed by an identifier character or a quote
  (the `"$f:"`/`"$m:"`/`"$t:"` effect and metadata keys) — never `{`. `${expr}` is therefore
  collision-free against the entire corpus.
- **Escape rule: `\$` cooks to `$` and never opens a hole.** A bare `$` *not* followed by `{`
  stays a literal `$` (verified: every existing `"$f:"`-style key is untouched, and
  `"$t:${eff}"`-shaped strings now mix both). The corpus contained zero `\$` sequences, so
  narrowing the `\<other>`-kept-verbatim rule to give `\$` a meaning changed no existing
  literal.
- **Token routing: one raw `istr:` token.** The lexer's string cooker (`scan_string`,
  lexer.ax) stops at an unescaped `${` and `lex_string` folds the whole literal into a single
  `istr:<raw>` token — the raw source between the quotes, escapes **unresolved** (cooking
  first would erase the `\$`-vs-`$` distinction the splitter keys on). Finding the closing
  quote is hole-aware (`istr_close`): a `"` inside a hole's nested string must not terminate
  the outer literal. Plain strings still cook to `str:` tokens in the lexer, byte-identically.
- **The parser splits and desugars** (`parse_istr`, parse.ax). Literal segments are cooked by
  the *same* `scan_string` the lexer uses (escape behavior cannot drift); holes are found by
  `interp_hole_end` — a balanced-brace scan that is string-literal-aware inside the
  expression, so `${if b { "}" } else { x }}` scans correctly. Each hole's text is re-lexed
  and fed to the ordinary `parse_expr`; parts fold rightward into the concat chain. No new AE
  node — typeck/eval/emit see only `AStr`/`ACall("concat")`.
- **Str-only holes in v1 — no auto-stringify.** The parser cannot see types, and a runtime
  `to_str` would need eval+runtime work. `${int_to_str(n)}` is the idiom for ints. Every hole
  lands as a `concat` argument (a lone `"${e}"` wraps as `concat("", e)`), so a hole is typed
  exactly as strictly as a hand-written `concat` operand — no stricter, no looser.
- **Parse errors ride the `@perr:` sentinel** (artex-v68u): empty `${}` (including
  whitespace-only), a nested *interpolated* string inside a hole (forbidden in v1 — nested
  plain strings like `${concat("q", "r")}` are fine), and trailing tokens after the hole's
  expression.

The rollout was fixpoint-disciplined: the grammar was implemented without using interpolation,
blessed (gen2 == gen3), then the corpus was converted under the new seed and re-blessed. The
meta-circular trap struck on the first build — the parser's own *error messages* contain
literal `${}`, which the new compiler promptly interpolated; they are spelled `\${}` now, and
the fixpoint is what caught it.

## Consequences

- **362 concat nests converted corpus-wide**: llvm.ax 298 (every `cc3/cc4/cc5/cc7` call site;
  the helpers are deleted), typeck.ax 24, verify.ax 20, parse.ax 12, eval.ax 5, resolve.ax 3.
  Two-argument `concat("a", x)` calls stay — the win is the nests. Output is preserved
  byte-for-byte: `axc emit` of sample programs diffs empty against the pre-conversion
  compiler, and the emitted-IR templates (`"${s} = shl i64 ${v}, 1"`) read as IR now.
  Accumulator joins hoist their separator (`let sep = if i == 0 { "" } else { ", " }`) rather
  than embed an if-block in a hole. `history/` and `tests/interp_tests.ax` untouched.
- **`interp_tests.ax`** pins the surface: plain strings byte-identical (braces, lone `$`,
  `"$f:"` keys), single/multiple/adjacent/edge holes, calls and braced expressions in holes,
  `\$` escapes, the brace-heavy IR-template regressions, and the three parse errors via
  `unbound_err` (the diag_tests channel).
- **Quoting discipline for meta-programs**: a `.ax` source that *embeds* Artex source in a
  string (tests, the REPL wrapper, generated test mains) must spell an intended-literal
  interpolation `\${` — the same discipline `\"` already imposed. The lexical gate
  (`scan_punct_err`) does not scan hole interiors; garbage in a hole surfaces at re-parse as
  an ordinary parse error.
- **Future work**: auto-stringify (a typeck-aware `to_str` so `${n}` works on ints); format
  specifiers (`${x:08x}`-style) if the IR emitters ever want them; formatter support — there
  is no `ax fmt` today, but any future formatter must treat `istr:` tokens as re-emittable
  source (the token carries the raw text precisely so this is possible).

Cross-references: ADR-0007 (sigil budget — `$` was unclaimed in source; it remains free
*outside* string literals), ADR-0105/0106 (the fixpoint-disciplined grammar-rollout pattern),
artex-v68u (`@perr:` sentinel), `artex-y0yw.5`.
