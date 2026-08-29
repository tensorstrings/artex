<!-- fable-5 · 2026-08-29 · context: priority 3 of the owner's five-weakness horizon
     (2026-08-28). Epic artex-jzbq; measurements artex-1fn5 (the 25.3GB ad_tests peak, the
     26GB standing cap, the diet's 2.4%-by-bytes finding). Produced by the options brief
     docs/design/memory-wall-options.md and one adversarial probe critic (2026-08-29,
     source-read under a live gate; the fold binds): the consumer enumeration verified
     COMPLETE across all six emit-consuming drivers (+ rn_hash as the one partial
     consumer); F2's real mechanism corrected (the heap win is mem_free of emit-local
     scratch, NOT the fd write — streaming alone removes the minority churn; five flags
     not three; the temp-fd/held-gbuf scheme, O(gbuf+largest define) not O(one fn));
     F3's arithmetic confirmed from the diet's recorded bytes with a pre-clang
     symbol-set fallback (the aw1k precedent) that also catches row-specialization;
     F4's cost anchor refreshed (~1.6x post-ADR-0121, "cheap because uncollectable");
     F6 honest form (build/run pay the checker in-process). Both forks owner-signed
     2026-08-29. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-29
bead: artex-jzbq (epic); artex-1fn5 (measurements); the lane beads filed on acceptance
---

# ADR-0142 — The memory wall: the interp-twin gate fix and the streaming-emit doctrine

## Context

The compiler needs ~24GB to compile its own large test units under a no-free runtime
(`mem_alloc` → `@malloc`, never freed; the GC is the AX_GC=1 valve, default-off). The
dead-fn diet bought 2.4% because the interp-twin units reach ~97.6% of the compiler BY
BYTES through `run_program`. Emit accumulates the whole module as Dyn-list Str cells
(~2.3KB heap per IR byte); the front-check child is ~5.6GB. The brief mapped six fixes
(F1–F6); the critic corrected F2's mechanism and cost, confirmed F3's arithmetic, and
recommended inverting the ladder.

## Decision (the two signed forks)

1. **PARALLEL LANES** (owner: widen, don't defer). **F3 — the interp-twin restructure —
   is the next MAIN gate-holder** (after ADR-0141 closes): when `AX_INTERP_LIB` is set,
   `axc test`'s twins emit compiler-provided fns as external **declares** satisfied by
   `interp.o` at link (the diet's `ll_funcs` skip machinery + `emit_interp_wrapper`'s
   proven FFI), with a **pre-clang symbol-set fallback**: intersect the unit's
   called-but-skipped symbols against `interp.o`'s export set (the
   `reserved_collision_err` precedent) — any missing symbol (including a fresh
   row-specialization) falls back LOUDLY to full emit before clang runs. Estimated
   ~25GB → ~6GB (the front-check child becomes the ceiling). **F2 — streaming emit —
   runs as a worktree lane concurrently** and rebases over F3 before its own gate.
2. **F2 ships at FULL SCOPE**: (a) the FIVE emit-time flags replacing the post-emit
   whole-IR scans — `$eff_seen` planted at the SEVEN real `@ax_eff_*` call-emit sites;
   `$ccu_msg`/`$oyr9_msg`/`$j8g4_msg` first-of-kind, read in the 5ccu > oyr9 > j8g4
   priority order; `$main_emitted` — plus the `rn_hash` prefix+length on the probe
   paths; (b) **`mem_free` of emit-local scratch** (the line strings + concat churn —
   the actual heap win; the single-ownership audit localized to the emit buffers is
   part of the slice); (c) the **temp-fd + held-gbuf** streaming scheme (globals are
   trailing-discovered, so: stream defines to a temp fd, hold gbuf, write
   gbuf + cat-temp last — byte order preserved, cap O(gbuf + sbuf + largest define));
   (d) **fork-the-checker for `ax build`/`ax run`** (they pay `unit_check_err`
   in-process today — the F6 companion, so users get the real cap, not "halves at
   best"). A real re-bless, not "clean by construction."
3. **F4** stays the documented per-unit valve with the corrected justification:
   ~1.6x on compile loads (ADR-0121), cheap precisely BECAUSE the monotone live set is
   uncollectable — it cannot move the wall. **F5** (unit splitting) only after F3 makes
   per-unit peak O(the unit's own fns); `ad_tests` first. **F1** (whole-compiler arena)
   stays REJECTED: one mutable `ft` threads parse→elaborate→emit — "the AST after
   parse" has no referent distinct from live emit input.

## The ladder (each slice gated; stop-per-slice; Opus gate-holders)

- **M1 (F3, main)**: the export-set intersection + declare-instead-of-define behind
  `AX_INTERP_LIB` + the pre-clang fallback; pins: ad_tests compiles under ~8GB and the
  suite verdict line is green; a forced-missing-symbol probe hits the loud fallback.
- **M2 (F2, worktree lane)**: 2a the five flags (scan-vs-flag equivalence pinned on a
  compiler-embedding module — the ir_const_before subsumption); 2b the emit-scratch
  mem_free audit + frees (peak measured before/after); 2c the temp-fd/held-gbuf stream
  (fixpoint re-blessed); 2d the build/run checker fork. Integrates on main after M1
  with ONE gate.
- **Acceptance**: the gate's canary (ad_tests) compiles inside the cap with ≥3× margin;
  a user-shaped large single program shows the emit-phase cap without the check-phase
  retention.

## Consequences

- The gate stops being the thing that tips the cap first (F3); the language stops
  having the wall it must not have at scale (F2/F6).
- The emit-scratch `mem_free` discipline is the first sanctioned extension of ADR-0067
  Rung A beyond runtime scratch — its audit is the template for any future free.
- NOT done here: whole-compiler arenas (F1); GC-as-primary (F4); splitting before F3
  (F5); any thread-safety story for the heap (that is ADR-0143/C6's gate on this epic).

## Execution ledger

- M1 (F3): —
- M2 (F2 lane): —
- Acceptance: —
