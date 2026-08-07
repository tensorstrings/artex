<!-- fable-5 · 2026-08-07 · context: bead artex-l5me (VISION Arc 1's quantity facet, part 2 of 2
     with ADR-0126). Same research dossier + critique provenance as 0126. The critique
     verified the algebra freeze by hand on all 10 corpus cases, proved the precision-half
     monotonicity claim outright, found the sentinel-hazard blindness of the freeze, and
     corrected the 52o6 scaling scope (whole body, not suffix — replay re-executes from the
     top). Design ACCEPTED. -->
---
status: accepted; L1 (5dc5c72), L2 (fcd3df3), L3a implemented — L3b's critic pass ran
  (2026-08-07) and probe-proved the ratified ceilings-join m-rule broken both directions;
  the AMENDED per-clause m-rule (see the L3b bullet below; full probe evidence in
  docs/design/awith-scaling-decision.md) was signed by the owner 2026-08-07 after a 1-by-1
  probe walkthrough with the table re-measured live at HEAD cfff49c (1/2/3/7/41/2/1,
  unchanged). L3b + riders IMPLEMENTED 2026-08-07 (artex-52o6 + artex-do34): grade.ax's
  usage() AWith/AWithCap arms scale the whole body by `awm(H)` (the per-clause m off
  mr_of's facts, ⊕-hulled; unknown handler = [1,1]); rz_walk gained the two mirror arms;
  usage_call gained the `$loop$` ω-scale arm (do34). Pins in tests/mult_tests.ax; the
  freeze string held byte-identical; fixpoint re-blessed. Arc-1 quantity facet complete.
---

# The counted-interval usage semiring: gr[n] on binders, u·m under ceilings

Usage grades are today the three-point set {ghost, aff, lin} over a saturated
`U(min, max≤2)` algebra (`sat2`). The quantity facet of the one binder (VISION Arc 1)
needs real counted multiplicities — `gr[n]`, `gr[a..b]` — composed by a genuine
semiring, and the `u·m` law that scales a variable's usage by the multiplicity of the
computation using it (ADR-0008's composition clause; the soundness half is what makes
artex-52o6's `lin × ω` under-count fixable at all).

## Decision

### The algebra

U lifts to intervals `(lo, hi)`, `hi ∈ ℕ ∪ {ω}` (ω = the −1 sentinel, the ε
precedent): ⊗ (seq) = component add, ω-absorbing on hi; ⊕ (alt) = interval hull
(`usage_arms`' seen-guard stays — correct ⊥-avoidance); **· (scale)** =
`(lo·lo, hi⊠hi)` with **0 absorbing and ω saturating** (`0·ω = 0`, pinned as a test).
No star primitive — derivable as `·(0, ω)`; no in-walk unbounded construct exists
(loops hoist; the ⊕/ALam classes cover the rest). `sat2` dies; the verdict predicates
generalize (`hi ≤ n`, `lo ≥ n_lo`). **Sentinel discipline is test-pinned** (the
freeze is blind to it — no corpus case constructs ω or count ≥ 3): ω-propagation
through seq/alt/scale, `hi ≤ 1` rejecting hi=ω, lin-used-3× rejected, plus a grep
gate that `sat2` is dead in the production walk before any `hi ≤ n (n≥2)` predicate
exists. `unified.ax`'s standalone mirror updates in the same slice (artex-jwdx).

### The surface

One shared grade-span scanner serves `param_grade_at`, `param_type_head`, and
ADR-0126's op-prefix parser (one fragility class, one fix). `gr[n]`/`gr[a..b]` on
binders; slot-6 stores the **encoded interval** (keywords normalize into intervals at
parse — no string aliasing). Normalizations pinned: `gr[0..1] ≡ aff`, `gr[1] ≡ lin`,
`gr[0] ≡ ghost`. An op *named* `gr`/`ghost` (keyword followed by `(`) still parses as
an op name. grammar.js extends in the same slice (corpus-check gates); fmt untouched
(verified: `.` is outside its operator set). No token collision with the `s[a:b]`
slice surface (different bracket contexts, different interior tokens — verified).

### u·m, split by soundness direction

- **The precision half (this campaign)**: ALam under a *declared* fn-param grade —
  `f(g: gr[1] (fn …))` refines ALam's blanket `U(0,2)` by `m = [1,1]` — and ATry.
  **Provably accept-widening** (the critique's case analysis: today's blanket fails
  all three predicates whenever body usage > 0, so every currently-accepted program
  has zero graded usage under lambdas; scaling multiplies zero). Worked examples
  pinned: lin-in-gr[1]-lambda OK; same under gr[*] rejected.
- **The verdict-changing half = artex-52o6** (its own slice + critic + re-pins):
  AWith scaling over the **whole with-body** (not a suffix — the replay driver
  re-executes the region from the top, so a use *before* a multi-shot perform
  replays like one after). Closes the live `lin × ω` under-count. Hard-depends on
  ADR-0126 **S2** (ceilings bound nothing until realized ≤ ceiling is checked —
  probe p2b).

  **AMENDED 2026-08-07 (owner-signed; evidence in
  `docs/design/awith-scaling-decision.md`)**: m is NOT the ⊕-join of `@mc:`
  ceilings — the critic probe-proved that rule broken both directions. Ceilings
  bound *resumes per clause activation*; the scaled quantity is *body executions*,
  which equal 1 + resumes and **compound** under trail-replay (multiplicative in
  perform sites, exponential in nesting: measured 7 where the join claimed ≤2, 41
  nested); and the join scales `lin` lo to 0 on the bare-op tail fast path,
  rejecting linearity across the whole default gradient. The signed rule derives
  m **per installed clause** from checked, landed facts (`mr_of`'s realized
  `[lo, hi, tail-bit]`, ≤ ceiling by AX0027; skipping `$`-synthetic ops):
  not driver-reachable (no `@m:`, tail-bit = 1) → `[1,1]`; driver-reachable,
  realized hi = 0 (pure drop) → `[0,1]`; driver-reachable, realized hi ≥ 1 →
  `[realized-lo ≥ 1 ? 1 : 0, ω]`. m = the ⊕-hull over the handler's clauses;
  unknown handler → `[1,1]` gradual pass-through; perform-nothing bodies still
  scale (escape hatch: consume before the region; the diagnostic teaches it;
  refinement = artex-ds4e). ω is the trail-replay-honest bound — revisitable if
  first-class capture ever lands (the recorded continuation cliff). Riders on the
  slice: `AWithCap` gets the identical rule (directed performs drive the same
  replay), `rz_walk`'s two mirror arms, and artex-do34 (usage() blindness through
  `$loop$` helpers — same file, same algebra).

### The boundary, settled in writing

The ADR-0076 walk boundary stands: usage is a per-variable *family* with
aliasing-dependent leaf semantics (`usage_let`'s move/rebind mutates the alias set
mid-walk), and V's concat monoid cannot host eager min/max aggregation — so U does
not join the fused `[rowmap, ε, V]` walk. This ADR is the *vocabulary* rung of
ADR-0076's remaining work, not a walk merge. (Cited so future critics read
grade.ax's `grade_params`/`usage_let` instead of relitigating.)

## Slices

L1 (algebra freeze: ω-intervals behind the existing predicates; acceptance = the
grade_demo verdict string byte-identical — "ok ill ill ok ill ok ill ok ok ill | ok
ok ok" — plus the sentinel pin-set + the unified.ax mirror) → L2 (surface: scanner,
slot-6 encoding, normalization pins, grammar.js) → L3a (the precision half) →
L3b = artex-52o6 (after ADR-0126 S2; own critic; re-pins expected) → L4 optional
(unified.ax vocabulary rung proper). L1/L2 may interleave with ADR-0126's schedule
at the gate-holder's discretion; L3a needs L1+L2; L3b needs 0126-S2.

## Acceptance

The freeze string byte-identical; every sentinel pin green; gr[n] surfaces parse,
check, and normalize as pinned; lin-in-gr[1]-lambda accepts (the precision win,
previously rejected); 52o6's probe rejects post-L3b; fixpoint byte-for-byte per
slice; full gate green.
