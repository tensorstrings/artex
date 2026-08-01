---
status: accepted
---

# Value model: exactness as a Defect grade; rationals as the defect=0 field

Numeric **exactness is a point on the Defect gradient**, not a separate type hierarchy (artex-dxw).
An exact value (integer, **Rational**) carries **`defect = 0`**; an inexact value (float) carries
**`defect > 0`** that accumulates with each rounding op. The **rationals are the field at the
defect-0 pole** (`src/rational.rs`); floats sit further along the same axis. This unifies "exact vs
floating-point" with Artex's existing **Defect**/**Grade** machinery instead of a bolt-on numeric
tower.

## Context

Most languages split numbers into unrelated families (int / rational / float / decimal) with ad-hoc
coercions. Artex already has a quantity for "how far from exact a computation is" — the **Defect**
ε (`CONTEXT.md`), carried by a **Grade** and bounded by `where defect(result) <= …` refinements.
Numeric exactness is *exactly* that quantity at the value level:

- an integer or a reduced rational `p/q` is exact — `defect = 0`;
- an IEEE float is a rounded representative — each op adds `≤ ½ ulp`, so `defect` grows;
- the `Field[p]` work (ADR-0039) already added one exact numeric domain; rationals are the exact
  domain over ℚ.

## Decision

**1. Exactness is the value's Defect grade.** `defect = 0` ⇔ exact. The numeric "tower" is one
gradient (exact ℚ → inexact f32/f64), traversed by **Cast**s that *change the defect grade*:
`exact → inexact` is the rounding Cast (raises defect); `inexact → exact` is unavailable without an
explicit Schema (you can't recover what rounding lost). This is the same gradient/Cast discipline
used everywhere, now for numbers.

**2. Rationals are the defect-0 field** (`src/rational.rs`): `num/den` in lowest terms (`den > 0`),
with exact `+ - * /` (i128 intermediates), exact ordering, and an inexact projection `to_f64`
(the defect-raising Cast). Division by zero has no defect-0 result (a value-level Panic / `None`).
Demonstrated: `1/10 + 2/10 = 3/10` exactly, where `0.1 + 0.2 ≠ 0.3` in f64 — the defect made visible.

**3. A defect bound is a refinement, dischargeable by the VC IR.** `where defect(result) <= 2nε`
on an inexact computation is an L1/Lean obligation (ADR-0039) — exactness (`defect = 0`) is its
strongest case, and a function that stays in ℚ proves `defect(result) = 0` trivially. So numeric
accuracy contracts ride the *same* verification pillar as everything else (this is the bridge the
yiu-4 cost/accuracy work and the verify pillar share).

## Consequences

- **One numeric gradient, not a family of unrelated types.** exact ℚ and inexact float are poles of
  one Defect axis; coercion is a graded Cast, not an ad-hoc rule.
- **`src/rational.rs` is the concrete defect-0 core** — exact arithmetic with tests (incl. the
  `0.1 + 0.2` inexactness). Composes with `Field[p]` (ADR-0039): both are exact numeric Index/value
  domains.
- **Accuracy = verification.** Defect bounds are refinements; the proof stack already discharges them.

### Honest limits / open

- **No bignum yet.** `num`/`den` are i64; a long exact computation can overflow (`checked` returns
  `None`). True unbounded exactness needs a bignum core — a follow-up.
- **Not yet a `Value`/surface type.** `Rational` is a host module; wiring it into the runtime
  `Value`, a surface literal (`1/3` exact), and the defect-grade *annotation* on numeric types are
  follow-ups (this ADR fixes the model + the exact core).
- **The full coherence-defect calculus is real-sorted**; an SMT-checkable `defect ≤ …` over reals (vs the
  integer/exact fragment) rides a later verification rung (ADR-0001/0039 note this).

See `src/rational.rs`, ADR-0039 (`Field[p]`, the VC IR for defect refinements), `CONTEXT.md` (Defect).
