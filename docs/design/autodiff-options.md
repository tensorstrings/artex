# Autodiff as a first-class gradient — the options brief (epic `artex-v9ch`)

*A pre-ADR decision brief for the AUTODIFF campaign. Sibling of
`awith-scaling-decision.md`, `polymorphic-data-types-options.md`, and
`epsilon-artifact-options.md`; input to the adversarial critic pass and then the owner's
1-by-1 fork walkthrough. Facts re-verified against source at HEAD `26ffc6e` (tree clean);
every claim below is a SOURCE-READING claim anchored file:line at that state — **no probes
were run for this brief** (the toolchain is held by a gate-holder mid-rebuild); the
probe-based critic pass is the next step and §4 tells it exactly what to fire at. The
research dossier lives on bead `artex-v9ch` (NOTES, 2026-08-07); where this brief's source
reading sharpens or contradicts the dossier, that is flagged inline with **[vs-dossier]**.*

**Motivation, two sentences.** The owner's directive (bead `artex-v9ch`): differentiation
as a first-class gradient with GENERAL higher-order — "jax has it for special cases, I want
it for more than just special cases" — where JAX's generality breaks at per-transformation
rule tables (`custom_vjp` not forward-differentiable, `while_loop` not
reverse-differentiable, `jet` a third incomplete table). The dossier's verdict is that
reverse-mode AD as an effect handler (Wang ICFP'19; de Vilhena–Pottier LMCS'23,
machine-verified *including iterated differentiation*; Sigal's modes-compose) makes AD the
killer app of the effect keystone: ONE derivative construct over the whole language, where
nesting = higher order, and Artex's generative handler-instance identity is the
perturbation-confusion freshness discipline *as a language mechanism* rather than JAX's
runtime trace levels.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the ADR-0082 same-op-nesting resolution (this gates
nesting, i.e. higher order); F2 — the Dual representation; F3 — the reverse-mode economics
(the go/no-go the owner was promised on `artex-puxf.3`); F4 — the surface; F5 — AD ×
grades under the amended AWith ω-rule; F6 (discovered) — the tape/adjoint state discipline
under the `artex-cvgn` replay divergence.

**Already made, and this brief conforms to it:**
- The effect floor is the machinery AD rides: trail-replay driver both tiers (ADR-0084
  interpreted, ADR-0081/0082 native), the `@mc:`/`@mr:` multiplicity facts (ADR-0126), the
  amended AWith ω-scaling m-rule (ADR-0127 L3b, owner-signed in
  `docs/design/awith-scaling-decision.md`), the degrade ladder specialize → driver →
  interpreter (ADR-0085). §1 inventories all of it with anchors.
- ADR-0130 rung (a) is IMPLEMENTED: `struct Dual[T]` (or a plain 2-field struct) is real at
  the check tier today, erased over the tagged runtime. The AD campaign was a named
  unblocking dependent of that rung (ADR-0130 header comment).
- ADR-0082 punts same-op nesting on the native tier — quoted verbatim in §1e; nested AD IS
  same-op nesting, so F1 is unavoidable, not optional.
- The `artex-udct` re-framing (bead, 2026-08-01): the lexical one-shot tail-resumptive
  compile-away is NATIVE and shipped (`llvm.ax::ll_ops_oneshot`); what is at zero is
  evidence parameters for cross-function performs and non-tail one-shot without the replay
  driver. udct's evidence ABI is the complementary *forward-mode/tail* fast path, sequenced
  LAST of its own campaign — this brief takes it as a future seam, not a dependency.

**Deferred (named, not designed here):**
- **DMCI (`artex-4ea`) stays a research track.** Its cited dossier
  (ref-dmci-differentiable-meta-circular-interpreter) does not exist in-repo — per the
  v9ch dossier, write it before implementing. Differentiating the interpreter once is a
  different theory of the same axis (CONTEXT.md:22-29 names differentiability
  "aspirational"); handler-AD is the primary route and does not block on it.
- **Enzyme is a later kernel-region accelerator seam only** — static LLVM-level AD for a
  proven-hot kernel inside a region, behind whatever F3 decides; never the semantics.
- **AD of ε:** CONTEXT.md:65 already declares the coherence-defect ε "differentiable", and
  ADR-0131's ε(B) bounds are closed-form in B — differentiating defect bounds (learning as
  defect minimization) is a one-sentence future note here, not a section.
- **Tensor/vector AD** waits on tizg's value types (ADR-0129 landed `Vec`/`Mat`; the
  buffer×effect cliff `artex-vrdb` is the real gate — §1g). Scalar AD starts now.

---

## 1. The landed-facts inventory (what an AD handler can be, today)

### 1a. Trail-replay semantics and its cost class

The interpreter's multi-shot machinery (`compiler/selfhost/eval.ax`): a `with H { body }`
region seeds a frame `[body, snapshot]` + a mutable decision trail
(`eval_with`, eval.ax:1149-1162; trail cell `ts_*`, eval.ax:1139-1147). A perform reaching
a non-tail or multi-shot clause opens a frontier (`perform_capture`, eval.ax:1208-1218);
`resume(v)` records `v` at the perform's slot and **re-executes the delimited body from the
top**, positionally replaying the decided prefix (`resume_ms`, eval.ax:1225-1231). Only op
*decisions* are memoized; every pure computation and side effect in the prefix re-runs —
measured in `awith-scaling-decision.md` §2: prefix execution counts 1 (tail) / 2 (one
non-tail resume) / 3 / **7** (two sites) / **41** (nested) — multiplicative in perform
sites, exponential in nesting. The native mirror is the `ax_ms_*` driver
(rt.ax:1187-1269: `ax_ms_run` rt.ax:1225, `ax_ms_perform_op(frame, opid, a0, a1, a2)`
rt.ax:1242 — note the **3 payload slots**, an op-arity ceiling AD op signatures must
respect) driven from `ll_perform_ms` (llvm.ax:1544) under the `ms_drivable` gate
(llvm.ax:2041). **Consequence for AD:** a reverse-mode handler whose clauses resume
non-tail makes a chain of n ops cost O(n²)-class primal re-execution under replay — this
is the claim §4-Q2 tells the critic to measure, and the economic heart of F3.

### 1b. Tail classification, `mr_of`, and the compile-away fast path

`is_tail_resume` lives on the shared AST floor precisely so tiers cannot drift
(ast.ax:340-352): a provably tail-resumptive clause of a non-multi-shot op is
resume-is-identity on both tiers — interpreted fast path (`perform_walk`,
eval.ax:1180-1190) and native inline compile-away (`ll_ops_oneshot`, llvm.ax:1710; the
`@osh:` install/restore llvm.ax:1729-1766). Everything else takes the driver. The checked
realized-resume facts are a pure derivation: `mr_of(hname, op, ftable)` →
`[realized-lo, realized-hi (ω=-1), tail-bit]` (grade.ax:417-423), realized ≤ ceiling by
AX0027 (grade.ax:393-407). **Consequence for AD:** a forward-dual handler (every clause
`d*(..) => resume(dual_op(..))`) is tail-resumptive → compile-away, m=[1,1], no replay, no
ω. A reverse handler (`let r = resume(p)  accumulate; r`) is non-tail → driver path, ω.
The forward/reverse asymmetry is not a design choice; it is already in the algebra.

### 1c. Handler state: stateless clauses, caller-owned cell, and the replay hazard

Handler clauses are stateless — no parameterized handlers/fields (the recorded S6 need,
bead `artex-3pai` notes). The landed pattern (`compiler/examples/quantum.ax:23-27, 63-99`):
the state cell is caller-owned (`qtr_new()` a dict) and rides each op as its first
argument; in-place `insert`/`push` make clause-side updates visible across clauses. The
sharp edge is **`artex-cvgn`**: under a region containing non-tail clauses, a TAIL clause's
answer expression re-runs on every trail replay (the Tracer alloc over-bumped, `q[3]` for a
2-wire circuit); making the stateful clause non-tail joins it to the trail so recorded
ANSWERS are exact on both tiers — but the clause BODY still runs 3× interpreted vs 2×
native for the same program (canary-pinned,
`tests/quantumdyn_tests.ax::test_tracer_alloc_replay_canary`). The safe rule today: clause
side effects must be idempotent-or-non-tail, and non-tail side effects must tolerate the
extra interp-tier run. **Consequence for AD:** naive reverse-mode — adjoint `+=` in a
mutable cell from clause bodies — accumulates a *tier-dependent number of times*. This is
fork F6.

### 1d. Handler-instance identity — what "generative + sealed" actually is in code

The dossier's defensible-claim phrase is "fresh frame id per install + sealed
capabilities". In source: **fresh id per install** = the frame id is the install-time
handler-stack depth, minted at every `with`/`try`/`with c =` entry (`eval_with`
eval.ax:1150; `eval_try` eval.ax:1330; `eval_withcap` eval.ax:1239-1247); each install gets
its own frame + its own trail (`$f:<id>`/`$ts:<id>`, eval.ax:1099-1100). **Capabilities** =
`with c = H { .. }` binds `c` to the value `$cap(H, id)` (eval.ax:1241); a directed
`c.op(..)` routes to *that* frame regardless of the handler stack (`perform_directed`,
eval.ax:1264-1286; native: the capability IS the frame pointer, llvm.ax:2305-2331, and
directed performs route via it, llvm.ax:1598-1604). "Sealed" **[vs-dossier]**: no
mechanism named "seal" exists; what exists is that `$cap` values cannot be forged from the
surface (no constructor spells the tag) and the check tier rejects directed performs on
provably-non-capability receivers (AX0025, typeck.ax:1921-1969, llvm.ax:3884). That is an
unforgeability-by-value-model argument, not a checked seal — the brief states it honestly
so the flagship claim is not over-sold.

### 1e. The ADR-0082 same-op-nesting punt — exact scope, quoted

ADR-0082 (docs/adr/0082-nested-effect-regions-compile-away.md:84-88) made *distinct-op*
nested regions compile away natively (per-op `$msf$<op>` frame binding + parent-cursor
reset, llvm.ax:2165-2211) and left, verbatim:

> "Same-op nesting (an inner handler shadowing the *same* op the outer handles) is punted
> — the `$msf$<op>` binding would collide; it needs a save/restore of the outer op's frame
> like the one-shot `@osh` install does. Cross-fn perform *inside* a nested region (a
> helper called in B's body that performs A's op) threads `ll_call_threaded`'s `$ms`, not
> the per-op frame, so it is a further rung. These are narrower cousins, not new structural
> cliffs."

Nested AD — `with AD { … with AD { … d_mul(..) } … }`, the definition of second order in
handler-AD — is *exactly* same-op nesting. On the interpreter the ambient route has no
collision but a *semantics* question: `perform_walk` walks the stack from the top and the
nearest handler with a clause wins (eval.ax:1173-1193) — the inner AD instance takes every
`d_*` perform in its extent, and outer-layer routing must happen by handler clauses
re-performing outward (a clause env is seeded with the *outer* stack only —
`perform_capture`'s `below`, eval.ax:1212; `seed_clause` carries no `$kont`,
eval.ax:1121-1132). That forwarding discipline is precisely the literature's modes-compose
shape; whether it runs today is §4-Q3/Q4. Also note: an *unhandled* perform silently
evaluates to `AVInt(0)` interpreted (eval.ax:1192) — a `d_*` op escaping every AD region
is a silent zero, worth a pin.

### 1f. Grades over differentiated regions (the ADR-0127 L3b facts)

`usage()`'s `AWith`/`AWithCap` arms scale the WHOLE body by `m = awm(H)` (grade.ax:96-107;
mirrored in `rz_walk`, grade.ax:379-384), m derived per installed clause from `mr_of`'s
facts (grade.ax:442-469): tail & not driver-reachable → [1,1]; pure drop → [0,1];
driver-reachable realized hi ≥ 1 → **[·, ω]**. So: a forward-dual (all-tail) AD region
scales by [1,1] — `lin` stays legal inside it; a reverse (non-tail) AD region scales by ω —
**any `lin`/`aff`/`gr[n]` variable used inside a reverse-differentiated region is rejected
today**, with the teaching hint "consume before the region" (`awh_with`, grade.ax:536-538).
This is the honest F5 interaction, named. Also relevant: `$loop$` hoisting — loops hoist
into helper fns (`hz_loop`, parse.ax:2257); performs and `resume` inside hoisted helpers
work because the seeding protocol carries `$h`, all `$ts:*`/`$f:*`, and `$kont` into user
calls (eval.ax:1112-1137, the artex-jo27 fix) — an AD region containing a `while` loop is
therefore *not* a structural cliff interpreted, and usage through `$loop$` ω-scales
(artex-do34). AD must survive this hoisting; §4-Q5 probes it.

### 1g. The float floor — where the numbers actually live

There is **no scalar float typed surface**: `f64` does not appear in typeck.ax at all
(grep: 0 hits), `f32` params mis-type through operators (bug `artex-s6rm`; ADR-0131 F3
recorded "no writable f32 customer exists today" — `fn add2(a: f32, b: f32) -> f32` is
AX0005). Interpreted, floats are boxed F64 with IEEE arithmetic dispatched by value kind
(eval.ax:16-24) — the quantum simulator runs on exactly this. Native, the floor is broken
in AD-relevant places: Dyn·Dyn boxed-float *arithmetic* wrong-value-or-segfault (the
artex-3pai S1 finding — the example uses a forced-dynamic shim), Dyn·Dyn boxed-float
*comparisons* compare cell addresses (`artex-ipua`), and effect regions over the f32 buffer
floor can neither compile away (`ms_drivable` rejects mem intrinsics) nor degrade honestly
(the interpreter has no buffer floor) — `artex-vrdb`, wanted by two epics already.
**Consequence:** the interpreter is the AD home tier for the whole tracer-bullet ladder,
by the same gradient logic as quantum S1 — and that is a *feature claim* (differentiate
interpreted code, JIT the result) only if F3's economics are stated honestly.

### 1h. Placement

Effect ops and handlers have no pub/import story (probed in artex-3pai: op import =
AX0007; importing the effect name breaks emission). The landed pattern: the pure core in
`lib/std` (lib/std/quantum.ax), the effect + handlers + demo colocated in
`compiler/examples/` (quantum.ax:39-99). The AD effect declaration cannot live in `lib/std`
today; `lib/std/ad.ax` can hold only the pure Dual/tape algebra.

---

## 2. The tracer-bullet ladder (the dossier's sequencing, stated precisely)

- **T1 — forward-dual handler, interpreted.** `effect Diff { d_add, d_mul, d_sin, … }`
  (arity ≤ 3 per rt.ax:1242, state cell counted); handler `Forward` with all-tail clauses
  over a Dual carrier (F2); `grad_fwd(f, x)` = install + seed tangent 1 + project — a
  library fn, not a language construct. Acceptance: d/dx of a compound scalar expression,
  both spellings, pinned; a `d_*` op outside any region pinned as the silent-0 hazard.
  Runs on machinery that exists at HEAD; this rung is the dossier's "interpreter runs full
  handler-AD TODAY" claim made falsifiable (§4-Q1).
- **T2 — reverse handler.** Non-tail clauses in the Tracer's resume-then-combine shape
  (F6's pure-fold option): the region's value carries the adjoint map; `grad_rev(f, x)`
  wraps it. Acceptance: gradient of an n-op chain equals forward result; the cvgn canary
  discipline observed; cost measured (§4-Q2) — the F3 evidence lands here.
- **T3 — nesting = higher order.** Forward-over-reverse (Hessian-vector product) and
  reverse-over-reverse, as *nested installs of the same effect* — the beyond-JAX headline
  and the F1 fork made real. Gated on F1's resolution; interpreted first; the native tier
  degrades honestly per ADR-0085 until ADR-0082's punt is lifted.
- **T4 — jet handler for nth order.** Truncated-Taylor (jet) carrier under the SAME effect
  signature — an efficiency alternative to n-deep nesting, proving "modes compose" (a
  third handler, zero new language surface). This is where JAX needs a third rule table;
  Artex needs a third *handler*.
- **T5 — economics.** udct evidence-ABI fast path covers forward/tail AD natively when it
  lands (sequenced last of its own campaign); the puxf.3 one-shot capture go/no-go decided
  on T2's measurements (F3). Enzyme kernel seam sits behind this, unscheduled.
- **T6 — tensor AD** on tizg's `Vec`/`Mat` (ADR-0129), gated on `artex-vrdb` (effects over
  the buffer floor) — the efficient story, explicitly after the scalar ladder.

---

## 3. The decision forks

### F1 — same-op nesting: how nested AD instances stay distinct (gates higher order)

The dossier's defensible claim — generative instance identity as the perturbation-confusion
discipline — must cash out in one of these mechanisms:

- **(A) Generative fresh labels per install, ambient surface.** Each `with AD` install
  already mints a fresh frame id + trail (§1d); the native fix is the one ADR-0082 itself
  sketched — save/restore of `$msf$<op>` around the inner install, `@osh`-style
  (llvm.ax:1729-1766 is the pattern), plus clause-forwarding semantics interpreted
  (innermost wins, outer layers reached by clauses performing outward — the seeding
  already routes clause performs to the *outer* stack, eval.ax:1212). Pro: zero surface
  change; the modes-compose story verbatim; resolves ADR-0082's punt as a side effect
  (its own beneficiaries inherit it). Con: native work in llvm.ax's hairiest region;
  ambient innermost-wins must be *proven* right for AD (tangents of different layers must
  not cross — the Dual carrier needs a per-install marker anyway, see F2 interplay).
- **(B) Capability-directed instances.** Nested AD spelled `with c = AD { … c.d_mul(..) }`;
  routing is by the capability's frame (`perform_directed` eval.ax:1264; native
  llvm.ax:1598-1604), which never consults `$msf$<op>` — same-op nesting *may already work
  on both tiers* through this door (ADR-0082:56-60 generalized directed routing; untested
  for same-op — §4-Q3 probes it). The capability value IS the freshness witness: a tangent
  tagged with `c` cannot confuse with `c2`'s by construction, and AX0025 polices receivers.
  Pro: possibly zero new machinery; the *strongest* form of the flagship claim (identity is
  a first-class value, not a runtime level). Con: threads `c` through the differentiated
  code (mitigated: `grad(f)` closes over it; user code written against explicit ops
  anyway per F4).
- **(C) Distinct effects per order** (`Diff1`, `Diff2`, …) — what a user could do today
  with zero language work. Rejected as the *design*: it is exactly JAX's special-casing
  (a new table per order) wearing effect syntax; kept only as the fallback demo if
  probes kill A and B.
- **(D) Formalize the punt** — check-tier reject same-op nesting. Rejected: kills the
  epic's charter (nesting = higher order).

**Recommendation: B now, A as the ADR-0082-completion rung.** B is probe-or-refute in an
afternoon and makes T3 land without touching llvm.ax; A is the right endgame for the
ambient surface and is *independently owed* by ADR-0082's remaining-work list. The two
compose (a capability is the same frame cell the ambient binding anchors,
ADR-0082:56-60). The ADR should state the freshness claim in B's vocabulary (instance =
value) with A as the ambient sugar over it.

### F2 — the Dual representation

- **(A) Handler-internal boxed pairs** (`list(p, t)` / dict) — the quantum-S1 material.
  Pro: runs today, dynamic-pole native (nothing to declare). Con: no check-tier story
  (a Dual leaking into non-AD code is a silent list); native tier already broken for the
  underlying boxed floats (§1g) so no native loss, but also nothing gained.
- **(B) `struct Dual[T]` via rung (a)** — ADR-0130 landed this exact shape: real at check
  (field flow, wrong-instantiation positioned errors, ctor inference), erased at runtime
  (same boxed values interpreted, so cost equals A). Nested AD gets `Dual[Dual[f64→Dyn]]`
  for free at the check tier — the *type-level* half of perturbation distinctness (per
  F1-B, an instance-tag field can carry the capability). Native tier: unchanged vs A
  (erasure); the scalar-float typed-surface gap (§1g) means `T` is `Dyn` in practice
  until s6rm/f64-surface work — state it, don't hide it.
- **(C) Wait on tizg / buffer-backed Duals** (`Vec[f32,N]` tangents, jet coefficients as
  buffers). Pro: the only route to *efficient* vector-mode/jets. Con: gated on
  `artex-vrdb` (effects over buffers is a cliff today) — sequencing this first inverts
  the ladder and stalls the campaign.

**Recommendation: B**, with A as T1's first-hour scaffolding and C named as T6. Rung (a)
was landed *for* this campaign (ADR-0130 header); using it is free and buys the check-tier
confusion story.

### F3 — reverse-mode economics (the puxf.3 go/no-go)

- **(A) Trail-replay reverse, both tiers, now.** Correct by the landed semantics;
  cost class O(n²)-in-ops primal re-execution (§1a — a source-reading claim; MEASURED
  numbers are §4-Q2's job), interp clause bodies 3×-vs-2× per cvgn. Pro: T2/T3 land with
  zero engine work; correctness-first matches the gradient thesis (differentiate
  interpreted, JIT later). Con: unusable for real workloads; must not be *sold* as the
  economics.
- **(B) Gate native reverse on `artex-puxf.3` one-shot explicit-stack capture.** The
  dossier's key economic finding: efficient native reverse needs to run the continuation
  ONCE without replaying the prefix — one-shot non-tail capture, which is exactly
  puxf.3's engine (ADR-0087 route B, explicit-stack copy-segment) *narrowed from
  multi-shot to one-shot* — the "missing justification" for a bead that ADR-0124 rescoped
  out as a performance rung with no customer. AD is the customer. Pro: turns puxf.3 from
  speculative to demanded; one-shot narrowing shrinks its risk (no frame-clone
  soundness question). Con: real engine work in the GC/wasm constraint box; must not
  block T1–T4.
- **(C) udct evidence ABI as the reverse engine.** Rejected for reverse: udct's own bead
  scopes it to one-shot *tail* shapes + evidence params; non-tail capture is explicitly
  outside it ("non-tail one-shot without the replay driver" listed at zero). It IS the
  forward-mode fast path (T5), complementary, not competing.
- **(D) Enzyme for reverse kernels.** Deferred by charter (§0); a kernel seam behind
  whatever A/B decide, not a fork of its own.

**Recommendation: A for the campaign, B as the named go/no-go with its evidence bar
stated.** The go decision for puxf.3 requires: (i) Q2's measured cost curve confirming the
quadratic class at n where it hurts (say n ≥ 10³ ops), (ii) a T2-real workload (e.g. the
perceptron/least-squares demo) whose interpreted+replay time is reported, and (iii) the
one-shot narrowing written into ADR-0087's scope. Absent (i)+(ii), puxf.3 stays open on
its own merits and unbuilt.

### F4 — the surface

- **(A) Explicit ops in a region:** user writes `d_mul(c, a, b)` (or `c.d_mul(a, b)` per
  F1-B) inside `with AD { .. }`. Pro: zero elaboration work; honest about what AD is
  (an interpretation of *named* operations); works today. Con: differentiable code is
  written twice-removed from ordinary arithmetic — real ergonomic tax.
- **(B) `grad(f)` transform spelling:** a first-class function-to-function transform.
  In handler-AD, `grad` is a ~5-line *library* fn over A (install, seed, project) — not a
  compiler transform; the JAX-shaped spelling with none of JAX's tracer machinery. Con
  alone: doesn't remove A's op-spelling inside `f`.
- **(C) Elaboration rewrite:** inside a marked region, `*`/`+`/`-` over Dual-classified
  operands elaborate to performs — the precedent is landed (the elementwise-array rewrite
  in `elaborate_run`, rewired not bypassed under ADR-0129 N1; grade.ax's operators stay
  untouched). Pro: ordinary arithmetic differentiates; the "one construct over the whole
  language" reading at the surface. Con: needs the Dual classification at elaboration
  time (rung-(a) types make it possible; Dyn operands force a conservative rewrite);
  a real design of its own.
- **(D) Both-on-the-gradient:** A/B now, C as the ergonomics rung — explicit ops remain
  the desugar target forever (the elaboration *produces* A).

**Recommendation: D**, concretely: T1/T2 ship A + B (grad-as-library is the demo
headline); C is filed as the ergonomics follow-on with the elementwise rewrite named as
its pattern, and the ADR fixes A as the canonical core so C never forks semantics.

### F5 — AD × grades: differentiating a lin-carrying region

The facts (§1f) decide most of this: forward regions scale [1,1] (lin legal); reverse
regions scale ω (lin/aff/gr[n] *rejected* inside, with the consume-before-the-region
hatch). Options for the posture:

- **(A) Accept the ω-rejection as correct semantics.** Under trail-replay, the region
  prefix genuinely re-executes — a lin resource IS used more than once. ADR-0070's law
  doing its job (`awith-scaling-decision.md` §4's own closing argument). A
  reverse-differentiated region is a copy context; resources don't belong inside it.
- **(B) An AD-aware refinement of the m-rule** — e.g. a proof that replay re-execution of
  a *pure* prefix doesn't "use" resources observably. Rejected for now: it re-opens the
  exact category error the L3b amendment closed (executions, not resumes, are the scaled
  quantity), and purity-of-prefix is the puxf.4 analysis's territory — a future
  refinement rung (`artex-ds4e`-shaped), not a launch requirement.
- **(C) Is a tangent lin?** No — recommend: tangents/adjoints are ordinary unrestricted
  values (they are *about* a value, not a resource); a Dual wrapping a lin resource is
  the pathological case and it is already rejected by (A) whenever reverse is involved.
  One honest future note: quantum + AD (differentiating a circuit with lin qubit wires)
  collides A head-on — parameter-shift-style differentiation of `lin`-carrying regions
  is a research question to *record*, not solve.
- If puxf.3's one-shot capture ever replaces replay for reverse, ω was recorded as
  revisitable on exactly that cliff (ADR-0127 L3b: "revisitable if first-class capture
  ever lands") — F3-B and F5 are coupled; the ADR should cross-reference them.

**Recommendation: A + C's posture, B filed as future refinement, the quantum collision
recorded.**

### F6 (discovered) — the tape/adjoint state discipline under cvgn

Naive reverse-mode accumulates adjoints by mutating a caller-owned cell from clause
bodies — and §1c shows clause-body execution counts are *tier-divergent* (3× vs 2×,
artex-cvgn, open P2). Gradients that differ by tier are disqualifying. Options:

- **(A) Pure-fold reverse (the Tracer pattern):** clauses do `let r = resume(p)  combine`,
  the adjoint structure IS the region's value — recorded ANSWERS are exact on both tiers
  (the cvgn finding's own positive half); no clause-side mutation at all. Cost: the
  combine allocates per replay run; still correct.
- **(B) Slot-keyed idempotent writes:** mutate the cell but key writes by op slot/wire so
  re-runs overwrite with the same value (idempotence, the cvgn safe rule). Fragile:
  `+=` is exactly what adjoints want and exactly what is not idempotent.
- **(C) Parameterized handler state** — the recorded S6 need (bead artex-3pai). Right
  long-term home; not landed; must not gate T2.

**Recommendation: A for T2/T3** (it is also what makes the de Vilhena–Pottier-style
correctness argument portable), B documented as the hazard it is, C cross-filed to the
S6 need. Rider: fixing cvgn ("clause-once" floor semantics) flips the canary to 2 and
weakens this fork — the AD ADR should name cvgn as a wanted-by.

---

## 4. Open questions for the critic (probe list)

- **Q1 — probe the dossier's "interpreter runs full handler-AD TODAY" claim.** Build T1's
  forward-dual handler and a T2-shaped pure-fold reverse handler as throwaway probes;
  check d/dx and a 3-op chain gradient interpreted. The machinery reading (§1a-c) says
  yes; the claim is the dossier's until a probe runs. Include a cross-fn case (a helper
  performing `d_*` — ADR-0084's territory) and a `while`-loop body (§1f, jo27).
- **Q2 — measure the trail-replay cost class** on a chain of n non-tail ops, n ∈
  {8, 16, 32, 64} (+ larger if tolerable), counting prefix executions (the
  awith-scaling probe technique) and wall time, both tiers where drivable. Expected:
  quadratic-class in n, exponential only under nesting. This is F3's evidence bar (i).
- **Q3 — probe same-op nesting's actual current failure mode** per ADR-0082's punt:
  (a) ambient `with AD { with AD { .. } }` interpreted — innermost-wins semantics? silent
  wrong tangent? (b) the same natively — does `ms_drivable`/`ms_nested_ok` refuse (honest
  degrade per ADR-0085) or does `$msf$<op>` collide into a miscompile? (c) the F1-B
  question: capability-directed same-op nesting (`with c1 = AD { with c2 = AD { .. } }`)
  on BOTH tiers — if this works, F1's recommendation stands; if not, F1-A moves first.
- **Q4 — probe clause forwarding:** can an inner AD clause body itself perform the outer
  instance's op (ambient and directed)? §1e's seeding reading says the outer stack is in
  scope; the modes-compose story requires it.
- **Q5 — probe the Dual carrier:** `struct Dual[T]` construction/field-flow through a
  handler clause and through a `$loop$` hoist; and the native boxed-float breakage scope
  (does T1 need the floatdyn forced-dynamic shim like quantum.ax:163-177?).
- **Q6 — probe F5's facts:** a `lin` param used inside `with Forward { .. }` (expect
  accept, m=[1,1]) and inside a non-tail reverse region (expect the ω rejection + the
  teaching hint). Also the silent-0 unhandled-perform hazard (eval.ax:1192) for an
  escaped `d_*` op — and whether declared rows catch it at check.
- **Q7 — probe placement:** confirm the AD effect cannot live in `lib/std` (AX0007 on op
  import, per the 3pai probe) at HEAD, so the ADR's placement section is fact not
  folklore.
- **Q8 — the cvgn interaction:** run the pure-fold reverse handler and verify gradients
  are tier-identical even where clause bodies run 3× vs 2×.

## 5. Census / pin obligations

AD is purely additive — **zero existing verdicts may flip**: no selfhost, lib/std,
example, demo, or test source declares a `d_*`-shaped effect (the effect namespace is
per-unit; still, the census grep is owed at implementation HEAD). The freeze set for any
slice that touches grade.ax/eval.ax/llvm.ax is the standing one: the grade_demo verdict
string, the effectfloor/mult/quantum(+dyn) pins including the cvgn canary at its current
value 3, adr0125_tests, and the fixpoint gen2 == gen3 with the re-bless rule per slice.
New pins owed by the ladder: T1 forward results both spellings; T2 gradient == forward on
the chain + the tier-identity pin (Q8); T3 a nested (second-order) value pinned on
whichever F1 mechanism lands, with the *other* mechanism's failure mode pinned as a
diagnostic (no silent wrong derivative anywhere — the perturbation-confusion claim is a
pin, not a sentence); the escaped-op hazard pinned (silent 0 today, whatever the ADR
decides it becomes); and the F5 pair (lin-in-forward accepted, lin-in-reverse rejected)
pinned in mult_tests. Sequencing note: the campaign starts scalar/interpreted NOW
(nothing in T1–T4 waits on tizg or the gate-holder's floor work beyond ordinary rebase);
T6 waits on `artex-vrdb`, named wanted-by-three-epics once this ADR lands.

---

*[vs-dossier] ledger (evidence over folklore):* (1) "sealed capabilities" is
unforgeability-by-value-model + AX0025, not a seal mechanism — §1d. (2) "interpreter runs
full handler-AD TODAY" is consistent with the source reading but carries the cvgn caveat:
*state-mutating* reverse handlers are tier-divergent in side-effect counts; the claim
holds cleanly only for pure-fold shapes — §1c/F6, probe Q1/Q8. (3) The dossier's
"efficient native reverse REQUIRES one-shot non-tail capture" is adopted as F3-B's
premise, but the *measured* cost class that makes it a go is deliberately left to Q2 —
no number in this brief is pre-committed. (4) `ax_ms_perform_op`'s 3 payload slots
(rt.ax:1242) is a concrete op-arity ceiling on AD op signatures the dossier does not
mention — designed around in T1 (state cell + 2 operands fits exactly).*

---

## 7. The critic's findings (2026-08-08, probes /tmp/critv9ch at b3d3f25) — VERDICT: accept-with-amendments

Where this section contradicts §§0–6, this section wins.

**F-1 — T1 CONFIRMED: forward-dual handler-AD runs TODAY, both tiers.** The critic wrote
it: d/dx of x²+3x at 2 → primal 10, tangent 7, exit 0, interpreted (p1) AND AOT-native via
the compile-away (p1b); the cross-fn perform performs work; a `while`-loop in the region
works natively (p16: x⁴ → 16/32); float duals interpreted (p17: 2.25/3.0).

**F-2 (amendment 2) — T2 pure-fold reverse is INTERP-ONLY at HEAD.** grad = 7 interpreted
(p2); natively, any `insert`/`push`/`print` in region bodies silently degrades to the
interpreter (`ms_builtin_pure`, llvm.ax:1985; the gate, llvm.ax:2137), and driver-accepted
shapes with boxed resume answers SEGFAULT (bug **artex-sd0l**: p11f_min4 — one non-tail
op, `resume(list(x+1,5))` → SIGSEGV native, correct interpreted). F3-A's "both tiers,
now" is struck.

**F-3 — the cost curve (the mandatory numbers).** n-op non-tail chains, single-resume:
body entries **n+1**, op-site arrivals **n(n+1)/2 + n**, EXACT at n = 4/8/16/32
(5/14, 9/44, 17/152, 33/560) — **quadratic-class CONFIRMED, not exponential**
(compounding needs multi-resume). Wall time interpreted: n = 64 → 73 ms, 128 → 262,
256 → 1146, 512 → 5830, 1024 → **29,982 ms** (~5×/doubling). Native driver i64:
1024 → 8 ms, 2048 → 25, 4096 → 96, 8192 → 472 (~60× cheaper constant). At the brief's
own n ≥ 10³ bar, interpreted replay reverse = **30 s/gradient — unusable**.

**F-4 (amendment 3, bug artex-v81g) — ambient same-op nesting is BROKEN BOTH TIERS.**
The inner handler leaks past its own region close (p4c: expected 200100, got 200200 both
tiers; the perform AFTER the inner region still routes to H2). Interpreted mechanism
found: eval.ax:1084 `with_handler`'s in-place `push(get_h(env), h)` through the shallow
`dict_copy` — the install is never popped. Native mirror: `$msf$<op>` never restored.
Masked for distinct-op nesting. §1e's "the interpreter has a *semantics* question" is
replaced by: the interpreter is WRONG after the inner extent, today. F1-A is a two-tier
bugfix owed regardless of the fork outcome.

**F-5 — capability-directed same-op nesting works both tiers FOR TAIL CLAUSES** (p5:
`c1.ask()` from inside c2's region + after the inner close → 100200100 exactly, both
tiers — F1-B confirmed); with NON-TAIL clauses the tiers diverge in the ANSWER (bug
**artex-u6py**: p14 → native 1422 the correct deep-handler fold, interpreted 1522 — the
outer clause's combine applied twice, the second consuming the first's output). T3
(nesting = higher order) is blocked on this fix under EITHER F1 mechanism.

**F-6 — clause forwarding is real, both tiers** (p13: an inner clause performing the same
op routes to the OUTER handler → 101 both tiers).

**F-7 (amendment 5, bug artex-17n0) — escaped performs.** Bare escaped performs are
caught at check (AX0010 — better than §1e feared); the live hazard is `performs <op>`
declared on `main`: check passes, interpreted silent 0 (eval.ax:1192), native raw clang
"use of undefined value @ax_main". Pin both.

**F-8 (amendment 4) — the 3-slot op-payload ceiling is ENFORCED as check-tier AX0029**
for driver-reachable clauses only ("the effect runtime marshals at most 3 op arguments;
make the clause tail-resumptive or reduce the op's arity"); tail clauses take any arity
(p7b: 4-arg native 4321). artex-oyr9 should be re-scoped to cite AX0029 (no silent
truncation exists).

**F-9 — F5's grade table confirmed verbatim on the live checker** (lin all-tail ok, p8;
lin non-tail AX0013 + the hatch text, p8b).

**F-10 (amendment 7) — `Dual[T]` through op payloads + resume works both tiers** (p9b:
10/7 native) BUT direct field access on a region's Dyn result is refused (AX0005
statically-unknown receiver, p9) — typed projections/struct-typed params are required at
every Dyn boundary crossing; F4-C elaboration needs types at bindings for the same
reason.

**F-11 (amendment 6) — the cvgn hazard is SCOPED.** Mutable-cell accumulation in
ANF-shaped (let-sequenced) code is tier-stable (p10/p10b: 1/1 both tiers); the divergence
trigger is performs in call-ARGUMENT position (p10c/p10d: native 1/1, interpreted 1/2).
An ANF-emitting elaboration would neutralize most of it. But B4 (u6py) means even
pure-fold answers tier-diverge under same-op nested caps — the Q8 tier-identity pin must
include a nested case.

**F-12 — placement fact confirmed** (pub effect op import → AX0007, p15).

**THE BIG AMENDMENT (ranked 1) — F3 gains the missing option: closure-carrier
("backpropagator") reverse with ALL-TAIL clauses.** Built and measured (p12): reverse
gradient of x²+3x at 2 → primal 10, grad 7, **NATIVE via the compile-away** (no driver,
no replay, no ω), tier-identical interpreted (p12b). §1b's "the forward/reverse asymmetry
is already in the algebra" is REFUTED — the asymmetry is a property of the
resume-then-combine *carrier*, not the algebra. Honest cons: fan-out sharing duplicates
backward work without a tape (Pearlmutter–Siskind), and ALam capture makes graded vars
[0,ω] — the F5 story *shifts* (a reverse region need not be ω — DEMONSTRATED, not
revisitable-on-puxf.3) rather than vanishes. Consequence: "efficient native reverse
REQUIRES one-shot non-tail capture" is dropped; puxf.3's customer narrows to
DAG-sharing/tape workloads.

**Settled by evidence (no walkthrough time needed):** F1 mechanism-B is the only same-op
door not broken today (tail shapes); ambient-A is a bugfix owed regardless; F2-B works
with the typed-projection caveat; the F5 table stands; F6-A stands with narrowed scope;
the placement fact.

**Genuinely the owner's:** (1) the T2 canonical reverse — resume-then-fold
(literature-portable, interp-only, quadratic) vs backprop-closures (native today, linear
on trees, weaker sharing) — a fork the brief didn't have; (2) whether puxf.3 stays the
named go/no-go or narrows to the tape/DAG customer; (3) whether ambient-A remains the
endgame surface once fixed, or capability-directed becomes canonical; (4) the F4 surface
(unprobed; D stands); (5) bug sequencing — sd0l/v81g/u6py fix-first vs interleaved with
T1.

New beads filed off this critique: **artex-sd0l** (P2), **artex-v81g** (P2),
**artex-u6py** (P2), **artex-17n0** (P3).

*Amended decision line: forks F1/F2/F5/F6 are evidence-settled as amended; decision
needed = the five owner items above, walked 1-by-1.*

---

## 8. DECIDED (2026-08-08, owner walkthrough — the five §7 items)

1. **T2 canonical reverse = BACKPROP-FIRST, fold as spec.** Closure-carrier reverse is T2
   (native now via the compile-away, linear on trees); the resume-then-fold driver shape
   stays as the executable spec / test oracle interpreted — the two pinned equal on shared
   workloads as they land. Tape/sharing machinery arrives when a workload demands it.
2. **puxf.3 NARROWED to the tape/DAG customer** — no longer the campaign go/no-go; decided
   when T5's economics workload exists.
3. **Routing: CAPABILITY-CANONICAL for AD** (`with c = AD`, directed performs) — the only
   door that works today AND the freshness discipline as surface (the flagship
   perturbation-confusion claim made explicit). Ambient stays for single-instance
   ergonomics; the v81g/0082 fix is owed regardless.
4. **Bug sequencing: v81g + sd0l FIX-FIRST** (the wr0n precedent) before T1; u6py rides
   with T3 (its only consumer).
5. **F4 surface confirmed as recommended** (both-on-the-gradient: explicit ops + grad-as-
   library now, elaboration rewrite later).

ADR follows; T1 (forward-dual) starts after the two bug fixes gate.
