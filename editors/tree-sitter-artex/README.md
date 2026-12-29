# tree-sitter-artex

A Tree-sitter grammar for the Artex language (`.ax`) — the successor to the
regex highlighting in `editors/nvim/syntax/artex.vim` (bead `artex-qe47`,
parent epic `artex-0tb`). Reusable by Neovim, Helix, Zed, GitHub rendering,
and the VS Code extension (`artex-0tb.8`).

Ground truth for every construct is the self-hosted parser
(`compiler/selfhost/parse.ax`) and lexer (`compiler/selfhost/lexer.ax`); the
executable spec is the repo corpus — **every tracked `.ax` file must parse
without ERROR/MISSING nodes** (`./corpus-check.sh`), except the deliberately
invalid files listed in `corpus-exclude.txt`, which must not.

**No-C rule note (ADR-0068):** `src/` holds the *generated* C parser. It is
gitignored, never committed: both scripts regenerate it from `grammar.js`. The one
exception is `src/scanner.c`, a small hand-written external scanner: Tree-sitter
takes scanners only as C, and the line-start rule below cannot be written without one.
It is editor-side only; nothing in the compiler uses it.

## Layout & workflow

```
grammar.js         the grammar (edit this)
src/scanner.c      the external scanner: which `(` and `[` continue an expression (tracked)
src/               everything else is the generated parser (gitignored; the scripts regenerate it)
cli.sh             the pinned tree-sitter CLI version, shared by both scripts
test/corpus/       tree-sitter test cases for regression-prone constructs
corpus-check.sh    parses every tracked .ax in the repo; exits nonzero on ERROR/MISSING
corpus-exclude.txt the deliberately invalid .ax files, each with an error code and a reason
build-nvim.sh      compiles ../nvim/parser/artex.so for Neovim
```

After editing `grammar.js` (run from this directory — the CLI resolves paths
from cwd):

```bash
npx --yes tree-sitter-cli@0.27.3 generate   # regenerate src/ (the version in cli.sh)
npx --yes tree-sitter-cli@0.27.3 test       # keep test/corpus green
./corpus-check.sh                            # the whole-repo acceptance gate
./build-nvim.sh                              # rebuild the Neovim parser
```

The CLI caches the compiled parser under `$XDG_CACHE_HOME` by grammar *name*,
so with two checkouts it can silently test one with the other's parser. Set
`XDG_CACHE_HOME` to a directory of your own when you run it by hand;
`corpus-check.sh` always builds into a private one.

`corpus-check.sh` runs in CI and needs only git and npx. When `axc` is built (or
`$AXC` names one) it also checks that the real parser refuses each file in
`corpus-exclude.txt` with the listed code. An entry whose file now parses fails
the check. Never list a file that `ax check` parses, even one it then refuses for
its types: fix the grammar instead.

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
- **A bracket that opens a line in a type**: the parser skips a parameter type loosely, so
  it reads `xs: List` + newline + `[i64]` as a bare `List`. It is an ERROR here.
- **`assert`**: `assert P` is an `assert_statement`; `assert(c, "msg")` is a
  `call_expression`. When P opens with `(`, it is the static form only if an
  operator follows the matching `)`, as in parse.ax.
- **`unfold` and `defer`** are statements only when a name follows (`defer` also before
  a block); anywhere else they are ordinary identifiers.
- **Type prefixes**: a grade on a return or field type, or an unknown word before
  a signature type (`unknown_type_prefix`), parses here because it does in parse.ax;
  the checker is what refuses it.
- **Infix `notation` uses** (`a plus b`) have no node: the operator words are
  declared per file, so they read as three expressions, or as an ERROR inside an
  argument list. A rule for any `atom word atom` would also match three ordinary
  expressions in a row, which need no separator.
- **`else` is optional** after `if`: a bare `if` is a statement. Its use as a value
  is refused by the front end, not here.

## Precedence ladder (mined from parse.ax)

low → high: pipe `->` · `||` · `&&` · comparisons · `+ -` · `* / %` ·
unary `- !` and `@ann` · `as` cast · postfix `.f` / `.op(args)` / `[i]` ·
call. That is what resolves the separator-free statement sequence: after an
expression, a continuing `(` or `[`, a `.`, and binary operators extend it (the
last two across newlines too); anything else starts the next statement.

**Which `(` or `[` continues** (`src/scanner.c`, from lexer.ax `lex_punct`): `f (x)`,
`xs [0]` and `List [T]` continue across spaces. A bracket with only whitespace between
it and the start of its line begins a new expression, inside parentheses and
interpolations too. So does a `(` directly after a space or tab when the last token was
a `)`: `ord(c)  (o >= 65)` is two expressions, `mk(2)(40)` a call, `f(x) [0]` an index.
A block comment before the bracket hides the line start, as it does in the lexer.

Lexical subtleties worth keeping: string-internal content tokens carry
`prec(3)` so `//` inside a string literal never lexes as a comment; the lone
`$` content token stays at default precedence so the longer `${` interpolation
opener wins (tree-sitter compares precedence *before* length); `///` doc
comments out-rank `//` at equal length but lose to `////` by longest-match.
