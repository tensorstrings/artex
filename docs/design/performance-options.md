<!-- opus-4.8 · 2026-08-29 · context: the PERFORMANCE CAMPAIGN (epic artex-hsa6). Owner directive,
     verbatim intent: "we want artex to be in league with C and Rust in terms of speed, and we want
     the compiler to be fast too." Sibling of concurrency-options.md / memory-wall-options.md; input
     to the probe critic and the owner's fork walkthrough. TWO AXES: runtime speed vs C (the Rust
     proxy, clang -O2), and compiler speed. Produced at HEAD b994573 under the SMALL-compile budget
     (another agent holds the gate; no rebuild-native.sh, no full suite) — every runtime number is a
     paired micro-benchmark built with `scripts/ax build` under `( ulimit -v 16777216 )`, timed with
     /usr/bin/time, 3+ reps; probes + emitted IR in /tmp/perf-probes/ (RESULTS.md is the log).
     HEADLINE MEASURED RESULTS (Artex-native / C-clang-O2, median):
       int loop 1.28x · fib(40) 1.07x · list trav 1.84x · alloc churn 2.0x · string 4.46x ·
       float matmul 256³ ~26x.  The SCALAR INTEGER CORE IS ALREADY AT C SPEED (1.07–1.28x); the tax
       climbs with the value model — container ops (opaque rt.ax calls, no LTO), then string (two
       mallocs/concat), then FLOATS ARE THE CLIFF (boxed per op, 26x, vectorization defeated). The
       unboxed float helpers ALREADY EXIST in the emit (ax_fmul_bits, mm.ll:99/121) but are not used
       for list-stored floats. COMPILER: every `ax build` re-clang-compiles the 258KB runtime rt.ll
       at -O2 = 0.25s FIXED per unit (0.25 of a 0.30s link), byte-identical every time, no rt.o cache
       (interp.o IS cached — the precedent exists); the suite is a SERIAL for-loop on a 32-core box
       (ax-test.sh:26-34); build/run FORK a second front-end check that re-parses (ADR-0142 F2(d));
       the dynamic (interpreter) tier is ~90× native (measured, fib(32)). NAMED MACHINERY NOT TO
       REINVENT: fixnum tagging (ADR-0035/0138), the warmup JIT (ADR-0022/0100, AX_JIT=1), the pack
       lane + opt-in BLAS ~40× (ADR-0136), birth-locality fr_fresh (ADR-0135 V5), the purity/effect
       row (ADR-0088/0089). Monomorphization is DELIBERATELY REJECTED (ADR-0129:93) — the uniform
       tagged value model is load-bearing, and it is exactly what the float cliff and the no-LTO call
       boundary cost. -->

# The Performance Campaign — the options brief (artex-hsa6)

*A pre-ADR doctrine brief. Two axes the owner named in one breath: (A) runtime speed "in league with
C and Rust", and (B) a fast compiler. The house pattern: measured floor → option forks with
recommendations → ladder → §-for-the-critic. The finding, in one line: **the scalar integer core is
already at C speed; the distance to C is entirely the uniform tagged value model — opaque runtime
calls with no LTO, and boxed floats — and the compiler's own slowness is dominated by re-compiling a
fixed 258KB runtime at -O2 on every unit, serially.** Both axes have cheap first rungs and a
deliberate design tension (the tagged value model, ADR-0129/0035) that the aggressive rungs must
negotiate, not ignore.*

**Motivation, one sentence.** Artex sells a dynamic↔compiled gradient; the compiled pole must land
near C or the gradient has no floor worth crossing to — and the probes show it *already does for
scalars* (fib 1.07×) while falling off a cliff exactly where the value model boxes (floats, ~26×),
so the campaign is targeted, not a rewrite.

---

## 0. The measured floor

### 0.1 The benchmark table (verbatim — /tmp/perf-probes/, HEAD b994573, clang -O2, median of 3 reps)

Every pair is the same algorithm, same work, same trip count; C is the Rust proxy (both are clang
-O2 → native). Non-foldable recurrences (a per-iteration `% 1000000007`) and a runtime `getenv`
seed defeat clang's constant-folding/SCEV where a naive kernel would fold to a constant (noted per
row). Ratio = Artex-native ÷ C.

| Benchmark | work | C (clang -O2) | Artex native | **Ratio A/C** | variance |
|---|---|---|---|---|---|
| Integer loop | 100M iters, `sum=(sum*31+i*i)%P` | 0.25 s | 0.32 s | **1.28×** | ±0, stable |
| Recursive fib(40) | ~331M calls | 0.15 s | 0.16 s | **1.07×** | ±0, stable |
| List traversal + sum | 100M `get()` over 100k list | 0.25 s | 0.46 s | **1.84×** | ±0.01 |
| Allocation churn | build a 10M-element list | 0.02 s | 0.04 s | **2.0×** | ±0, coarse (small t) |
| String build | 20k immutable `+` concats | 0.13 s | 0.58 s | **4.46×** | ±0, stable |
| Float matmul | 256×256×256 naive triple loop | 0.0255 s | 0.66 s | **~26×** | C ±, Artex ±0.01 |

Reading the table: **the shape of the tax is the shape of the value model.** Pure scalar-integer
work (loop, fib) is at C ±30% because integers are *unboxed fixnums* and integer `+`/`-` lower to
raw `add i64` (§0.2 tax T0-clean). The ratio then climbs monotonically with how much the value model
mediates: container access (opaque `ax_get` calls, no LTO — 1.84×), heap churn (malloc-per-cell,
2.0×), strings (two mallocs per concat + dispatch, 4.46×), and finally **floats, which are boxed on
the heap per operation and cannot vectorize — the cliff, ~26×.**

Honesty notes on the C side (they make the ratios *conservative*, i.e. C is genuinely fast here):
the C integer loop and matmul were both initially folded to a constant / auto-vectorized by clang;
the numbers above are after forcing real execution, and C matmul at 0.0255 s is **real AVX
auto-vectorization** of the naive triple loop, not a fold — so the ~26× is Artex-scalar-boxed vs
C-SIMD, the honest gap a numeric user would feel.

### 0.2 The named taxes, with emitted-IR evidence

The `-O2` level and the "no self-run opt, no LTO" facts are the frame for all of these:
`clang -O2 -Wl,--export-dynamic ${ll} ${rtll}… -o ${stem} -lm` (llvm.ax:5645); axc runs **no `opt`
passes itself** and emits **no `-flto`** — 100% of optimization is delegated to clang-per-unit, and
clang cannot see across the rt.ax boundary (separately compiled, no LTO).

- **T0 — integer arithmetic is clean (the good news, the reason scalars hit C).** A value is a
  tagged i64: `low bit 1 ⇒ fixnum (int = v>>1)`, `low bit 0 ⇒ heap pointer` (rt.ax:9-15). Integer
  `+`/`-` exploit the tag algebra `T(a+b)=ta+tb−1` and emit **two `add i64`, no untag, no call, no
  heap** (llvm.ax:51-59). In the probe: `i + 1` → `add %t18, 3` then `add %t19, -1`
  (/tmp/perf-probes/loop.ll, `then6` block). This is why fib is 1.07× — the fixnum tag is free on
  the hot path for add/sub.

- **T1 — multiply/mod/compare pay untag+retag.** `*`/`/`/`%` untag both operands (`ashr i64 x,1`),
  op, retag (`shl … ,1; or …,1`) (llvm.ax:63-73). The loop probe's `i*i` is
  `ashr;ashr;mul;shl;or` and the loop condition re-tags the i1 to a fixnum then untags it to branch
  (`zext;shl;or;icmp ne …,1`) (/tmp/perf-probes/loop.ll `then6`). Register-only, no heap — this is
  the whole of the 1.28× on the integer loop. Small, and SCEV still sees through the affine tag math
  (the un-forced loop folded to a constant).

- **T2 — container access is an opaque call with a bounds-check, un-inlinable.** `get(xs,j)` lowers
  to `call i64 @ax_get` (/tmp/perf-probes/trav.ll, inner loop; /tmp/perf-probes/mm.ll:491,503).
  `ax_get` tag-dispatches on the cell kind then does a two-sided range test returning tagged 0 on
  miss (rt.ax:260-278) — never a raw `getelementptr`. Because rt.ax is linked without LTO
  (llvm.ax:5645), clang cannot inline it even when `j` is provably in range. This is the 1.84×.

- **T3 — allocation is malloc-per-cell; growth is realloc-doubling.** `mem_alloc` → raw `@malloc`
  (llvm.ax:470-475); `list()` = a 32-byte malloc (rt.ax:479-486), `push` grows by `cap*2` realloc
  (rt.ax:489-503). The no-free discipline never frees value cells (ADR-0119). Building 10M cells is
  2.0× C's malloc-backed dynamic array — the per-cell malloc + the amortized realloc copies.

- **T4 — string `+` is dispatch + two mallocs per concat.** `s + "…"` routes through the
  arith-with-evidence dispatcher to `ax_concat` (llvm.ax:3480-3481 selects the runtime path when an
  operand has string evidence), which mallocs a fresh cell and copies both operands (rt.ax
  ax_list_cat/concat family). The immutable-concat algorithm is the same on both sides; Artex pays
  ~4.5× because each concat is *two* allocations (the Str header cell + the char buffer) plus the
  tag dispatch, versus C's one malloc+memcpy.

- **T5 — floats are BOXED per operation; the unboxed path exists but is not taken. THE CLIFF.** A
  float stored in a list is a heap-boxed handle; `fmul`/`fadd` on two handles lower to **opaque
  runtime calls** `call @ax_fmul` / `call @ax_fadd` (/tmp/perf-probes/mm.ll:504-505), each of which
  **allocates a new boxed cell** for the result (rt.ax float path; ADR-0052 float value model). The
  inner matmul loop is therefore `ax_get ×2 + ax_fmul + ax_fadd` — four opaque calls and a heap
  allocation per multiply-accumulate (/tmp/perf-probes/mm.ll:491-505), which is why clang cannot
  vectorize it and C (register-SSA, AVX) is ~26× faster. **Decisive detail:** the emit *already
  defines* unboxed float helpers `ax_fmul_bits`/`ax_fadd_bits` (inline `bitcast`+`fmul`, no call, no
  malloc — /tmp/perf-probes/mm.ll:99,121) and the pack lane's `Mat[f32]` stores unboxed f32 via
  `store_f32`/`load_f32` — but a generic list of floats forces the boxed path. The lever is to make
  statically-float-typed arithmetic use the unboxed representation the way integers already do.

- **T6 — everything is alloca/load/store, not SSA; `while` loops become tail-recursive helpers
  returning a heap list of the carried vars.** Every `let`/`var`/param is an `alloca`+`store`, every
  read a fresh `load` (llvm.ax:7, 1067-1083, 3538-3547, 3460-3463) — the emit is entirely
  memory-form and leans on clang's `mem2reg`/SROA at -O2 to recover SSA. For scalars this *works*
  (fib 1.07× is the proof mem2reg promotes cleanly). But: a `while` lowers to a self-recursive
  helper (`ax_$loop$…`) whose loop-carried variables are **packed into a heap `list()` at the exit
  branch and unpacked by the caller** (/tmp/perf-probes/loop.ll: `else6` builds `ax_list`/`ax_push`/
  `ax_push`, `ax_main` reads them back with `ax_get …,1`/`…,3`) — a multi-value-return-via-heap tax
  paid once per loop *exit* (so 1000× in the nested trav loop). Minor next to T5, but structural.

  Attributes: functions are emitted bare — **no `inlinehint`, `readnone`, `readonly`, `nounwind`**
  anywhere (llvm.ax:3560-3578; the only attribute in 5966 lines is one defensive `noinline` for the
  GC stack scan). So even the provably-pure rt.ax entry points (`ax_arith_*`) present to clang as
  opaque may-do-anything calls — a free lever (T-attrs, §F4).

### 0.3 Compiler-speed attribution

Phase isolation via `ax check` (front end: parse+typeck+grade) vs `ax emit` (+codegen) vs `ax build`
(+clang), plus direct `clang` timing on the emitted `.ll` (/tmp/perf-probes/):

| unit | `ax check` | `ax emit` | `ax build` | clang share |
|---|---|---|---|---|
| fib.ax (6 lines) | 0.01 s | ~0.00 s | **0.37 s** | ~0.36 s |
| autodiff.ax (311 lines) | ~0.16 s | ~0.10 s | 0.68 s | ~0.58 s |

Direct clang timing pins where the 0.36 s goes:

- `clang -O2` on **rt.ll (the 258KB runtime) alone = 0.25 s** — the dominant term.
- `clang -O2` on the program IR (fib.ll) alone = **0.01 s**.
- `clang -O0` on rt.ll = 0.04 s (6× cheaper); full `-O2` link = 0.30 s.

**The headline compiler-speed fact: every `ax build` re-emits and re-`clang -O2`-compiles a
byte-identical 258KB runtime, costing ~0.25 s fixed per unit, independent of program size.** There
is a precompiled `interp.o` cached in `compiler/target/native/` (AX_INTERP_LIB, ADR-0085 — 8× faster
effect-program builds) but **no `rt.o`** — the exact same trick is simply not applied to the runtime
for the common build path.

Three more levers, source-visible:

- **The suite is serial.** `scripts/ax-test.sh:26-34` is a plain `for f in units; do ax test $f;
  done` over 82 `*_tests.ax` units on a 32-core box — no `-j`. Each unit is an independent process;
  the suite is embarrassingly parallel and runs at 1× parallelism.
- **build/run re-parse (the twin question, confirmed).** ADR-0142 F2(d) forks a front-end **check
  child** for `ax build`/`ax run` that pays `unit_check_err` — "an exact mirror of axc_test's
  front-check pattern" (0142:54,91) — *before* emit re-parses. So a build is check(parse+typeck) +
  emit(parse+typeck+codegen): the front end runs **twice**. It was done for *memory* (release the
  ~3.7GB check-tier heap before emit, 0142:154-157), not time; on small units it's cheap (41MB
  child) but on compiler-sized units it is a second full front-end pass.
- **Front-end scales with unit size and dominates on big units.** check went 0.01 s (6 lines) →
  0.16 s (311 lines); the >50-min/82-unit suite is dominated on compiler-sized units by
  parse+elaborate+prepass (the memory agent's per-phase attribution, epic artex-jzbq/artex-1fn5 —
  *their* axis; this brief reads TIME and defers the MEMORY breakdown to them, referencing the
  collision at F4/G-notes). rt-recompile (0.25 s) is small relative to a ~37 s compiler-sized unit
  but *is* the majority cost of a small-unit build and of the examples/tour sweeps.

- **The dynamic (interpreter) tier is ~90× native (one number).** `ax test` interprets `test_*` fns
  through the eval.ax tree-walker. Measured: `fib(32)` interpreted ≈ 0.36 s (compile subtracted) vs
  native `fib(32)` ≈ 0.004 s (probe /tmp/perf-probes/fib32 + the fibtest unit) → **≈ 90×, order
  10²**. This is the cost the gradient trades away at the dynamic pole, and the number the warmup JIT
  (ADR-0022) exists to erase on hot code.

### 0.4 Machinery already built — do NOT reinvent

- **Fixnum tagging (ADR-0035, accepted; ceiling ADR-0138).** Unboxed 63-bit ints, tag-math inline
  (§T0). The "fixnum ceiling" is the representable range ±2⁶²−1 (one bit is the tag; ADR-0138:19-20,
  ADR-0035:53); literals above it are a lex refusal, no bignum. **This is the source of the scalar
  win and the float cliff both** — the uniform tagged word is why ints are free and why a float
  (which does not fit 63 bits losslessly) must box.
- **The warmup JIT (ADR-0022 accepted; ADR-0100 "the compiler is the JIT").** jit.ax (62 lines):
  emit IR in-process → `clang -shared` → `dlopen`/`dlsym`, invoked with tagged values, `.so`
  content-hashed (jit.ax:1-40). Warmup = 8 cold calls, opt-in `AX_JIT=1` (eval.ax:991-992); dispatch
  is type-guarded, whole-scalar-set-at-once (coarse; per-fn hotness/deopt is future work,
  ADR-0022:49-52). **This is the dynamic-tier's answer to the ~90× — already built, just coarse and
  off by default.**
- **The pack/linalg lane + opt-in BLAS (ADR-0136, implemented).** `Vec/Mat/T3`, shapes-as-types
  (wrong shape dies at check), `Mat[f32]` stored **unboxed** in a packed buffer. `matmul_blas` is an
  opt-in dlopen'd `cblas_sgemm` twin measured at **~40×** the native loop (0.957 s→0.023 s,
  ADR-0136:183-191) — but it is a **C dependency** (libopenblas), a door not a default, and it
  **demotes under effect regions** (a raw FFI pointer is invisible to the fresh-store walk). The
  native pack `matmul` is still the scalar-float story (no SIMD from the recursion).
- **Birth-locality `fr_fresh` (ADR-0135 V5).** A per-fn syntactic under-approximation of "every store
  lands in a cell born inside this region" — `fr_pure_mem`/`fr_birth_builtin`/`fr_fresh`/`fr_returning`
  (llvm.ax:2310-2354). Today it gates *replay-safety* for the multi-shot driver; it is exactly the
  analysis an **allocation-elimination / unbox-locally** pass would reuse (a matmul accumulator that
  never escapes need not box). Conservative in the safe direction (rejects sound programs, never
  accepts unsound; pointer params rejected).
- **The purity / effect-row grade (ADR-0088 purity gate, ADR-0089 gradual).** The compiler already
  computes, per fn, an inferred effect row; an **empty inferred deep row = provably pure**
  (ugrade.ax:344-424). ADR-0088 already *uses* purity to license native tier-selection
  (`ms_builtin_pure`, an allowlist-by-construction). **No grade promises unboxability today** — but
  purity is the certificate an "aggressive-opt licence" (readnone / reorder / vectorize) would ride.
  Caveat: a gradual `⋆` hole must be treated *pessimistically* (may-perform-anything) — only an
  *empty inferred* row is a purity fact (ADR-0089, artex-r3ui).
- **Monomorphization is DELIBERATELY REJECTED (ADR-0129:93, re-affirmed 0130/0134).** Generic code
  is erased over the uniform tagged word and dispatched, never specialized per type. This is the
  standing decision the aggressive runtime rungs must respect — it is *why* the value model is
  uniform (and taxing). Any "specialize the hot monomorphic kernel" proposal reopens a closed ADR and
  must say so.

---

## F1 — unboxed scalar paths in the emitted IR (the float cliff)

**The single biggest runtime win.** Integers are unboxed and hit C (fib 1.07×); floats box per op
and cost ~26×. The unboxed float machinery already exists in the emit (`ax_fmul_bits`/`ax_fadd_bits`
inline, mm.ll:99/121; the pack lane's `store_f32`/`load_f32`). The gap is that a statically
float-typed local/temp is not carried in an unboxed register the way an i64 is.

**The fork:**
- **(a) Type-directed unboxed float locals** — when the checker knows a binding/temp is `f64`/`f32`
  (the evidence already routes int-vs-float-vs-str at llvm.ax:3480), emit the arithmetic as the
  inline `*_bits`/native `fadd double` form and keep the value in an SSA register (an alloca of an
  unboxed double), boxing only at a heap/dynamic boundary. This is the "ints already do this"
  generalization. Cost: a representation split in the emitter (unboxed f64 slots vs tagged words),
  and box/unbox at every dynamic edge — but the pack lane already proves f32 can live unboxed in a
  buffer, so the machinery precedent exists.
- **(b) Push numeric users onto the pack lane** (Mat/Vec, unboxed f32) and treat scalar-float loops
  as second-class. Cheap (no emitter change) but concedes the scalar-float story and doesn't help
  ad-hoc float code (the autodiff scalar path).
- **(c) Do nothing scalar; ship BLAS for the matmul-shaped cases** (ADR-0136 L8, ~40×). Rejected as
  the *default* by ADR-0068 (C dependency) — keep as the opt-in door it already is.

**Recommendation: (a), and it is the campaign's headline runtime rung.** It attacks the worst ratio,
reuses helpers that already exist, and it is the piece that lets "in league with C" be *true for
numerics*, not just integers. Pair it with (b) as the fallback spelling and keep (c) as the escape.
Sequence it after F2 (LTO), because LTO alone recovers part of the float loss for free (inlining
`ax_fmul` lets clang at least CSE the boxing) and tells us how much of ~26× is boxing-allocation vs
call-opacity.

## F2 — the opt pipeline: LTO and clang flags (inline across the value model)

**The value model is a call boundary and clang can't cross it.** Every container op, every
float op, every arith-with-evidence is a `call @ax_*` into a separately-compiled rt.ax linked
**without `-flto`** (llvm.ax:5645). So clang inlines *nothing* across it — the 1.84× (get), 4.46×
(concat), and much of the 26× (fmul/fadd) are call-opacity as much as work.

**The fork:**
- **(a) `-flto` on the rt link** — let clang inline `ax_get`/`ax_arith_*`/`ax_fmul` into hot loops,
  enabling bounds-check elision (when the index provably in range), CSE of the boxing, and
  vectorization. Biggest single-flag lever; attacks T2/T4/T5 at once. Cost: LTO link time (must be
  measured against G1's rt.o cache — LTO and "precompiled rt.o" are in tension; ThinLTO is the
  reconciliation).
- **(b) function attributes on pure rt.ax entry points** (`readnone`/`readonly`/`nounwind` on
  `ax_arith_*`, `ax_fmul`, `ax_ord_*`) — cheap, no LTO needed, lets clang hoist/CSE/reorder across
  the calls even un-inlined (§T-attrs). A few lines in `ll_func`/the rt declares.
- **(c) `-O3`/`-march=native`** — marginal; -O3 rarely beats -O2 for this IR shape and `-march`
  breaks binary portability. Assess-only.

**Recommendation: (b) now (nearly free, helps every tier), (a) as a measured rung behind G1.**
Attributes are the cheapest correctness-preserving win in the brief; LTO is the big one but it
collides with compiler-speed (F2 slows builds), so it must be probe-costed against G1's rt.o cache —
**ThinLTO of a cached rt module** is the candidate that serves both axes.

## F3 — inlining: who inlines, axc or LLVM?

Today: **neither, effectively** — axc emits no inline hints (llvm.ax:3560-3578) and, without LTO,
clang can't inline across the rt boundary; it *can* inline user↔user calls within a unit at -O2
(fib proves cross-call works — 1.07×). So user-code inlining is already handled by clang for the
in-unit case; the gap is purely the rt boundary (F2).

**Recommendation:** do **not** build an axc-level inliner — it re-invents what clang -O2 does well
in-unit and monomorphization-rejection (ADR-0129) means there are no template instantiations to
inline anyway. Spend the budget on F2 (make the rt boundary inlinable) instead. Add `inlinehint` to
tiny leaf user fns only if a probe shows clang declining them (unmeasured; low priority).

## F4 — allocation elimination on hot paths (fr_fresh-guided)

The no-free heap (ADR-0119) makes allocation *cheap-to-free* (never) but not *free-to-make* — the
float cliff (T5) and alloc churn (T3) are malloc-bound. `fr_fresh` (ADR-0135 V5, llvm.ax:2310-2354)
already computes, per fn, whether a value is born-local and never escapes — exactly the precondition
for **stack-allocating or register-keeping** a value instead of heap-boxing it. A matmul accumulator
`sum` is born-local, mutated in a loop, consumed at the row's end — it need never touch the heap.

**The fork:**
- **(a) unbox-locally for born-local floats** — reuse fr_fresh to keep a born-local, non-escaping
  float in an unboxed register (this is F1(a) with fr_fresh supplying the escape proof). The
  Artex-unique composition: the *same* analysis that licenses replay-safety licenses unboxing.
- **(b) scalar-replacement of born-local small lists/tuples** — the loop-carried-vars-as-heap-list
  tax (T6) and short-lived lists could be SROA'd if fr_fresh proves non-escape; but clang's SROA
  already does this once mem2reg + LTO expose it, so this may fall out of F2 for free.

**Recommendation: (a), folded into F1 — fr_fresh is the escape oracle that makes unboxed float
locals sound.** Assess (b) only after F2, since LTO+SROA may subsume it. This is the section where
the effect/grade system earns runtime speed no other language gets gradually (see F6).

## F5 — the dynamic-tier cost, and the JIT that already answers it

The interpreter is ~90× native (§0.3). The answer is **already built and must not be reinvented**:
the warmup JIT (ADR-0022/0100, jit.ax) compiles hot scalar units in-process and dispatches native.
Its limits are *coarseness* (whole scalar set at once, no per-fn hotness/deopt) and *off-by-default*
(`AX_JIT=1`, warmup=8).

**The fork:** (a) turn the JIT on by default for the dynamic tier with a conservative warmup; (b)
make dispatch per-fn hot/cold with deopt (ADR-0022's named future work); (c) leave it opt-in and
sell the gradient honestly ("cross a Cast to the compiled pole for speed"). **Recommendation: (c)
for v1 doctrine, (a) as a measured default-on experiment** — the ~90× is the gradient's *point*, not
a bug; the JIT is the escape hatch, and defaulting it on is a knob-flip to probe, not new machinery.

## F6 — the Artex-unique angle: purity-certified aggressive optimization

**The claim to assess:** the effect/grade system can *hand clang a purity certificate* that licenses
optimizations clang would otherwise refuse. The ingredients exist: an **empty inferred effect row**
(provably pure, ugrade.ax:344-424) + **fr_fresh born-local** (no heap escape, llvm.ax:2310-2354). A
fn that is row-empty and fresh-store-pure can be emitted with `readnone`, its calls freely
reordered/CSE'd/hoisted/vectorized, and (F9-style) fanned out — **a per-function optimization licence
derived from types, gradually, opt-in.**

Is it unique? Rust gets aggressive opts from `&mut` aliasing (`noalias`), a *different* certificate
(and Rust already emits it). Haskell's purity is global, not gradual, and hides in IO. The Artex
claim — *effect-visible purity, checked gradually, lowered to LLVM `readnone`/reorder licences per
fn* — appears genuinely unclaimed, and it is the cost-quantale thesis made into codegen. **The
honest limit:** the gradual `⋆` hole is pessimistic (ADR-0089), so only *fully-inferred* empty rows
qualify — the certificate is available exactly on the code the user has finished annotating, which
is the gradient's shape anyway.

**Recommendation: C-tier rung — "purity → `readnone` + reorder licence", built on F2(b)'s attribute
plumbing + the existing row/fr_fresh analyses.** No new analysis; it is *exposure* of two facts the
compiler already computes to the LLVM attribute the optimizer already honors. This is the section the
owner walkthrough should weigh as the campaign's differentiator, not just its speed patch.

---

## G1 — precompile the runtime to rt.o (the fixed 0.25s/unit)

Every build re-`clang -O2`s the 258KB rt.ll = 0.25 s, byte-identical every time (§0.3). `interp.o` is
**already** precompiled and cached (AX_INTERP_LIB, ADR-0085); rt.ll is not.

**The fork:** (a) compile `rt.o` **once** at -O2 (0.25 s, one time) and link it (or a `.a`), skipping
the per-unit recompile — saves ~0.25 s × (N−1) across N units (≈20 s of a suite run, and it makes a
small-unit build ~10× faster: 0.37 s → ~0.05 s); (b) content-hash the emitted rt.ll and skip
recompile when unchanged (rt.ax changes rarely); (c) drop rt to `-O0` (0.04 s) — rejected, it
re-taxes the runtime hot paths the value model rides.

**Recommendation: (a), the cheapest compiler-speed win in the brief, and the precedent (interp.o)
already exists.** One tension to name: (a) links a fixed rt.o, which *forecloses F2(a) full-LTO of rt
into the program* — so the reconciliation is **ThinLTO with rt.o as a cached ThinLTO module** (build
the rt summary once, let the per-unit thin link inline selectively). Sequence G1 and F2 together.

## G2 — parallelize the suite

`ax-test.sh` is a serial for-loop over 82 units on 32 cores (§0.3). Each unit is an independent
process — nothing structural stops `-j`. **The only real constraint is memory**: compiler-sized units
consume GBs each (artex-1fn5's 24GB cap; the vmem `ulimit -v` guards already in the script), so
naïve `-j32` OOM-kills. **Recommendation: memory-bounded parallelism — `xargs -P` / a bounded pool
with per-unit vmem caps, `-j` sized to (RAM ÷ peak-unit-footprint), not core count.** This is where
this axis collides with epic artex-jzbq (the memory wall): the achievable `-j` is a *function of*
the per-unit memory the jzbq campaign is cutting — **name the interaction, size `-j` from their
numbers.** Even `-j4` is a ~4× suite win on the small/medium units.

## G3 — incremental / content-hash skip

Unchanged units are re-checked and re-run every suite invocation. **Recommendation: a content-hash
skip** — hash (unit source + its transitive deps + compiler version) → cache the pass/emit result,
skip on hit. Cheap for the examples/tour sweeps (pure `ax check`/`ax run` of unchanged files); the
harder case (a compiler edit invalidates everything) is exactly when you *want* the full run, so the
cache is safe by construction. Assess against G2 — parallelism may be enough that incrementality
isn't worth the cache-invalidation surface for v1.

## G4 — the build/run double-parse (ADR-0142 F2(d))

build/run fork a front-check child that re-parses before emit (§0.3, 0142:54). It was a *memory*
trade (release the check heap before emit); the *time* cost is a second full front-end pass. **This
is the seam where this axis meets the memory agent's (jzbq/1fn5).** Fork: (a) keep the fork (memory
wins on compiler-sized units, the check child is the ceiling) and accept the time; (b) hand
check-state to emit in-process (save the re-parse) at the cost of holding both heaps — the exact
trade jzbq is arbitrating. **Recommendation: defer to jzbq's memory numbers — do not re-decide the
fork here;** on small units the re-parse is cheap (41MB child, 0142:157) so this is a
compiler-sized-unit concern that belongs to the memory campaign. Reference, don't resolve.

---

## Proposed ladder — each rung's cost and blocker named

1. **G1 — precompile rt.o (compiler speed). Blocker: none; the interp.o precedent exists.** ~0.25
   s/unit → ~0, small builds ~10× faster. Pin: a clean-file build drops from ~0.37 s to <0.10 s and
   the suite's rt-recompile term vanishes. *Note the ThinLTO reconciliation with F2.*
2. **F2(b) — `readnone`/`readonly` attributes on pure rt entry points (runtime). Blocker: none;
   a few lines.** Lets clang hoist/CSE across un-inlined value-model calls. Pin: the list-traversal
   ratio improves toward 1.5× without LTO.
3. **G2 — memory-bounded suite parallelism. Blocker: per-unit memory (sized from artex-jzbq).**
   `xargs -P k` with vmem caps; k = RAM ÷ peak-unit. Pin: wall-clock suite time drops ~k× on the
   small/medium units at bounded RSS.
4. **F1(a) + F4(a) — type-directed unboxed float locals, fr_fresh-guarded (runtime). Blocker: the
   emitter representation split (unboxed f64 slots + box/unbox at dynamic edges).** The float cliff.
   Reuses `ax_fmul_bits` (exists) + fr_fresh (exists). Pin: naive matmul falls from ~26× toward the
   single-digit×-of-C that scalar non-vectorized code should cost; box/unbox at edges stays correct.
5. **F2(a) — ThinLTO of the cached rt module (runtime, behind G1). Blocker: link-time budget vs G1's
   win — probe-cost it.** Inlines the value model into hot loops. Pin: get/concat/fmul ratios drop
   further; suite build time stays within G1's budget via Thin summaries.
6. **F6 / F4 — purity-certified aggressive opt (the Artex-unique rung). Blocker: none new — exposure
   of the empty-inferred-row + fr_fresh facts as an LLVM `readnone`/reorder licence.** The
   differentiator. Pin: a fully-inferred-pure kernel gets `readnone` + reorder and measurably beats
   its impure twin; a `⋆`-hole kernel does NOT (pessimism preserved).
7. **F5 — default-on adaptive JIT for the dynamic tier (assess). Blocker: none new — a knob flip on
   ADR-0022 machinery + per-fn hotness is its named future work.** Pin: a hot dynamic-tier loop
   closes most of the ~90× after warmup.
8. **G3 — content-hash incremental skip (assess, may be subsumed by G2).** 
9. **File, don't build:** an axc-level inliner (clang does in-unit inlining; F3); monomorphizing the
   hot kernel (reopens ADR-0129 — must be argued as an ADR, not slipped in); `-O3`/`-march=native`
   (marginal / portability); resolving the G4 double-parse (belongs to artex-jzbq); a bespoke BLAS
   (ADR-0068 forbids the C dependency as default; the opt-in door already exists, ADR-0136 L8).

---

## §-for-the-critic — what to fire at

**[measured] claims (re-run the probe to confirm; /tmp/perf-probes/ + RESULTS.md):**

1. **The ratio table.** Every row is 3 reps, median, `ulimit -v 16G`, clang -O2 both sides. Re-fire:
   (a) confirm the C side isn't cheating the other way — is the *Artex* matmul also partly folded?
   (No: its `ax_fmul`/`ax_get` are opaque, unfoldable — but verify by bumping N and checking linear
   scaling.) (b) The alloc-churn 2.0× is coarse (0.02 vs 0.04 s, near timer resolution) — re-probe at
   100M to widen the signal. (c) fib(40) 1.07× — confirm clang isn't memoizing/folding fib on either
   side (it can't fold the runtime-recursive form, but check the C didn't get closed-form'd).

2. **T5 is the load-bearing runtime claim: floats box per op, and the unboxed helpers exist unused.**
   Confirm `ax_fmul_bits`/`ax_fadd_bits` (mm.ll:99,121) are dead in the matmul emit while
   `call @ax_fmul` (mm.ll:504) is live, and that `ax_fmul` mallocs (rt.ax float path). If the pack
   lane's `store_f32` path is *already* used for some float shapes, F1's "not taken" is narrower than
   stated — probe a `Mat[f32]` matmul (native pack, not BLAS) and see whether IT vectorizes or is
   also scalar-boxed. If native pack matmul is fast, F1(b) beats F1(a) and the cliff is a
   spelling problem, not an emitter problem.

3. **The 26× is boxing, not just call-opacity.** F1 vs F2 sequencing rests on this. Fire: build the
   matmul with F2(b) attributes (or a hand-edited `.ll` marking `ax_fmul` `readnone`) — if the ratio
   barely moves, boxing-allocation (F1/F4) is the cost; if it drops a lot, opacity (F2) is. This
   split decides rung order 4 vs 5.

4. **Integer arithmetic is genuinely unboxed on the hot path (the scalar win is real).** Confirm
   `i+1` is two `add i64` with no call/heap (loop.ll `then6`) and that `*`/`%` stay register-only
   (untag/retag, no malloc). If any hot integer op hides a call, fib's 1.07× is luck, not structure.

5. **Compiler: rt.ll re-`clang -O2` is 0.25 s of every build and there is no rt.o.** Confirm
   `compiler/target/native/` has `interp.o` but no `rt.o`, and that `ax build` emits a per-program
   `*.rt.ll` and clang-compiles it (the probe left /tmp/perf-probes/fib.rt.ll). If some cache path
   already reuses rt, G1's win is smaller than 0.25 s/unit — measure a warm second build.

6. **The suite is serial and the blocker to `-j` is memory, not correctness.** Confirm ax-test.sh is
   a bare for-loop (26-34) and that units are independent processes (no shared mutable file/DB in the
   test path). Fire at G2's memory claim: what is the *actual* peak-unit footprint (jzbq's number),
   and therefore the achievable `-j`? If small units dominate the count, even `-j` on those alone is
   most of the win.

7. **build/run re-parse (G4/the twin question).** Confirm ADR-0142 F2(d) forks a front-check child
   that re-parses before emit (0142:54,91), i.e. the front end runs twice per build. If emit reuses
   the check's AST in-process on the small-unit path, the double-parse is compiler-sized-only and G4
   shrinks.

8. **The dynamic tier is ~90× native.** The interp fib(32) ≈ 0.36 s subtracts a ~0.02 s compile
   estimate; re-fire with a bigger fib to swamp the compile term and pin the multiple. Confirm `ax
   test` actually interprets (not silently JITs/natives the test fn).

9. **F6's uniqueness claim.** "Effect-visible purity, checked gradually, lowered to LLVM `readnone`
   per fn" is unclaimed territory. Fire: does the empty-inferred-row fact (ugrade.ax:344-424) compose
   with fr_fresh (llvm.ax:2310-2354) at a place a codegen attribute could be attached, or do the two
   analyses run at phases too far apart to join? If they don't meet, F6 is a refactor before it's a
   feature. And confirm the pessimism: a `⋆`-hole fn must NOT get `readnone` (ADR-0089) — an unsound
   `readnone` on an effectful fn is a silent-wrong miscompile (the doctrine's cardinal sin).

10. **The design tension is real and named.** Monomorphization is rejected (ADR-0129:93); the uniform
    tagged word is why ints are free (T0) and floats box (T5). Any rung that "just specializes the hot
    kernel" reopens that ADR — confirm no recommendation here smuggles monomorphization in (F1(a) is a
    *representation* split for a fixed type, not per-type template instantiation — verify that
    distinction holds).

**Probes to extend:** a `Mat[f32]` native-pack matmul timing (critic 2 — is the cliff spelling or
emitter?); a hand-`readnone`'d matmul `.ll` (critic 3 — boxing vs opacity split); a warm second-build
timing (critic 5 — is rt secretly cached?); a bounded `xargs -P` suite run at measured peak-RSS
(critic 6 — the real `-j`); the exact interp/native multiple at fib(36+) (critic 8).

---

## CRITIQUE FOLD (2026-08-29, the adversarial critic — probes re-fired in /tmp/perf-critic/; THE FOLD BINDS)

All six benchmark ratios REPRODUCED within stated variance; the scalar-integer win
(fib 1.07×, unboxed register add/mul/srem, no calls/malloc on the hot path) survived
adversarial fire and is safe to sign. Complexity-fairness confirmed both directions
(ax_get is O(1) direct load; the C matmul is real O(N³), no DCE). Corrections:

- **The matmul framing is REFUTED: the 26× is boxed-scalar vs UNBOXED-SCALAR, not
  scalar vs SIMD.** The C -O2 inner loop is scalar mulsd/addsd 4×-unrolled — zero AVX
  packed, zero FMA (-O0≈-O2). This STRENGTHENS F1(a): there is no SIMD wall to climb;
  unboxed Artex float arithmetic should approach ~1–2× C, better than the brief's pin.
- **The float cliff is the EMITTER, not the spelling — F1(b) is REFUTED as a
  fallback.** A native-pack 256³ matmul measured **1.16s — SLOWER than the boxed-list
  spelling (0.63s), ~58× C**: load_f32 emits `call @ax_boxf` (a malloc) on EVERY read
  and arithmetic stays boxed (llvm.ax:523-534). The pack lane unboxes STORAGE only.
  Reframe F1(b) as a storage/SIMD enabler that pays off only AFTER F1(a) unboxes
  arithmetic.
- **The dead `*_bits` helpers are a LOSSY red herring.** They encode doubles as
  `bits<<1|1` dropping bit 63 (llvm.ax:3680-3685) — eval's floats moved OFF them onto
  boxed cells deliberately (artex-ttr8). F1(a) must NOT rewire them: the real lever is
  full-width `double` SSA locals (clang mem2reg on a double alloca) with
  ax_boxf/ax_unboxf only at dynamic edges.
- **F6/F2(b) as written license MISCOMPILES — the attribute class table is now part of
  the spec.** fr_fresh=true is a REPLAY-safety fact, not a memory(none) fact: a pure
  fresh-RETURNING fn allocates and returns a cell (fr_fresh's own spec calls
  escape-via-return harmless; fr_birth_builtin accepts mem_alloc/list/dict) — marking
  it readnone lets LLVM CSE two list() calls into one aliased cell → silent wrong
  answer. The sound mapping: (i) empty row + no heap read + NO alloc + scalar return
  → `memory(none)` (exactly F1(a)'s unboxed kernels — scope F6's readnone THERE);
  (ii) empty row + reads args + no alloc → `memory(read)` (ax_get, ax_ord_*);
  (iii) allocating-pure (ax_fmul boxing, ax_push) → `nounwind nosync willreturn` +
  `memory(inaccessiblemem: readwrite, argmem: read)` — NEVER readnone/readonly.
  ugrade's deep row is ADVISORY (undeclared code is a gradual hole) — the pessimism
  caveat is load-bearing.
- **G1 CONFIRMED and de-risked**: cached-rt.o link = 0.04s vs 0.29s combined (~10×
  end-to-end, 0.37→~0.05s), identical output; NEW finding — the cache is safe across
  GC configs (GC on/off is a SEPARATE linked module selecting at link; rt.ll carries
  weak stubs; one rt.o serves both). rt.ll byte-identity verified across probes (one
  cosmetic blank-line diff vs the committed copy).
- **The 90× interp figure is REFUTED as measured**: `ax test` compiles natively; the
  cited 0.36s was COMPILE time, not interp time (native exec 0.004s; the ratio was
  compile-over-runtime). The interpreter's true slowdown is UNMEASURED (a trivial
  effect handler compiles away — forcing the interp path needs a surviving effect
  shape or direct run_tests). F5 (default-on JIT) DEMOTES until re-measured.
- Anchor drift: ax-test.sh serial loop is :29-38; the clang link cmd is llvm.ax:5697
  (not 5645; no -flto/no opt confirmed); mm.ll :99/:121 are fadd/fmul respectively
  (swapped in the brief). All other cites exact.

**The corrected ladder: G1 (rt.o cache) → F1(a) (full-width unboxed double SSA — the
cliff killer, upside now ~1–2× C) → F2(b)+F6 re-specified WITH the attribute class
table and scoped to their sound classes → G2 (memory-sized suite -j, sized by the
jzbq measurement) → F1(b) pack-lane arithmetic (post-F1(a)) → F5 (after an honest
interp measurement).**
