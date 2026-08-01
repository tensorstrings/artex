---
status: accepted
---

# The self-hosted lexer runs as native code (the depth wall, beaten)

The real `examples/selfhost/lexer.ax` now **compiles to native machine code in full** —
every function (character classifiers, maximal-munch scanners, comment skippers, and the
list-building driver) lowers through the scalar core. Its `main` is interpreted and calls
`lex`, which crosses the Boundary to native and tokenizes on the **hardware stack** — no
triple interpretation, no 2 GiB / depth-wall tax. This is the practical payoff of the
whole compiled-pole arc: the self-hosted front end, run as native code.

## Context

`artex.ax` running the self-hosted lexer hit a hard interpreter depth wall (triple/​
quadruple interpretation, GiB-scale stacks). The compiled pole was built to beat it
(ADR-0017…0024). The last pieces the lexer needed were the *boxed-handle* representation
extended to its actual value model: **string literals** (its token prefixes `"int:"`,
`"id:"`, …), **`Str` operations** (`char_at`/`ord`/`concat`/`substr`/`len`), and the
**list** it accumulates tokens into, threaded through `out: Dyn` parameters.

## Decision

- **`Dyn` is the universal boxed handle** (`scalar_ty`/`mlir_ty` → i64; `marshal_in`/
  `marshal_out` box/unbox any value). So `lex_at(src, i, n, out: Dyn) -> Dyn` is a scalar
  function: the token list threads through as a handle.
- **Collections cross/compile as boxed handles** (artex-3wi): `list`/`push`/`get` lower to
  registered runtime helpers over a boxed `Value::List` (elements are handles; `push`
  mutates the Rc-shared list and returns the same handle). With **string literals**
  (ADR/`artex_str_lit` pool) and **native string ops** (ADR-0024), every construct
  `lexer.ax` uses now lowers.
- **Equivalence is verified, not assumed.** The native `lex` produces *exactly* the
  interpreter's token stream — `["id:let","id:x","punct:=","int:42","punct:+","id:foo"]` —
  pulled back through a `Dyn`-returning wrapper and compared.

## Consequences

- `lexer.ax` runs natively: `main → len(lex("let x = 42 + foo")) = 6`, with `lex`,
  `lex_at`, `scan_digits`/`scan_ident`, the classifiers, and the comment skippers all
  confirmed as native kernels (`scalar_kernels`). The lexer that needed a 64 MiB
  on_big_stack to *interpret* now runs on the ordinary hardware stack as compiled code.
- The gradient is demonstrated on *real self-hosted code*, not a snippet: one source file,
  `main` at the dynamic pole calling a fully-compiled `lex`.
- **Limits / next**: handles are crossing-scoped (fine here — the lexer's list is built
  and consumed within one crossing, returning an owned `Value::List`). `parser.ax` adds
  recursive-enum AST construction across calls and `match` on richer data — a further
  rung. And the bytecode/VM tier (center-left of the spectrum) plus the DMCI differentiable
  route remain the open frontiers.
