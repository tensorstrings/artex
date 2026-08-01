# tree-sitter-artex

A Tree-sitter grammar for the Artex language (`.ax`) — the successor to the
regex highlighting in `editors/nvim/syntax/artex.vim` (bead `artex-qe47`,
parent epic `artex-0tb`). Reusable by Neovim, Helix, Zed, GitHub rendering,
and the VS Code extension (`artex-0tb.8`).

Ground truth for every construct is the self-hosted parser
(`compiler/selfhost/parse.ax`) and lexer (`compiler/selfhost/lexer.ax`); the
executable spec is the repo corpus — **every tracked `.ax` file must parse
without ERROR/MISSING nodes** (`./corpus-check.sh`, 169/169 clean at landing).

**No-C rule note (ADR-0068):** `src/` vendors the *generated* C parser —
tree-sitter convention (generation needs only `grammar.js` + the CLI, but
consumers build from the checked-in C). That C runs in *editors*, not the
Artex toolchain; the no-Rust/no-C substrate rule is about the compiler, which
this directory never touches.

## Layout & workflow

```
grammar.js         the grammar (edit this)
src/               generated parser (vendored; regenerate after grammar edits)
test/corpus/       tree-sitter test cases for regression-prone constructs
corpus-check.sh    parses every tracked .ax in the repo; exits nonzero on ERROR/MISSING
build-nvim.sh      compiles ../nvim/parser/artex.so for Neovim
```

After editing `grammar.js` (run from this directory — the CLI resolves paths
from cwd):

```bash
npx --yes tree-sitter-cli@latest generate   # regenerate src/ (commit it)
npx --yes tree-sitter-cli@latest test       # keep test/corpus green
./corpus-check.sh                            # the whole-repo acceptance gate
./build-nvim.sh                              # rebuild the Neovim parser
```

`corpus-check.sh` is cheap (<2s) and belongs in CI next to the editor stack;
it is self-contained (git + npx only, no Artex toolchain).

## Deliberate coarseness (tree shape vs parse.ax)

Where tree-sitter's LR world and the hand-written recursive descent disagree,
the tree is slightly coarser rather than ERROR-prone:

- **Blocks**: statements and the trailing value expression share one repeat
  (`block: '{' _statement* '}'`) — Artex has no separators, so the "tail" is
  just the last expression child.
- **Pipe RHS**: `x -> f(a)` takes any expression on the right; parse.ax
  restricts it to a call or bare fn name (AX0024) — the restriction is a
  type-checker concern here.
- **Ranges**: `for x in a..b { }` keeps `a`/`b` as children of
  `for_statement` (no range node) — ranges are loop-header-only syntax
  (ADR-0116), so the node would exist nowhere else.
- **Signature tails** are a `repeat` of clauses (`where` / `performs` /
  `defect` / `<Row>`) in any order; parse.ax scans loosely up to the body
  brace, so this is faithful in practice.
- **Block comments do not nest** (the lexer's are nestable, Rust-style): a
  single-token regex cannot count depth and the corpus never nests them. If
  nesting ever lands in real sources, this needs an external scanner.
- **`else` is mandatory** after `if` (every `if` is an expression), matching
  parse.ax exactly.

## Precedence ladder (mined from parse.ax)

low → high: pipe `->` · `||` · `&&` · comparisons · `+ -` · `* / %` ·
unary `- !` and `@ann` · `as` cast · postfix `.f` / `.op(args)` / `[i]` ·
call. Postfix/call bind through newlines (token adjacency, exactly like the
real parser), which is what resolves the separator-free statement sequence:
after an expression, `(`, `[`, `.`, and binary operators extend it; anything
else starts the next statement.

Lexical subtleties worth keeping: string-internal content tokens carry
`prec(3)` so `//` inside a string literal never lexes as a comment; the lone
`$` content token stays at default precedence so the longer `${` interpolation
opener wins (tree-sitter compares precedence *before* length); `///` doc
comments out-rank `//` at equal length but lose to `////` by longest-match.
