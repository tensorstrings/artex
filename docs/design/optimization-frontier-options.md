<!-- fable-5 · 2026-08-31 · context: the OPTIMIZATION FRONTIER — the continuation of the
     performance epic (artex-hsa6) past its landed core (ADR-0144: G1 rt.o cache, G2 suite -j,
     F1a unboxed double SSA, F2b/F6 attributes-with-class-table, F5 demoted pending an honest
     interp number). Owner directive (2026-08-30, verbatim): "continuing to expand optimizations
     across the language." Produced at HEAD 34f9be0 under the SMALL-compile budget (no
     rebuild-native, no capped suites); every number is a fresh probe at this HEAD — paired
     micro-benchmarks built with `scripts/ax build`, timed /usr/bin/time min-of-3-to-5; probes,
     hand-edited IR variants, and the log in /tmp/of-probes/ (RESULTS.md; the original set in
     /tmp/perf-probes/ was re-fired, not trusted).
     HEADLINE FRESH RESULTS: the ADR-0144 floor REPRODUCES (fib 1.07x, loop 1.28x, mm 3.5x);
     alloc churn CORRECTED to 1.42x at 100M (the 2.0x was timer-coarse at 10M); the interp tier
     measured HONESTLY for the first time: ~5,000–19,000x native (the refuted 90x was compile
     time — the truth is two orders WORSE); the JIT erases it for recursive fns (fib30
     25.25s→0.17s cold) but is BLIND to while-loops (js_call_ok rejects the $loop$ helpers —
     eval.ax:961); AX_GC=1 makes the string benchmark 15x FASTER (0.63→0.04s, BEATS C 0.13) by
     collecting the no-free churn; a pure-stdlib string builder over the user-callable mem floor
     ops kills the O(n²) entirely; the ax_get cold-path split + typed arith, hand-simulated in
     IR, takes trav 0.45→0.32 (the int-loop floor) and mm split+LTO→0.04 (2x C); blanket total-
     dispatch costs +69% on the fixnum loop (the artex-hyyi gate number); compiler-sized
     re-check of an UNCHANGED unit costs the full 9.0s (no content-hash skip).
     A compiler crash found by probing is filed: stmt-if-without-else assigning a loop-carried
     var inside while segfaults the emitter (check passes); 8-line repro /tmp/of-probes/t10.ax. -->

# The Optimization Frontier — the options brief (artex-hsa6, round 2)

*The continuation brief. ADR-0144's core is landed and its pins hold at today's HEAD; this round
measures the five ratios that remain, the two tiers never honestly measured, and the forks the
ledger explicitly left on the table (the ax_get exclusion, the demoted F5, LTO). The finding, in
one line: **the remaining native-tier gaps are one stdlib file (strings), one runtime-function
split plus an emit gate (containers), and one allocator already shipped (the GC — which turns the
worst benchmark into a C-beating one); the dramatic numbers live in the dynamic tier, where the
interpreter is not ~90x but ~5,000–19,000x native and the JIT that erases it cannot see a `while`
loop.** Everything below is pure Artex (ADR-0068-clean); nothing reopens ADR-0129.*

---

## 0. The measured floor (fresh, HEAD 34f9be0)

### 0.1 The ratio table (verbatim — /tmp/of-probes/RESULTS.md; C = clang -O2, min of 3–5 reps)

| Benchmark | C | Artex | **Ratio** | vs ADR-0144 |
|---|---|---|---|---|
| fib(40) | 0.15 s | 0.16 s | **1.07×** | unchanged |
| int loop 100M | 0.25 s | 0.32 s | **1.28×** | unchanged |
| list trav + sum 100M | 0.25 s | 0.45 s | **1.80×** | unchanged |
| alloc churn, 100M push | 0.31 s | 0.44 s | **1.42×** | **corrected** — the 2.0× was a 0.02-vs-0.04 timer artifact at 10M; re-fired at 100M |
| string concat 20k | 0.13 s | 0.63 s | **4.85×** | the worst native ratio (GC off, the AOT default) |
| **string concat 20k, AX_GC=1** | 0.13 s | **0.04 s** | **0.31×** | **new** — beats C; RSS 1.5 GB → 7 MB; same answer |
| float mm 256³ | 0.02 s | 0.07 s | **3.5×** | the post-F1a container residual, reproduced |

### 0.2 The two tiers, measured honestly for the first time

**The interpreter (the F5 gate number).** ADR-0144 demoted F5 because the 90× figure was refuted
as compile time. Measured now via direct `axc interp-run` (no compile confound; the front cost is
≤0.2 s and the numbers scale linearly with work — fib(25)→fib(30) is 2.41 s→25.25 s for 11× work):

- int loop 1M: **16.06 s** interpreted vs ~0.0032 s native → **~5,000×**
- fib(30): **25.25 s** interpreted vs ~0.0013 s native → **~19,000×**
- loop 10M: >120 s (timed out). The tree-walker costs ~16 µs per iteration of a 5-node loop body.

The honest number is two orders of magnitude *worse* than the refuted one. The dynamic pole of
the gradient is not "slow"; on compute it is effectively unusable without the JIT.

**The JIT (what it buys today, cold and warm — fresh `AX_JIT_DIR`):**

- fib(30): 25.25 s → **0.17 s cold** (one `clang -shared` + dlopen), **~0.00 s warm** (content-hash
  cache hit). The machinery works and the win is ~150× cold, effectively total warm.
- int loop 1M: 16.06 s → **15.95 s. No win at all.** Root cause read from source: a `while` lowers
  to a self-recursive `$loop$…` helper, and the JIT's scalar-set gate rejects every `$`-prefixed
  name — `js_call_ok`: `substr(f, 0, 1) != "$"` (eval.ax:961). The helper crosses the warmup
  threshold on its first thousand self-calls, and is discarded. **Hot loops never tier up; only
  hot named functions do.** This one predicate is the difference between "the JIT answers the
  interp gap" and "the JIT answers half of it."

### 0.3 The container tax, decomposed (hand-edited IR — simulate before proposing)

The trav inner loop is **three** opaque calls per iteration, not one: `ax_get` + `ax_arith_add` +
`ax_arith_mod` — the `get()` result carries Dyn evidence, so the following arithmetic dispatches
(llvm.ax:3752's evidence gate). Variants hand-built from the same emitted IR, same rt.ll link,
exit codes identical:

| trav variant | time | what it isolates |
|---|---|---|
| base | 0.45 | today |
| `ax_get`→`ax_list_get` declared `memory(read) nounwind willreturn` | 0.41 | the cold-path-split attribute win alone |
| full LTO (llvm-link merge + one `clang -O2`) | 0.37 | inlining the whole value model |
| split + typed arith (dispatcher → inline tag math) | **0.32** | **= the int-loop floor exactly** |
| typed arith + LTO | 0.30 | (C 0.25) |

| mm variant | time | |
|---|---|---|
| base | 0.07 | 3.5× C |
| split | 0.06 | |
| full LTO | 0.06 | |
| **split + LTO** | **0.04** | **2× C** |

Two readings. (1) **The decomposition:** of trav's 0.20 s gap to C, ~0.04 s is ax_get's
un-attributable opacity, ~0.09 s is arith *dispatch* on the Dyn path, ~0.07 s is the residual
call boundary. (2) **LTO alone is weaker than the split+typed lowering** (0.37 vs 0.32): inlining
the dispatcher does not erase its branches; typed lowering does. LTO's compile cost measured:
+0.30 s/build merged (it forfeits the G1 rt.o cache — warm 0.12 s → ~0.42 s). No lld on this box,
so `-flto` proper was simulated by `llvm-link-21` merge + single-module `-O2`, which is full LTO
by construction.

### 0.4 The dispatch tax (the artex-hyyi gate number)

loop.ll hand-edited so all four per-iteration ops go through the total `ax_arith_*` dispatcher:
**0.32 s → 0.54 s (+69%; 1.28× → 2.16× C)**. Per-call the dispatcher is cheap (~0.55 ns amortized)
but on a 3.2 ns/iteration loop it is ruinous. The hyyi census rung may close the fs_dyn gap **only
evidence-gated** — typed/fixnum-evidenced paths must keep the inline lowering; a blanket "route
direct Dyn paths through the dispatcher" regresses the campaign's floor benchmark. The measured
cost of dispatch *where it belongs* (the trav Dyn path) is the 0.09 s in §0.3 — real but honest.

### 0.5 Strings: where the 4.85× actually lives (probe + source reads)

- **The algorithm is O(n²) on both sides** (the C twin also re-mallocs+copies) — the ratio is the
  per-concat constant: `s + t` routes through `ax_arith_add` (llvm.ax:3752; string evidence
  fs_str, llvm.ax:141-150) to `ax_concat` (rt.ax:314-322) = **two mallocs (24 B header +
  buffer) + two memcopies per concat**, and the loop-invariant literal is **re-allocated every
  iteration** — `ll_str` emits `call @ax_str_new` at the literal's position, no interning
  (llvm.ax:1183-1196; rt.ax:307-312).
- **Interpolation is the same chain**: `"${a}${b}${c}"` desugars at parse to right-nested
  `concat` (istr_fold, parse.ax:875-878; ADR-0108) — N−1 intermediate allocations, no fusion.
  `join`/`repeat` in lib/std/str.ax:50-58,142-148 are the same O(n²) accumulate-by-concat.
- **The no-free discipline is the multiplier**: 20k concats leak 1.5 GB of dead intermediates
  (RSS measured). Under `AX_GC=1` the churn is collected and the benchmark runs **0.04 s — 15×
  faster than GC-off and 3× faster than the C twin** (glibc malloc/free vs the collector's
  cheap allocation + a hot 7 MB working set). GC across the rest of the set: loop 0.32→0.32,
  trav 0.45→0.41, **mm 0.07→0.12 (+71%)**, alloc100 0.44→0.49 — a targeted churn win, a real
  cost where data is live or float-boxed at edges.
- **The builder escape is already expressible in pure Artex**: `mem_alloc`/`mem_realloc`/
  `memcopy`/`store8` are user-callable intrinsics (is_mem_intrinsic, llvm.ax:507-515) and
  lib/std/net.ax:31-39 already uses them. A 20-line grow-in-place builder probe
  (/tmp/of-probes/sb.ax): 20k appends **sub-timer (0.00 s vs 0.63 s)**; 2M appends 0.11 s — O(n)
  where the concat spelling is O(n²)-unrunnable.

### 0.6 Allocation churn (corrected) and stack allocation (refuted for now)

At 100M pushes the churn ratio is **1.42×**, not 2.0× — because `ax_push` is already in-place
amortized doubling (cap×2 `mem_realloc`, rt.ax:489-503): a 100M build is ~26 reallocs + ~2N word
copies, no per-element allocation. There is no cheap 2× sitting here. The fr_fresh-guided
malloc→alloca idea was probed at the source level and **does not hold as spec'd**: fr_fresh
(llvm.ax:2583-2595) is a per-fn *replay-safety* under-approximation — user fns seed born-EMPTY,
`match` payloads are conservatively false, and escape-via-return is *accepted* (harmless for
replay, fatal for stackification). Driving alloca placement off it would need a real escape
analysis — new machinery, not exposure. File, don't build (this round).

### 0.7 Compiler speed, fresh attribution

- Warm small build **0.12 s** (G1 pin holding). autodiff (311 L): check 0.16, emit 0.11, build
  0.44 — of which clang-link 0.115 and the ADR-0142 check-fork's second front end ~0.16 (36%).
  `clang -O0` on the program IR halves the link (0.115→0.05) — a −0.06 s/unit fast-build knob.
- **The compiler-sized unit is the wall**: `ax check eval.ax` = **9.01 s, 10.9 GB**; parse+resolve
  ≈ 1.8 s of it (`ax doc` proxy), so **typeck/grade is ~80%** of check time (matches the
  artex-jzbq phase attribution for memory).
- **Re-checking the unchanged unit costs the identical 9.04 s.** No content-hash skip exists
  anywhere in the pipeline — the suite re-verifies unchanged compiler-sized units on every run.

### 0.8 Found while probing (the IR read + a crash)

The attribute rungs (F2b) are present in emitted declares (boxf/unboxf attributed, mm.ll:192-193)
and the F1a double channel is doing its job (inline `fmul double`/`fadd double`, mm.ll:507-508).
Remaining dumb-codegen observations: the loop-exit heap-list protocol (T6) persists (correct,
cold); a dead `$ld$` alloca/store pair per loop frame (mem2reg eats it); constant untag
`ashr i64 63, 1` left to clang (fine). Nothing new and load-bearing beyond §0.3/§0.5.

**A compiler crash, found and filed**: a statement-position `if` *without* `else` that assigns a
loop-carried var inside `while` segfaults the emitter (`ax check` passes; emit/build/run die,
exit 139). 8-line repro /tmp/of-probes/t10.ax; the `else`-carrying twin compiles. Likely the
F1a hz_fsh body-assignment scan or the loop-protocol carrier walk; filed as a bead — it gated
this brief's own builder probe.

---

## S — strings (4.85× → solved in the library, twice over)

**The fork:**
- **(a) A stdlib string builder** — `std::sb`: grow-in-place buffer over the mem floor ops
  (new/append/append_int/build), ~50 lines of pure Artex, zero compiler change; rewrite
  `join`/`repeat` over it. Measured: O(n²)→O(n), sub-timer at the benchmark scale. The `build`
  step materializes one `Str` via `ax_str_alloc`+`memcopy` (needs either a tiny `ax_str_of_buf`
  rt helper or `chr`-free byte access — one 6-line rt.ax addition at most).
- **(b) The GC synergy** — no code at all: `AX_GC=1` already turns concat churn from 4.85× C to
  0.31× C. The doctrine move: name the string benchmark a *GC benchmark*; document AX_GC=1 as
  the churn-shape answer; leave the AOT default off (mm pays +71% under GC — the tier-split
  default of ADR-0119 is measured-correct).
- **(c) Rope/chunked representation** — a value-model change (every Str consumer, both tiers,
  the seed's own strings). Honest cost: weeks, tier-parity risk, and (a)+(b) already cover the
  measured pain. File.
- **(d) Interpolation-chain fusion** (`"${a}${b}${c}"` → one sized alloc) — an emit change that
  saves N−1 intermediates per literal; real but second-order once (a) exists for hot paths and
  (b) collects the cold ones. File behind (a).
- **(e) Literal interning** (loop-invariant `ax_str_new` hoist/global cell) — measured minor next
  to the O(n²) copy; interacts with GC rooting. File.

**Recommendation: (a) + (b) together — one stdlib file plus one ADR paragraph.** (a) is the
biggest win-per-line in this brief and it is *pure Artex over existing floor ops* (the ADR-0068
doctrine made load-bearing: the runtime's own idiom, exported as a library). (b) is free and
already true. Both are obvious calls; the owner-worthy piece is only the doctrine sentence in (b)
— is `AX_GC=1` allowed to become the *recommended* spelling for churn-heavy programs?

## C — the container tax (the ax_get split, evidence-gated, then LTO as a mode)

**The fork:**
- **(a) The cold-path split** — hoist `ax_list_get`'s body (rt.ax:260-263 — alloc-free,
  print-free: len load, two-sided bounds test, one indexed load) behind a declared
  `memory(read) nounwind willreturn` leaf; keep the tag dispatch + the Str-death arm
  (rt.ax:268-278, the ADR-0128 loudness) in cold `ax_get`. Emit the fast call **gated on the
  existing list evidence** (`$fsh`=3, fs_list llvm.ax:168-177 — computed today, consumed only by
  arith). Simulated: trav −0.04 s, mm −0.01 s alone; it is also the *precondition* for the LTO
  and typed-arith wins to stack. Honest limit: bare-`Dyn` receivers keep the slow path
  (llvm.ax:158-160's honest gap) — this is the same evidence boundary hyyi lives on.
- **(b) Typed arith on evidenced paths** (the other 0.09 s of trav): where *both* operands carry
  int evidence through a `get`-fed chain, keep the inline tag math instead of dispatching. This
  is hyyi's fix direction run in the profitable direction — and §0.4 is the guardrail number
  (+69% if gated wrong).
- **(c) LTO as an opt-in release mode** (`ax build --lto` or AX_LTO=1): llvm-link the program
  module with rt.ll and compile once. Measured: mm split+LTO 0.04 s (2× C), trav −0.09 s from
  base; cost +0.30 s/build (the G1 cache is forfeited by construction — this is a *mode*, never
  the default; ThinLTO reconciliation still blocked on lld availability).
- **(d) Typed integer containers** — the pack lane's unboxed storage is f32-only (load_f32 /
  arrf_at emit direct GEP+load, llvm.ax:665-740; no i32/i64 twin exists). An `arri_at`/int-buffer
  twin would give typed integer code the direct-load path wholesale. Medium emit+interp-twin
  cost; benefits the same shapes (a) covers, but without the evidence fragility. Assess after (a).

**Recommendation: (a) now (small, sound, unlocks stacking), (b) inside the hyyi census rung with
§0.4 as its pin, (c) as a cheap mode flag, (d) assess.** The owner-worthy call in (c): does a
build mode that abandons the rt.o cache deserve surface area? (a)/(b) are obvious.

## J — the dynamic tier (the honest F5 answer: fix the JIT's loop blindness first)

The interp is ~5,000–19,000× (§0.2); the JIT already erases it for *functions* but not *loops*
(the `$`-name rejection, eval.ax:961). **The fork:**
- **(a) Admit `$loop$` helpers to the scalar set** — they are compiler-generated, arity-bounded,
  and scalar-classifiable like any fn; the blocker is only the name gate (plus marshaling arity:
  call3's ≤3-arg shape vs multi-carry loops — the real work item). This single change moves the
  interp story from "5,000× unless your hot code is a named recursion" to "5,000× cold, native
  after warmup" for the dominant loop shape.
- **(b) Default-on JIT** (the original F5): with (a) landed, the default-on question is sharp:
  cold cost measured 0.17 s (one clang -shared), warm ~0; the risk surface is the scalar-set
  classifier, already conservative. Without (a), default-on buys half a story.
- **(c) Interp micro-optimization** (env lookup, the 16 µs/iter): file — the JIT is the answer
  the architecture already chose (ADR-0022/0100).

**Recommendation: (a) then (b) as a measured default-on experiment — in that order.** (a) is the
frontier's second-biggest win-per-cost; (b) is the owner-worthy default flip (it changes what
`ax test`/the REPL *do* on hot code — warmup pauses, /tmp .so writes).

## K — compiler speed (the incremental rung)

**The fork:**
- **(a) Content-hash check-skip** — hash (resolved unit source + compiler build) → skip
  re-verification of unchanged units. Measured motivation: 9.04 s per unchanged compiler-sized
  re-check; the suite pays it every run on every untouched unit (the G2 wall's residual is
  mostly this). Cache safety is by construction (a compiler edit changes the key → full run).
- **(b) `-O0` fast-build mode** for the program IR only (rt.o stays -O2 cached): −0.06 s on a
  medium unit, more on big emitted modules; a debug-loop knob (`AX_FAST=1`), not a default.
- **(c) The double front-end** (0.16 s of a 0.44 s medium build): belongs to artex-jzbq's
  memory arbitration (ADR-0144 already defers it) — reference, don't re-decide.
- **(d) Typeck/grade time** (~80% of a compiler-sized check, 9 s wall): the real long pole, and
  exactly artex-jzbq's L-ladder territory (time and space share the phase). Name the collision;
  measure per-phase *time* instrumentation as a jzbq sibling probe (AX_PHASE_MEM exists,
  llvm.ax:4453; an AX_PHASE_TIME twin is a ~20-line slice) before proposing anything.

**Recommendation: (a) is the rung — it converts G2's 167 s wall into "proportional to what
changed"; (b) is a free knob; (d) starts with the instrumentation twin, not an optimization.**

---

## The ladder (ranked by measured-win-per-cost)

1. **S(a) — the stdlib string builder** (pure lib, ~50 lines + a 6-line rt str-materialize
   helper). Measured: 0.63 s → ~0.00 s on the benchmark; O(n²)→O(n) for every builder-shaped
   program; `join`/`repeat` ride free. Pin: the sb probe's number from a `std::sb` spelling;
   suite green; both tiers agree.
2. **J(a) — JIT loop admission** (`js_call_ok` + the call-shape work for loop carries).
   Measured gap: 16 s→expected ~0.2 s cold on loop 1M (the fib precedent: 25.25→0.17). Pin:
   loop 1M under AX_JIT=1 within ~2× of native after warmup.
3. **S(b) — the GC-synergy doctrine note** (zero code): AX_GC=1 documented as the churn answer;
   the string row's 0.31× C published. Pin: none needed — measured here.
4. **C(a) — the ax_get cold-path split, evidence-gated** (rt.ax split + one emit arm). Measured
   (simulated): trav 0.45→0.41 alone, →0.32 stacked with (5); mm →0.06. Pin: the hand-edit
   numbers reproduced by the real emitter; the Str-death loudness pin stays (ADR-0128).
5. **C(b) — typed arith on evidenced Dyn chains** (inside the artex-hyyi census rung). Measured
   bound: +0.09 s of trav is dispatch; the +69% blanket number is the regression pin.
6. **K(a) — content-hash check-skip** (driver-level). Measured motivation: 9.04 s per unchanged
   big-unit re-check. Pin: an untouched suite re-run's check share ~0; a compiler edit still
   forces the full run.
7. **C(c) — `--lto` release mode** (flag + link path). Measured: mm 0.04 s (2× C) at +0.30 s
   build. Pin: byte-identical program behavior; the default path untouched (G1 preserved).
8. **K(b) — `-O0` fast-build knob.** −0.06 s/medium unit; trivial.
9. **J(b) — default-on JIT** (owner walkthrough after 2 lands and soaks).
10. **File, don't build:** rope/chunked Str (value-model surgery; S(a)+S(b) cover the measured
    pain); interpolation fusion + literal interning (second-order after S(a)); fr_fresh
    stackification (the analysis is a replay fact, not an escape fact — §0.6); interp
    micro-optimization (the JIT is the chosen answer); free()-insertion for dead intermediates
    (the GC *is* this, measured); ThinLTO (no lld on the floor toolchain — revisit when the
    toolchain story does); alloc-churn work generally (1.42× corrected — the realloc-doubling
    push is already right).

**Crossing beads:** artex-hyyi (rungs 4/5 supply its gate number: evidence-gated or nothing);
artex-jzbq (K(d)'s phase-time twin; the K(c) double-parse stays theirs); the t10.ax emitter
crash (new bead, P1 — a silent-crash on a legal shape, and it blocks builder-style code).

---

## §-for-the-critic — what to fire at

1. **[measured] The interp multiple (~5,000–19,000×).** Re-fire: confirm `interp-run` runs the
   tree-walker (not a partial native path) — the fib(25)→fib(30) 10.5×-for-11×-work scaling is
   the current evidence compile time is subtracted-safe. Try fib(32) to pin the constant; check
   whether the 16 µs/iter is env-map lookup (a profile would name the interp's own hot fn).
2. **[measured] The JIT loop-blindness claim.** The mechanism cite is eval.ax:961; the measured
   fact is loop 1M unchanged under AX_JIT=1 with a fresh cache dir. Fire: is the arity/marshal
   limit (call3 ≤3 args) the *real* blocker for multi-carry loops, making J(a) bigger than a
   name-gate fix? Read jt_ok_ty and the install path; the brief costs J(a) as "the name gate +
   the call-shape work" — verify the second term isn't the iceberg. (F1a's amendment notes
   jt_ok_ty rejects "f64" rows — float loops stay interp even after J(a); say so honestly.)
3. **[measured] The GC string result (0.04 s, beats C).** Suspicious by size. Verified: same
   output (len=160000), 5-rep stable, RSS 1.5 GB→7 MB. Fire: is the win the collector's cheap
   allocation path or the small working set (cache effects)? Run with AX_GC_THRESHOLD variants;
   confirm the C twin isn't handicapped (it free()s per iteration — glibc fastbins should be
   competitive; maybe the 1.5 GB no-free heap's page-faulting is the real GC-off cost — measure
   minor faults both ways). Also fire at the mm +71% GC cost — is it boxf churn at edges, and
   does it shrink post-F1b?
4. **[measured] The trav decomposition (0.04 attr / 0.09 dispatch / 0.07 boundary).** The
   variants are hand-edited IR — the emitter's real output may differ (evidence gating may not
   cover the probe's exact shape). Fire: check `$fsh` list evidence actually reaches the trav
   `get` site (the receiver is a while-carried var — does hz_loop's slot-4 record list-shape, or
   does the carry erase it the way it erased float-ness pre-F1a? If erased, C(a) needs the same
   hz-scan strengthening F1a got, and its cost goes up).
5. **[measured] The dispatcher +69%.** The hand-edit routed *all four* ops through the
   dispatcher including the induction increment — the worst case. The hyyi fix would dispatch
   only genuinely-Dyn ops. Fire: a variant dispatching only the `sum` chain (2 ops) to bound the
   realistic regression; and confirm ax_arith_add's fixnum fast arm is branch-predictable (the
   +69% smells like call overhead, not misprediction — a perf-counter run would split it).
6. **[measured] alloc churn corrected to 1.42×.** Re-fire at 1B if RAM allows; confirm the C
   twin's realloc pattern matches (both double; both memcpy on move).
7. **The S(a) builder's Str materialization.** The probe returns a length, not a Str — building
   the final Str needs `ax_str_alloc`+copy exposed to the stdlib (or byte-wise `chr`/concat,
   which reintroduces O(n)·alloc). Fire at the claimed "6-line rt helper": is `ax_str_alloc`
   callable from stdlib .ax today (it's an rt.ax fn — do rt symbols resolve for user units the
   way mem intrinsics do?), or does S(a) actually need an emit change? This decides whether
   rung 1 is truly zero-compiler-change.
8. **The K(a) hash key.** "Resolved unit source + compiler build" — the resolve step itself
   costs part of the 9 s; hashing the *resolved* source means paying resolve to decide to skip.
   Fire: hash the file bytes + transitive use-graph mtimes instead, or the skip saves less than
   claimed. And name where the cache lives (target/native, per the G1 precedent).
9. **The t10 crash.** Bisect before the builder rung: if it is the hz_fsh assignment scan, F1a
   has a latent shape bug beyond this repro (stmt-if-no-else with *any* carried assignment);
   check whether the suite simply never exercises the shape (why 90 units stayed green).
10. **The ladder's order.** S(a) over J(a) rests on "one stdlib file beats an eval.ax change" —
    if critic-2 finds J(a) is only the name gate, J(a) may be *cheaper* than S(a) and the top
    two swap. The measured wins (0.63→0.00 vs 16→0.2) are the same order; cost decides.

**Probes to extend:** a real `std::sb` spelling once §7 is answered; the `$fsh`-reachability
check of §4; the 2-op dispatcher variant of §5; minor-fault counts for §3; fib(32) interp for §1.

---

## CRITIQUE FOLD (2026-08-30, the adversarial critic — re-fired in /tmp/of-critic/; THE FOLD BINDS)

Priorities 1/2/3/4/5/8 CONFIRMED; the ladder HOLDS unreordered. The bindings:

- **The GC string inversion is real and its MECHANISM is now doctrine-safe**: still
  O(n²) on all three configs (scaling proven across N); the win is CACHE RESIDENCY +
  bump-alloc (a hot 7MB working set, no per-iteration free) vs a 1.5GB cold-heap
  thrash — NOT "the collector enables reuse." The C comparator is the GOOD C
  (with-free, 0.13s/1.9MB); Artex-GC beats it 3×. Correctness checksum-proven (187
  both configs). NOTE: AX_GC is a BUILD-TIME link — the doctrine note must say
  `AX_GC=1 ax build`, not a runtime toggle.
- **The interp number stands** (loop1m 15.88s, fib30 25.08s — a genuine tree-walker,
  the real dynamic pole). **The JIT loop-blindness confirmed** (the cache dir stays
  EMPTY on loop1m; js_call_ok eval.ax:960 rejects $-names) — and **J(a) is MORE than
  a gate flip**: multi-carry marshaling (call3 ≤3 args) AND structurally INT-ONLY —
  jt_ok_ty (eval.ax:1012) rejects F64 rows, so **F1a's float loops can never JIT:
  the unboxed-double speedup is AOT-only**, said honestly in the ADR. (Re-fire trap
  recorded: AX_JIT_DIR must pre-exist or the JIT silently no-ops — a false-negative
  hazard.)
- **The decompositions are semantically honest** (exit codes identical per family) —
  and **C(a) is CHEAPER than billed**: rt is ALREADY split (ax_list_get exists,
  bounds-checked; the Str-death loudness lives only in ax_get) — the slice is
  evidence-gating receivers, not restructuring rt.
- **The +69% is the blanket WORST-CASE guardrail** (all 5 ops incl. the induction
  variable) — the narrow 2-op variant stays unmeasured; hyyi's design measures it
  first.
- **Alloc 1.42× confirmed** (the 2.0× was 10M-rep timer noise; the C twin uses the
  same realloc-doubling — fair).
- **x7d9 RE-TIERED**: `ax check` ALSO segfaults (139, deterministic, 1GB-stack-proof
  → OOB deref, not overflow); fmt passes but doc/spec/check crash → a post-parse
  shared front-end pass. It is the SAME family as the completeness fold's
  re-characterization (unguarded token-array reads), NOT an emit-tier fault — the
  bead is corrected.
- **S(a) confirmed zero-compiler-change** (all mem intrinsics user-callable —
  is_mem_intrinsic llvm.ax:507; the sb probe 2M chars 0.11s); **K(a)'s hash key
  corrected**: raw file bytes + transitive-dep bytes + compiler-build-id (the G1
  cache precedent), not "resolved source". **fr_fresh stackification stays
  permanently dead** (fresh-RETURNING is an escape — opposite sign to escape
  analysis; an alloca there is a use-after-return miscompile).

---

## DECIDED (owner walkthrough, 2026-08-30 — ADR-0150)

The ladder signed as folded: S(a) builder → J(a) INT-ONLY JIT loop admission (the
F1a float conflict recorded honestly — AOT-only until the jt_ok_ty row widens, a
separate filed rung) → S(b) doctrine note → C(a) evidence-gated split → C(b)/hyyi
narrow-measured-first → K(a) hash-skip (raw-bytes+deps+build-id key) → C(c)/K(b)/
J(b). fr_fresh stackification permanently dead.
