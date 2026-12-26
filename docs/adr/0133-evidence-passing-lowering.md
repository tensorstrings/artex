<!-- fable-5 · 2026-08-17 · context: bead artex-udct — evidence-passing lowering rung 1,
     sequenced LAST of its campaign (after ytea/ADR-0126 landed the mr_of selector and the
     ADR-0124/jgnj waves settled llvm.ax). Produced by the options brief
     docs/design/evidence-passing-options.md (whose §7 critique-findings section supersedes
     §§0–6 where they conflict) and one adversarial critic (probes /tmp/critudct at 52259ab,
     verdict ACCEPT-WITH-AMENDMENTS): IR-verified the core gap (directed emit = ms driver,
     zero direct clause calls; ambient twin = direct calls, zero runtime calls), MEASURED the
     cost split (directed n=16384 → 1.77 s / 1.07 GB vs ambient ~0 s / 1.9 MB) and the TIER
     INVERSION (the interpreter beats the native driver ~7× on the rung-1 class), found the
     §1d arity hole WORSE than suspected (arg 4 never evaluated + an out-of-bounds frame
     read — artex-byaf), corrected the escape census in kind (aliased/stored/captured caps
     are driver-CORRECT today), and filed artex-r23a (post-extent perform guts native
     emission) + artex-2bz7 (with c = <call> front-end SEGFAULT). The four remaining forks
     were walked 1-by-1 with the owner on 2026-08-17; the decisions are the brief's §8.
     Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-17 — E0 (bf8ef8a): the byaf gate, directed-drives-tail
  loud; E1 (8656599): the directed compile-away — shared eligibility floor in ast.ax read by
  native gate + interp fast path + AX0029 (drift-proof), per-op granularity delivered
  without frame surgery, byaf dissolved to full-arity acceptance and CLOSED; HEADLINE: the
  directed n=16384 chain dropped 1.77s/1.07GB → 0.00s/4MB, T1 IR carries zero ax_ms_*
  calls; E2: region-scoped capabilities — the r23a emission skip narrowed + entry-define
  guard (named errors, never raw clang), the post-extent defect both tiers, provable-escape
  + static-handler-name check refusals with teaching text naming the capability-object
  rung; r23a + 2bz7 CLOSED. Campaign complete. Named residue: mixed+cross-fn count
  convergence (interp delta), frame-id-reuse/stale-closure edges (the capability rung's
  problem), compile-memory headroom (artex-1fn5).
---

# Evidence-passing lowering rung 1: directed one-shot installs compile to direct clause calls

The evidence/capability-passing compile-away ADR-0006 committed to ("Effekt-style
capability-passing + specialization … applied exactly where the Grade permits") exists
natively ONLY for ambient `with H` — the `@osh:` skim. The AD-canonical directed spelling
`with c = H` (ADR-0132 owner decision 3) never reaches it: `ll_with_cap` has no one-shot
arm, so every all-tail directed install takes the replay driver — frame, 3-slot marshalled
`ax_ms_perform_op` per perform, full body replay per resume, O(n²) body prefix execution —
while the interpreter runs the same program on the direct fast path (eval.ax:1309-1310).
The critic priced the asymmetry exactly: **directed n=16384 costs 1.77 s / 1.07 GB native
vs ~0 s / 1.9 MB ambient (quadratic factor ≈16 per 4× n), and the interpreter beats the
native driver ~7× on this class (0.26 s at n=16384)** — a standing tier inversion. Rung 1
closes it: detect the all-tail non-multi-shot directed install and lower with **no frame
and no driver** — clauses as module-level fns with the tail `resume(e)` rewritten to `e`,
directed performs as direct clause calls, the capability resolved statically. Value
convergence is already green (byte-identical output both tiers across every AD example);
this rung converges the *mechanism*.

## Decision

### The four owner decisions (2026-08-17, §8 verbatim)

> 1. **byaf: GATE-FIRST.** ms_arity_reason learns directed-drives-tail as its own small
>    slice (loud refusal of the silent-wrong shape), rung 1 then dissolves the refusal for
>    the evidence-passed class. Two clean pins, no silent answer change.
> 2. **Escape fallback = the DRIVER.** Static resolution where provable; aliased/stored/
>    captured capabilities keep their (probe-confirmed correct) driver path. Refusal only
>    for the genuinely broken shapes (j8g4 fn-values, post-extent).
> 3. **Granularity: UNIFY PER-OP.** Native learns per-op skimming inside mixed handlers —
>    the owner took tier coherence over lowering economy; rung 1 grows the per-op arm.
> 4. **Post-extent capabilities: REGION-SCOPED NOW, ESCAPE AS A DESIGNED RUNG (option C).**
>    Post-extent perform = positioned defect on BOTH tiers (the interp's tail allowance is
>    declared a bug, fixed with r23a); first-class tail-capability objects named as a
>    future rung to be designed with the methods/dispatch work + a grade-carried escape
>    annotation — the factory pattern arrives designed, not inherited from an accident.

The §7 fork 5 (T3 nesting-mode re-nativization) is NOT in the decided slice order — it
stays the named stretch behind rung 1 per §3-F2's rung-1b framing, with the jgnj oracle
quartet (81212 / 162016 / 2510 / 402) as its acceptance oracle if and when attempted.

### F1(a) — static resolution via `@cap:` binder facts + per-clause specialization

The capability value is inert; performs resolve at emit time. The binding installs a
**`@cap:<binder> → H` scope fact** (the `@osh:` pattern one level up); `c.op(args)` emits
`call @ax_clause$H$op$K(args)` — full arity, no 3-pad, resume-is-identity via
`strip_resume_tail`/`ll_osh_clause_reg` verbatim. Cross-function helpers that receive `c`
and perform against it (the `poly(c, xd)` shape) are **specialized per handler** — the
`osh_variant` mechanism with the binder→handler mapping live, triggered by the existing
transitive AST scan (F6a, the reasoning ADR-0079 recorded: "one-shot needs only the clause
symbol, hence specialization"). Zero runtime representation, no call3/call6 ABI pressure;
this is the wk0.9 spike's own shape ("the evidence is statically known → partial
evaluation"). Per the §7 escape correction, **`let`-aliasing joins the census the `@cap:`
fact must handle**. F1(b) (handler-as-closure) is refused for rung 1: it builds on the
fn-value floor artex-j8g4 proved broken in every combination; revisit only when
parameterized handler state (artex-3pai) forces a runtime cell — and only after j8g4.

### F2 — directed-only scope; F5(b) — one shared eligibility predicate, per-op

Rung 1 lowers `with c = H { body }` installs only. Ambient one-shot already compiles away
better (inline, zero evidence — a synthesized capability would *add* machinery); the mixed
case is served by decision 3 rather than deferred wholesale: **the native gate becomes
per-OP** — inside a mixed handler, a non-multi-shot op with a tail-resumptive clause skims
to the direct call while its non-tail siblings keep the driver, matching the
interpreter's existing per-op fast path so execution counts converge, not just values.
Eligibility is **a thin predicate over `mr_of`** (eligible iff `mr_of(h, op, ft)` has
tail-bit 1 and `!has(@m:)` — definitionally `awm_clause`'s `[1,1]` row, grade.ax:444),
placed on the shared floor (the `is_tail_resume`/ast.ax precedent) and read by BOTH the
native gate and the interp fast path so the tiers cannot drift — the bead's
grade-as-selector sentence realized at near-zero risk, since `mr_of`'s tail-bit IS the
structural check (grade.ax:421).

### F3 — native-only, convergence-on-interp

The interpreter is untouched: it already runs this class as direct clause evaluation with
no trail. Rung 1 is the rare change where the native tier's mechanism *catches up to* the
interpreter's, so tier-coherence pins are **convergence pins, not divergence guards**.
Escape shapes degrade identically by decision 2: aliased/stored/captured capabilities fall
to the driver (probe-confirmed correct today — refusing them would regress native-correct
shapes); refusal is reserved for j8g4 fn-value indirection and post-extent performs (which
E2 turns into the positioned defect both tiers). Under decision 3's per-op arm, a
mixed-handler execution-count canary that moves toward interp counts is the sanctioned
direction — any such move is named and re-pinned in the same commit, never silently
absorbed.

### F4 — no grade change

`awm` keys on the **static handler name in the AST** (`AWithCap(c, h, body)`,
grade.ax:380-384) and never consults the lowering; the parse-written `@h:` keys are
untouched; the rung-1 class is exactly the `[1,1]` row the algebra already prices as
run-once — the lowering finally makes the native cost match the priced multiplicity.
m-derivation is byte-identical across the rung (the grade_demo freeze string covers it).
The §7 correction downgraded "the surface keeps `H` a static name" from fact to
aspiration — lowercase let-binders in handler position pass check today and
`with c = <call>` SEGFAULTS the front end (artex-2bz7) — so E2 closes the hole with a
named error rather than inheriting it. Check-tier facts and runtime evidence remain
different artifacts (ADR-0126's "derivation, not write"); no future reader should try to
make any runtime record the source of truth for `@h:`.

### The AX0029 story across E0/E1

`ms_arity_reason` (grade.ax:280-291) refuses >3-arity ops only when multi-shot or
non-tail — it does not know directed installs drive tail clauses. The live consequence
(artex-byaf, P2, IR-verified): under `with c = H` a 4-arg tail op's **arg 4 is NEVER
EVALUATED** (its side effects vanish — the expression is dead in the emitted IR) and the
clause's 4th binder is an **out-of-bounds heap read** at frame offset 104 past
`mem_alloc(104)` — silent wrong values (native 1254/24 vs interp 1234/7), while the
ambient twin is correct. Per decision 1, E0 extends the gate (directed-drives-tail →
loud AX0029 refusal) BEFORE any lowering changes answers; E1 then dissolves the refusal
for the evidence-passed class (direct calls carry full arity, as the osh path already
proves). AX0029 remains for genuinely driver-bound shapes (multi-shot, non-tail); the
registry row (ADR-0115:73) and ADR-0132 T1's both-direction pins are re-worded, not
deleted.

## Slices

Per the brief §5/§8; llvm.ax and grade.ax are selfhost source, so every slice is gated:
`rebuild-native.sh` fixpoint gen2 == gen3 + `ax-test.sh` + the re-bless rule; per-slice
commits. Fixpoint exposure is nil by construction (Q7 confirmed: the selfhost unit
declares no effect ops; the `keys_any_pfx` guard, llvm.ax:1857-1861, exists for exactly
this) — still verified per slice.

- **E0 — the byaf gate (artex-byaf):** `ms_arity_reason` learns directed-drives-tail;
  the 4-arg-tail-op-under-directed shape becomes a loud positioned AX0029 refusal instead
  of silent wrong values. Pins both directions: the directed refusal (with the byaf repro
  as the pinned shape) AND the ambient 4-arg tail acceptance unchanged (the osh direct
  call carries full arity). No lowering change; check-tier diagnostic only.
- **E1 — the directed compile-away (artex-udct):** the `@cap:` binder facts, the shared
  `mr_of` eligibility predicate, the per-op skim arm in `ll_with_cap`, per-clause emission
  with tail-resume stripped, `osh_variant`-style cross-fn specialization for
  capability-receiving helpers, and the driver fallback for aliased/stored/captured
  capabilities (decision 2). E0's refusal dissolves for the evidence-passed class.
  **Convergence pins:** every AD example byte-identical output both tiers AND the directed
  shapes' emitted IR shows direct clause calls — zero `ax_ms_*` in the region (the
  ADR-0079 `self_hosted_oneshot_effect_compiles_away_puxf51` pin pattern). **The
  acceptance headline: the T5 chain economics re-measured — directed n=16384 drops from
  1.77 s / 1.07 GB to ambient-class time (~0 s / 1.9 MB class).**
- **E2 — extent honesty (artex-r23a + artex-2bz7):** the r23a native emission fix (a
  returned capability no longer guts every user define; the ADR-0085 classifier never
  reads corrupted IR) + the post-extent perform as a **positioned defect on BOTH tiers**
  per decision 4 (the interpreter's tail allowance fixed as a bug — its "runs it, answers
  12" behavior dies) + 2bz7 (`with c = <call>` in handler position dies with a named
  positioned error, not a front-end SEGFAULT; the lowercase-let-binder hole closed with
  it).

## Acceptance

The brief §5's pin obligations as amended by §7, per slice; rung 1 owes **zero verdict
flips** outside E0's sanctioned loud refusal (a silent-wrong shape gaining a diagnostic)
and E2's sanctioned defects (crash/silent shapes gaining named errors). Concretely:

- **The census greps at implementation HEAD:** every `with <c> = <H>` install in the
  corpus (compiler/examples/{autodiff,autodiff_nested,capability,quantum,ocap,
  multiplicity}.ax, lib/std/quantum.ax, tests/{effectfloor,mult,ad,ad3dyn,quantum,
  quantumdyn}_tests.ax) classified rung-1-eligible / driver / degrade, with values
  changing NOWHERE; the j8g4/17n0 repro shapes stay refused-or-pinned, not newly crashed.
- **E1's pins:** the T1-directed value pins (10/7) preserved with the IR-shape assertion
  (zero `ax_ms_*` in the emitted region); a driver-fallback pin (a non-tail directed shape
  still routes to the driver); an escape-census pin per Q6 shape — binder-aliased, stored,
  lambda-captured each pinned to the driver path with correct values; the non-name
  handler-position rejection pin (mult_tests) once E2 lands the diagnostic; a `lin` param
  inside an evidence-passed directed region still accepted at m=[1,1] (the Q8/F5 row-1
  pin) — the lowering invisible to the checker.
- **E2's pins:** the post-extent defect pinned both tiers (tier-identical bytes for the
  positioned defect); the r23a shape natively built and correctly refused-or-defected,
  never rc=255 from raw clang; the 2bz7 named-error pin.
- **The standing freeze** for every slice (all touch llvm.ax and/or grade.ax; eval.ax
  untouched except E2's interp defect, per F3): the grade_demo verdict string, effectfloor
  36, mult_tests 38, ad_tests 23 + ad3dyn 4, the quantum(+dyn) canaries including cvgn at
  3 (any per-op-arm convergence move named and re-pinned in-commit, per the F3 section),
  adr0125_tests, the full `ax-test.sh` battery, and the fixpoint gen2 == gen3 with the
  re-bless rule per slice; suite green throughout.

## Correction (2026-12-26, artex-8lkd)

The compile-away rewrote only the `c.op()` sites, so a plain `op()` in the block of a named handler went to
an outer handler, or to the interpreter when there was none. Now:

- A block that also performs plainly, itself or through a helper, gets the handler's clauses installed as for
  `with H { .. }`; inside a driver that handles the same operation it takes a frame of its own.
- A helper specialized on a capability that also performs plainly is an ordinary effectful function: each
  call resolves its plain performs against the handlers around that call.
- A named handler whose clause does not resume ends its block from any depth. Its frame stays among the
  parent frames (`$msf$.<name>`) where an inner handler of the same operation hides `$msf$<op>`, and a call
  that passes the capability checks its frame afterwards.

`scripts/ax-split-fuzz.py` generates named handlers and compares them with its model.
