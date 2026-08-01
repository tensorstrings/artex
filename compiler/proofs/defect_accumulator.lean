/-
Soundness of the defect accumulator's propagation rules (artex-yiu.5, ADR-0047).

The accumulator (vc.rs::defect_term) is a TRUSTED abstract interpretation: it computes a static
upper bound on an expression's accumulated deviation, and the SMT step then proves that bound stays
under the budget. ADR-0047 records that the accumulator's *rules* are taken on faith. This file
starts retiring that trust by machine-checking the rules' mathematical content.

The rules are instances of the triangle inequality / absolute-value monotonicity, true in any
ordered abelian group. They are checked here over `Int` with `omega` (core Lean, no Mathlib). The
identical statements over `ℝ` follow the same structure via Mathlib's `abs_add` / `abs_mul`; the
`Int` proofs already pin down the algebraic content the accumulator relies on.

Each `(x' - x).natAbs ≤ d` reads "x' deviates from x by at most d".

Check with:  lean proofs/defect_accumulator.lean   (exits 0 iff all theorems check)
-/

-- additive rule: under `+`, absolute deviations add — `defect(a + b) = defect(a) + defect(b)`.
theorem defect_add (a a2 b b2 da db : Int) :
    (a2 - a).natAbs <= da -> (b2 - b).natAbs <= db ->
    ((a2 + b2) - (a + b)).natAbs <= da + db := by omega

-- subtractive rule: the same bound holds — errors still add under `-`.
theorem defect_sub (a a2 b b2 da db : Int) :
    (a2 - a).natAbs <= da -> (b2 - b).natAbs <= db ->
    ((a2 - b2) - (a - b)).natAbs <= da + db := by omega

-- exact literal: a constant deviates by 0 (the base case `defect(c) = 0`).
theorem defect_const (c : Int) : (c - c).natAbs <= 0 := by omega

-- constant-scale rule, shown for c = 2: scaling by an exact constant scales the deviation by |c|.
-- (The general variable-`c` rule is nonlinear — `|c|·d` — and needs Mathlib's `abs_mul`.)
theorem defect_scale2 (a a2 da : Int) :
    (a2 - a).natAbs <= da -> ((2 * a2) - (2 * a)).natAbs <= 2 * da := by omega

-- monotonicity of the budget: a tighter deviation bound implies any looser one (composition step).
theorem defect_weaken (a a2 d d2 : Int) :
    (a2 - a).natAbs <= d -> d <= d2 -> (a2 - a).natAbs <= d2 := by omega
