<!-- fable-5 · 2026-08-07 · context: epic artex-0znw rung (e) — the first ε-graded law
     artifact, the project's stake in its confirmed-unoccupied research lane (MPP =ε
     judgments + Lawvere [0,∞]-enrichment + Gappa-style discharge + grade-carried ε;
     two verified novelty dossiers on the epic bead). Produced by the options brief
     docs/design/epsilon-artifact-options.md (whose §7 critique-findings section
     supersedes §§0–6 where they conflict) and one adversarial critic (probes
     /tmp/criteps, verdict ACCEPT-WITH-AMENDMENTS): checked the math and found the
     true worst case is EXACTLY 4uB (F1), verified all three side conditions live (F2),
     caught a live brief bug — no writable f32 customer exists today (F3), proved the
     "machine-checked 2nε" sentence UNSOUND over constant ε(B) (F4, the new fork),
     corrected the floor's spec to LNF-difference + forward-error recursion (F5), and
     rewrote fork 1's grounds from dev-box contingency to architecture (F11). The
     remaining forks (F4 + Q4/Q6/Q7) were walked 1-by-1 with the owner on 2026-08-07;
     all decisions recorded on bead artex-0znw ("RUNG (e) FORKS ALL DECIDED").
     Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-07 — e1 (ebd0ddd): the @ldefect: clause parse behind
  a total census freeze; e2 (ce13ba3): eps.ax — the native fp-floor (LNF + F5 error
  recursion, guarded i64 rationals with the 2^48 fence, exact binary32 RNE simulator,
  fixed-seed sampler + corner witness lanes) + the laws/ε-unit lines in fail_report; the
  floor derives assoc's 10uB+4u²B mechanically and proves the declared 12uB, too-tight
  declarations REFUTE with numpy-verified witnesses; e3 (b6d855f): gappa escalation
  absent-tolerant, serialization byte-pinned, floor bytes machine-state-independent
  (mock-validated both ways). Report-tier-only held: every check/emit byte frozen across
  all three slices. Rung (e) COMPLETE — the first grade-carried machine-checked ε-law.
  Known follow-ons on the bead: corner-lane (LNF-unequal) escalation; real-gappa grammar
  confirmation on a solver-bearing machine; fork 4B (rational D.ε) filed. ADR-0074
  carries the paired F4 corrective note, dated today.
---

# The first ε-law artifact: a proven `Monoid[f32]`-up-to-ε at the report tier

IEEE binary32 `⊕` is genuinely non-associative (`(2²⁴ ⊕ 1) ⊕ (−2²⁴) = 0` while
`2²⁴ ⊕ (1 ⊕ (−2²⁴)) = 1`), so the honest categorical statement is *a monoid up to ε*:
the associativity Defect bounded, machine-checked, and printed. Today's law machinery
answers only the exact-rational question (ADR-0072's "no rounding noise, so no δ") and
`ax verify` never mentions an instance at all. This ADR gives the ε question its first
landed home: an instance may declare, per law, `defect <= ε within B`; `ax verify`
proves, refutes, or honestly declines it; and the report states what was proved and by
which engine. No check-tier verdict and no runtime semantics change — the §6 census
argument of the brief, restated as pins below, proves it.

## Decision

### Engine: the native forward-error floor with Gappa escalation (1D + 1C)

The discharge engine is **1D — a native forward-error floor** in `verify.ax`'s
report-tier orbit, with **1C — a `gappa` subprocess escalation** riding behind it in
exactly the `lia.ax → smt.ax` shape, one gradient over (`discharge_smt`,
`smt.ax:92-97` is the pattern; absent → `undecided`, the `smt.ax:5` posture). The
grounds are **architectural, per critique F11 — not the dev box's solver absence**
(that is contingent on one apt install and must not drive architecture): (i) the
native decidable floor is the ADR-0046/0094 pattern and the ±-fragment IS decidable;
(ii) only a bound-*producing* engine feeds fork 2C's advisory line for free — z3
checks a given ε, it does not produce one; (iii) 1A (Real-sort QF_NRA) has a trust
base identical to 1D's while adding a serializer and an external dependency for zero
fragment coverage. **1B (Z3 QF_FP) is the named reserve complete-refuter** — the only
engine that is complete in principle over the machine operation — but the pin corpus
does not need it: the floor plus the sampling witness covers every pinned verdict (F6).

### The floor's spec (per critique F5)

A defect is a *difference of two expressions*, so per-node recursion alone cannot
bound it. The floor is two parts:

- **LNF equality/difference**, reusing `lk_lnf` (typeck.ax:1055-1073): algebraically
  equal sides short-circuit; algebraically-false laws refute via the LNF difference,
  no float search needed.
- **The forward-error recursion** over the ± fragment under the standard (1+δ) model:
  `E(fl(x±y)) = E(x) + E(y) + u·(M̃(x) + M̃(y))`, with `u = 2⁻²⁴` binary32's unit
  roundoff, interval magnitude `M̃` and accumulated error `E` computed per node.
  Walked on `assoc` it derives `10Bu + 4Bu² < 12uB` — the declared 12uB IS provable
  by the floor.

**The ±-fragment gate:** the floor refuses op bodies containing `×`/`÷` — verdict
`undecided`, escalate — and the refusal is pinned in both directions (the
`units.ax`/ADR-0072 rule: a checker must reject as well as accept). **The i64-rational
fence is named now:** exact-rational denominators reach `2⁴⁸` at depth 2 (~1.7e18,
just under i64); deeper rung-(c) expressions overflow i64 rationals.

**Verdicts are three-regime**, anchored on the recorded true-worst-case fact — the
assoc defect's true worst case is **exactly `4uB`** (empirical max `4.000·uB` at
B = 1024 with a concrete witness triple; exhaustively confirmed in toy binary formats
p=5 and p=6; a parity argument rules out ~6uB):

- declared ε ≥ `10Bu` + slack → `proved (native fp-floor)`;
- declared ε in `(4uB, 10Bu + slack]` → `undecided` — true but floor-unprovable, the
  band that defines exactly which declarations escalate (Gappa also shrinks only from
  above);
- declared ε ≤ `4uB` → `REFUTED` via a **sampling witness** — a 4uB witness triple is
  cheap (first ~300k random triples), and the REFUTED verdict prints it.

### Provenance: 2C — declared-normative, floor-computed advisory

The declared ε is normative and is what D.ε binds to; the floor's computed bound
prints as advisory (`tightest computed: …`) — the declared-vs-inferred split the
language already runs for effect rows (ADR-0089), the same posture one gradient over.
**Pin discipline per F10:** advisory figures in PINNED report bytes come from the
floor only — a Gappa-derived advisory would make pinned bytes machine-state-dependent.
2B's engine-drift objection does not resurrect through the advisory line.

### Attachment: 3A — per-law, per-instance, constant ε + declared box B

The clause lives on the law name inside the `instance` body:
`law assoc defect <= 0.000732421875 within 1024.0` — ε is a property of the triple
(law, carrier, op bodies): `assoc` for f32-`+` needs `12uB`, `assoc` for f32-`max` is
exactly 0, `lunit` for f32-`+` is 0 while `assoc` is not; any coarser attachment lies
about the exact ones. Recorded under sparse `@ldefect:S:Carrier` keys in the
`@iops:`/`@slaws:` tradition (`parse.ax:1080-1097` extended additively); an instance
with no clause gets no key and nothing changes for it at any tier. **ε is a constant
with a declared box B** (both in the clause), and **ε is spelled as a single decimal
literal** read through `dec_to_rat` (critique F9: exponent forms don't lex —
`7.324e-4` is AX0003 — and float-literal constant expressions type as Int, AX0006,
corroborated on bead artex-s6rm; `ax fmt` preserves spellings verbatim, pin-relevant).

### D.ε landing: 4A with the F12 wording — per-instance advisory only

D.ε stays an i64 count (`ug_mk`/`ug_eps`/`defect_reason` untouched in e1–e3). The
report's ε-unit line is **per-instance advisory with NO claim about any fn's ticks**:
*"the proven ε of this instance-law is X; fn-level defect ticks carry no unit until
the 4B reference lands."* No unqualified "one D.ε tick ≡ the proven ε(B)" claim
appears anywhere — that wording collides the moment two annotated instances with
different B share a unit. 4B (rational D.ε) is the filed check-tier follow-up.

### The F4 fork: per-application certification only; the 2nε fold sentence dies here

**This artifact certifies constant-ε per-application only.** The brief's §2d dream
sentence — an n-fold fold as "a machine-checked `2nε` statement" — is **deleted from
this artifact's claims as unsound over a constant ε(B) certificate**: a fold's partial
sums reach `nB`, outside the proved box, and the true order-dependent growth is
~`n²uB` sequential, ~`n·log n·uB` tree-shaped. The honest fold statement is
rung-(c)-gated on **linear `ε(B) = c·u·B` forms plus per-call box obligations**, named
as the follow-on, not landed. ADR-0074's paired corrective note (dated today) annotates
its own 2nε sentences with the same rider.

**The model/execution gap is stated (F3):** scalar f32 arithmetic is not in the typed
surface today — `fn add2(a: f32, b: f32) -> f32 { a + b }` does not typecheck
(AX0005) — and runtime float scalars are boxed F64 everywhere. The binary32
certificate upper-bounds F64 execution of ± expressions *a fortiori* (more accurate
roundings), so no unsoundness; but the ADR's example programs must be shapes that
actually typecheck — the i64 defect-composition probe is the landed precedent, and an
f32 CUSTOMER is rung-(c)-gated.

### The report shape and the side conditions

The `laws` line family lands **inside `fail_report`** (one report, one builder —
`llvm.ax:4089-4093`), **between the `failures` lines and the `refine` count** (Q4).
One line per ε-annotated instance-law, reproducing `fr_line`'s three-verdict
discipline verbatim: `proved (<engine>)` / `REFUTED (counterexample: a=…, b=…, c=…)` /
`undecided (<engine> gave up/absent)` — and the engine is named per proof, `native
fp-floor` vs `gappa`, exactly the way `refine` distinguishes `lia` from
`z3 escalation` (`llvm.ax:4093`, Q8). A unit with no `@ldefect:` key prints no `laws`
line.

The (1+δ) model's side conditions are recorded as **model-applicability checks the
floor pins**, not folklore: (i) Hauser's lemma (subnormal-exact addition, so `±` needs
no absolute-η term — verified live over 200k subnormal-sum pairs, F2) is a
per-operation-shape lemma; the ±-fragment gate is what stops a future `×` law from
silently reusing it; (ii) the overflow fence `B ≤ 2¹²⁵` (intermediates ≤ 2B, totals
≤ 3B); (iii) **NaN exclusion by the box** — `|a| ≤ B` is a real precondition — and
per F2 this dependency attaches to any max-ε=0 claim: f32 `max` is associative *given*
the box excludes NaN. The signed-zero wrinkle is absorbed by the metric
(`|lhs − rhs|` treats `−0.0` as distance 0; `fl(0.0 + a) = a` bit-identical for all
finite `a`, sole exception `0.0 ⊕ (−0.0) = +0.0`, |diff| = 0) and is pinned.

### `laws.ax` and the ε-unit

The data-level spike `laws.ax` (+ `laws_demo.ax`) is **KEPT and re-pointed as the
interpreter-tier illustration** (Q6) — its sampled holds-to-δ tier (δ = 0.01, N = 64)
now has a proving successor at the report tier, and its docstring points there;
ADR-0072's "fixed constants … named as open, not hidden" openness is closed by this
artifact. The ε-unit line stays **advisory-only until 4B** (Q7).

## Slices

Per the brief §4 as amended by §7, mirrors of the ADR-0129 N-slice discipline;
report-tier-only past the parse; each gated (`rebuild-native.sh` fixpoint gen2 == gen3
+ `ax-test.sh` + the re-bless rule), per-slice commits, queued behind the rung (a)
slices:

- **e1 — the clause parse + census freeze:** per-law `defect <= ε within B` (decimal-ε
  spelling) to sparse `@ldefect:S:Carrier` keys; every existing check/verify output
  byte-identical (the §1f corpus: `trait_tests.ax` incl. the AX0016 spellings,
  `laws_demo`, `unified_laws`, `grade_tests`, `defect_grade`); re-bless.
- **e2 — the native floor + the `laws` lines**, all three verdicts pinned: `proved
  (native fp-floor)` on `(+, 0.0)` at 12uB; `REFUTED` on the averaging instance (LNF
  difference); **REFUTED-at-too-tight** (e.g. declared `1·u·B` for `assoc`) via the
  sampler witness — the case that catches an analyzer that always says yes; the
  fragment-refusal pin both directions (×/÷ body → `undecided`, escalated); the `−0.0`
  pin (`lunit` at ε = 0 under both `0.0` and `−0.0` units).
- **e3 — the Gappa escalation**, absent-tolerant (`proved (gappa)` when present on the
  band the floor declines; `undecided (gappa gave up/absent)` otherwise; the floor's
  verdicts identical either way) + the F12-worded advisory line.

## Acceptance

The brief §6's pin obligations as amended by F10, plus the fixpoint/re-bless gate per
slice. Report-tier-only is *proven* by the §6 census argument: the new code is
reachable only from `axc_verify` (`llvm.ax:4095,4575`), never from check/emit — the
`smt.ax` fixpoint-neutrality argument restated per new function and verified by
call-graph inspection as ADR-0125 S2 did. Concretely: parse freeze (the existing law
corpus verdict- and diagnostic-byte-identical); report freeze (no `@ldefect:` key ⇒ no
`laws` line ⇒ every existing `ax verify` output byte-identical, the three §1e probe
outputs pinned verbatim); verdict-monotone report (no `laws` verdict changes verify's
exit code on a front-end-clean unit — annotated unit, engine absent, `undecided`,
exit 0); check-tier law verdicts unchanged (`check_instances` neither reads
`@ldefect:` nor changes gating — the f32 accept/refute pair pinned under a unit that
also carries the ε clause); D.ε arithmetic untouched (the AX0014 probe verbatim,
`adr0125_tests.ax` green — the fused-walk canary); engine-absence honesty pinned in
both machine states; advisory figures in pinned bytes floor-only (F10); suite green
throughout.
