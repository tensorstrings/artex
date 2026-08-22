<!-- fable-5 · 2026-08-20 · context: epic artex-v9ch, slice T6 — ADR-0132's last slice,
     tensor AD over the ADR-0136 linalg pack; the DL beeline's L2 layer. Produced by the
     options brief docs/design/tensor-ad-options.md (probe-backed, /tmp/t6-probes p1-p9e)
     and one adversarial probe critic (/tmp/t6-critic c1-c14b; §10 fold): the three-way
     bit-identical training fit CONFIRMED and generalized (fit w AND b, multiple configs);
     BLAS-inside-adjoint-clauses CONFIRMED on driver-engaged evidence (the author's
     hollow p7-dir replaced by c2); F4 REFUTED as written (NEW-2: carrier values corrupt
     silently across the native↔embedded-demoted boundary); the 52fy fan-out law MEASURED
     (2^d exact at kernel cost, c12). Bug crop filed: artex-adyc (clause binders TyAny —
     payload dims ground to 0, the falsified-'unreachable' fallback), artex-yn4c (clause
     field reads = slot 0 natively, tier-divergent), artex-14bj (f32_ty_of AField gap —
     guard-bypassing scalar pointer-add SIGSEGV), artex-cjtb (the boundary corruption),
     artex-b7lu (exit nit); artex-oyr9 extended (the c9b ambient truncation door). The
     §11 forks walked with the owner 2026-08-20; the owner WIDENED three (F1 nat-fields-
     first, F4 full-marshalling-now, F5 build-the-tape). Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-20, X1–X7 all landed — X1 (aec486d) clause
  binders typed from @opt: declared payload types, four silent-wrong arms dead, clause
  bodies type-check for the first time; X2 (20c0a7a) field-read operands + the AX0029
  ambient door + the axis-carrier fix; X3 (84d595b) nat params in struct headers,
  check-only, the 0130 follow-on; X4 (fb347d6) typed tensor AD — the matmul adjoint is
  SEVEN LINES, three-way bit-identical, wrong shapes die at check, BLAS-in-clause
  pinned; X5 (4efef7c) the tape — 3^d→4d measured (0.89s→0.00s at d=12), scalar twin
  free, 52fy closed as built; X6 (bb18138) the boundary that wasn't — the stop-hatch
  fired, F4 re-grounded (no representation boundary exists; the fold-coercion hazard
  dies named; cjtb closed re-grounded); X7 (a075054) the linalg gradient by handler,
  the 3/5/5 pin, the coherent map. Fixpoint byte-for-byte at every gated slice.
  Closed: adyc, yn4c, 14bj, oyr9, b7lu, cjtb, 52fy. Follow-ons: kohc, ukcj, vti6;
  jgnj (P1) and j8g4 remain the epic's open lanes.
date: 2026-08-20
bead: artex-v9ch (epic carrier); artex-adyc/yn4c (X1); artex-14bj + artex-oyr9 (X2);
  artex-cjtb (X6); artex-52fy (X5, closes at X7)
---

# ADR-0137 — Tensor AD: the kernel-adjoint thesis over the linalg pack, typed from birth

## Context

T0–T5 (ADR-0132) proved handler-AD on scalars: one derivative construct, nesting =
higher order, the confusion pin, measured economics. ADR-0135 felled the buffer-floor
cliff and ADR-0136 built the tensor substrate (typed Mat, transpose/matmul/matvec/relu,
driver-native kernels, MathFail, methods, the BLAS seam). T6 lifts handler-AD to
tensors — and the probes say the thesis holds TODAY: the linalg training loop fits
three ways (hand gradient / handler forward / handler reverse) **bit-identically**,
fully native; matmul's entire reverse rule is ONE ~8-line adjoint clause
(dA = dC·Bᵀ, dB = Aᵀ·dC) spelled with the pack's own ops, where JAX needs custom_vjp;
and `matmul_blas` composes INSIDE adjoint clauses natively (clause bodies are not on
the driver's stay-rejected walk — the BLAS speedup and AD stack). The critic's crop
bounds the work: the clause-binder seam (TyAny binders — three silent-wrong arms), the
f32_ty_of AField gap, the AX0029 ambient door, and the embedding-boundary corruption.

## Decision (the seven signed forks, brief §11)

1. **Typed from birth (F1, owner-widened).** The 0130 nat-field gap closes first (X3):
   struct headers take nat params, so the AD carriers are `TDual[M,N]{p, t:
   Mat[f32,M,N]}`-class — check-time shape errors on the carriers, no Dyn-route
   silent-OOB, no reliance on discipline where the checker can rule.
2. **Kernel-granularity ops; the clause-binder seam fixed as the enabler (F2, X1).**
   One effect op per kernel (t_matmul/t_matvec/t_add/t_sub/t_scale/t_relu + fused
   t_sqloss), one adjoint clause each. X1 types clause binders from the op's DECLARED
   payload types — one motion kills artex-adyc (dims ground to 0), artex-yn4c (slot-0
   field reads, tier-divergent), and NEW-1 (operators on binders silently zero).
3. **Both modes, backprop-canonical (F3).** Forward duals + reverse closure-carrier
   pullbacks; pullbacks allocate fresh buffers (born-local — clauses stay
   driver-compatible). The T2 routing discipline covers operators until X1 lands;
   after X1, clause-inline spellings are typed and correct.
4. **The boundary gets FULL MARSHALLING (F4, owner-widened over refuse-loudly).**
   X6 builds value marshalling at the ADR-0085 embedding boundary (scoping: cjtb is
   the embedding-boundary problem, NOT jgnj's frame model). Data carriers marshal
   mechanically; closures are the hard corner — marshal-if-tractable with an ARMED
   STOP-HATCH falling back to a named refusal for the closure case only. Born-inside
   stays the documented discipline meanwhile.
5. **The tape ships (F5, owner-widened).** X5 builds the memoizing third reverse
   handler (all-tail, caller-owned cell keyed by stable node ids — the 52fy spec);
   odometer-pinned against the measured 2^d law (c12) → linear. artex-52fy closes as
   BUILT at X7. puxf.3 stays shelved (nothing here pulls for capture).
6. **The demo is the training loop, by handler (F6).** linalg.ax's hand gradient is
   replaced by handler-AD with a CONVERGING config; algebra → lib/std/ad.ax, handlers
   + teaching surface → compiler/examples/autodiff_tensor.ax; run-sweep pinned.
7. **Economics stated on measurement (F7).** The 1.65 ≈ 5/3-kernel-count table (×3
   reproduced), the 2^d fan-out law, and the BLAS-in-clauses composition (cited on
   driver-engaged c2) are the ADR's measured claims.

## The ladder (each slice gated; stop-per-slice dispatch)

- **X1** clause-binder typing from declared payload types (adyc + yn4c + NEW-1; three
  pins, one slice) — compiler.
- **X2** seam residue: the f32_ty_of AField arm (14bj), the AX0029 ambient-door fix
  (oyr9 — refuse or marshal the ambient-driven over-ceiling spelling), the b7lu exit
  nit — compiler, small.
- **X3** nat params in struct headers (the 0130 follow-on) — compiler.
- **X4** typed carriers + the kernel op set + Forward/Backprop handlers — lib.
- **X5** the tape-memoized reverse handler — lib.
- **X6** boundary marshalling (closure stop-hatch armed) — compiler.
- **X7** the demo swap + econ/BLAS pins + 52fy closes — lib/examples.

## Consequences

- The L2 thesis becomes shipped fact: custom-adjoint kernels are ordinary clauses;
  fan-out is structural (kernel count), not combinatorial (scalar 3^d); the tape
  handles the residual-tower regime; BLAS and AD compose.
- Nested/HVP tensor shapes ride the loud degrade until artex-jgnj (P1, its own slice);
  X6's marshalling makes that degrade HONEST for carriers either way.
- The clause-binder seam fix (X1) hardens the whole effect system, not just AD — every
  handler with typed payloads gains real binder types.
- NOT done here: jgnj (the native nesting wall); parametric grad(f) (artex-j8g4, the
  elaboration-rewrite follow-on); jets-over-tensors; in-place accumulation (lin
  ownership); vmap/devices (L3); rank-generic Tensor.

## Execution ledger

- X1 (clause-binder typing; adyc, yn4c, NEW-1): aec486d — the @opt: payload-type key
  family (types were parsed-and-discarded); FOUR consumer arms wired (ev_defs dim
  evidence, elab_defs fields, elab_arr_defs array ops — the fourth arm, found when the
  fit probe segfaulted: array operators in clauses were both-tier scalar pointer
  arithmetic — and check_defs: clause bodies TYPE-CHECK now, a new checking surface).
  adyc + yn4c CLOSED; NEW-1 resolves-or-refuses named. Handler census completely
  clean; selfhost fixpoint untouched by construction. Residue flagged: the emitter's
  str_to_int un-elaborated-AField arm (X2-adjacent); fields on untyped with-results
  stay the pre-existing refusal (X4 API context). ad_tests 31/31; re-blessed.
- X2 (seam residue; 14bj, oyr9, b7lu): 20c0a7a — %st: struct tracking + the f32_ty_of
  AField arm (field-read kernel args rewrite elementwise, p9b SIGSEGV→6); the SECOND
  family member FIXED not documented (multi-axis results ride mat_id/t3_id — the L3
  guard stops killing correct programs); the AX0029 ambient door closed named at
  emission (the 5ccu marker discipline; 5-arg all-tail stays green); b7lu resolved
  (exit already 1; structural double-print documented + pinned); the emitter AField
  comment updated. All three beads CLOSED. Residue: one-side-untracked operands stay
  the documented L2 gradual edge (no pre-rewrite refusal channel). Eight pins; fixpoint
  ×4, re-blessed.
- X3 (nat-fields in structs; the 0130 follow-on): 84d595b — nat instance args as
  TyEnum dim-term atoms in TyApp (no new variant/domain); declaration via 0130's own
  dgt_walk route; ctor inference freeze-guarded on the infer_args precedent; projection
  substitutes to REAL evidence (IR-pinned). Evidence decision: CHECK-ONLY v1 (zero
  layout change — literal instances + fn-nat threading cover X4; struct-only-inferable
  nats are the named boundary). Mid-slice TyAny-degrade experiment probed → opened a
  silent native segfault → REVERTED, posture pinned. One sanctioned pin flip (the 0130
  refusal → acceptance). Follow-ons recorded: enum headers, runtime evidence words,
  4fuz applied-carrier instances — all refuse named today. natdim 66/66, polydata
  15/15; fixpoint ×5, re-blessed.
- X4 (typed carriers + kernel ops + handlers): fb347d6 — the t-family (TDual/VDual
  forward, TRev/VRev/TLoss closure-carrier reverse); TDiff/TForward + RTDiff/TBackprop
  with X1's typed binders under load (every adjoint clause direct — no shims); THE
  HEADLINE AS CODE: matmul's VJP = 7 lines. Typed three-way bit-identical both tiers;
  adjoint hand-exact; wrong-shape dies POSITIONED at check; BLAS-in-adjoint-clause
  permanently pinned; zero live ax_eff (one-shot everywhere). One compiler rider: the
  X3 reader gap (literal nat args in param position gradualized via name_of ':3') —
  fixed, gated. Findings: lambda-param Dyn gap (adjoint-side dims need literal-typed
  wrappers — the named gap, j8g4-adjacent); isfix-on-buffer tier divergence (→ 4r2x's
  second face); float ==/< on Dyn = the ipua class confirmed under load. Example
  exit-pinned in the sweep (stable exact-valued checks — improves on the autodiff.ax
  precedent). ad_tests 38/38; fixpoint, re-blessed.
- X5 (the tape handler; 52fy): 4efef7c — TNode/FNode + the caller-owned dict cell
  (rid_cell lineage, first-arg threading); shape-agnostic, so the SCALAR TWIN FELL OUT
  FREE (T2's RNode rides the same cell fns). Economics pinned: 4d vs 3^d (48 vs
  531441 pulls at d=12; 0.89s → 0.00s); correctness memo==backprop==hand, tiers
  bit-identical; compile-away held (cvgn non-applicable by construction, stated).
  The float non-associativity boundary DOCUMENTED not papered (summation-order
  divergence at deep towers — equality pinned at dyadic-exact depths; the ADR-0131
  ε-lane's territory, noted). AX0029 exactly fits (cell+2). artex-52fy CLOSED as
  BUILT (early vs the X7 plan — the charter is fully discharged). Shape rule updated.
  ad_tests 41/41; selfhost untouched, seed byte-identical.
- X6 (boundary marshalling; cjtb): bb18138 — **the architecture stop-hatch FIRED as
  armed and re-grounded the decision**: there is NO native↔interp value boundary (the
  0085 embedding is whole-program-from-source; ax_eff_with_run declared-never-defined
  is the proof) — the full-marshalling decision is satisfied VACUOUSLY (per-class map:
  everything FREE; structs, closures, buffers all cross driver regions correctly both
  directions, pinned; NO born-inside mandate — the T2 build-outside discipline is safe
  as-is). The REAL c14/c11b bug: fold-clause post-resume arithmetic silently coercing
  carrier region-values (the signed wr0n Dyn spec). Fixed: field-read-on-non-struct +
  call-of-non-closure die named+poisoned+abort-unwound; the V1 unknown-fn posture
  identified as pinned and left untouched. DOCTRINE (supersedes decision 4's wording):
  carrier-valued regions keep non-tail folds value-preserving or clauses tail;
  violations die named. cjtb CLOSED re-grounded; follow-on artex-kohc (check-time
  fold answer-type gate, jgnj-adjacent). effectfloor 67/67, ad_tests 44/44; fixpoint,
  re-blessed.
- X7 (demo + econ pins; 52fy closes): a075054 — linalg.ax §3's gradient computed BY
  HANDLER (LFit/LForward, clauses = the JVP rules, X1 binders direct); trajectory
  identical by construction (w = 1.9999994476636252, exit pin unchanged 171, zero
  ax_eff, tiers bit-identical); the hand formula kept as the printed agreement line.
  The 5/3 kernel-count claim pinned (3/5/5 both tiers, mask-materialization
  accounting stated); ad.ax's header = the one coherent map; the teaching path
  cross-referenced. Close-out beads: artex-ukcj (lambda param types — the wrapper
  tax), artex-vti6 (the X3 fence bundle); artex-avyu noted (the ax-check-on-tests
  footgun, chased twice this campaign). ad_tests 46/46; selfhost untouched.

**Corrections (the X7 reality sweep):** decision 4's "born-inside stays the
discipline" is OBSOLETE — X6 measured born-outside safe for every carrier class; the
mandate moved to fold-clause spelling (artex-kohc). Decision 5's timing: 52fy closed
at X5, not X7. Decision 7's BLAS citation: the composition that holds is BLAS in
ALL-TAIL adjoint clauses (X4-pinned); under a DRIVER region it demotes loud (the
V5/L8 line) — "driver-engaged c2" described the clause's own non-tail shape, not the
region's. The NOT-done list gains: lambda parameter types (artex-ukcj — the visible
wrapper tax), the X3 v1 fences (artex-vti6). Consequences gain the X5 honesty note
(tape vs Backprop summation order — last-bit float divergence at rounding depths is
non-associativity, not keying; the ADR-0131 ε-lane's territory) and the now-pinned
"fan-out is structural" claim (3/5/5 + 4d-vs-3^d cite the pins).
