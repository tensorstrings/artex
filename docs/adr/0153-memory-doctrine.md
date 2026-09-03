# ADR-0153: The memory doctrine — memory as a capability row, three intrinsic handler families

- Status: accepted (owner-signed 2026-09-03 — the full brief → critic → fold → walkthrough
  pipeline; the signed artifact is `docs/design/memory-doctrine-options.md` at `55028e1`, whose
  §7 decision table [17 rows] is normative; `memory-doctrine-critique.md` is the adversarial
  record, `memory-gr-collision-spike.md` the fork-1 evidence)
- Beads: artex-jzbq (the epic, front B), jzbq.1 (this decision), jzbq.2 (the spike, closed),
  jzbq.3-.6 (the rungs)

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
- jzbq.4 (escape law + ADR-0135 amendment + the replay pin; hkga gate): —
- jzbq.5 (proved-manual; ct6w gate): —
- jzbq.6 (C′ real semantics, coexistence ADR-0119 amendment): —
