<!-- fable-5 · 2026-08-30 · context: priority 5 of the owner's five-weakness horizon —
     the last one (bead artex-2ixr). Produced by the options brief
     docs/design/source-maps-options.md and one adversarial critic (/tmp/sm-critic;
     the fold binds): every runtime death NAMED but POSITION-FREE while check-time
     errors carry full file:line:col (ae_span + diag_render — the render primitive
     built, nothing runtime consults it); the emitter drops spans entirely (0
     ae_span refs in llvm.ax — emitted IR span-independent); "bake at emit" REFUTED
     as written (codegen holds a tokidx, the render inputs — source/path/poslist/
     cx_locs — live only in the driver); the seed ALREADY carries ~6 injected death
     sites (baking would embed compiler paths/lines — churn); the per-site table:
     cap_dead per-site-bakeable (cg_rw's sp discarded as -1 today), arrf_oob
     parameterized (shared prelude fn), bufwit needs the span threaded into its
     guard helper; F4's interp thread is 7 fns not 3; the LSP eats dg_json, not the
     human render. All three forks owner-signed 2026-08-30. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-30
bead: artex-2ixr (the priority — closes on L2); the slice beads filed on acceptance
---

# ADR-0148 — Source maps: positioned deaths on both tiers, the seed kept clean

## Context

The die-named doctrine gives every runtime death a rich message and no position; the
check path renders `error[AX00xx] … --> file:line:col` with a caret from machinery
(ae_span, diag_render) that already exists. The gap is threading: the emitter drops
spans at codegen, the render inputs live in the driver, and the compiler's own seed
already contains ~6 injected death sites that must not start embedding paths.

## Decision (the three signed forks)

1. **The render mechanism — BAKE FOR USER UNITS**: the emit path gains the render
   inputs (source, path, poslist, and the multi-module cx_locs/dg_pos_locate
   machinery — stashed on ctr or threaded, the implementer's call, recorded in the
   ledger), so injected deaths in USER units bake the fully-rendered position into
   the death string at compile time — standalone binaries die with `file:line` and
   no runner help. (The owner also signed an INDEX-ONLY selfhost debugging mode as
   an optional FUTURE — filed, not built; nothing embeds today.)
2. **The seed-churn gate — USER UNITS ONLY**: positioned deaths gate OFF for the
   selfhost unit (the unit_has_f32 gate precedent). The compiler's own deaths stay
   position-free; the seed NEVER churns for source maps; the fixpoint anchor is
   structural.
3. **The ladder — L0 → L1 → L2 signed as folded**:
   - **L0 (interp parity, first — no fixpoint exposure):** thread spans into the
     interp's death arms — the honest 7-fn arith thread (evs_bin + five av_* +
     av_arith_die) plus the arrf/arity/bufwit value-dispatch helpers and the
     already-in-scope interp cap_dead. Both tiers' death FORMAT matches the check
     render (approximate code-classification noted — the death path adopts the
     error[AX00xx] classification where it exists).
   - **L1 (native injected deaths), in the folded order:** cap_dead FIRST (per-site
     message already baked; cg_rw's sp threads through cg_wrap→cg_die replacing the
     -1), then arrf_oob (a position argument into the shared prelude fn — the
     cold-block call keeps the hot path free), then bufwit (prerequisite: thread
     the AE/span into the guard helper). All under the user-unit gate.
   - **L2 (the format-lock):** ONE position format across check/run/edit covering
     BOTH the human `-->` render and the dg_json JSON shape the LSP consumes; a
     runtime death becomes LSP-visible via the same shapes.
   - **L3 (DWARF/debugger) DEFERRED to its own ADR** — the !dbg tax and seed
     determinism measured before design; frame traces (F3) ride it.

## Acceptance

- A user program's native OOB, bufwit, and cap_dead deaths print
  `--> file:line:col` (+ the caret where the render allows); the interp tier prints
  the identical position for the identical death.
- The seed is byte-identical before/after for the selfhost unit (the gate proven);
  the fixpoint holds trivially.
- The suite green; the perf pins untouched (deaths are cold paths).

## Consequences

- The die-named doctrine completes its arc: named AND positioned, both tiers.
- The driver's render inputs entering the emit path is new plumbing later rungs
  (DWARF, traces) will reuse.
- NOT done here: DWARF/steppability; frame traces; the shared-runtime deaths
  (arith/arity — they wait for DWARF's return-address map rather than taxing the
  hot path); the selfhost index mode.

## Execution ledger

- L0 (interp parity): **DONE** (artex-e4sf, tree-dirty). The interp death arms render
  `error: <msg>\n --> path:line:col` + caret via the check path's `diag_render` (made `pub`),
  reached by a `use llvm::{diag_render}` inside the existing eval→jit→llvm→eval SCC. The span
  threads: arith = `ae_span2(a,b)` at `evs_bin` down `av_*`→`av_arith_die`; arrf/bufwit/arity =
  the `ACall` span down `eval_call`→`eval_arrf_at`/`eval_mem`→`bufwit_oob_av`/`eval_user`/
  `apply_local`; cap_dead = `ae_span(capx)` down `APerform`→`perform_directed`. `rt_die_msg`
  reads the source+path off the ftable side-channel (the `@rtdeath` channel): the CLI entry
  `run_program_exit_at(src, path)` (new — `interp-run` calls it) stashes `@src`+`@path`; absent
  either, it falls back to the exact bare `error: <msg>` (no regression). **The 1-arg
  `run_program_exit(src)` is FROZEN** — it is public test surface (dynarith/dynarithdyn/natdim/ad/
  effectfloor call it), so positioning is a NEW entry, never an arity change; the value-projection
  `run_unit_av_tier` (repl / `ax test` interp fallback) stays position-free by design (a follow-up
  once a latent buffer-write bug the extra allocation surfaces is found). Format choice per class:
  bare `error: <msg>` + position (none of arith/arrf/bufwit/arity/cap_dead carries an AX00xx
  precedent in `dg_code`). Path scope: single-file exact; multi-module line is unit-relative (the
  `cx_locs` back-map is the driver's, not threaded — L1/deferred). Pins: 5 classes end-to-end via
  `interp-run` (bufwit unreachable there — no typeck → no `$buf` box — pinned via the renderer
  instead) + 4 `rt_die_msg` render pins in `diag_tests.ax`. Gate: fixpoint gen2==gen3 (re-blessed,
  rt.ll.gz identical), suite "OK: all Artex test units passed".
- L1 (native injected, cap_dead→arrf_oob→bufwit): **DONE** (artex-s9h7, tree-dirty). The emit sites
  bake `error: <msg>\n --> path:line:col` + caret into the death STRING at compile time via
  `sm_death`/`sm_suffix` (llvm.ax, `pub`) — the emitter twins of L0's `rt_die_msg`, reusing the SAME
  `diag_render`, so the native bake is BYTE-IDENTICAL to the interp tier for the same source+span
  (tier parity, verified end-to-end below). **Threading mechanism (recorded, the ADR sanctioned the
  choice): FTABLE-STASH.** The user drivers `axc_build`/`axc_run` compile through the new
  `compile_ll_pos(src, path)`, which stashes `@smsrc`=the assembled unit source + `@smpath`=the
  user's path onto the ftable BEFORE emit; the emit sites read them back off `ctr`'s `$ft`. The keys
  ride the existing `"@"`-key channel (`@doc:`/`@t:`), skipped by `ll_funcs`/`ccu_seed`/
  `prog_has_effects` — no new plumbing, no signature growth on the emit spine. The call-site SPAN
  reaches the intrinsics by ONE explicit param threaded `emit_ll`→`ll_call`→`ll_mem` (each had a
  single caller) and into `ll_bufwit`; cap_dead's span rides its injected `AStr` (cg_die→cg_wrap→
  cg_rw's `AVar` span — the same `ae_span(capx)` the interp carries). **THE USER-UNIT GATE = the
  ABSENCE of the stash:** `emit ... axc_main` (the self-compile) and every non-user driver stay on
  `compile_ll` (no stash) ⇒ the helpers return the death UNCHANGED ⇒ the seed's own injected deaths
  stay position-free. Per class: cap_dead = `sm_death` on the injected `AStr` message; bufwit =
  `sm_death` on the guard's static message (span threaded into `ll_bufwit`); arrf_oob = the shared
  prelude fn gained a `pos: Dyn` param (parse.ax) and the cold `oobdie` block passes the baked
  `sm_suffix` — the prelude appends it after its runtime-built `index i / length n` headline, so the
  hot path (the bounds branch) is byte-unchanged (the compiler has NO arrf sites, so the arity change
  never touches the seed). **THE ANCHOR (gate proof):** the full gate ran — fixpoint gen2==gen3
  byte-for-byte, suite green (below). gen2 differs from HEAD's gen2 ONLY by the 6 new/changed fn
  defs (`sm_*`/`compile_ll_pos`) + their string-global index shifts + the updated arrf prelude data
  string; EVERY death-site global (bufwit `[134 x i8]`, cap_dead `[204 x i8]`) is byte-identical in
  content and NO `-->` is baked into the compiler's own deaths (the `-->` count is HEAD's 3 — the
  diag_render format literal, unchanged) — the gate does NOT leak. Because the stale seed parses the
  new source and the fixpoint holds, NO re-bless was taken (the seed carries no positions — the
  structural anchor). Pins: 5 renderer pins in diag_tests.ax (sm_death anatomy + the `error:`-strip +
  the absent-inputs GATE + sm_suffix + **`sm_death`==`rt_die_msg` byte-for-byte**, the tier lock) +
  end-to-end: native `axc run` vs `interp-run` print the IDENTICAL positioned death for arrf_oob
  (caret at `v[i]`) and cap_dead (caret at the capability `c`), both rc 1 (exit posture preserved).
  Multi-module: a death in a USED module renders the correct dep SOURCE LINE + caret but labels the
  ENTRY path (unit-relative — `@smsrc` is the assembled unit; the cx_locs back-map is deferred,
  matching L0's recorded scope); both tiers agree byte-for-byte. bufwit's native guard is an internal
  transparent-floor net (arrf_at catches user OOB first), so like L0 it is pinned via the renderer,
  not an end-to-end trigger. `ax test`'s native path (a synthesized `__ntest.ax`, not the user's
  file) stays position-free — build/run are the true user-program drivers (matching L0's carve-out of
  the test/repl interp tier).
- L2 (the format-lock): **DONE** (artex-qhup, tree-dirty). ONE position shape across check/run/edit,
  pinned three ways. **(1) The three-surface renderer lock:** L0 pinned interp==native
  (`sm_death`==`rt_die_msg`); L2 closes the triangle — `check`, the interp death, and the native
  death all funnel through the ONE renderer `diag_render` on the same source span, so all three emit
  `error: <msg>\n --> path:line:col` + caret byte-identically. **THE ONE DOCUMENTED DELTA:** `check`
  stamps the class code (`error[AXnnnn]:` via `dg_coded`); runtime deaths print bare `error:` — the
  AX-code classification is check-ONLY (recorded, not silently divergent; runtime deaths are
  unclassified). Pinned in `test_three_surface_renderer_lock` (interp==base, native==base,
  `dg_coded(code, base)` == base with only the prefix swapped, a REAL check error carries
  `error[AX0002]: ` while the death carries bare `error:`). **(2) The dg_json shape pin:** the LSP's
  real input is `check --json`'s `dg_json` (`lsp.ax:273-276` byte→UTF-16, `389-399` field reads) —
  NEVER the human render, NEVER runtime stderr. Locked: field set + ORDER `{code,severity,message,
  file,line,col,help}`, 1-based line + 1-based BYTE col (a 2-byte α lead proves byte-basis, not
  codepoint), line 0/col 0 = unpositioned (`test_dg_json_shape_lock`, extending
  `test_check_json_shape`'s positioned case). **(3) Runtime-JSON emission — the honest split.**
  `rt_death_json` (llvm.ax, `pub`) is the dg_json TWIN for a runtime death: identical fields/order/
  `js_esc`/conventions, `code` always `AX0000` (the check-only classification is the tier delta).
  The **INTERP tier ships it**: `rt_die_msg` (eval.ax) routes through `rt_death_json` under
  `AX_DEATH_JSON=1` (the AX_JIT env idiom) — a positioned interp death emits one dg_json-shaped line;
  an unpositioned death emits the line-0/col-0 form. **The NATIVE tier is DEFERRED** (filed): its
  deaths bake a STATIC string at compile time — a JSON twin needs BOTH forms baked + a runtime
  `getenv` branch at every emit site (an emit-spine change that re-blesses the seed), disproportionate
  for v1 given NO tool consumes runtime stderr today (the LSP reads `check --json`). Pinned in
  `test_rt_death_json_shape` + end-to-end (`AX_DEATH_JSON=1 axc interp-run` on a native OOB emits the
  dg_json line). **(4) LSP unchanged:** `lsp.ax` consumes `check --json`'s `dg_json` verbatim — the
  locked shape is exactly what it already parses (read-only verify, no lsp work). **The contract** is
  in CONTEXT.md (the "Error-format contract" vocabulary entry). Gate: fixpoint gen2==gen3 (re-blessed
  — eval.ax/llvm.ax changed, gen2 differs by the new `rt_death_json`/`death_json_on` fn defs +
  string-index shifts; NO `-->` baked into the seed's own deaths, the L1 user-unit gate untouched),
  suite green (below).
- **Imported modules** (artex-k0j; replaces the "unit-relative" scope of L0 and L1): a death inside an
  imported module names that module's own file, line and column on both tiers, and in the
  interpreter's `AX_DEATH_JSON`. `unit_locate` (llvm.ax) sends the offset through `dg_pos_locate`, the
  map static diagnostics use. A `std/` module names the file it was read from, under `$AX_STD_DIR`, in
  static diagnostics too. Pins: `deathfile_tests.ax`.
