# ADR-0152: The two-tier correctness floor — the differential gate and the census close-out

- Status: accepted (owner-approved 2026-09-02, the arc after ADR-0149's W3)
- Beads: artex-bxnr (the root: the gradual-edge census), artex-bxnr.1 (the differential gate)

## Context

W3's review passes kept finding one disease wearing different clothes: **checked, safe-looking
code that crashes at the native floor or answers differently per tier.** The session's ledger:

- lambda bodies carried zero shape evidence → `sort_by` with a string comparator ADDRESS-sorted
  natively while the interp answered byte-lex (fixed, `6cb670c` fs_lam_marks) — caught by a
  hand probe AFTER every gate (fixpoint ×2, full suite, both-tier units) passed green;
- the interpreter lacks the mem-floor/seam intrinsics → net/proc/time error-print and yield 0,
  sb.ax is silently native-only (artex-msvc.28);
- loop helpers drop binder types/evidence → `sort([2.5, 0.5, 1.5])` SIGSEGVs natively, loop-binder
  float compares answer wrong (artex-msvc.30, the artex-i40t family);
- a non-Str dict key: native SIGSEGV vs interp ""-coerce (artex-msvc.31);
- clause/region binders evidence-free (artex-msvc.29); unhandled performs → silent 0 on the
  interp (artex-y219); Dyn-path tuple `.N` silent 0 (artex-msvc.6); the GC-masked latent interp
  segfault (artex-ezm0); interp map-miss raw-0 (fixed, `7feb255`); its AVList twin (msvc.23).

The language's thesis is the dynamic↔compiled gradient. The gradient is only real if crossing
it is semantically invisible: **every checked program runs identically on both tiers, or dies
named.** W0 killed the parser-crash class structurally (the 352+17 fuzz gates, permanent in CI).
This ADR applies the same move to semantics.

## Decision

### 1. The differential two-tier gate (artex-bxnr.1)

For every test unit, run BOTH tiers and diff the observable outputs. Any divergence is red.

- **Mechanism — no compiler change.** The interp side already exists: the internal
  `interp-test` arm (`llvm.ax:6855` → `run_tests`, pure parse+eval, no native compile),
  invoked as `axcbin interp-test <unit>` exactly the way the 17-shape fuzz arm calls
  `axcbin interp-run` (ax-test.sh:426). The native side is the existing `axc test <unit>`.
- **Diffability is by design** (the self-host bet, verified): PASS/FAIL per-test lines and the
  `N passed, M failed` summary are format-identical across tiers; chk/chk_i print only on
  failure; both tiers iterate `test_*` fns in the same ftable order. Normalization: strip
  `note:` tier-demotion lines; compare the rest byte-wise, plus the exit-code pair.
- **Auto-demoted units** (the `*dyn` twins and any effect-residual unit — `ir_uses_runtime_effects`)
  run interp on both sides: no diff signal, reported as covered-by-construction. The gate's
  signal is the ~85 native units that today have ZERO interp coverage.
- **The quarantine ratchet.** Known-divergent units live in an explicit quarantine file
  (`compiler/selfhost/tests/difftier_quarantine.txt`), each line `unit <TAB> bead-ref <TAB> why`.
  Quarantined ALWAYS means beaded — never silent. The ratchet runs both ways: a non-quarantined
  unit that diverges is red, AND a quarantined unit that comes back clean is red ("remove it
  from quarantine") — the list can only burn down. The expected initial population is the
  msvc.28 seam family (time/net/proc/sb users) and whatever the first run discovers — the
  gate's first run IS the census instrument.
- **Timeouts are divergence.** A per-unit interp timeout (the interpreter is slower; the cap is
  generous) counts as a divergence and quarantines with a bead — no silent skip, per the
  no-silent-caps law.
- **CI posture:** permanent, like the fuzz gates — wired into ax-test.sh as a gate arm and run
  unconditionally by `.github/workflows/ci.yml`. If measured cost demands it, the arm may take
  a parallelism/scope knob, but it may not become opt-in.
- **The measured-cost knob** (the 1d7e1cb census: 14+ quarantined units each burned the full
  300s cap, ~25 wall-minutes): entries whose reason starts `interp-timeout` are skipped by
  default (counted + reported as quarantined-skipped, never stale-red); `AX_DIFFTIER_FULL=1`
  is the opt-UP pass that runs every quarantined unit — so the clean-return ratchet for the
  timeout family fires only under FULL or on line removal. The gate itself stays unconditional.
- **The flaky class** (born from the msvc.28 burn-down: std_rand came clean 4-in-5 but SIGSEGVs
  1-in-5 under the armed GC env — the ezm0-family GC/loader interaction, gdb-caught): a reason
  starting `flaky:` means the divergence is NONDETERMINISTIC — the diff runs and is reported
  each run (clean or divergent), but neither outcome is red. Flaky entries always carry the
  ROOT bead ref and burn down only by line removal when that bead closes; the class exists so
  a nondeterministic crash cannot flap CI while its root is being fixed — it may not be used
  for deterministic divergences.

### 2. The census close-out (artex-bxnr, the root)

Each divergence the gate (or review) surfaces becomes a bead and closes as ONE of exactly two
outcomes, per the c44q pattern:

- **typed-and-correct** — both tiers compute the same defined answer (e.g. seed the missing
  evidence: the fs_lam_marks shape for loop helpers msvc.30 and clause binders msvc.29; teach
  eval.ax the mem-floor intrinsics msvc.28), or
- **refused-named** — both tiers refuse with the same named error (e.g. the dict key law
  msvc.31 if coercion parity is rejected; reserved `ax_*` symbol collisions msvc.32).

Divergent-by-doctrine is not an outcome. "Native by construction" survives only as a NAMED
refusal on the interp tier, never as printed-error-plus-0.

### 3. Sequencing

Gate first (it finds the rest), then the fix rungs in leverage order: msvc.28 (unlocks sb both
tiers → json's O(n) emitter, makes every seam module honest) → msvc.30/i40t (the crash) →
ezm0 (P1 latent interp segfault) → msvc.31 → y219 → msvc.6/.23 → msvc.29 → msvc.32 → the
formal bxnr census sweep to declare the class closed. A generated-expression differential
fuzzer (the semantic analogue of crash_shapes.txt) is a later rung once the unit-level gate
soaks.

### Ledger addendum — the loader class

- bxnr.11 (the GC loader-alloc sweep, split from ezm0): **LANDED** (`a5091be`). The
  sys_dlopen/sys_dlsym lowering brackets every crossing with a GcState nesting counter
  (loader_in@96); the interposed malloc forwards mid-window allocations untracked; suppressed
  blocks free via ax_gci_hdr_idx's EXACT foreign-pointer bypass (reg[idx].p == p — false
  positives structurally impossible). Emitted IR identical across GC/non-GC builds — ADR-0067
  §5c fixpoint argument intact, §5c-bonus amended with the carve-out + residual class.
  Burn-down: proc/std_time/std_rand(10/10, flaky class emptied)/jit REMOVED; bxnr.5 + bxnr.6
  close with this (both crash shapes gone); jit_tier's residual proven PRE-existing and
  distinct (bxnr.12: the interp-tower loop-JIT wrong-value + isolated SIGSEGV, reproduces at
  GC=0 on a pre-fix binary). Orchestrator soak: 8/8 armed runs clean. **Difftier divergent
  6→2** (std_mat/bxnr.8 doctrine + jit_tier/bxnr.12), flaky 0.

- msvc.30 + the msvc.29 fold-in (loop-helper/clause-binder evidence + the raw-literal escape):
  **LANDED** (`c824ff2`). Diagnosis-first paid off — the sort-floats SIGSEGV was NOT the
  suspected address-compare: the parse-time arrf_lit wrap turns a float-first list literal into
  a RAW unboxed f32 buffer whose pointer escaped into generic Dyn consumers (sort's Dyn param →
  NULL-list push fault; for-in subjects → garbage compares, silently wrong on BOTH tiers — the
  bead's interp-parity assumption was itself wrong). Fixed at the parse seams (literal args
  crossing non-Array params + for-in subjects unwrap to the boxed chain; the typed Array/vec/mat
  family keeps raw buffers) + fs_hlp_marks (the fs_lam_marks move extended to $loop$ helper
  params AND the synthesized-record binder class — handler clauses, region bodies — closing the
  msvc.29 divergence with the blanket marker; the typed-threading refinement + effect-op pin
  stay open on that bead). Blast radius proven: @ax_ord_* sites 52→66, all fixnum-fast loop
  guards. Review: the three original probes green on the fixed binary (float sort_by comparator,
  comparator-less float sort, for-body float compare). Named residual on i40t: tracked-VAR
  raw-literal escapes (`let a = [1.0]; f(a)`) need L2 ptype threading, not a literal rewrap.

- The silent-0 family (msvc.31 + y219 + msvc.23 + msvc.6): **LANDED** (`3222f66`), four laws in
  one slice. Dict keys REFUSE-NAMED non-Str both tiers (ax_dkey_die on the one shared
  ax_map_find path; the interp's ""-coerce would have aliased every non-Str key onto one slot —
  coercion-parity rejected on that argument; @ax_has lost its purity attrs because a
  pure-attributed call that can die is LLVM UB). Unhandled performs DIE NAMED on the interp
  (perform_walk's silent resumable-0 joins the L6 loud death; native already refuses at build).
  AVList OOB get boxes AVInt(0) — typed-and-correct, the 7feb255 map-miss twin. Dyn-path tuple
  .N OOB refuses named via the checked/pure projector split (surface AField → ax_field_chk;
  match binds keep pure ax_field behind their structural ax_is_variant guard). Review: dict-key
  probe refuses named exit-1 both tiers; hunks read. Audit finds beaded: bxnr.13 (native
  fixnum-receiver get deref), bxnr.14 (interp F64 .0 raw-bits), msvc.33 (the single-file check
  quirk lanes keep re-proving pre-existing).

## Consequences

- Every future feature's tier story stops being hope-plus-hand-probes: the gate converts it
  into a permanent structural guarantee, exactly as the fuzz gate did for parser crashes.
- The quarantine file is the census's public burn-down chart; empty quarantine + the fix rungs
  closed = the class is dead, and the gradient thesis ("one language across two tiers") is
  enforced by CI rather than asserted by doctrine.
- Concurrency (artex-30d9) and further frontier work land on a floor where divergence is a CI
  failure, not a review-pass catch.

## Ledger

- bxnr.1 (the gate): **LANDED** (`1d7e1cb` + knob `41f7dc3`). First census: 85 units — 59
  diffed clean, 20 covered-by-construction, 26 quarantined (msvc.28 ×7, ezm0 ×11, bxnr.2-.7 ×8;
  zero unbeaded). The census found: the interp's missing `set` builtin (bxnr.2), the
  argument-dependent untag value-law divergence (bxnr.3 — untag(5) 2v3 in-context, untag(0)
  -1v0 direct), the GC-teardown SIGSEGV (bxnr.5), the ld.so corruption (bxnr.6). Cost at
  AX_TEST_J=4: suite 5:18 → 20:12 with the arm (knob default; 39:59 full) — burns down with
  the fixes.
- msvc.28 + bxnr.2 (the interp seam intrinsics + `set`): **LANDED** (`2cfe40d` + the flaky-class
  follow-up). 24 intrinsics/builtins taught as native passthroughs (the mem_alloc convention —
  parity by construction); sys_exit is a real death on the interp; call_sgemm deliberately kept
  as the pinned L8/X2 refusal (its own bead). Quarantine 12→9 divergent (mult/std_rand/
  readn_poll clean; time/sb/net/proc/mat/effectfloor residuals ALL trace to ONE root — the
  bxnr.3 untag law: the interp arm's tag(untag(untag(n))) composition forces the low bit on
  even raw words, corrupting clk_ids, socket domains, spawn args, and sb's cell discipline).
  The burn-down also caught the ezm0-family ROOT in gdb: the GC build's interposed malloc/free
  registers loader-internal allocations and the sweep frees them (do_lookup_x SIGSEGV inside
  dlsym, ASLR-dependent) — recorded on ezm0/bxnr.5/bxnr.6; std_rand rides the new flaky class
  until ezm0 closes. NEXT: bxnr.3 is the single highest-leverage fix (6 quarantine lines).
- bxnr.3 (the untag law): **LANDED** (`3b50926`). The fix was ONE LINE — the interp arm's
  tag(untag(untag(w))) composition forced the low bit on even raw words; now `untag(w) = w asr 1`,
  one machine op, the native lowering unchanged (byte-identical, fixpoint-proven). The LAW is
  written at both arms and pinned by untaglaw_tests (identity, odd reads, seam round-trip,
  nesting; raw-in-value-position is OUT OF CONTRACT on both tiers — the census's "-1 at 0" was
  an out-of-contract read, not a native bug). Difftier divergent 11→8; effectfloor REMOVED
  clean; std_time requarantined to ezm0 (clock now CORRECT — wall-clock proof within 100ms;
  only the GC-layout SIGSEGV remains); sb/net/proc re-rooted honestly to NEW bxnr.10 (the
  Str-cell-identity seam: sb/wire read Str cells raw but as_i(AVStr)=0 → null deref — proc's
  spawn/wait/kill all pass interp now, so the untag half is proven dead). Review probe:
  in-contract seam round-trip passes both tiers; an out-of-contract probe fails IDENTICALLY on
  both tiers — parity even in refusal. NEXT: bxnr.10 (3 lines), then ezm0 (the GC-loader root).
- bxnr.10 (the Str-cell seam): **LANDED**. TWO laws close the seam, twin-commented at
  eval.ax::eval_mem and llvm.ax::ll_mem. THE MACHINE-WORD LAW (eval.ax::av_word): every raw
  mem-floor/seam argument crosses as the machine word the NATIVE tier would pass — an AVInt's
  payload unchanged (the mem_alloc convention), an AVStr's CELL pointer (the interp's host Str
  IS an rt.ax cell; the eio_arg jd_dyn bridge), a float's boxed-f64 cell (so wire reads true
  raw bits at offset 8); a list/dict has NO shared cell — only the type-dispatch probe
  `load64(v, 0)` is bridged (the model tag word, raw 2/3), any other offset stays out of
  contract on both tiers. THE CELL-ADOPTION LAW (`cell_val`, the forge direction, a new mem
  intrinsic): a hand-forged well-formed cell becomes a VALUE — natively the identity (zero
  ops: the word IS the value), on the interp tag-directed boxing (raw 1 → AVStr, raw 6 → the
  interp float, anything else a NAMED refusal + exit poison). sb_build/wire_frame/wire_read/
  wire_dec adopt their forged cells through it — ONE std source, both tiers, no tier
  conditionals. Aliasing IS the parity: an unboxed cell pointer aliases the live host string
  exactly as the same code aliases the same cell natively (ADR-0050 unsafe-by-construction on
  both tiers); sb/wire only WRITE through their own mem_alloc buffers. Pinned by NEW
  strseam_tests (raw len/byte reads through load64/load8, hand-forged adoption + idempotence,
  sb build round-trips, the all-tags wire round-trip) — difftier-clean, byte-identical output
  both tiers. Quarantine divergent 8 → 6: sb_tests and net_tests REMOVED (output + rc
  identical, net 3/3 stable runs); proc_tests re-rooted to ezm0 (all 4 tests PASS
  byte-identical now; the residual is ONLY the armed AX_GC=1 exit-time SIGSEGV — gdb:
  `_dl_fini → _dl_sort_maps_dfs` over corrupted loader maps, the jit_tests shape). End-to-end:
  a gr[*]-demoted multi-shot region building via sb_new/push/build answers the right string on
  the interp (and re-answers it per continuation replay). NEXT: ezm0 (now holding 3 divergent
  lines + the timeout family).
- msvc.28 / .30+i40t / ezm0 / .31 / y219 / .6+.23 / .29 / .32 / the census sweep: —
- 2026-12-13 tier-agreement lane (the documentation probes' measured differences): **LANDED** in the
  working tree. A tail-position `match` with no arm dies on the interpreter (eval.ax `tce_arm`'s
  base case was a silent `AVInt(0)` — the `try_arm` twin now); a death inside a match guard
  propagates on the interpreter (`guard_v`; it read as a false guard); a fn called only from a guard
  is kept by the native dead-fn walk (ast.ax `fv_arms` skipped guards); Dyn conditions and Bool
  boundaries check `0`/`1` (ADR-0159 round 3, ADR-0160 addendum); generic/row-declared escaping fns
  are wrapped (ADR-0159 round 3); Str·number ordering dies named (ADR-0156); f32 buffers print as
  their elements and a typed `let a: Array[f32, n]` is tracked (parse.ax `f32_call_ty`/`rw_call`);
  `axc interp-run` applies the AX0031 runtime-export gate; insert/has/get dict-key deaths are
  positioned natively (rt.ax `ax_insert_p`/`ax_has_p`/`ax_dkey_p`); the native refusal of an entry
  reaching an unhandled op prints the interpreter's line byte for byte (llvm.ax `ccu_err` `@unh:`).
  Interpreter memory: a direct `axc interp-run` re-runs as the GC-armed child when `AX_GC` is unset
  (300k-iteration `while`: 3.3 GB -> 23 MB); a match arm's variant test no longer allocates the
  variant name (llvm.ax `ll_vname` + rt.ax `ax_is_variant_r`: 265 -> 65 allocations per interpreted
  tail call; self-compile 10.3 s / 11.34 GB -> 8.1 s / 8.48 GB). Pinned by `tieragree_tests.ax`.

