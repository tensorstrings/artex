<!-- fable-5 · 2026-07-29 · context: artex-y0yw.11 (developer ergonomics epic) — structs (epic
     artex-jv9) declared named fields but constructed only positionally; the field names were
     write-only metadata at the ctor site. This slice makes them spellable at construction. -->
---
status: accepted
---

# Named struct construction is `P(x: 3, y: 4)` — parens, not braces

Structs declare named fields (`struct P { x: i64, y: i64 }`) and field *access* resolves by
name (`p.x`), but construction was positional only (`P(3, 4)`): transposed arguments of the
same type typechecked silently. This ADR adds **named construction**: every field named, in
any order, each exactly once.

## Decision

**Spelling: `P(x: 3, y: 4)`** — named fields inside the ordinary constructor parens. The
braced spelling `P { x: 3, y: 4 }` was considered and rejected on ambiguity grounds:

- **Ident-brace is already occupied.** `with H { body }` *is* an identifier followed by a
  brace (handler install). And an uppercase identifier can legally precede a block today:
  `if o == None { … } else { … }` (a zero-arg ctor ending an if-condition, then-block
  adjacent) and `match Foo { arms }` (a zero-arg ctor scrutinee, arms block adjacent). A
  `{ id :` two-token lookahead *would* disambiguate against the current block grammar — but
  its correctness would hang on blocks never beginning `id :`, a property every future block
  form (labels, map literals, ascribed lets) would have to re-prove.
- **The `{}` budget.** ADR-0007 deliberately keeps braces rare: blocks + refinement types.
  A struct-literal brace would spend that budget on a form parens express equally well.
- **Parens are collision-free by construction.** Inside an argument list, no expression can
  start `id :` today — a `::` qualifier is *two* colon tokens (`P(mod::f(), 2)` stays
  positional), and `:` follows an expression nowhere in the grammar. The named form is a
  strict grammar extension: every previously-legal program parses unchanged, and the
  disambiguation cannot rot as the block grammar grows.
- **Consistency.** Construction stays call-shaped; named vs positional is the same node,
  and the spelling generalizes to named *function* arguments later if wanted.

Rules: the **first argument decides the mode**; all fields required, each exactly once, any
order; positional and named cannot mix. `P()` and `P(3, 4)` are unchanged.

## Mechanism: parse-time marker, ftable-time resolution

The parser cannot desugar named→positional itself: `parse_expr` carries no ftable, and even
`parse_defs`' table is incomplete at a use site (forward references; cross-module uses in the
concatenated unit). So resolution is split:

- **Parse** (`parse.ax::parse_named`): the literal becomes an `ACtor` with a *reserved marker
  tag* — `"@named:<headtok>:<Tag>:<f1>@<t1>,<f2>@<t2>,…"` — args holding the field values in
  written order. No new AE node: every structural pass (macro expansion, array rewrite, grade,
  walks) handles the marker as an ordinary ctor. Accessors live in `ast.ax` (`nlit_*`);
  `rs_walk` records the marker's *struct name* as the name reference, so visibility and
  resolution see `P`, not the marker.
- **Resolve** (`parse.ax::named_fix`): wherever the ftable is complete, the marker reorders
  into declaration order (`"@s:Tag"`), yielding the exact positional `ACtor` the whole
  downstream already lowers. Hooked at the three consumers: `typeck.ax::tc_ctor` (check),
  `eval.ax::eval_ctor` (interpret), `parse.ax::elab` (compile — so emit/llvm/jit only ever
  see positional ctors). `struct_of_expr` tracks a marker as its struct, so `.field` on a
  literal result elaborates.
- **Errors are positioned** (ADR-0111): a fault resolves to the established
  `@perr:<tokidx>:<msg>` call sentinel. Mixing is caught by the parser at the exact token;
  duplicate / unknown / missing field and a non-struct head are caught by `named_fix`, whose
  faults the resolution gate (`verify.ax::ub_scan` for check/build/run/verify,
  `ub_bind_scan` for the lenient `axc test` path) surfaces as `@pos:` diagnostics — rendered
  rustc-style *before* typeck. `tc_err`'s ctor arm names the same fault in prose (rung-2
  positions for type errors remain artex-y0yw.9).

Sample rendering:

```
error: missing field `y` in `P(..)` — every field is required
 --> demo.ax:2:28
  |
2 | fn main() -> i64 { let p = P(x: 3)  p.x }
  |                            ^
```

## Consequences

- Fixpoint-neutral: the selfhost unit spells no named literals, so the marker never appears
  compiling the compiler; the gate (rebuild → re-bless → rebuild → ax-test) passed
  byte-for-byte.
- Enum variants stay positional — named fields on a variant (or any non-struct head) are
  rejected: `named fields need a struct`.
- Named *patterns* (`match p { P(x: a, …) }`), named function arguments, and functional
  update (`P(..rest, x: 3)`) are out of scope — future work; the parens spelling leaves all
  three open.
- Tests: `compiler/selfhost/tests/structlit_tests.ax`; demo corpus extended in
  `demos/typeck_demo.ax` (struct group verdicts now `ok ill ill ok ill ill`).
