<!-- fable-5 · 2026-08-20 · context: bug artex-j8g4 (P2), epic artex-v9ch's open lane —
     parametric grad(f) over fn values, broken in every combination since the T1
     discovery. Produced by the options brief docs/design/parametric-grad-options.md
     (probe-backed, /tmp/j8g4-probes p1-p6 + twins) and one adversarial probe critic
     (/tmp/j8g4-critic; §10 fold): all nine probe rows confirmed; THE RULE CORRECTED
     PRE-SHIP (fill-gaps/captured-wins — the drafted caller-wins would have
     tier-diverged the working p7 capture shape); the FIFTH face found (p11:
     fn-values under driver regions — native SIGSEGV, interp correct); the closure
     cap-LAUNDERING hole exposed and beaded (artex-sal9 — the E2 violation class,
     check-clean, the liveness witness broken both directions); wrong-arity joins the
     floor; the ukcj separation SUSTAINED (typed lambda params fix zero faces — this
     ADR overrides the epic ledger's looser 'shared root' wording); the jgnj
     convergence verified (the per-slot parent-cursor driver is never built — a
     trail-free capability object serves jgnj-perf, dynamic circuits, AND p11: three
     customers, one future seam). The §11 forks walked with the owner 2026-08-20;
     F4 WIDENED (transitive + lambda-lifting in-campaign). Design ACCEPTED. -->
---
status: accepted
date: 2026-08-20
bead: artex-j8g4 (carrier); artex-sal9 (V3's doctrine bug); artex-wnuk (the p1/p4
  face — p4's effect-free half already holds); artex-ukcj (separated, not coupled)
---

# ADR-0139 — Parametric grad(f): closures meet effects honestly; fill-gaps semantics, invalidation, and the specializing rewrite

## Context

grad over a fn VALUE fails in every combination: rowed-fn value → native raw clang
`undefined @ax_<fn>` + interp SIGSEGV (the emission-skip: r23a suppresses the define,
ll_fnref still references it — the missing 5ccu marker plant); outside-born lambda →
interp silent-0 wearing X6's wr0n diagnosis (apply_local runs closures in the captured
env ONLY — no seeding analog); directed + fn value → degrade then dynamic SIGSEGV;
plus the critic's two: p11 (fn-values under DRIVER regions: native SIGSEGV, interp
correct — tier-divergent crash) and p9 (wrong-arity: native silent 0, interp SIGSEGV).
The load-bearing probe: p5 — closures born INSIDE a region, passed out and called
back, are fully native-correct; the broken direction is exclusively crossing IN. And
the doctrine hole: a closure CAPTURING a cap silently outlives its region on both
tiers (artex-sal9) — the liveness witness (env-key presence, eval.ax:1386-1404) is
false-dead for crossings and false-live for escapes.

## Decision (the four signed forks, brief §11)

1. **The honesty floor first (V1)** — five-plus faces die named before any
   correctness rung: the full AVar-miss death (not just the ftable-fallback case);
   the p6 witness reword; the p1 refusal riding the existing 5ccu marker discipline
   (ll_fnref is the one missing plant — the sibling call arm is already covered);
   the p2 wording union; p11 demote-or-refuse at the skim gate (the predicates are
   already computed there); and the NEW-4 attribution fix (the upstream zeros become
   abort-shaped so faces stop dying wearing the wr0n fold-coercion diagnosis).
2. **The semantics: FILL-GAPS / CAPTURED-WINS (V2)** — "lexical where captured,
   dynamic where absent." apply_local overlays only the caller keys the captured env
   LACKS. Fixes all four original faces on the honest tier; preserves every working
   capture shape (p7, the HVP carrier); the id-reuse collision dissolves; tier-
   consistent by construction. The CL/dynamic-wind framing is dropped — this is the
   language's closure-effect semantics, stated.
3. **Caps INVALIDATE at region close (V3; artex-sal9)** — post-extent closure
   performs die named on both tiers (consistent with the E2 defect precedent; the
   silent-wrong doctrine holds). The native liveness cell (baked clauses must check a
   region-close flag) is the slice's design point. R4's capability objects become the
   sanctioned FUTURE spelling for values that legally carry an effect world.
4. **The specializing rewrite, full-width (V4+V5; owner-widened)** — V4: call-site
   specialization for the visible class (capture-free literal + let-alias fn args,
   direct calls) makes grad(f) fully native — the flagship; specialization also makes
   wrong-arity check-time for visible shapes. V5: transitive specialization (fn
   values passed onward) + capturing-lambda LIFTING (captures become params — the
   rewrite is an inliner+lifter). R4 stays unbuilt, trigger-armed, three customers
   (jgnj-perf, dynamic circuit selection, p11-native).

## The ladder (each slice gated; stop-per-slice dispatch)

- **V1** the honesty floor — eval.ax + llvm.ax marker/skim seams.
- **V2** fill-gaps seeding — apply_local's overlay (interp) + the compile-away
  convergence note (native already specializes named calls; the 0-capture closure
  rung converges with seed_call).
- **V3** cap invalidation at region close — both tiers; the native liveness cell.
- **V4** call-site specialization, visible class — the elaborate_run-precedent
  clone-per-argument pass; grad(f) native.
- **V5** transitive + lambda-lifting — the inliner+lifter.

## Consequences

- grad(f) becomes a first-class library value over visible circuits, natively; every
  invisible shape dies named instead of silently wrong or crashing.
- The closure-effect semantics is STATED for the first time (fill-gaps), and the cap
  lifecycle is honest (invalidation) — the effect system's value-capture story stops
  being folklore.
- ukcj (lambda param types) is SEPARATE — typed params fix zero faces here; the
  shared horizon is effect-rowed fn types as V4's future check-time key.
- The jgnj per-slot parent-cursor driver is NEVER BUILT: R4's trail-free capability
  object is the one future seam for all three customers, trigger-armed.
- NOT done here: R4 itself; effect-rowed fn types; the -2^62 spelling nit; bignum.

## Execution ledger

- V1 (honesty floor): 74bc2e4 — avar_miss classifies (fn-value vs unbound, both named
  + @rtdeath + abort unwind; one has() on the hit path, results byte-identical); the
  ARITY FLOOR rider (interp pre-bind check + the native 40-byte closure cell with
  tagged arity and ax_closure_chk — a raw-comparison segfault found/fixed en route);
  the ll_fnref j8g4 marker plant; both r23a wordings unioned; p6's witness stops
  lying; p11 demotes honest (ae_lam_caps conjunct); the X6 death names all three
  producers. FACE TABLE: nothing silently wrong or raw-crashing remains (p5b/c
  laundering deliberately untouched — V3's flip). SECOND RIDER (gate-forced): the
  suite's AX_GC=0 budget sat at 99.2% pre-V1 — front-check forks the checker verdict
  into a child, peak 25.1GB → 23.2GB (artex-1fn5 updated; the emit-phase memory diet
  remains the standing follow-on). rt.ll changed — both seeds re-blessed. effectfloor
  69/69, ad_tests 49/49; fixpoint throughout.
- V2 (fill-gaps seeding): 52811b4 — fill_gaps at apply_local (three fills, captured-
  wins; ordinary variables never cross) + the 0-capture rung (fn values ≡ named calls
  on the interp). SEMANTICS ADDENDUM to decision 2 (absorbed): the handler stack fills
  when absent OR EMPTY — seed_call plants an empty $h in every fn env, so outside-born
  closures capture emptiness; empty-wins has no legitimate customer (its performs are
  the 17n0 hazard). Interp correct on p1/p2/p3/p4/p6/p10; native keeps the named
  gradient (V4's charter); the p7 signature pin (captured-wins, tier-divergence
  pinned against); $kont boundary pinned (jo27 held). Two sanctioned V1→V2 pin flips.
  ad_tests 55/55; fixpoint, axc seed re-blessed (rt untouched).
- V3 (invalidation; sal9): f5b52b1 — interp: the frame's slot-3 liveness flag
  (mutation visible THROUGH captures; ambient frames never flag — the capture rule
  intact); native: the uniform ll_with_cap entry wrapper (the drafted E1-only
  attachment was WRONG — caught by probe) + per-site cg_rw guards + the cap_dead
  intrinsic (the AST-level death demoted the working class — caught by the V1
  protection pin; the L3 walk-invisible posture). Zero cost unguarded; one wording
  both tiers naming R4 as the future spelling. p5b/p5c flip named; discrimination
  + in-extent protection pinned; E2 untouched. sal9 CLOSED. rt.ll changed — both
  seeds re-blessed. ad_tests 58/58; fixpoint throughout.
- V4 (specialization, visible class): a9dfd4a — the spz_* pass (visibility walk with
  let-alias lookthrough; CALLED-only side condition; clone-per-argument cached, chained
  sites specialize through; consumed aliases drop via liveness). SOUNDNESS GATE found
  by the original gate-holder: row-declared callees EXCLUDED (spz_callee_ok — cloning
  would erase ADR-0125/d4hs's by-name undischarged-site accounting; pin green).
  Flagship: gradf over fn values NATIVE zero-ax_eff, tiers agree; wrong-arity
  check-time through visible shapes; invisible spellings keep the honest postures,
  boundary pinned. PROCESS NOTE: the original gate-holder died at the final gate
  (API limit); an independent Opus finisher re-verified every acceptance item from
  the diff with zero divergence — the verify-don't-trust protocol held across a
  model switch. 959 tests, fixpoint, seeds verified blessed.
- V5 (transitive + lifting): —
