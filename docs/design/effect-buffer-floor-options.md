<!-- fable-5 · 2026-08-17 · context: bead artex-vrdb (effect regions over the f32 buffer
     floor), claimed this session. Produced at HEAD fe74339 (tree clean). Unlike the
     evidence-passing brief, PROBES WERE RUN — /tmp/vrdb-probes/p0..p5, results in §1;
     source-reading claims are anchored file:line at this HEAD and marked [source] where
     no probe exercises them (those are the critic's targets, §5). The bead predates
     ADR-0133 and its framing is now PARTIALLY STALE — §1 re-draws the cliff. -->

# Effect regions over the f32 buffer floor — the options brief (bead `artex-vrdb`)

*A pre-ADR decision brief. Sibling of `evidence-passing-options.md` and
`methods-dispatch-options.md`; input to the probe-based critic pass and then the owner's
1-by-1 fork walkthrough. The charter: `artex-vrdb` — an effect region whose body touches
`mem_alloc`/`load_f32`/`store_f32` can neither compile away nor degrade honestly. Two
epics wait on it: tizg (effect-spelled error paths for the linalg pack — the std/vec
header's recorded S1 finding) and 3pai S5 (the native vec-backed statevector simulator).
The DL-framework beeline (2026-08-17 handoff) puts it FIRST: vrdb → tizg design → T6.*

**Motivation, two sentences.** The numerics floor (raw f32 buffers, ADR-0050/0051) and
the effect system (the language's keystone) are today mutually exclusive: any effect
region whose dynamic extent touches a buffer intrinsic falls off the native tier into an
interpreter that does not implement the intrinsics at all — loud per-call errors, then
`AVInt(0)` garbage (eval.ax:1027-1032), then a **plausible-wrong process exit code**
(probes p3/p4: exit 0 where the true answers are 32 and 255). A DL framework whose error
surface, device placement, and AD are all handlers cannot stand on that.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the interpreter buffer floor (the honest-degrade
half); F2 — abort regions over buffers (the std/vec error-surface shape: lexical widening
and/or the cross-fn remainder question); F3 — the replay driver over buffers (the ms/AD
shape: replay-soundness line); F4 — std/vec's error surface migration once F2 lands;
F5 — scope vs the two waiting epics (what each actually needs).

**Already made, and this brief conforms to it:**
- **Silent wrong > honest degrade is the standing doctrine** — the degrade ladder must
  never lie (ADR-0085; re-affirmed by artex-jgnj). Note §1's finding that TODAY it lies
  at the exit-code level for this intrinsic family.
- **ADR-0133 rung 1 is landed**: all-tail one-shot handler shapes compile to direct
  clause calls with NO drivability gate on the body (`ll_with` llvm.ax:2442-2444 →
  `ll_with_oneshot`). This CLOSED part of the bead's cliff — probe p1.
- **There is no native `ax_eff` runtime** — the "runtime prompt" IR is a marker meaning
  "interpret this unit" (probe: linking p4's IR against rt.ll dies with `undefined
  reference to ax_eff_push`; the symbols exist only as declarations in llvm.ax). The
  classifier (`ir_uses_runtime_effects` llvm.ax:4092) and whole-unit demotion are
  therefore MANDATORY for any shape past the compile-away gates, not over-conservatism.
  Making shapes native = widening the compile-away gates, full stop.
- **Mem intrinsics are native-only inline LLVM** (`is_mem_intrinsic` llvm.ax:428-436,
  `ll_mem` llvm.ax:444+); the interpreter's builtin surface (`is_builtin` eval.ax:308)
  does not contain them, and `ms_builtin_pure` (llvm.ax:2071) allowlists off
  `is_builtin` — so no gate can currently pass them even by accident.

**Deferred, explicitly:** the unsafe-layer refinement story for the intrinsics
(artex-ypp.5); Enzyme/extern kernel regions (ADR-0132's seam — L0 of the DL frame);
effect-region *placement* semantics (`with GPU {}` — the L3 design, not this bead).

---

## 1. The cliff as measured TODAY (probes, 2026-08-17, HEAD fe74339)

| probe | shape | result | verdict |
|---|---|---|---|
| p0 | intrinsics, no effects | native, exit 3 (correct) | baseline holds |
| p1 | **tail-resumptive `with`** over intrinsics | **NATIVE, exit 7 (correct)**, zero surviving `ax_eff` calls | **cliff CLOSED here by ADR-0133** |
| p2 | `try`/abort, cross-fn body over intrinsics | demote; loud unknown-fn × 4; exit 255 (coincidentally right — the garbage was discarded by the abort path) | broken |
| p3 | `try` over real `std/vec` `vdot` (typed Vec surface) | demote; unknown-fn flood (incl. `isfix` from the coercion kernel); **exit 0, true answer 32** | **plausible-wrong exit** |
| p4 | `try`/abort, fully LEXICAL body over intrinsics | demote; loud; **exit 0, true answer 255** | broken even lexically |
| p5 | non-tail resume (`resume(2) + 1`) over intrinsics | demote; loud; exit 1, true answer 8 [was misprinted 9 — V1 gate-holder's differential check; see ADR-0135 ledger] | broken (ms shape) |

Re-drawn: the bead's one cliff is now **three smaller cliffs**, and they are different
problems with different soundness profiles:

- **C1 — the abort cliff** (p2/p3/p4): `try_lexical_ok` accepts ONLY effect-op calls
  (llvm.ax:2819 — any intrinsic/builtin/user call → false), and the cross-fn fallback
  runs through `ms_drivable`, which rejects the intrinsics (`ms_drivable_call`
  llvm.ax:2082-2099). This is the shape tizg needs (std/vec's `performs vec_fail`).
- **C2 — the replay cliff** (p5): non-tail/multi-shot regions ride the ms driver, whose
  gate rejects intrinsics — and here the rejection is partly LOAD-BEARING (§3-R3): the
  driver REPLAYS the body, and replaying a read-modify-write store double-applies.
- **C3 — the degrade cliff** (all demoted probes): the interpreter has no buffer floor,
  yields `AVInt(0)` per intrinsic call (eval.ax:1031), and the program continues to a
  plausible-wrong exit code. Loud on stderr, lying at the exit code — the ladder's
  honesty doctrine is already breached for this family, independent of C1/C2.

**Immediate consequence for the epics:** 3pai S5's simulator, if its handlers are
all-tail one-shot (gate application by resumption is), may ALREADY be native-viable via
ADR-0133 — p1 is exactly that shape in miniature. tizg's error surface needs C1. T6's
AD-over-tensors needs C2's line drawn (the AD driver IS the ms machinery).

---

## 2. Anatomy (where each decision bites, file:line)

- `ll_with` llvm.ax:2442-2446: oneshot → **no body gate** (p1's path) | `ll_ms_ok` →
  driver | else runtime marker.
- `ll_try` llvm.ax:2913-2917: `try_lexical_ok` → compile-away `br` (remainder truly
  skipped) | `ms_drivable` → `ll_try_abort_xfn` (abort cell, llvm.ax:2864-2905) | else
  runtime marker.
- `ll_try_abort_xfn`'s documented model [source, critic target]: "the remainder past an
  abort ran with a placeholder and is discarded" (llvm.ax:2862-2863, restated 2170-2171)
  — i.e. post-abort code EXECUTES with placeholder values; only the region's VALUE is
  discarded. Discarding is sound for pure remainders; a `store_f32`/`store64` in the
  remainder would write placeholder-derived values through a real (or placeholder-derived
  — `inttoptr` garbage) pointer: heap corruption or segfault, not just a wrong value.
- `ms_drivable_call` llvm.ax:2082-2099: allowlist = bound closures, effect ops, user fns
  (recursively), `@dok:` wrappers, `ms_builtin_pure`. The intrinsics fall to the final
  `false`.
- Demotion: `ir_uses_runtime_effects` llvm.ax:4092 → `interp_child` (llvm.ax:4901-4903);
  granularity is the WHOLE UNIT.
- Interpreter unknown-fn: eval.ax:1026-1032 — loud print, yield `AVInt(0)`, continue.

---

## 3. The routes

**R1 — the interpreter buffer floor (fixes C3, the honest-degrade half).** Teach
`eval_builtin` the mem-intrinsic family. The interpreter is itself native Artex compiled
by axc — inside eval.ax, `mem_alloc`/`load_f32`/`store_f32` are ordinary native
intrinsics, so the implementation is a direct passthrough (unwrap `AVInt`/float AVs, call
the intrinsic, rewrap). ~15 lines per intrinsic family in `eval_builtin`'s dispatch, plus
`is_builtin` or a sibling `is_mem_builtin` predicate (NOT `is_builtin` itself if we want
`ms_builtin_pure`'s replay-allowlist untouched — that predicate feeds the native driver
gate, and stores must NOT become replay-safe by side effect of this fix. Safest: a
separate predicate consulted alongside `is_builtin` in eval dispatch only).
  - Payoff: EVERY demoted shape over buffers becomes slow-but-correct, including shapes
    no gate will ever accept, including future ones. The ladder stops lying (C3 dies).
    p2-p5 all produce true answers interpreted.
  - Cost: none to the native tier; the value-model bridge (boxed-f64 ↔ raw f32) already
    exists natively inside the interpreter's own compiled body.
  - Risk: interpreted replay of stores has the same double-apply semantics as native
    would (artex-cvgn territory) — but that is a shared cross-tier semantic question for
    C2, not a reason to withhold existence. Flag, don't block.

**R2 — the abort cliff (fixes C1, the tizg blocker).** Two independent rungs:
  - **R2a — widen `try_lexical_ok`**: accept calls to `is_mem_intrinsic` fns (and
    plausibly `ms_builtin_pure` builtins) whose args are lexically ok. Soundness: the
    lexical compile-away `br`s to the exit at the perform site — no remainder executes —
    and an intrinsic can neither perform nor abort. This is small and, on the source
    reading, unconditionally sound. Fixes p4-shaped code.
  - **R2b — the cross-fn abort shape** (what std/vec ACTUALLY is — vec ops are fns):
    accepting intrinsics into `ms_drivable` *for the abort path only* is NOT sound under
    the placeholder-remainder model (§2): a store after the aborting call runs with
    placeholders. The sound version requires killing the remainder: check the abort flag
    after each `$ab`-threaded call and `br` to the region exit when set (the abort cell
    plumbing already exists — `ll_call_ab`/`ab_variant` llvm.ax:2020-2047; the check is
    a compare + branch per threaded call site). Then intrinsic acceptance rides free
    (post-abort nothing executes, mutation indistinguishable from normal execution).
    Alternative half-measure: accept LOADS only cross-fn (a discarded load of a real
    buffer is harmless; placeholder-derived load address can still segfault — so no,
    even loads want the remainder killed first, or an arg-position discipline). The
    remainder-kill is the honest fix and plausibly a PERFORMANCE fix too (today's
    placeholder remainder burns real work).
    [Design-limit note: if the remainder-kill turns out to conflict with the frontier
    /driver interaction (a driven op inside a try inside a driver body, llvm.ax:2167-
    2172), that is a stop-hatch to report, not improvise past — jgnj precedent.]
  - Split option: R2a now (small, sound), R2b as its own slice with the remainder-kill.

**R3 — the replay cliff (C2: draw the line, don't erase it).** The ms driver re-runs the
body per resume; mutation visible across replays breaks replay-transparency (the exact
reason `push`/`insert` are excluded, llvm.ax:2062-2071). For buffers:
  - Stores to a buffer allocated OUTSIDE the region: unsound to replay (read-modify-write
    double-applies). Must stay rejected in v1.
  - A buffer born INSIDE the replayed body (`mem_alloc` then stores into it): fresh cell
    per replay, observationally transparent — the `concat`/fresh-allocation precedent.
    But proving "born inside" is an escape/region analysis the gate doesn't have; v1
    posture options: (a) keep rejecting everything (status quo for C2; T6 waits or uses
    fresh-per-replay discipline unproven), (b) accept `mem_alloc`+loads only and keep
    stores out (loads of outer buffers are deterministic given replayed writes are
    barred), (c) the full region-local analysis (heavy; smells like the capability-object
    rung's territory — the grade-carried escape annotation udct §8.4 already names).
    Recommendation lands in §4. NOTE: whatever line is drawn here also bounds what T6's
    tensor-AD driver can drive natively — this fork is really "what does T6 stand on".

**R4 — std/vec's error surface (the payoff slice).** Once R2 lands: migrate the std/vec
error paths from print+nan poison to `performs vec_fail` (the ADR-0091 declared-Failure
posture the header says it wants, vec.ax:28-40), keeping nan for the ops where poison IS
the numeric answer (`vsqrt` of negative). Acceptance: a `try { vget(v, 9) } handle` unit
runs NATIVE with the right answer — the recorded S1 finding reversed. This is the tizg
handshake and the natural close-out demo of the bead.

**Explicitly NOT proposed:** building a native `ax_eff` runtime (a separate epic-sized
lane, and ADR-0133's direction is to compile regions away, not to build a heavier
runtime); auto-widening `is_builtin` (would silently change the replay allowlist).

---

## 4. Proposed shape (the beeline, for the walkthrough)

Slice order, each gated (rebuild-native + ax-test + re-bless):

1. **V1 — R1, the interpreter floor** (C3 dies; every probe's demoted form turns
   correct; smallest risk, immediately makes the ladder honest).
2. **V2 — R2a, lexical widening** (small, source-sound; p4 native).
3. **V3 — R2b, the remainder-kill + cross-fn intrinsic acceptance** (the real tizg
   unlock; own slice, own probe set — store-after-fail is the acceptance probe).
4. **V4 — R4, std/vec migration** (payoff + the epic handshake; vec.ax header rewritten).
5. **C2/R3 stays drawn-not-crossed in v1**: keep the ms rejection, document the line in
   the ADR (the T6 design session inherits the fork). If the owner wants (b) —
   mem_alloc+loads — it is a small follow-on slice.

The 3pai S5 finding (p1 — tail-resumptive-over-buffers already native) should be recorded
on the 3pai epic regardless of forks: S5's gate may already be open.

---

## 5. What the critic should fire at

1. **The placeholder-remainder claim** (§2, [source]) — build the counterfactual: does a
   cross-fn abort really execute the remainder with placeholders (read
   `ll_perform_abort_thread` / the `$ab` check sites), and would a store there really
   fire? This claim justifies R2b's remainder-kill; if wrong, R2b shrinks to a gate edit.
2. **R2a's soundness** — is there ANY path where a mem intrinsic call inside a lexical
   try body can observe/skip the abort `br` wrongly (arg-position perform inside an
   intrinsic call: `store_f32(b, 0, f(fail(1)))`-shapes)?
3. **R1's value-model bridge** — the interpreter's AV float representation vs the boxed
   f64 the native intrinsic expects; the `isfix` path (p3 showed `isfix` reaching the
   interpreter too — from the SYNTHESIZED `as Vec` coercion kernel, parse.ax:2759, not
   lib/std — the R1 family list must cover whatever synthesized kernels emit, or vec
   demotions still die).
   Which of the 29 `is_mem_intrinsic` names does the interpreter actually need?
4. **The p1 finding's breadth** — is `ll_with_oneshot` really gate-free on body content
   (could a buffer-touching body still demote via a DIFFERENT classifier path — e.g.
   `osh_shadows_ms`, nesting mode, directed spelling `with c = H`)? Probe the directed
   form over buffers before recording the S5 claim on 3pai.
5. **Exit-code honesty** (C3) — confirm the demoted interpreter path really can exit 0 on
   garbage (p3/p4 recorded; re-derive from eval.ax's main-result plumbing) and whether
   unknown-fn should ALSO poison the process exit (a cheap alternative/complement to R1:
   a global "interpreter lied" flag → nonzero exit; relates artex-y219's posture).

## 6. CRITIQUE FOLD (probe critic, 2026-08-17 — probes /tmp/vrdb-critic/c1..c6)

All five §5 targets fired; all anchors verified (two numeric slips fixed inline above).
Verdicts: **T1 CONFIRMED-and-worse** — `ll_perform_abort_thread` (llvm.ax:2013-2019)
stores flag+value with no branch; the ONLY flag check is at region end (llvm.ax:2886-
2889), and non-performing remainder fns are called PLAIN (no site could check). Two LIVE
BUGS fall out, both shipping today on gate-accepted shapes (no intrinsics involved):
- **last-abort-wins** (probe c1): a second perform in the placeholder remainder
  OVERWRITES the abort cell — handler binder gets the last raised value; native exit 22
  vs interpreter 11. Tier divergence. → bead filed, fixed by V3's remainder-kill; V3
  acceptance probe.
- **abort can hang** (probe c1b): a nonterminating remainder past a cross-fn abort
  diverges natively (timeout) where the interpreter returns the handler value (42). →
  same bead; upgrades R2b from soundness-precondition to CORRECTNESS FIX.
**T2 CONFIRMED sound**: lexical arg-position aborts land the trailing intrinsic code in
the perform's dead block (`ll_perform_abort` emits `br %exit` + fresh dead label,
llvm.ax:1585-1597); probe c2 native exit 9 correct. Side-find: the binder scope-map
insert at llvm.ax:1592 never restores (latent hygiene defect, beaded — same code R2a
edits). **T3 CONFIRMED feasible**: float = AVData("F64",[AVInt(handle)]) riding the
native boxed cell (eval.ax:342-356) — load/store passthrough via mkf/fbox is direct;
malloc'd pointers in AVInts are GC-safe (ax_gc_mark_val skips unregistered pointers,
rt.ax:1117-1124). Measured family for vec demotions: **mem_alloc, load_f32, store_f32,
isfix** only — and `isfix` (+tag/untag if ever reached) needs AV-TAG dispatch, not
passthrough. **T4 NUANCED**: the directed spelling holds native over buffers, cross-fn
included (probes c4/c4b, exit 7 correct, via `ll_with_cap` E1 + `dc_variant`); BUT
**nesting re-closes the cliff** (probe c5): the p1 shape inside any driver-lowered
region demotes (`ms_nested_ok` → `ms_drivable` rejects the inner intrinsics; exit 1,
true 3). The 3pai S5 note must carry this caveat. **T5 CONFIRMED**: unknown-fn never
sets `@rtdeath` (only eval.ax:1318/1334 do), so `run_program_exit` (eval.ax:1433-1442)
returns main's garbage value as a clean exit; probe c6 exits 5 with the error on stderr.
Side-find: the honesty patch is ONE LINE — set `@rtdeath` at eval.ax:1030 (the ADR-0134
M1 plumbing already hard-exits on it) — adopted into V1 below as the interim posture.

**Post-critique deltas to §4**: V1 gains the `@rtdeath`-at-unknown-fn one-liner (ladder
honesty lands even before the floor, and stays as the backstop for NON-mem unknown fns);
V3 gains NEW-1/NEW-2 as acceptance probes and is upgraded to a bug fix (its bead is the
carrier); the S5 note on 3pai carries the nesting caveat.

## 7. vs-bead corrections

- The bead says the region "can neither compile away…": TRUE pre-0133, now FALSE for
  all-tail one-shot `with` (p1). The bead text should be updated after the walkthrough.
- The bead offers two fix routes ("teach the abort path the mem intrinsics, or give the
  interpreter a buffer floor, or both"): this brief says BOTH, but the abort-path half
  splits into a sound-small piece (R2a) and a piece needing the remainder-kill (R2b),
  and the replay path (R3) is a THIRD route the bead didn't separate — partly
  load-bearing, deliberately left drawn-not-crossed in v1.
- SUPERSEDED BY THE WALKTHROUGH: §3-R3's "drawn-not-crossed" and §4's "C2 stays drawn"
  were REVISED at the owner's fork (see §8 F3) — the line is crossed in this campaign
  via the fresh-store analysis; only the grade-carried upgrade is later.

## 8. DECIDED (owner walkthrough, 2026-08-17 — all five forks signed)

- **F1 = both, one slice.** V1 ships the interpreter buffer floor (measured family
  `mem_alloc`/`load_f32`/`store_f32`/`isfix` + `tag`/`untag`; `isfix`/`tag`/`untag` as
  AV-TAG dispatch, loads/stores as native passthrough via `mkf`/`fbox`) AND the
  `@rtdeath` set at the unknown-fn site (eval.ax:1030) as the universal honesty
  backstop for everything outside the floor.
- **F2 = V2 then V3, two slices, two gates.** V2 (lexical `try_lexical_ok` widening to
  intrinsic + `ms_builtin_pure` calls) absorbs the artex-afvm binder-restore fix. V3
  (remainder-kill: abort-flag check + `br` to region exit after each `$ab`-threaded
  call, then cross-fn intrinsic acceptance) carries bug artex-lxdr; acceptance pins =
  critic c1 (last-abort-wins), c1b (hang), + store-after-fail.
- **F3 = the owner rejected deferral; REVISED and signed: spec + V5 now.** The ADR
  states REPLAY SEMANTICS + the BIRTH-LOCALITY line as language spec: a driven region
  may re-execute; a store is licensed iff its target was born in the current replay
  extent; escape-via-return of a region-born buffer is harmless (fresh-cell precedent).
  V5 ships the mechanism: the per-fn FRESH-STORE analysis in `ms_drivable` (loads +
  `mem_alloc` unconditional; stores licensed iff the pointer is a local transitively
  bound to a birth within the walked body; store-through-param/capture stays rejected →
  honest interpreter tier). The capability-object rung's grade-carried escape
  annotation later UPGRADES the syntactic under-approximation to a typed fact (and
  opens in-place variants under lin ownership); it is no longer a prerequisite.
  Aligning fact recorded: std/vec v1's "fresh buffer, never mutate inputs" discipline
  IS the fresh-store condition — the whole surface qualifies.
- **F4 = contract→effect, nan stays.** V4 migrates the contract-violation paths
  (`vget`/`vzip`/`vmin`/`vmax` class) to `performs vec_fail` (ADR-0091 posture);
  IEEE-nan results (`vsqrt` negative) remain nan — poison-where-IEEE-says-poison is
  the float model, not an error. N-typed kernels unchanged (mismatches die at check).
- **F5 = ladder confirmed, dispatch authorized.** V1→V2→V3→V4→V5 (V4 before V5 — it
  only needs V3; banks the tizg handshake early). Stop-per-slice dispatch, ONE
  gate-holder, pathspec-scoped coordinator commits. The nesting re-closure (critic c5 /
  NEW-3) needs NO slice: V5's widened `ms_drivable` re-opens `ms_nested_ok`
  automatically — recorded in the ADR as a consequence. Epic handshakes: 3pai/S5 noted
  (open now for top-level/evidence-passed shapes, fully open post-V5); tizg enters at
  V4; T6 inherits birth-locality with the mechanism standing.

Design ACCEPTED → ADR-0135.
