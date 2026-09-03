<!-- fable-5 · 2026-09-03 · bead artex-jzbq.2 (the collision spike), feeding fork 1 of
     artex-jzbq.1 (the memory-doctrine brief). Research only — no implementation. All code
     anchors verified read-only on main at HEAD (9605247). -->

# Spike: multi-shot `gr[*]` × region lifetimes — does the multiplicity grade pick the memory strategy?

**The question.** Memory-as-a-capability-row wants region-scoped arenas (`with Region { .. }`
frees at scope exit). A `gr[*]` replay re-enters a region body after its first exit — if the
arena freed, the replay reads freed memory. This spike answers the bead's four questions with
anchors and recommends a resolution for jzbq.1's fork 1 (regions-first vs Perceus-RC-first).

**The headline, up front:** the collision largely *dissolves* under Artex's own semantics.
Artex multi-shot is **replay, not continuation capture** — a resume re-executes the delimited
body *from the top* (spec: ADR-0135 decision 3, "there is no continuation-capture tier and
none is planned"). A region entered *inside* the replay extent is therefore re-entered and
re-run per resume: each run births a fresh arena and frees it at its own exit. Nothing
mid-body survives across resumes except the decision trail. The residual hazards are exactly
two, both already named by existing doctrine: (a) a region-born pointer crossing the
perform/trail boundary (the jzbq.4 escape class), and (b) `mem_free` inside a driven body —
which the native driver gate already **rejects** (demote to the GC-owning interpreter). The
multiplicity/drivability machinery, not a new memory substrate, is the boundary machine.

---

## Q1 — What Artex's own replay semantics already imply

Read mechanically from both tiers (read-only; interp = `compiler/selfhost/eval.ax`, native
driver = `compiler/selfhost/rt.ax` `ax_ms_*` + the `llvm.ax` lowering):

**Resume re-executes from the region entry — there is no mid-body captured continuation.**
- Interp: `resume_ms` (eval.ax:1971–1981) records the resumed value on the frame's trail
  (`ts_record`, eval.ax:1877) and then `eval(get(frame, 0), get(frame, 1), ftable)` — the
  *whole delimited body*, re-evaluated in its entry snapshot. The replay cursor hands back
  recorded decisions positionally (`perform_ms`, eval.ax:1944–1948) until the frontier.
- Native: `ax_ms_run` (rt.ax:1606–1617) resets the cursor and calls the body fn-pointer from
  the top; `ax_ms_resume` (rt.ax:1648) extends the trace and re-drives. Same protocol
  (ADR-0081: the driver "mirrors eval.ax's trail protocol").

Consequence: **arena-per-replay-run is the natural semantics, not a workaround.** A `with
Region { .. }` nested inside the replayed extent has its *entry code re-executed* per resume —
allocations re-run into a fresh arena each time; the free at that run's region exit frees only
that run's arena. First-replay state does *not* need to survive, because no state survives:
the model's only cross-replay channel is the trail.

**The trail is the one cross-replay channel — and the one residual hazard.** The trail stores
decided values verbatim: `ts_record` (eval.ax:1877) / `ax_ms_extend` (rt.ax:1599–1602), and
the frontier op's *argument* values verbatim in frame slots @80/88/96 (rt.ax:1636–1639). A
region-born **pointer** resumed or performed across the boundary would be replayed *stale*
into the next run (run 2 receives a pointer into run 1's freed arena). This is precisely the
escape class jzbq.4 exists for: birth-locality (ADR-0135 decision 3) applied to region-born
values — a region-born pointer crossing the perform/resume boundary must be refused named,
same law as escape-via-return once the arena actually frees. (Note ADR-0135's "escape-via-
return of a region-born buffer is harmless — fresh cell per replay" is true for GC-heap cells
and becomes FALSE the moment an arena frees at exit; the region rung must tighten it.)

**Free-after-last-resume is implementable with zero new bookkeeping.** The machinery knows
the last resume structurally, not by refcount: when the frontier clause returns (all its
resumes done), the interp truncates the trail and unwinds `$mcap(id)` to the installing
`eval_with`, which catches it by id (eval.ax:1954–1963, catch at 1892); natively,
`ax_ms_start` (rt.ax:1650) simply returns. **The driver-frame exit is a point strictly after
the last resume of that frame.** So the fallback strategy — hoist an arena's lifetime from
the region scope to the enclosing driver frame and free it at driver exit — needs no new
counters. (It is only needed if we ever want an arena to *survive* replays, which replay
semantics make unnecessary; see Q3.)

**One tier-shape note for the region mechanism.** At a frontier the native body *runs on*
with a placeholder and the driver discards the run's value (rt.ax:1612–1613, ADR-0081 "the
frontier needs no br"); the interp instead propagates the `$mcap` signal outward through
structural positions, skipping user code after the perform, though every enclosing frame's
exit still executes (`eval_with` returns normally, eval.ax:1892). Therefore an arena's free
must be attached to the **region frame's exit** (the emitted region end / `eval_with`
return), never to body code after a perform — then both tiers run it exactly once per run.

## Q2 — Koka/Perceus precisely, and what Perceus-shaped RC would cost Artex

**What Perceus does** (Reinking, Xie, de Moura, Leijen, PLDI 2021 — verified against the
paper PDF §2.6/§2.7 in the web sweep; sources in Q4): Perceus is precise, ownership-based
reference counting inserted at compile time (dup/drop), garbage-free (a value is freed at
its last use), with uniqueness-gated in-place reuse (FBIP). The load-bearing requirement
(§2.7.1, verbatim): "an essential requirement of our approach is that programs have explicit
control flow" — Koka "guarantee[s] that all control-flow is compiled to explicit
control-flow" via effect typing (exceptions become `Ok/Error` values; footnote 3: control
effects generally ride "a multi-prompt delimited control monad"). There is **no bespoke
dup-at-capture rule**: the captured continuation is an ordinary heap closure built by the
monadic/evidence-passing translation (Xie & Leijen, ICFP 2021 — bubbling/yielding; the C
stack is reified only on actual suspension), so the *ordinary* calculus charges the dup at
the second use of the resumption closure ([LAM] makes a closure own its free variables;
[DUP] fires on any non-linear use). Multi-shot is survived by the standard rules — and
FBIP's `is-unique` gate makes reuse degrade gracefully to a copy when a live second
resumption shares the environment (§2.6). The paper's own admission (§2.7.5): "This paper
does not yet present a general solution… future work is required to explore… how well
Perceus can be used with implicit control flow."

**What it would cost Artex:**
- **A new runtime substrate vs an extension of an existing analysis.** Artex has no per-cell
  refcount field: cells are raw malloc'd words behind link-time interposition (ADR-0067), the
  default model never frees (ADR-0050 as amended), and the dynamic tier's safety is the
  conservative mark-sweep GC (ADR-0119, default-on where the interpreter runs). Perceus-RC
  means a header word on every cell, dup/drop traffic on every bind/borrow in *both* tiers,
  and compiler-inserted ownership analysis — a whole new lane, where regions (Q3) are a
  two-arm extension of an analysis that already shipped (ADR-0135 V5).
- **Conservative-GC coexistence is a real hazard, not a detail.** RC-freed cells must live
  outside the tracked heap (the bxnr.11 untracked path) or the sweep and the RC free
  double-free. But untracked cells are **invisible to the mark walk** — an RC-owned cell
  holding the *only* reference to a GC-tracked cell gets the tracked cell swept while live.
  This is structurally the exact bug class bxnr.11 just spent a burn-down on (loader state
  referenced only from untracked blocks, swept live). Mixing RC and the tracked heap in one
  process re-opens it on every RC/GC boundary edge. Either/or per process is the honest
  coexistence story; that forfeits "RC only where needed."
- **The interp twin.** Lifetimes are *unobservable* in Artex absent manual free (no
  finalizers), so ADR-0152's difftier gate does not force tier-identical lifetimes — the
  interp could skip dup/drop entirely and let its GC clean up. That helps. But the moment RC
  is the *safety* mechanism for a manual-control tier (the doctrine's point), a missed drop
  natively is a leak and a wrong drop is UAF, with no interp twin to differ against — RC's
  correctness burden lands entirely on one tier's inserted-op correctness. Regions keep the
  safety argument structural (scope = lifetime) and tier-checkable.

**Verdict on Perceus for Artex:** the wrong first mechanism. Its multi-shot survival trick
(the ordinary dup at the second use of the reified continuation) solves a problem Artex does
not have — Artex never captures a continuation; replay re-runs the allocations instead,
which is the same end state (fresh cells per resume) obtained structurally. Perceus remains interesting later as a *native-tier
optimization* (drop-at-last-use inside provably drivable, effect-free scopes), not as the
doctrine's control mechanism.

## Q3 — The hybrid hypothesis, corrected and confirmed

**The premise as stated is outdated; the corrected form is stronger.** ADR-0045's native
rejection of `gr[*]` is history: ADR-0081/0082 made multi-shot *compile away* natively via
the `ax_ms` replay driver (gate: `ll_ms_ok`, llvm.ax:3019). `ir_uses_runtime_effects`
(llvm.ax:5443) does not reject `gr[*]` — it detects `call i64 @ax_eff` fallback markers,
i.e. shapes the compile-away gates *declined*, and demotes those programs to the interpreter
(llvm.ax:5525, 6099, 6616+). So "native-tier regions never see a multi-shot replay" is false.

**But the machinery already draws exactly the right finer line.** The driver gate's
fresh-store analysis (ADR-0135 V5, llvm.ax:2750–2820) is birth-locality's v1 mechanism:
births (`mem_alloc`/`list`/`dict`, `fr_birth_builtin` llvm.ax:2783) are admitted anywhere;
mutation is admitted iff its target is transitively fresh in the current replay extent
(`fr_fresh`, llvm.ax:2788); and **`mem_free` is on the STAY-REJECTED list** (llvm.ax:2763,
with `mem_realloc`/`memcopy`/`sys_*`). Verified consequence, no probe needed — the gate is
syntactic and the list is explicit:

> A `gr[*]` body *can* reach the native tier today, but a `gr[*]` body that **frees**
> cannot. It demotes to the interpreter — where GC is default-on (ADR-0119) and owns every
> allocation, so a region there can be a semantic no-op (allocate on the tracked heap,
> free nothing) with observable semantics preserved.

That *is* the coherent resolution, and it is the hybrid hypothesis in its true form: **the
drivability/birth-locality analysis — the multiplicity grade's cash value — picks the memory
strategy.** Three strata fall out:

1. **`gr[0]`/`gr[1]`/tail-resumptive scopes** (the statically common case, ADR-0045's
   stratification): no replay exists; regions behave classically; arena freed at scope exit.
   Nothing to do.
2. **Driven (`gr[*]`/non-tail) scopes, natively drivable:** replay semantics; region entry
   re-executes per run ⇒ arena-per-run. Widening the gate for regions is a *mechanical*
   two-arm extension of the existing analysis: arena-birth joins `fr_birth_builtin`, and
   free-of-fresh joins the licensed mutators (`free(a)` licensed iff `a` is transitively
   fresh — each run frees only its own arena). Escape across the trail is the jzbq.4 check.
3. **Everything else:** demotes to the interp, GC owns memory, region is a no-op, ladder
   honest (ADR-0135 V1's `@rtdeath` honesty for what the floor can't run).

**What changes if a future tier (J(b)/JIT) natively compiles multi-shot?** Nothing, as long
as it implements the *spec* — and the spec is replay (ADR-0135 decision 3: no
continuation-capture tier planned). Any tier implementing replay inherits arena-per-run for
free. If a segmented-stack capture tier ever lands (the ADR-0029/ADR-0045 "eventual O(1)"
note), regions inside captured extents need the Q1 fallback: hoist arena free to the
enclosing driver-frame exit — the after-last-resume point the machinery already knows. The
doctrine survives either future; only the arena's free point moves.

## Q4 — Prior art (web sweep, primary sources fetched; steal/avoid verdicts)

- **Koka/Perceus** ([PLDI'21 PDF](https://xnning.github.io/papers/perceus.pdf), [evidence
  passing ICFP'21](https://xnning.github.io/papers/multip.pdf)) — see Q2 for the verified
  mechanism (explicit control flow, ordinary dup at second resumption use, uniqueness-gated
  reuse degrading to copy). *Steal:* the discipline that multi-shot memory-safety reduces to
  "fresh cells per resume" — Artex gets that from replay directly. *Avoid:* adopting the RC
  substrate to get it.
- **OCaml 5 effects** ([PLDI'21](https://arxiv.org/pdf/2104.00250), [manual
  5.5](https://ocaml.org/manual/5.5/effects.html)) — continuations are **one-shot by
  dynamic fiat**: fibers are small heap-allocated growable stacks captured *without
  copying*; resuming twice raises `Continuation_already_resumed`. Verbatim rationale:
  one-shot is "much cheaper… since they do not require stack frames to be copied" and "the
  linearity discipline is easily broken if the continuations are allowed to resume more than
  once" (sockets/fds). The leak edge is real: an unresumed continuation "will leak the
  memory allocated for the fibers" — hence `discontinue` (inject an exception at the
  suspension point so cleanup runs), a *dynamic* must-continue-or-discontinue obligation with
  no static check. They amputated backtracking/PPL (community escape hatch: `multicont`,
  explicit fiber cloning). *Steal:* the discontinue-as-injected-exception disposal protocol
  (relevant when a clause resumes 0 times and the region holds resources). *Avoid:*
  one-shot-by-fiat — it is exactly the shape Artex's replay keeps.
- **MLKit (Tofte–Talpin) / Cyclone** ([TT97](http://ropas.snu.ac.kr/lib/dock/ToTa1997.pdf),
  [HOSC'04 retrospective](https://elsman.com/mlkit/papers), [Cyclone
  PLDI'02](https://www.cs.umd.edu/projects/cyclone/papers/cyclone-regions.pdf),
  [ISMM'04](https://homes.cs.washington.edu/~djg/papers/cyc_mm_experience.pdf)) — region
  inference's measured failure modes: region-size explosion (all call sites return into one
  region; space 8%–3000% of SML/NJ) and unbounded-lifetime values landing in ever-growing
  global regions (later patched with `resetRegions` + intra-region GC). Cyclone mixed
  lexical regions, a GC'd heap, and unique/refcounted pointers, and found "simple scoping
  mechanisms cannot ensure soundness; instead the set of live region names must be tracked
  at each control-flow point." On control: the Calculus of Capabilities (POPL'99) abandoned
  lexical region scoping *precisely because of CPS*, and "Linear Regions Are All You Need"
  (ESOP'06) is the substructural repair — the literature is unanimous that naive lexical
  regions + re-enterable captured continuations is unsound. *Steal:* Cyclone's mixed model
  (regions + ambient GC fallback — the three-handler shape is already Cyclone-flavored) and
  tracked region-liveness (ADR-0139's frame-closed check is this, per-frame). *Avoid:*
  whole-program region inference; Artex regions are explicit handlers, so its failure modes
  never enter.
- **Vale generational references**
  ([generational-references](https://verdagon.dev/blog/generational-references)) — every
  allocation carries a generation integer; every non-owning deref compares its remembered
  generation and faults deterministically on mismatch (freeing increments; INT_MAX retires
  the slot). Verified negative: nothing published on continuations re-entering scopes — but
  the mechanism is *inherently robust* to it: a stale re-entry fails its generation check
  instead of corrupting memory. *Steal as a debug rung:* generation checks on arena-backed
  derefs in debug builds make any jzbq.4 escape-check gap loud (the difftier spirit).
  *Avoid* as primary mechanism: a per-deref tax on the raw-speed buffer floor.
- **Verse** ([calculus ICFP'23](https://simon.peytonjones.org/assets/pdfs/verse-icfp23.pdf),
  [type-system analysis](https://brianmckenna.org/blog/verse_types)) — choice is "laid out
  in space" in the term (a deterministic tree of results), not re-executed via captured
  continuations; the production language's answer to speculation × mutation is **STM
  rollback** (`Transacts` vs no-rollback effects, no user-defined handlers). Allocator/GC
  detail: unpublished. *Steal:* the framing that if re-execution is confined to a
  transaction, reclamation only sees committed single-timeline state — replay is Artex's
  cheaper spelling of the same idea. *Avoid:* the STM machinery itself.
- **Effekt + the direct-hit papers** — "Effects as Capabilities" (OOPSLA'20): second-class
  capabilities cannot escape their handler's scope — but second-class means *can't escape*,
  not *can't be multi-shot*: Effekt **does** support multiple resumptions, and its LLVM
  backend ("Multiple Resumptions and Local Mutable State, Directly",
  [2025](https://dx.doi.org/10.1145/3747529)) uses RC'd stacks with stable prompts —
  a unique stack *moves* on resume, a shared one is *copied* on the actual second resume
  (Perceus-style uniqueness applied to stacks). And the exact collision has a 2026 paper:
  **Yarrow** ("Reconciling Effect Handlers and Region-Based Memory Management",
  [arXiv:2607.15876](https://arxiv.org/abs/2607.15876)) — multi-shot handlers break "the
  invariant that regions can be exited at most once"; their fix (a program logic in
  Iris/Rocq): continuations *capture regions* on perform — temporary revocation for
  one-shot, **permanent revocation for multi-shot** — zero GC. Affect (POPL'25) types
  continuations affinely to close OCaml's dynamic-disposal hole statically. *Steal:*
  Yarrow's revocation contract as the type-story vocabulary for jzbq.4 (a region crossed by
  a multi-shot perform is revoked — in Artex's replay model the same law surfaces as "a
  region-born value may not cross the trail"); Effekt's confirmation that escape-refusal +
  multi-shot is a sound, shipping corner. *Avoid:* leaving continuation/region disposal as
  an untyped dynamic obligation (OCaml's hole).

## Recommendation — fork 1: **regions-first**

The argument, compressed:

1. **The collision dissolves under Artex's own spec.** Replay (not capture) is the multi-shot
   semantics on every tier, present and planned. Region entry inside a replay extent
   re-executes ⇒ fresh arena per run ⇒ no arena need survive a resume. The two residual
   hazards (trail-crossing region-born pointers; free-in-driven-body) are respectively
   jzbq.4's escape check and the existing STAY-REJECTED demotion — both already named.
   External validation: Yarrow (2026) shows capture-based semantics need a whole revocation
   logic to reconcile the same pair; replay sidesteps that apparatus entirely.
2. **Regions extend machinery that shipped; RC builds a substrate that didn't.** The
   fresh-store analysis (ADR-0135 V5) is birth-locality's mechanism; regions add two
   mechanical arms (arena-birth, free-of-fresh). Perceus-RC means per-cell headers, dup/drop
   in both tiers, ownership inference, and a conservative-GC coexistence hazard that is
   structurally the bxnr.11 bug class (untracked cells invisible to the mark walk).
3. **The safety story stays structural and tier-honest.** Scope = lifetime is checkable and
   difftier-gateable; RC's safety is the correctness of inserted ops on one tier with no twin
   to differ against.
4. **The multiplicity grade picking the strategy is real, with the corrected mechanism:**
   not "gr[*] never reaches native" but "the drivability walk decides, per scope — classical
   regions where no replay exists, arena-per-run where replay is drivable, GC where it
   isn't." The grade already knows; the doctrine should say so.
5. Perceus-shaped drop insertion remains available later as a native-tier *optimization*
   inside proven-drivable scopes — regions-first does not foreclose it.

## What this spike could NOT settle (for the owner walkthrough)

- **Arena-per-run vs hoisted free-at-driver-exit** for driven regions: semantically
  equivalent under replay; performance differs (per-run arena churn on hot backtracking vs
  one arena's high-water mark across all runs). Needs a probe with a real arena, not theory.
- **Static-only vs belt-and-suspenders escape checking:** jzbq.4's birth-locality refusal is
  a syntactic under-approximation; whether to add a Vale-style generation check on debug
  builds (loud UAF instead of silent gap) is a taste/perf call.
- **Fork 2 (Alloc row visibility)** — untouched by this spike, as scoped.
- **The demote-region no-op's honesty surface:** when a region demotes to the interp and
  becomes a GC no-op, should `ax check` *say* so (a "region is advisory here" note), or is
  silence fine since semantics are preserved? Doctrine-tone question for the walkthrough.
