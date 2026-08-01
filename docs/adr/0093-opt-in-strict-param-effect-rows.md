<!-- opus-4.8 · 2026-07-13T00:40-0400 (EDT) · context: artex-2acp, the last row-polymorphism
     follow-up; built after confirming (probe matrix) that no *sound* gap remained under gradual. -->
---
status: accepted
---

# Opt-in strict (subset) effect rows on function-typed parameters

`artex-2acp` asked for "directional row unification/subsumption beyond forward union." Investigation
first established that **no sound gap exists** under the gradual, no-subtyping model (ADR-0089): a
lambda argument's effects are attributed at the closure-creation site, and any declared fn in a call
chain catches the effect — only a *fully* gradual chain passes an effect through, and that is the
deliberate no-cliff behavior. So "subsumption" is not a bug fix; it is a **new, opt-in** capability for
a programmer who explicitly wants a *hard contract* on a higher-order parameter's effects. This ADR
adds exactly that, gated behind new syntax so the gradient's no-cliff default is untouched.

## Decision

A function-typed parameter may declare a **strict (subset) effect row** with `performs <=`:

```
fn run(f: () -> i64 performs <= ask) -> i64 performs { f() }
```

`performs <= {ops}` reads "**performs at most** these ops" and reuses the `defect <= k` bound idiom.
At any call site of `run`, the argument's effect row must be a **subset** of `{ask}` — a leaked op is a
type error. This is a **deliberate cliff**: unlike the gradual `@row:`/`@prow` rows (which never reject
an *undeclared* effect), a strict param *does* reject. It is opt-in — absent `performs <=`, nothing
changes. The subset relation is ordinary scoped-label containment, **not** subtyping (ADR-0003/0073).

**Why `<=` and not `!`.** `performs! ask` was the first choice but a lone `!` is rejected by the lexer
(`!` is legal only in `!=`, mirroring the host — `scan_punct_err`). `<=` lexes cleanly (`punct:<`
`punct:=`), reads as the subset/at-most relation, and matches the existing `defect <= k` idiom.

**Surface (`parse.ax`).** `frow_scan` distinguishes `performs <= …` (strict) from `performs E` (a row
variable): a strict row is captured with a leading `!` sentinel in the per-param `frows` carrier, so
`prow_pairs` routes it *away* from `@prow` and `pstrict_pairs` collects it into a new sparse table
`@pstrict:<fn>` → `[[param_index, [op,..]], ..]`. `performs <=` with no ops is a **pure-only** contract
(the argument must perform nothing). Native-only surface (ADR-0071); no `performs <=` in the selfhost
unit, so no `@pstrict` key — the bootstrap fixpoint is unchanged.

**Checking (`ugrade.ax` + `typeck.ax`).** `strict_walk` mirrors `body_grade`'s node coverage (threading
the handled set through `with`/`try`) and, at each `ACall` whose callee has `@pstrict`, checks the
matching argument's row (`ug_arg_row`, reused from the row-polymorphism instantiation — a lambda's body
row / a fn-name's declared-or-inferred row) against the strict op-list; the first op outside it is the
violation. It runs as a fourth per-fn gate (`strict_ok`) alongside `bounds`/`def`/`row`, and its
diagnostic joins the same `def_err` path.

## Consequences

- A higher-order fn can now demand a **precise effect ceiling** on a callback. Verified end-to-end on
  the shipped native `axc` and by `self_hosted_strict_param_row_adr0093`: a conforming/pure argument is
  accepted; an argument performing an op outside the strict row is **rejected** — a program that was
  *accepted* pre-ADR-0093 (gradual) — and the diagnostic names the leaked op, the callee, and the
  strict contract. A **handler discharges before the check** (a `with` around the call empties the
  argument's row), because the handled set is threaded into `ug_arg_row`.
- **Gradual and strict coexist**: `@row:`/`@prow` stay gradual/no-cliff; `@pstrict` is the opt-in cliff.
  The programmer chooses per parameter. Fixpoint-neutral; gates lib 363/0, integration green.
- **Scope.** The contract is enforced at the site where the argument is *syntactically supplied*
  (lambda, fn-name, or expression resolved via `ug_arg_row`); an already-bound opaque closure variable
  resolves to the empty row (as in the advisory walk, ADR-0092) — consistent with closure-creation
  attribution. Multi-op (`performs <= a, b`) and pure-only (`performs <=`) are supported. Not covered:
  strict rows on a fn's *own* return-position callbacks, and strict *row variables* — future if wanted.

Cross-references: ADR-0089 (the gradual rows this deliberately contrasts — the no-cliff default),
ADR-0090/0092 (row polymorphism; `ug_arg_row` reused), ADR-0003/0073 (scoped-label, no subtyping —
the subset check is containment, not variance), ADR-0071 (native-only surface), `artex-2acp`.
