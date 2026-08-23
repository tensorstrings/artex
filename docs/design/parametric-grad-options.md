<!-- fable-5 · 2026-08-22 · context: bug artex-j8g4 (parametric grad(f) over fn values),
     claimed this session; re-scoped from the jgnj charter after bd showed artex-jgnj CLOSED
     (the nesting-mode skim; §7 carries the requested assessment of its residual perf rung).
     Produced at HEAD c549d04 (tree clean). PROBES WERE RUN — /tmp/j8g4-probes/p1..p6 +
     t1..t3 (run_program interp twins via a symlinked unit root), results in §1;
     source-reading claims are anchored file:line at this HEAD and marked [source] where no
     probe exercises them (the critic's targets, §6). -->

# Parametric `grad(f)` over fn values — the options brief (bug `artex-j8g4`)

*A pre-ADR decision brief. Sibling of `tensor-ad-options.md` and
`effect-buffer-floor-options.md`; input to the probe-based critic pass and then the owner's
1-by-1 fork walkthrough. The charter: `artex-j8g4` (P2) — a grad-shaped library fn taking
the circuit as a fn VALUE and calling it inside its region breaks in every combination;
ADR-0132 decision 5's `grad(f)` spelling ships as `grad_fwd` over a NAMED circuit instead
(compiler/examples/autodiff.ax:24-27). This is the epic's genuinely open lane after the
T0-T6 ladder closed (artex-v9ch), and the handoff's named follow-on: "the
elaboration-rewrite ergonomics follow-on + j8g4's real fix … needs the closure-perform
story" (docs/handoffs/2026-08-17-queue-closed-after-the-horizon.md:64-65).*

**Motivation, two sentences.** `grad` in handler-AD is a ~5-line library fn (install, seed,
project) — the JAX-shaped spelling with none of JAX's machinery — but only if the circuit
can arrive as a VALUE; today every such arrival is a raw crash or a silent wrong answer on
one tier or both (§1: two SIGSEGVs, one silent 0, one false diagnostic). Until it lands,
"differentiation as a first-class gradient" has a named asterisk: the transform is
first-class, its argument is not.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the fn-value story (what a fn-as-value lowers to, both
tiers); F2 — the closure-perform story (dynamic extent vs captured env); F3 — what
`grad(f)` minimally needs (full fix vs a narrower specialization rung); F4 — the
`artex-ukcj` interaction (lambda param types); F5 — scope: the honest floor vs the
flagship. §7 (assess-and-report, outside the campaign): the jgnj per-slot parent-cursor
perf rung.

**Already made, and this brief conforms to it:**
- **Named-circuit grad works on both tiers** — `grad_fwd` (autodiff.ax:99-106) and the
  cross-fn ambient pin (ad_tests.ax:88-95): direct NAME calls thread/specialize fine. Only
  the fn-VALUE indirection is broken (bead text; re-confirmed §1).
- **There is no native `ax_eff` runtime**; making shapes native = widening the compile-away
  gates (ADR-0133, restated in effect-buffer-floor-options.md §0). Any fix here is
  specialization, demotion, or a new runtime representation — never a heavier prompt.
- **Effect-free fn-as-value is FIXED** (artex-wnuk re-scope, probe p4 native 16): the
  `@ax_fnref$<fn>` wrapper mechanism works; wnuk's residue is exactly the ROWED case.
- **Region-scoped capabilities** (artex-r23a, udct fork 4C): post-extent directed performs
  are illegal; first-class capability objects are a named future rung. §3-R4 builds on
  that rung, not against it.
- **The degrade ladder must never lie** (ADR-0085, re-affirmed by jgnj): correct values +
  loud note, or a named refusal — never silent wrong, never a raw crash.

**Deferred, explicitly:** the elaboration rewrite of `*`/`+` into performs (autodiff
brief F4-C — ergonomics, orthogonal); ukcj's lambda-param types (§4 verdict: separate
seam); the capability-object engine rung (R4 — trigger stated in §5).

---

## 1. The four faces as measured TODAY (probes, 2026-08-22, HEAD c549d04)

All six shapes pass `ax check` clean — the check tier accepts every broken combination.

| probe | shape | native (`ax run`) | interp (`run_program` twin) |
|---|---|---|---|
| p1 | ambient ROWED fn as value | clang `use of undefined value @ax_circuit`, raw rc 255 | **SIGSEGV** (rc 139) |
| p2 | ambient outside-born LAMBDA | **named refusal** rc 1: "`main` has no native form … See artex-17n0" | silent unhandled-perform 0 → misworded wr0n field error → **wrong answer 0** |
| p3 | directed + rowed fn as value | honest degrade note → dynamic tier **SIGSEGV** rc 139 | **SIGSEGV** |
| p4 | effect-free fn as value (baseline) | native, correct 16, rc 0 | — |
| p5 | lambda born INSIDE the region, passed OUT to a helper, called back inside | **FULLY NATIVE, correct 4** (0 live `ax_eff`, driver engaged, indirect closure call) | correct 4 |
| p6 | directed + outside-born lambda (cap as argument) | degrade note, rc 1 | FALSE diagnostic "`.d_mul` … after its region closed" while the region is OPEN → wrong answer |

Deltas vs the bead: face 2's native side improved since T1 — the r23a emission-skip guard
now catches it as a NAMED refusal (was "runtime-perform-with-no-prompt"); its interp side
gained a loud-but-misattributed wr0n message before the wrong 0. Faces 1/3 unchanged: raw
crashes. p5 is NEW and load-bearing: **lexical capture already carries the effect context
out of a region natively** — the broken direction is exclusively closures/fn-values
crossing INTO a region from outside.

---

## 2. Anatomy (where each face lives, file:line)

**The interpreter has ONE seam.** Closure/fn-value application drops the caller's dynamic
extent:
- `AVar(x, sp) => get(env, x)` (eval.ax:15) — no ftable fallback, so a unit-fn NAME used
  as a value reads a missing env key: the documented segfault class (eval.ax:1097-1099,
  artex-cfbs). Both p1 and p3 interp SIGSEGVs are this one line.
- `apply_local` (eval.ax:1130-1139) evaluates the closure body in its CAPTURED env only.
  The seeding-protocol invariant (eval.ax:1215-1239) gives NAMED user calls the caller's
  `$h` + `$ts:*`/`$f:*` + `$kont` (`seed_call`), but closure application has no analog —
  it does not even receive the caller env. Missing `$h` → performs unhandled → the 17n0
  silent-0 arm (eval.ax:1309) = p2; missing `$f:<id>` → `perform_directed`'s r23a liveness
  check fires its "region closed" death on an OPEN region = p6.

**The native tier has TWO gaps.**
- The wrapper/symbol gap (wnuk's residue): fn-as-value lowers to a 0-capture closure over
  a synthesized forwarder `@ax_fnref$<fn>` (ll_fnref llvm.ax:1420-1433) — but a
  row-declared fn is emission-skipped (`fn_performs_effect_skip` llvm.ax:2017; the r23a
  discipline: rowed fns exist only handler-specialized), so the forwarder's target is
  undefined at clang. p1's rc 255.
- The context gap (the deep one): p1's IR shows `@ax_gradf` contains NO handler machinery
  at all — `with Forward { f(...) }` compiled away to a bare indirect call, because the
  compile-away saw zero lexical performs in the body. Ambient handler context has no
  runtime existence after compile-away, so a Dyn callee can never reach it; even a defined
  `@ax_circuit` would perform into the void. Conversely `ll_lam` (llvm.ax:372-384)
  captures the frame/cap into closures born inside a region — p5's full-native pass —
  and `ll_callclosure` carries the jgnj frontier guard (llvm.ax:408-412). Capture
  direction: solved. Crossing-in direction: unrepresented.

---

## 3. The routes

**R1 — the honesty floor (every face dies NAMED; no new capability).**
(i) `AVar` fallback: a name missing from env but present in ftable gets a named death (or
R2's closure, below) instead of the raw `get` segfault — kills BOTH interp SIGSEGVs.
(ii) The p6 mis-diagnostic: `perform_directed`'s death message gains the second cause ("…
or a closure crossed into the region without its effect context — see artex-j8g4").
(iii) Native p1: refuse a fn-VALUE reference to a rowed fn at build with a positioned
error (wnuk's stated alternative), replacing raw clang output. (iv) p2's refusal wording
("wrap it in `with H { .. }`") is wrong for this shape — there IS an enclosing `with`
dynamically; reword. Cheap, mechanical, no semantics.

**R2 — dynamic-extent seeding at closure application (the closure-perform story; makes the
dynamic tier CORRECT).** `apply_local` gains the caller env and overlays the dynamic
effect keys onto the captured lexical env — the jo27 invariant extended from named calls
to closure calls: values (including captured caps) resolve lexically, the effect context
(`$h`, `$ts:*`/`$f:*`, `$kont` per the seed_call rule) resolves dynamically. Plus the
`AVar`→ftable fallback building a 0-capture closure from the unit fn's row, so named fns
ride the same path. Payoff: p1/p2/p3/p6 all become CORRECT on the interpreter; with one
small reroute (a rowed-fn value reference classifies the module for demotion instead of
R1(iii)'s refusal), every face becomes correct-with-loud-note via ADR-0085 — the ad3dyn
precedent. Risks are real and named for the critic (§6): captured-stale vs caller-live
frame keys under id reuse, and `$kont` across a closure called inside a clause.

**R3 — call-site specialization (the flagship: `grad(f)` fully NATIVE for statically
visible circuits).** When a higher-order fn is called with a literal fn name or lambda,
and the param is only ever CALLED in its body, clone the callee per argument
(`gradf$circuit`) substituting direct calls — after which the EXISTING machinery does
everything: osh specialization, compile-away, the driver (the cross-fn ambient pin and p5
prove the downstream). This is the handoff's "elaboration rewrite" second half; the
elaborate_run rewrite is the in-tree precedent. Shapes it cannot see (fn values from data
structures, returns, dynamic selection) fall through to R2's honest dynamic tier — the
gradual story, not a refusal.

**R4 — the engine rung (deferred): a runtime capability object.** First-class handler
context threadable through any call — the rung r23a's fix message already advertises
("first-class capability objects are a planned rung"). It is the only route to NATIVE
fn-value AD over dynamically chosen circuits, and (§7) the same seam that would make
jgnj's nesting class native. Not this campaign; trigger: a real customer whose circuits
are not statically visible AND whose dynamic-tier cost is measured as the bottleneck.

**Explicitly NOT proposed:** making `$h` part of closure VALUES (capture-time effect
context as semantics — p5 shows capture already works where it should; freezing it for
outside-born closures would bake in the wrong meaning); a native `ax_eff` runtime.

---

## 4. The ukcj interaction (F4): two seams, one future surface

`artex-ukcj` (lambda params take declared TYPES) is a checker/ergonomics seam — the
adjoint wrapper tax — and none of §1's faces involve types. Verdict: **separate fixes,
shared horizon**. The horizon: fn TYPES that carry effect rows (`fn(Dual) -> Dual performs
d_mul` as a value's type) would give R3 its specialization key at check time and let the
check tier refuse/route §1's shapes precisely instead of accepting them all. That surface
should be designed once (with ukcj's syntax) but neither bead waits on it.

## 5. Proposed shape (the beeline, for the walkthrough)

Slice order, each gated (rebuild-native + ax-test + re-bless where selfhost changes):

1. **V1 — R1, the floor**: four named deaths/rewordings; acceptance = p1/p3 rc≠139 with
   positioned messages, p6's message names the true cause. (Interp + one build guard;
   smallest slice, immediately ends the crash class.)
2. **V2 — R2, the seeding**: apply_local overlay + AVar ftable-closure + the demote
   reroute; acceptance = p1/p2/p3/p6 all answer 4 (degrade note on native), pinned as a
   new ad-family dynamic unit (ad3dyn precedent); the jo27 seeding pins and r23a
   effectfloor pins must stay green (the overlay must not resurrect post-extent performs).
3. **V3 — R3, the specialization**: `grad(poly)` native; acceptance = p1's shape exit 0
   with zero live `ax_eff`, and autodiff.ax's `grad_fwd` rewritten to the parametric
   spelling with its header cliff-note deleted; j8g4 closes here.
4. **R4 stays a trigger-armed rung** recorded in the ADR (shared with §7's verdict).

F5 answered: V1 is the floor (mandatory — every current failure is crash or silent-wrong);
V2 is what makes `grad(f)` HONEST; V3 is what makes it the flagship. V2 before V3 so the
fallback exists before the fast path (both-on-the-gradient, the house pattern).

---

## 6. What the critic should fire at

1. **R2's overlay vs stale frame keys** [probe gap]: a closure captures `$ts:3`/`$f:3`
   from a closed region, then runs inside a NEW region whose install depth is also 3 (id
   reuse — the r23a recorded edge). Build the counterexample; the overlay rule may need
   "caller wins on collision" plus liveness-first.
2. **`$kont` across closure application**: seed_call carries `$kont` for named calls
   (jo27's p5 lesson); a closure called from a multi-shot CLAUSE with a pending `$kont` —
   does the overlay re-drive the wrong frame? Probe before V2 lands.
3. **[source] `fn_performs_effect_skip` llvm.ax:2017 as p1's mechanism** — inferred from
   r23a's fix note + the undefined symbol; confirm by reading ll_funcs' skip path at this
   HEAD (does a DIRECTED-only fn like p3's `circuit_d` skip via the same predicate?).
4. **The driver-body variant** [probe gap]: all §1 regions compiled away or demoted; a fn
   VALUE called inside a DRIVER-lowered body (non-tail handler in gradf) — does
   ll_callclosure's non-captured-`$ms` case corrupt the trail or just miss it? One probe.
5. **R3's bounds**: recursion in the higher-order fn, two fn-value params, a lambda
   argument capturing locals — where does clone-per-argument stop being a rewrite and
   start being an inliner?
6. **Arity**: `ll_fnref` synthesizes by declared arity [source, llvm.ax:1412-1433]; a
   wrong-arity fn value is a separate silent hazard — check whether check catches it.

---

## 7. Assess-and-report: the jgnj per-slot parent-cursor rung (NOT this campaign)

Status: `artex-jgnj` is CLOSED (2026-08-17). The nesting-mode skim (llvm.ax:3043-3053)
routes all-tail directed handlers whose clauses perform against other instances off the
driver into the honest ADR-0085 degrade; the T3 quarantine values flipped to true pins
(ad3dyn_tests 40402→81212, 501→2510, SIGSEGV→402). The residual "per-slot parent-cursor"
driver rung is PERF-ONLY — the handoff's own framing: "only if driver-tier nesting
performance is ever wanted" (2026-08-17 handoff, debt list).

What it would buy, against the evidence: nothing is waiting. T6 went fully native without
nesting-mode (typed carriers + the X5 tape); T4 jets deliver native higher-order down the
driver (zero `ax_eff`); the HVP/nesting flagship runs CORRECT on the dynamic tier
(autodiff_nested.ax measured this session: exit 0 in **0.076s** at demo scale). The
recorded worst-case gap for interp-vs-native on driver shapes is ~4 orders (T5's fold
chain, 24.5s vs 0.002s [recorded, epic ledger]) — real if a tensor-scale nesting workload
ever lands, hypothetical today.

The convergent fact worth recording in the ADR: the skim's own gate makes the whole
skimmed class ALL-TAIL (`ll_ops_oneshot` is a conjunct, llvm.ax:3050), and the interpreter
is correct on it precisely because tail clauses take the fast path and never touch a trail
(perform_walk eval.ax:1292-1294). So the cheap native route for this class is not per-slot
trail bookkeeping (a frame-model + rt.ax change ADR-0082 §alternatives already declined
once) but a trail-FREE direct-dispatch lowering through a runtime capability object —
**the same R4 seam as j8g4's engine rung**. Recommendation: leave the per-slot rung
unbuilt; if driver-tier nesting perf is ever pulled by a measured customer, build R4 once
and retire both beads' native gaps together.

## 10. CRITIQUE FOLD (probe critic, 2026-08-20 at c549d04 — probes /tmp/j8g4-critic/)

All §1 rows re-fired 9/9; every [source] anatomy claim verified exact; anchor drift
cosmetic. Verdicts supersede the fork sections where they conflict.

**THE RULE CORRECTION (R2 — the fold's headline):** the drafted "effect context
resolves dynamically / caller wins" is WRONG — the p7 counterexample: both tiers TODAY
resolve an ambient-performing closure born in region A and called in region B to A's
handler (capture semantics; native by compile-away specialization, interp by captured
$h). Caller-wins would flip the interp only — tier divergence on a working shape, the
cardinal sin, and it endangers the ad3dyn HVP pin's captured trail keys. The rule that
survives every probe: **FILL-GAPS (captured-wins)** — overlay only the caller keys the
captured env LACKS. p1/p2/p3/p6 fixed, p5-family and p7 unchanged, §6.1's id-reuse
collision dissolves. The honest statement: "lexical where captured, dynamic where
absent" (drop the CL/dynamic-wind framing).

**NEW-1 (doctrine hole, beaded):** p5b/p5c — a closure capturing a cap, returned
through the region result and called POST-EXTENT, silently succeeds on both tiers
(captured $f:* keys defeat the interp witness; native baked the clauses in). The
effectfloor E2 pins refuse the tail escape at check and defect the list-laundered
escape loud — the CLOSURE channel is the same violation class, check-clean, unpinned.
The liveness witness is broken BOTH directions: false-dead crossing in (p6),
false-live escaping (p5b). Fork F3 (the walkthrough): bless capture-as-legality
(amend ADR-0133 E2) vs real liveness invalidation (p5b/c flip to named deaths).

**NEW-2 (the fifth face):** p11 — p5's exact shape under a NON-TAIL-clause (driver)
region: raw native SIGSEGV, interp correct — a tier-divergent crash. Joins R1's floor
(detectable at emission — the skim gate at llvm.ax:3050 already computes the
predicates; demote-or-refuse). p5's "fully native" holds only for the compile-away
class. ALSO the third R4 customer (a trail-free capability object is the only native
route for driver-body fn-values).

**NEW-3:** p9 wrong-arity fn values — check-clean, native silent 0, interp SIGSEGV;
R1(i)'s fallback as drafted misses it (name absent from BOTH env and ftable) — the
floor needs the full AVar-miss named death.

**NEW-4:** two faces (p2/p6 interp) currently die wearing X6's wr0n fold-coercion
diagnosis — false attribution. R1 makes the upstream zeros abort-shaped (or extends
the wr0n wording).

**R1 re-scoped:** five-plus faces, still genuinely small; the p1 refusal rides the
existing 5ccu marker discipline (ll_fnref is the one missing plant — llvm.ax:922-931
covers the sibling call arm already); positioned-vs-named is the one seam choice
(grade.ax:764's AX0025 pos_at precedent if positioned is wanted).

**R3 boundary corrected:** capture-free LITERAL args, DIRECT calls only — add
let-alias lookthrough (the likeliest user spelling); lambda args capturing locals =
the stop line (that rewrite is an inliner+lifter); transitive passing (gradf handing
f to a helper) out of v1 — flagship-adequate, general-fix-inadequate, said plainly.
Bonus: specialization makes wrong-arity check-time for visible shapes.

**Sustained:** the ukcj separation (typed lambda params fix ZERO faces — the ADR
should override the epic ledger's looser "shared root" wording); the jgnj convergence
(verified end-to-end, now THREE R4 customers; nothing waiting — leave R4
trigger-armed). X1 changes no face; markers ready-made.

## 11. DECIDED (owner walkthrough, 2026-08-20 — all four forks signed)

- **F1 = the ladder confirmed**: the five-plus-face honesty floor first; every silent
  path dies named before any correctness rung ships.
- **F2 = fill-gaps/captured-wins SIGNED** — "lexical where captured, dynamic where
  absent" is the language's closure-effect semantics.
- **F3 = INVALIDATE + R4-future**: caps invalidate at region close (post-extent
  closure performs die named — p5b/c flip; consistent with the E2 defect precedent);
  R4's capability objects become the sanctioned future spelling for
  closures-carrying-effect-worlds. artex-sal9 is the carrier.
- **F4 = PUSH R3 WIDER (owner widened over flagship-adequate)**: transitive
  specialization (fn values passed onward) AND capturing-lambda lifting (captures
  lifted into params — the rewrite becomes an inliner+lifter) land IN this campaign,
  as their own slice after the visible-class rung. R4 stays unbuilt, trigger-armed,
  three customers.

**The ladder:** V1 honesty floor (AVar-miss full death; p6 witness reword; p1 refusal
via the ll_fnref marker plant; p2 wording union; p11 demote-or-refuse at the skim
gate; the NEW-4 attribution fix) → V2 fill-gaps seeding (apply_local's overlay) →
V3 cap invalidation at region close (sal9; both tiers — the native liveness cell is
the design point) → V4 call-site specialization, visible class (literal + let-alias
args, direct calls; grad(f) native — the flagship) → V5 the wider rewrite (transitive
+ lambda-lifting). Design ACCEPTED → ADR-0139.
