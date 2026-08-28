<!-- fable-5 · 2026-08-27 · context: the DL framework's L3 first rung — graph capture as
     a handler, the eager-vs-traced schism dissolved. Produced by the options brief
     docs/design/graph-capture-options.md (probe-backed, /tmp/l3-probes) and one
     adversarial probe critic (/tmp/l3-critic; §9 fold): the thesis MEASURED (one
     circuit, two handlers, bit-identical eager vs trace-then-replay, fully native);
     the Tracer proven to be the ADR-0137 X5 tape generalized (cell-sharing
     collision-free); cross-module install works BOTH spellings (ambient AND directed
     — the artex-0vlh residue narrowed to an import-spelling wart, NEW-4); DAG replay
     memoizes (not chain-only); the jgnj boundary refined (directed-only trigger,
     loud); the shipped fold replay is NON-differentiable as written (NEW-2 — answered
     by building replay-as-circuit, not caveating); one new bead (artex-r50k —
     struct_of_expr's missing AWith/AWithCap arms: silent slot-0 field reads on
     region results, the il1r family at a new seam, tier-divergent). The §11
     questions walked with the owner 2026-08-27; G0/F1 owner-synthesized
     (discipline-AND-fix); artex-s580's loud-death flip rides G0 census-gated.
     Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-28, G0–G3 all landed — G0 (9f3ac9b) the r50k
  struct_of_expr arms + the typed-projection doctrine normative; G0b (87e7398) the
  s580 full flip owner-signed post-census, the quiet-0 spec retired both tiers; G1
  (9173bdb) lib/std/trace.ax — the Tracer as the tape generalized, the two-handlers-
  one-program thesis pinned; G2 (7a51b4f) replay_c performs the same ops (the
  lockstep-id trick — no marshalling), capture→differentiate BIT-IDENTICAL to direct
  backprop, the ambient/directed boundary refined; G3 (7004ba3) the demo — the
  schism dissolved as teaching code, the handler-uniqueness boundary found (artex-
  3hr4). One circuit: execute-now, capture, replay fast, replay differentiably —
  handler-selected, native, tier-identical. Closed: r50k, s580. Filed: 3hr4.
  Residuals: the 0vlh import wart, the ukcj wrapper tax.
date: 2026-08-27
bead: artex-r50k (G0's bug); artex-s580 (G0's census-gated flip); artex-0vlh
  (narrowed to the import wart — not a blocker); artex-6p8/artex-q54 (the named
  horizon, assessed not built)
---

# ADR-0140 — Graph capture is a handler: the Tracer, two replays, and placement as selection

## Context

The DL frame's L3 thesis: devices are handlers, and the eager-vs-traced schism both
major ecosystems fight is two handlers over one program. The probes say it is already
true at HEAD: the same circuit under an Eager handler (executes kernels — ADR-0137's
shape) and a Tracer handler (records a graph — the X5 tape machinery generalized:
same caller-owned cell, same id allocation, op/in/val key families beside e:/a:)
produces bit-identical results when the captured graph is replayed, fully native,
zero live effect calls, on both tiers. Cross-module installation works TODAY in both
spellings (ambient `with Tracer {}` and directed `with c = Tracer {}` — bare-name op
resolution over the assembled ftable; only `use`-importing an op/handler name walls,
an ergonomic wart, not a gap). Sequential handler swaps leak nothing (the ADR-0139 V3
invalidation composing correctly); diamond fan-out replays memoized. The two carried
hazards: raw field reads on region results silently read slot 0 natively (artex-r50k
— struct_of_expr has no AWith/AWithCap arms; the id-first carrier layout makes the
wrong pattern accidentally work), and the fold replay calls kernels directly, so an
AD handler wrapping it intercepts nothing.

## Decision (the four signed questions, brief §11)

1. **Discipline AND fix (G0, owner-synthesized).** The typed-projection discipline —
   region results project through typed accessors — becomes normative doctrine
   (stated in lib headers and here: it is what makes dims and types FLOW, not just
   bug avoidance), AND artex-r50k is fixed (the two struct_of_expr arms recursing
   into the region body's tail, the ALet pattern) so the raw-read trap dies rather
   than being documented around. G0 also carries the artex-s580 census + flip:
   AVData-in-arithmetic dies named on both tiers (the 0128 lineage — the X6
   confusions rode the quiet cell→0 spec in), GATED on a census finding no
   legitimate quiet-0 customer; any hit returns to the walkthrough.
2. **Two replays, layered (G1+G2).** The FOLD replay (G1): a plain walk over the
   cell in id order — fast, DAG-capable, memoizing; the non-differentiability stated
   in its header. REPLAY-AS-CIRCUIT (G2): a replay that PERFORMS the ops, so
   installing an AD handler differentiates the captured graph and a future device
   handler executes it elsewhere — capture→differentiate (the jit∘grad direction)
   lands this campaign.
3. **std/trace is a library (G1).** The Tracer effect + handler + cell machinery
   ship as lib/std/trace.ax, installable cross-module in both spellings (proven —
   no 0vlh resolver needed). The tape cell fns are shared with ad.ax (collision-free
   by key-family disjointness; the shared "n" counter IS correct id allocation).
4. **Placement is handler selection in v1 (G2).** `with Eager {}` / `with Tracer {}`
   — selection, not device execution. The first real second device needs the
   captured graph + the L8 extern seam + the q54/MLIR lane + the 6p8 cost frame —
   all named, none built. vmap stays a design-compatibility obligation (the op set
   stays rank-generic-ready), not a build.

## The ladder (each slice gated; stop-per-slice; Opus gate-holders)

- **G0** the r50k fix + the typed-projection doctrine + the s580 census/flip —
  compiler + doctrine.
- **G1** lib/std/trace.ax (the Tracer + the fold replay) + cross-module pins (both
  spellings) — lib.
- **G2** replay-as-circuit + placement-as-selection (Eager/Tracer swap pins;
  capture→differentiate == direct-backprop pins) — lib.
- **G3** the demo (the linalg/autodiff_tensor lineage: one circuit, eager and
  captured, replayed and differentiated) + econ pins + the ADR close.

## Consequences

- The eager-vs-traced schism is structurally dissolved: one program, handler-selected
  execution — the L3 claim becomes shipped fact at the first rung.
- The captured graph is the substrate the L8/MLIR/q54 lane lowers later; the 6p8
  cost quantale gets a concrete object to price.
- The jgnj boundary holds refined: directed clause-cross-performs degrade loud;
  ambient all-tail cross-performs compile away.
- NOT done here: device execution, MLIR/SPIR-V lowering, graph optimization beyond
  trivial, vmap's build, the import-spelling wart, R4.

## Execution ledger

- G0 (r50k + doctrine + s580 census/flip): 9f3ac9b — the two struct_of_expr arms
  (seam 153→25 native, tier divergence dead, census clean); the typed-projection
  doctrine NORMATIVE in ad.ax's header (a region result projects through TYPED
  accessors — what makes dims/types FLOW across region boundaries; enforced by the
  AX0005 Dyn refusal + the fixed struct-typed resolution). r50k CLOSED. **Part 3
  STOP-HATCHED as designed**: the s580 census found dynarith_tests +
  dynarithdyn_tests — two dedicated units pinning quiet-0 arithmetic as SPEC VALUES
  (~40 pins) — the legitimate customer; returned to the walkthrough. Characterized
  en route: the X6 exit-1 pins survive a flip either way (their death moves one step
  earlier, exit unchanged); the 17n0 quarantine does NOT route through the coercion
  (its silent 0 is a genuine AVInt) — untouched by any outcome. The coercion-site
  map confirmed exactly two files (eval as_i/av_fwiden fallbacks; rt ax_ci/ax_cf
  under the arith fns only). effectfloor 73/73; fixpoint, re-blessed, suite green
  at the 26GB cap.
- G0b (the s580 full flip; owner-signed post-census): 87e7398 — the quiet cell→0
  spec RETIRED: av_arith_die (interp, the X6 idiom) + ax_arith_die (native, the
  closure_arity_die precedent), one wording both tiers; numeric arms textually
  unchanged (typed-int IR probe: zero dispatcher routing); the two spec units
  rewritten as death-spec units (~40 value pins → ~60 death pins + concat
  survivors; the ipua comparison pins untouched); X6 deaths moved one step earlier
  exit-unchanged; 17n0 untouched; the wr0n-era comments rewritten. s580 CLOSED as
  a deliberate spec change. Both seeds re-blessed; suite 980/980 at the 26GB cap.
- G1 (std/trace: Tracer + fold replay): 9173bdb — TN{id,r,c} + typed projections (the
  doctrine's first customer); TTrace/Tracer (X4-mirror ops, all-tail record-only);
  replay kernel-generic via the caller-injected pack (the library never names a dim —
  the F5 obligation held); tape_cell/tape_id reused verbatim (zero ad.ax edits).
  Pinned: the f4 thesis (one circuit, two handlers, bit-identical), DAG memoization,
  cross-module BOTH spellings bare-name (+ a test-local Eager over the library
  effect — un-probed by the critic, works), tape coexistence on one shared cell,
  zero live ax_eff. trace_tests 10/10 both tiers; no selfhost change — no re-bless;
  suite green.
- G2 (replay-as-circuit + placement): 7a51b4f — replay_c performs the SAME TTrace ops
  (the installed handler IS the execution semantics; the lockstep-id trick makes
  exec-id == captured-id by construction — no remap, no marshalling; the X4-promotion
  stop-hatch never fired). The library Eager graduates (pack-injected, dim-agnostic);
  Grad lives with the consumer. capture→differentiate BIT-IDENTICAL to direct
  backprop (the three-way pin, both tiers — NEW-2 answered by construction).
  BOUNDARY REFINED (supersedes the Consequences wording where they differ): replay_c
  is NATIVE under AMBIENT install (static handler resolution — zero ax_eff, pinned)
  and the named 5ccu refusal under DIRECTED install (loud, never silent; pinned) —
  the ambient-install-for-native doctrine stated in the header.
  graph_capture_tests 8/8 both tiers; G1's pins untouched; lib-only, no re-bless;
  suite green.
- G3 (demo + pins + close): 7004ba3 — graph_capture.ax (exit 0, sweep-integrated,
  tiers byte-identical, zero live ax_eff): the four-way equality + the gradient
  agreement as checked values; the boundary taught in prose; the teaching path
  extended; trace.ax's final map. HEADLINE FINDING (beaded artex-3hr4): a native
  binary monomorphizes a performing fn to ONE ambient handler — two distinct ambient
  handlers over replay_c in one binary segfault SILENTLY (the suite's per-test interp
  tier can never co-locate two; only a real binary does) — the demo routes all
  replay_c sites through Grad (the primal falls out of the performed replay) with
  the Eager combo pinned separately; fix forks recorded on the bead (per-with-site
  specialization vs the named ≥2-handler refusal). Suite green at the 26GB cap
  (86 units, 28 pinned examples).

**Corrections (the G3 reality sweep):** the Consequences' boundary line is DOUBLY
superseded — G2's install-spelling gate (ambient→native, directed→5ccu) AND G3's
handler-uniqueness gate (one ambient handler per performing fn per binary,
artex-3hr4). Decision 1's census-gate wording: the census was INFORMATIONAL, not
blocking — it found the customer (the dynarith spec units) and the owner signed the
full flip anyway (G0b); record the gate's real semantics as hit ⇒ walkthrough, not
hit ⇒ abort. Decision 4's horizon framing is now understated: the captured graph is
a LIVE, differentiable, native object — the L8/q54/6p8 lanes inherit a graph that
already round-trips capture→execute AND capture→differentiate, not merely a lowering
substrate. Residuals carried: the 0vlh import-spelling wart (un-narrowed since G1);
the ukcj wrapper tax (paid as predicted at every Dyn→typed boundary in the demo);
artex-3hr4 (the campaign's one new compiler defect).
