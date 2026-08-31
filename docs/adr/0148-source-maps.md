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
- L1 (native injected, cap_dead→arrf_oob→bufwit): —
- L2 (the format-lock): —
