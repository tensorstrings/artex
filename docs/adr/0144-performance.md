<!-- fable-5 · 2026-08-29 · context: the owner's performance directive ("in league with
     C and Rust in terms of speed, and we want the compiler to be fast too" — epic
     artex-hsa6, filed same day). Produced by the options brief
     docs/design/performance-options.md (probe-backed, /tmp/perf-probes) and one
     adversarial probe critic (/tmp/perf-critic; the fold binds): all six benchmark
     ratios reproduced; the 26× float gap re-attributed (boxing vs unboxed SCALAR C —
     no SIMD wall; the C side is scalar mulsd); the pack lane measured SLOWER than the
     boxed-list spelling (re-boxes per read) so F1(b)-as-fallback REFUTED; the dead
     *_bits helpers proven lossy-by-design (bit 63); the readnone-on-pure proposal
     caught as a miscompile on allocating-pure fns and replaced by the attribute class
     table; G1 confirmed ~10× and GC-config-safe; the 90× interp figure refuted (it
     was compile time). Both forks owner-signed 2026-08-29. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-29
bead: artex-hsa6 (epic); artex-rw9l (G1); artex-mk35 (F1a); the attribute rungs ride
  after F1(a); artex-jzbq (G2's -j sizing rides its measurement)
---

# ADR-0144 — Performance: the boxing cliff, the rt.o cache, and the purity-licence rung

## Context

Measured against C (clang -O2, the Rust proxy): fixnum integer code is already
structural-parity (fib 1.07×, int loop 1.27× — unboxed register arithmetic, critic-
survived); the ratio climbs exactly as the value model mediates (traversal 1.7×,
alloc 2×, strings 4×) and floats are the cliff (~26–31×) because scalar-float
arithmetic is boxed per op (`ax_fmul`/`ax_fadd` each malloc; the C side is NOT
vectorized — the gap is pure boxing). The pack lane re-boxes on every `load_f32` and
measured SLOWER than the boxed-list spelling. Compiler-side: clang re-compiles the
byte-identical 258KB rt.ll on every build (0.25s of 0.37s, no cache) and the 82-unit
suite runs serially on 32 cores. axc passes `-O2`, no lto, no self-run opt.

## Decision (the two signed forks)

1. **PARALLEL LANES** (owner). **G1 — the rt.o cache — is a main gate-holder slice**
   (artex-rw9l): compile rt.ll to a cached rt.o once, link it per build, invalidate on
   content change. Critic-confirmed ~10× end-to-end on small builds (0.37→~0.05s),
   identical output, and safe across GC configs (GC on/off is a separate linked
   module; one rt.o serves both). **F1(a) — unboxed full-width `double` SSA — runs as
   a worktree lane concurrently** (artex-mk35): scalar-float locals/temps become
   full-width double SSA (mem2reg-friendly allocas), `ax_boxf`/`ax_unboxf` only at
   dynamic edges. The `*_bits` helpers stay dead (lossy — bit 63; artex-ttr8's move
   off them was deliberate). The lane KNOWS it cannot validate without a rebuild (the
   M2 lesson) — it develops + hands the atom to a main integration gate. Pin: the
   256³ matmul from ~26× toward ~1–2× C; both tiers agree.
2. **The attribute rungs (F2(b)/F6) ride AFTER F1(a)** (owner-signed as recommended),
   re-specified by the fold's class table — `memory(none)` EXACTLY on F1(a)'s unboxed
   no-alloc scalar kernels; `memory(read)` on non-allocating readers (ax_get,
   ax_ord_*); allocating-pure gets `nounwind nosync willreturn` +
   `memory(inaccessiblemem: readwrite, argmem: read)`, NEVER readnone/readonly
   (fr_fresh is a replay-safety fact, not a memory(none) fact — an fr_returning fn
   allocates and returns an observable cell). This is the Artex-unique rung: the
   inferred empty row + fr_fresh as an LLVM optimization licence, correctly scoped.

## The ladder

G1 (main; ~10×, cheapest) → F1(a) (worktree lane → integration gate; the cliff) →
F2(b)+F6 with the class table (after F1(a); attribute its kernels) → G2 (suite -j
sized by artex-jzbq's per-unit peaks; the serial loop is ax-test.sh:29-38) → F1(b)
pack-lane arithmetic unboxing (post-F1(a); today it re-boxes per read) → F5
(default-on JIT) DEMOTED until the interpreter's real slowdown is honestly measured
(the 90× figure was compile time; forcing the interp path needs a surviving effect
shape). File-don't-build: an axc inliner; monomorphizing the hot kernel (reopens
ADR-0129); bespoke BLAS (ADR-0068).

## Consequences

- The performance identity: fixnum parity is already real; one emitter change makes
  float parity real; the purity-licence rung is the thesis-native claim (effects and
  grades as optimization LICENCES, not just safety).
- The compiler-speed story shares roots with artex-jzbq's L-ladder (the same phases
  dominate time and space); G2 waits on its numbers deliberately.
- NOT done here: SIMD/vectorization (revisit after F1(a) — the pack lane becomes the
  natural vehicle); lto; interp-tier optimization.

## Amendment (2026-08-29, the F1(a) lane's stop-hatch — owner-signed same day)

The F1(a) lane STOPPED grounded (no half-change; worktree clean): the emitter has NO
type channel (typeck's TyF64 never reaches codegen — float-ness is the syntactic $fsh
approximation; every operand/param/return hardcodes i64), and the while-hoist erases
loop-carried float-ness (`$loop$` helper params blanket-recorded "Dyn", parse.ax:2671)
— so a confined lowering change (Scope A) removes only 1 of 2 mallocs per MAC
(~15–20× C, misses the pin). **The owner signed SCOPE B, TYPECK-FED**: probe first
whether typeck can STRENGTHEN the hoisted helper's recorded param types (the checker
as source of truth — the E2/E3 pattern; the j8g4 row-specialization precedent),
falling back to the lane's parse-tier float-shape inference if the probe fails; then
the double ABI on `$loop$` params only + the `emit_ll_d` double channel + edge boxing
(~350–450 lines, costed on artex-mk35 with the full boxing-edge map, tier-parity pins
— fval stays runtime-strtod, no fptrunc, f32-is-storage-only — and the four baseline
probes the integration gate must reproduce: mm 0.66s/exit 237 → target ~0.05s).
Scope B executes as a MAIN gate-holder slice (the ABI change wants the rebuild loop;
the worktree lesson). The `*_bits` helpers stay dead.

PROBE OUTCOME (same day; the fallback clause fires): typeck-fed is INFEASIBLE as
stated — the native emit path (compile_ll_entry, llvm.ax:4630-4638) NEVER runs
check_defs (tc runs only under ax check / the interp's run_checked_elab), so a
check-time write-back is invisible to the emitter; and typeck's Ty is NARROWER than
the emitter's fs_float (itof is not float-typed in tc_call — the matmul accumulator
class is exactly what it would miss). **Scope B proceeds PARSE-TIER** (signed via the
fallback clause): at hz_loop (parse.ax:2671), replace the blanket "Dyn" with a
per-param fs_float-style scan of the loop body's assignments — matches the emitter's
float notion exactly, self-contained, no ordering issue. Interp-safe CONFIRMED
(eval binds by name, ignores slot-4; jt_ok_ty rejects "f64" so jit rows unaffected);
spurious float evidence harmless (the artex-x1ds doctrine) so any-non-F64→Dyn gating
is optional hygiene, not soundness. Known gap, accepted: forward references (a state
var seeded from a later-defined ->f64 fn) — the same limitation fs_ret_f32 has today;
the sanctioned alternative if it bites is emit-tier inference at the join (ctr[$fsh]
already holds the state vars' shapes). Write-back precedent: ev_extend's slot-4
rebuild (typeck.ax:3290-3300, runs in elaborate).

## Execution ledger

- G1 (rt.o cache): 2765864 — rt_cached_object in llvm.ax: whole-content byte-compare
  vs a target/native/rt.cache.ll snapshot (the rn_hash weak-prefix lesson honored),
  clang -c to a temp + atomic mv, OBJECT-THEN-SNAPSHOT publish order (a matching
  snapshot proves a complete object), "" → link-the-.ll fallback (never garbage).
  AX_RT_CACHE exported absolute by scripts/ax. Pins: small build 0.37s→0.11s warm
  (the ≤0.10s pin missed by 0.01s — the residual is process-spawn + the check-fork,
  outside this slice); the link cost itself 0.29s→0.04s (the target, exactly);
  cached-vs-uncached binaries BYTE-IDENTICAL; invalidation proven both directions;
  one rt.o serves AX_GC=0/default/AX_GC=1 (mtime unchanged across all three).
  gc.ll/gcoff.ll left uncached (separate modules, noted). Fixpoint twice, re-blessed,
  suite green ALONE — and the suite wall is now 497.5s (~8.3min) vs the historical
  >50min: L1's ccu rewrite was a TIME win too, compounded by the cache.
- F1(a) (unboxed double SSA): 824fa55 — Scope B as amended, ~259 lines (under the
  ~350-450 estimate; the AAdd-arm rewrite folded out — the double-slot let path
  carried the pin). Parse-tier inference at hz_loop (hz_fsh cluster: slot-4 "f64"
  only when EVERY body assignment is definitely-float, AND-combined, break/continue
  loops excluded); double param ABI + $dsl slots (ll_sig/ll_param_allocas); the
  emit_ll_d channel (inline sitofp for itof; native fop double; fval stays
  runtime-strtod; no fptrunc); double args at entry AND tail self-call; the exit
  carrier boxes at the AVar boundary. Everything gated on $dbl → all non-$loop$
  defines byte-identical. RESULTS: scalar_kernel 0.71s→0.0096s (~74×, C-PARITY —
  the mechanism proof: 0 boxed calls, 0 mallocs/op); mm 256³ 0.66s→0.081s (~8.1×,
  ~3.2× C; the ~0.05s pin missed by 0.03s — the residual is the 2×ax_get+2×unboxf
  per MAC container tax, F2/LTO territory, honestly out of scope); float_print/
  float_effect/autodiff byte-unchanged; INTERP AGREES on all probes. libm-accumulator
  loops stay boxed (safe under-approximation, noted). Fixpoint twice, re-blessed,
  suite green alone. The float cliff: 26× → 3.2× container-bound, 1× pure-scalar.
- F2(b)/F6 (the attribute rungs): committed with the slice above — declares-only in
  ll_declares (program modules; rt.ll byte-identical, the G1 cache untouched).
  Class (ii) memory(read): ax_len/ord/str_to_int/eq/ne/has/is_variant/field/flt/fle/
  feq/ftoi/unboxf (each body-verified no-store-no-alloc). Class (iii)
  inaccessiblemem+argmem-read: ax_fadd/fsub/fmul/fdiv/itof/boxf. EXCLUDED on body
  evidence (the in-code comments carry the why): ax_get (the Str-arm die path
  allocates + prints — impure; this IS the mm residual, so no reader win was ever
  available), ax_ord_lt/le/gt/ge (the mixed arm's itof mallocs), and every
  buffer-transitive reader-allocator (argmem:read would be unsound). memory(none) on
  $loop$ defines DEFERRED with rationale (nothing to CSE/hoist in the probe shapes;
  the body-purity scanner carries real miscompile risk for ~0 win). MEASURED NULL
  (mm 0.077s, scalar 0.0061s — unchanged within noise) — kept as the correctly-scoped
  optimizer-licence expression. The permanent CSE-trap pin: cse_tests.ax (two list()/
  dict() cells independent; native tier) — a future wrong attribute fails the suite.
  Fixpoint twice, re-blessed, suite green alone (90 units).
- G2 (suite -j): committed above — the six-hazard audit settled FIRST (the rn_hash
  stem proven unreachable from the unit loop — axc_test builds next to the source;
  the rt.o cache proven safe-concurrent by construction; post-L1 peaks measured all
  ≤8GB → one size class). wait -n semaphore at AX_TEST_J (default 8), per-unit
  TMPDIR+AX_JIT_DIR mktemp isolation, per-unit buffered logs replayed in order
  (headers written pre-run so silent kills stay attributed), an 8-unit serial class
  for hardcoded /tmp fixture namespaces (diag/overlay/lsp/lspdiag/readn_poll/
  libunit/jit/jit_tier — named for their fixtures, NONE for memory). 498s → 167s
  (~3.0×); 89 per-unit verdict lines byte-identical across the serial baseline and
  BOTH parallel runs (the no-race proof). ax-test.sh only — no selfhost change, no
  re-bless.
- G1 replaced (2026-12-25): the cache still paid for emitting rt.ll (0.08 s) to find out that nothing
  had changed, and three phases of a small build each parsed all of rt.ax (0.05 s) to make the
  inlinable copies of ADR-0169 fix 4. `scripts/rebuild-native.sh` now builds rt.o, gc.o, rt.inl and
  rt.dyn once beside axc, with copies of the rt.ax and gc.ax they came from; `rt_built` in llvm.ax uses
  them while the sources equal those copies, and otherwise makes each piece from the source.
