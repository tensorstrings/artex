<!-- fable-5 · 2026-09-03 · bead artex-jzbq.1, the CRITIC lane (W1b pipeline: brief → critic →
     fold → owner walkthrough). Target: docs/design/memory-doctrine-options.md @ 817a070.
     Inputs re-read: the jzbq.2 spike (60c327e), the jzbq.1 evidence appendix, beads
     jzbq.3/.4/.5/.6/.7/.8 + hkga + ct6w, ADR-0011/0050/0119/0121/0135/0142/0152, and every
     load-bearing code anchor spot-verified on main at 817a070. Job: break the brief so the
     walkthrough doesn't have to. Each finding is CONFIRMED (file:line / ADR:line) or
     PLAUSIBLE (with what would confirm), and ends in a BINDING PROPOSED CORRECTION or an
     explicit "no change — attack failed". -->

# Memory-doctrine brief — adversarial critique

## 0. Provenance

Tree clean throughout; HEAD `817a070` (the brief's own commit). The brief pins its anchors
at `60c327e`; only docs commits landed since, and every cited line re-verified exactly at
HEAD (see F10). No drift caveat needed — unlike the W1b tuples critique, the citations here
can be attacked on content only, and mostly survive. The design claims fare less well.

---

## 1. Findings, ranked by severity

### F1 — [HIGH, CONFIRMED] The `region_in` counter is DYNAMIC-extent; the escape law is LEXICAL — tail-resumptive handler clauses allocate into the arena and dangle

The brief's whole mechanism (§2a) is a `region_in` counter at the interposed `@malloc`
mirroring `loader_in@96` — a **dynamic** nesting counter: everything allocated while the
counter is nonzero goes to the arena. But jzbq.4's safety law (region-born values may not
escape the scope or cross the trail) is a **lexical** walk over the region body, mirroring
`cap_region_walk` (grade.ax:692–765 — verified, an AE walk).

The two disagree exactly where a handler clause runs *at* the perform site:

- **Driven (multi-shot) clauses are safe** — verified at rt.ax:1606–1614: `ax_ms_run` calls
  the body (`call3(load64(frame,0),…)`), and only **after the body run returns** (region
  exit executed, arena freed, counter restored) runs the clause
  (`if tag(load64(frame,32)) { call3(load64(frame,8),…) }`). Clause allocations are tracked. Good.
- **Tail-resumptive (mult-1) clauses are NOT** — the ADR-0008/0011 default compiles the
  clause away to run inline at the perform site, i.e. **dynamically inside
  `region_in > 0`**. Walk the shape: `handler Capture for IO { print(s) => {
  push(outer_log, concat(s, "!")); resume(1) } }` installed *outside* a region;
  `with Region { print("x") }` inside. `concat` allocates — at the chokepoint, counter
  nonzero — **in the arena**. It is pushed to `outer_log`, the arena frees at region exit,
  and `outer_log` holds a dangling pointer. No value returned from the region body, nothing
  crossed the trail: jzbq.4's lexical walk over the region body **cannot see this escape**,
  because the escaping allocation happens in code that is lexically outside the region
  (the clause at its install site) and only dynamically inside it.

The loader-window precedent does not cover this: `dlopen` is a closed leaf that never calls
back into user code, so dynamic extent and lexical scope coincide there. A region brackets
arbitrary user code, including performs into arbitrary handlers.

**BINDING CORRECTION — the handler-clause allocation law (new decision row 15):** handler
clauses allocate in their **install scope's** memory handler, not the perform site's. In
mechanism terms: the compiled clause entry saves `region_in` and restores the
**install-time depth** for the clause's dynamic extent (a saved depth word per handler
frame; the loader-enter/exit bracket shape, applied at clause entry/exit). This is also the
semantically right reading of "handler boundaries, not dialects": the handler's
allocations belong to the handler's scope. jzbq.3 must implement it; jzbq.4's law is
unsound without it.

### F2 — [HIGH, CONFIRMED] The row-12 coexistence hazard cannot be wholly deferred to jzbq.6 — the direction law and the arena registry must land in jzbq.3, or jzbq.3 reproduces bxnr.11

The brief notes the hazard (register row 3: arena cell holding the only ref to a tracked
cell → tracked cell swept live) and defers the law to jzbq.6. Walking the actual shapes
shows one configuration is safe by accident, the fix for F1 breaks it, and the resolving
law constrains the **jzbq.3 prototype**, so deferral is not available:

- **Under a total dynamic redirect** (every mid-region allocation untracked, the F1-broken
  design): collections only trigger at *tracked* allocation, and no tracked allocation
  happens mid-region — so no collect can run while an arena is live, and sweep-live cannot
  fire. Safe, but only by the same accident that makes F1 a bug.
- **Under the F1 correction** (clause allocations tracked): a tracked allocation inside a
  clause **can trigger a collect mid-region**. Now the common shape bites: the clause
  allocates a tracked string, resumes it, the region body pushes it into an arena-born
  list; the clause's locals are dead post-resume, so the **only** reference is arena-held —
  and the arena is invisible to the mark walk (that is the whole point of the untracked
  path, llvm.ax:5030–5041). Next mid-region collect sweeps it live. This is bxnr.11
  verbatim (loader state referenced only from untracked blocks), re-opened by design.
  The prompt shape "a region list holding a GC-heap string" is **not** the corner case:
  every resumed value, every pre-region binding whose outer slot dies, every captured
  closure value stored into a region container is this shape.

**BINDING CORRECTION — the direction law + arena-as-root (new decision row 16; row 12
edited):**

1. **arena → tracked references are legal**, and made safe by making **live arenas
   conservative mark ROOTS**: the runtime keeps a registry of live arena extents
   (base, bump-top), and the mark walk scans them exactly as it scans the machine stack.
   Cheap (contiguous, conservative — the collector's existing discipline), and it kills
   sweep-live in every configuration.
2. **tracked → arena references that outlive the region are the escape class** — jzbq.4's
   refusal (statically visible) / F8's honesty row (laundered).
3. **The arena registry is a jzbq.3 deliverable**, not a jzbq.6 one — a prototype arena the
   mark walk cannot see is the bxnr.11 bug shipped intentionally. jzbq.6 *documents* the
   law (ADR-0119 amendment, carve-out style per ADR-0067); jzbq.3 *implements* the
   registry. Row 12 is edited to say so.

The registry earns its keep twice — see F3.

### F3 — [HIGH, CONFIRMED] `mem_free` inside a region is heap corruption natively and fine on the interp — a real tier divergence the brief never mentions

`mem_free` is STAY-REJECTED **only under the driven-replay analysis** (llvm.ax:2763,
verified — the fresh-store walk's rejection list applies to replay extents). In a plain
`gr[1]` scope, `mem_free` is legal today (ADR-0050 floor). Compose:

```
with Region { let p = mem_alloc(64); …; mem_free(p) }   // no replay anywhere
```

Natively: `p` is an arena interior pointer; `mem_free` reaches the interposed `@free` →
`__libc_free` on a pointer libc never issued → heap corruption, not even a clean fault.
On the interp (region = GC no-op, brief §2b): `p` is a tracked cell and the free is
handled. That is a **genuine divergence** under ADR-0152:82 ("Divergent-by-doctrine is not
an outcome") *and* a silent memory-safety hole in the tier the doctrine calls safe — and it
needs no gr[*], no handler, no adversarial code. The brief's §2c "provenance" obligation
gestures at this but no row states it, and jzbq.5 is gated on ct6w — this hazard exists
the day jzbq.3 lands, long before jzbq.5.

**BINDING CORRECTION (new decision row 17):** region-born and manually-freed are
**mutually exclusive provenances**, enforced twice: (a) at check, `mem_free(p)` where `p`
is region-born by the freshness walk refuses named (the same transitively-fresh machinery,
inverted); (b) dynamically, the interposed `@free` range-checks the pointer against the
**live-arena registry** (the F2 registry, second use) and dies loud on a hit — covering
what the syntactic walk cannot see. jzbq.3 carries (b); jzbq.4 carries (a); jzbq.5's
provenance obligation later subsumes both for proved code.

### F4 — [MED-HIGH, CONFIRMED] The SIXTH smoothed contradiction: §4 claims Alloc interception rides "the ordinary handler stack" — it does not, and cannot

Attack 7's audit: the brief's five carried contradictions are genuinely carried
(demote-vs-refuse §2b/row 9; hkga §6/row 10; ct6w §2c/row 11; the ADR-0135
harmless-escape amendment §5.4/row 9; coexistence §6/row 12 — all verified against the
beads and ADRs). But there is a sixth, and it is smoothed *inside the brief*:

§4 Option B: "`with Region { }` intercepts via the ordinary handler stack — …
**mechanically free** (`with H for IO` interception, ADR-0011:30–36; no new machinery)."
ADR-0011:30–36 (verified) describes interception of **performed** operations — the handler
stack is searched per perform. Allocations are **never performed**: they are direct calls
at the mem floor reaching the link-time interposer (§2a's own text says the mechanism is
the `region_in` counter at `@malloc`, llvm.ax:5136 — "a mechanism and not a metaphor").
Performing per allocation is foreclosed by cost and the brief knows it. So §2a and §4
describe two different mechanisms and cite the second as evidence for the first.

Consequences the brief owes the walkthrough: `Alloc`'s handlers are an **intrinsic, closed
family of three** — a user cannot write `handler MyAlloc for Alloc { … }`, and ADR-0011's
testability win (mock the handler) does **not** transfer. "Handler boundaries, not
dialects" is true at the spelling/scoping level and false at the machinery level for this
one row.

**BINDING CORRECTION:** §4 B/C reworded — the mechanism is the interposer counter; ADR-0011
is precedent for the *ambient-with-scoped-override shape and spelling*, not the
interception machinery. Decision row 1 gains the honesty clause: "`Alloc`'s handler family
is intrinsic and closed (GC / Region / proved-manual); user-defined Alloc handlers are out
of scope and would require performing allocations."

### F5 — [MED, CONFIRMED] Option C's decorative row is worse than nothing as specced — fix: reserve-and-REFUSE, not accept-and-ignore

Attack 1, resolved rather than merely reargued. C as written **accepts** `performs Alloc`
and gives it no semantics. That is the documentation silent-wrong twice over: users learn a
spelling that means nothing, and — worse — code accumulates rows that jzbq.6 will later
*retroactively give semantics to*, changing the meaning of already-written programs (the
exact failure mode the difftier doctrine exists to forbid in runtime form). A search for a
cheap real v1 semantic comes up honest-empty: allocation is ubiquitous (every string op,
every list), so any *positive* transitive check is vacuously satisfied or wrong. The
checkable spelling with real value is the **negative** polarity — an alloc-free assertion
(the hot floor, proved-manual scopes, the thing real-time users actually want) — and that
is a designed row, not a v1 freebie.

**BINDING CORRECTION (row 5 edited):** C amended to **C′ — reserve-and-refuse**: B's
mechanism unchanged; the `performs Alloc` spelling **parses but check-refuses with a named
error** ("reserved: allocation-row semantics land with jzbq.6") in v1. Nothing meaningless
ever exists in the wild; the door stays open; C′ still collapses to B by deleting one
refusal. jzbq.6's first candidate semantic is recorded as the negative-polarity alloc-free
assertion, not the positive row.

### F6 — [MED, CONFIRMED] The GC-cost numbers argue for ADR-0119's hatch, which already exists — the region argument for front A is reclamation only, and it is contingent on jzbq.7/.8

Attack 5. The cited numbers are real (ADR-0119: 1.7s → 12.8s → 30–50s; ADR-0121:42: 4.9s,
~1.6x — both verified). But ADR-0119's decision table **already** runs `axc`'s own compile
work GC-off (`-DAX_GC_DEFAULT_OFF`: "compiles never pay tracking"). Those numbers
motivated a split that shipped; re-citing them under "what GC-ambient costs" in a brief
arguing for regions lets a reader infer regions recover that cost. They don't — it is
already recovered. What a region buys front A that no GC switch can: **reclaiming
mid-process** — the monotone live set is uncollectable (ADR-0142:58, "cheap precisely
BECAUSE the monotone live set is uncollectable — it cannot move the wall"), so neither
GC-on nor GC-off frees the retained front-half; an arena-per-phase frees by *scope*, not
reachability. §8.1 says this, and says it is contingent on jzbq.7/.8 making the front-half
churn actually dead (both beads verified real: hkga-class retention levers, 61% / 19–49%
of the measured walls) — because an arena-per-phase over ASTs that are still *referenced*
after the phase is either a jzbq.4 refusal or a use-after-free. §2a and row 14 carry
neither point.

**BINDING CORRECTION:** §2a's cost paragraph gains one sentence: "these numbers motivated
ADR-0119's default split, which exists; the region case for batch compiles is mid-process
reclamation under a monotone live set (ADR-0142), which no GC toggle provides." Row 14
gains the contingency: "…contingent on jzbq.7/.8 making the front-half references dead —
an arena under still-live references is a refusal or a UAF, never a win."

### F7 — [MED, CONFIRMED] "Only the free point moves" is too sunny — a capture tier re-opens the ESCAPE LAW, not just the arena lifetime

Attack 6. The register's capture-tier row says the doctrine survives with the free point
hoisted to driver-frame exit. That covers the arena's *lifetime*. It does not cover
jzbq.4's *law*: under capture, a continuation **closes over arena pointers** — a third
escape channel that is neither scope-exit-via-return nor trail-crossing, invisible to both
refusals. The spike's own Q4 evidence says so: the literature is "unanimous that naive
lexical regions + re-enterable captured continuations is unsound," and Yarrow needs a full
revocation logic to reconcile the pair. Replay is not merely the convenient semantics — it
is **load-bearing for the memory-safety story**, and the doctrine should pin that instead
of implying the fallback is a one-line change.

**BINDING CORRECTION:** register row hardened: "a capture tier invalidates arena-per-run
AND jzbq.4's two-channel escape law (closure capture is a third channel); it re-opens
fork 1 and jzbq.4, not just the free point." And the row-9 ADR-0135 amendment (already
chartered for the harmless-escape tightening) additionally pins: **"replay is load-bearing
for memory safety — introducing continuation capture requires re-opening artex-jzbq.1."**
The cheapest insurance in the doctrine; one sentence in an amendment already being written.

### F8 — [LOW-MED, CONFIRMED] Address observability: the dict is clean; the raw mem floor is the surface; the debug generation rung's "makes any gap loud" is overstated there

Attack 3, both directions:

- **Dict machinery is address-clean, better than the prompt hoped:** `keys(d)` is
  **sorted** (lib/std/dict.ax honesty header; rt.ax:666/841 insertion sort over key
  bytes), storage is insertion-ordered parallel arrays (rt.ax:720–721), and the hash is
  FNV over string **content** (ax_hash_str, rt.ax:412–415) — no address ever influences
  iteration order or hashing.
- **The real surface is the raw mem floor itself:** `mem_alloc` returns a bare i64
  address; any fixnum derived from it (masks, mods, diffs) is address-derived. Two
  consequences. (1) *Determinism:* address-derived values are already nondeterministic
  across runs/tiers today (libc/GC placement) — arenas neither create nor fix this class;
  replay is internally coherent regardless (the trail hands back recorded decisions
  verbatim — that IS the semantics). (2) *Safety:* a region-born pointer **laundered to a
  fixnum**, recorded on the trail, and re-derefed via `load64` in run 2 is a UAF into run
  1's freed arena that jzbq.4's syntactic walk cannot see (an int is not region-born to
  the walk). And §5.2's debug rung does **not** catch it: Vale generation checks require a
  generation carried *in the reference*; a bare i64 carries none. "Makes any gap loud" is
  true for tracked-shape references only.

**BINDING CORRECTION:** new residual-register row: "address-derived scalars: a
pre-existing determinism hazard (unchanged by arenas) and, when laundered back to a
pointer on the raw floor, an escape the static law and the debug generations both miss —
this channel stays ADR-0050-floor-class, honestly unsafe; the doctrine says so rather than
implying the generation rung closes it." §5.2's claim is scoped accordingly ("any gap on
tracked-shape derefs").

### F9 — [LOW, NO CHANGE] The demote-to-no-op region is not a tier divergence in disguise — attack failed, with one dependency

Attack 4, argued both ways: *for divergence* — the two tiers run different memory
machinery, and ADR-0152:82 forbids divergence-by-doctrine. *Against* — ADR-0152's gate
compares observable outcomes (output, exit, named deaths); absent manual free and absent
finalizers, allocation lifetime is **unobservable**, so "arena natively / no-op on interp"
is one observable semantics with two implementations — exactly the std/json one-source
trick the brief cites, not a quarantine entry. Peak RSS is not a difftier outcome. The one
composition that genuinely breaks the equivalence is `mem_free` inside a region (native
corruption, interp fine) — and that is F3, closed by row 17. **No change** to rows 8/9:
the advisory note stands, *conditional on row 17 landing with jzbq.3* (the no-change here
is downstream of F3's law — without it, this attack succeeds).

### F10 — [LOW, CONFIRMED-CLEAN] Anchor audit: every load-bearing citation verified; one over-broad clause

Spot-verified at 817a070: llvm.ax:5136 is exactly `define i8* @malloc`; 5030–5041
`ax_raw_alloc`/`__libc_calloc` untracked path; 5143–5160 loader-window consult
(`loader_in@96`); 2750–2820 fresh-store analysis with 2763 STAY-REJECTED
(`mem_realloc, mem_free, memcopy, hashslot, call3/call6, sys_*`), 2783
`fr_birth_builtin`, 2788 `fr_fresh`; 2903 `msw_drivable`; grade.ax:692–765
`cap_region_walk`/`crr_tail_escape` (a real named check-time refusal, as claimed);
rt.ax:1606–1650 `ax_ms_*` driver; ADR-0119 numbers and tier table; ADR-0121:42 (4.9s,
~1.6x row); ADR-0011:30–36; ADR-0135:73–75 (harmless-escape note verbatim, the spike's
tightening target); ADR-0142:58/106 (monotone live set); ADR-0152:82; beads hkga / ct6w /
jzbq.7 / jzbq.8 all exist and match their characterizations. One nit: §2a's "*every*
allocation in the process bottoms out at one chokepoint" carries a designed exception the
same file documents — `ax_raw_alloc` (GC registry/snapshot/spill, the puxf.1 recursion
trap) bypasses the interposer by construction. GC-internal only, and those allocations
must *not* be arena'd, so the region mechanism is unaffected — but a brief this careful
about honesty should carry the clause. **Correction (minor, non-row):** §2a adds
"(one designed bypass: `ax_raw_alloc`, GC-internal storage — correctly outside the
region redirect)".

---

## 2. The corrected decision-table delta (rows added/changed only)

| # | decision | recommendation | change |
|---|---|---|---|
| 1 | …handler boundaries, not dialects; **`Alloc`'s handler family is intrinsic and closed (GC / Region / proved-manual) — user-defined Alloc handlers are out of scope (allocations are not performed; F4)** | **adopt** | edited (F4) |
| 5 | FORK 2: **Option C′ — ambient-with-override; `performs Alloc` parses but check-REFUSES named ("reserved: jzbq.6") in v1** — no meaningless spelling in the wild; collapses to B by deleting one refusal; jzbq.6's first candidate semantic is the negative-polarity alloc-free assertion | **recommend C′** | edited (F5) |
| 9 | …ADR-0135 amendment additionally pins: **"replay is load-bearing for memory safety — a continuation-capture tier re-opens artex-jzbq.1 and jzbq.4's law, not just the arena free point"** | **adopt** | edited (F7) |
| 12 | Coexistence law: **jzbq.6 documents; jzbq.3 implements the live-arena registry** (a mark-invisible prototype arena is bxnr.11 shipped intentionally); direction rule per row 16 | **adopt** | edited (F2) |
| 14 | …arena-per-phase **contingent on jzbq.7/.8 making front-half references dead** (arena under live references = refusal or UAF); §2a states the cost numbers motivated ADR-0119's existing split — the region case is mid-process reclamation (ADR-0142), not GC-tax recovery | **adopt** | edited (F6) |
| 15 | **Handler-clause allocation law:** clauses allocate in their **install scope's** handler — compiled clause entry restores install-time `region_in` depth (driven clauses already safe by driver timing, rt.ax:1606–1614; tail-resumptive clauses are the hole) | **adopt** (jzbq.3 mechanism, jzbq.4 soundness dependency) | **NEW** (F1) |
| 16 | **Direction law:** arena→tracked legal — **live arenas are conservative mark roots** (arena-extent registry scanned like the machine stack); tracked→arena outliving the region = the escape class | **adopt** (registry is a jzbq.3 deliverable) | **NEW** (F2) |
| 17 | **`mem_free` × region exclusion:** region-born and manually-freed are mutually exclusive provenances — check-refusal where freshness is visible; interposed `@free` range-checks the live-arena registry and dies loud otherwise | **adopt** (jzbq.3 dynamic half, jzbq.4 static half; jzbq.5 subsumes) | **NEW** (F3) |

Residual-risk register delta: capture-tier row hardened (F7); address-derived-scalar row
added (F8); §5.2's generation-rung claim scoped to tracked-shape derefs (F8).

No-change verdicts, for the record: rows 8/9 stand (F9 — the demote is not divergence,
conditional on row 17); rows 2, 3, 4, 6, 7, 10, 11, 13 unattacked-or-survived; all five
contradictions the brief claims to carry are carried (F4 found the sixth); every
load-bearing anchor is exact (F10).
