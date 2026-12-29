---
status: proposed; corrective note appended 2026-08-07 (owner-directed, the ADR-0131 F4
  rider) — the `2nε` sentences below stand as written but are annotated, not rewritten:
  see "Corrective note (2026-08-07)" at the end
---

# Defect as a graded invariant: the ε-quantale doing real metatheoretic work

**Status: Proposed** — the tracer `artex-fa6.4`, first slice of the cost/Defect factor of the unified
grade (ADR-0059's factor iv). Realized on the native compile path in `compiler/selfhost/parse.ax`
(surface) + `grade.ax` (the check); demonstrated by `compiler/examples/defect_grade.ax`. Builds on
ADR-0044 (value-model exactness *as* a defect grade), ADR-0005 (the enriching category V =
strength-lattice × `[0,∞]` ε-metric), and ADR-0071 (native-only surface).

## The gap this closes

Artex's most novel thesis is that the **grade** carries a **Defect** (the coherence-ε), so a
bound like *composition defect ≤ 2nε* becomes a *checked invariant*, not a paper lemma. Until now
that was **decorative**: the `Grade` enum is `Lin | Aff | Ghost` with no Defect representation; a
`where defect(result) <= k` clause was handed to **SMT as an uninterpreted function symbol**
(`kernel.ax`) — a paraphrase, not a graded quantity; the one V instance (`Cost`, a (max,+) quantale
in `cost.rs`) is never read by the checker; there is no V-resolution pass and no `L × [0,∞]` product
quantale instantiated. So Artex contributed nothing to the coherence-defect evidentiary record it is built on.

## Decision

Make **Defect a value in the grade**, composed and checked by **grade arithmetic over the `[0,∞]`
quantale** — never by SMT. Opt-in and gradual, like every other grade.

**Surface (native-only, ADR-0071).** Two function-level clauses:

```
fn step(x: i64) -> i64 defect 1     { … }   // CONTRIBUTES ε = 1 (a coherence-defect leaf)
fn refine(x: i64) -> i64 defect <= 2 { … }  // BOUND: the body must accumulate defect ≤ 2
```

Recorded sparsely under `@defect:<fn>` / `@dbound:<fn>` — a function with neither clause gets no key
and is unchecked, so the defect-free selfhost unit adds nothing and the bootstrap fixpoint (ADR-0033)
is unchanged. The grade clause precedes any `where`/`performs` and its `defect` is followed by an
integer or `<`, so it never collides with the `where defect(result) <= k` **refinement** predicate it
supersedes.

**The quantale (`grade.ax`).** The accumulated defect of a body is the `[0,∞]` composite:

- **sequential composition adds** (`⊗` = `+`): `f` then `g` costs `defect(f) + defect(g)`;
- **a branch/match takes the max over arms** (`⊔`, the worst-case path): `if c { step } else
  { step(step) }` is `2`, not `3`;
- **a call adds the callee's contribution** — its declared `@defect:`, else its *proven* `@dbound:`
  ceiling (a bounded function contributes at most its bound — sound composition), else `0`.

A function with a bound typechecks iff `body-defect ≤ bound`, decided by integer `+`/`max`/`≤` — the
quantale's monoid and order. A violation is a first-class **grade** error naming the function and the
accumulated-vs-declared figures. This runs in the grade pass (`gd_ok`/`gd_err`), so a defect-bound
violation fails `ax check` exactly as a usage-grade violation does.

## Why these choices

- **Defect in the grade, not SMT.** This is the whole point of `fa6.4`: `+`/`max`/`≤` over `[0,∞]`
  *is* the quantale, so the bound is decided **algebraically** and predictably — no solver
  nondeterminism, no uninterpreted symbol. It also realizes the `[0,∞]` factor of ADR-0005's V
  concretely (integers as the representative, the way `Field` uses an i64 representative).
- **Bounded callees contribute their ceiling.** Composition through a *proven* bound is the sound,
  compositional move (`refine ≤ 2` ⇒ two `refine`s ≤ 4) — it lets defect bounds compose across
  function boundaries without re-deriving callee bodies.
- **Max for choice, add for sequence.** The associahedron/`2nε` story is about *paths*; the sound
  static bound is the worst path (`⊔` over branches, `⊗` along a path). That is exactly the `[0,∞]`
  quantale structure (min-plus's order-dual), not an ad-hoc heuristic.
- **Opt-in via clause-presence.** No new obligation on code that doesn't ask for one — the gradient
  gains no cliff, and the fixpoint is untouched (the compiler declares no defect grades).

## Scope and non-goals (this slice)

- **No loop/recursion accounting.** A recursive body's defect is not bounded here (it would need a
  fixpoint/fuel argument); the tracer is straight-line + branch composition. A recursive
  defect-bounded function is out of scope for this slice.
- **The `[0,∞]` factor only.** The full V is `L × [0,∞]` (strength × ε); this realizes the ε-metric
  factor. The strength lattice, and fusing the two into one product quantale, remain future work
  (the ADR-0059 unification).
- **Integers, not reals/ε.** Defect is a nonneg integer count of ε here, not a real distance; a
  rational/float ε-metric (tying to ADR-0044's exact/inexact and the `dxw` value-model grade) is a
  later rung.
- **No V-resolution pass** and no tie yet to `Cost`/`cost.rs`; this is a standalone defect grade, not
  the general enriched-V machinery.

## Consequences

- The quantale/Defect is **no longer decorative**: a defect bound now *changes what typechecks*,
  decided in the grade. Artex contributes a first, small, machine-checked entry to the
  coherence-defect evidentiary record — the `2nε`-as-checked-invariant dream, in miniature.
- **Advances the unified core** (ADR-0059/`artex-fa6`): factor (iv) cost/Defect is now a real grade
  the checker reads, alongside usage (grade.ax) and — since ADR-0073 — effects. Three of the four
  factors now have type-level presence; `fa6.3` (a dependent property in the unified core) sits on
  top of these.
- **Next rungs** (to file): loop/recursion defect via fuel or a fixpoint bound; a real ε-metric
  (rational/float distance) instead of an integer count; fold the SMT `where defect(..)` path and
  this grade into one story (grade decides the linear/quantale fragment, SMT the residue — the
  Meta-F* division of labor); and the `L × [0,∞]` product quantale that fuses strength with ε.

## Corrective note (2026-08-07, owner-directed — the F4 rider from ADR-0131's critique)

**AMENDED 2026-08-07 (owner-signed; evidence in `docs/design/epsilon-artifact-options.md` §7,
finding F4).** This ADR's `2nε` sentences — "a bound like *composition defect ≤ 2nε* becomes a
*checked invariant*" (The gap this closes) and "the `2nε`-as-checked-invariant dream, in
miniature" (Consequences, first bullet) — are annotated, not rewritten: **the sentence as
written is unsound over a constant ε(B) certificate.** An n-fold fold's partial sums reach
`nB`, escaping the box the per-application ε was proved on; the true growth is
order-dependent — sequential accumulation is ~`n²uB`, tree-shaped is ~`n·log n·uB` — so no
constant-ε certificate licenses a `2nε` composition claim. What IS sound, and lands with
**ADR-0131** (rung (e) of epic `artex-0znw`): the honest **per-application** reading — a
proven constant-ε-within-B certificate per instance-law, per single application of the op
bodies. The fold statement this ADR dreamed of is **rung-(c)-gated**: it needs linear
`ε(B) = c·u·B` forms as first-class bound terms plus per-call box obligations at the call
sites the dispatch rung creates. The quantale arithmetic of this ADR (`+`/`max`/`≤` over
integer ticks) is untouched by this note — what is corrected is only the claim that those
ticks, multiplied out, constitute a proved `2nε` numerical bound.

## Correction (2026-12-29, artex-08uz): what cannot be counted is refused

"No loop/recursion accounting" above was read by the checker as "a loop counts once and a recursion nothing". So `defect <= 0` accepted a loop of a
thousand steps, a call of an undeclared function that stepped, a lambda, a function passed by name, and a handler clause.

- The count is now `defect.ax`, a walk of its own. A count is a number or "unknown" with its reason, and unknown is refused.
- An undeclared callee is counted by its body. A function value is counted where it is called, with what is known of it.
- `for` with two written bounds multiplies. Any other loop, and a recursion, must add up to 0.
- `defect k` is checked against the body as `defect <= k` is. The number of a leaf stays a statement of its author.
- Not done: bounds that depend on a parameter (`defect <= 2 * n`), a loop whose error shrinks by a fixed factor each turn (its sum has a limit), and
  numbers that are no integers. The value at run time is measured by nothing yet
  ([the audit](../design/differentiable-and-measured-2026-12-29.md)).
