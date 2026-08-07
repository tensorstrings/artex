# The first ε-artifact (rung e) — a proven `Monoid[f32]`-up-to-ε, the options brief

*A pre-ADR decision brief for epic `artex-0znw`, staircase rung (e): the project's first
ε-graded law artifact. Sibling of `polymorphic-data-types-options.md` and
`awith-scaling-decision.md`; input to the adversarial critic pass and then the owner's 1-by-1
walkthrough. Facts re-verified against source at HEAD `9dcfbb9`; every claim is anchored
file:line at that state, and every toolchain claim was probed live (`/tmp/eps0znw/*.ax`).
REPORT-TIER ONLY by charter: the artifact lives in `ax verify`'s report; no check-tier verdict
and no runtime semantics may change. This lane is the project's confirmed-unoccupied research
stake (two verified novelty dossiers, on the epic bead): MPP =ε judgments + Lawvere
[0,∞]-enrichment + Gappa-style discharge + grade-carried ε — no prior art fuses these; the
closest neighbor (Dahlqvist & Neves, MFPS 2023) deliberately keeps the semiring grade and the
quantale V separate, and the fusion is exactly Artex's contribution (ADR-0125 made "proof is
one more thing a grade carries" literally true; this rung makes the ε facet earn it).*

**Motivation, two sentences.** IEEE binary32 `⊕` is genuinely non-associative —
`(2²⁴ ⊕ 1) ⊕ (−2²⁴) = 0` while `2²⁴ ⊕ (1 ⊕ (−2²⁴)) = 1` — so "Monoid[f32]" as an exact
algebraic claim is false, and the honest categorical statement DL vocabulary needs (tree-sum
vs sequential-sum reduction orders, `2nε` accumulation bounds) is *a monoid up to ε*: the
associativity Defect bounded, machine-checked, and carried by the Grade (CONTEXT.md's
**Defect**/**Defect bound**, the coherence-ε the language was named around). Today's law
machinery deliberately answers only the *algebraic* question over exact rationals ("did the
author write an associative operation", ADR-0072's jv9.9 bullet — "no rounding noise, so no
δ") and names the IEEE-ε question "a separate numerical-stability grade": this rung is that
grade's first artifact, and the first stake in the research lane above.

---

## 0. What is on the table, what is already made, what is deferred

**On the table (this brief):** the ε-discharge engine (owner fork 1); law-DECLARED vs
law-INFERRED ε (owner fork 2); where the bound attaches and whether ε is a constant or a
function of the operand bound B (discovered fork 3); how the proven ε lands in D.ε given
D.ε's integer representation (discovered fork 4); the report line's shape.

**Already made, and this brief conforms to it:**
- The `structure`/`instance`/`law` surface and its check-tier discharge exist and stay
  untouched: `@structure:`/`@instance:S:Carrier` registration (`parse.ax:1025-1040`), law
  bodies under `@slaws:S` (`parse.ax:1080-1092`), instance op bodies under `@iops:S:Carrier`
  (`parse.ax:1094-1097`), the exact-linear LNF tier (`lk_lnf`, `typeck.ax:1055-1073`) and the
  exact-rational sampler for the nonlinear/float residue (`typeck.ax:1074-1173`, N=24, fixed
  seed `20260707`), fused in `inst_law_err`/`check_instances` (`typeck.ax:1176-1205`).
  Probed live: the lawful `instance Monoid[f32] { combine(a,b)=a+b unit()=0.0 }` checks `ok`;
  the averaging instance is `error[AX0016]: … violates law \`assoc\` (approx: sampled
  counterexample)`. The pin corpus is `compiler/selfhost/tests/trait_tests.ax:55-79`.
- The fused binder: one walk yields (R, ε, V) (ADR-0125, implemented S0–S3). D.ε is slot 1 of
  the grade value (`ugrade.ax:25,28`), ⊗ = `+` (`ug_seq`, `ugrade.ax:67`), ⊕ = `max`
  (`ug_alt`, `ugrade.ax:68`), a lambda's ε erases (`ugrade.ax:69`), a callee contributes its
  declared `@defect:` else its proven `@dbound:` ceiling else 0 (`ugrade.ax:133-136`).
- The defect surface and check: `defect k` / `defect <= k` on fns (`parse.ax:1470-1475`),
  bound decided by `defect_reason` reading `ug_eps(body_grade(..))` (`grade.ax:~260-268`).
  Probed live: `error[AX0014]: grade error in \`toomuch\`: defect bound exceeded: body
  accumulates 2 > declared defect <= 1`.
- The report-tier / check-tier split and the external-solver posture: `smt.ax` is
  fixpoint-neutral by construction — only `axc verify`'s report reaches it (`smt.ax:9-11`);
  solver absent → UNKNOWN, verify stays honest (`smt.ax:5,79-83`). The new ε discharge must
  ride this exact posture.
- Monomorphization stays rejected; erasure over the tagged value model (ADR-0129, and
  `polymorphic-data-types-options.md` §0). Nothing here needs a layout.

**Deferred (scope fences — not this decision):**
- **The dispatch half is rung (c).** Op signatures exist nowhere; `ub_defined` rejects op
  calls (the epic dossier, re-confirmed: `combine` is not callable from any fn body today).
  Consequence, stated honestly in §2d: the *automatic* flow "every call of `combine`
  contributes the instance's proven ε to the caller's D.ε" is rung-(c)-gated. The first
  artifact lands ε in D.ε through the existing fn-level `@defect:` channel, with the report
  supplying the proof that the declared unit is honest.
- Rational/real-valued D.ε in the *check* tier (fork 4's follow-up) — a check-tier
  representation change is out of charter for a report-tier slice.
- HKT laws (rung d), `Vec[T,N]` (b1), everything else on the staircase.

---

## 1. The landed-facts inventory (verified at HEAD, probed live)

**1a. `smt.ax`'s actual sort/logic surface — the honest wall CONFIRMED.** The dossier's claim
("no Real sort / forall / declare-fun natively in smt.ax today") is exactly right, verified
against the file: the serializer emits **only** `(declare-const <v> Int)` (`smt.ax:61`) and
**only** `(set-logic QF_NIA)` (`smt.ax:71`); validity is quantifier-free by negation
(`hyps ∧ ¬goal` UNSAT, `smt.ax:66-74`); terms are `int/var/add/sub/mul` only (`smt.ax:19-27`
— no division, no abs, no float anything); an `"unsupported"` pred weakens to `true`
(`smt.ax:39`). Grep over the whole selfhost: **zero** hits for `Real`, `QF_NRA`, `QF_FP`,
`declare-fun`, `forall`. The subprocess protocol is write-temp-file + `z3 -smt2` + first-token
parse (`smt.ax:85-91`); z3-absent → verdict 1 UNKNOWN (`smt.ax:79-83`). **Probed: neither
`z3` nor `gappa` is on PATH on this machine** — a nonlinear `where result >= 0` over `x*x`
reports `0 fn refinement(s) proved` (honest UNKNOWN) while the linear twin reports `1 …
proved`. Load-bearing for §3.1 and §4: today, only a *native* discharger can ever say
"proved" on the dev box.

**1b. The VC IR the report tier speaks.** `verify.ax:9-15`: `VTerm ::= ["int",n] | ["var",v]
| ["add"|"sub"|"mul",t,t]`; `VPred ::= ["cmp",op,t,t] | ["and"|"or",p,p]`; `VC ::= [hyps,
goal, modality, strength]`. Integer-valued, no division, no rounding vocabulary. Any ε
obligation either extends this IR (new term forms) or bypasses it with its own obligation
record — a real design point folded into fork 1.

**1c. D.ε's representation is an i64 count.** `ug_mk(rowmap, eps: i64, vs)`
(`ugrade.ax:25`); `defect_num` parses a bare integer literal (`parse.ax:3114-3116`); ADR-0074
names this openly ("Integers, not reals … a rational/float ε-metric … is a later rung").
The artifact's bound (≈ `12·2⁻²⁴·B`) is not an integer — this is discovered fork 4.

**1d. The law machinery's verdict is check-tier and ε-free.** `check_instances` runs at
`ax check` (gated to `i64`/`f32` carriers, `typeck.ax:1199`) and answers over exact rationals
— which is why `Monoid[f32]` under `+` is *accepted* today: rational `+` IS associative. The
machinery never states, computes, or checks any IEEE bound. The data-level spike engine
(`laws.ax`) has a sampled holds-to-δ tier (δ = 0.01, N = 64, F64 — `laws.ax:172,208`), but it
is a demo library, δ is a fixed constant with no rounding-model meaning, and "holds on 64
samples" is not a proof. ADR-0072's Consequences bullet pointing an ε-proof at "`vc.rs`'s
real-sorted `discharge_smt_real` path" is **stale** — `vc.rs` died with the Rust crate
(ADR-0099) and no `discharge_smt_real` exists anywhere in the tree (grep-verified). The
dossier already flagged this; re-confirmed here. **There is no landed home for a proven
ε-law today; this brief chooses one.**

**1e. What `ax verify` reports look like today** (probed live at HEAD):

```
$ ax verify p1.ax
ok
  failures   no un-declared Failure surface
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
```

Three line families total — per-fn `failures` lines, an optional `loopinv` count, the closing
`refine` count — built by `fail_report` (`llvm.ax:4089-4093`), per-fn lines by `fr_line`
(`llvm.ax:4063-4074`) with the three verdict spellings `provably fail-free …` / `CAN FAIL …`
/ `undecided (… lia UNKNOWN + z3 gave up/absent)`. Exit code 0 on a clean unit (probed).
**No law/instance line exists anywhere in the report today** — a unit full of instances
verifies with zero mention of them (probed on the lawful `Monoid[f32]`).

**1f. Census baseline.** The law surface's tracked corpus is exactly:
`compiler/selfhost/tests/trait_tests.ax` (the AX0016 pins, incl. the f32 accept/refute pair
at :71-79), `compiler/selfhost/laws.ax` + `laws_demo.ax` (data-level spike),
`compiler/examples/unified_laws.ax`. The defect-grade corpus: `grade_tests.ax` +
`compiler/examples/defect_grade.ax`. The selfhost compiler unit declares no `structure`, no
`instance`, no `defect` clause (sparse-key discipline, ADR-0074/ADR-0072 — grep-verified), so
every new sparse key is fixpoint-neutral for the compiler's own build; the *source* edits to
`parse.ax`/`llvm.ax`/`verify.ax` change `gen2.ll` bytes as any selfhost edit does — ordinary
re-bless, not a semantic flip.

---

## 2. The target artifact, stated precisely

**2a. What the user writes** (surface sketch; exact spelling is critic territory, the *shape*
is the decision — fork 3 fixes the attachment point assumed here):

```
structure Monoid {
    combine(a, b)
    unit()
    law assoc: combine(combine(a, b), c) == combine(a, combine(b, c))
    law lunit: combine(unit(), a) == a
    law runit: combine(a, unit()) == a
}
instance Monoid[f32] {
    combine(a, b) = a + b
    unit() = 0.0
    law assoc defect <= 0.000732421875 within 1024.0   -- ε = 12·2⁻²⁴·B at B = 2¹⁰ (spelling: Q5)
}
```

i.e. an instance body may attach, per law, a declared ε and an operand box `within B`
(sugar for the precondition `|a|,|b|,|c| ≤ B`, every law variable), recorded under a sparse
key `@ldefect:S:Carrier -> [[lawname, ε, B], ..]` in the `@iops:`/`@slaws:` tradition
(`parse.ax:1080-1097` is the pattern to extend). The ε literal spelling above (mantissa +
binary exponent) is one candidate; a decimal float literal through `dec_to_rat`
(`typeck.ax:1106`) is another — critic question 5. An instance with no ε clause gets no key:
nothing changes for it, at any tier.

**2b. The obligation generated** (report tier only). For the annotated law, with `fl` the
IEEE binary32 round-to-nearest evaluation of the instance's op bodies:

```
∀ a b c ∈ 𝔽₃₂,  |a| ≤ B ∧ |b| ≤ B ∧ |c| ≤ B
    ⟹  | fl(fl(a+b)+c) − fl(a+fl(b+c)) |  ≤  ε
```

The ε model is **worst-case rounding under the standard model**: `fl(x+y) = (x+y)(1+δ)`,
`|δ| ≤ u`, with `u = 2⁻²⁴` binary32's unit roundoff (machine epsilon between consecutive
floats near 1 is `2⁻²³ = 2u` — the "2⁻²³-style" figure; the brief uses `u` throughout and
names both to kill the off-by-one folklore). Three honest side conditions the model needs,
each cheap: (i) **finiteness** — `|a| ≤ B` excludes NaN/Inf by making the comparison a real
precondition; (ii) **no overflow** — intermediate sums are ≤ 2B, totals ≤ 3B, so any
`B ≤ 2¹²⁵` is safely inside range; (iii) **no underflow term** — binary32 addition whose
exact sum is subnormal is *exact* (Hauser's lemma), so `⊕` needs no absolute-η term, which is
what makes the clean relative model sound for this artifact specifically (a future `×` law
would need η). Derivation of the honest hand bound: each side differs from the exact
`a+b+c` by ≤ `|partial|·u + |total|·u(1+u)` ≤ `2Bu + 3Bu(1+u)` = `5Bu + O(u²)`; the two
sides differ by ≤ `10Bu + O(u²)`; the declared safe constant **ε(B) = 12·u·B** absorbs the
second-order term with slack. Gappa certifies a tighter constant for the same fixed
expression; the declared-vs-certified gap is exactly fork 2's territory. The `lunit`/`runit`
laws are the degenerate delight: `fl(0.0 + a) = a` exactly for every finite `a` (one rounding
of an exact sum), so their honest ε is **0** — and the metric statement `|lhs − rhs| ≤ 0`
even absorbs the signed-zero wrinkle (`0.0 ⊕ (−0.0) = +0.0 ≠ −0.0` bitwise, distance 0)
that an exact `==` law would trip on. The artifact's headline is `assoc`; the unit laws
riding along at ε = 0 demonstrate the judgment degrades to the exact one.

**2c. What the verify report prints** (new `laws` line family in `fail_report`, between
`failures` and `refine`, one line per ε-annotated instance-law; the three-verdict discipline
of `fr_line` reproduced exactly):

```
$ ax verify monoid_f32.ax
ok
  failures   no un-declared Failure surface
  laws       instance Monoid[f32]: `assoc` holds to ε ≤ 12·2⁻²⁴·B (B = 1024) — proved (native fp-floor)
  laws       instance Monoid[f32]: `lunit` holds to ε ≤ 0 (B = 1024) — proved (native fp-floor)
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
```

Verdicts: `proved (<engine>)` / `REFUTED (counterexample: a=…, b=…, c=…)` / `undecided
(<engine> gave up/absent)` — the smt.ax posture (`smt.ax:5`), so a machine without the
escalation engine still verifies honestly. A unit with no `@ldefect:` key prints no `laws`
line: every existing verify output stays byte-identical (the census pin, §6).

**2d. Where D.ε carries it afterward.** The Defect channel is `ug_eps` — slot 1 of the fused
grade (`ugrade.ax:25,28`), fed by fn-level `@defect:` contributions and composed `+`/`max`
(§1c anchors). Because op calls don't exist until rung (c) (§0 fence), the first artifact's
landing is: **the proven instance-law ε becomes the certified unit of the existing integer
D.ε.** Concretely, a reduction kernel written today as
`fn add2(a: f32, b: f32) -> f32 defect 1 { a + b }` with a caller declaring
`defect <= 2` composes in the quantale already (probed, §0); what is new is that the verify
report can now *justify* the unit — one D.ε tick ≡ the proven ε(B) of `Monoid[f32].assoc` —
so `defect <= 2n` on an n-fold fold is a machine-checked `2nε` statement (ADR-0074's dream
sentence) rather than a count of unexplained ticks. The report-tier realization: a `laws`
sub-line `ε-unit: 1 defect ≡ 12·2⁻²⁴·B — n-bounded bodies inherit n·ε` (spelling open,
critic question 7). The rung-(c) follow-on — call sites of `combine` contributing the
instance ε automatically, report-locally synthesized `@defect:` keys — is named as the
designed next slice, not landed here.

---

## 3. The decision forks

### Fork 1 (owner, from the epic): the ε-discharge engine

Four genuinely distinct options (the epic named three; 1D fell out of the probe findings).

**1A — standard-model Real-sort extension of `smt.ax` (QF_NRA + explicit δ's).** Extend the
serializer with a Real sort and encode the obligation quantifier-free: real variables
`a,b,c,δ₁..δ₄`, hypotheses `|δᵢ| ≤ u` and the box, goal
`|((a+b)(1+δ₁)+c)(1+δ₂) − (a+(b+c)(1+δ₃))(1+δ₄)| ≤ ε` negated; unsat ⇒ proved.
- *Soundness:* the (1+δ) model is a sound abstraction of RN binary32 **given** §2b's side
  conditions (Hauser for underflow, the B ≤ 2¹²⁵ overflow fence) — the trust base grows by a
  *paper lemma the compiler does not check*, stated per-obligation as hypotheses. Sound but
  incomplete (over-approximation: may fail to prove a true tight bound; can never falsely prove).
- *Cost:* the smallest delta over what exists — `smt.ax`'s serializer gains
  `declare-const … Real`, `QF_NRA`, division-free abs-encoding (~the size of the existing
  Int serializer, `smt.ax:16-75`); the VC IR (§1b) gains real-literal and abs forms or the
  obligation bypasses it with its own record.
- *Trade-off:* one engine, already the report tier's escalation solver, z3's nlsat eats this
  size of QF_NRA easily. But **z3 is absent on the dev machine (probed)**: shipped alone,
  every `laws` line reads `undecided` today. And the numerical-analysis burden (deriving the
  δ-expansion per law shape) lives in VC generation, in the compiler, hand-derived.

**1B — Z3 FP theory (QF_FP).** Encode `⊕` as `fp.add RNE` over `(_ FloatingPoint 8 24)`; the
obligation is *literally* about the machine operation — zero model gap, no side conditions,
complete in principle.
- *Trade-off:* bit-blasting blowup — a negated-∃ over three 32-bit FP variables with four
  additions and an ε comparison (which itself needs `fp.to_real` or an FP-encoded ε, i.e. a
  non-standard mixed logic) is exactly the query family with well-known timeout cliffs;
  "sound and complete in principle, `undecided (z3 gave up)` in practice" is a real risk for
  the headline artifact. Largest serializer work (FP sorts, rounding modes, the mixed
  comparison). Same absent-solver problem as 1A. Its honest role: the *refutation* engine —
  `sat` hands back a concrete witness triple, which the REFUTED verdict wants.

**1C — Gappa-style certificates (subprocess, the smt.ax posture).** Shell `gappa` with the
fixed expression, the box, and the claimed bound; gappa's interval + rounding-error engine is
purpose-built for exactly this obligation family and *also produces the tightest bound
itself* (which is what fork 2B needs).
- *Trade-off:* a **new trusted external binary** and its input language; gappa emits
  Coq-checkable certificates but nothing native checks them — the honest posture is
  "trusted like z3" now, with a `proofck.ax`-checked certificate form as the named ADR-0054
  seam later. Toolchain dependency (absent → `undecided`, precedented at `smt.ax:5`; also
  absent on the dev machine, probed). Per CLAUDE.md's transitional rule this is fine — the
  solver stays external like clang/z3 (ADR-0046's split: the search stays native/external,
  the check can be Artex) — but it is a *second* external prover where 1A reuses the first.

**1D — a native forward-error floor (the `lia.ax` move, discovered).** For the fragment this
artifact actually needs — `+`/`−` expressions over box-bounded variables under the (1+δ)
model — the worst-case bound is *computable by structural recursion* (interval magnitude +
accumulated relative-error coefficient per node; the textbook forward error analysis Gappa
automates, restricted to the linear fragment). Implement it in Artex, in `verify.ax`'s
report-tier orbit: ~`lia.ax`-scale, Z3-free, Gappa-free, decidable, and **the only option
that can print `proved` on the dev machine today** (§1a probe).
- *Soundness:* same paper-lemma trust base as 1A (the model), plus the analyzer's own code —
  native, testable, pinned, in the honest-floor tradition (ADR-0046/0094: the L1 floor is a
  native Fourier–Motzkin nobody outsources).
- *Bonus:* it *computes* the bound, not just checks one — it is simultaneously fork 2's
  inference engine for free, and its check is `computed-ε ≤ declared-ε`, a one-line
  comparison.
- *Limit:* the linear-± fragment only (a `×` law or a division falls off the floor — exactly
  the shape `lia → smt` escalation already handles for refinements, `smt.ax:92-97`).

### Fork 2 (owner, from the epic): law-DECLARED vs law-INFERRED ε

**2A — declared.** The instance states ε (and B); the engine checks. Spec burden on the
author (folklore constants or hand analysis — the `12·u·B` of §2b is derivable but not
obvious); matches every existing bound surface in the language (`@dbound:`, `where`,
`@fpre:` — Artex's grades are declared ceilings, checked); gives D.ε a *stable* number to
compose (a proven declared ceiling composes soundly — ADR-0074's "bounded callees contribute
their ceiling"); diagnostics name the violated declaration.

**2B — inferred.** The engine (Gappa, or 1D's native floor) computes the tightest ε it can;
the report states it; D.ε would carry the inferred value. Zero spec burden — but the number
is engine-derived: loose under interval blowup, **unstable across engine versions** (a report
whose figures drift when gappa upgrades), and composition-hostile (downstream `defect <= 2n`
declarations would chase a moving unit). Requires a bound-*producing* engine (rules out 1A/1B
alone — z3 checks a given ε; producing one via binary-searched queries is possible but ugly
and slow).

**2C — declare-check + infer-advise (recommended shape).** Declared ε is normative and is
what D.ε's unit binds to; when the engine produces a bound anyway (1C and 1D both do), the
report prints it as advisory: `(tightest computed: 10.0000004·2⁻²⁴·B)`. This is precisely the
declared-vs-inferred split the language already runs for effect rows (`@row:` checked against
the inferred row, ADR-0089) — the same posture, one gradient over.

### Fork 3 (discovered): where the bound attaches, and ε's shape

**3A — per-law, per-instance (recommended).** The ε clause lives on the law name inside the
`instance` body (§2a's sketch). Right granularity by the evidence: ε is a property of the
*triple* (law, carrier, op bodies) — `assoc` for f32-`+` needs `12uB`; `assoc` for f32-`max`
is exactly 0 (max is associative on floats); `lunit` for f32-`+` is 0 while `assoc` is not.
Any coarser attachment forces the max over laws and lies about the exact ones.
**3B — on the op** (`combine … defect ε`): matches the fn-level `@defect:` precedent but
conflates two different quantities — an op's *own* per-application rounding contribution vs a
*law's* coherence defect (the associativity defect is a property of a composite expression,
not of one application). Rejected for the law artifact; the op-level number returns naturally
at rung (c) as the derived per-call D.ε contribution.
**3C — on the structure** (a `MonoidUpTo[ε]` family): needs value-parameterized structures —
rung-(d) machinery for a rung-(e) artifact. Rejected for now, named as where the
Lawvere-enrichment story eventually wants to go (ε-indexed structure families are the
[0,∞]-enriched presentation).
**ε's shape:** first artifact = a **constant ε with a declared box B** (both in the clause) —
minimal, decidable, and the D.ε unit story (§2d) needs a constant. The growth path is the
linear form `ε(B) = c·u·B` as a first-class term (the dim-term/LNF culture fits it —
`dt_subst`-style substitution of B), named, not landed.

### Fork 4 (discovered): the D.ε representation gap

D.ε is an i64 count (§1c) and the proven ε is `12·2⁻²⁴·B` — not representable. Options:
**4A — ε-units convention (recommended for this slice).** D.ε keeps counting integers; the
artifact defines the unit: 1 tick ≡ the proven ε(B) of the named instance-law, stated on the
report's `laws` line (§2d). Zero representation change, report-tier-only holds by
construction; the weakness — unit confusion across two instances with different B in one unit
— is real and is critic question 7.
**4B — widen D.ε to an exact rational.** The machinery exists (`rmk`/`radd`/`req`,
`typeck.ax:1082-1105`) and `+`/`max`/`≤` are rational-exact — but `ug_mk`'s slot is
check-tier load-bearing (every `body_grade` caller; ADR-0125's pin surface), making this a
check-tier change: **out of charter for rung (e)**, filed as the named follow-up slice
(ADR-0074's own "later rung" sentence, now with a concrete customer).
**4C — a report-local rational accumulator** (a verify-side ε walk): rejected — ADR-0125
just killed the twin-walk pattern at real cost (the O(n²) report, `llvm.ax:4060-4062`);
re-introducing a structural twin for ε would fork the walk the epic's own naming claims is
unified.

---

## 4. Recommendation

**Engine (fork 1): 1D as the floor, 1C as the escalation — the `lia.ax → smt.ax` shape
reproduced one gradient over.** The native forward-error floor discharges the entire first
artifact (±-fragment laws, constant ε, declared B) Z3-free and Gappa-free — decisive given
the probe fact that *no external solver exists on the dev machine* (§1a): 1A/1B/1C shipped
alone produce a headline artifact that reports `undecided` everywhere it runs. Gappa rides
behind it exactly as z3 rides behind lia (`discharge_smt`, `smt.ax:92-97`): the floor's
UNKNOWN (nonlinear op bodies, tight-constant claims below the floor's slack) escalates to the
subprocess when present, `undecided` when absent — and Gappa's bound-producing nature is what
upgrades fork 2's advisory line from "recomputed by the same floor" to "independently
certified, tighter". 1B (QF_FP) is kept in reserve as the refutation engine — a
counterexample-witness lane, not the proof lane — and 1A is subsumed: if the Real-sort
serializer is ever wanted, it is a small addition, but nothing in this artifact requires it.
This is also the fusion-lane-honest choice: the research claim is *grade-carried ε with
Gappa-style discharge*, and 1D **is** Gappa-style discharge (forward interval/rounding
analysis) natively owned, with actual-Gappa as the certified escalation.

**ε provenance (fork 2): 2C** — declared-normative (the grade composes a stable ceiling; the
language's uniform posture) with the floor's computed bound printed as advisory.
**Attachment (fork 3): 3A**, constant ε + declared B, `ε(B)` linear forms named as growth.
**D.ε landing (fork 4): 4A** now, 4B filed as the check-tier follow-up.

Slice shape (mirrors the ADR-0129 N-slice discipline): (e1) parse the per-law ε clause to
sparse `@ldefect:` keys + census freeze (every existing check/verify output byte-identical;
re-bless); (e2) the native floor + the `laws` report lines with all three verdicts pinned
(proved / REFUTED with witness / undecided-when-out-of-fragment); (e3) the Gappa subprocess
escalation behind the floor, absent-tolerant, + the ε-unit line tying D.ε ticks to the proven
bound. Each slice report-tier-only past the parse, each gated on `rebuild-native.sh` +
`ax-test.sh`.

---

## 5. Open questions for the critic

1. **The floor's soundness pin.** 1D's analyzer is trusted code: what is its refutation
   discipline (both-directions testing, the `units.ax`/ADR-0072 rule that a checker must
   reject as well as accept)? Propose: pin `proved` on `(+, 0.0)` at `12uB`, `REFUTED` on the
   averaging instance, **and** `REFUTED` on a *too-tight* declared ε (e.g. `1·u·B` for
   `assoc`) — the case that catches an analyzer that always says yes. Does the floor need a
   witness-construction path for REFUTED, or does it lean on 1B/sampling for witnesses?
2. **The (1+δ) side conditions as hypotheses.** Hauser (no-underflow-term) and the overflow
   fence are per-*operation-shape* lemmas — where are they recorded so a future `×` law
   cannot silently reuse the `+`-only model? Propose: the floor refuses op bodies outside
   `+/−` (UNKNOWN → escalation), and the model's applicability check is itself pinned.
3. **Signed zero and the metric.** §2b claims `|lhs − rhs|` absorbs `−0.0`; confirm the
   floor's abs/compare treats `−0.0` distance-0 and that `unit() = 0.0` vs a hypothetical
   `−0.0` unit both prove `lunit` at ε = 0.
4. **Report grammar.** Does the `laws` family belong inside `fail_report` (one report, one
   builder — `llvm.ax:4089-4093`) or as a sibling section? Ordering, and: should an
   ε-annotated instance whose law is *exactly* provable print ε ≤ 0 or defer to the exact
   check-tier verdict already given at AX0016-time?
5. **The ε literal.** `2⁻²⁴`-scale constants in surface syntax: decimal (`0.000732421875`),
   mantissa-exponent, or a `ulp`/`eps32` builtin term? The decimal-to-rational reader exists
   (`dec_to_rat`, `typeck.ax:1106`); a binary-exponent form avoids unreadable decimals.
   Probe what `ax fmt` does to each candidate.
6. **`laws.ax`'s fate.** The data-level spike's sampled holds-to-δ tier (δ=0.01, N=64) now
   has a proving successor — does the demo retire, re-point at the report tier, or stay as
   the interpreter-tier illustration? (ADR-0072's δ was named "fixed constants … named as
   open, not hidden" — this artifact closes that openness; the ADR wants a follow-up note.)
7. **The ε-unit collision.** 4A's unit is per-(instance, law, B): two annotated instances in
   one unit give two units, and a fn-level `defect k` names neither. Is the unit line
   per-instance advisory only (this slice's honest scope), or does `defect` grow an optional
   unit reference now? (Draft: advisory only; the reference rides fork 4B's follow-up.)
8. **Escalation trust text.** When gappa proves what the floor could not, the report says
   `proved (gappa)` — should the report distinguish native-floor proofs from
   external-trust proofs the way `refine` distinguishes `lia` from `z3 escalation`
   (`llvm.ax:4093`)? (Draft: yes, verbatim that pattern.)
9. **Dev-box reality.** Neither z3 nor gappa is installed (§1a). Does the slice add a CI/dev
   dependency note, or is the floor-only posture the supported default with escalation as
   opt-in richness? What does `ax verify` print on the *epic's own headline example* on a
   bare machine — confirm it is `proved (native fp-floor)`, not `undecided`, before the
   artifact is announced as the lane's first stake.

---

## 6. The census / pin obligation (report-tier-only, proven)

**Zero check-tier or runtime verdicts may flip.** What pins prove it:

- **Parse freeze:** the only check-tier-visible change is the `@ldefect:` clause parse.
  Sparse-key discipline: a unit without the clause takes the existing `law`/`op` scan paths
  byte-identically (`parse.ax:1080-1097` extended additively). Pin: the whole existing law
  corpus (§1f — `trait_tests.ax` incl. AX0016 spellings, `laws_demo`, `unified_laws`,
  `grade_tests`, `defect_grade`) verdict- and diagnostic-byte-identical; plus the standard
  fixpoint gate (`rebuild-native.sh`, gen2 == gen3) with the re-bless rule per slice.
- **Report freeze:** a unit with no `@ldefect:` key prints no `laws` line — every existing
  `ax verify` output byte-identical (pin the three §1e probe outputs verbatim). The new code
  is reachable only from `axc_verify` (`llvm.ax:4095,4575`), never from check/emit — the
  `smt.ax` fixpoint-neutrality argument (`smt.ax:9-11`), restated per new function and
  verified by call-graph inspection as ADR-0125 S2 did for the Z3-freedom split.
- **Verdict-monotone report:** the `laws` line's three verdicts must never change `verify`'s
  exit code on a front-end-clean unit (pin: annotated unit, engine absent → `undecided`,
  exit 0 — probed baseline: exit 0 today).
- **Check-tier law verdicts unchanged:** the exact/rational discharge (`check_instances`)
  neither reads `@ldefect:` nor changes gating (`typeck.ax:1199`) — pin the f32
  accept/refute pair (`trait_tests.ax:71-79`) under a unit that *also* carries the ε clause.
- **D.ε arithmetic untouched:** `ug_mk`/`ug_eps`/`defect_reason` unmodified in slices e1–e3
  (fork 4A) — pin the AX0014 probe output verbatim, and `adr0125_tests.ax` stays green
  (the fused-walk pins are the canary that no ε plumbing leaked into the walk).
- **Engine-absence honesty:** pin both directions on a machine-state basis the way `smt.ax`'s
  posture is worded — gappa present ⇒ `proved (gappa)` on the escalation case; absent ⇒
  `undecided (gappa gave up/absent)`; the floor's verdicts identical either way.

*Decision needed: the four forks — engine (1A/1B/1C/1D, recommended 1D+1C), declared vs
inferred ε (recommended 2C), attachment + ε shape (recommended 3A, constant ε with declared
B), D.ε landing (recommended 4A now / 4B filed) — walked 1-by-1 with the probe outputs.*

---

## 7. The critic's findings (2026-08-07, probes `/tmp/criteps/*`) — VERDICT: accept-with-amendments

Where this section contradicts §§0–6, this section wins.

**F1 — the math checked, and the true worst case is EXACTLY 4uB.** §2b's derivation is
sound; the declared `12uB` is sound (valid iff `u ≤ 1/3`, trivially true). But the TRUE
worst case of the assoc defect is exactly `4uB`: empirical max `0.000244140625` =
`4.000·uB` at B = 1024 (witness triple `a = -130.60675048828125`,
`b = -931.0770263671875`, `c = -690.1576538085938`), exhaustively confirmed in toy binary
formats p=5 and p=6 (worst exactly `4uB` in both); a parity argument shows ~`6uB` is
unattainable. Consequence: the band `(4uB, ~10Bu]` is **true but floor-unprovable** — it
defines exactly which declared ε's escalate.

**F2 — the side conditions all verified.** Hauser: zero violations over 200k subnormal-sum
pairs. The overflow fence is sound (conservative). `fl(0.0 + a) = a` bit-identical for all
finite `a` including subnormals, sole exception `0.0 + (−0.0) = +0.0` (|diff| = 0, absorbed
by the metric exactly as §2b claimed). f32 `max` IS associative — **given** the box
excludes NaN; that dependency must be attached to any ε = 0 claim for `max`.

**F3 — LIVE BRIEF BUG in §2d.** The example
`fn add2(a: f32, b: f32) -> f32 defect 1 { a + b }` does NOT typecheck (AX0005: f32 + f32)
— scalar f32 arithmetic is not in the typed surface; runtime float scalars are boxed F64
everywhere; the composition example actually probed in §0 was i64. §2d must state the
model/execution gap: the binary32 certificate upper-bounds F64 execution of ± expressions
a fortiori (more accurate roundings), so no unsoundness — but **no writable f32 customer
exists today**.

**F4 — DESIGN BUG: the "machine-checked 2nε statement" over constant ε(B) is UNSOUND.**
An n-fold fold's partial sums reach `nB`, outside the proved box; the true sequential
error is ~`n²uB`. The first artifact is honest as **per-application certification only**;
§2d's dream sentence needs `ε(B) = c·u·B` linear forms plus per-call box obligations
(rung c). This opens a **new owner fork**: keep constant ε and delete the `2nε` sentence
until rung (c), or pull linear `ε(B)` into this slice.

**F5 — the floor's spec, corrected.** Per-node recursion alone cannot bound a defect
(a defect is a *difference of two expressions*); the floor = LNF equality/difference
(reusing `lk_lnf`, typeck.ax:1055-1073) + the forward-error recursion
`E(fl(x±y)) = E(x) + E(y) + u·(M̃(x) + M̃(y))`. Walked on assoc it derives
`10Bu + 4Bu² < 12uB` — so the declared 12 IS provable by the floor (no self-refutation).
Hazard: exact-rational denominators reach `2⁴⁸` at depth 2 (~1.7e18, just under i64) —
deeper rung-(c) expressions overflow i64 rationals; the fence is named now.

**F6 — the verdict structure is three-regime.** Declared ≥ `10Bu` + slack → `proved
(native fp-floor)`. Declared in `(4uB, 10Bu + slack)` → `undecided`, escalate (Gappa also
shrinks only from above). Declared ≤ `4uB` → **REFUTED via a SAMPLING witness** — a 4uB
witness triple is cheap (found in the first 300k random triples). Algebraically-false laws
refute via LNF-difference, no float search needed. 1B/QF_FP stays the only *complete*
refuter, but the pin corpus doesn't need it.

**F7 — anchors and environment.** All file:line anchors in §§1–6 verified zero-drift. CI
installs neither z3 nor gappa (ci.yml grep) — strengthens Q9. Minor: `combine` being
uncallable manifests as AX0004 "unbound fn", not an `ub_defined` spelling.

**F8 — probes reproduce §1e byte-exact.** Caveat: the "linear twin proves" claim is
body-shape-dependent — bare-expression refined bodies report 0 proved (filed as bead
artex-gjg2).

**F9 — Q5 SETTLED: single decimal literal via `dec_to_rat`.** Exponent forms don't lex
(`7.324e-4` → AX0003); float-literal constant expressions type as Int → AX0006
(corroborated on bead artex-s6rm). `ax fmt` preserves spellings verbatim including
non-normalized trailing zeros — pin-relevant.

**F10 — fork-2C pin discipline.** Advisory figures in PINNED report bytes must come from
the floor only — a Gappa-derived advisory makes pinned bytes machine-state-dependent.
D.ε binds the *declared* value; 2B's drift objection does not resurrect through the
advisory line.

**F11 — fork-1 reasoning REWRITTEN.** "z3 absent on the dev box" is contingent (one apt
install) and must not drive architecture. The load-bearing grounds for 1D: (i) the native
decidable floor is the ADR-0046/0094 pattern and the fragment IS decidable; (ii) only a
bound-PRODUCING engine gives fork 2C its advisory for free; (iii) 1A's trust base is
identical to 1D's while adding a serializer + an external dependency for zero coverage.
1B's reserve-refuter role stands as drafted.

**F12 — fork-4A collision fixed by wording.** The unit line is per-instance advisory with
NO claim about any fn's ticks: "the proven ε of this instance-law is X; fn-level defect
ticks carry no unit until fork 4B's reference lands" — replacing §2d's unqualified "one
D.ε tick ≡ the proven ε(B)".

**Settled by evidence (no walkthrough time needed):** fork 1 = 1D+1C (on F11's
architectural grounds, not dev-box contingency); fork 2 = 2C (+ F10's pin discipline);
fork 4 = 4A (+ F12's wording); Q1 refutation = floor + sampler (F6); Q2 = pin the
fragment refusal both directions; Q3 = pinned incl. `−0.0`; Q5 = decimal literal (F9);
Q8 = verbatim the lia/z3 pattern; Q9 = floor-only is THE supported posture (F7).

**Genuinely the owner's:** Q4 (the `laws` family inside `fail_report` vs a sibling
section — the critic leans inside); Q6 (the `laws.ax` demo's fate); Q7 timing
(advisory-only now, reference at 4B); and the NEW F4 fork (constant-ε honest scope vs
linear-`ε(B)` headline).

*Amended decision line: the four original forks are resolved by evidence; decision needed
= the F4 fork + Q4/Q6/Q7, walked with the owner.*

---

## DECIDED (2026-08-07, owner walkthroughs done; ratified as ADR-0131) — append-only

All forks closed, owner-signed today; recorded on bead `artex-0znw` ("RUNG (e) FORKS ALL
DECIDED (2026-08-07)"). Ratifying ADR: `docs/adr/0131-first-epsilon-law-artifact.md`.

- **Fork 1 (engine) = 1D + 1C**: the native forward-error floor with the Gappa subprocess
  escalation — the `lia → smt` shape one gradient over — on **F11's architectural
  grounds** (native decidable floor is the ADR-0046/0094 pattern; only a bound-producing
  engine feeds the 2C advisory; 1A adds a dependency for zero fragment coverage), NOT
  dev-box solver absence. **1B/QF_FP is the named reserve complete-refuter**; the floor +
  sampling witness covers the pin corpus (F6). The floor's spec is F5's: LNF
  equality/difference (reusing `lk_lnf`) + the forward-error recursion
  `E(fl(x±y)) = E(x) + E(y) + u·(M̃(x) + M̃(y))`; the ±-fragment gate pinned both
  directions; the i64-rational 2⁴⁸-denominator fence named; three-regime verdicts
  anchored on the exactly-4uB true worst case (F1).
- **Fork 2 (provenance) = 2C**: declared ε normative (D.ε binds the declared value), the
  floor's computed bound printed as advisory — with **F10's pin discipline**: advisory
  figures in pinned report bytes come from the floor only.
- **Fork 3 (attachment) = 3A**: per-law-per-instance `defect <= ε within B`, **constant
  ε + declared box B**, sparse `@ldefect:S:Carrier` keys; ε spelled as a **single decimal
  literal** via `dec_to_rat` (Q5 per F9).
- **Fork 4 (D.ε landing) = 4A with F12's wording**: the ε-unit line is per-instance
  advisory only — "the proven ε of this instance-law is X; fn-level defect ticks carry no
  unit until the 4B reference lands"; no unqualified tick≡ε claim anywhere. 4B stays the
  filed check-tier follow-up.
- **The F4 fork = constant-ε per-application certification ONLY, with riders**: §2d's
  "machine-checked 2nε" fold sentence is **deleted from the artifact's claims** (unsound
  over constant ε(B): fold partials reach nB outside the box; true growth ~n²uB
  sequential, ~n·log n·uB tree); linear `ε(B) = c·u·B` forms + per-call box obligations
  are the named rung-(c) follow-on. Report wording stays per-application. **ADR-0074
  received its dated corrective note today** (the owner-directed rider annotating its own
  2nε sentences).
- **Q4**: the `laws` line family lands **inside `fail_report`**, between `failures` and
  `refine`.
- **Q6**: `laws.ax` is **kept and re-pointed** as the interpreter-tier illustration.
- **Q7**: ε-unit **advisory-only** until 4B.
- (Settled-by-evidence items stand as §7 recorded them: Q1 = floor + sampler refutation;
  Q2 = fragment refusal pinned both ways; Q3 = `−0.0` pinned; Q8 = the lia/z3 engine-name
  pattern verbatim; Q9 = floor-only is THE supported posture.)

Slices e1/e2/e3 and the acceptance pin-set are as ADR-0131 states them (this brief's §4/§6
as amended by §7). Implementation is queued behind the rung (a) slices (gate-holder
conflict noted on the bead).
