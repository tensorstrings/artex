# The memory wall — options brief (epic `artex-jzbq`, measurements `artex-1fn5`)

*OWNER PRIORITY (2026-08-28): the compiler needs ~24GB to compile its own large test
units; the default native runtime NEVER FREES; the dead-fn diet bought 2.4% because the
interp-twin units reach nearly the whole compiler BY BYTES. This maps where the bytes go
and the fix ladder. Mandatory-for-professional engineering, not research. Every number is
`artex-1fn5`'s recorded trail (HEAD `3b63ea3`) — the E2 gate held the machine mid-suite
during authorship, so NO new compiler-sized compile was run; small structure reads only.*

## The measured floor (from `artex-1fn5`)

| fact | value | source |
|---|---|---|
| `ad_tests` compile peak (uncapped MaxRSS) | **25,316,820 KB (~24.1GB)** | wave-2 close, 2026-08-27 |
| the standing vmem cap | 26GB (`ulimit -v 27262976`) | 1fn5 STANDING RULE |
| emit phase alone | **~19GB** (~2.3KB heap per IR byte) | 0139-V1 rider |
| front-check phase (now forked to a child) | **~5.6GB** | 0139-V1 rider |
| the dead-fn diet's result | 855/2672 fns dropped (32% by count) = **~0.6GB (2.4% by bytes)** | wave-3 diet, `d243cbd` |
| margin under the 26GB cap after the diet | 2.42GB | wave-3 |
| full suite wall (82 units, this machine) | **>50min** | 5ccu gate-holder |

Two structural facts frame everything below. **(1) No-free.** `mem_alloc` → libc
`@malloc`, never freed (ADR-0050 §3); ADR-0067 Rung A frees only *transient scratch*
(`ax_grow_list`/`ax_grow_map`'s orphaned doubled arrays via `mem_realloc`, `ax_keys`'s
`tmp`, sort scratch — `rt.ax:492/537/614`). `mem_free` EXISTS and is used surgically. The
GC (ADR-0119) is default-**OFF** for axc's own compile work (`-DAX_GC_DEFAULT_OFF`) because
per-allocation tracking costs ~7–25x on compile loads; the suite runs `AX_GC=0`.
**(2) The live set IS the interpreter.** `dfe_live` (`llvm.ax:3634`) marks fns reachable
from `entry`; a test body's `run_program(<src>)` call statically reaches
`run_unit_av → eval → parse → lex` (`eval.ax:1629`), and the interpreter dispatches the
*interpreted* program's fns by name over a runtime ftable — so the whole eval/parse/lexer
surface is unconditionally live the instant one `run_program` appears. `ad_tests` has
**107** such calls, `natdim_tests` 88, `mult_tests` 7; all `use lexer/ast/parse/eval/emit/
llvm/vm/verify/acir/typeck/grade/…` explicitly. That is the wall.

## Where the 2.3KB-per-IR-byte comes from

Emit is a batch that accumulates the whole module as `Dyn` lists of Str cells, then joins
once. `emit_ll_program` (`llvm.ax:4123`) builds `buf`/`gbuf`/`sbuf`; every IR line is a
`push` of a freshly-allocated tagged Str; the per-fn `$fns` buffer (`llvm.ax:349`,
appended per define) is never released; `${…}` interpolation desugars to `concat` chains
(each binary `concat` allocates a new Str — ADR-0108), and the final `join_nl`
(`listops.ax:48`) is a divide-and-conquer concat tree that allocates O(N log N) intermediate
strings. Under no-free, EVERY one of those — the superseded AST after each elaborate pass,
every intermediate concat, every join_nl node — stays resident to the process peak. The
2.3KB multiplier is that pile of never-freed intermediates sitting on top of the ~tens-of-MB
of genuinely-live final IR.

---

## F1 — Arena-per-phase in the compiler

**Idea.** parse → elaborate → check → emit is a batch pipeline; free each phase's
intermediates at the boundary with `mem_free` (ADR-0067 exists) — a MANUAL arena the
compiler runs on its own scratch, no GC.

**Where the big intermediates are.** The dominant transient is *inside* emit, not between
phases: the join_nl concat tree and the per-line/`$fns` Str churn (above). The cross-phase
intermediates (the token vector, the pre-elaborate AST) are real but comparatively small —
the AST is shared-mutable `Dyn` cells (`insert`/`push` mutate in place), so "the AST after
parse" is largely the SAME cells the elaborate passes mutate, not a freed-and-rebuilt copy.

**The honest blocker: aliasing.** The compiler threads shared-mutable `Dyn` dicts (`ctr`,
the `ftable`, the `$fns`/`g`/`$syn` buffers) through everything by reference. Nothing in the
code tracks single-ownership, so "this is dead at the phase boundary" is NOT locally
decidable — a manual `mem_free(ast)` risks freeing cells the ftable still points at. The
one place arena discipline is SOUND is exactly where ADR-0067 Rung A already applies it:
provably-single-owner transient scratch. Extending it to the join_nl tree is safe (each
node's inputs die when its output is built) and is the highest-value target.

**Recommendation. PARTIAL — pursue only the emit-internal arena, and only as F2's
byproduct.** A whole-compiler free-at-phase-boundary is unsound under the current aliasing
and not worth the audit. Freeing the join_nl/concat churn is the same win F2 delivers
structurally; prefer F2.

## F2 — IR streaming (emit to an fd instead of accumulating)

**Idea.** As each fn's define completes, write it to an fd (`sys_fwrite`/`write_file`
exist) and drop its strings, capping the emit-phase heap at O(one fn) instead of O(module).
This directly deletes the ~19GB emit peak's dominant term.

**What breaks — every post-emit consumer scans the WHOLE in-memory IR string.** A streaming
emit must compute these DURING emission (a marker/flag side-list) or the string is gone:

| consumer | `file:line` (def) | call sites | what it scans for |
|---|---|---|---|
| `ir_uses_runtime_effects` | `llvm.ax:4727` | 4809, 5304, 5684, 5717 | `call i64 @ax_eff` on a non-constant line |
| `marker_err` → `ccu_err`/`oyr9_err`/`j8g4_err` | `llvm.ax:4802` (4746/4770/4790) | 5322, 5687, 5722 | `; artex-5ccu:` / `-oyr9:` / `-j8g4:` marker comments |
| `dg_has(ir, "define i64 @ax_main")` | `llvm.ax:4985` | 5676, 5714 | the entry actually emitted (suppressed-entry guard) |

All three are cheap to convert to emit-time bookkeeping: the marker planters (`ll_call`
plain arm `llvm.ax:962`, `ll_with` ms arm `:2793`, `ll_fnref` `:1459`) already know at plant
time — have them set a flag on `ctr` (`$eff_seen`, `$marker: <first msg>`, `$main_emitted`)
instead of, or alongside, planting the comment. Then the four classifiers read the flag, and
the string never needs to be re-read. The `ir_const_before` guard (skip markers that appear
as string-constant globals in a compiler-embedding module) is subsumed: a flag set at the
real plant site is never spuriously tripped by a `@.str` global.

**Recommendation. YES — the keystone fix, and the one that transfers to user programs
(F6).** Convert the four post-emit scans to `ctr` flags, then stream defines to the output
fd. Caps emit at O(largest single fn). The re-bless gate is the cost: streaming changes
nothing about the BYTES emitted (only when they leave the heap), so `gen2 == gen3` holds by
construction — but any reordering of the gbuf/buf/sbuf concatenation would perturb the
fixpoint, so stream in the SAME order `emit_ll_program`'s final join produces (globals,
then defines+main, then synthesized fns) and re-bless per CLAUDE.md.

## F3 — The interp-twin restructure (ride the prebuilt interp object)

**This is the real lever for the gate's memory.** Today `axc test` (`llvm.ax:5279`) emits
the WHOLE flattened unit natively — the 1292-line `ad_tests` file drags the ~30k-line
compiler it `use`s into its own binary, because the test bodies CALL that compiler (mostly
through `run_program`, which interprets source strings at runtime). The diet proved the
pulled-in compiler is ~97.6% of the bytes.

**The object already exists.** `rebuild-native.sh` stage E2 emits the whole compiler unit as
a C-ABI application library → `compiler/target/native/interp.o` (2.8MB, present on disk),
exporting bare `ax_<name>` symbols under `--export-dynamic` (`ll_sym` cabi=1,
`llvm.ax:37`). `scripts/ax:39` ALREADY sets `AX_INTERP_LIB=interp.o` — but only `axc build`'s
effect-degrade uses it (`build_interp_at`, `emit_interp_wrapper` `:4630`). `axc test`'s twins
ignore it.

**The FFI shape is proven.** `emit_interp_wrapper` shows the exact pattern: `declare i64
@ax_run_program(i64)`, then `call i64 @ax_run_program(i64 %s)` with the same tagged-value ↔
exit-code contract. A test body's `run_program(src)` is an ordinary named `ACall` that
`ll_call` already lowers to `call i64 @ax_run_program(i64 %s)`. So: when `AX_INTERP_LIB` is
set, have `axc test` emit the compiler-provided fns as **external declares** (satisfied by
`interp.o` at link) instead of defining them — reusing the diet's `ll_funcs` skip machinery
(`llvm.ax:3661`), plus a `declare` for each skipped-but-called symbol. The unit's ftable
shrinks from ~2672 fns to the test unit's OWN fns (test bodies + `tst_runner` + local
helpers). The compiler's bytes are paid ONCE in `interp.o`, not per-unit.

**Estimate.** Emit drops from ~19GB (whole compiler) toward O(the unit's own fns) — the
`ad_tests` file is ~1300 lines of small test bodies, so single-digit-GB or below. The
front-check child (~5.6GB) then becomes the new ceiling → peak plausibly **25GB → ~6GB**.

**What breaks / the honest risks.**
- **Provenance.** `unit_of_file` (`llvm.ax:5476`) flat-concatenates the use graph, losing
  "which module defined this fn." The clean split: intersect the merged ftable's fn names
  with `interp.o`'s exported symbol set (a `nm` read, or re-derive from `interp_src_path`'s
  ftable) — names in both → `declare` external; names only in the test file → emit.
- **Row-specialization.** The compiler monomorphizes per-fn (the 5ccu/j8g4 discipline). If a
  test forces a NEW specialization of a lib fn that `interp.o` never emitted, the symbol is
  missing → link error. LOW risk for the `run_program`-heavy units (fixed `str→i64`
  signature, already in `interp.o`); higher for units calling generic compiler internals
  directly. Gate on it: a link failure falls back to today's full-emit path.
- **rt.ll / value-model agreement.** The unit and `interp.o` must share ONE `rt.ll` — they
  do (`build_interp_at` links the same `rt.ll`; `emit_interp_wrapper` omits `ll_declares` to
  avoid redefining the floor). The test-unit-riding path inherits that discipline.

**Recommendation. YES — the single highest-leverage change for the gate.** The mechanism,
the object, and the FFI all already exist for `axc build`; F3 is extending them to
`axc test`'s twins. Ship behind the existing `AX_INTERP_LIB` gate with a full-emit fallback.

## F4 — GC-for-AOT: does `AX_GC=1` move the wall?

**It works today.** `rebuild-native.sh` stage E (`:91`) runs `AX_GC=1 axc emit … axc_main`
— the compiler compiling ITSELF under the collector — and asserts `gen2 == gen3`
byte-for-byte. So the fixpoint's heaviest compile already runs green under the collector.

**Cost.** ADR-0119 measured on the whole-compiler self-emit: 1.7s untracked → 12.8s
tracked-no-collections → **30–50s with collections (~7–25x)**. Time is already the gate's
OTHER problem (>50min suite).

**Does it move the memory wall?** Partially and not for free. The collector would reclaim
the emit phase's TRANSIENT churn (the join_nl tree, superseded AST, intermediate concats —
exactly the 2.3KB-per-byte pile). But the LIVE set at emit peak — the ftable plus every
`$fns` string still pending the final join — is reachable and NOT collectable until the join
completes. So `AX_GC=1` shaves the transient multiplier at a 7–25x time cost, without
touching the O(module) live accumulation that F2/F3 attack structurally.

**Recommendation. NO as the primary fix; YES as a measured safety valve.** Reason from the
recorded numbers: the wall is live accumulation, not just churn, so the collector can't move
it far, and the time cost is prohibitive at suite scale. Keep `AX_GC=1` as the documented
per-unit escape valve for a unit that tips the cap before F2/F3 land.

## F5 — The cheap interim: unit splitting

**Split candidates by size:** `ad_tests` (1292 lines — the giant), `natdim_tests` (785),
`effectfloor_tests` (698), `diag_tests` (643), `quantumdyn_tests` (432), `mult_tests` (405).

**The honest verdict: nearly useless ALONE.** The suite's per-unit process model already
isolates each unit, but splitting `ad_tests` → `ad_tests` + `ad2_tests` does NOT halve the
peak: BOTH halves still `use` and (via `run_program`) statically reach the whole
interpreter/compiler core, so BOTH halves still emit ~the whole compiler → each still
~24GB. This is the same reason the diet bought only 2.4%: the wall is the imported compiler,
not the test-body count. Splitting helps WALL time (more parallelism, smaller marginal
test-body term) but does not move the memory wall.

**Recommendation. ONLY atop F3.** Once F3 makes per-unit peak = O(the unit's own fns),
splitting becomes a real linear lever and `ad_tests` is the first candidate. Before F3, do
not spend effort here expecting memory relief.

## F6 — The scale doctrine (what this buys USER programs)

A user's large single program hits the SAME emit accumulation: `compile_ll` → one
`emit_ll_program` → the O(module) string pile. F3 and F5 are gate-specific (they exploit the
interp-twin structure — a user program is not a twin). **F2 is the one that transfers
directly**: streaming emit caps ANY program's emit-phase heap at O(largest fn), independent
of module size, so a user compiling a 100k-line program pays O(one fn), not O(everything).
That makes F2 the doctrine-level fix — the wall the language must not have if it is to
compile real programs — and F3 the gate-level fix that stops the self-host suite from being
the thing that tips the cap first.

---

## The fix ladder (recommended order)

1. **F2 (streaming emit)** — the keystone; converts four post-emit string scans to `ctr`
   flags, then streams defines to an fd. Caps emit at O(one fn) for EVERY program (F6).
   Re-bless-clean by construction (same bytes, same order).
2. **F3 (interp-twin rides `interp.o`)** — the gate's biggest single drop (~25GB → ~6GB
   estimated); reuses machinery that already ships for `axc build`. Behind `AX_INTERP_LIB`
   with a full-emit fallback.
3. **F5 (unit splitting)** — only after F3, then linear.
4. **F4 (`AX_GC=1`)** — documented per-unit safety valve, not a structural fix.
5. **F1 (manual arena)** — subsumed by F2; do not pursue the whole-compiler form (unsound
   under the current `Dyn` aliasing).

## §-for-the-critic

- **"Just turn on the GC."** F4: it runs today (gen3 stage) but shaves only the transient
  multiplier at 7–25x time, while the O(module) live set — the actual peak — survives
  collection until the join completes. The suite is already >50min; 7–25x is a non-starter.
- **"F3 is a special case that rots the emit path."** It reuses `AX_INTERP_LIB` +
  `emit_interp_wrapper`'s exact FFI, already shipped and gate-tested for `axc build`. New
  surface is a name-set intersection + declare-instead-of-define, gated with a fallback.
- **"F2 will break the fixpoint."** Streaming changes WHEN strings leave the heap, not WHICH
  bytes or their order. Emit in the current gbuf→buf→sbuf order and `gen2 == gen3` holds;
  the marker→flag conversion is the only logic change and is behavior-preserving (the flag
  is set at the same site the comment was planted). Re-bless per CLAUDE.md regardless.
- **"The diet already tried this."** The diet pruned by REACHABILITY (dead code); F3 prunes
  by RELOCATION (live code moved into a shared `.o`). The diet's own finding — the live set
  IS the interpreter — is precisely why relocation, not elimination, is the remaining lever.
- **"Provenance after flat-concat is hand-wavy."** It is a `nm interp.o` symbol read
  intersected with the merged ftable keys — mechanical, and wrong only toward the SAFE side
  (a mis-classified unit-own fn just emits, as today; a mis-classified lib fn link-fails
  loudly and hits the fallback).

*Beads to file on acceptance: F2 (streaming emit + marker→flag side-list), F3
(`axc test` twins ride `AX_INTERP_LIB`), F5 (`ad_tests` split, blocked on F3). Under
`artex-jzbq`.*

---

## CRITIQUE FOLD (2026-08-29, the adversarial critic — source-read only, gate live; THE FOLD BINDS)

The critic verified the consumer enumeration COMPLETE (all six emit-consuming drivers,
call-site counts exact; doc/spec/verify/repl/lsp never call `compile_ll`), the F3
arithmetic SANE (backed by the diet's 2.4%-by-bytes fact — no new probe needed), the F1
rejection CORRECT, and F4's "works today" real (rebuild-native.sh:91). Six findings
correct this brief:

- **NEW-1 (F2, minor).** `rn_hash` (llvm.ax:4684-4690) is an omitted PARTIAL consumer:
  `run_native`/`run_gradient` hash a bounded 4096-byte prefix + `len(ir)` for the /tmp
  stem. Not a whole-string scan; a streaming emit must still supply the prefix + length
  (or a running hash) on those probe paths. Non-gate.
- **NEW-2 (F2).** The flag conversion needs FIVE flags, not three: `$eff_seen` planted at
  the SEVEN real `@ax_eff_*` call-emit sites (1771/1802/1818/1837/2805/3253/3424 — the
  brief conflated them with the three MARKER planters), plus THREE priority-ordered
  marker-message flags (`$ccu_msg`/`$oyr9_msg`/`$j8g4_msg`, read 5ccu > oyr9 > j8g4 per
  `marker_err`:4802 — a single first-planted `$marker` returns the WRONG message when an
  oyr9 marker lands before a 5ccu one), plus `$main_emitted`. The needle `"call i64
  @ax_eff"` never matches `declare` lines, so the flag is correctly a CALL flag; the
  flag-at-emit form is structurally immune to the `ir_const_before` false positive — that
  subsumption claim stands.
- **NEW-3 (F2, LOAD-BEARING).** Under no-free, streaming to an fd and dropping the
  strings reclaims NOTHING — every byte stays mapped to the process peak. F2's heap win
  comes from **`mem_free` of the emit-local scratch** (the line strings + concat churn),
  not from the fd write. `mem_free` is callable from .ax (llvm.ax:5860/5873 precedent);
  the soundness question is exactly F1's single-ownership audit, LOCALIZED to the emit
  buffers — plausible there (`buf`/`gbuf` line strings are fresh and emit-local, not
  aliased into `ftable`/`ctr`), but it is an audit F2 must carry, not a freebie.
- **NEW-4 (F2, quantitative).** By this brief's own byte decomposition, streaming alone
  removes only the MINORITY of the 2.3KB/byte pile: the resident joined string +
  `join_nl` nodes (~O(S·17) ≈ ~136MB for an 8MB IR). The DOMINANT term — the per-line
  `${}`-concat churn — is built regardless of streaming and stays resident without
  NEW-3's frees. "F2 deletes the ~19GB dominant term" is unsupported without the
  `mem_free` discipline.
- **NEW-5 (F2, fixpoint).** "Same bytes, same order → gen2==gen3 by construction" is
  overstated: string globals are trailing-discovered (`ll_str`:991-1003 pushes into
  `ctr["g"]` as a side effect DURING define emission; the final join is gbuf THEN buf
  THEN sbuf, :4160), so globals-first streaming is impossible directly. The workable
  scheme: stream defines to a temp fd, hold the small `gbuf` in memory, write
  gbuf + cat-temp at the end — preserving byte order but capping at
  **O(gbuf + sbuf + largest define + surviving churn)**, NOT O(one fn). On the
  self-compile path `sbuf` is empty, so the fixpoint survives — but via a real re-bless,
  not "by construction."
- **NEW-6 (F4, stale anchor).** The 7–25x cost figure predates ADR-0121 (artex-zyqi):
  per-allocation tracking is **~1.6x on whole-compiler emits** (rebuild-native.sh:22's
  own words); the 12x figure was the pathological 1e9-alloc interpreted loop, not a
  compile load. The F4 verdict SURVIVES REINFORCED with the honest justification
  inverted: AX_GC=1 is cheap on compile loads precisely BECAUSE it cannot move the wall
  — the adaptive threshold (`max(base, 2·live)`) chases a monotonically-growing live set
  that nothing can collect until the join completes. "Cheap because uncollectable," not
  "prohibitive."
- **F6 corrected.** `ax build`/`ax run` pay `unit_check_err` IN-PROCESS (5668/5708) before
  the in-process `compile_ll` — only `ax test` forks the front-check. So F2 caps the emit
  TERM but the build/run PROCESS peak retains the check-tier accumulation: "halves at
  best" unless build/run also fork the checker (the natural companion, now named).
- **F1 example sharpened.** The concrete aliasing instance: ONE mutable `ft` threads
  parse→elaborate→emit (`elaborate(ft, …)` at 4609 mutates body nodes in place;
  `emit_ll_program(ft, …)` reads the same cells) — "the AST after parse" has no referent
  distinct from live emit input. Rejection unchanged.

**The critic's ladder recommendation: INVERT to F3-first.** The owner priority is the
gate's memory wall; F3 delivers the measured ~25→~6GB with shipped machinery and a
pre-clang fallback the critic showed is implementable via the aw1k precedent
(`reserved_collision_err`:5544 — intersect called-but-skipped symbols against
`interp.o`'s export set BEFORE clang; this also catches the row-specialization risk as a
missing mangled symbol → loud fallback). F2 remains right as doctrine (F6) but is a
larger, subtler rebuild than this brief presented (NEW-2/3/4/5) and does far less for
the gate's actual pain. **F2-vs-F3 order is the owner fork** — this fold changes the
default recommendation from F2-first to F3-first.

---

## DECIDED (owner walkthrough, 2026-08-29 — ADR-0142)

- **Ladder order: BOTH AS PARALLEL LANES** (owner fork — widen, don't defer). F3 is the
  next MAIN gate-holder (after ADR-0141 closes); F2 runs as a worktree lane concurrently.
  Integration discipline: F3 lands on main first; the F2 lane rebases over it before its
  own gate. Collision surface acknowledged (both touch llvm.ax's emit region) — the
  rebase order is the mitigation.
- **F2 scope: FULL** (recommended, signed). F2 = streaming (temp-fd + held-gbuf, byte
  order preserved) + `mem_free`-of-emit-scratch (the localized single-ownership audit is
  part of the slice) + the FIVE flags (eff×7 sites, 3 priority-ordered marker msgs,
  main_emitted) + **fork-the-checker for `ax build`/`ax run`** (the F6 companion) — the
  honest user-facing cap, not "halves at best."
- F4 stays the valve with the corrected justification; F5 after F3; F1 stays rejected.
