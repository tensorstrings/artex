<!-- fable-5 · 2026-08-17 · context: epic artex-v9ch — the AUTODIFF campaign: differentiation
     as a first-class gradient with GENERAL higher order ("jax has it for special cases, I
     want it for more than just special cases"). Produced by the 2026-08-07 research dossier
     (bead artex-v9ch NOTES: handler-AD is the primary route — Wang ICFP'19, de
     Vilhena–Pottier LMCS'23 machine-verified incl. iterated differentiation, Sigal
     modes-compose), the options brief docs/design/autodiff-options.md (whose §7
     critique-findings section supersedes §§0–6 where they conflict), and one adversarial
     critic (probes /tmp/critv9ch at b3d3f25, verdict ACCEPT-WITH-AMENDMENTS): confirmed T1
     forward-dual running TODAY on both tiers (10/7), measured the replay cost curve exactly
     quadratic, DISCOVERED closure-carrier (backprop) reverse working native today — refuting
     "efficient native reverse REQUIRES one-shot capture" — and filed four live bugs
     (artex-sd0l, artex-v81g, artex-u6py, artex-17n0). The five remaining forks were walked
     1-by-1 with the owner on 2026-08-08; the decisions are recorded on bead artex-v9ch and
     in the brief's §8. Design ACCEPTED. -->
---
status: accepted; T0–T4 IMPLEMENTED 2026-08-17 — T0 (fb2c56c): v81g both-tier same-op
  leak fixed (interp shared-handle push; native mixed one-shot-in-driver shape) + sd0l
  boxed-resume frontier guards; the fold-reverse class opened NATIVE. T1 (a4cd51d):
  forward-dual — 10/7 both tiers, directed canonical, float duals native; artex-j8g4
  filed (fn-value grad broken, named circuits until fixed). T2 (b703226): reverse twice —
  backprop canonical + resume-then-fold spec, ALL EIGHT implementation×tier cells equal;
  the P–S fan-out odometer pinned (4 vs 2, T5's seed). u6py fixed en route (4118192 —
  the interp parent-cursor reset, op-independent). T3 (67f2b46): nesting = higher order;
  THE PERTURBATION-CONFUSION PIN PASSES (10, not 15-class) — the novelty claim is a test;
  HVP works. jgnj fixed (b339c88): nesting-mode installs take the loud ADR-0085 degrade
  (the scalar-baseline trail model can't serve clause-side parent performs — the per-slot
  parent-cursor rung is the recorded 0082 follow-up); frontier-guard enumeration complete.
  T4 (66cb094): the jet handler — x⁴+x³ at 2 → 24/44/60/54/24 in ONE pass, DRIVER-NATIVE;
  jets == nesting pinned equal; jets-over-reverse green. T5 (52259ab) MEASURED AND
  DECIDED 2026-08-17: chains→backprop (~4 orders native), fan-out→fold (2d vs 3^d exact,
  P–S to the digit); owner shipped the SHAPE RULE now, the tape-memoized backprop variant
  filed as the triggered follow-up, puxf.3 SHELVED (no measured cell pulls for capture) —
  docs/design/ad-economics-t5.md carries the tables + DECIDED block. REMAINING: T6
  (tensor AD, rides artex-tizg behind artex-vrdb) is decision-gated, not build-next.
---

# Autodiff as effect handlers: one derivative construct, nesting = higher order

Reverse- and forward-mode AD land as **effect handlers over the machinery that already
shipped** — the trail-replay driver (ADR-0081/0082/0084), the tail-resumptive compile-away
(`ll_ops_oneshot`), capability instances (`with c = H`), the `@mc:`/`@mr:` multiplicity
facts (ADR-0126), and the amended AWith ω-rule (ADR-0127 L3b). There is **one derivative
construct** — an effect whose ops are the differentiable primitives and whose handlers are
the modes (forward-dual, backprop reverse, resume-then-fold reverse, jet) — and **higher
order is nothing but nesting**: installing the same effect twice. That is the beyond-JAX
claim, stated precisely: JAX's generality breaks at per-transformation rule tables
(`custom_vjp` not forward-differentiable, `while_loop` not reverse-differentiable, `jet` a
third incomplete table); here a new order or mode is a new *handler*, zero new language
surface. The critic proved the floor is real: forward-dual handler-AD ran at HEAD on both
tiers before any campaign code existed (§7 F-1), and closure-carrier reverse ran native
through the compile-away (§7's big amendment).

**The defensible novelty, stated honestly (§7 amendment 1, §1d of the brief):**
capability-instance identity is the perturbation-confusion freshness discipline *as a
language mechanism* — each install mints a fresh frame id, `with c = AD` binds `c` to
`$cap(H, id)`, a tangent tagged with `c` cannot confuse with `c2`'s by construction. The
mechanism is **`$cap` unforgeability (no surface constructor spells the tag) plus AX0025's
check-tier rejection of directed performs on non-capability receivers** — NOT "sealed
capabilities"; no mechanism named "seal" exists, and this ADR does not oversell one. Where
JAX polices confusion with runtime trace levels, Artex's instance IS a first-class value.

## Decision

### The five owner decisions (2026-08-08, §8 verbatim)

> 1. **T2 canonical reverse = BACKPROP-FIRST, fold as spec.** Closure-carrier reverse is T2
>    (native now via the compile-away, linear on trees); the resume-then-fold driver shape
>    stays as the executable spec / test oracle interpreted — the two pinned equal on shared
>    workloads as they land. Tape/sharing machinery arrives when a workload demands it.
> 2. **puxf.3 NARROWED to the tape/DAG customer** — no longer the campaign go/no-go; decided
>    when T5's economics workload exists.
> 3. **Routing: CAPABILITY-CANONICAL for AD** (`with c = AD`, directed performs) — the only
>    door that works today AND the freshness discipline as surface (the flagship
>    perturbation-confusion claim made explicit). Ambient stays for single-instance
>    ergonomics; the v81g/0082 fix is owed regardless.
> 4. **Bug sequencing: v81g + sd0l FIX-FIRST** (the wr0n precedent) before T1; u6py rides
>    with T3 (its only consumer).
> 5. **F4 surface confirmed as recommended** (both-on-the-gradient: explicit ops + grad-as-
>    library now, elaboration rewrite later).

Decision 5 concretely: T1/T2 ship explicit ops (`c.d_mul(a, b)` inside `with c = AD`) plus
`grad(f)` as a ~5-line *library* fn (install, seed, project) — the JAX-shaped spelling with
none of JAX's tracer machinery. The elaboration rewrite (ordinary `*`/`+` over
Dual-classified operands elaborating to performs, the elementwise-array-rewrite precedent)
is the named ergonomics follow-on, and **explicit ops remain the canonical desugar target
forever** — the elaboration *produces* them, so it can never fork semantics.

### The evidence-settled forks (§7, no walkthrough needed)

- **F2 — the Dual carrier is `struct Dual[T]` via ADR-0130 rung (a)** (which was landed
  *for* this campaign — its header names AD as an unblocking dependent). Real at check
  (field flow, ctor inference, positioned wrong-instantiation errors), erased over the
  tagged runtime; nested AD gets `Dual[Dual[T]]` at the check tier for free — the
  type-level half of perturbation distinctness. **The typed-projection discipline is
  normative at every Dyn boundary (§7 F-10):** `Dual[T]` flows through op payloads and
  resume on both tiers, but direct field access on a region's Dyn result is AX0005-refused
  (statically-unknown receiver) — crossings go through typed projections or struct-typed
  params, and the future elaboration rewrite needs types at bindings for the same reason.
- **F5 — the grade table, three rows, confirmed verbatim on the live checker (§7 F-9 + the
  big amendment):** (i) a forward all-tail region scales m=[1,1] — `lin` stays legal
  inside it; (ii) a driver-path (resume-then-fold) reverse region scales ω — `lin`/`aff`/
  `gr[n]` rejected inside, with the consume-before-the-region teaching hint (AX0013); (iii)
  a backprop-reverse region is all-tail — **not ω** — but its ALam closure capture shifts
  graded vars to [0,ω]. The F5 story *shifts* rather than vanishes, and "a reverse region
  need not be ω" is DEMONSTRATED today, not revisitable-on-puxf.3. Tangents/adjoints are
  ordinary unrestricted values; the quantum collision (differentiating `lin` qubit wires)
  is recorded as a research question, not solved.
- **F6 — pure-fold/ANF state discipline, hazard scoped (§7 F-11):** the T2 spec handler is
  pure-fold (clauses `let r = resume(p)` then combine; the adjoint structure IS the
  region's value) — no clause-side mutation, the shape that keeps the de Vilhena–Pottier
  correctness argument portable. Where state is needed, the caller-owned cell pattern
  (quantum.ax) applies, and the cvgn hazard is now *scoped*: mutable-cell accumulation in
  ANF-shaped (let-sequenced) code is tier-stable; the divergence trigger is **performs in
  non-ANF (call-argument) position**. AD library/demo code keeps performs in let position.

### The measured economics (§7 F-3 and the big amendment — these numbers are normative)

- Trail-replay reverse on an n-op non-tail chain is **exactly quadratic**: n+1 body
  entries, n(n+1)/2 + n op-site arrivals (exact at n = 4/8/16/32), quadratic-class not
  exponential (compounding needs multi-resume).
- Interpreted wall time reaches **~30 s per gradient at n = 1024** (29,982 ms; ~5× per
  doubling) — at the brief's own n ≥ 10³ bar, interpreted replay reverse is unusable as
  the economics. The native driver is a **~60× cheaper constant** (i64: n = 1024 → 8 ms,
  8192 → 472 ms), same class.
- Backprop (closure-carrier) reverse is **native-linear on expression trees with no
  tape** — but fan-out sharing duplicates backward work without one (Pearlmutter–Siskind).
  That duplication is exactly the tape/DAG workload puxf.3 now serves, decided at T5.

### Constraints the slices ride (facts, not choices)

- **The op-payload ceiling is check-tier AX0029 (§7 F-8):** the effect runtime marshals at
  most 3 op arguments — enforced for *driver-reachable* clauses only; tail clauses take
  any arity. AD op signatures on the driver path fit state cell + 2 operands exactly. No
  silent truncation exists (artex-oyr9 re-scoped to cite AX0029).
- **Placement law (§7 F-12, AX0007, the quantum precedent):** effect ops have no
  pub/import story — the pure Dual/tape/jet algebra lives in `lib/std/ad.ax`; the effect
  declaration, handlers, and demos are colocated in `compiler/examples/`.
- **The artex-17n0 hazard needs its pin:** bare escaped performs die at check (AX0010),
  but `performs <op>` declared on `main` passes check and then diverges — interpreted
  silent 0, native raw clang "undefined @ax_main". Pinned both tiers until its fix lands.
- **Escaped-op honesty:** a `d_*` op escaping every AD region must never be a silent wrong
  derivative — AX0010 covers the bare case; the 17n0 pin covers the declared-row case.

### Deferred, named

**DMCI (`artex-4ea`)** stays a research track — its cited dossier does not exist in-repo;
write it before implementing; handler-AD does not block on it. **Enzyme** is a later
kernel-region accelerator seam only, behind T5, never the semantics. **AD of ε:** ADR-0131's
ε(B) bounds are closed-form in B, so differentiating defect bounds (learning as defect
minimization) is a recorded one-sentence future note in that lane, not a section here. **The
elaboration rewrite** is the ergonomics follow-on per decision 5, with explicit ops fixed as
its desugar target.

## Slices

The tracer ladder, resequenced per §8. Each slice is gated: `rebuild-native.sh` fixpoint
gen2 == gen3 + `ax-test.sh` + the re-bless rule **when selfhost/codegen changes**;
slices confined to `lib/std` + `compiler/examples` + tests need the suite only. Per-slice
commits.

- **T0 — the fix-first bug pair (in flight, its own commits, not this ADR's ledger):**
  artex-v81g (same-op inner-handler leak past region close, BOTH tiers — the ADR-0082
  completion rung; eval.ax:1084 in-place `push(get_h(env), h)` never popped; native
  `$msf$<op>` never restored) and artex-sd0l (native ms driver SIGSEGV on any boxed resume
  answer). T1 starts after this gate.
- **T1 — forward-dual:** `effect Diff { d_add, d_mul, … }` + `Dual[T]` (lib/std pure
  algebra) + a `Forward` handler in the quantum-`Sim` style with all-tail clauses,
  capability-canonical install, `grad_fwd` as library. Runs interpreted AND native via the
  compile-away (m=[1,1], no driver). Seed pins are the critic's shapes: d/dx of x²+3x at
  2 → 10/7 both spellings both tiers; the cross-fn perform; a `while`-loop body in the
  region (x⁴ → 16/32 native); float duals interpreted (2.25/3.0).
- **T2 — reverse, backprop-first + fold-as-spec:** the closure-carrier (backpropagator)
  handler native via the compile-away, and the resume-then-fold handler as the executable
  spec on the interpreter; **the two pinned equal on shared workloads** — the grad = 7
  class plus a multi-variable case. Pure-fold discipline per F6; the caller-owned cell
  where state appears; ANF-positioned performs.
- **T3 — nesting = second order:** forward-over-forward and forward-over-backprop as
  nested capability-directed installs of the same effect (`with c1 = AD { with c2 = AD
  { … } }`) — the beyond-JAX claim made real. **Gated on artex-u6py** (nested-cap
  non-tail answer divergence — its only consumer rides here); its 1422-both-tiers pin
  lands with this slice.
- **T4 — the jet handler:** truncated-Taylor carrier under the SAME effect signature, nth
  order without n-deep nesting — the beyond-JAX flagship: where JAX needs a third rule
  table, Artex writes a third handler, zero new surface.
- **T5 — the economics workload:** a real workload (perceptron/least-squares class) with
  DAG sharing, timed on backprop vs fold-spec; **the puxf.3 decision point** — its
  narrowed tape/DAG-customer question is decided here on measurements, per decision 2.
- **T6 — tensor AD:** rides artex-tizg's value types (`Vec`/`Mat`, ADR-0129), gated on
  artex-vrdb (effects over the buffer floor) — the efficient story, explicitly after the
  scalar ladder.

## Acceptance

The brief §5's pin obligations as amended by §7, tier-twin discipline throughout (a dyn
twin per native pin; gradients that differ by tier are disqualifying). Per slice:

- **T0 (verified at its gate, owned by its own beads):** the v81g **200100 pin** (the
  post-inner-region perform routes to the OUTER handler, both tiers) and the sd0l
  **boxed-answer pin** (a non-tail `resume(list(..))` shape runs correct native — no
  SIGSEGV, no dishonest gate-accept).
- **T1:** the 10/7 forward pins both spellings both tiers; cross-fn, loop-hoist
  (`$loop$`), and float-dual pins; lin-in-forward **accepted** at m=[1,1] (the F5 row-1
  pin, in mult_tests); the **17n0 pin** (declared-row-on-main: interp silent 0 + native
  clang failure, pinned as-is until fixed); AX0029 pinned both directions (4-arg tail
  clause accepted; 4-arg driver-reachable clause refused with the positioned message);
  the census grep re-run at implementation HEAD (no existing source declares a
  `d_*`-shaped effect — zero verdict flips anywhere).
- **T2:** backprop == fold-spec == forward on shared workloads, pinned (grad = 7 class +
  multi-var); the tier-identity pin for pure-fold answers; lin-in-driver-reverse
  **rejected** with the teaching hint and graded-vars-[0,ω] under backprop capture (the
  F5 row-2/row-3 pins); the cvgn canary held at its current value.
- **T3:** a second-order value pinned under the capability mechanism, with the ambient
  mechanism's failure mode pinned as a diagnostic — **no silent wrong derivative
  anywhere; the perturbation-confusion claim is a pin, not a sentence**; the u6py
  **1422 pin** both tiers; the Q8 tier-identity pin extended to a nested case.
- **T4:** jet values against known Taylor coefficients, pinned both tiers where drivable;
  honest ADR-0085 degrade pinned where not.
- **T5:** the workload's numbers recorded on artex-puxf.3 with the go/no-go decision; no
  pin may regress.
- **T6:** per artex-tizg/vrdb's own acceptance when unblocked.

Standing freeze for any slice touching grade.ax/eval.ax/llvm.ax: the grade_demo verdict
string, the effectfloor/mult/quantum(+dyn) pins including the cvgn canary,
adr0125_tests, and the fixpoint gen2 == gen3 with the re-bless rule per slice; suite green
throughout.
