<!-- fable-5 · 2026-08-18 · context: epic artex-tizg PHASE 2 (the linalg pack — Vec/Mat/Tensor
     + ops on the math floor; L1 of the DL-framework strategy, 2026-08-17 handoff). Produced
     at HEAD 555934e (tree clean). UNLIKE the vrdb brief, NO PROBES WERE RUN — the toolchain
     is HELD by the 5ccu gate-holder; every claim here is a SOURCE-READING claim anchored
     file:line at this HEAD, marked [source] where load-bearing, and collected in §9 for the
     probe critic that fires next. vs-bead flags: the epic dossier's "prereq-ish ergonomics"
     is LANDED (ADR-0134 M2/M3); artex-q54's MLIR pipeline is DELETED (bead's own 2026-08-07
     premise correction); artex-6p8 is pending re-scope — cost grades are OUT of this brief. -->

# The linalg pack — the options brief (epic `artex-tizg`, phase 2)

*A pre-ADR decision brief. Sibling of `effect-buffer-floor-options.md` and
`methods-dispatch-options.md`; input to the probe critic and then the owner's 1-by-1 fork
walkthrough. The charter: grow ADR-0129's landed Vec/Mat seed (`lib/std/vec.ax`,
`lib/std/mat.ax`) into the std/tensor layer — pure data + shape algebra — without
foreclosing L3 device placement, L5 lin/ε, or T6 tensor AD.*

**Motivation, one sentence.** Everything the epic waited for exists (dims/0129, generics/
0130, methods+bounds/0134, native effect errors over buffers/0135); the one genuinely open
strategic call is the kernel floor (F1) — everything else is scoping the honest v1.

---

## 0. On the table, already made, deferred

**On the table:** F1 kernel floor (BLAS/extern vs native loops — the strategy's named big
decision); F2 rank story; F3 wrapper vs raw + methods; F4 broadcast/reshape scope; F5
operators; F6 error surface; F7 construction.

**Already made, and this brief conforms to it:**
- Dims are TERMS riding `TyArray`'s canonical dim section; evidence = appended i64 params;
  wrong-K = positioned check error; the check gate stays Z3-free/linear (ADR-0129).
- v1 buffers are FRESH-ALLOCATING, never mutating inputs — that discipline IS the
  fresh-store condition that keeps std/vec driver-native (ADR-0135 decision 3;
  llvm.ax:2105-2126). In-place waits for lin ownership. Non-negotiable for the pack.
- Contract violations are `performs`-spelled effects, ghost mult-0, native via V3/V4
  (vec.ax:70-78); IEEE-nan stays where IEEE puts it.
- No broadcast is the shipped stance (vec.ax:7-8) — F4 decides whether v1 moves it.
- Methods rewrite to `$`-keyed fns at typeck; operator overloading via instances is the
  ADR-0134 named follow-on, "small now".

**Deferred, explicitly (the "tizg does NOT do" list):** in-place ops (lin-ownership /
capability-object rung); device placement (`with GPU {}` — L3); cost grades (artex-6p8
re-scope); tensor AD (T6 rides after, ADR-0132:188); SVD/eigen/solve (artex-yiu.7/yiu.8 —
need the F1 seam first); GPU codegen (artex-q54, re-premised to the .ax floor); the
pub-effect resolver (the handoff's named un-beaded L3 prerequisite — file it, don't build
it here).

---

## F1 — the kernel floor: native loops vs a BLAS seam

What exists today, source-read:
- **The subprocess posture** (smt.ax:85-97): serialize to /tmp, `system("z3 ...")`, parse
  the output; graceful when the tool is absent. Its cadence is once per VC at REPORT tier.
  A matmul inner loop runs at per-op cadence — process spawn + file round-trip per call is
  3-6 orders of magnitude over the kernel itself. Subprocess-BLAS is absurd; rejected
  without a probe.
- **dlopen/dlsym are real native intrinsics** (llvm.ax:696-711; Str wrappers
  rt.ax:915-923 — the ADR-0100 JIT floor), but the only indirect-call primitives are
  `call3`/`call6`, whose fn-pointer types are **all-i64** — `i64 (i64, i64, i64)*` and the
  six-arg sibling (llvm.ax:737, 752-754) [source]. `cblas_sgemm` takes 14 args including
  two floats in FP registers: unreachable via today's indirect-call machinery — a
  dlopen-BLAS route needs a new float-aware callN intrinsic (new native-floor code; must
  name its port path per the ADR-0068 endgame rule).
- **The libm extern bridge is the real precedent** (llvm.ax:3356-3401 `ll_libm1/2`: one
  `@ax_<name>` shim calling the extern double symbol; linked by the clang drive with `-lm`,
  llvm.ax:4989). A `ll_blas` sibling — declare `@cblas_sgemm`, marshal raw buffer pointers
  (mem buffers ARE raw pointers) + i64→i32 + boxed-f64→float — is the same shape plus a
  `-lopenblas` link question (hard dep on every `ax build` product, or conditional link).
- **The driver-region consequence, all routes**: `call3/call6/sys_*` are STAY-REJECTED
  under drivers (llvm.ax:2118-2120), and any non-user call outside `ms_builtin_pure`
  (llvm.ax:2103) demotes — an extern kernel that writes through a passed pointer is
  invisible to the fresh-store walk and can never be birth-licensed as-is. So a BLAS call
  inside a driven region (the AD replay shape) demotes its unit under EVERY option; only
  T6's kernel-granularity adjoint design (matmul = one op with a custom clause) can keep
  kernels outside replay extents.
- **The native-loop cost is honest and known**: one boxed f64 per element load
  (vec.ax:50-57), naive triple recursion for matmul (mat.ax:36-52). Slow, correct,
  dims-checked, driver-native.

Options: **(a)** native loops now, seam later as L0's own campaign; **(b)** dlopen-BLAS now
(runtime-graceful absence like z3, but blocked on the callN-float wall); **(b')**
libm-style link-time extern now; **(c)** subprocess (rejected above).

**Recommendation: (a), with the seam DESIGNED not built.** The pack's value is L1 shape
checking, not kernel speed — the strategy calls L0 "the gap, orchestrate borrowed ones".
Ship native loops; file the seam bead now with the (b') shape (libm-precedent extern
bridge + conditional link), scoped so T6/L0 triggers it; the afz0/MLIR endgame closes L0
structurally. Nothing in the pack's API may bake the kernel choice — ops stay named fns
whose bodies are swappable (true today).

## F2 — the rank story: fixed ladder vs rank-generic Tensor

- The ENCODING is already rank-generic: `TyArray(elem, dims)` carries a colon-joined dim
  list (typeck.ax:62, 201; "the dims reader handles any axis count", parse.ax:3351-3354),
  and `dims_compat` requires equal axis counts then compares axis-wise (typeck.ax:260-267).
- The SURFACE is fixed-rank by construction: `Vec`/`Mat` are hardcoded alias heads
  (parse.ax:3350, tn_reserved :3363); the coercion has one hand-written arm per shape
  (`as Vec` one dim parse.ax:493-511, `as Mat` two dims :514-530); nat params are a fixed
  slot-7 name list — there is no variadic dim binder, and evidence arity is baked
  per-signature (ADR-0129 N3). A rank-generic `Tensor[T, Dims...]` needs: a variadic
  binder form, rank-polymorphic inference, variable evidence arity at call sites, and
  rank-generic obligation collection — none of which exists [source: absence, slot-7
  handling typeck.ax:406-410 + infer_args' fixed @dim:K keys per ADR-0129 N2].

**Recommendation: the fixed ladder IS the honest v1** — `Vec`/`Mat` + `T3` (and `T4` only
if the arms are as mechanical as they look: one head name, one coercion arm, one birth
primitive `t3_new(a,b,c) = vec_new(a*b*c)` on the mat_new precedent, parse.ax:2759). Every
rank-generic want (a `Dims...` binder) is additive over the same encoding later — record
that non-foreclosure in the ADR. Most DL code is rank ≤ 4.

## F3 — wrapper vs raw: does `x.matmul(w)` work on the alias?

Vec IS the raw typed buffer (the wrapper dissolved, vec.ax:19-23). The M2 method engine
resolves `x.f(args)` via `mres` (typeck.ax:2222-2231): instance ops by carrier key, then
subject-first fns, then builtins. Source-read findings:
- **The fn route excludes every N-typed kernel**: route "f" requires the callee to have an
  EMPTY slot-7 (`len(get(fdef, 7)) == 0`, typeck.ax:2228) — `vdot[N]`/`matmul[M,K,N]` are
  generic, so `x.vdot(y)` cannot resolve today [source — critic target: confirm the
  refusal shape, and whether simply lifting the gate lets tc_call's existing inference
  (invoked at :2293 for route f) carry dims + evidence through the rewrite].
- **The instance route is dims-blind on arrays**: `carrier_key(TyArray) = "Array"`
  (typeck.ax:1341) — one instance would serve every shape; and whether
  `instance S[Array]`/`instance S[Vec]` is even declarable+typable (the carrier must
  ty_of_name to something the @sops substitution can use) is untested [source — critic
  target].
- **Nominal struct wrappers forfeit the dims machinery**: TyApp args are types (ADR-0130);
  structs have no nat params; a `struct Vec3 { buf }` loses the dim term, the evidence,
  and the check-time matmul — the epic's headline. Rejected as v1.

**Recommendation: fn-first pack v1 (subject-first, pipe-friendly — the shipped ADR-0117/
0118 shape), plus ONE method slice**: lift the slot-7 gate on route "f" so generic
kernels resolve as methods (`x.matmul(w)` = `matmul(x, w)` with dims inferred exactly as
the plain call — same tc_call, same evidence). If the probe shows the lift is not small,
methods ride a named follow-on and the pack does not block: `x -> matmul(_, w) -> relu(_)`
already pipes.

## F4 — broadcast/reshape: checked obligations, honestly scoped

- Reshape is LANDED: all-literal count-folds discharge at check; symbolic reshapes compare
  runtime evidence (ADR-0129 N4/N5; the doctrine wall keeps `m*n = p*q` out of the Z3-free
  gate because var·var is nonlinear).
- Numpy broadcast per axis is `a == b ∨ a == 1 ∨ b == 1` — a DISJUNCTION, and the Z3-free
  floor's `discharge_lia` treats "or" as unsupported/weakest (lia.ax:138) [source]. So
  implicit broadcast cannot be a check-time obligation on today's floor; it would be
  runtime evidence checks on every elementwise op — the numpy-parity trap, paid on the
  hot path.

**Recommendation: v1 = same-shape elementwise + explicit reshape + named scalar ops**
(`vscale`, not `v * 2.0`-broadcast) — exactly the shipped stance. Broadcast, when it
comes, is an EXPLICIT coercion (`broadcast_to[..]` — the as-cast/count-fold precedent, a
runtime evidence check where symbolic, per-axis fold where literal), never implicit
operator behavior; the ct6w where-clause channel is the eventual home if disjunctive
discharge ever lands. Nothing forecloses.

## F5 — operators: `a + b` on Vec

Source-read surprise: **elementwise `+` and `*` on same-shape f32 arrays ALREADY work** —
the type-directed rewrite (parse.ax:2490-2527) rewires `AAdd`/`AMul` over Array-typed
operands to arrf kernels (rw_bin, parse.ax:2611, fired at :2673-2674), and the checker
types same-shape `Array op Array` as the array (tc_arith/arith_array,
typeck.ax:420-460). But:
- **The `-`/`/`/`%` hole [source — critic MUST probe]**: `tc_arith` routes ALL five
  operators through `arith_array` (typeck.ax:426-431 — the comment says "a same-shape
  Array op Array (host elementwise)"), yet `rw_bin` fires only for AAdd/AMul. `a - b` on
  two Vec params appears to CHECK clean and then lower with NO elementwise rewrite —
  suspected silent-wrong (scalar arith over two tagged pointers) on the native tier.
  Expected probe outcome: garbage value or crash; if confirmed, it is a live bug the pack
  fixes; if some downstream gate refuses it, the fix is still the same extension.
- Instance-based overloading (ADR-0134's follow-on) is for NOMINAL carriers (Complex);
  Vec's operator story doesn't need it — the array rewrite is older, type-directed, and
  already shape-checked.

**Recommendation: in-pack — extend the existing rewrite to `ASub`/`ADiv`** (arrf_sub/
arrf_div, kinds 2/3 — mechanical next to :2673), closing the suspected hole and giving
`w - lr * g` for free. Matmul stays a named fn/method — no `@` operator in v1. The
instance-based `+` census (the 0134 follow-on) stays sequenced separately; when it lands
the two must be made to agree (the array rewrite wins on Array operands — record it).

## F6 — the error surface: one MathFail vs per-module effects

- vec.ax:70-78: `effect VecFail { ghost vec_fail(code: i64) }`, codes 1-4. mat.ax declares
  nothing (its surface is all check-time so far). The cast kernels still POISON loud+nan
  on witness failure (vcast_chk/vcast_list, parse.ax:2759) — ADR-0129 explicitly recorded
  the `performs CastFail` upgrade as "the post-cliff target", and the cliff fell (ADR-0135
  V3/V4). That upgrade is due IN THIS PACK.
- The shared-module route works: effects resolve over the ASSEMBLED unit, not the pub
  layer (the V4/artex-0vlh finding, ADR-0135 ledger) — a `MathFail` in one std module is
  handleable from any importer.
- Trade: per-module effects (VecFail + MatFail + CastFail...) mean multi-arm handles over
  mixed code and N code tables; one shared effect means one handle arm, one registry, but
  a named pin migration for std_vec_tests/effectfloor pins.

**Recommendation: ONE shared `MathFail(code)`** (ghost, mult-0) in a small shared module;
a single documented code table with per-module ranges (1x vec, 2x mat/tensor, 3x cast);
vec's four codes fold in as a sanctioned, named re-pin (the owner's no-deferral posture;
keeping VecFail forever as a compat alias is the kind of fork ADR-0067's history warns
about). The synthesized cast kernels migrate from loud+nan to `performs` on the same
codes — cashing the recorded ADR-0129 target.

## F7 — construction at rank 3+

The uniform story already generalizes: birth primitive per rank
(`mat_new(m,n) = vec_new(m*n)`, parse.ax:2759 — `t3_new(a,b,c)` is the same one-liner);
flat list + as-cast as the witnessed literal path (count-fold = product of axes,
parse.ax:2518-2527); `vints` remains wrapper-world only (vof deprecated, vec.ax:114-117).
Nested literals at rank 3+ would need a new parse surface — not v1. The gap worth filling:
**generator constructors** (`vtab[N](f)`, `mat_tab[M,N](f)` — tabulate-by-index into a
fresh birth), the idiom DL init code actually uses; fill/zeros/ones ride the same shape.
Reductions stay NAMED fns (`vsum`, future `msum_rows`) so the ADR-0131 ε-lane can attach
associativity bounds later — an operator-spelled reduction has nowhere to hang the bound.

---

## 8. Proposed shape (the beeline, for the walkthrough)

Slice ladder, each gated (rebuild-native + ax-test + re-bless where selfhost is touched):

1. **P1 — the operator hole + elementwise completion**: probe/fix the ASub/ADiv array
   hole; arrf_sub/arrf_div; pins for all four operators on Vec/Mat shapes.
2. **P2 — MathFail**: the shared effect module, code table, vec fold-in (named re-pins),
   cast-kernel loud+nan → performs (the ADR-0129 recorded target cashed).
3. **P3 — the T3 rung**: alias head + coercion arm + t3_new + tabulate/fill constructors
   at all ranks; mat gains mat_tab/mat_fill; flat-read contract documented per rank.
4. **P4 — mat/tensor ops on the math floor**: transpose, mat-vec (`mvmul[M,N]`), row/col
   reductions, relu/map on Mat — all fresh-allocating, all N-typed, f64 accumulation.
5. **P5 — methods**: lift the route-f slot-7 gate (if the probe is green) —
   `x.matmul(w).relu()` the acceptance demo; else file the follow-on and close with the
   pipe spelling.
6. **File, don't build**: the L0 seam bead (F1 rec), the pub-effect resolver bead (L3
   prereq), the broadcast-as-coercion note on the epic.

## 9. What the probe critic should fire at ([source] claims, probe shapes, expectations)

1. **The ASub/ADiv array hole (F5)** — compile+run `fn f(a: Vec[f32,2], b: Vec[f32,2]) ->
   Vec[f32,2] { a - b }` native. Claim: checks clean (typeck.ax:426-431 → arith_array
   :456), no rewrite fires (parse.ax:2673-2674 lacks ASub/ADiv). Expected: silent-wrong
   value or crash; UNCERTAIN whether some later gate refuses. Highest-value probe in the
   brief — a live-bug candidate.
2. **The route-f slot-7 gate (F3)** — `let x: Vec[f32,2] = ...; x.vdot(y)`. Claim:
   refuses today (typeck.ax:2228 `len(get(fdef,7)) == 0`). Then the counterfactual: does
   relaxing the gate let tc_call (:2293) infer dims and the ev pass append evidence on the
   rewritten receiver-first call, or does the rewrite seam order break evidence?
3. **`instance S[Array]` declarability (F3)** — declare a structure + instance over a
   Vec/Array carrier, call it as a method. Claim: carrier_key yields "Array"
   (typeck.ax:1341) but the carrier spelling/@sops substitution path is untested; expected
   to fail somewhere between parse and sops_ty — find where.
4. **call3/call6 float-ABI wall (F1)** — read-only confirm: no callN variant with FP
   params exists anywhere in llvm.ax (the fn-ptr types at :737/:752 are the only indirect
   calls). Expected: confirmed by grep; no probe needed beyond the source sweep.
5. **lia "or" weakness (F4)** — feed a disjunctive VC (`N == M ∨ N == 1` shape) through
   discharge_lia. Claim: returns UNKNOWN/unsupported (lia.ax:138 pushes the weakest).
   Confirms broadcast can't be a check-gate obligation on the Z3-free floor.
6. **Shared-effect handleability (F6)** — a two-module unit: MathFail declared in module
   A, performed in B, handled in an importer of both. Claim: resolves over the assembled
   unit (the V4/0vlh finding). Expected green; if red, F6's recommendation flips to
   per-module effects.
7. **T3 mechanicalness (F2)** — count the actual arms a third rank needs (type_name_at
   head, tn_reserved, coercion arm, birth prelude, typeck arms :602-611/:1859, dim_gate).
   Claim: no rank-specific logic outside those enumerated sites; a hidden rank-2
   assumption anywhere (e.g. dims_split consumers) breaks the "nearly free" claim.
8. **mat_at's index obligation (F4/F6 boundary)** — how does `a[i * N + j]` with
   unconstrained i64 i,j pass tc_index_bound's VC channel today (mat.ax:14-16 has no
   where clauses)? Claim untested by this brief; if it's permissive-symbolic, the pack
   should know (and say) that flat-read bounds are NOT yet check-enforced for symbolic
   dims — an honesty line for the ADR.

## 10. CRITIQUE FOLD (probe critic, 2026-08-18 at ebec4c4 — probes /tmp/tizg-critic/)

All eight §9 targets fired; all anchors exact (llvm.ax drift +29..+72 lines from the
5ccu commit, substance unchanged). Every fork's recommendation SURVIVES; corrections
and new constraints below supersede the fork sections where they conflict.

**Two live bugs confirmed, filed:**
- **ASub/ADiv on arrays (§9.1 → bead artex-h3u2)**: `a - b` / `a / b` on
  `Vec[f32,N]` check clean (typeck.ax:426-460 types the array) but no rewrite fires
  (parse.ax:2673-2674 dispatches only AAdd/AMul) — the emitters do TAGGED POINTER
  ARITHMETIC on the two buffer handles; first read through the "result" is SIGSEGV on
  BOTH tiers. No gate anywhere. Fix scope: rw_bin kinds for sub/div PLUS f32_call_ty
  (parse.ax:2550) learning arrf_sub/arrf_div, else nested results regress.
- **NEW-2, the region-blind rewrite (→ bead artex-6c7t)**: `rw_arr` has no
  ATry/AWith/ALam arms (parse.ax:2691-2708 `_ => e`) — typed-buffer surface ops
  (indexing, elementwise) inside ANY effect region body lower generically: native
  SIGSEGV, interp silently wrong value. Calls (`vdot(a,b)`) inside regions are fine.
  COLLISION: F6's MathFail pushes users to write try-regions around math code — exactly
  where surface syntax dies. P1/P2 must extend the rewrite into region/lambda bodies or
  refuse array surface ops there; MathFail without it plants a trap.

**Fork corrections:**
- **F3**: the route-f lift is gate (typeck.ax:2228) + ONE-ARM evidence fix — ev_walk's
  APerform route-"f" arm (:2634-2637) bypasses the evmap append, so a bare gate-lift
  emits evidence-less calls against ev_extended defines. Still P5-small. UNDERSOLD
  bonus: `instance S[Array]` works END-TO-END today (dims-blind; buffer-reading bodies
  fine). TRAP: `instance S[Vec]` is accepted-but-silently-dead (carrier_key = "Array",
  typeck.ax:1341) — the pack should refuse it named.
- **F4**: the honesty line is STRONGER than written — flat reads with symbolic indices
  are bounds-unchecked at check time AND run time (`at_sym(m,5,5)` on a 2×2 silently
  reads heap and returns 0.0). The ADR must state the memory-safety posture, not just
  incompleteness. Disjunction-drop confirmed (lia.ax:138) — broadcast stays out.
- **F5**: NEW-4 — `a[0] * b[0]` types Int (int-arm-first claims gradual elements);
  users must spell fmul/fadd. Fold into P1's operator scope.
- **F6**: NEW-3 — the 5ccu refusal fires correct-and-wanted on undriven MathFail in
  driver regions, AND the try-wrapped spelling stays FULLY NATIVE inside both one-shot
  and true multi-shot driver regions (probed: zero live ax_eff, correct values). So
  vec.ax:46-48's "try nested inside a driver body still demotes" is STALE for
  ghost/abort effects — fix the header in the migration. Cost to state: MathFail ops
  are mandatorily try-wrapped inside driver regions even on provably-safe sites.
- **F2/F7**: NEW-1 — reserved heads carry NO axis-count enforcement (`Vec[f32,2,3]`
  checks clean; Vec/Mat/Array are pure aliases over one dims list). The T3 ADR must
  gate per-head arity or bless heads-as-aliases explicitly. T3 otherwise mechanical
  (all dims_split consumers rank-generic, probed); t3_new birth is the real gap.
- **F1**: reinforced — no FP-capable indirect call exists (llvm.ax:737/:752 are the
  only fn-ptr types); ll_libm1/2 + `-lm` is the honest extern precedent; nothing
  probed argues for building BLAS now.

## 11. DECIDED (owner walkthrough, 2026-08-18 — all seven forks signed)

- **F1 = BOTH, sequenced** (owner widened the recommendation): native-loop kernels are
  the pack's floor now, AND the campaign builds the extern seam — an FP-capable callN
  bridge (the llvm.ax:737/:752 all-i64 wall falls) + opt-in dlopen-BLAS in std/mat —
  as its own late slice, documented as demoting under driver regions (the V5
  stay-rejected line is unchanged; extern-under-replay is a later design).
- **F2 = fixed ladder Vec/Mat/T3 WITH per-head arity gating** — `Vec[f32,2,3]` becomes
  a named check error (NEW-1's accident closed); `Array` stays the rank-generic
  spelling. Rank-generic Tensor deferred, not foreclosed.
- **F3 = fn-first + the method slice IN this campaign**: route-f gate lift
  (typeck.ax:2228) + the one-arm evidence fix (ev_walk APerform route-"f") so
  `x.vdot(y)`/`x.matmul(w)` work on the alias; `instance S[Vec]` refused named
  (the accepted-but-dead trap closed). Wrapper structs stay out (they forfeit dims).
- **F4 = broadcast out, AND the bounds hole closes NOW** (owner widened): symbolic-index
  reads/writes over dim-carrying arrays get runtime guards against the carried
  evidence; failure = ADR-0128-style loud positioned death, both tiers (language-level
  memory safety — distinct from library-level MathFail). Explicit reshape coercions
  only; disjunctive broadcast obligations stay off the Z3-free floor.
- **F5 = BOTH, layered** (owner asked "both?"; the synthesis): the builtin elementwise
  rewrite is the correctness floor for typed arrays — rw_bin learns sub/div,
  f32_call_ty learns arrf_sub/arrf_div (h3u2 dies), NEW-4's element typing folded —
  and instance-route operators ship as their own slice for USER carriers (the
  ADR-0134 follow-on). Disjoint dispatch domains: typed-array operands → the rewrite;
  nominal carriers → instance resolution. No overlap, no conflict.
- **F6 = one shared MathFail, 6c7t FIRST**: extend rw_arr through region/lambda bodies
  (artex-6c7t) before the migration ships — no trap window. Then: shared
  MathFail(code) effect, vec's four codes folded (named re-pins), cast-kernel
  loud+nan → performs, the stale vec.ax:46-48 header fixed in the same migration.
- **F7 = construction WITH nested literals** (owner widened): births per rank
  (t3_new), tabulate/fill generators, flat-list casts carrying axes, AND
  `[[..],[..]] as Mat[..]` nested-literal elaboration.

**The ladder (each slice gated):** L1 operators floor (h3u2 + NEW-4) → L2 region-aware
rewrite (6c7t) → L3 runtime bounds guards → L4 rank ladder + arity gate + construction
(births, generators, nested literals) → L5 methods (gate lift + evidence arm + S[Vec]
refusal) → L6 MathFail migration (after L2) → L7 instance operators (user carriers) →
L8 the extern seam (FP callN + dlopen-BLAS opt-in) → L9 pack fill-out + the acceptance
demo (`x.matmul(w).relu()` + try/handle MathFail + a training-loop-shaped example).

Design ACCEPTED → ADR-0136.
