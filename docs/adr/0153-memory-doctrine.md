# ADR-0153: The memory doctrine — memory as a capability row, three intrinsic handler families

- Status: accepted (owner-signed 2026-09-03 — the full brief → critic → fold → walkthrough
  pipeline; the signed artifact is `docs/design/memory-doctrine-options.md` at `55028e1`, whose
  §7 decision table [17 rows] is normative; `memory-doctrine-critique.md` is the adversarial
  record, `memory-gr-collision-spike.md` the fork-1 evidence)
- Beads: artex-jzbq (the epic, front B), jzbq.1 (this decision), jzbq.2 (the spike, closed),
  jzbq.3-.6 (the rungs)

> Changed by ADR-0241 (2026-12-27): programs may also use and write other allocators. The rules for `Region` stay.

## Decision (the table compressed; the brief's §7 is the line-by-line law)

**The thesis.** Memory is ONE capability row (`Alloc`) with THREE handler families — the GC'd
heap (ambient default), region-scoped arenas, and proved-manual — and the gradient thesis
applies to memory as to typing: untyped code gets GC, typed code can take regions, proved code
can take `free`. Crossing is a handler boundary, not a dialect. `Alloc`'s handler family is
**intrinsic and closed**: allocations are not performed ops — the mechanism is the interposer
consult (the bxnr.11 counter shape), not the handler stack — so user-defined Alloc handlers
are out of scope.

**Fork 1 — regions-first** (over Perceus-RC-first), spike-decided: Artex multi-shot is REPLAY,
not continuation capture, on both tiers — a region inside a replay extent re-runs per resume,
fresh arena per run; the collision that kills lexical regions elsewhere (Yarrow 2026's
revocation apparatus) dissolves. Perceus-shaped drop insertion remains a possible later
native-tier optimization, never the doctrine mechanism.

**Fork 2 — Option C′**: ambient-with-scoped-override; `performs Alloc` PARSES BUT
CHECK-REFUSES NAMED ("reserved: jzbq.6") in v1 — the spelling is reserved, never decorative;
jzbq.6's first real-semantic candidate is the negative-polarity alloc-free assertion.

**The three laws the critic added (rows 15-17), binding on the prototype:**
- **Clause-allocation law**: handler clauses allocate in their INSTALL scope — compiled clause
  entry restores install-time `region_in` depth (driven clauses safe by driver timing; the
  tail-resumptive inline clause was the hole).
- **Direction law**: arena→tracked references are legal because LIVE ARENAS ARE CONSERVATIVE
  MARK ROOTS (an arena-extent registry, scanned like the machine stack — a jzbq.3 deliverable;
  a mark-invisible arena is the bxnr.11 bug class shipped intentionally). Tracked→arena
  references outliving the region are the escape class (jzbq.4).
- **`mem_free` × region exclusion**: region-born and manually-freed are mutually exclusive
  provenances — check-refused where freshness is visible; **at the runtime floor an
  arena-interior free is VOID, not a death** (amended at the jzbq.3 review, evidence-compelled:
  the d235c6f prototype shipped the free-in-region loud death and the first flagship review
  probe — `keys()` on a grown dict + sorts inside a `region()` — died on the stdlib's own
  transient-scratch discipline, rt.ax's `ax_keys`/`ax_idx_build` legitimately freeing scratch
  the region made arena-born). The arena owns reclamation (talloc-style): the interposed
  `@free` still range-checks the live-arena registry, and a hit returns without touching the
  memory — `__libc_free` never sees an interior pointer, which is the corruption the check
  exists to prevent; the stdlib transient-scratch discipline stays legal inside regions. The
  USER-facing exclusion (free-of-region-born is a program error) stays check-tier: jzbq.4's
  freshness-visible refusal, subsumed by jzbq.5's provenance obligation.

**The pins and gates:** the jzbq.4 escape law is a NAMED REFUSAL in the cap_region_walk shape
(not the birth-locality demote); the ADR-0135 amendment it carries additionally pins
**"replay is load-bearing for memory safety — a continuation-capture tier re-opens
artex-jzbq.1 and jzbq.4's law."** artex-hkga closes before jzbq.4 claims the both-tiers law;
jzbq.5 (proved-manual) is gated on artex-ct6w (call-site where-arg discharge). The ADR-0050
floor stays honestly unsafe — jzbq.5 shrinks it, never absorbs it. Debug builds may add
generation checks on tracked-shape arena derefs (row 7); `ax check` notes a region that
demotes to a GC no-op (row 8). Arena-per-run vs driver-exit hoist is MEASURED in jzbq.3, not
decided by argument (row 6). Front A's arena-per-phase win is mid-process reclamation under
the monotone live set, contingent on jzbq.7/.8 making front-half references dead (row 14).

## Consequences

- The memory wall (ADR-0142) gets its mechanism: reclamation without the collector's
  per-allocation tax (1.7s→12.8s→30-50s on self-emit) and without per-builtin surgery — the
  interposed `@malloc` is the single chokepoint.
- Safety is structural (scope = lifetime, checkable, difftier-gated) where control is taken,
  ambient (GC) where it is not, and proof-carried where it is absolute — no borrow checker.
- Every rung lands under the ADR-0152 differential gate from day one.

## Ledger

- jzbq.1 (the doctrine): **SIGNED** — this ADR; docs at `817a070`/`6e1fbff`/`55028e1`.
- jzbq.3 (Region prototype, rows 6/12/15/16/17): **LANDED** (`d235c6f` + the row-17 amendment
  `cfdb470`). All five rows: the region_cur/region_stk machinery over the untracked path (IR
  identical GC/non-GC, fixpoint held); row 16 arenas-as-mark-roots with the negative-control
  proof (removing the scan flips the pin — genuinely load-bearing); row 15 clause-install-depth
  landed WITHOUT the stop-hatch (both install lanes bracketed; named residual: break/continue
  across a with boundary, no shipped shape); row 17 amended at review — the loud death broke
  the stdlib's transient-scratch discipline (keys()/dict-growth inside a region was fatal), now
  VOID with the range check kept and the voided-counter proving __libc_free never sees interior
  pointers; row 6 measured: arena-per-run ~15% faster than driver-exit hoist at the hot
  backtracking shape. Surface: lib/std/region.ax fn-scoped region[E], escape class named
  unchecked (jzbq.4). region_tests 7/7 + dyn twin 5/5, both diff CLEAN under the ADR-0152 gate;
  flagship stdlib-inside-region pins adopted from the review probe (200/400, the exact config
  that killed d235c6f).
- jzbq.4 (escape law + ADR-0135 amendment + the replay pin; hkga gate): **LANDED** (the
  hkga gate closed at `b142399` first). Three layers, both tiers: (1) the CHECK-tier
  refusal in the cap_region_walk shape (grade.ax `rgn_*`, new code **AX0032**) — the
  `region(fn() => ..)` body refuses named on a provably region-born tail value (let-alias
  spines, both if arms, tail lambdas), a store into a pre-existing binding
  (push/insert/set/store*), `mem_free`-of-born (row 17's static half), and a multi-shot op
  argument (row 9's static half); fixnums stay free to escape (the flagship idiom, pinned);
  the law comment names the uncovered shapes (interprocedural births, aliased outer
  targets, match-arm extraction, string/concat cells, laundered fixnum addresses — the
  ADR-0050 class both tiers skip identically). (2) the TRAIL law, dynamic-primary (row 9):
  the record points refuse a region-born pointer NAMED — natively `ax_ms_rgchk` (rt.ax)
  range-checks the live-arena extent registry at `ax_ms_perform_op`'s frontier arg slots
  and `ax_ms_extend`'s resumed value (exact, cold-path-only; AX_GC=0 has no arenas, so
  nothing frees and nothing checks — the honest no-op tier); the interp twin tracks
  list/dict births on the `"@rgn"` ftable channel with rid-liveness (a closed region's
  birth goes stale, matching the freed-arena registry) and refuses at
  `perform_capture`/`resume_ms`, with frame slot 4 pinning install-time region depth
  against the frontier's skipped-exit drift (the row-15 depth twin). (3) the ADR-0135
  amendment (dated 2026-09-03): harmless-escape qualified "under GC-ambient only" + the
  verbatim pin "replay is load-bearing for memory safety — a continuation-capture tier
  re-opens artex-jzbq.1 and jzbq.4's law." Row 7 (debug generation stamps) SKIPPED as
  vetoable scope: the 16-byte arena header has a spare word, but the check site needs a
  debug deref-lowering lane llvm.ax does not have — more than the slice. Pins:
  grade_tests (6 static, incl. AX0032 classification + the name-hijack guard + 4 legal
  shapes), effectfloor_tests (interp record-point death + outer-born clean + rid-stale
  clean), region_tests P7/P7b (native AX_GC=1 record-point death named / outer-born 42;
  P7's GC=0 run answers 7 — driven, hazard-free), regiondyn legal twins. Fixpoint
  byte-for-byte, both seeds re-blessed, suite green, difftier 72 clean / 2 pre-existing
  quarantined / 0 red.
- Row 14 (arena-per-compile-phase): **CLOSED AS SUPERSEDED-BY-EVIDENCE** (jzbq.9 stage-0 stop,
  no code cut). The row's premise — mid-process reclamation under the MONOTONE live set — went
  stale when L1/L2 (`a229118`) made the compile churn dead, achieving ADR-0142's L3 en passant:
  at HEAD the AX_GC=1 ladder is FLAT at the 0.51GB live-set floor through every phase boundary
  (25.3GB → 0.51GB; three-config matrix on artex-1fn5). An arena cannot reclaim below the live
  set, and regions are structurally inert at AX_GC=0 (plain-before-consult; null-state no-op —
  arming there is jzbq.6-adjacent redesign). THE MEMORY WALL IS RESOLVED as a dial: 10GB/18s
  (GC=0 batch) or 0.51GB/136s (GC=1). Successors: jzbq.10 (the region_result copy-out
  promotion primitive — doctrine-needed regardless), jzbq.11 (arena-per-phase re-chartered as
  the GC=1 wall-time lever, 135.7s → toward the 26.8s tracking bound).
- jzbq.10 (region_result, the copy-out promotion primitive): **LANDED**. The doctrine's ONE
  deliberate escape hatch — `region_result(v)` (lib/std/region.ax, over the `region_promote`
  intrinsic) deep-copies `v` into the AMBIENT allocation context and returns the copy, which
  legally outlives the region: regions can now return heap values, not just fixnum
  projections. THE LAWS AS LANDED: (1) NESTING — promotion goes ONE level out (the target is
  the arena desc's prev_cur@8, the depth saved at enter = exactly the context live after this
  bracket exits): a nested region's result lands in the PARENT's arena and dies with the
  parent; depth-1 promotes to the tracked heap. Mechanism: the row-15 depth-swap machinery
  reused verbatim (cur@112 swapped to prev_cur around the copy walk — every allocation takes
  the ambient path through the interposed @malloc's one chokepoint), rt.ax
  `ax_region_promote`/`ax_rres_copy`. (2) COPY — tag-directed (the ax_gc_mark_cell dispatch):
  Str/list/dict (hash index REBUILT fresh via ax_insert/ax_idx_note — the msvc.21 layout,
  never shared)/ctor/boxed-F64; fixnums identity; a word with no value-model tag crosses
  verbatim (the ADR-0050 foreign-word skip posture). (3) REFUSALS, the ax_eq walker's exact
  precedent: closures and $buf handles refuse NAMED (region-entangled captures/raw buffers —
  an honest refusal beats a subtle UAF); the 10000 depth cap turns cycles/pathological depth
  into a named death. (4) SHARING — value semantics, identity NOT preserved: no seen-map, a
  DAG fans out, post-promotion mutation of `v` never shows through the copy (documented; the
  cheap-seen-map cost was declined for v1 — duplication-with-documented-law). (5) OUTSIDE any
  region (and on any tier without GC state): the IDENTITY — the friendly law; aliasing
  between `v` and the result is out of contract to observe (the jzbq.3 "lifetimes
  unobservable" posture covers the no-op tiers' identity vs the armed tier's copy). (6) BOTH
  TIERS — the interp twin (eval.ax `rgn_promote`) REALLY deep-copies (mirroring the armed
  tier) and lands THE RID LAW: every fresh list/dict cell in the copy registers on the
  "@rgn" birth channel at the CURRENT-MINUS-ONE context — rid 0/unregistered at depth 1 (the
  copy crosses the perform/trail boundary LEGALLY, agreeing with native ax_ms_rgchk on the
  tracked-heap copy), the parent's rid when nested (a nested promotion crossing the trail
  while the parent is open dies named on BOTH tiers — the one-level law's sharp edge).
  (7) AX0032 — the static walk treats the call as the ONE deliberate birth-LAUNDERING point
  (structurally the rgb_born fallthrough; the law comment at grade.ax::rgb_born makes it
  load-bearing): the laundered twins of all four refusal classes (tail, let-spine,
  store-into-outer, gr[*] trail arg) check CLEAN. Pins: grade_tests (the 4 laundered legal
  twins), regiondyn (7 both-tier value pins incl. the END-TO-END — a region returning
  `region_result([1,2,3])` checks clean AND runs — the 12-key rebuilt-index dict, and the
  gr[*] trail-parity pin), region_tests P8–P12b (AX_GC=1 children: owner-introspected
  heap/parent-arena landing, deep-copy independence, closure refusal named, index at scale,
  the record-point legal crossing + the nested record-point death), regionres_tests (the
  interp twins over run_program_exit: rid-0 legal crossing, nested dies-with-parent, closure
  refusal, deep-copy/DAG fan-out, outside-identity, promoted-tail usable — a NEW
  minimal-import unit: the full compiler-importing set costs ~250s on the difftier interp
  arm and effectfloor already brushes the 300s cap, so the jzbq.10 interp pins live on the
  lexer→eval spine at ~30s instead). Fixpoint byte-for-byte, both seeds re-blessed. (Naming note: the runtime entry is
  `ax_region_promote`, not `ax_region_result` — a std fn `region_result` emits as
  `@ax_region_result`, so the rt name follows the intrinsic like ax_region_enter.)
- jzbq.5 (proved-manual, rows 13/17; ct6w gate): **LANDED** — the affine free-token discipline
  (docs/design/proved-manual-mechanism.md `22ea6f8` is the normative mechanism; the spike's
  recommendation implemented as written, no deviations). Discharge is the walk's OWN
  BOOKKEEPING — no solver, no VC IR change, no Z3: a direct `mem_alloc` on a let spine MINTS
  (birth-id keyed; `let q = p` shares the id — the rgb_bind spine precedent),
  `mem_free`/`mem_realloc` slot-0 CONSUME (second consume = double-free, positioned), ANY later
  occurrence of a name bound to a consumed id reports (any-use-after-consume: deref-after-free
  + escape-of-freed, one law). Affine, not linear — unconsumed at exit is legal (the wire.ax
  adopt idiom). Join law: freed-on-any-arm = dead (live-set intersection via dead-set union
  over dict_copy'd arm states); loops by the ADR-0116 hoisting (iteration balance clean by
  construction; free-of-state-param = free-of-foreign = the second-iteration double-free,
  zero loop-specific logic). SHAPE: the spike's second shape — a dedicated `mt_` walk
  (verify.ax::memtok_obls) BESIDE the sw_ machinery, not the sw_go facet: token effects must
  leak out of value position (sw_val's no-leak contract) and the facet would thread dead state
  through every loopinv/ct6w consumer on free-free units; the dedicated walk runs only on the
  `mem_free`-bearing minority (row-13 opt-in, per fn) and dissolves the leak delta by being
  one uniform effectful walk. MEASURED under the ct6w gate: emit.ax verify wall 12.67s →
  13.26s median (+4.7%, <10% — the facet was not needed and not built). The seven-row
  contract table (mt_contracts, data-shaped: produces/consume-slot/require-slots; requires
  discharged by the any-use law) is the declared source — v2 fn contracts join by declaration
  (the callsite_obls transport), never by table growth. Row 17 RE-DERIVED, no grade.ax
  sharing: check runs first (AX0032 R3 refuses visible free-of-born); mt_rgn_std + the rg
  flag are the belt (no minting inside a `region(fn() => ..)` bracket — interior alloc+use
  silent, laundered interior free refuses foreign, free-of-bracket-result refuses foreign).
  Lambda bodies walk in a FRESH context (an outer consume inside a 0..n-shot lam would forge
  a single-consume). Report: llvm.ax::mt_report, the `manual` line class between `callsite`
  and `refine` — remedy-naming sweep voice, positioned site + consume site, `d/N
  proved-manual obligation(s) discharged (token discipline)` close, freeze on free-free
  units, exit 0 (strict-mode = the shared ct6w P3). SOUND BY CONSTRUCTION: distinct births
  never alias, unknowns never acquire tokens — laundering yields false refusals only, never
  a false discharge. STDLIB SWEEP (the first adversarial user): lib/std CLEAN — rand/time
  trigger and discharge 1/1 each, zero false refusals on intra-fn idioms; zero REAL findings
  anywhere (no df/uaf line in shipped code); the 18 foreign reports (rt.ax 9× the
  `ax_cstr`-class helper-born frees + a loaded index, eval.ax 7 incl. the interpreter's own
  mem-intrinsic arms, lsp.ax 2× the `ls_buf_go` pass-through) are exactly the doc's designed
  v2 interprocedural-contract class, reported honestly. Pins: memtok_tests 20/20 (headline
  df+uaf positioned, escape-of-freed, clean matrix, time.ax scratch, adopt-affine, join +
  path-sensitivity, loop balance + state-param-as-loop, alias spine ×3, foreign param,
  laundered, realloc consume/re-mint + the didn't-move teach, region ×3, freeze, table,
  entry shape). Fixpoint byte-for-byte, both seeds re-blessed, suite + difftier 0 red.
  Inherits open: the strict-mode exit promotion (shared ct6w P3); the v2 interprocedural
  contract spelling (`lin`/`aff` on pointer params through callsite_obls — where the
  ax_cstr/sb/wire seam classes get tokens by declaration); the uninterpreted-predicate lane
  if the refusal list proves too tight; the §7 count-only-foreign report knob (unneeded at
  the current census scale: max 9 lines on rt.ax, zero real lines to drown).
- jzbq.6 (the doctrine surface — rows 5/8/12; the final core rung): **LANDED**. Four
  deliverables. (1) **`with Region { body }`** — the handler-spelled surface: `Region` is a
  RESERVED intrinsic handler name (row 1's closed family made spellable) — no declaration
  exists or may exist (`handler Region for ..` refuses NAMED, the msvc.32/ax_set collision
  precedent), and parse.ax DESUGARS the block to the exact fn-scoped enter/exit bracket
  (`$rgn$/$rgv$/$rgx$<tok>` binders, nesting-safe, unspellable), so lowering, the interp
  twin, msw drivability, replay-per-run, row-15 clause depth, and region_result nesting are
  ALL inherited from the jzbq.3 bracket with zero new lowering paths (IR stays byte-identical
  GC/non-GC). Consumers extended on the binder key: grade.ax cap_region_walk (AX0032 runs the
  full R1–R4 walk on the block with an EMPTY local set — outer names pre-exist the region;
  region_result launders identically) and verify.ax mt_go (the row-17 belt walks the interior
  fresh-context rg=1, NO mt_rgn_std gate — the intrinsic spelling has no name to hijack).
  With-form-only residuals named in region.ax's header: `:=` of an outer var to a born value
  (the uncovered rebind class) and break/continue crossing the bracket (the row-15 residual).
  The fn-scoped `region()` REMAINS — two spellings, one bracket. (2) **C′'s first real
  semantic** — the negative-polarity alloc-free assertion (`performs !Alloc`, the
  least-new-syntax choice: one two-token form in the row grammar C′ reserved, no new keyword,
  and the positive refusal can point at its twin): the positive `performs Alloc` now
  ACTUALLY check-refuses named (the brief's reserve-and-refuse, which had never been wired)
  and `!Alloc` is CHECKED (AX0033, grade.ax af_*) — builtins by TABLE (af_free_builtin is
  the v1 scalar floor: reads/loads/stores/set/memcopy/mem_free/exit/write; off-table refuses
  unknowable — the table grows by evidence), unit fns by the LFP (the ha6g shape: one
  direct-verdict walk per reachable fn + backward rank propagation, ranks strictly decrease
  along the report path so the refusal NAMES the chain hop-by-hop to the positioned birth;
  recursion/cycles clean by LFP construction, cycle-reached births still refuse), fn-values/
  closures REFUSED as unknowable (the named v1 law), ctor/closure cells, string
  interpolation (concat), float boxing (fval), and effect machinery all refuse named; a
  `!Alloc`-only clause declares NO effect row (the empty-row-means-pure spelling is
  untouched). (3) **Row 8** — the demotion honesty note (llvm.ax rg8_note at all three
  "effect shape not AOT-native" sites, keyed on the emitted `call i64 @ax_region_enter` so
  region-free units demote silently): "region is a GC no-op — the collector owns
  reclamation … the no-churn guarantee is native-tier only". (4) **The ADR-0119 amendment**
  (row 12, dated 2026-09-04): the three-provenance coexistence law in ADR-0119's own terms —
  tracked heap / live arenas (mark roots, interior-free void) / manual blocks
  (token-disciplined), the direction law, the void law, the loader carve-out cross-ref
  (ADR-0067/bxnr.11, consult order at the one chokepoint), and the AX_GC=0 posture (regions
  inert, checks still bind). Pins: grade_tests (with-form R1/spine/store/free refusals +
  legal matrix incl. nested/mixed/laundering + reserved handler name + `performs Alloc`
  reserved + the alloc-free matrix: clean recursion, clean cycle, raw floor, row-composed;
  direct positioned, transitive path verbatim, closure unknowable, poisoned cycle),
  memtok_tests with-form belt twins (interior silent, result-free foreign), region_tests
  P13 (the RRES shape end-to-end in the new spelling, GC=1/GC=0) + P14 (the row-8 note pinned
  BOTH ways), regiondyn with-form twins (value/nesting-mixing/region_result/multi-shot
  per-run), diag_tests AX0033 registry. Fixpoint byte-for-byte, both seeds re-blessed, suite
  + difftier 0 red. OPEN on the doctrine: jzbq.11 (arena-per-phase as the GC=1 wall-time
  lever), the v2 interprocedural token contracts (jzbq.5's named seam), row 7 (debug
  generation stamps, skipped as vetoable scope), and the af builtin table's evidence-driven
  growth.
- Row 14 consumption note (dated 2026-09-04, artex-jzbq.11.2): the compiler now CONSUMES its
  own Region machinery — per-ITERATION `with Region { .. region_promote(..) }` brackets around
  the per-fn rewrite bodies of elaborate's fields/arrays/boundary passes (parse.ax
  `elab_defs`/`elab_arr_defs`, typeck.ax `bd_defs`) and around the front-check per-def tc
  verdict (typeck.ax `def_err1_tc`/`def_err1_h`): each iteration's walk churn dies with the
  arena, only the retained record (or verdict Str) promotes out, and the ambient ftable insert
  stays OUTSIDE the bracket — the one-chokepoint law means an in-region insert into an ambient
  container would plant arena-born interior nodes there (the arrays pass routes its `used`
  markers through a bracket-local dict, merged post-exit). The evidence/spec passes and the
  grade chain REFUSED honestly: their walks insert into the ambient ftable mid-walk (lazy
  `$im$`/spz-clone caches; `@uls:`/`@rzs:`/`@aws:`/`@afst` seen-guards), the named jzbq.11.2
  escape class. Measured on ad_tests (26GB cap, same-HEAD baseline): GC=1 wall 144.5s → 122.6s
  (−15%), in-collect 120.1s → 99.8s, entry-visits 596M → 524M, peak 0.536 → 0.575GB (the
  promote-copy tax, under the 0.6GB gate); GC=0 byte-flat (regions plain-before-consult
  inert). Full ledger on artex-jzbq.11.2.
- Row 14 amendment (dated 2026-09-04, artex-jzbq.11.3): the GRADE-chain refusal above is
  DISSOLVED by the guard pre-seed — `@uls:`/`@rzs:`/`@aws:`/`@lseen:` are strict
  set-then-restore CYCLE guards (value 0 ≡ absent between walks), so seeding every reachable
  guard key to 0 before the per-def check loops (ugrade.ax `gd_seed_guards`: `$loop$` keys +
  a handler-name body scan) turns each mid-bracket guard flip into a fixnum overwrite of an
  EXISTING ambient key (rt.ax `ax_insert`'s update arm — zero allocation), which legalizes
  per-def brackets over def_err's grade tail (`def_err1_gd`) and check_grades_err's fn/clause
  verdicts (`gd_err1_fn`/`gd_err1_hc`). `@afst` remains the honest residual: a GROWING ambient
  memo (alloc_row_reason's LFP state), kept outside the bracket. The same rung added per-fn
  IDENTITY GATES to the fields/arrays/boundary/spec rewrite passes (`elab_any`/`arr_any`/
  `bd_any`/`spz_any` — the hz_any precedent: a trigger-free body skips walk, promote-copy,
  and re-insert), and one shared lex for the front-check twins (`tc_err_toks`/`gd_err_toks`).
  Measured pool verdict: the blocked grade pool was nearly EMPTY (entry-visits −3.4M of 517M)
  — the front-check child's span is parse-dominated, not grade-dominated; the identity gates
  are what paid (GC=0 peak 10.78 → 9.85GB, the first GC=0 peak cut of the program). The
  evidence pass stays ungated (its trigger set needs tc-level carrier typing under
  `@opinst` — a gate would degenerate or risk a silent seam miss).
- Escape-law amendment (dated 2026-12-25, artex-c6p, artex-55c, artex-msvc.52). (1) GROWTH IS
  LEGAL: an outer list or dict may grow inside a region. `@realloc` already kept a block in its
  birth arena; the blocks with no predecessor (first items/keys/values array, hash index) are now
  allocated where the container lives, and a region-born dict KEY is copied there (rt.ax
  `ax_rg_mem`, `ax_rg_key`). Growing an existing array is unchanged; a new key pays one test of
  its own header word. Each arena block's header names its arena, so the lookup does not scan chunks. This
  supersedes the row-14 remark that an in-region insert into an ambient container plants
  arena-born interior nodes; the stored VALUE must still outlive the region. (2) VALUES ARE
  REFUSED, not copied (a run-time copy would tax every store): AX0032 now also counts built
  strings, floats and other fresh builtin results as births, and follows what unit functions return
  through recursion, loops, `match` and nested brackets. A tail or stored value refuses when it is
  region-born on SOME path; `mem_free` and trail crossings still need EVERY path. A constructor
  without fields and a string literal are constants and may leave.
