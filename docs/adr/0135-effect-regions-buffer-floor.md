<!-- fable-5 · 2026-08-17 · context: bead artex-vrdb (the effect-regions-over-f32-buffers
     cliff), the DL-framework beeline's first move (2026-08-17 handoff) — gates T6 (tensor
     AD) and 3pai S5 (native statevector sim), and tizg's effect-spelled error surface.
     Produced by the options brief docs/design/effect-buffer-floor-options.md (probes
     /tmp/vrdb-probes p0–p5 at fe74339) and one adversarial probe critic (/tmp/vrdb-critic
     c1–c6; §6 of the brief is the fold): every anchor CONFIRMED; two LIVE bugs found on
     the cross-fn abort path (artex-lxdr: last-abort-wins tier divergence, native
     nontermination past an abort — probes c1/c1b); R2a confirmed sound (dead-block
     emission); R1 confirmed feasible (float = AVData("F64",[handle]) riding the native
     boxed cell; malloc'd pointers GC-safe by the registry-skip precedent); the directed
     spelling confirmed native over buffers (c4/c4b) with the NESTING re-closure caveat
     (c5). The brief's five forks were walked with the owner 2026-08-17 and signed in its
     §8; F3's original drawn-not-crossed posture was REJECTED by the owner ("not deferring
     stuff") and revised to spec-plus-mechanism-now. Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-18, V1–V5 all landed — V1 (0acb386) interpreter
  floor + exit-honest ladder; V2 (6f04f2e) lexical widening + afvm closed; V3 (1e845a9)
  remainder-kill + ab_drivable, lxdr closed, try-over-vdot NATIVE; V4 (f7b4aea) std/vec
  contract→effect, S1 reversed, AX0007 narrowed on 0vlh; V5 (28932bb) fresh-store
  analysis, replay differential tier-exact, std/vec driver-native. Suite 63/63 in the
  carrier unit, fixpoint byte-for-byte throughout. Follow-ups filed: artex-hkga (interp
  driver lacks the born check — the "never silently run by ANY tier" sentence holds
  native-only until then), artex-5ccu (undriven mult-0 in driver regions: native garbage
  clean-exit, the 17n0 with-region hole, P2).
date: 2026-08-17
bead: artex-vrdb (carrier); artex-lxdr (V3's bug); artex-afvm (V2 absorbs)
---

# ADR-0135 — Effect regions over the buffer floor: the three cliffs, birth-locality, and the degrade ladder's honesty

## Context

The numerics floor (raw f32 buffers, ADR-0050/0051) and the effect system are mutually
exclusive today: an effect region whose dynamic extent touches
`mem_alloc`/`load_f32`/`store_f32` falls off the native tier into an interpreter that
does not implement the intrinsics — loud per-call `unknown fn` errors, `AVInt(0)` per
call (eval.ax:1031), and a **plausible-wrong clean process exit** (probe p3: `try` over
`vdot` exits 0; the true answer is 32). ADR-0133 already closed the largest face
unnoticed: tail-resumptive `with` (ambient AND directed, cross-fn capability passing
included) compiles fully away over buffers (probes p1/c4/c4b — correct answers, zero
surviving `ax_eff`). There is NO native `ax_eff` runtime (link probe: undefined symbols;
the "runtime prompt" IR is a demotion marker) — so what remains is exactly: widen the
compile-away gates soundly, and make the degrade tier honest. Three distinct cliffs:

- **C1 abort**: `try_lexical_ok` admits only effect-op calls (llvm.ax:2819); the
  cross-fn path runs the POST-ABORT REMAINDER with a placeholder (llvm.ax:2013-2019
  store-and-return; single flag check at region end 2886-2889) — which is not only the
  blocker for intrinsic acceptance but two live bugs TODAY on intrinsic-free code
  (artex-lxdr): a second perform overwrites the abort cell (native 22 vs interp 11),
  and a nonterminating remainder hangs natively where the interpreter answers.
- **C2 replay**: the ms driver re-executes bodies; stores through pre-existing pointers
  double-apply — the rejection was partly load-bearing.
- **C3 degrade**: no interpreter buffer floor; unknown-fn never sets `@rtdeath`, so the
  ladder lies at the exit-code level.

## Decision (the five signed forks, brief §8)

1. **The degrade tier becomes honest and the floor exists (V1).** `eval_builtin` learns
   the measured family — `mem_alloc`, `load_f32`, `store_f32` as native passthrough
   (`mkf`/`fbox` bridge the AVData("F64") model), `isfix`/`tag`/`untag` as AV-tag
   dispatch (a passthrough would answer about the unwrapped word). Unknown-fn sets
   `@rtdeath` (eval.ax:1030 → the ADR-0134 M1 hard-exit plumbing): anything outside
   the floor dies at exit 1 instead of returning garbage as a clean exit.
2. **The abort cliff falls in two slices (V2, V3).** V2: `try_lexical_ok` admits
   mem-intrinsic and `ms_builtin_pure` calls (arg-position aborts land trailing code in
   the perform's dead block — critic-confirmed sound), and restores the leaked handler
   binder (artex-afvm). V3: the REMAINDER-KILL — after each `$ab`-threaded call, check
   the abort flag and `br` to the region exit — fixing artex-lxdr's two bugs, THEN
   cross-fn intrinsic acceptance rides free (post-abort nothing executes). Pins: c1,
   c1b, store-after-fail.
3. **Replay semantics + birth-locality are SPEC (V5 is the mechanism).** The language's
   driven regions have REPLAY semantics — a body may re-execute per resume; there is no
   continuation-capture tier and none is planned. Under replay, mutation is licensed by
   BIRTH-LOCALITY: a store is replay-transparent iff its target buffer was born in the
   current replay extent; escape-via-return of a region-born buffer is harmless (fresh
   cell per replay — the fresh-allocating-builtin precedent, llvm.ax:2069-2070; AMENDED
   2026-09-03, artex-jzbq.4: true under GC-AMBIENT allocation only — see the jzbq.4
   amendment below); a
   store through a pre-existing pointer (param, capture, outer read) is never silently
   run by any tier. V5 ships the v1 mechanism: the per-fn FRESH-STORE analysis in
   `ms_drivable` — loads and `mem_alloc` unconditional; a store licensed iff its
   pointer arg is a local transitively bound to a birth (`mem_alloc` or a
   fresh-writing call) within the walked body; everything else → the (now honest)
   interpreter tier. The capability-object rung's grade-carried escape annotation
   later upgrades the syntactic under-approximation to a typed fact and opens in-place
   variants under lin ownership — an upgrade path, not a prerequisite. Recorded
   aligning fact: std/vec v1's "fresh buffer, never mutate inputs" discipline IS the
   fresh-store condition; the whole surface qualifies.
4. **std/vec's error surface migrates (V4): contract→effect, nan stays.** Contract
   violations (`vget`/`vzip`/`vmin`/`vmax` class) become `performs vec_fail`
   (ADR-0091 declared-Failure posture) — natively, via V3. IEEE-nan results remain
   nan: poison-where-IEEE-says-poison is the float model, not an error. The vec.ax
   header's recorded S1 finding ("the effect-spelled error is UNUSABLE") is reversed
   and the header rewritten.
5. **Ladder V1→V2→V3→V4→V5** (V4 before V5 — it needs only V3; banks the tizg
   handshake early). Stop-per-slice dispatch, one gate-holder, pathspec-scoped
   coordinator commits, gate + re-bless per slice.

## Consequences

- The degrade ladder stops lying: demoted numerics run slow-but-CORRECT; everything
  outside the floor dies named at exit 1. (ADR-0085's doctrine, made true again.)
- tizg's error-surface blocker dies at V3/V4; 3pai S5's gate is open NOW for
  top-level/evidence-passed shapes and fully open post-V5 (the c5 nesting re-closure
  is repaired automatically when `ms_nested_ok`'s `ms_drivable` widens — no slice).
- T6 stands on the birth-locality spec with the mechanism already present; its design
  session decides granularity, not soundness.
- NOT done here: native `ax_eff` runtime (compile-away remains the strategy);
  in-place buffer ops (grade-carried ownership, the capability-object rung); effect
  placement semantics (`with GPU {}` — L3).

## Execution ledger

- V1 (interpreter floor + @rtdeath honesty): 0acb386 — is_mem_builtin/eval_mem (floor
  family as native passthrough + AV-tag dispatch, kept OUT of is_builtin: the
  ms_builtin_pure replay allowlist stays V5's line); @rtdeath at unknown-fn; demoted
  probes p2/p3/p4 flip to true answers (255/32/255), unknown-fn exits 1; six pins in
  effectfloor_tests (50/50); fixpoint held, seed re-blessed. DEVIATION LEDGER: the
  brief's p5 "true answer 9" was an arithmetic slip — the tier-coherent answer is 8
  (verified differentially, intrinsic-free analogue equal on both engines); 8 pinned.
- V2 (lexical widening + binder restore): 6f04f2e — try_lexical_ok's ACall arm admits
  is_mem_intrinsic + ms_builtin_pure (args lexically ok); user fns/ALam stay rejected
  (V3's line). p4 demote→native (exit 255, zero ax_eff); arg-position-abort store shape
  tier-agree (97/4); artex-afvm CLOSED via dict_copy-scoped handler emission (leak probe
  96 vs leaked 181). Three pins (53/53); fixpoint held, seed re-blessed. NOTE for later:
  the unit's native pins are IR-property pins (compile_ll ax_eff scan) + run_program
  value pins — the unit itself rides the fallback tier; native-exit pinning machinery
  would live in ax-test.sh's example-exit sweep if ever needed.
- V3 (remainder-kill + cross-fn acceptance; artex-lxdr): 1e845a9 — perform sites
  transfer at the store (@abx region label / variant early-ret); post-call flag checks
  on every threaded call; first-abort-wins STRUCTURAL and tier-coherent (c1 22→11,
  c1b hang→42, store-after-fail survives). msw_* walk with strict (ms_drivable) and
  wide (ab_drivable, +is_mem_intrinsic) wrappers — the driver gate byte-identical, V5
  line held (nesting guard demotes). try-over-vdot NATIVE exit 32, zero ax_eff — the
  bead's headline reversed. artex-lxdr CLOSED. Five pins (58/58); fixpoint, re-blessed.
  Note: V1's p6 honesty probe now runs native (its load64/store64 shape was consumed
  by the widening) — the honesty pin itself rides run_program_exit, unaffected.
- V4 (std/vec contract→effect migration): f7b4aea — VecFail (ghost, codes 1-4) declared
  in the library; vfill/vget/vmin/vmax/vzip contract paths → performs vec_fail (vzip's
  row mixed `vec_fail, E`); vsqrt nan kept; vnanvec dead+deleted. Headline: importing
  unit's try{vget(v,9)}handle VecFail NATIVE exit 255 zero ax_eff — the S1 finding
  reversed end-to-end; unhandled = named artex-17n0 error. STEP-0 FINDING (recorded on
  artex-0vlh): the AX0007 pub-effect wall does NOT fire for handle-position effect
  names — ops/effects resolve over the assembled unit (dep_modules_of flat ftable);
  the wall is only selector-imported perform spellings. std_vec_tests migrated
  (10/10), the one nan-path pin (vsqrt) unchanged, no non-vec pin shifted; no
  selfhost source touched, fixpoint no-op.
- V5 (fresh-store analysis; birth-locality mechanism): 28932bb — born-set threading in
  the strict msw walk (fr_pure_mem/fr_birth/fr_fresh/fr_returning); p5 NATIVE 8; gr[2]
  replay differential tier-exact 16/16; store-through-param and RMW-outer both still
  demote (the line holds where it must); real std::vec under a non-tail driver NATIVE
  (the aligning fact cashed — the tizg/T6 handshake); sanctioned c5g flip. DEVIATION
  LEDGER (acceptance-forced, ADR-grounded): the birth/mutator sets extended beyond the
  mem family — list/dict are births, push/insert are born-target mutators (the
  fresh-allocating precedent's own argument), and $loop$ hoisted helpers inherit
  born-ness positionally (they ARE the source body; ordinary fns stay born-empty).
  STAY-REJECTED line as dispatched: mem_realloc/mem_free/memcopy/hashslot/call3/call6/
  sys_*. Two pre-existing findings beaded: artex-hkga (interp replay double-applies
  outer stores silently — r3 measured 33 both tiers), artex-5ccu (undriven mult-0 in a
  driver region: native garbage, clean exit, pre-V5-verified).

## Amendment (2026-09-03, artex-hkga): the interp-side born discipline — decision 3's law made true on BOTH tiers

Decision 3's sentence "a store through a pre-existing pointer is never silently run by
any tier" was native-only until now: the V5 fresh-store gate REFUSES to drive such a
body, but the interpreter it demotes to replayed it with no born check — the r3 shape
(RMW on an outer buffer under a non-tail driver) double-applied silently, 33 for 23,
clean exit. The law now lands on the interp tier DYNAMICALLY, exact where the native
walk is a syntactic under-approximation (eval.ax `eval_mem_born` / `resume_ms`):

- **Run 1 is unchecked.** `eval_with`'s initial evaluation is the one-shot run every
  demoted body is owed — a drop clause, a tail-resumptive op, or a perform-free body
  never replays, and mutating outer state once is that run's ordinary meaning.
- **Every re-execution opens a fresh born set.** `resume_ms` seeds `"$born"` into the
  re-exec env per run; `mem_alloc` during a checked run records its pointer (and
  `mem_realloc` of a born pointer keeps the result born). The nested-`with` rule falls
  out for free: an inner frame's re-exec overwrites any outer set its snapshot
  captured — inner replays are their own extent, exactly the V5 walk's rule.
- **A replayed raw store through a non-born pointer dies NAMED** (`store_f32`/`store64`/
  `store8` whose subject rides an AVInt — the mem_alloc passthrough convention): loud
  line + the `@rtdeath` exit poison + the `$abort` unwind, so the store never applies.
- **The born set rides the run's dynamic extent** (`is_eff_key` carries `"$born"`
  through seed_call/seed_clause/fill_gaps like `"$ts:*"`), so the dynamic check is
  EXACT: the store-through-param shape the native walk demotes runs CORRECTLY here
  (each replay's `mem_alloc` is fresh-born; the pinned value 12 is unchanged) —
  the interpreter is now the semantic reference the syntactic gate under-approximates.

Tier agreement per pinned shape: born-store replays answer identical values on both
tiers (the V5 differentials, unchanged); non-born-store replays are refused on both —
native at the drivability gate (demotion marker), interp at the first replayed store
(named death, exit 1). DRAWN LINE (scope-honest residual, recorded on artex-hkga): only
the raw-pointer store family is checked — a `store64`/`store8` through a Str/F64 CELL
(the bxnr.10 machine-word seam) and the in-place growers `push`/`insert` remain
unchecked under interp replay. Pins: effectfloor_tests
`test_v5_rmw_outer_buffer_still_demotes` (the r3 shape, silent 33 → exit 1 named) and
`test_hkga_gr2_outer_store_dies_named` (the gr[2] twin).

## Amendment (2026-09-03, artex-jzbq.4): the harmless-escape note tightened — "under GC-ambient only" — and the replay pin

Decision 3's parenthetical "escape-via-return of a region-born buffer is harmless (fresh
cell per replay)" was written when every birth was a GC-heap cell the collector kept alive.
It is TRUE under GC-ambient allocation only, and became FALSE the moment ADR-0153's region
arenas landed (artex-jzbq.3): a cell born inside `region(fn() => ..)` lives in an arena
that FREES at the bracket's exit, so every escape — the call's tail value, a store into a
pre-existing container, a `mem_free`, or a value crossing the perform/trail boundary — is a
use-after-free once the arena reclaims. (In this ADR's own vocabulary "region-born" meant
born in the current REPLAY extent; ADR-0153 narrows the word to arena-born. The replay
sense stays harmless; the arena sense does not.) The jzbq.4 enforcement, both tiers:

- **Check tier** (grade.ax `rgn_*`, AX0032): the `region(fn() => ..)` body refuses NAMED
  where the escape is provable — tail value, store-into-outer, `mem_free`-of-born (ADR-0153
  row 17's static half), multi-shot op argument (row 9's static half). Fixnums stay free to
  escape (the flagship idiom). The walk is an honest under-approximation; its law comment
  names the uncovered shapes.
- **Record tier** (row 9, the trail law): the trail is the ONE cross-replay channel, so a
  region-born pointer reaching a record point dies NAMED there — natively the driver
  range-checks the live-arena extent registry (rt.ax `ax_ms_rgchk` at `ax_ms_perform_op`'s
  frontier arg slots and `ax_ms_extend`'s resumed value); the interp twin tracks list/dict
  births on the `"@rgn"` ftable channel and refuses at `perform_capture`/`resume_ms`.
  Dynamic-primary, static-where-visible: a one-shot/tail-resumptive perform records nothing
  that survives the run, so only trail records are refused — the static arm fires only on
  visible multi-shot shapes, never on the safe one-shot crossing.

**The pin (ADR-0153 row 9, verbatim, binding):** **"replay is load-bearing for memory
safety — a continuation-capture tier re-opens artex-jzbq.1 and jzbq.4's law."** This ADR's
decision 3 sentence "there is no continuation-capture tier and none is planned" is now a
MEMORY-SAFETY invariant, not just an implementation posture: a captured continuation closes
over arena pointers — a third escape channel invisible to both the tail refusal and the
record-point checks (the literature is unanimous that lexical regions + re-enterable
captured continuations need a full revocation apparatus). Any future tier that captures
rather than replays must re-open artex-jzbq.1 (the doctrine) and jzbq.4 (this law) before
it lands.
