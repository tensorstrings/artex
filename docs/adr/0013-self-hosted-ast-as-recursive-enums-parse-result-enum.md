---
status: accepted
---

# Self-hosted AST as recursive enums; parse steps return a `Parse` enum

The Artex-in-Artex compiler represents its **AST as recursive sum types** (`enum Expr {
Num(i64), Add(Expr, Expr), … }`) and walks it with a `match`. Because Artex has no
tuple/record type yet, a parsing step returns a **single-variant `Parse` enum carrying
`(node, next-token-index)`** in place of the pair a recursive-descent parser needs.

## Context

Stage-2's second self-hosting step (`artex-jpb`) writes a parser + evaluator in `.ax`.
The bead flagged a design fork: represent the AST as (a) **recursive enums with
payloads** — clean, but nested-constructor patterns aren't in the typechecker yet — or
(b) **string/list-encoded nodes** — works today but stringly-typed and untypecheckable.
A second problem surfaced immediately: recursive descent threads a position, so each
step must return *two* things (the node and the new index), and Artex has no tuples.

## Decision and rationale

- **AST = recursive enums (option a).** This is the shape the runtime already folds
  (`examples/tree.ax`: `Node(l, r) => sum(l) + sum(r)`), it is the canonical "a compiler
  is one big match over the AST" form, and it needs **no surface change** — the patterns
  a tree-walk uses are *flat* (`Add(a, b) => …`, binders are plain identifiers), which is
  exactly what both the runtime and the typechecker already support. Option (b) would
  throw away the type system on the compiler's own core data structure — the opposite of
  the thesis. Nested-constructor patterns in the typechecker (e.g. `Add(Num(x), _)`)
  remain unbuilt, but a tree-walk never needs them; if the typechecker-in-Artex later
  wants them, that is a separate, well-scoped typeck enhancement.
- **Parse steps return a `Parse` enum carrying `(node, index)`.** `enum Parse { Res(Expr,
  i64) }`; a caller writes `match parse_term(toks, i, n) { Res(left, j) => … }`. A
  single-variant enum *is* a product (a record) — this is the standard encoding, costs
  nothing at runtime, and typechecks (flat payload binders bind `node: Expr`, `j: i64`).
  When a first-class tuple/record type lands it can replace `Parse` mechanically.
- **The parser `use`s the lexer (ADR-0012).** `parser.ax` imports `lexer.ax` (which
  imports `chars.ax`), so the whole `source → tokens → AST → value` pipeline is one
  compilation unit — modules, the self-hosted lexer, and the parser composed end to end.

## Consequences / open

- **Reserved entry-point name:** the CLI treats a `run(Dyn, Dyn)` function as the boundary
  entry, so the pipeline driver is named `interp(src)`, not `run` — a fully self-hosted
  `ax` will need a real arg-passing convention rather than the demo's positional sample.
- **Repetition is tail recursion; precedence is the term/factor split.** With no loops and
  only `== <= >=` (no bare `<`/`>`), `expr := term (('+'|'-') term)*` becomes
  `parse_expr_tail`, and left-associativity falls out of folding the accumulator leftward.
- **No error recovery yet.** The parser is happy-path (a malformed `(` runs off the end
  via `get` bounds errors). Diagnostics are the natural place to bring in the effect
  system as a condition/restart system (the `ode-to-lisp` angle in `artex-bj6`).
- **Next:** `ax fmt` re-emitting canonical source from this AST, then growing the AST/
  grammar toward Artex itself (let-bindings, calls) and a typechecker-in-Artex that could
  even carry refinements — the verify-itself angle few self-hosted compilers reach.
