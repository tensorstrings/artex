<!-- fable-5 · 2026-08-20 · context: epic artex-v9ch T6 (tensor AD — ADR-0132's last slice),
     standing on ADR-0135 (effect regions over the buffer floor) + ADR-0136 (the linalg pack,
     L1–L9 landed). Produced at HEAD 693be7c (tree clean) WITH probes — the toolchain was free;
     every probe lives in /tmp/t6-probes/ (p1–p9e), run via `scripts/ax <check|run|emit>` under
     `( ulimit -v 16777216; timeout 300 ... )`. Headline probe results: the training loop fits
     THREE WAYS BIT-IDENTICALLY (hand / handler-forward / handler-reverse, w→1.9999994476636248,
     zero live ax_eff — handler tensor AD is native TODAY on the Dyn carrier); matmul's whole
     reverse rule is ONE 8-line clause (p6, exact gradients); matmul_blas composes INSIDE clauses
     natively under BOTH spellings (p7); and THREE live bug candidates were found — the clause
     dim-evidence seam (payload dims ground to 0: silent 0.0 vdot both tiers, p3b2/p3d), the
     clause-inline field-access/closure shape (silent -inf fwd, SIGSEGV rev, p5 vs p5b), and
     operator-on-Mat-results dim loss (p9d/p9e, the artex-0xgm family). -->

# Tensor AD — the options brief (epic `artex-v9ch`, slice T6)

*A pre-ADR decision brief. Sibling of `linalg-pack-options.md` and
`effect-buffer-floor-options.md`; input to the probe critic and the owner's fork walkthrough.
The charter: extend handler-AD (ADR-0132 T0–T5, scalar) to the tensor carriers ADR-0136 built —
the DL strategy's L2 layer — and pay the artex-52fy granularity verdict T5 left owed.*

**Motivation, one sentence.** The thesis is now a measured fact, not a plan: matmul is ONE
effect op with ONE ordinary-code adjoint clause (`dA = dC·Bᵀ, dB = Aᵀ·dC` via the pack's own
`matmul`/`transpose` — probe p6, exact gradients, native), where JAX needs `custom_vjp` and
loses forward-differentiability; what T6 actually decides is the carrier, the op set, and three
seam bugs the probes surfaced.

---

## 0. On the table, already made, deferred

**On the table:** F1 the tensor dual/adjoint carrier; F2 granularity + the effect-op surface
(and the clause dim-evidence seam); F3 forward/reverse structure; F4 the jgnj boundary; F5 the
52fy verdict; F6 API + demo surface; F7 economics.

**Already made, and this brief conforms to it:**
- One derivative construct: effects are the primitives, handlers are the modes, nesting is
  higher order (ADR-0132). Capability-canonical routing; ANF performs; typed projections at
  every Dyn boundary (§7 F-10); seeds built OUTSIDE regions; plain-fn algebra in `lib/std/ad.ax`,
  effect + handlers colocated with circuits (AX0007 placement law, ad.ax:1-15).
- The T5 shape rule (fan-out ⇒ fold, chain ⇒ backprop) and the DECIDED block
  (ad-economics-t5.md): option 3 shipped, 52fy filed with its trigger, puxf.3 shelved.
- Replay semantics + birth-locality (ADR-0135 decision 3); fresh-allocating kernels, never
  mutating inputs (vec.ax:50-57); extern/`call_sgemm` stay-rejected under DRIVER walks
  (ADR-0136 L8) — but see F7: clause bodies sit outside that gate, measured.
- AX0029: driver-reachable clauses marshal ≤3 op payload slots; tail clauses take any arity
  (re-pinned at HEAD, p2/p2b: 4-arg non-tail refused positioned, 4-arg all-tail runs).

**Deferred, explicitly (the "T6 does NOT do" list):** the jgnj per-slot parent-cursor rung
(nested tensor AD stays a loud dynamic-tier degrade — its own P1-class slice); parametric
`grad(f)` over fn values (artex-j8g4 stands; circuits ride by name); jets-over-tensors (nothing
blocks it — the Jet algebra is carrier-agnostic — but no customer; do not build); in-place
accumulation (lin ownership, the capability-object rung); device placement (L3); vmap/batching;
rank-generic `Tensor[Dims...]` (ADR-0136's deferral stands).

---

## F1 — the tensor dual/adjoint carrier

Probed, all three candidate routes:
- **(a) pair-of-buffers struct with dim-typed fields** (`TDual { p: Mat[f32,2,2], t: ... }`):
  concrete-dim fields DO keep dims through field access for kernel calls (p1: `vdot(a.p, a.t)`
  = 11, end-to-end) — but the generic form is refused named (`struct TDualN[N]` → AX0005
  "data-header nat parameters are a designed follow-on, ADR-0130", p1b), so route (a) means one
  struct per shape, hand-monomorphized — not a library. And the forward-matmul pair struct
  SIGSEGVs at run through an op (p9) — isolated NOT to the effect boundary but to
  operator-on-Mat-results dim loss (p9d/p9e below), a live hazard sitting on this route.
- **(b) parallel handles** (primal + tangent as separate payload slots): binary ops need 4
  slots — refused on any driver-reachable clause (AX0029, p2). Only all-tail handlers escape,
  and the fold-spec twin can never be written. Rejected.
- **(c) Dyn-field struct carrier** (the BDual precedent, ad.ax:109-113: `struct TD { p: Dyn,
  bp: Dyn }` — nominal struct, Dyn payload fields): THE MEASURED WORKING ROUTE. The full
  training loop runs on it, three ways, bit-identical, fully native (p5b); the matmul adjoint
  runs on it (p6). Dims dissolve at the field — they re-enter through typed algebra fns (F2).

**Recommendation: (c)** — `FD {p, t}` forward and `TD {p, bp}` reverse carriers, Dyn fields,
2 payload slots per binary op (under the ceiling with room for a fold-spec `dev` cell), typed
projections (`tdp`/`tdpull`) per the F-10 discipline. Route (a) is the recorded upgrade when
ADR-0130's data-header nat params land; nothing in (c) forecloses it.

## F2 — granularity, the op surface, and the clause dim-evidence seam

**The seam finding (this fork's load-bearing probe).** A clause body is NOT a fully typed call
site today: op payload dims ground to ZERO inside clauses. `t_dot(a: Vec[f32,2], ...)` with
`resume(vdot(a, b))` checks clean and answers **0.0 where the direct call answers 11.0** — the
IR shows the clause emitting `ax_vdot(a, b, i64 1)` (evidence = tagged 0) where the direct site
passes tagged 2 (p3b2 + p3b2.ll:2663 vs :2207); the interpreter twin agrees at 0.0 (p3d) — a
tier-consistent SILENT WRONG. Corollaries, all probed: an indexed read in a clause dies on the
L3 guard ("dim-carried length 0", p3e — loud, thanks to ADR-0136 L3); op RESULTS are dimless
(`mat_at` on one refuses named "a Dyn argument has no shape", p3f); ops cannot be dim-generic
(`t_dot[N](...)` refused named, p3h); chained performs themselves check fine (p3g).
**The dodge is total: a monomorphic shim** — a plain fn whose literal-dim params re-ground the
evidence (`fn dot2(a: Vec[f32,2], b: Vec[f32,2]) -> f32 { vdot(a, b) }`) — restores exact
values through clauses (11.0/43.0, p4, zero live ax_eff). Bug to file: the evidence pass should
ground clause binder dims from the op's DECLARED payload types (always literal, per p3h) — a
compiler slice with p3b2 as its pin.

**Granularity.** One op per KERNEL, the row declared — each adjoint is one clause (the thesis,
measured at p6: `md_mm` is 8 lines, `dL/dA = [[11,15],[11,15]]`, `dL/dB = [[4,4],[6,6]]`,
exact). The generic `t_apply(tag, args)` alternative erases the row (one op's grade/mult facts
for every kernel), buys nothing, and still pays the seam. **v1 op set** (what the linalg-demo
training circuit needs, linalg.ax:68-80): `t_matmul`, `t_matvec`, `t_add`, `t_sub`, `t_scale`,
`t_relu`, and a FUSED `t_sqloss` (self-dot) — the fusion kills the circuit's only fan-out (err
used twice in `vdot(err, err)`), and the reduction adjoint is the broadcast of the scalar seed
(`mfill(d)` / `vec_tabulate(N, fn(i) => d)` — probed inside p6's `md_sum`). `t_sum` rides the
same shape when a customer wants it.

**Recommendation:** kernel-granularity ops on the (c) carrier; v1 spells the algebra in plain
fns over shims at the demo's dims; the clause-evidence fix is the ladder's compiler slice, and
un-shimmed dim-generic clause algebra is its acceptance test.

## F3 — forward and reverse over tensors

Both probed end-to-end on the training loop (p5b): **forward** lifts the Dual algebra (tangent
= the op's JVP: `FD(dscale(xs, w.p), dscale(xs, w.t))`); **reverse** lifts BDual to vector
pulls — pullbacks are closures that ALLOCATE fresh vectors (`dscale`/`ddot` inside `fn(d) =>`),
built in clauses, run after the region. All-tail clauses; seeds outside the region (T2's
discipline, held); gradient-of-scalar-loss-wrt-params is the probed shape (seed `TD(w, fn(d)
=> d)`, project via `tdpull(l, 1.0)`). All three fits converge bit-identically and the unit
carries ZERO live `ax_eff` (p5b.ll) — first-order tensor AD is native today.

**The discipline finding (new, normative for the ADR):** carrier construction MUST live in
plain algebra fns — the clause-INLINE spelling (field access + `fn(d) =>` directly in the
clause body) produces silent wrong forward (−inf) and SIGSEGV reverse (p5 vs p5b, the only
delta). File as a bug candidate (silent-wrong class); until fixed, the T2 "clauses only route:
`resume(algebra(..))`" rule is load-bearing, not stylistic.

**Recommendation:** ship both modes; backprop-canonical for the training shape (one pull per
step); forward for JVP/directional uses. The fold-spec tensor twin is OPTIONAL (its non-tail
clauses meet AX0029 at `dev + 2 operands` exactly, autodiff.ax:139-144) — write it only as the
equal-pin oracle if the ADR wants one; the p5b hand-equality pin already serves.

## F4 — the jgnj boundary, stated honestly

- **Native-correct today (measured):** first-order forward (p5b fwd), first-order reverse
  (p5b rev, p6 — all-tail, perform-free clauses; zero ax_eff), BLAS-in-clause (p7).
- **Loud degrade today (measured):** any nesting-mode shape — an install hosting an inner
  region whose math routes through the enclosing instance (the HVP/forward-over-reverse
  class). The tensor version behaves exactly as T3/T4 recorded: the jgnj skim prints "effect
  shape not AOT-native yet — running on the dynamic tier" and answers CORRECTLY (p8: 30, the
  right value). No silent wrong anywhere on the boundary.

**Recommendation:** T6 states the boundary and pins one degrade shape; the per-slot
parent-cursor rung stays jgnj's own slice. Tensor HVPs are dynamic-tier-with-note until then —
same posture T4 shipped with (`ad3dyn` precedent).

## F5 — the artex-52fy granularity verdict (owed)

The counts: the probed training step is **3 kernel ops** (72 clause entries across the whole
24-step fit) where the same fit at scalar granularity is ~3N+2 ops per step (N=4096 → ~12k);
an L-layer MLP forward is ~2L kernel ops, a CHAIN — no reuse, no fan-out, backprop linear
(T5's chain row). The Pearlmutter–Siskind law is carrier-independent (the closure algebra is
identical — ad.ax bmul's double-pull IS p5b's `gpair_add` double-pull), so the 3^d regime
does not vanish — it moves: a residual/shared-subterm tensor circuit (`y' = f(y) + y`, weight
sharing) re-creates 2^d pulls where each pull now costs a KERNEL, not a scalar op [source —
asserted from T5's measured 3^d law + p6's structure; no tensor tower was timed]. Fused ops
(F2's `t_sqloss`) eliminate the local reuse every loss head would otherwise pay.

**Verdict: (b) — the trigger stands, NARROWED AND SHARPENED.** Tensor granularity makes the
fan-out count structurally small for chain-shaped nets (the v1 demo class — 52fy has no
customer there), but a residual-shaped tensor circuit is a legitimate future customer and at
kernel cost per duplicated pull it is a WORSE one. Recommend: 52fy stays open, not built in
T6; its trigger re-worded to "the first residual/shared-subterm tensor circuit that must ride
backprop"; the tape variant remains T2-scale library work whenever it fires.

## F6 — API + demo surface

- **Demo:** replace linalg.ax's hand-gradient training loop (linalg.ax:68-80) with the
  handler-AD spelling — same fit, same convergence, gradient BY HANDLER. p5b is the measured
  proof this lands: hand and handler fits agree bit-for-bit (w → 1.9999994476636248, the
  linalg.ax pin's own value). The matmul-adjoint circuit (p6's shape) joins it as the thesis
  exhibit: JAX's custom_vjp miseries vs 8 ordinary lines.
- **Placement (house call):** pure tensor algebra (FD/TD carriers + the JVP/pullback fns +
  Dyn-vector helpers) → `lib/std/ad.ax` (the placement law); effect + handlers + circuits →
  a NEW `compiler/examples/autodiff_tensor.ax` (autodiff.ax is at 293 lines and native-pure —
  keep it that way; the quantum/quantumdyn precedent for the split).
- **Parametric `grad(f)` stays out** (artex-j8g4): circuits ride by name; `grad`-as-library
  (install, seed, project) works per T1's decision 5.

**Recommendation:** as above; T3 rank-3 ops stay out of v1 (t3.ax:11-13 records the pack side
as future T6-ladder work — nothing in the demo needs rank 3).

## F7 — economics (measured)

The training fit, 24 steps, three ways, same binary, native (p5b; wall clock, single machine):

| n (elements) | hand (control) | handler forward | handler reverse |
|---:|---:|---:|---:|
| 4,096     | 0.01 s | 0.03 s | 0.03 s |
| 65,536    | 0.27 s | 0.45 s | 0.45 s |
| 1,048,576 | 4.39 s | 7.24 s | 7.23 s |

All three produce bit-identical parameters at every n. The ratio is EXACTLY the kernel count —
hand runs 3 kernels/step, both handler modes run 5 (forward: 2×scale+sub+2×dot; reverse:
scale+sub+dot forward and scale+dot in the pullback): 5/3 ≈ 1.65 = the measured 7.24/4.39.
**The handler machinery itself costs nothing measurable at tensor granularity** — the whole
overhead is the adjoint arithmetic, which is the same arithmetic any AD pays. Matmul's adjoint
is 2 extra matmuls per primal matmul (p6's clause, structural) — the standard 3× ceiling.
**The BLAS headline (p7):** `matmul_blas` (dlopen + extern `call_sgemm`) inside a handler
CLAUSE is fully native under BOTH the ambient one-shot AND the directed driver spelling (zero
live ax_eff, correct 43) — the V5/L8 stay-rejected line gates REGION BODIES, and clauses sit
outside it: kernel-granularity AD keeps kernels (including borrowed BLAS ones) outside replay
extents by construction. That is the L0-orchestration story composing with AD for free.

---

## 8. Proposed shape (the ladder, for the walkthrough)

1. **X1 — the clause dim-evidence fix** (compiler): ground clause binder dims from declared
   op payload types; p3b2's 0.0 → 11.0 is the pin; the L3-guard death (p3e) flips to a value.
2. **X2 — the tensor algebra + carriers** (lib/std/ad.ax): FD/TD, Dyn-vector/matrix helpers,
   JVP + pullback fns for the v1 op set (fused `t_sqloss` included).
3. **X3 — the handlers + the demo** (compiler/examples/autodiff_tensor.ax): TFwd/TRev, the
   matmul-adjoint exhibit, the training loop replacing linalg.ax's hand gradient; pins: the
   bit-equality trio, zero-ax_eff IR pin, one loud-degrade nesting pin, odometer 3-ops/step.
4. **X4 — the two silent-wrong bugs** (file at X0, fix when sized): clause-inline
   field-access/closures (p5, −inf/SIGSEGV) and operator-on-Mat-results dim loss (p9d/p9e +
   the p9 struct-ctor SIGSEGV — the artex-0xgm family's operator member).
5. **File, don't build:** the 52fy trigger re-word (F5); jgnj unchanged; j8g4 unchanged.

## 9. What the probe critic should fire at

**[source] claims (unprobed, load-bearing):**
1. The tensor fan-out law (F5): 3^d/2^d duplication carried over from T5's SCALAR measurement
   by algebra-identity argument — no tensor tower was built/timed. Build one (depth 6-8
   residual chain of `t_matmul`+`t_add` reuse), count pulls, confirm 2^d at kernel cost.
2. rt.ax:1242's 3-slot marshalling: pinned at CHECK (AX0029, p2); the runtime truncation
   behavior itself untested at HEAD (unreachable through the gate — confirm no other door).
3. The seam root cause (F2): the IR shows evidence literal 1 (tagged 0) at the clause call
   site — the "evidence pass skips clause binders" mechanism is inferred, not source-read;
   find the actual site (ev_walk / clause emission) before the X1 slice is scoped.
4. `matmul_blas` in a REGION BODY (not clause) demoting under drivers — asserted from
   ADR-0136 L8; probe the demote note to complete p7's picture.

**Probes to re-fire or extend:**
5. p3d ran the only interpreter twin (0.0 agreement). Re-fire p5b/p6/p7 on the dynamic tier
   (force demotion or run_program twins) — tier-equality of the full training trio is asserted
   only natively.
6. p5's clause-inline breakage: minimize further — is it field access on struct payloads, ALam
   in clause bodies, or their combination? (p5 vs p5b is a whole-file delta.)
7. p9 family: the SIGSEGV (struct-ctor position) vs loud-guard (let position) split suggests
   the L3 guard is bypassed on the ctor path — a memory-safety hole worth its own minimal pin.
8. p2b's 4-arg all-tail acceptance: confirm the values marshal correctly (it exited 10 = sum —
   good) at 5+ args too; F1(b)'s rejection leans on the ceiling being real, not just gated.
9. The p5b timing table is single-machine, single-run; re-run ×3 and at one larger size before
   the ADR quotes the 1.65× as normative.

## 10. CRITIQUE FOLD (probe critic, 2026-08-20 at 693be7c — probes /tmp/t6-critic/ c1-c14b)

All §9 targets fired; anchors exact. Verdicts supersede the fork sections where they
conflict. **F4 DOES NOT SURVIVE AS WRITTEN** — everything else survives, several
strengthened.

**Headline CONFIRMED + honesty correction**: the three-way bit-identity holds at every
n tried (3..1M) and generalizes (c1: fit w AND b, different data/lr/steps — bit-identical
three ways). BUT the "same fit, same convergence" framing holds only at demo-scale: the
F7 table's lr=0.05/n at large n is marginally oscillating (w≈0.02 after 24 steps at
n=4096), not converged. The X3 demo swap uses converging data/lr.

**BLAS-in-clauses CONFIRMED, evidence replaced**: p7's "directed" probe never engaged
the driver (tail clause → one-shot compile-away; zero ax_ms calls in its IR — hollow).
The real evidence is c2: a NON-TAIL clause (1 ax_ms_start in IR, genuinely driver-riding)
calling matmul_blas → native, 0 ax_eff, correct. Clause bodies are not on the msw walk
(llvm.ax:2310-2340) — verified. Mid-clause dlopen/dlsym failure: clean loud death both
spellings. Cite c2, not p7-dir.

**The bug crop (all file-ready, filed as beads — see the X0 list):**
- (a) **Clause payload dims ground to 0** — exact site: clause binders are TyAny
  (typeck.ax:2924-2930 via lam_params :377-378), so infer_args binds no @dim: keys and
  ev_args hits its "0" fallback (typeck.ax:2654-2656 — whose "unreachable behind the N3
  gate" comment is FALSIFIED by clause bodies). Tier-consistent by shared elaboration.
  Fix: seed the clause tenv from the op's DECLARED payload types (always literal).
- (b) **Every field access on a struct-typed clause binder reads SLOT 0 natively** —
  worse and simpler than the brief's "field+closure" story (c4/c5 minimized: one field
  works, two reads both give slot 0). elaborate_fields never sees clause binders
  (parse.ax:2605-2624, elab_field :3354-3357); the emitter's "unreachable here" arm does
  str_to_int(name)=0 (llvm.ax:3264-3265) — the artex-il1r misread class, new instance.
  **TIER-DIVERGENT** (interp resolves by name, eval.ax:45: correct). p5-rev's SIGSEGV =
  w.bp reading w.p then closure-calling a float.
- (c) **Operator-on-Mat args mischaracterized**: the discriminator is ARG TRACKABILITY,
  not ctor-vs-let position — f32_ty_of (parse.ax:2796-2802) has no AField arm, so
  matmul(a.p, a.p) + … falls to SCALAR AAdd on raw buffer pointers, L3 guard fully
  bypassed, SIGSEGV with NO effect machinery anywhere (p9b). Beyond artex-0xgm's filed
  wording — its own bead.
- **c9b: the AX0029 ambient door** — a MIXED handler (4-arg tail op + non-tail sibling)
  installed AMBIENTLY passes check, rides the driver, and SILENTLY answers 31 where the
  interp answers 11 — tier-divergent truncation. The directed spelling refuses named.
  artex-oyr9's missing probe; extends AX0029's charter to the ambient-driven spelling.

**NEW-1 (P2)**: L7 operators WORK on the Dyn-field carriers in plain fns (c13: a genuine
upside — instance TAlg[TD], pull 110.0) but `a + b` on CLAUSE BINDERS checks clean and
silently zeroes on BOTH the native one-shot and demoted tiers (TyAny operands skip the
ev_arith rewrite AND every refusal, typeck.ax:2696-2712). The exact spelling an AD
author writes. X1's clause-binder typing covers this arm too.

**NEW-2 (P1-class, the F4 refutation)**: carrier values DO NOT survive the
native↔embedded-demoted-region boundary — forward FD silently zeroes (c14: exit 0, no
note); reverse closure carriers die (c11b: unknown-fn + SIGSEGV). Entirely-inside is
correct (c14b). The T2 "seeds OUTSIDE the region" discipline makes the corrupting shape
the DEFAULT for HVPs under degrade. F4's "no silent wrong on the boundary" is FALSE.
The revised F4 fork (walkthrough): born-inside caveat as doctrine vs a
marshal-or-refuse boundary rung in T6.

**F5 now MEASURED**: residual-tower pulls 2^d EXACT at kernel cost (c12: 4..65536 at
d=2..16, wall clock doubling per layer) — the narrowed 52fy trigger stands on data.

**3-slot ceiling**: no bite on the v1 op set; edges named — fold-spec twins of binary
ops sit AT the ceiling (no second state cell ever), and a gemm-shaped ternary fused
kernel can never be fold-spec'd; c9b turns over-ceiling from refusal into silent-wrong
until oyr9 lands.

**Minor**: NEW-3 — the demoted-region extern death exits 3 with a doubled message vs
mat.ax:73's documented exit-1 posture; BDual's p is i64, not Dyn (the brief's
"precedent" wording); F7 timing reproduced ×3 (1.61-1.69, ≈5/3 by kernel count).

## 11. DECIDED (owner walkthrough, 2026-08-20 — all seven forks signed)

- **F1 = the 0130 nat-field gap closes FIRST** (owner widened): nat params in struct
  headers land as slice X3, so the tensor-AD carriers are TYPED FROM BIRTH
  (TDual[M,N]{p,t: Mat[f32,M,N]}-class). The Dyn-field route's silent-OOB cost and its
  clause-binder-family exposure never ship. (The critic's c8 cost table motivated the
  widening.)
- **F2 = kernel-granularity ops + X1 confirmed**: one effect op per kernel, one adjoint
  clause each; X1 types clause binders from the op's DECLARED payload types — killing
  artex-adyc, artex-yn4c, and NEW-1 in one motion (three pins, one slice).
- **F3 = both modes confirmed**, backprop-canonical; the T2 routing discipline stated
  to cover operators until X1 makes violations safe (post-X1 they become typed and
  correct).
- **F4 = FULL MARSHALLING NOW** (owner overrode the refuse-loudly recommendation; the
  no-deferral pattern): X6 builds value marshalling at the ADR-0085 embedding boundary
  — scoping note recorded: cjtb is the EMBEDDING-boundary problem, not jgnj's frame
  model, so this does not improvise into the jgnj P1 space. Data carriers (structs,
  buffers) marshal mechanically; CLOSURES are the hard corner — marshal-if-tractable
  with an ARMED STOP-HATCH whose fallback is a named refusal for the closure case
  only. Born-inside documented as the discipline meanwhile.
- **F5 = BUILD THE TAPE** (owner widened): the measured 2^d residual-tower cell is the
  trigger; X5 ships the memoizing third reverse handler (all-tail, caller-owned cell,
  the 52fy spec), odometer-pinned 2^d → linear against the critic's c12 counts.
  **artex-52fy closes as BUILT at X7.**
- **F6 = confirmed**: linalg.ax's hand gradient replaced by handler-AD with a
  CONVERGING config (the critic's §1 correction); algebra → lib/std/ad.ax, handlers +
  teaching surface → compiler/examples/autodiff_tensor.ax.
- **F7 = confirmed**: the measured economics (1.65 ≈ 5/3 by kernel count, ×3
  reproduced) + the 2^d law pinned; the BLAS-inside-adjoint-clauses headline cited on
  the critic's driver-engaged c2 evidence, not the hollow p7-dir.

**The ladder (each slice gated, stop-per-slice):** X1 clause-binder typing → X2 seam
residue (14bj + oyr9's ambient door + b7lu) → X3 nat-fields in structs → X4 typed
carriers + kernel ops + Forward/Backprop → X5 the tape handler → X6 boundary
marshalling (closure stop-hatch armed) → X7 demo swap + econ/BLAS pins + 52fy closes.

Design ACCEPTED → ADR-0137.
