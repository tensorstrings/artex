<!-- fable-5 · 2026-08-30 · context: the owner's "continuing to expand optimizations
     across the language" — the frontier past ADR-0144's landed core (epic artex-hsa6).
     Produced by docs/design/optimization-frontier-options.md and one adversarial
     critic (the fold binds): the GC string inversion CONFIRMED with the mechanism
     doctrine-safe (still O(n²); cache residency + bump-alloc; beats the GOOD
     with-free C 3×; checksum-proven; AX_GC is a BUILD-time link); the honest interp
     number (~5,000–19,000× native — a genuine tree-walker) and the JIT's loop
     blindness (js_call_ok rejects $-names; the cache dir stays empty on hot loops);
     the F1a/JIT float conflict REAL (jt_ok_ty rejects F64 — unboxed-double wins are
     AOT-only until a separate rung); C(a) cheaper than billed (rt already split —
     ax_list_get exists bounds-checked; the Str-death loudness lives only in ax_get);
     the +69% dispatch figure is the blanket WORST-CASE pin (the narrow variant
     unmeasured — hyyi measures first); alloc corrected to 1.42×; fr_fresh
     stackification PERMANENTLY dead (fresh-returning IS an escape); x7d9 re-tiered
     into the 3lrk parse family. Ladder owner-signed 2026-08-30. -->
---
status: accepted
date: 2026-08-30
bead: artex-hsa6 (epic); artex-hyyi (the dispatch rung, pinned by the +69% guardrail);
  the rung beads filed on dispatch
---

# ADR-0150 — The optimization frontier: strings, the JIT gate, the container tax, and the check-skip

## Context

ADR-0144 landed parity for scalar ints and pure floats. The frontier brief measured
what remains: strings 4.85× C (but 0.31× — beating good C — under the GC link),
traversal 1.80×, alloc 1.42×, mm 3.5× (2× with split+LTO), the dynamic tier at
~5,000–19,000× native because the JIT never admits `$loop$` helpers, and a 9s
unchanged-unit re-check with no hash skip.

## Decision (the ladder, signed as folded — win-per-cost order)

1. **S(a) — the stdlib string builder**: pure .ax over the user-callable mem floor
   (is_mem_intrinsic — zero compiler change; the sb probe: 2M chars 0.11s).
   O(n²) concat → O(n) building for everyone, both GC configs.
2. **J(a) — JIT loop admission, INT-ONLY, honest scope**: admit `$loop$` helpers
   (the name gate) + multi-carry marshaling (call3 ≤3 args). Expected: hot dynamic
   loops 16s → ~0.2s cold. RECORDED HONESTLY: jt_ok_ty rejects F64, so float loops
   stay interp on the dynamic tier (F1a's win is AOT-only); widening the JIT type
   row is a separate filed rung, not smuggled in.
3. **S(b) — the GC doctrine note (zero code)**: publish the string-workload guidance
   (`AX_GC=1 ax build` — a LINK choice; the mechanism: cache residency, not
   asymptotics) in the perf docs.
4. **C(a) — the ax_get cold-path split, evidence-gated**: rt is already split —
   the slice is gating receivers (Str receivers keep the loud ADR-0128 death path);
   trav 0.46→0.41, stacking toward the 0.32 int floor with the typed-arith rung.
5. **C(b) — typed arith on Dyn chains**: inside artex-hyyi's rung; the +69% blanket
   figure is the regression pin; the narrow variant is MEASURED FIRST.
6. **K(a) — the content-hash check-skip**: key = raw file bytes + transitive-dep
   bytes + compiler-build-id (the G1 cache precedent), cached in target/native;
   kills the ~9s unchanged-unit re-verify.
7. **C(c) — a `--lto` build mode** (mm 2× C at +0.30s/build); **K(b)** an `-O0`
   fast-build knob; **J(b)** default-on JIT (after J(a) proves the tier).
8. **File-don't-build**: rope; fr_fresh stackification (PERMANENTLY dead — the
   critic proved fresh-returning is an escape, an alloca there is use-after-return);
   free-insertion (the GC IS this); ThinLTO (no lld).

## Consequences

- The dynamic tier stops being four orders of magnitude off for hot int loops —
  the exploration experience transforms at J(a)'s cost.
- The string story becomes a documented STRENGTH (builder + the GC link guidance).
- The JIT float-row widening is the named bridge between F1a and the dynamic tier —
  filed for a future rung with the jt_ok_ty/slot-4 interaction called out.
- NOT done here: the JIT F64 row; SIMD; distributed perf; the interp itself
  (the JIT is the answer to interp speed, not interp micro-optimization).
  *Superseded on this point by [ADR-0198](0198-a-prepared-evaluator-over-native-values.md): the
  interpreter itself is now a prepared evaluator over native values.*

## Execution ledger

- S(a) (string builder): **landed** — `lib/std/sb.ax` (bead artex-xchh), pure Artex over the mem
  floor, **zero compiler change** confirmed (no rt helper, no re-bless needed). API:
  `sb_new`/`sb_push`/`sb_push_i64`/`sb_push_char`/`sb_len`/`sb_build` (+ `sb_join`/`str_repeat`).
  `sb_build` is **O(1) zero-copy** — the handle is a real `{tag@0=1, len@8, bytes@16, cap@24}` Str
  cell over-allocated to 32 B, returned in place. GC-correct on both configs: under `AX_GC=1` the
  tag-1 mark arm (`rt.ax::ax_gc_mark_cell` → `ax_gc_mark_bytes`) marks the buffer opaquely exactly
  as a native Str's, and the private cap@24 word is never read. Byte-exact vs the concat chain
  (len + rolling checksum, UTF-8 multibyte) under AX_GC=0 **and** AX_GC=1 builds. Pins (this box,
  AOT default): concat O(n²) 20k/40k/80k = `0.07/0.29/1.19 s`; builder O(n) 1M/2M/4M =
  `0.04/0.08/0.16 s`, 20k sub-timer (`<0.01 s`), 2M = `0.08 s`. NATIVE-TIER (mem floor is AOT-only;
  interp-run rejects it — same class as `std::net`/`std::wire`); the concat-chain reference is
  byte-identical across both tiers, so the canonical output agrees. Suite unit
  `compiler/selfhost/tests/sb_tests.ax` (6 tests, native via `ax test`, green).
- J(a) (JIT loop admission): **landed** (bead artex-hsa6.1) — the slice was MORE than the name gate,
  as the critic priced: (1) `js_call_ok`/`jit_cand_go` exempt `$loop$` names; (2) helper rows are
  ptypes-"Dyn"/ret-"" (never jt_row_ok-admissible), so a dedicated INT-ONLY gate classifies the body
  (no Str literal, no string builtin, callees int-returning — the statically-unknown return is then
  int by construction; an "f64" ptype refuses: the mk35 unboxed-double ABI would MISMATCH call6's
  i64 shape, not just misoptimize); (3) the m≥2 carrier exit (`push(push(list(),s0)..)`) is
  recognized, its slot count rides `$jit:lm`, and the returned rt list cell marshals back as
  `AVList(AVInt..)` via the jd_dyn type-erasure — multi-carry loops (the dominant while shape:
  accumulator + cursor) tier up, not just scalars; (4) **the warmup finding**: a loop's iterations
  run inside eval_tce's self-tail frame and never re-enter dispatch — the entry-call count stops at
  1 forever, so `$loop$` helpers warm at their FIRST entry and dispatch re-enters after install
  (without that the triggering 1M-iteration call would run interpreted and the cold win is lost);
  (5) **`-O2` on the JIT clang line is load-bearing** — the emitter has no musttail; self-tail-call
  elimination was clang -O2's all along (AOT links -O2), and at -O0 a 1M-iteration helper SIGSEGVs
  the stack — latent since wk0.11, unexposed because fib is depth-30 tree recursion; loops were the
  first deep-tail shape through jit.ax. Honest refusals hold: Str-state, float ("f64"), and
  break/continue (ATry/@op) loops classify OUT and interpret to the same answer — and a refused
  program never even shells clang (install only fires on an admitted entry). Pins (this box):
  loop 1M 13.81s interp → **0.103s cold** (target was ~0.2s), 10M >120s → 0.103s (answer
  AOT-verified), 100M warm 0.303s vs native 0.267s = **1.13×** (pin was ~2×); differential battery
  (while/for/nested/str/float/bc) all tree-walk-identical; jit_tier_tests 9/9 (4 new: carrier,
  scalar-for, Str refusal, bc refusal). Tower caveat: a carrier result joins the documented
  Str-RESULT eval_io limitation (int returns tower-marshal; carriers die loudly there — the
  compiled tier is the real tier). Follow-ups filed on the bead: nested outer helpers stay interp
  (the `get` rebinds of an inner m≥2 carrier); arity>6 helpers stay interp (call6's register shape).
- S(b) (the doctrine note): **published** — the `AX_GC=1 ax build` string-workload guidance
  (build-time link; mechanism = cache residency + bump-alloc, not asymptotics; still O(n²) for
  naive concat; the builder is the O(n) answer) in `docs/style-guide.md` ("Building strings").
- C(a) (the split): —
- K(a) (the check-skip): —
