<!-- opus-4.8 · 2026-08-27 · context: the DL-framework L3 first rung ("devices are handlers" —
     the 2026-08-17 strategy, docs/handoffs/2026-08-17-queue-closed-after-the-horizon.md:106).
     Standing on ADR-0137 (tensor AD as handlers — TForward/TBackprop/TMemo) + ADR-0139
     (the closure-effect semantics: fill-gaps/captured-wins, caps invalidate at region close).
     Produced at HEAD ef044f7 (tree clean) WITH probes — the toolchain was free; every probe
     lives in /tmp/l3-probes/ (p1-p3, f3/f4/f6), run via `scripts/ax <check|run|emit>` under
     `( ulimit -v 16777216; timeout 300 ... )`. Headline probe results: the L3 thesis is a
     MEASURED FACT — ONE circuit fn under TWO handlers (Eager executes / Tracer captures) runs
     BIT-IDENTICALLY (eager out == trace-then-replay out), both FULLY NATIVE (zero live
     ax_eff), the captured graph replayed by a plain fold (f4); a library-declared effect +
     handler INSTALLS across modules by an importing unit's `with c = Tracer {}` with NO import
     of the handler name — std::trace is buildable TODAY (f3, the 0vlh re-probe settled); a
     Tracer region NESTS inside an outer all-tail region natively, no jgnj degrade (f6); and
     the Tracer IS the ADR-0137 X5 tape generalized — same caller-owned cell, same id
     allocation, forward-op nodes instead of backward edges (F1). One live-hazard confirmed:
     raw field access on a REGION RESULT reads slot 0 silently-wrong natively (p2: 107/107/107),
     fixed by the F-10 typed projection (p3: 107/2/5) — the known Dyn-boundary discipline. -->

# Graph capture — the options brief (DL-framework L3, first rung)

*A pre-ADR decision brief. Sibling of `tensor-ad-options.md` and `parametric-grad-options.md`;
input to the probe-based critic pass and then the owner's 1-by-1 fork walkthrough. The charter:
build the FIRST rung of L3 — **the graph-capture handler** (a Tracer over the same program the
ADR-0137 eager handlers run) + what placement minimally needs. NOT the full device story: no
MLIR/SPIR-V lowering, no real GPU, no graph optimization, no vmap build, no 0vlh resolver.*

**Motivation, one sentence.** The eager-vs-traced schism both PyTorch and JAX fight to the death
is, here, two handlers over one program: ADR-0137 already ships the eager device (TForward runs
kernels immediately), and the probes show the Tracer is the SAME program with a recording handler
installed instead — captured-then-replayed values are bit-identical to eager, fully native, and
the recorder is the X5 tape with forward-op nodes swapped in for backward edges (no new machinery).

---

## 0. On the table, already made, deferred

**On the table:** F1 the trace carrier + graph representation; F2 replay + the two-handlers-one-
program claim; F3 library exportability (the 0vlh re-probe); F4 placement's v1 shape; F5 vmap as a
batching handler (assess-only); F6 the AD composition (capture∘differentiate).

**Already made, and this brief conforms to it:**
- Devices are handlers; the eager handler is ADR-0137's TForward/TBackprop (kernels execute in
  tail clauses, native by compile-away). The T3 confusion pin proved handler composition sound.
- The X5 tape (ADR-0137, autodiff_tensor.ax:153-199 + ad.ax:502-604) is ALREADY a graph-recording
  handler in miniature: all-tail clauses record each node's local edges into a caller-owned cell
  (`tape_cell`/`tape_id`/`tape_put`, ad.ax:539-556), keyed by creation-ordered ids, swept by a
  library fold AFTER the region (`tape_pull`, ad.ax:593). Replay-safe by construction: all-tail
  ⇒ one-shot compile-away, no driver, no re-execution (the cvgn note, autodiff_tensor.ax:158-161).
- The closure-effect semantics (ADR-0139): fill-gaps/captured-wins; capabilities invalidate at
  region close. A Tracer capability is region-scoped — the cell outlives the region (caller-owned),
  the capability does not.
- Effects resolve over the ASSEMBLED unit's ftable (@op:/@e:/@h: keys), NOT by selector import
  (0vlh's ADR-0135 V4 narrowing); typed projections at every Dyn boundary (the F-10 discipline,
  autodiff_tensor.ax:12-13); performs stay in `let` position (ANF/cvgn).

**Deferred, explicitly (the "L3 rung 1 does NOT do" list):** MLIR/SPIR-V lowering and real GPU/QPU
execution (the q54 horizon — re-premised on the .ax floor, its bead's PREMISE CORRECTION);
compiling the graph rather than folding it (the L8/afz0 horizon, F2); graph optimization passes
beyond trivial constant-fold/DCE; vmap's BUILD (F5 is design-only — do not foreclose); the second
real device + its cost frame (6p8/q54); the 0vlh resolver (F3 shows it is NOT needed for v1 — kept
as a trigger); multi-shot/replay tracing (all-tail only).

---

## F1 — the trace carrier + graph representation

The load-bearing question: is the Tracer literally the X5 tape generalized, or does it need its own
carrier? **Probed (p1): it is the tape generalized.** A Tracer handler whose clauses do NOT execute
the kernel — they allocate a node id, record `[op-tag, operand-ids]` into the caller-owned cell,
and `resume` with a passthrough carrier `TN{id, r, c}` (shape as plain int fields, no primal
buffer) — checks clean and runs. The recorded 2-op graph (leaf x=0, leaf w=1, mm=2, relu=3) is a
flat id-keyed dict, creation-order == topological order — the tape's exact shape with forward-op
nodes where the tape holds backward closures. The region emits **zero live `ax_eff`** (p1.ll: 0
call sites, 15 declares only) — all-tail ⇒ compile-away, same as the tape.

**Dims:** available as int fields on the carrier (`a.r`/`b.c` in the clause, p1). The X3 nat-param
struct headers (TNode[M,N]) give the TYPED upgrade — a `TNode{id}` whose shape is in the type, so
the recorded shape is check-time — but v1 does not need it: the graph rep is dynamic id-keyed
records either way, and shape flows as fields.

**The hazard (p2/p3, confirmed, NOT new).** Field access on the region RESULT reads slot 0 silently-
wrong natively: `ty.id` (slot 0) reads correct = 3, but `ty.r`/`ty.c` (slots 1,2) BOTH read 3
(p2: 107/107/107 where 107/2/5 is right, exit 0, silent). The region result is Dyn — this is the
il1r Dyn-boundary misread, tier-divergent (the interp resolves by name). The F-10 typed projection
is total (`fn tn_id(y: TN) -> i64 { y.id }`, p3: 107/2/5 exact). Clause-INTERNAL binder reads are
fine (X1 typing, f4's `a.p`/`a.id`). So the carrier's discipline is exactly autodiff_tensor.ax's:
every graph-result crossing goes through a typed projection; raw `.field` on a region result is a
silent-wrong trap.

**Recommendation:** the Tracer IS the generalized tape — reuse `tape_cell`/`tape_id` verbatim, add
forward-op node records (`op:`/`in:` keys) beside the tape's edge records; carrier is a passthrough
`TN{id}` (X3-typed `TNode[M,N]` when the shape should be check-time). Do NOT invent a new cell. The
F-10 projection discipline is normative and load-bearing here, not stylistic (p2 is silent-wrong).

## F2 — replay + the two-handlers-one-program claim

**Probed end-to-end (p1 + f4), the headline.** The replay engine's v1 form is an interpreter over
the graph in ordinary Artex — a fold walking the cell in id order, executing each node's kernel via
literal-typed wrappers (`mm22`/`rl22`, the X4 Dyn→shape absorb), memoizing values in the cell
(p1's `replay`). Record a 2-op graph under Tracer, replay by the fold: **`[[0.5,1.0],[1.5,2.0]]`,
bit-identical to eager** (`relu(matmul(xv,wv))` direct). f4 seals the two-handlers claim: ONE
`circuit` fn, installed under **Eager** (clauses run `matmul`/`relu` now) and under **Tracer**
(clauses record), both native (0 live `ax_eff`), eager-out == trace-then-replay-out at every
element. The eager-vs-traced schism is two handlers over one program — measured.

Compiling the graph (batching the replay's BLAS calls, lowering to MLIR linalg) is OUT of v1 —
the L8/afz0 horizon. Named, not built. The replay fold is ordinary code, so a replay that calls
`matmul_blas` rides free exactly as ADR-0137's adjoint clauses do (c2 measured BLAS-in-clause
native; replay is not even in a clause) [source: ADR-0137 §F7/c2 — not re-probed here].

**Recommendation:** ship the fold-replay as v1 (`std::trace::replay`, a `tape_pull`-shaped library
sweep — the executable semantics). The compiled-replay seam is the L8 handoff; name it in the ADR
as the single forward reference and DO NOT let v1's cell shape foreclose it (id-keyed records lower
to an SSA graph mechanically).

## F3 — library exportability (the 0vlh re-probe — the decision this rung waited on)

**Probed (f3), and it settles 0vlh's remaining wall for the L3 shape: WORKS TODAY.** A library
module `tlib/graph.ax` declares `effect Trace` + `handler Tracer` + a `pub struct TN` + pub helper
fns. A separate importing unit `use tlib::graph::{TN, tr_cell, replay, ...}` writes its OWN circuit
(performing `c.tmm`/`c.trl` by the capability spelling) and INSTALLS the library handler with
`with c = Tracer { .. }`. Check ok, native (0 live `ax_eff`), correct replay. **The handler name
resolves across modules via the assembled-unit ftable with NO import** — and importing it is in
fact refused (`use ...::{Tracer}` → AX0007 "not pub", f3 first run), so the working spelling is
"name it in `with` position, do not import it". There is no `pub effect`/`pub handler` keyword
(parse.ax:1223-1231 has none) and none is needed: `with c = Tracer` and `c.tmm(..)` key off @h:/
@op: over the flat deps-first ftable (module_src resolves `use a::b` → `<unitroot>/a/b.ax`,
llvm.ax:5234-5261). This is exactly what `with GPU {}` needs.

The narrow residue 0vlh names — a consumer PERFORMING by a selector-IMPORTED free-op spelling
(ambient `perform tmm` with `tmm` imported) — is NOT the DL shape: devices hand the user a
capability (`with c = Device`), the user performs `c.op`. v1 needs none of the resolver work.

**Recommendation:** build `std::trace` (and later `std::nn::Device`) as an ordinary library module
declaring the effect + handlers TODAY; the consumer installs via `with`. The 0vlh resolver stays a
trigger-armed bead (fires only if a customer needs the ambient selector-imported perform); this
rung does not wait on it. File the AX0007-on-handler-import as an ergonomic wart to reword ("handler
names install via `with`, not `use`"), not a blocker.

## F4 — placement's v1 shape

v1 placement is **handler SELECTION, stated honestly** — `with CPU { }` / `with Eager { }` chooses
WHICH handler executes the kernels (f4: Eager = the TForward-class device, kernels in tail clauses,
native), `with Tracer { }` chooses capture. Both are installations over the same program (F2). That
is the whole of v1: no device memory, no second ISA, no dispatch by hardware attribute. The Eager
handler executing `matmul` in a clause is measured native (f4, 0 `ax_eff`); swapping it for
`matmul_blas` rides the same seam (ADR-0137 c2). Placement-as-installation composes with AD for
free — an Eager device clause and a TBackprop adjoint clause are both all-tail.

The first REAL second device (GPU) is NOT this rung: it needs (a) the captured graph handed to a
backend — the q54 MLIR/SPIR-V path, re-premised on the .ax floor; (b) the L8 extern seam's
`call_sgemm`/FP-callN template (ADR-0136) to reach a device BLAS from replay; (c) the 6p8 cost
frame to CHOOSE a device by a cost quantale. All three are horizon, all named.

**Recommendation:** v1 = `with Eager {}` and `with Tracer {}` as two library handlers over one op
set, placement == selection. The ADR states plainly that GPU execution is graph-capture (F2) +
q54's backend + L8's extern seam, and that v1 builds only the capture half. Do NOT model device
memory or a placement lattice in v1 — it would foreclose nothing to add later, and speculating it
now is dead flexibility.

## F5 — vmap as a batching handler (assess-only)

The batching carrier is one more carrier on the SAME ops: a leading batch dim as one more nat
(TNode[B,M,N]-class), the X3 nat machinery already carries it (the T3 rank pack's deferral is the
only gap, not the effect model). A batching handler's clause reinterprets each op as its batched
form (matmul → batched-matmul over the leading dim); vmap∘eager and vmap∘trace are two more
installations. Nothing in v1's design forecloses it: the op set is kernel-granularity (one clause
per op, F1), the carrier is a struct the handler owns, and handler composition is sound (T3) — a
batching handler nests over Eager/Tracer exactly as f6 nests Tracer over an outer region. The one
thing v1 MUST NOT do: bake a rank into the op signatures below what X3 allows, or hard-code 2x2
into the effect row in a way that a batch dim cannot ride. autodiff_tensor.ax's demo IS 2x2-literal
(the p3h dim-generic-op fence) — so vmap wants the rank-generic op declaration that ADR-0136's
`Tensor[Dims...]` deferral still owes. **Verdict: design-compatible, build later; the only v1
obligation is to keep the op set rank-generic-ready (do not over-specialize the effect row).**

## F6 — the AD composition (capture∘differentiate)

**Probed the nesting SHAPE (f6): native, no degrade.** A Tracer (capture) region nested INSIDE an
outer all-tail handler region (a TBackprop/TForward stand-in) — both compile away, 0 live
`ax_eff`, correct result, and crucially **no jgnj "running on the dynamic tier" skim note** (f6:
grep NONE). Both regions all-tail ⇒ both take the one-shot lowering; the nesting does not hit the
jgnj cliff (which fires only when inner clauses perform against the ENCLOSING instance — the
HVP/forward-over-reverse shape, ADR-0137 F4). So the jit∘grad / grad∘jit NESTING is native for the
all-tail composition.

The full SEMANTICS — a single carrier that is BOTH a trace node AND a dual (so capture-then-
differentiate yields a differentiable graph, or the tape records adjoint-bearing nodes) — is a
carrier-fusion question, not a nesting-cliff question, and is v2. v1's supported direction:
**differentiate-then-capture is the natural one** (the TMemo tape already IS capture-of-the-reverse-
pass — autodiff_tensor.ax:169-199 records the adjoint graph), and capture-then-replay-then-
differentiate works because replay is ordinary code an AD handler can wrap. Capture-OVER-a-live-
adjoint-instance (Tracer clauses performing into an enclosing TBackprop) is the jgnj-class shape —
dynamic-tier-with-note if it ever arises, same posture ADR-0137 shipped.

**Recommendation:** v1 supports differentiate-then-capture and capture-then-differentiate-via-
replay (both all-tail, native, f6). State that the fused dual-trace carrier (a node that is
simultaneously differentiable) is v2, and that Tracer-into-a-live-adjoint is the jgnj degrade, not
a silent wrong. Pin f6's no-degrade nesting as an acceptance test.

---

## 7. Proposed shape (the ladder, for the walkthrough)

Each slice gated (rebuild-native + ax-test + re-bless where selfhost changes — but NOTE: this rung
is almost entirely LIBRARY + example `.ax`, so most slices touch no codegen):

1. **G1 — `std::trace`** (library): the Trace effect + Tracer handler + the caller-owned graph cell
   (reuse `tape_cell`/`tape_id`/`tape_put`, add `op:`/`in:` forward-node records) + `replay` (the
   `tape_pull`-shaped fold) + F-10 typed projections. Carrier `TN{id}` (X3-typed `TNode[M,N]` if
   shape-at-check is wanted). Pins: p1's record→replay==eager, 0-`ax_eff` IR pin.
2. **G2 — the two-handler demo** (compiler/examples/graph_capture.ax): ONE circuit under Eager and
   Tracer, bit-identity pin (f4), the cross-module install pin (f3 — the lib/consumer split IS the
   teaching exhibit for "devices are handlers"). Pins: eager==trace-replay, native both, f6's
   no-degrade nesting.
3. **G3 — placement selection** (library): `with Eager {}` / `with Tracer {}` as the v1 placement
   surface; the ADR states GPU = G-capture + q54 + L8, unbuilt. No new codegen.
4. **File, don't build:** the fused dual-trace carrier (F6 v2); vmap (F5 — keep the op set rank-
   generic-ready); the 0vlh ambient-perform resolver (trigger-armed); the AX0007-on-handler-import
   reword (ergonomics); the compiled-replay/MLIR seam (F2 → L8/afz0/q54).

## 8. What the probe critic should fire at

**[source] claims (unprobed or thinly probed, load-bearing):**
1. **BLAS in a replay fold / Eager clause demoting under a driver** (F2/F4): asserted native from
   ADR-0137 c2 (a NON-TAIL clause riding the driver called `matmul_blas` native). This brief's
   handlers are all-tail (compile-away, no driver) — the driver-riding replay case is NOT re-probed
   here. Build an Eager/replay that genuinely engages the msw driver and calls `matmul_blas`;
   confirm native (or honest demote).
2. **X3-typed carrier through clauses** (F1): the probes use a PLAIN `struct TN` (dynamic int
   fields), not the nat-param `TNode[M,N]`. The ADR-0137 tape uses `TNode[M,N]` and works, but a
   TRACER's `TNode[M,N]` whose shape must be inferred from a Dyn payload was not probed — re-run p1
   with `TNode[M,N]` carriers to confirm shape-at-check survives the record path.
3. **The graph beyond 2 ops / non-chain topology** (F1/F2): p1's graph is a 2-op chain with 2
   leaves. A fan-out/DAG (a node consumed twice) and a deeper graph (8+ nodes) were not replayed —
   confirm the id-order fold handles re-used nodes and that replay memoization matches eager on a
   diamond. (The tape's `tape_pull` handles fan-out; the FORWARD replay is asserted to by symmetry.)
4. **module_src / assembled-unit keying at scale** (F3): f3 is one lib module + one consumer. A
   THREE-module diamond (effect in A, handler in B, consumer C) and a handler declared in a
   DIFFERENT module from its effect were not probed — confirm the @h:/@e: keys still assemble.

**Probes to re-fire or extend:**
5. **Tier twins.** Every probe ran native only. Re-fire p1/f3/f4/f6 on the interpreter
   (`run_program` twins) — the two-handler bit-identity and the cross-module install are asserted
   native-only; ADR-0137's tier-divergence bug crop (the il1r slot-0 class, p2) makes tier-equality
   non-obvious. p2's silent-wrong region-result read is EXACTLY the class that diverges.
6. **p2's silent-wrong severity.** Raw region-result field access reads slot 0 silently (exit 0) —
   quantify: is it the whole il1r class, or does the Tracer's specific `TN{id}`-first layout make
   `.id` accidentally safe (slot 0) while shape fields trap? A Tracer author reading `ty.id` raw
   gets the RIGHT answer (slot 0), which is a worse trap than always-wrong — pin it.
7. **f6 direction.** f6 nests Tracer inside an outer region that does NOT perform into the inner —
   the benign case. Probe the malign case (inner Tracer clause performs against the outer instance)
   to confirm it hits the jgnj loud-degrade and not a silent wrong, before the ADR states F6's
   boundary.
8. **The empty-graph / single-leaf replay** and a Tracer region that captures ZERO ops (identity
   circuit) — edge cases the fold's `k <= out` bound should handle; not probed.

## 9. CRITIQUE FOLD (probe critic, at ef044f7 — probes /tmp/l3-critic/)

All §8 targets fired + the tier twins (the author's native-only caveat). Values are
tier-identical EVERYWHERE; the forks all survive, three STRENGTHENED, one corrected.

**The new bead (required before G-slices ship raw field reads):** `struct_of_expr`
(parse.ax:4150-4164) has NO AWith/AWithCap arms — a field read on a REGION RESULT
falls to "" → the name survives → native slot-0, silently, tier-divergent (interp
correct by tag). il1r's family (that bead is CLOSED — call-results fixed, the refusal
doesn't fire here) at a new seam; isolation proven (same program, only the receiver
node differs: call-result 2/5 correct, region-result 107/107 wrong). Fix shape: the
two arms recurse into the region body's tail (the ALet pattern). The id-first TN
layout makes `.id` accidentally correct — the trap teaches nothing.

**NEW-1 (evidence corrected):** the brief's p2 "exit 0 silent" is wrong — p2 exits 1
(its own assertion catches it). The TRUE silent-exit-0 case is p1's shape read — the
brief's own headline probe carried a silently-corrupted "3x3" undetected.

**NEW-2 (F2/F6 precision):** the shipped replay FOLD calls kernels directly — an AD
handler wrapping it intercepts NOTHING; the fold is non-differentiable as written.
Capture→replay→differentiate needs REPLAY-AS-CIRCUIT (the replay performs the ops, an
AD handler executes them) — a second, different replay. The ADR states this; the fold
stays the fast path.

**NEW-3 (F6 boundary refined):** the jgnj degrade fires on a DIRECTED clause-cross-
perform against an enclosing capability instance in a driver-bound handler — the
ambient all-tail cross-perform compiles away native (probed). When it fires it is
LOUD (note + surviving ax_eff), confirmed.

**NEW-4 (F3 stronger):** ambient `with Tracer {}` + performs-rows + bare-name library
ops compose cross-module on BOTH tiers. The only wall is `use`-IMPORTING an op/handler
name (AX0007) — never needed. The 0vlh residue for the DL shape is an ergonomic wart,
not a functional gap. F3's directed-only framing is withdrawn.

**Also verified:** the tape/Tracer cell-sharing is collision-free (disjoint key
families, shared "n" counter is correct id allocation); Eager→Tracer→Eager sequences
leak nothing (the V3 invalidation composing correctly); diamond fan-out replays
memoized (NOT chain-only); zero-op/single-leaf edges hold; spz sees through Tracer
regions. Anchor drift: none.

## 10. DECIDED — see §11 after the owner walkthrough.

## 11. DECIDED (owner walkthrough, 2026-08-27 — all four questions signed)

- **G0/F1 = BOTH, the owner's synthesis**: the typed-projection DISCIPLINE becomes
  normative doctrine (region results project through typed accessors — stated in the
  lib headers and the ADR) AND the artex-r50k fix ships with it (the two
  struct_of_expr arms — the raw-read trap dies rather than being documented around).
  The fix follows the discipline; the discipline outlives the fix (it is what makes
  dims/types flow, not just what avoids the bug). Tracer = the tape generalized
  (collision-free, proven).
- **F2/F6 = BOTH REPLAYS, layered**: the fold (fast path — DAG-capable, proven) AND
  replay-as-circuit (the replay PERFORMS the ops, so AD/device handlers compose —
  the critic's NEW-2 answered by building the second replay, not caveating the
  first). capture→differentiate lands this campaign.
- **s580 = LOUD DEATH, census-gated**: AVData-in-arithmetic dies named both tiers
  (the 0128 lineage; the X6 confusions rode the quiet spec in). The census runs
  FIRST; any legitimate quiet-0 customer found returns to the walkthrough instead
  of shipping.
- **The G-ladder confirmed**: G0 (r50k + the discipline + the s580 census/flip) →
  G1 (std/trace: the Tracer + fold replay, cross-module both spellings) → G2
  (replay-as-circuit + placement-as-selection) → G3 (the demo + econ pins + ADR
  close). Stop-per-slice, Opus gate-holders.

Design ACCEPTED → ADR-0140.
