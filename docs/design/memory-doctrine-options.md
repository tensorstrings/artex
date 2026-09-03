<!-- fable-5 · 2026-09-03 · bead artex-jzbq.1 (the memory doctrine brief), the W1b tuples
     pipeline: this brief → critic → fold → owner walkthrough. Design only — no
     implementation. Anchors verified on main at HEAD (60c327e). Inputs: the jzbq.2
     collision spike (docs/design/memory-gr-collision-spike.md, which BINDS fork 1),
     the in-repo evidence appendix (bead notes, 2026-09-02 scout), ADR-0011/0050/0067/
     0119/0121/0125/0135/0142/0152. Format precedent: docs/design/tuples-w1-options.md. -->

# The memory doctrine — options brief (artex-jzbq.1)

## 1. The thesis

Memory management is **one capability row (`Alloc`) with three handler families**, and the
language's gradient — the same one that runs from untyped to proved everywhere else — picks
which family a scope gets: **untyped code gets the GC'd heap** (the ambient default handler;
a program that says nothing gets safety), **typed code can take regions** (`with Region { }`
— a scoped handler whose scope *is* a lifetime, checked by the placement/birth-locality
machinery that already shipped, no borrow checker), and **proved code can take manual free**
(`mem_free` carries discharge obligations through the verification stack — "proof is one
more thing a grade carries", ADR-0125). These are **handler boundaries, not dialects**: the
same program can hold all three in adjacent scopes, and moving between them is installing a
handler, not porting code. GC becomes opt-*out* per scope rather than opt-in globally, which
is the only reading under which "memory safety AND absolute control AND opt-in GC" are
simultaneously true.

## 2. The three handlers, grounded

### 2a. GC-ambient (exists today — this handler is the status quo, renamed)

- **What exists:** the conservative mark-sweep collector, default-on wherever the interpreter
  runs, opt-in (`AX_GC=1`) for pure AOT-native (the ADR-0119 tier split). Every allocation in
  the process bottoms out at **one chokepoint** — the interposed `@malloc` (llvm.ax:5136; rt
  allocators and the inline float box all route there) — which is what makes "install a
  different handler for this scope" a mechanism and not a metaphor: a `region_in` counter
  mirroring the bxnr.11 `loader_in@96` ritual (llvm.ax:5143–5160) redirects *everything* with
  no per-builtin surgery. The untracked path already exists (`ax_raw_alloc`/`__libc_calloc`,
  llvm.ax:5030–5041).
- **What it costs (the honest numbers):** self-emit 1.7s untracked → 12.8s tracked at
  ADR-0119 measurement time → 30–50s with collections; the tracking-only tax is down to
  **~1.6x post-ADR-0121** (4.9s, ADR-0121:42). And ADR-0142's standing result: on the
  compiler's monotone live set, collecting cannot move the memory wall — GC is "cheap because
  uncollectable" there. The ambient handler is the right *default*, not the right *everything*.
- **What the doctrine adds:** nothing mechanical — a name. GC-ambient becomes the bottom
  handler of the `Alloc` row, exactly as the native root is the bottom of the `IO` stack
  (ADR-0011).

### 2b. Region handlers (jzbq.3 prototype + jzbq.4 escape law)

- **What exists:** (i) the chokepoint above — jzbq.3's feasibility note is that a bump arena
  on `ax_raw_alloc` behind a `region_in` counter covers the whole allocation surface;
  (ii) the **escape-refusal precedent**: `cap_region_walk`/`crr_tail_escape`
  (grade.ax:692–765) is a landed, *named, check-time refusal* for a capability escaping its
  `with`-region — jzbq.4's law has a shipped shape to mirror; (iii) birth-locality / the
  fresh-store analysis (ADR-0135 V5, llvm.ax:2750–2820) already classifies births and
  fresh-target mutations per replay extent, with `mem_free` on the STAY-REJECTED list
  (llvm.ax:2763).
- **What each rung adds:** jzbq.3 — the `with Region { }` scoped handler, arena outside the
  tracked heap, one `.ax` source both tiers (the interp may implement it as allocate-normally,
  GC-cleans-up, as long as observable semantics match — the std/json trick), difftier-gated
  from day one. jzbq.4 — the escape law: a region-born value may not outlive the handler
  scope, and (per the spike) may not cross the perform/trail boundary; escapes **refuse
  named** at check.
- **Honest gap to carry, not smooth:** birth-locality today **demotes** (msw_drivable
  tier-selection, llvm.ax:2903); it does not refuse. The jzbq.4 law is *new refusal behavior*
  in the cap_region_walk shape, not a re-badging of the demote. And the demoted-to tier has a
  hole: **artex-hkga** — the interp driver replays outer stores silently. Both are in §6.
- **What it costs:** an arena is cheaper than the collector everywhere it applies (no
  per-allocation tracking, no mark walk); the price is the static law and the coexistence
  discipline (§6, jzbq.6).

### 2c. Proved-manual (jzbq.5)

- **What exists:** the verification stack (L1 decidable floor + the native Z3 driver,
  ADR-0094/0098/0099) and the ADR-0125 result that obligations ride grades. `mem_free` exists
  at the floor (ADR-0050 as amended by ADR-0067) but is doctrine-less: the default model
  never frees, and freeing is honestly unsafe.
- **What the rung adds:** a surface `mem_free` carries no-use-after / no-double-free /
  provenance obligations, discharged statically; discharged = zero runtime cost;
  undischargeable = the code stays on the honestly-unsafe ADR-0050 floor (runtime-only, not a
  surface idiom). The ATS/Verus lane.
- **The prerequisite, stated plainly:** call-site refinement discharge **does not exist
  today** (artex-ct6w: `pos(x where x>0)` called with −5 passes check *and* verify). The
  call-site VC channel exists for dim equalities only (ADR-0129 tizg-S2); extending it to
  where-args is explicitly the prerequisite, and explicitly *not* a new body walk (the
  ADR-0125 lesson, the measured +45% sparse-key tax). jzbq.5 is **gated on ct6w** — see §7
  row 11.

## 3. FORK 1 — regions-first vs Perceus-RC-first: **DECIDED, pending owner veto**

The jzbq.2 spike (docs/design/memory-gr-collision-spike.md, landed at 60c327e) resolves the
collision that blocked this fork, and its recommendation is **regions-first**. Compressed:

1. **The gr[*] collision dissolves under Artex's own spec.** Multi-shot is *replay, not
   continuation capture* (ADR-0135 decision 3 — no capture tier exists or is planned). A
   region inside a replay extent is re-entered per resume: fresh arena per run, freed at that
   run's exit. The two residual hazards — a region-born pointer crossing the trail, and
   `mem_free` in a driven body — are respectively jzbq.4's escape class and the existing
   STAY-REJECTED demotion. Both already named.
2. **Regions extend machinery that shipped; RC builds a substrate that didn't.** Two
   mechanical arms on the ADR-0135 V5 analysis (arena-birth joins `fr_birth_builtin`,
   free-of-fresh joins the licensed mutators) vs per-cell headers, dup/drop in both tiers,
   and ownership inference.
3. **RC/GC coexistence is structurally the bxnr.11 bug class** (untracked cells invisible to
   the mark walk) re-opened at every RC/GC edge.
4. **The safety story stays structural and tier-honest** (scope = lifetime, difftier-
   gateable); RC's safety is one tier's inserted-op correctness with no twin to differ
   against.
5. **The multiplicity grade picking the strategy is real, in corrected form:** not "gr[*]
   never reaches native" but *the drivability walk decides per scope* — classical regions
   where no replay exists, arena-per-run where replay is drivable, GC where it isn't.

**Signing this commits us to:** regions as the doctrine's control mechanism; the jzbq.3/.4
rungs as chartered; the escape law as the safety story. **It defers, not forecloses:**
Perceus-shaped drop insertion stays available later as a *native-tier optimization* inside
proven-drivable, effect-free scopes — an optimization pass, never the doctrine.

## 4. FORK 2 — `Alloc` visibility: **the live decision**

Does `Alloc` appear in user effect rows, or is it ambient like `IO`?

**Option A — visible rows everywhere.** Every allocating function's signature says
`performs Alloc`. *For:* maximally principled — the row is the honest ledger of what a
function does, and a memory-strategy check can read it directly. *Against:* nearly every
function allocates (strings, lists, boxing), so the row is noise on almost every signature —
honesty that stops informing; it is the one option that pays the AX0007 wall, and even there
the wall is **narrow, not blocking**: bare-name performs and handler composition work
cross-module — only *use-importing* an op spelling trips AX0007 (the artex-0vlh probes,
materially narrowed twice). A is expensive in ergonomics, not blocked in mechanism.

**Option B — ambient-with-scoped-override (the IO precedent; the recorded orchestrator
lean).** `Alloc` is ambient like `IO` (ADR-0011): no declaration, bottom handler is the GC'd
heap, and `with Region { }` intercepts via the ordinary handler stack — the evidence appendix
confirms this is **mechanically free** (`with H for IO` interception, ADR-0011:30–36; no new
machinery). *For:* zero signature noise; matches the shipped precedent exactly; the dynamic
pole stays silent. *Against:* slightly less principled — a scope's memory strategy is
invisible in signatures, so "which handler owns this allocation" is answerable only by
reading enclosing scopes.

**Option C — ambient by default, opt-in `performs Alloc` spelling (B plus gradual
honesty).** Ambient exactly as B; additionally, code that wants the honesty may *declare*
`performs Alloc` and get it checked like any declared row (declared rows on pub module fns
already work — the 0vlh probe record). Untyped code says nothing and gets the GC; typed code
may surface its allocation behavior; the row is meaningful where written and absent where
not — **gradual, like everything else in this language**. *Against:* an opt-in row the
checker gives no transitive meaning to is decorative in v1; the semantics ("callees of a
declared-Alloc fn must…?") need a law before the spelling is more than documentation.

**Recommendation: Option C, with the honest caveat attached.** Take B's mechanism (ambient,
handler-stack interception — free today) and reserve the `performs Alloc` spelling as the
opt-in honest form, with its *checker semantics deferred to jzbq.6* (where the coexistence
law is written anyway). If the walkthrough judges a deferred-semantics spelling worse than no
spelling, C collapses to plain B with nothing rebuilt — the mechanism is identical. What C
buys over B is that the doctrine never has to reverse itself: the gradient's proved end will
eventually want allocation visible (a proved-manual fn's obligations are easier to state over
a visible row), and C leaves that door open without taxing the dynamic pole today. Option A
is the one to decline: it charges every signature in the language for a ledger only the
strictest scopes read.

## 5. The spike-unsettled items (each with a disposition)

1. **Arena-per-run vs hoisted free-at-driver-exit** for driven regions: semantically
   equivalent under replay; performance differs (per-run churn on hot backtracking vs one
   arena's high-water mark). **Do not decide now — probe in jzbq.3** with a real arena; the
   hoist point (driver-frame exit, strictly after the last resume) needs zero new
   bookkeeping either way, so nothing is foreclosed.
2. **Static-only vs generation-check debug rung:** jzbq.4's refusal is a syntactic
   under-approximation; a Vale-style generation check on arena-backed derefs in **debug
   builds only** makes any gap loud (deterministic fault, not silent corruption) — the
   difftier spirit. **Recommend: adopt as a debug rung in jzbq.3/.4; release builds stay
   static-only** (no per-deref tax on the raw-speed floor). Owner may veto as scope creep.
3. **The demoted-region honesty note:** when a region scope demotes to the interp and
   becomes a GC no-op, should `ax check` say so? **Recommend: yes — a note ("region is
   advisory here: scope demotes, GC owns memory"), not an error.** Silence is semantically
   defensible (observable behavior preserved) but the doctrine's whole pitch is honest
   boundaries; a user who wrote `with Region` for memory control should learn it bought
   none. Tone/taste call — the walkthrough owns it.
4. **The ADR-0135 tightening:** the spike caught that ADR-0135's "escape-via-return of a
   region-born buffer is harmless — fresh cell per replay" is true for GC-heap cells and
   **becomes false the moment an arena frees at exit**. **Recommend: jzbq.4 amends ADR-0135
   explicitly** (the harmless-escape note gets a "under GC-ambient only" qualifier) — an
   input contradiction the rung must resolve on paper, not in code comments.

## 6. The residual-risk register

| risk | class | disposition |
|---|---|---|
| **artex-hkga**: the interp driver replays outer stores silently — ADR-0135's "never silently run by any tier" is false on the interp tier | tier-honesty hole; jzbq.4's law claims both tiers | **must close before jzbq.4 claims the both-tiers law**; gate, not a footnote |
| **artex-ct6w**: call-site where-arg discharge does not exist | jzbq.5's obligations are meaningless across fn boundaries without it | **hard prerequisite for jzbq.5**; charter ct6w first (ride the tizg-S2 channel, no new body walk) |
| Untracked arena/manual cell holding the *only* reference to a GC-tracked cell → tracked cell swept live | the bxnr.11 bug class, re-opened at every untracked/tracked edge — applies to region arenas, not just hypothetical RC | jzbq.6's coexistence law must state which references may cross the boundary and in which direction; the bxnr.11 ADR-0067 carve-out is the documentation precedent |
| RC/GC coexistence proper | same class, worse (every RC edge) | moot while Perceus stays deferred; **re-opens automatically if Perceus is ever revisited** — recorded here so it cannot be forgotten |
| ADR-0050 floor | honestly unsafe by design | **stays honestly unsafe**; jzbq.5 shrinks its necessary uses, never launders it into a checked surface |
| A future continuation-*capture* tier (the ADR-0029/0045 "eventual O(1)" note) | would invalidate arena-per-run inside captured extents | spike Q1 fallback: hoist arena free to driver-frame exit — the doctrine survives; only the free point moves |

## 7. The decision table (sign or veto line-by-line)

| # | decision | recommendation |
|---|---|---|
| 1 | Memory is one capability row (`Alloc`), three handler families; handler boundaries not dialects | **adopt** |
| 2 | GC'd heap is the ambient default handler; a program that says nothing gets safety; ADR-0119 tier split unchanged | **adopt** |
| 3 | FORK 1: regions-first over Perceus-RC-first | **sign** (spike-decided, §3; veto reopens jzbq.2) |
| 4 | Perceus disposition: deferred native-tier drop optimization inside proven-drivable scopes — never the doctrine mechanism | **adopt** |
| 5 | FORK 2: Option C — ambient-with-override + opt-in `performs Alloc` spelling, spelling semantics deferred to jzbq.6 (collapses to B if vetoed) | **recommend C** (§4 — the live decision) |
| 6 | Arena-per-run vs driver-exit hoist for driven regions | **measure in jzbq.3** — both probed, neither foreclosed |
| 7 | Vale-style generation checks on arena derefs, debug builds only; release static-only | **adopt** (vetoable as scope) |
| 8 | Demoted-region honesty: `ax check` emits an advisory note when a region scope demotes to GC no-op | **adopt** (taste call) |
| 9 | jzbq.4's escape law is a **refusal** in the cap_region_walk shape (grade.ax:692) — not the existing birth-locality demote (llvm.ax:2903); ADR-0135's harmless-escape note amended (§5.4) | **adopt** |
| 10 | artex-hkga closes before jzbq.4 claims the both-tiers law | **adopt** (gate) |
| 11 | jzbq.5 gated on artex-ct6w (call-site where-arg discharge via the tizg-S2 channel) | **adopt** (gate) |
| 12 | Coexistence law (jzbq.6): region arenas + proved-manual blocks live outside the tracked heap; cross-boundary reference direction stated; ADR-0119 amendment + ADR-0067-carve-out-style documentation | **adopt** |
| 13 | ADR-0050 floor stays honestly unsafe; jzbq.5 shrinks it, never absorbs it | **reaffirm** |
| 14 | Rung order §8; the compiler's own arena-per-phase (front A, L3) is jzbq.3's first real consumer | **adopt** |

## 8. The rung sequence after signing

1. **jzbq.3 — the Region prototype.** `with Region { }` in lib/std over the interposer
   chokepoint (`region_in` counter + bump arena on `ax_raw_alloc`, outside the tracked
   heap); one source both tiers (interp naive, GC cleans up); difftier-gated from day one.
   Carries the §5.1 probe (per-run vs hoisted free) and the §5.2 debug generation rung.
   **First consumer: the compiler itself** — arena-per-compile-phase (the front-A L3 lever),
   which lands the doctrine on the epic's other front in the same rung: after jzbq.7/.8 make
   the churn dead, the arena reclaims the retained front-half ASTs that ADR-0142 showed the
   collector cannot.
2. **jzbq.4 — the escape law.** Region-born values refusing escape (scope-exit *and*
   trail-crossing), named at check, mirroring cap_region_walk; the ADR-0135 amendment
   (§5.4); **gated on closing artex-hkga** for the both-tiers claim.
3. **jzbq.5 — proved-manual free.** **Gated on artex-ct6w.** Obligations ride the tizg-S2
   call-site VC channel extended to where-args; discharged = zero-cost free; undischargeable
   = the ADR-0050 floor, honestly.
4. **jzbq.6 — the surface + coexistence ADR.** The GC opt-out-per-scope user story, the
   coexistence law (which heap owns which allocation; the cross-reference direction rule),
   the `performs Alloc` spelling semantics (if fork 2 lands on C), as an ADR-0119 amendment;
   tour chapter rides W5.

Every rung lands under the ADR-0152 difftier gate. The doctrine ADR itself is written at
walkthrough close, from this table's signed rows.
