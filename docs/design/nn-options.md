<!-- opus-4.8 · 2026-08-28 · context: the DL-framework's LAST layer — L4 std/nn (modules /
     losses / optimizers), the 2026-08-17 strategy's remaining rung
     (docs/handoffs/2026-08-17-queue-closed-after-the-horizon.md:132). Standing on ADR-0136
     (the linalg pack), ADR-0137 (tensor AD: TDual/TRev/TNode carriers, TForward/TBackprop/
     TMemo), ADR-0139 (grad(f) via specialization; closure fill-gaps), ADR-0140 (Tracer/
     replay; placement = handler selection), ADR-0134 (structure/instance/@sops). Produced
     at HEAD 0441a00 (tree carries a running wave-3 gate — probes only, no rebuild/ax-test)
     WITH probes in /tmp/nn-probes/ (p1a-p7), run via `scripts/ax <check|run>` under
     `( ulimit -v 16777216; timeout 300 ... )`. HEADLINE PROBE RESULT — the strategy's
     "Modules = structs + `structure Module` instances" needs a CORRECTION: a nat-param
     struct is typed FROM BIRTH at check (p1d/p1e/p3b run), but a STRUCT VALUE DOES NOT
     THREAD NAT EVIDENCE at runtime — only Array params do (the X3 evidence law). So an
     architecture-GENERIC forward `fwd[I,O](m: Dense[I,O], x)` REFUSES named ("cannot infer
     nat O" — p1a/p1b/p1c/p3), and a `structure Module` instance erases dims to Dyn (p2b).
     The v1 vehicle is FN-FIRST: layers = nat-param structs for typed storage, forward =
     free fns over kernels that take fields UNPACKED as Array params (p1d, exit 11) or run at
     LITERAL dims for a concrete architecture (p1e/p3b: a 2->2->1 MLP, exit 6). Everything
     else the horizon needs RUNS TODAY: loss-as-a-fn-value through a generic `train`
     specializes native (p4b, w->1.9, exit 19 — V5 transitive); softmax+cross-entropy over
     the libm floor need ZERO new bridges (p5, exit 40); MLP-class batching rides Mat's row
     axis (p7, exit 5). Two named gaps: no runtime field reflection (F2) and no PRNG (F7). -->

# std/nn — the options brief (DL-framework L4, the last layer)

*A pre-ADR decision brief. Sibling of `tensor-ad-options.md` and `graph-capture-options.md`;
input to the probe-based critic pass and the owner's 1-by-1 fork walkthrough. The charter:
build std/nn — **modules, losses, optimizers** over the existing machinery — to the
acceptance horizon: A TRAINABLE NETWORK (a 2-layer MLP-class model fit end-to-end, gradient
by handler-AD, parameters updated by an optimizer, loss decreasing). NOT: conv/attention,
general vmap, initialization randomness, serialization, real devices.*

**Motivation, one sentence.** The strategy's competitive one-liner — torch's modules with a
verification story neither torch nor JAX can retrofit — is one honest library away: ADR-0137
already ships the differentiable kernel ops and ADR-0139/0140 the fn-value/handler
composition, so std/nn is the thin fn-first layer that stacks them into a fitted net, and the
probes show the whole horizon runs today EXCEPT the strategy's own "structure Module" framing,
which the nat-evidence law quietly forbids (fn-first is the vehicle instead).

---

## 0. On the table, already made, deferred

**On the table:** F1 the Module representation; F2 parameter collection + the (param,grad)
pairing; F3 the optimizer; F4 the training-loop surface; F5 losses + the MathFail floor; F6
the Tracer composition; F7 the v1 boundary.

**Already made, and this brief conforms to it:**
- Kernel-granularity differentiable ops on typed carriers: TDual[M,N]/TRev[M,N]/TNode[M,N]
  (ad.ax:407/418/525), the JVP/VJP/tape handlers TForward/TBackprop/TMemo
  (autodiff_tensor.ax:52/94/171). matmul's adjoint is one clause. The linalg pack —
  matmul/matvec/transpose/relu (mat.ax:54/121/111/127), vdot/vscale/vsum (vec.ax:233/252/261).
- grad over a fn VALUE specializes native (ADR-0139 V4/V5); the closure fill-gaps/captured-wins
  semantics; caps invalidate at region close.
- Devices/capture are handlers; placement = handler selection (ADR-0140); the Tracer is the
  X5 tape generalized (trace.ax:131). The ONE shared math-floor effect is MathFail (vec.ax:87).
- The X3 evidence law (ADR-0137): nat evidence flows through ARRAY params only; the
  typed-projection discipline at every Dyn/region boundary (ad.ax:26-34).

**Deferred, explicitly (the "std/nn v1 does NOT do" list):** conv/attention kernels (the pack
is matmul/matvec only); a general vmap/batching transform (F7 — but MLP-class batching rides
Mat rows today); initialization randomness (no PRNG exists — F7); serialization; device memory
/ a second real device (ADR-0140's q54 horizon); auto-derived parameter collection (needs a
field-reflection primitive that does not exist — F2); a TYPED `structure Module` forward (needs
struct-param nat threading + applied-carrier instance keys, the artex-4fuz follow-on — F1).

---

## F1 — the Module representation (the load-bearing fork)

The strategy says "Modules = structs + `structure Module` instances". **The probes correct it.**
A layer as a nat-param struct is typed from birth and constructs cleanly — `struct Dense[I, O]
{ w: Mat[f32, O, I], b: Vec[f32, O] }` holds TWO differently-shaped fields under TWO nats, and
the ctor infers I,O from the field types (p1d/p1e run, exit 11); nested nat-param structs
construct too — `struct Mlp[I, H, O] { l1: Dense[I, H], l2: Dense[H, O] }` (p3b, exit 6). That
half of the strategy holds.

**But a struct VALUE does not thread nat evidence at runtime — only Array params do** (the X3
law, ad.ax:398-404). Three consequences, all probed:
- (a) An architecture-generic forward `dforward[I, O](m: Dense[I, O], x: Vec[f32, I])` calling
  `matvec(m.w, x)` **refuses named** — "cannot infer nat M ... a Dyn argument has no shape"
  (p1a/p1b/p1c): O rides only inside `m`, which threads no evidence, so the kernel call cannot
  recover it. The generic nested `mlp_fwd[I,H,O](net, x)` refuses identically ("cannot infer
  nat O", p3).
- (b) A `structure Module { forward(m: T, x: Dyn) -> Dyn }` + `instance Module[Dense]` (keys are
  dims-blind, ADR-0134/natdim_tests.ax:694) CHECKS (p2), but the result is **Dyn** — dims are
  erased at the structure boundary, so the caller loses shape (p2b: `vsum(y)` then refuses). The
  instance route buys a uniform `.forward()` spelling at the cost of every downstream dim.
- (c) The two WORKING shapes: **unpack the fields as Array params** into a dim-generic kernel
  helper — `fn dfwd[I,O](w: Mat[f32,O,I], b: Vec[f32,O], x: Vec[f32,I]) -> Vec[f32,O] {
  matvec(w,x) + b }` (p1d, exit 11 — the Array params carry evidence directly); or write the
  forward at **literal dims** for a concrete architecture — `fn mlp_fwd(net: Mlp[2,2,1], x:
  Vec[f32,2]) -> Vec[f32,1]` (p3b, exit 6 — no inference needed, and the inner `dfwd` recovers
  its dims from the projected-then-passed Array fields).

**Recommendation: FN-FIRST modules.** A layer/model is a nat-param struct (typed storage, born
typed). The forward is a plain fn: a concrete model is spelled at literal dims (`mlp_fwd(net:
Mlp[2,2,1], ..)`), leaning on dim-generic kernel helpers (`dfwd[I,O]`) that take the projected
fields as Array params. `structure Module` is NOT the forward vehicle in v1 (it erases dims);
reserve it only for genuinely dims-blind uniform methods (a name tag, a param count) if wanted.
State plainly that a TYPED `structure Module` forward is the payoff of a named compiler fork —
struct-param nat threading + applied-carrier instance keys (`instance Module[Dense[I,O]]`, the
artex-4fuz follow-on) — SURFACED here, not assumed. Nothing in the fn-first v1 forecloses it.

## F2 — parameter collection + the (param, grad) pairing

There is **no runtime field-reflection primitive** — `field_names`/`sfield_types` are
compile-time typeck internals only (typeck.ax:2197), nothing walks a struct's fields at run
time. So the strategy's "a fold over typed fields" cannot be a library derivation in v1.

The honest v1 is **explicit per-model `params(m)` / `apply_grads(m, gs, lr)` free fns**. The
(param, grad) pairing is already load-bearing in the reverse handler: TBackprop's pull returns
a LIST indexed by leaf slot (autodiff_tensor.ax:82/137 — `gjoin`/`zg_put` put leaf i's adjoint
at slot i; seeded by `rleaf(x, i, n)`, :147). So `params(m)` returns the leaves in that SAME
fixed order and `apply_grads` zips the returned gradient list against them. No pytree, no
ceremony — one hand-written pair of fns per model shape, which for a fixed v1 architecture is a
dozen lines. The TAPE route (TMemo) gives the same pairing keyed by leaf node id
(`tape_adj(dev, leaf_id)`, ad.ax:577).

**Recommendation:** explicit `params`/`apply_grads` free fns per model (fn-first, honest v1),
leaves in seed-order == gradient-slot-order. File the field-reflection primitive as the
compiler fork that would make collection derivable (`@fields`-style) — a real want, but a
COMPILER slice to surface, not a library trick to assume. It composes with F1's named fork
(both are "the struct should expose its typed fields to a generic").

## F3 — the optimizer

SGD v1 is the caller-owned-cell pattern already shipped for tape/id state (rid_cell,
ad.ax:224; tape_cell, :545 — a `dict()` threaded as a value, mutated in place, born outside the
region). **SGD-with-momentum**: one cell holding a velocity buffer per param slot, keyed
`"v:{i}"`, updated `v := μ·v − lr·g ; w := w + v` each step over the leaf list — pure kernel
arithmetic on Mat/Vec (tmscale/tmadd, ad.ax:479/471), no new machinery.

**Adam** needs, beyond that, TWO buffers per param (first/second moment m,v), a step counter,
and bias correction `m̂ = m/(1−β₁ᵗ)` — which wants `pow` and `sqrt`, BOTH at surface
(eval.ax:407, vec.ax:310). It is the same cell pattern with a second keyed buffer family and a
scalar count; trivial-if-free, no design risk.

**Recommendation:** ship SGD + momentum in v1 (the caller-owned velocity cell); scope Adam as
the named follow-on (`"m:{i}"`/`"v:{i}"` families + a `"t"` counter + pow/sqrt bias correction)
— explicitly "trivial-if-wanted, no blocker", not built until the demo asks.

## F4 — the training-loop surface

**Probed (p4b): `fit(loss, w, epochs)` as a LIBRARY FN with the loss as a FN VALUE
specializes native.** A `make_loss(xs, ys)` returns a closure `fn(w) => with c = LForward {
lgrad(c, xs, ys, w) }` (capturing the data), passed to a generic `train(loss: (f32) -> Dyn, w,
step)` that calls `loss(w)` and steps 24 times — runs to w≈1.9 (exit 19), fully native. This is
the ADR-0139 V5 transitive rung cashed: the loss is a first-class value that installs its own
handler, and the training loop is ordinary code around it.

**Recommendation:** `fit`/`train` IS a real library fn (not merely a demo pattern) — it takes
the model and a loss fn value, folds the optimizer step over the data, returns the fitted
model. The per-model `loss(model)` closure (install forward/backprop, return the gradient
pairing) is the fn value it drives. Pin p4b's fn-value-through-train as the acceptance shape.

## F5 — losses + the MathFail floor

Squared loss already exists fused (tmsqsum/t_sqloss, ad.ax:490, autodiff_tensor.ax:59) with its
one-clause adjoint. **Cross-entropy needs exp/log/max — all three are at surface** (eval.ax:407
lists exp/log/pow/tanh/…; :415 min/max/clamp; the libm bridges ax_exp..ax_hypot,
llvm.ax:4044-4061). Probed (p5, exit 40): a numerically-stable `softmax` (max-shift, exp,
normalize) + `cross_entropy` over a Vec[f32,3] runs native with ZERO new bridges. The MathFail
floor (vec.ax:87) already carries the contract violations (bad index/length); a loss adds no
new failure surface (softmax's denominator is a sum of positives, log's arg is a probability).

**Recommendation:** v1 losses = squared error (fused, adjoint exists) + softmax cross-entropy
(buildable on the current float floor, no libm additions). State that NO new `ax_*` bridge is
needed for the v1 loss set — the ADR-0128 floor already spans it. (Only note: `fneg` does not
exist — spell negation `fsub(0.0, x)`; a one-line ergonomic gap, p5.)

## F6 — the Tracer composition

A Module's forward TRACES **iff it performs the ops through a capability** — the Tracer records
the same TTrace op set (matmul/matvec/add/relu) the eager/AD handlers execute (trace.ax:131,
autodiff_tensor.ax). If forward instead calls the kernels DIRECTLY (F1's fn-first `dfwd`), the
Tracer sees nothing — direct kernel calls are not performs. So the composition question is a
DISCIPLINE question, not a new-machinery one: a traceable/differentiable forward performs
`c.t_matmul(..)` etc.; a plain-inference forward calls `matvec(..)`. Both are the SAME circuit
shape under different capabilities (ADR-0140's two-handlers-one-program, proven native).

The tax to avoid: do NOT fuse a "dense" super-op into the effect row. A fused `t_dense` op
would need a clause in EVERY handler (TForward, TBackprop, TMemo, Tracer, Eager) — five clauses
for one convenience — where the PRIMITIVE ops (matvec + add + relu) already have theirs and
compose for free.

**Recommendation:** std/nn's differentiable forward performs the EXISTING primitive ops (no new
effect surface); the same forward under TForward/TBackprop differentiates, under Tracer
captures, under Eager runs — the whole L2/L3/L4 stack composes with zero new clauses. Keep
layers as compositions of primitive ops, never a fused per-layer op.

## F7 — what std/nn does NOT do in v1

- **conv/attention:** out — the pack is matmul/matvec only (mat.ax); named horizon, no v1
  customer.
- **general vmap / batching:** out as a transform — BUT MLP-class batching rides Mat's row
  axis TODAY (p7, exit 5: `relu(matmul(Xᵦ, transpose(W)))` with Xᵦ : Mat[f32, B, I] → H :
  Mat[f32, B, O]). So a batched forward is a shape choice, not a missing transform; a general
  `vmap` handler stays ADR-0140 F5's design-compatible-build-later.
- **initialization randomness:** NO PRNG EXISTS (grep of eval/typeck/lib: zero rand/rng). v1 is
  DETERMINISTIC init (zeros, or a fixed pattern); the PRNG is a named gap — either one libm-
  precedent bridge (`ax_rand`) or a pure-Artex LCG/xoshiro in std (no bridge needed). Surface
  it; do not block the demo on it (deterministic init fits a network fine).
- **serialization, real devices:** out (ADR-0140's q54/L8 horizon).

**Recommendation:** v1 scope = the MLP-class trainable net (batched-on-rows if wanted),
deterministic init, the two losses, SGD+momentum. Everything cut is named with its unblock.

---

## 8. Proposed shape (the ladder, for the walkthrough)

Mostly LIBRARY + example `.ax` — most slices touch no codegen (the gate fires only where the
named compiler forks land).

1. **N1 — the fn-first discipline + losses** (lib/std/nn.ax): the module doctrine (nat-param
   struct storage + free-fn forward over unpacked Array params / literal dims), squared-error +
   softmax cross-entropy (native, no new bridges), the `params`/`apply_grads` pairing contract
   (leaves in seed-order). Pins: p1d/p3b (fn-first forward), p5 (CE native).
2. **N2 — the SGD optimizer** (lib/std/nn.ax): the caller-owned velocity cell, `sgd_step`;
   Adam scoped as the named follow-on. Pin: a momentum step decreasing a loss.
3. **N3 — the trainable-net demo** (compiler/examples/nn_mlp.ax): a 2-layer MLP fit end-to-end
   — forward by the primitive ops, gradient by TBackprop (or the tape), `fit` driving the loss
   fn value (p4b), loss printed DECREASING. THE acceptance horizon, runnable. Pins: fit
   converges, gradient == a hand/forward control (the autodiff_tensor bit-identity precedent),
   0-`ax_eff` native IR pin.
4. **File, don't build:** struct-param nat threading + applied-carrier instance keys (F1 — makes
   `structure Module` a TYPED forward; artex-4fuz follow-on); the field-reflection primitive (F2
   — derivable param collection); the PRNG (F7); general vmap (F7/ADR-0140 F5); conv/attention;
   Adam (F3, trivial-if-free); the `fneg` ergonomic gap (F5).

## 9. What the probe critic should fire at

**[source] claims (unprobed or thinly probed, load-bearing):**
1. **The full 2-layer MLP fit end-to-end (N3) was NOT built** — the pieces are probed in
   ISOLATION: forward (p3b), loss (p5), fn-value train (p4b, but over a SCALAR w and a Vec
   circuit, not the Mat/Dense carriers). Build the real thing: Dense carriers, TRev/TBackprop
   gradient through TWO layers, `params`/`apply_grads`, loss decreasing — confirm the seed-order
   pairing survives two layers and that the gradient matches a hand control.
2. **The literal-dim forward at NON-2x2 dims** — p3b is 2->2->1; the whole autodiff_tensor op
   surface is 2x2-literal (the p3h dim-generic-op fence, autodiff_tensor.ax:16). Confirm a
   3->4->2 Dense forward+backward runs (new literal-typed wrappers per shape — the lambda-Dyn
   boundary tax, ad.ax:73-79 — may multiply per layer shape; count the wrappers a real net needs).
3. **The (param,grad) pairing through the TAPE** (F2): p4b uses forward-mode; the reverse pairing
   is asserted from autodiff_tensor's gjoin/zg_put, not re-probed in an nn `apply_grads`. Build
   `apply_grads` over a TBackprop pull AND a tape sweep; confirm both index leaves identically.
4. **Batched backward** (F7): p7 is batched FORWARD only. A batched loss's gradient (dW summed
   over the batch via the matmul adjoint) was not probed — confirm the row-axis batch differentiates.
5. **Instance-body kernel calls** (F1b): p2 CHECKED an `instance Module[Dense]` forward calling
   matvec on a dims-blind field — but it was never RUN to a typed result (p2b lost shape to Dyn).
   Probe whether that instance body RUNS correctly (right values) or silently mis-dims — the
   4fuz/dims-blind seam may be silent-wrong inside the instance, not just Dyn-at-the-boundary.

**Probes to re-fire or extend:**
6. **Tier twins.** Every probe ran native only. std/mat + std/vec are native-ONLY (buffer floor,
   vec.ax:16) — so an nn demo cannot run on the interpreter tier at all; confirm the acceptance
   demo's native-only status is stated (no tier-equality claim to make, unlike scalar AD).
7. **p4b's convergence** — exit 19 means w≈1.9 (fmul(w,10) truncated); confirm it is CONVERGING
   (not oscillating) at the demo's lr, the ADR-0137 §1 critic correction (large-lr oscillation
   read as convergence once).
8. **The `structure Module` erase** (p2b): confirm the Dyn erase is the ONLY failure (not a
   deeper mis-dispatch) and that a dims-blind method (a `param_count()` tag) DOES work on the
   layer struct — the one thing structure Module can still buy in v1 (natdim_tests.ax:694 precedent).

## 10. DECIDED — pending the probe critic pass and the owner walkthrough.

## 10. CRITIQUE FOLD (probe critic, at 0441a00 — probes /tmp/nn-critic/)

Every author probe reproduces exactly; the forward/loss/optimizer/train story is
solid (V4 clone-cache + V5 lambda-lifting both confirmed firing on train shapes; the
stable-softmax spelling proven LOAD-BEARING — the naive spelling overflows the f32
carrier to nan at logits ~100: normative in N1, not a footnote). TWO MANDATORY
CORRECTIONS and the F1 law sharpened:

**CORRECTION 1 — the PRNG claim was factually WRONG.** A seeded glibc LCG EXISTS
(lib/std/quantum.ax:206-211, qs_rand01 — private, battle-tested by the physics
pins). The gap is lift-and-`pub` (~4 lines into a shared std/rand), NOT from-scratch.
Both campaigns (nn init, S5 sampling) share ONE LCG.

**CORRECTION 2 — the backward surface is MONOMORPHIC PER SHAPE (the biggest gap).**
The reverse effects (RTDiff/MDiff) declare literal TRev[2,2]/VRev[2] payloads and
their clauses use 2×2 kernels — there is NO dim-generic reverse. The acceptance
net's OWN layer-2 (Dense[2,1] → rt_matvec at Mat[1,2]) needs reverse ops the shipped
handlers don't have: N3's backward = hand-written per-shape effect decls + clauses
today. Batched gradients likewise. THE ROOT IS artex-ukcj (Dyn lambda params → the
adjoint d is untyped → literal wrappers mandatory): ukcj is the backward-side dual
of vti6's forward-side fork, and a low-tax N3 is GATED on it. The sequencing
question this raises is the walkthrough's first fork.

**F1 sharpened from ergonomics to SAFETY**: structure-Module forward doesn't just
erase dims — the instance body is runtime-UNSAFE (c1c2: bare kernel op on the
dims-blind field → native SEGFAULT; with arithmetic → the s580 death). The vti6
check-only refusal is the fence between the user and that segfault. Also NEW-3:
a dim-GENERIC constructor wrapper (mk_dense[I,O] → Dense[I,O]) erases dims at the
call site, silently poisoning downstream kernels — doctrine: construct directly or
annotate the consumer at literal dims; never route construction through a generic
wrapper. c1a: unpacking inside a generic scope does NOT recover evidence — no
generic middle exists; the working escapes are literal-dim wrappers per architecture
+ Array-param-generic kernels (c1b2 proves the kernel half).

**NEW-4 (the F3 landmine confirmed from code)**: apply_grads is reverse-discipline-
specific — TBackprop answers a positional LIST (get(gm,i)), the tape answers KEYED
adjoints (tape_adj by leaf id): one pair of param/grad fns per (model × discipline),
not per model. NEW-5: a fused per-layer op is refused TWICE (AX0029: dev+w+b+x = 4
slots > the ceiling; plus the 5-handler clause tax) — layers stay compositions of
primitives by hard check-tier refusal, not just preference. Also stated plainly:
the nn surface is NATIVE-ONLY (the vec.ax floor) — no tier-equality claim is
available, unlike scalar AD.

**Per-fork:** F1 fn-first SUSTAINED (safety-strengthened); F2 explicit params/
apply_grads SUSTAINED with the per-discipline split; F3 SGD+momentum SUSTAINED;
F4 train-as-library SUSTAINED (two-loss clone-cache + capturing-lambda probed);
F5 sqloss+CE SUSTAINED with the stable spelling normative; F6 primitives-only
DOUBLY enforced; F7's batching claim NARROWED (batched forward+loss run today;
batched GRADIENT is gated with the rest of the backward on ukcj/per-shape work).
