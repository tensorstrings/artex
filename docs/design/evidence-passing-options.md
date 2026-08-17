<!-- fable-5 · 2026-08-17 · context: bead artex-udct (evidence-passing lowering rung 1,
     sequenced LAST of its campaign — after ytea (its selector, ADR-0126 landed) and with
     ADR-0124 settling time on llvm.ax now banked). Produced as a docs-only design draft at
     HEAD 980eb3f (tree clean); every claim below is a SOURCE-READING claim anchored
     file:line at that state — NO probes were run (the toolchain is held by a gate-holder);
     the probe-based critic pass runs after and §4 tells it exactly what to fire at. Where
     this brief's source reading contradicts the udct bead text, that is flagged inline with
     [vs-bead] and collected in §6. -->

# Evidence-passing lowering rung 1 — the options brief (bead `artex-udct`)

*A pre-ADR decision brief. Sibling of `autodiff-options.md`,
`awith-scaling-decision.md`, and `polymorphic-data-types-options.md`; input to the
adversarial critic pass and then the owner's 1-by-1 fork walkthrough. The charter: one-shot
handler shapes compile to capability-argument passing — the evidence/capability-passing
compile-away ADR-0006 named as the grade-directed fast path ("Effekt-style
capability-passing + specialization … applied exactly where the Grade permits",
docs/adr/0006:7), proven recoverable by the wk0.9 spike (530× native, ADR-0006:27-37) and
partially shipped by ADR-0079's lexical increment. The AD campaign (ADR-0132) is the named
customer: `autodiff-options.md:46-50` records udct's evidence ABI as "the complementary
forward-mode/tail fast path".*

**Motivation, two sentences.** Evidence-passing turns a directed one-shot perform from an
op-frame round-trip (`ax_ms_perform_op` frontier + trail extend + full body replay per
resume — quadratic body re-execution on an n-op chain, ADR-0132's measured economics) into
a **direct clause call** with the capability as an ordinary argument — linear, inlinable,
specializable by LLVM, the Koka/Effekt lineage (Xie–Leijen evidence passing; Schuster–
Brachthäuser–Ostermann capability-passing specialization) that ADR-0006 committed to and
the wk0.9 spike measured at 6.8× same-VM / 530× native. Today that fast path exists ONLY
for ambient `with H` (the `@osh:` skim); the AD-canonical directed spelling `with c = H`
(owner decision 3, ADR-0132 §"five owner decisions") never reaches it — every all-tail
directed install takes the replay driver natively while the interpreter runs the same
program on the direct fast path (eval.ax:1309-1310), a standing cross-tier mechanism
asymmetry rung 1 exists to close.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the evidence representation; F2 — rung-1 scope
(directed-only vs ambient-synthesized); F3 — the tier story under the tier-coherence
doctrine; F4 — interaction with grades / the AWith ω-rule; F5 (discovered) — the
eligibility selector (structural `is_tail_resume` vs the `mr_of` grade facts — the
"grade-as-selector" the bead names); F6 (discovered) — the cross-function mechanism
(specialization vs evidence parameter, and the ADR-0089 row-eligibility question).

**Already made, and this brief conforms to it:**
- **Evidence-passing is the one semantics; specialization is the grade-directed
  optimization** (ADR-0006, confirmed by spike artex-wk0.9 — no second translation
  needed). ADR-0077 fixed it as the C-runtime retirement strategy; ADR-0079-0082/0086
  executed the ambient rungs.
- **The lexical one-shot compile-away is NATIVE and shipped** (ADR-0079;
  `ll_ops_oneshot` llvm.ax:1738-1747, `ll_with_oneshot` llvm.ax:1784-1797) — the udct
  bead's own 2026-08-01 re-frame supersedes its "spike-only" premise. §1a anchors what it
  emits.
- **The degrade ladder stands**: specialize → driver → runtime `ax_eff` → whole-program
  interpreter degrade with the loud tier note (ADR-0085; classifier =
  `ir_uses_runtime_effects`, an `@ax_eff` call-site scan). Rung 1 widens the top rung; it
  must never make the ladder lie (silent wrong > honest degrade is the standing doctrine,
  re-affirmed by artex-jgnj's fix).
- **The selector facts are landed** (ADR-0126/0127, bead artex-ytea closed): `@mc:`
  ceilings single-sourced with derived `@m:`/`@mz:` views; `mr_of(hname, op, ftable)` →
  `[realized-lo, realized-hi (ω=-1), tail-bit]` as a pure derivation "any consumer
  recomputes from `@h:` + `@mc:` in its own ftable" — written FOR udct (grade.ax:409-423,
  the comment literally titled "the udct contract"); AX0027 realized ≤ ceiling
  (grade.ax:393-407); AX0029 the driver 3-arg ceiling (grade.ax:280-291).
- **Routing is capability-canonical for AD** (ADR-0132 owner decision 3): `with c = AD`,
  directed performs, instance identity as the perturbation-confusion discipline. Rung 1's
  customer performs *directed*, so directed-first is not a preference, it is the customer's
  spelling.

**Deferred (named, not designed here):**
- **Non-tail one-shot without the replay driver** (true continuation materialization for a
  single resume — the Koka ev-1 case). The driver carries it correctly today; rung 2+.
- **Multi-shot evidence** — the trail-replay driver IS the ω story (ADR-0081/0082); the
  general segmented-capture engine stays ADR-0029/0087 territory.
- **The per-slot parent-cursor driver rung** (ADR-0082's punt, re-recorded by artex-jgnj)
  — orthogonal driver surgery; though see §2's note that rung 1 may make part of it moot
  for the all-tail nesting-mode class.
- **First-class handler values at the surface** (`H` as an expression) — F4 shows the
  check tier's m-derivation would degrade to gradual pass-through; explicitly out.

---

## 1. The landed-facts inventory

### 1a. What the ambient one-shot skim already compiles away — the emitted shapes

`ll_with` (llvm.ax:2383-2388) routes ambient `with H { body }`: if every op is
non-multi-shot AND every clause provably tail-resumptive (`ll_ops_oneshot`,
llvm.ax:1738-1747, gating on the shared `ast.ax::is_tail_resume`) and no enclosing driver
handles the same op (`osh_shadows_ms`, llvm.ax:2377-2381, the v81g rider), the region
compiles AWAY:
- each clause is emitted as a module-level fn with the tail `resume(e)` **rewritten to
  `e`** (`strip_resume_tail` via `ll_osh_clause_reg`, llvm.ax:1750-1756) — resume is the
  identity, no `ax_eff_resume`;
- `@osh:<op> → clause-symbol` is installed save/restore-scoped in the shared `$ft`
  (`ll_osh_install`, llvm.ax:1760-1772);
- the body is emitted **inline** in the current scope (no capture marshalling, no region
  fn) and `perform op(args)` emits `call i64 @ax_clause$H$op$K(args)` — full arity, no
  3-pad (`ll_perform_oneshot`, llvm.ax:1602-1611);
- a helper fn that performs an active one-shot op is **specialized**, not parameterized:
  re-emitted as `@ax_<f>$osh$K(same params)` while the `@osh:` mappings are live
  (`osh_variant`, llvm.ax:1907-1921), routed at the call site by `ll_call`'s osh branch
  (llvm.ax:822-823) under the `@osh_on` marker (llvm.ax:1791-1794), reached by the
  transitive AST scan `fn_performs_osh` (llvm.ax:1900-1903). The evidence is the *clause
  symbol*, threaded through the ftable at emit time — zero runtime arguments.

So the ambient tail-one-shot fragment already meets rung 1's performance bar: direct
calls, zero `ax_eff`, linear. **[vs-bead]** the bead's "what is at zero: evidence
PARAMETERS for cross-function performs" is imprecise — cross-function ambient one-shot
performs are already native *by specialization* (ADR-0079's resolved puxf.5.4c-oneshot
item); what specialization cannot reach is (i) any **directed** install and (ii) any
**fn-value** indirection (a closure or fn-reference performing the op — the j8g4 wall,
§3-F1).

### 1b. Where op-frame indirection remains — the directed gap

`ll_with_cap` (llvm.ax:2500-2519) has **no one-shot compile-away arm at all**. Its routing:
nesting-mode skim → runtime/degrade (llvm.ax:2515-2516, artex-jgnj); else `ll_ms_ok` →
the directed driver `ll_with_cap_ms` (llvm.ax:2367-2369: `ll_ms_build` over
`ALet(cname, AVar("$ms"), body)` — **the capability IS the frame pointer**); else runtime.
An all-tail directed handler — T1 `Forward`, T2 `Backprop`, T4 `Jet4`, every pre-T3
pinned directed shape — therefore emits, natively:
- an outlined re-runnable body `@ax_msbody$H$K($ms)` with a caps-array load prologue
  (`ll_ms_build`, llvm.ax:2298-2334; frame layout rt.ax:1189-1211);
- per directed perform: `call i64 @ax_ms_perform_op(i64 fr, i64 opid, i64 a0, a1, a2)` +
  a frontier-guard early-return (`ll_perform_directed`, llvm.ax:1631-1643) — **3 payload
  slots, args padded/truncated to 3** (llvm.ax:1635-1637; slots @80/88/96, rt.ax:1256-1258);
- per clause: a `$ms`-only fn whose binders load from the frame's 3 arg slots
  (`ms_wrap_args`, llvm.ax:2174-2180), dispatched by opid;
- `resume(v)` → `ax_ms_resume(frame, v)` = **extend the trail and re-run the body from
  the top** (rt.ax:1267, `ax_ms_run` rt.ax:1225-1236) — even for a tail clause; the
  driver has no tail fast path. An n-perform all-tail chain executes the body prefix
  O(n²) times. ADR-0132's measured economics (native driver "a ~60× cheaper constant,
  same [quadratic] class"; interpreted replay ~30 s/gradient at n=1024) price this
  machinery; the compile-away class is the escape.

Helper calls inside a driver body thread the frame as a trailing `$ms` evidence parameter
(`ms_variant` llvm.ax:2126-2141, `ll_call_threaded` llvm.ax:2145-2156, gated at
llvm.ax:820-821 by the transitive `fn_performs_driven` scan over `@msop:` keys,
llvm.ax:1852-1855) — so **threaded-evidence machinery already exists**; rung 1's directed
fast path can reuse its shape with the clause-table (not the frame) as the payload.

The interpreter, by contrast, runs the directed tail case on the **direct fast path**: a
directed perform whose op is non-multi-shot with a tail-resumptive clause evaluates the
clause body immediately, resume-is-identity, no trail (`perform_directed`,
eval.ax:1302-1311, the artex-xru8 shared-classifier rider; ambient twin `perform_walk`
eval.ax:1206-1222, artex-8y8i). Same values, different mechanism and cost class — the
capture-semantics oracle (wk0.9's key correction) is currently *green on values, red on
mechanism* for this whole class.

### 1c. The facts available at lowering time

Parse-written, survive into `compile_ll`'s fresh ftable (ADR-0126 "check-time ftable
writes are architecturally dead", grade.ax:409-416): `@mc:<op>` ceilings with derived
`@m:` (hi>1) / `@mz:` (hi==0); `@h:<hname>:<op>` clause `[binders, body]`; `@oa:<op>`
arity; `@op:<op>` effect membership; `@rt:` resume-type tri-state. Recomputable on
demand: `mr_of(hname, op, ftable)` → `[lo, hi, tail-bit]` (grade.ax:417-423) and
`awm(hname, ftable)` — the per-clause body-execution multiplicity whose `[1,1]` row is
**exactly the compile-away class**: `!has(@m:) && tail-bit == 1` (grade.ax:442-447,
ADR-0127 L3b amended rule). The native osh gate currently re-derives this structurally
(`ll_op_multishot` + `is_tail_resume` inside `ll_ops_oneshot`) — the bead's
"grade-as-selector (structure stands in today)". §3-F5.

### 1d. The AX0029 3-slot ceiling — what evidence-passing dissolves, and a suspected hole

`ms_arity_reason` (grade.ax:280-291) refuses a >3-arity op **only** when it is multi-shot
or its clause is non-tail ("driver-reachable"); a 4-arg *tail* clause passes check —
correct for ambient (the osh direct call carries full arity, §1a). But natively a
**directed** tail install takes the driver (§1b), whose perform marshals exactly 3 slots
(llvm.ax:1635-1637) and whose clause prologue reads exactly 3 (llvm.ax:2174-2180) — the
check's "driver-reachable" model appears not to know that directed routing drives tail
clauses. **Suspected live divergence: a 4-arg tail op under `with c = H` natively drops
arg 4 while the interpreter binds all four** (eval.ax:1310 binds the full argv). Probe
§4-Q3 before asserting; ADR-0132 noted AD signatures "fit state cell + 2 operands
exactly", so the campaign never hit it. Rung 1's direct-call lowering **dissolves the
ceiling for the evidence-passed class** (full-arity direct calls, as osh already proves);
AX0029 remains for genuinely driver-bound shapes (multi-shot, non-tail). The AX0029
registry row (ADR-0115:73) and its both-direction pins (ADR-0132 T1 acceptance) must be
re-worded, not deleted.

### 1e. The AD customer — what each T1-T4 shape gets today vs under rung 1

| Shape (compiler/examples/autodiff.ax) | Today, native | Under rung 1 |
|---|---|---|
| T1 `Forward` ambient (`with Forward` + `poly_amb`, :75-79) | osh compile-away: direct clause calls, `$osh$` helper variants, linear | unchanged (already the target shape) |
| T1 `Forward` directed (`grad_fwd`, :97; `poly(c, xd)` cross-fn) | ms driver: frame + `ax_ms_perform_op`×n + full replay per resume — quadratic | direct clause calls, capability as argument; linear — **the headline win** |
| T2 `Backprop` directed (all-tail closure-carrier, :114-117) | ms driver, same quadratic replay | direct calls; the backward sweep (`bpull` after the region) untouched |
| T2 `FoldRev` (non-tail resume-then-fold, :145+) | ms driver — the trail IS the semantics | out of scope (stays driver; it is the executable spec, interpreter-priced) |
| T3 nesting-mode (`autodiff_nested.ax`; clauses perform against the parent instance) | SKIMMED off the driver → runtime `ax_eff` → whole-program ADR-0085 interp degrade (llvm.ax:2502-2516) | *potentially re-nativized*: all-tail clause-side parent performs become direct calls against the parent's evidence — no trail exists, which is exactly how the interpreter runs this class (jgnj notes: tail fast path, "no trail at all") — §3-F2, probe Q5 |
| T4 `Jet4` directed (all-tail, :210-214) | ms driver ("DRIVER-NATIVE", ADR-0132) | direct calls, linear — nth-order-in-one-pass at compile-away cost |

The j8g4 boundary stands regardless: `grad(f)` over a fn VALUE is broken on every
engine (bead artex-j8g4); rung 1 accelerates *named-circuit* shapes only unless F1
chooses a representation that also fixes fn-value indirection (it should not try — §3-F1).

---

## 2. What rung 1 is, precisely

Detect, per `with c = H { body }` install: every op of `H` non-multi-shot, every clause
tail-resumptive (the `mr_of`-or-structural selector, F5). Then lower with **no frame and
no driver**: clauses emitted as module-level fns (tail resume stripped — `ll_osh_clause_reg`
verbatim), the capability `c` bound to an **evidence value** (F1), directed performs
`c.op(args)` emitted as direct clause calls resolved through the evidence, the body inline.
Cross-function: a helper receiving `c` and performing against it gets the evidence as an
ordinary argument — it already HAS it (`c` is a surface parameter: `poly(c, xd)`), which is
why directed-first is the cheap first rung: **the surface already passes the capability;
the lowering just has to stop routing it through a frame.**

---

## 3. The decision forks

### F1 — the evidence representation

What is the runtime value of `c` in an evidence-passed region? Today's representations
are already path-dependent: interp `$cap(H, frame-id)` (eval.ax:1278), driver = the raw
frame pointer (llvm.ax:2367-2369), runtime path = the prompt id (llvm.ax:2498-2530).

- **(a) Static resolution — the capability value is inert; performs resolve at emit
  time.** The binding `c = <anything cheap>` exists only for identity/escape; `c.op(args)`
  compiles to `call @ax_clause$H$op$K(args)` because the emitter knows `c`'s binder maps
  to handler `H` (a `@cap:<binder> → H` scope fact, the `@osh:` pattern one level up).
  Cross-fn helpers are **specialized per handler** (the `osh_variant` mechanism with the
  binder-mapping live). Pros: zero runtime cost, no new value shape, no call3/call6 ABI
  pressure, reuses two shipped mechanisms wholesale; exactly Effekt's second-class
  condition, which ADR-0006:20 already names as the specialization selector. Cons:
  specialization blow-up is per (helper × handler) — acceptable at AD's scale; loses when
  `c` flows through a fn VALUE or into a stored structure — but that whole class is the
  j8g4 wall today (broken on every engine), so nothing regresses: the gate must detect
  evidence-escape (c captured by a lambda, stored, returned) and fall to the driver/runtime
  honestly.
- **(b) A record/closure per handler** — `c` = a heap cell of clause fn-pointers (+ later
  handler state). Pros: first-class-clean, one code path for static and dynamic receivers,
  the Koka ev-vector shape. Cons: indirect calls (kills inlining, the very win sought);
  builds on the fn-value floor that artex-j8g4 just proved broken in every combination
  (`ll_callclosure`'s class, llvm.ax:396-414 — and its interp twin `apply_local` runs
  bodies in the *captured* env, the silent-0 shape) — a handler-as-closure representation
  hits the same wall, named here so the critic probes it rather than the implementer
  discovering it; a new heap shape must also clear the tagged value model and GC.
- **(c) A fn pointer per op as separate arguments** (op-arity evidence explosion). Pros:
  direct calls after one indirection. Cons: multiplies helper arity by op count; collides
  with the fixed-arity JIT floor (call3/call6, ADR-0100 — jit.ax:6) and the ≤3 marshalling
  surfaces everywhere; strictly worse than (a) or (b).
- **(d) The capability value = a tagged index into a module-level clause table** (a
  hybrid: one i64, dynamic dispatch through a static table). Pros: fn-value-safe in
  principle. Cons: still indirect; invents a fourth capability representation; the
  dynamic-receiver case it serves is exactly the class the honest degrade already covers.

**Recommendation: (a).** It is the wk0.9 spike's own shape ("the evidence is statically
known → partial evaluation"), reuses `@osh:` + `osh_variant` + the `ll_call` gate pattern
verbatim, and adds no runtime representation. The fallback for escaping/dynamic `c` is
the existing ladder, honestly. Revisit (b) only when handler state (parameterized
handlers, bead artex-3pai) forces a runtime cell — and only after j8g4 is fixed.

### F2 — scope of rung 1

- **(a) Directed-only** (`with c = H` where every perform against `c` is receiver-known):
  the AD-canonical spelling (owner decision 3), the gap §1b proves, the surface that
  already passes the capability. Includes the T3 question: whether the nesting-mode skim
  (llvm.ax:2515) re-routes to evidence-passing when the whole tower is all-tail —
  recovering native T3 from the interp degrade (§1e). Recommend: attempt it as a rung-1b
  slice with its own pins (the jgnj flipped pins 81212/162016/2510/402 are the oracle),
  gated behind the plain directed slice.
- **(b) Also ambient one-shot via a synthesized capability** — rewrite `with H` to
  `with $c = H` and evidence-pass. Rejected for rung 1: ambient one-shot ALREADY compiles
  away better (inline, zero evidence); a synthesized capability would *add* machinery to
  the shape that has none.
- **(c) Directed + the mixed case** (one region, some ops tail / some non-tail — split
  routing per op). Deferred: `ll_ops_oneshot` is all-or-nothing per handler today and the
  osh/driver shadow interaction (v81g's class) makes per-op splitting a bug farm; the AD
  handlers are uniformly all-tail or all-non-tail.

**Recommendation: (a), with the T3 nesting-mode re-nativization as an explicit stretch
slice.** Directed-first is also what the bead's own sequencing implies ("the AD-canonical
directed discipline argues directed-first" — the task charter's phrase, and decision 3's).

### F3 — the tier story

- **(a) Native-only lowering, interpreter unchanged.** The interpreter ALREADY runs this
  class as direct clause evaluation (eval.ax:1309-1310) — rung 1 makes native *converge
  on the interpreter's mechanism*, shrinking divergence rather than growing it. The
  shared classifier (`is_tail_resume` + multishot, artex-8y8i/xru8) stays the single gate
  both tiers read. Divergence-risk analysis: (i) clause-execution counts — under the
  driver a tail clause body runs once per perform but the *body prefix* replays; under
  evidence-passing neither replays — native moves TOWARD interp counts; the cvgn canary
  (interp 3× vs native 2×, quantumdyn pin) involves non-tail clauses in the region, which
  disqualify the whole handler from rung 1 (all-or-nothing, F2c), so the canary is out of
  scope by construction — pin that. (ii) evidence-escape shapes (lambda-captured `c`)
  must degrade identically on both tiers — j8g4 shows they currently *crash* differently;
  rung 1's gate must refuse them to the ladder loudly, not extend the crash surface.
- **(b) Both-tier rework** (teach the interpreter an evidence value). Rejected: the
  interpreter needs nothing — it has no frame for this class already. Touching eval.ax
  buys zero and risks the 76-unit suite.

**Recommendation: (a).** One sentence of doctrine for the ADR: rung 1 is the rare change
where the native tier's mechanism *catches up to* the interpreter's, so tier-coherence
pins are convergence pins, not divergence guards.

### F4 — grades and AWith scaling

`awm()` derives the with-body multiplicity per installed clause from `@h:<hname>:<op>` +
`mr_of`, keyed by the **static handler name in the AST** (`AWith(h, body)` /
`AWithCap(c, h, body)` arms, grade.ax:380-384; unknown handler = `[1,1]` gradual
pass-through, grade.ax:439/456). Constraints:
- **Evidence-passing must not change m-derivation** — and under F1(a) it cannot: the
  surface keeps `H` a static name, the parse-written `@h:` keys are untouched, `awm` never
  consults the lowering. The rung-1 class is exactly `awm_clause`'s `[1,1]` row
  (grade.ax:444) — the algebra already prices it as run-once; the lowering finally makes
  the native cost match the priced multiplicity.
- The trap to pin shut: **any surface where the handler becomes a value** (a
  handler-valued `let`, `with c = f() { }`) would make `awm` see an unknown handler →
  `[1,1]` pass-through → `lin` under a secretly-ω handler. Rung 1 must not open that
  surface (already listed deferred, §0); a mult_tests pin asserting the surface still
  rejects a non-name handler position is cheap insurance.
- Clause facts stay where they live today (parse-side `@h:` keys); F1(b)'s runtime record
  would NOT move them — check-tier facts and runtime evidence are different artifacts,
  and ADR-0126's "derivation, not write" already separates them. State this in the ADR so
  no future reader tries to make the runtime record the source of truth.

**Recommendation: no design change; two pins** (m-derivation byte-identical across the
slice — the grade_demo freeze string covers it; the non-name handler-position rejection).

### F5 (discovered) — the eligibility selector: structure vs grade facts

The bead: "selector = @m:/@mz:/@mc: grades replacing structural is_tail_resume with the
specialize→driver→interpreter ladder intact".

- **(a) Keep the structural gate** (`ll_ops_oneshot`'s `ll_op_multishot` +
  `is_tail_resume`) and merely extend it to `ll_with_cap`. Pros: byte-identical to the
  shipped skim, the shared-classifier tier symmetry (8y8i/xru8) preserved trivially.
  Cons: leaves the bead's grade-as-selector promise unrealized; the structural scan and
  the grade derivation could drift.
- **(b) Switch the native gate to `mr_of`**: eligible iff for every op, `mr_of(h, op,
  ft)` = `[_, _, tail-bit=1]` and `!has(@m:)` — i.e. `awm_clause` = `[1,1]`. Pros: ONE
  derivation shared by checker, AWith scaling, and lowering (the ADR-0126 S3 contract
  consumed as designed); ceilings participate (a declared `gr[1]` with a non-tail clause
  is already AX0027-rejected before lowering ever sees it). Cons: `mr_of`'s tail-bit IS
  `is_tail_resume` (grade.ax:421) — so (b) is (a) plus the multiplicity view unified,
  not a semantic change; the interp fast path must read the same predicate or the tiers
  fork (it currently calls `is_tail_resume` directly, eval.ax:1309).
- **(c) Grade-only (ceilings without the structural bit)** — unsound: a `gr[0..1]` op
  with a non-tail clause is legal (drop = abort) but not compile-away-able.

**Recommendation: (b), implemented as a thin predicate over `mr_of` used by BOTH the
native gate and the interp fast path** (one fn on the shared floor, the `is_tail_resume`
precedent — ast.ax placement so tiers cannot drift). This realizes the bead's selector
sentence at near-zero risk because the tail-bit is definitionally the structural check.

### F6 (discovered) — the cross-function mechanism and row eligibility

For a helper that RECEIVES `c` and performs against it (the `poly(c, xd)` shape):

- **(a) Specialize per handler** (the `osh_variant` pattern with the binder→handler
  mapping live): direct calls inside the variant; the trigger is the existing transitive
  AST scan (the `fn_performs_osh` shape, extended to directed performs against a
  known-handler binder). Conservative, tier-safe, shipped-pattern reuse.
- **(b) True evidence parameter** (the `ms_variant` trailing-arg pattern, but carrying
  the clause-table evidence instead of a frame): one variant serves all handlers of the
  same effect. Pros: no per-handler blow-up; the ADR-0006 general scheme. Cons: indirect
  calls again (the evidence must be consulted at each perform), arity+1 vs the call3/
  call6 JIT floor, and it needs F1(b)'s representation.
- **The row question** (bead: "declared-rows-only vs ADR-0089 advisory-deep-row
  eligibility"): the native scans are ftable-AST-transitive, not row-based — they already
  see undeclared helpers, so ADR-0089's gradual posture imposes NO restriction on (a).
  Using *declared rows* to gate eligibility would be strictly less complete; using the
  advisory deep row (`body_row_deep`) as the trigger would wire an advisory surface into
  codegen — against ADR-0089's "never feeds enforcement" spirit (and artex-r3ui's
  pessimistic-⋆ rule for optimizers). Keep the AST scan.

**Recommendation: (a) for rung 1** — same reasoning ADR-0079 recorded when it chose
specialization over parameters for the one-shot class ("one-shot needs only the clause
symbol, hence specialization"); (b) is the rung-2 shape when non-tail one-shot needs a
continuation argument anyway.

---

## 4. Open questions for the critic (probe list)

- **Q1 — anchor the today-shapes table (§1e) with emitted IR.** For each AD handler
  shape (T1 ambient, T1 directed, T2 Backprop directed, T2 FoldRev, T4 Jet4, T3 nested):
  `scripts/ax emit` and grep the actual calls — confirm ambient T1 emits zero
  `ax_ms_*`/`ax_eff*` and directed T1 emits `ax_ms_perform_op` + `ax_ms_resume`. The
  brief's routing reading (no osh arm in `ll_with_cap`) is source-read, not probed.
- **Q2 — measure the op-frame vs direct-call overhead** on an all-tail directed chain,
  n ∈ {64, 256, 1024, 4096}: wall time under today's driver vs the same program spelled
  ambient (the existing compile-away as the proxy for rung 1's output). Expected:
  quadratic vs linear class split, plus the per-perform constant (runtime call + guard vs
  direct call). This is the rung's economics number; nothing in this brief pre-commits it.
- **Q3 — the §1d suspected hole**: a 4-arg op with a tail clause under `with c = H`,
  native — is arg 4 dropped (driver marshalling) while interp binds it? If yes, file the
  bug bead; it is pre-existing, not rung-1's, but rung 1's direct calls would silently
  fix-by-bypass and the pin story must say which behavior is canonical.
- **Q4 — the j8g4 intersection (F1)**: confirm a handler-as-closure prototype (a record
  of fn-pointers invoked via `ll_callclosure`) reproduces the j8g4/17n0 failure class —
  i.e. F1(b) is walled today. Cheap: one throwaway .ax with a fn-pointer record.
- **Q5 — the T3 stretch (F2)**: hand-simulate (or prototype behind a flag) evidence-passed
  all-tail nesting-mode: do the jgnj oracle values (81212 / 162016 / 2510 / 402) come out
  of direct-call semantics with no trail? The interpreter says yes (its traces showed
  zero replay); the risk is capability-identity under same-op nesting (c1 vs c2 evidence
  must not collapse — the perturbation-confusion pin 10-not-15 is the acceptance test).
- **Q6 — evidence-escape honesty (F3)**: `c` captured by a lambda, stored in a list,
  returned — today's directed behavior per path (gate refusal? degrade? the j8g4
  SEGFAULT?); rung 1's gate must map each to a refusal-or-degrade, never a crash or
  silent 0. Enumerate the shapes now so the gate's census is complete.
- **Q7 — fixpoint exposure**: the selfhost unit is effect-free (ADR-0079/0085 — the
  `keys_any_pfx` guard, llvm.ax:1857-1861, exists precisely so effect-free input never
  scans); confirm no `compiler/selfhost/*.ax` production file declares an effect op, so
  rung 1 is fixpoint-neutral by construction (gen2 == gen3 byte-identical expected, still
  verified per slice).
- **Q8 — the AWith freeze (F4)**: grade_demo verdict string + mult_tests 38 byte-identical
  across the slice; and probe that a `lin` param inside an evidence-passed directed region
  still accepts (the F5 row-1 pin, m=[1,1]) — the lowering change must be invisible to
  the checker.

## 5. Census / pin obligations

Rung 1 is a lowering change with **zero verdict flips owed**: no check-tier surface moves
(F4/F5 keep the checker byte-identical; the AX0029 dissolution is native-behavior, its
diagnostic untouched until the Q3 answer says otherwise). The census greps owed at
implementation HEAD: (i) every `with <c> = <H>` install in the corpus
(compiler/examples/{autodiff,autodiff_nested,capability,quantum,ocap,multiplicity}.ax,
lib/std/quantum.ax, tests/{effectfloor,mult,ad,ad3dyn,quantum,quantumdyn}_tests.ax) —
classify each as rung-1-eligible / driver / degrade and assert the classification changes
values NOWHERE; (ii) the j8g4/17n0 repro shapes stay refused-or-pinned, not newly crashed.
The standing freeze set for any slice touching llvm.ax (grade.ax/eval.ax should be
untouched per F3/F4): the grade_demo verdict string, effectfloor 36, mult_tests 38,
ad_tests 23 + ad3dyn 4, quantum(+dyn) canaries including cvgn at 3, adr0125_tests, the
full `ax-test.sh` battery, and the fixpoint gen2 == gen3 with the re-bless rule per slice.
New pins owed: the T1-directed value pins (10/7) preserved with an IR-shape assertion
(zero `ax_ms_*` in the emitted region — the ADR-0079 pin pattern,
`self_hosted_oneshot_effect_compiles_away_puxf51`); a driver-fallback pin (a non-tail
directed shape still routes to the driver); an evidence-escape refusal pin per Q6 shape;
if the T3 stretch lands, the jgnj oracle quartet re-pinned native in ad_tests with
ad3dyn's degrade pins retired in the same commit.

## 6. [vs-bead] ledger (evidence over folklore)

1. **"Evidence PARAMETERS for cross-function performs [are at zero]"** — overstated:
   ambient cross-function one-shot performs are native via `osh_variant` specialization
   (llvm.ax:1907-1921, ADR-0079's resolved item), and driver bodies thread frame-evidence
   parameters (`ms_variant`, llvm.ax:2126-2141). What is actually at zero: any compile-away
   for **directed** installs (`ll_with_cap` has no osh arm, llvm.ax:2500-2519), and any
   native story for **fn-value** indirection (artex-j8g4).
2. **"Evidence ABI: extra arg vs packed vector"** — the fork mostly dissolves under F1(a):
   the directed surface already passes the capability as an ordinary argument; statically
   resolved evidence needs no runtime ABI at all. The ABI question returns at rung 2
   (non-tail continuation argument) — recorded, not designed.
3. **"Census whether the compiler's own unit contains eligible shapes (fixpoint
   exposure)"** — source reading says no (the selfhost production unit declares no effect
   ops; the `keys_any_pfx` guard exists because of it), pending Q7's grep confirmation.
4. The bead's SEQUENCING note ("LAST of the campaign — after ytea") is satisfied: ytea
   closed 2026-08-07 (ADR-0126 implemented; `mr_of` is the landed selector), and llvm.ax
   has since absorbed the ADR-0124/jgnj waves — the settling condition the bead asked for.

---

## 7. The critic's findings (2026-08-17, probes /tmp/critudct at 52259ab) — VERDICT: accept-with-amendments

Where this section contradicts §§0–6, this section wins. Full probe record in the session
transcript; probe artifacts /tmp/critudct/.

**Confirmed:** the core gap (directed emit = ms driver, zero direct clause calls; ambient
twin = direct calls, zero runtime calls — IR-verified); the cost split MEASURED: directed
n=16384 → 1.77 s / 1.07 GB vs ambient ~0 s / 1.9 MB (quadratic factor ≈16 per 4× n) — and
the TIER INVERSION: the interpreter beats the native driver ~7× on the rung-1 class
(0.26 s at n=16384); value convergence green across every AD example (byte-identical
output both tiers); F5 selector unification safe (same ast.ax classifier by construction);
F6 specialization machinery shipped; fixpoint exposure nil.

**Corrections (supersede the named sections):**
- §1d: the arity hole is WORSE than "drops arg 4" — arg 4 is NEVER EVALUATED (side
  effects vanish, IR-verified dead) and the 4th binder is an OUT-OF-BOUNDS frame read
  (offset 104 past mem_alloc(104)) — live P2, filed as **artex-byaf**.
- §3-F3(ii): the escape census was wrong in kind — binder-aliasing, store-retrieve, and
  lambda-capture all WORK today with correct values via the driver. The gate's fallback
  must be the DRIVER, not refusal (refusal would regress native-correct shapes). Only
  fn-value indirection (j8g4) and post-extent performs (**artex-r23a**: native guts every
  user define, the degrade classifier reads the corrupted IR) are broken. `let`-aliasing
  joins the census a @cap: binder fact must handle.
- §3-F4: "the surface keeps H a static name" is aspiration — lowercase let-binders in
  handler position pass check today, and `with c = <call>` SEGFAULTS the front end
  (**artex-2bz7**). Move from "cheap insurance pin" to "pre-existing hole rung 1 closes
  or explicitly inherits".
- F5 granularity named as a fork: interp fast-paths per-OP, native gates per-HANDLER —
  values converge, execution counts don't, for mixed handlers.

**Settled by probes:** F1(a) static resolution; F2 directed-only; F3 native-only
(convergence posture); F5(b) thin shared predicate; F6(a) specialization.
**Owner forks:** (1) byaf canonical behavior BEFORE rung 1 vs fix-by-bypass; (2) escape
fallback = driver (probe-mandated) — confirm; (3) the granularity divergence: pin as
accepted vs unify per-op; (4) post-extent capability semantics (r23a's hidden question);
(5) the T3 re-nativization stretch slice in/out of rung 1.

## 8. DECIDED (2026-08-17, owner walkthrough — the §7 forks)

1. **byaf: GATE-FIRST.** ms_arity_reason learns directed-drives-tail as its own small
   slice (loud refusal of the silent-wrong shape), rung 1 then dissolves the refusal for
   the evidence-passed class. Two clean pins, no silent answer change.
2. **Escape fallback = the DRIVER.** Static resolution where provable; aliased/stored/
   captured capabilities keep their (probe-confirmed correct) driver path. Refusal only
   for the genuinely broken shapes (j8g4 fn-values, post-extent).
3. **Granularity: UNIFY PER-OP.** Native learns per-op skimming inside mixed handlers —
   the owner took tier coherence over lowering economy; rung 1 grows the per-op arm.
4. **Post-extent capabilities: REGION-SCOPED NOW, ESCAPE AS A DESIGNED RUNG (option C).**
   Post-extent perform = positioned defect on BOTH tiers (the interp's tail allowance is
   declared a bug, fixed with r23a); first-class tail-capability objects named as a
   future rung to be designed with the methods/dispatch work + a grade-carried escape
   annotation — the factory pattern arrives designed, not inherited from an accident.

ADR follows; the slice order: byaf gate slice → rung 1 (directed compile-away, per-op,
driver fallback) → r23a + the post-extent defect.
