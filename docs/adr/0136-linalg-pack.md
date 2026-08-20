<!-- fable-5 · 2026-08-18 · context: epic artex-tizg phase 2 — the linalg pack, the DL
     beeline's L1 layer (vrdb/ADR-0135 complete). Produced by the options brief
     docs/design/linalg-pack-options.md (source-reading, written while the 5ccu
     gate-holder held the toolchain) and one adversarial probe critic (/tmp/tizg-critic
     at ebec4c4, §10 fold): all seven fork recommendations SURVIVED; two live bugs found
     and filed (artex-h3u2 — a-b/a÷b on typed arrays is check-clean tagged POINTER
     ARITHMETIC, SIGSEGV both tiers; artex-6c7t — rw_arr is region-blind, array surface
     syntax inside effect regions is silent-wrong, colliding with the MathFail plan);
     key critic facts: instance-on-Array works end-to-end today, instance S[Vec] is an
     accepted-but-dead trap, the route-f lift needs gate + one evidence arm, try-in-driver
     is NATIVE for ghost effects (vec.ax:46-48 stale), reserved heads carry no arity
     gate, flat symbolic reads are bounds-unchecked at BOTH tiers. The §11 forks were
     walked with the owner 2026-08-18; the owner WIDENED three (F1 both-sequenced, F4
     bounds-now, F7 nested-literals) and synthesized F5 as both-layered. Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-19, L1–L9 all landed — L1 (adeea4d) operators
  floor, h3u2 closed; L2 (16cd4a8) region-aware rewrite, 6c7t closed, the L1×V5
  driver-native composition; L3 (7bde54e) bounds guards, arrf_at intrinsic, sys_exit
  floor; L4 (409a76d) rank ladder + construction, T3 + nested literals + generators +
  the fold/id-carrier split; L5 (28fda53) methods on the alias, the IR-identity proof;
  L6 (2ed1f32) one MathFail, cast poison→perform, the driver-cast flip, y219
  half-closed; L7 (de3ad0b) instance operators, @opinst-gated; L8 (2bcae8d) the
  extern seam, sgemm bridge, ~40× measured; L9 (1e803f4) fill-out + the linalg demo,
  the fallthrough family's last members fixed. Fixpoint byte-for-byte at every gate.
  Close-out beads: artex-gfbh, artex-2oqv, artex-y3h8, artex-v6g3, artex-c44q,
  artex-0xgm, artex-4r2x.
date: 2026-08-18
bead: artex-tizg (epic carrier); artex-h3u2 (L1's bug); artex-6c7t (L2's bug)
---

# ADR-0136 — The linalg pack: Vec/Mat/T3 on the math floor, operators layered, the seam designed and built

## Context

Everything the epic waited for exists: dims as terms (ADR-0129), generic containers
(0130), the ε-law lane (0131), handler AD T0-T5 (0132), methods + bounds (0134), and
effect regions over the buffer floor (0135 — contract errors effect-spelled, buffer
code driver-native under birth-locality). The pack is the DL frame's L1: shape errors
at check time is the unfair advantage; torch-grade ergonomics (methods, operators,
literals) is the adoption surface; the kernel floor is the honest gap (L0) whose seam
this campaign now BUILDS (owner widening). Two live bugs the critic surfaced shape the
ladder's front: `a - b` on typed arrays segfaults both tiers (artex-h3u2) and array
surface syntax inside effect regions is silent-wrong (artex-6c7t) — the latter
colliding with the error-surface plan, forcing its sequence.

## Decision (the seven signed forks, brief §11)

1. **Kernels: BOTH, sequenced (F1).** Native-loop kernels are the pack's floor. The
   extern seam ships late in the campaign: an FP-capable callN bridge (the all-i64
   fn-pointer wall at llvm.ax:737/:752 falls) + opt-in dlopen-BLAS in std/mat.
   Extern calls demote under driver regions (the ADR-0135 stay-rejected line is
   unchanged; extern-under-replay is a later design). Subprocess rejected.
2. **Rank: the fixed ladder Vec/Mat/T3 with per-head arity gating (F2).**
   `Vec[f32,2,3]` becomes a named check error (the heads-as-accidental-aliases hole
   closed); `Array` stays the rank-generic spelling. Rank-generic Tensor deferred,
   not foreclosed (the dim-list encoding is already rank-generic; variadic nat
   binders are the missing machinery).
3. **Methods on the alias, this campaign (F3).** Route-f's empty-slot-7 gate
   (typeck.ax:2228) lifts WITH the evidence fix in ev_walk's APerform route-"f" arm
   (it bypasses the evmap append — a bare lift emits evidence-less calls);
   `x.vdot(y)`/`x.matmul(w)` work on the alias. `instance S[Vec]` (accepted, keyed
   dead as "Array") is refused named. Wrapper structs stay out — they forfeit dims.
4. **Broadcast out; the bounds hole closes NOW (F4, owner widening).** Same-shape
   elementwise + explicit reshape coercions only (disjunctive obligations exceed the
   Z3-free floor — lia drops "or" whole). Symbolic-index reads/writes over
   dim-carrying arrays gain RUNTIME GUARDS against the carried evidence; failure =
   ADR-0128-style loud positioned death on BOTH tiers. Language-level memory safety,
   distinct from library-level MathFail.
5. **Operators: BOTH, layered (F5, owner synthesis).** The builtin elementwise
   rewrite is the correctness floor for typed arrays — rw_bin learns sub/div,
   f32_call_ty learns arrf_sub/arrf_div (h3u2 dies), indexed-element typing fixed
   (the int-arm-first claim). Instance-route operators ship separately for USER
   carriers (the ADR-0134 follow-on). Disjoint dispatch domains: typed-array
   operands → the rewrite; nominal carriers → instance resolution.
6. **Errors: one shared MathFail, region-rewrite first (F6).** artex-6c7t (rw_arr
   gains ATry/AWith/ALam arms) lands BEFORE the migration — no window where the
   error surface pushes users into regions where array syntax dies. Then: shared
   `MathFail(code)` ghost effect, vec's four codes folded (named re-pins),
   cast-kernel loud+nan → performs, and the stale vec.ax:46-48 header (try-in-driver
   "still demotes" — false for ghost effects since 0135) fixed in the same pass.
7. **Construction: births + generators + nested literals (F7, owner widening).**
   t3_new birth, mat/t3 tabulate+fill, flat-list casts carrying axes, AND
   `[[..],[..]] as Mat[..]` nested-literal elaboration. Reductions stay named fns
   (the ε-lane's obligation surface).

## The ladder (each slice its own gate; stop-per-slice dispatch)

- **L1 operators floor** — h3u2 + element typing (compiler: parse/typeck).
- **L2 region-aware rewrite** — 6c7t: rw_arr through ATry/AWith/ALam (compiler).
- **L3 runtime bounds guards** — evidence-checked symbolic indexing, loud death,
  tier parity (compiler + interp).
- **L4 rank ladder + construction** — T3 head + arity gate + t3_new + coercion arms +
  nested literals + generators (compiler + lib).
- **L5 methods** — gate lift + evidence arm + S[Vec] named refusal (compiler).
- **L6 MathFail migration** — after L2 (lib + pins; vec header fixed).
- **L7 instance operators** — user carriers, layering rule pinned (compiler).
- **L8 the extern seam** — FP callN + dlopen-BLAS opt-in, demote-under-drivers
  documented (compiler + lib).
- **L9 pack fill-out + acceptance demo** — transpose/matvec/reductions,
  `x.matmul(w).relu()` + try/handle MathFail + a training-loop-shaped example.

## Consequences

- Wrong-shape dies at check; wrong-index dies loud at run; wrong-op (sub/div) stops
  segfaulting — the L1 layer's honesty claims become true statements.
- The MathFail surface and driver-native buffer code compose (0135's V3/V5 + L2/L6
  here); T6 tensor AD starts on a pack whose kernels are one-op-one-adjoint-shaped.
- The extern seam exists but is not the default: native loops remain the story under
  drivers and for the self-backend endgame (artex-afz0); BLAS is an opt-in
  performance door, not a dependency.
- NOT done here: rank-generic Tensor (variadic nats), broadcast obligations,
  in-place ops (lin ownership), device placement (L3 of the DL frame), cost grades
  (6p8), extern-under-replay.

## Execution ledger

- L1 (operators floor; artex-h3u2): adeea4d — rw_bin all five kinds via arrf_ew_kernel;
  arrf_sub/div/mod prelude kernels; f32_call_ty/tc_call coverage (the nested-result
  trap closed); AMod ELEMENTWISE tier-exact (arrf_fmod spells rt/eval's shared
  formula — no refusal needed); NEW-4 folded (tc_index_elem: f32-element indexing
  types TyF64, zero cascade in census + full suite). SIGSEGV 139 → 10 both tiers;
  wrong-N still positioned; the L2 tripwire pin records region-blind behavior
  unchanged. h3u2 CLOSED; residual List-array class filed (artex-gfbh). natdim
  27/27; fixpoint, re-blessed.
- L2 (region-aware rewrite; artex-6c7t): 16cd4a8 — five census-found arms (ATry/AWith/
  AWithCap/ALam/APerform) + the rw_unset shadow discipline; kernels restructured
  z-recursion → born-local for-loops so driver regions stay NATIVE (the L1×V5
  composition headline: q3 zero-ax_eff pin); elaborate_arrays first on all engines.
  Tripwire flipped (sanctioned). 6c7t CLOSED; residuals: artex-2oqv (rw_arms pattern-
  binder shadowing, pre-existing), and the vcast/coercion prelude still stores through
  params — `as Vec` INSIDE a driven region demotes; L4 (construction) absorbs the
  born-local restructure for the cast kernels. natdim 32/32; fixpoint, re-blessed.
- L3 (runtime bounds guards): 7bde54e — the one seam (rw_call's index rewrite) splits
  literal-discharged (raw, guard-free, IR-pinned) vs symbolic/multi-axis (the new
  arrf_at INTRINSIC: inline compare+branch, die at IR level only — drivability held,
  guarded reads in driver regions NATIVE). sys_exit floor added (native hard-exit;
  rt.ll changed → BOTH seeds re-blessed); interp mirrors the message + @rtdeath.
  Silent 0.0 → exit 1 named both tiers; negative dies; ~1% guard cost. Deviations:
  deaths are position-free (the 0128 family precedent — no runtime source map);
  post-death semantics differ by design (native hard-exit vs interp poison-continue,
  both exit 1, pinned). natdim 36/36; fixpoint.
- L4 (rank ladder + construction): 409a76d — per-head arity gates (census clean); T3
  end-to-end + minimal lib/std/t3.ax (guarded t3_at, evidence-threaded t3_show);
  nested literals (flatten + rectangularity/shape-lie named refusals + all-literal
  fold); six generators born-local; the vcast prelude born-local with the FOLD/ID-
  CARRIER split (matched as_vec folds; Mat/T3 emit pure mat_id/t3_id — the evidence
  pass's axes contract kept) — folded casts + tabulates in driver regions NATIVE.
  DEVIATION LEDGER: id-carriers extend the "fold" wording (evidence-contract-forced);
  symbolic/unfoldable casts in drivers still demote (poison-PRINT × the V5 IO line) —
  the L6 handshake, closed naturally when poison→perform; rw_idx_free tightened L3's
  guard-free predicate in passing (the single-char-dims accident, pre-unsound under
  the fold); wrong-count casts keep the loud+nan family posture until L6 (divergence
  would be worse). Side-findings beaded: artex-y3h8 (grammar corpus lag, 8 files),
  artex-v6g3 (missing-file error misleads). natdim 42/42, std_t3 4/4, fmt 213,
  corpus 206/214 (dirt pre-existing); fixpoint, seed re-blessed. Survived two
  interruptions with the partial tree verified rather than trusted.
- L5 (methods on the alias): 28fda53 — mres_gen_ok lifts route-f for dim-generic fns
  (the ev_defs-before-ev_extend ordering VERIFIED, not assumed); ev_walk's route-f arm
  learns the evmap append; the IR-IDENTITY pin (method emit == plain emit, zero-line
  diff) through Vec/Mat/T3 arities; x.vscale(2.0).vsum() chained; methods in driver
  regions native; instance S[Vec|Mat|T3] refused named → S[Array] (untouched, control
  pinned). Pure type-generic fns stay refused (the M3 lane, out of charter). natdim
  47/47, std_vec 11/11, std_mat 4/4; fixpoint, re-blessed.
- L6 (MathFail migration): 2ed1f32 — VecFail → the shared MathFail (10-code table,
  vec.ax canonical; conditional prelude injection resolves dual-declaration — all four
  matrix cells pinned); cast poison → performs (vcast_nan deleted; vcast_lit keeps
  check-discharged literal casts effect-free); THE FLIP: witnessed casts in multi-shot
  drivers NATIVE (the L4 (e) residual closed). DEVIATION LEDGER: eval.ax gained the
  unhandled-ambient-mult-0 loud death (acceptance-forced — the silent 0 became an
  address-0 segfault post-0135-V1; NARROWED to ghost ops after the first suite run
  tripped ad_tests' 17n0 quarantine pin — resumable escapes stay quarantined, artex-y219
  updated); nat_dims.ax recast try-wrapped (the one census consumer, sweep pin
  unchanged); vec.ax header rewritten to post-0135 truth (critic NEW-3). natdim 51/51,
  std_vec 12/12; fixpoint, re-blessed (twice — post-narrow re-gated).
- L7 (instance operators): de3ad0b — operator-named instance ops (add/sub/mul/div) on
  the 0134 seams, nothing new built: ev_walk arithmetic arms rewrite same-nominal-
  carrier operands to the $im$ fn, instance-route-only; one resolver both tiers; the
  @opinst activation gate keeps operator-free units byte-identical (fixpoint anchor).
  Five-class collision census airtight (array-path IR pin: zero instance artifacts).
  Operators driver-native + method-chaining. v1 lines: no % surface, no mixed
  carrier/scalar (did not fall out free), ambiguity → the existing named refusal.
  methods_tests 14/14; fixpoint, re-blessed.
- L8 (the extern seam): 2bcae8d — Route A: the sgemm-shaped bridge (call_sgemm, one
  exact FP indirect-call signature; row-major as immediates; explicit narrowings;
  the general FP callN family = the recorded follow-on with this template).
  matmul_blas opt-in in std/mat (AX_BLAS_LIB override; dlopen failure = named loud
  death). sgemm == native EXACT (2x2/4x4/64x64); ~40x measured (0.957s→0.023s,
  50×64×64, multithreaded openblas). Tier lines pinned untouched: extern demotes
  under drivers (V5), interp posture = named unknown-fn honesty. Suite BLAS-absence-
  safe (skip guard). sys_exit became surface-resolvable (std/mat's death needs it —
  documented). std_mat 5/5, natdim 53/53; fixpoint, re-blessed.
- L9 (fill-out + acceptance demo): 1e803f4 — transpose (dim swap in the TYPE)/matvec/
  relu, generator-shaped born-local driver-native; the demo examples/linalg.ax (sweep
  exit 171): the x.matmul(w).relu() chain (IR == plain spelling, 0-line diff), native
  try/handle MathFail, relu∘transpose in a multi-shot driver NATIVE, the hand-gradient
  training loop (loss 56 → 1e-7, w → 1.9999994), tier output byte-IDENTICAL. TWO
  forced compiler fixes — the '_ => e' fallthrough family's last members: nat_fix
  lambda/region/perform arms (nats-in-closures were garbage ctors) and per-axis
  return re-grounding (multi-axis symbolic returns untracked → indexing a matvec
  result segfaulted). BLAS left to the skip-guarded tests (the null-test idiom is
  tier-divergent — beaded). Close-out beads: artex-c44q (the family audit),
  artex-0xgm (method-chain-result indexing), artex-4r2x (null-test divergence).
  natdim 55/55, std_mat 8/8, examples 26, fmt 214; fixpoint, re-blessed.

**Consequences corrections (the L9 reality sweep):** the sub/div honesty claim extends
to `%` (L1) and to the two L9-fixed segfault classes; MathFail×driver composition is
STRONGER than written — runtime-witnessed casts are driver-native too (the L6 flip);
the extern seam consequence adds: sys_exit surface-resolvable, BLAS equality EXACT,
~40× measured at 64×64. The NOT-done list stands, plus the three close-out beads.
