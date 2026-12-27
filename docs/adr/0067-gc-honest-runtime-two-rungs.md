---
status: accepted
---

# GC-honest runtime: transient reclamation shipped, conservative-root mark-sweep as the collector

> **Amended by ADR-0119** (artex-panx): the collector is now linked **by default on the dynamic
> tier** (axc's own interpreter surfaces and the ADR-0085 embedded-interpreter binaries), with
> the default threshold retuned 32MB → 4MB; pure AOT-native builds keep this ADR's opt-in
> stance (`AX_GC=1`), and `AX_GC=0` is the everywhere escape hatch.

Reverses **ADR-0050 §3** ("`malloc`-and-leak, no GC — `free` is never called"). The bounded-leak
stance was right for closing the self-host loop; it is wrong for a shipped toolchain
(`artex-0tb.11`). This ADR splits the leak into two structurally different problems, ships the
one that dominates compiler churn, and fixes the collector strategy for the other — chosen so
that the self-compile fixpoint stays **byte-identical by construction**, not by testing.

## Context

Every compiled Artex binary runs on the value model of ADR-0035/0050: tagged heap cells
(`Str`/`List`/`Map`/`Enum`/`Clos`, tag at offset 0, `tag()∈1..5`), allocated via the `mem_alloc`
intrinsic (→ `@malloc`) and never freed. Two facts constrain any reclamation design:

1. **The fixpoint gate.** The self-hosted compiler must re-emit itself byte-for-byte
   (ADR-0033/0036). Any change to intrinsic *lowering* in `llvm.ax` perturbs every emitted
   program, including the compiler itself — safe only if deliberate and re-seeded.
2. **Multi-shot replay** (ADR-0045). The effect runtime may re-run an operation's continuation;
   any reclamation whose bookkeeping is woven into *program code* (refcount inc/dec) is re-run
   with it and miscounts.

## Decision

**1. Two rungs, not one "add a GC".**

- **Rung A — transient internal garbage.** Allocations whose lifetime ends when the runtime op
  returns; no dataflow analysis needed. Concretely: `ax_grow_list`/`ax_grow_map` orphan the old
  doubled array (`rt.ax` — the C oracle `realloc`s in place, the Artex port copies, so it leaks
  *more* than the C it replaced), and `ax_keys`'s `tmp` scratch. This is the compiler's dominant
  churn. **Ships in the default build.**
- **Rung B — the value-lifetime graph.** Reachable-cell reclamation; cycles are constructible
  (a closure capturing a list that contains that closure). The "real GC." **Strategy fixed here;
  first increment ships guarded out of the default build.**

**2. Rung A mechanism: two new floor intrinsics.** `mem_realloc` (→ libc `@realloc`) and
`mem_free` (→ libc `@free`), lowered in `llvm.ax` alongside `mem_alloc`/`memcopy`. Growth paths
use `realloc` (parity with the C oracle; in-place extend; drops the separate wide-copy), and
`ax_keys` frees its scratch. **Replay-safe by the single-owner argument:** a List's items array
is referenced only through its owner cell, so the frees are unconditional and local — no
path-dependence for replay to disturb. On the freestanding-wasm shim, `realloc` copies and
`free` is a no-op (ADR-0062), so wasm silently reverts to the bounded leak — acceptable.

**3. Rung B strategy: conservative roots, precise (tag-directed) mark-sweep.** The fork
(arena / refcount / tracing / Perceus) is decided by the **root model**: emitted programs are
native code with no root maps, and a conservative stack scan is the only root strategy needing
**zero codegen change** — which is what keeps the fixpoint trivially safe. ADR-0035's tags make
the *heap walk precise* even though roots are conservative: every cell self-describes at offset
0. **Refcount is rejected**: codegen-invasive (inc/dec at every move), leaks cycles, and
replay-hostile (fact 2 above). Accepted trade: conservative roots are **sound but not
complete** — a stack integer that bit-aliases a cell address pins that cell. The Boehm trade,
taken deliberately: it buys "no codegen change" = fixpoint safety and scope sanity.

**4. Scope split for `artex-0tb.11`.** Ship: (a) Rung A in the default build; (b) **B-step-1** —
the mark-sweep core with an **explicit root array** (`ax_gc_collect(roots, nroots)`): allocation
registry + tag-directed mark + sweep, guarded OUT of the default build, proven by deterministic
tests; (c) this ADR. Defer to a follow-up bead (**B-step-2**): the conservative
machine-stack/register scan, allocation-threshold trigger, and default-build wiring — the
platform-fragile half, quarantined to soak. (Natural pairing with `artex-0tb.10` single-bin.)

**5. Representation, and the fixpoint-safety crux.**

- **(a) Non-moving: malloc-per-cell + a side registry.** Conservative roots forbid moving (a
  pinned "pointer" can't be rewritten), so no bump/compacting arena. Boehm shape: enumerate the
  registry, `free` unmarked entries individually.
- **(b) Mark state lives in the registry, NOT the cell.** Stealing a tag-word bit would corrupt
  the `tag()∈1..5` compares and invalidate the rt.ax-vs-C differential oracle. The value model
  is untouched.
- **(c) The crux: interpose at the `@malloc`/`@free`/`@realloc` symbols, not the intrinsics.**
  Intrinsic lowering in `llvm.ax` stays frozen → emitted IR is byte-identical in both builds →
  **the fixpoint is safe by construction, not by testing.** The GC build links a recording
  `malloc`/`free`/`realloc` (maintains the registry); the default build links libc directly
  (pure Rung A). Rungs A and B compose through the same three symbols. Bonus: interposition
  also captures the floor's own allocations (`str_make`, read buffers, effect trail) — no blind
  spots.
- **(d) Placement — transitional C, per ADR-0068.** The registry, interposed allocator, and
  `ax_gc_collect` land in a small `gc.c`, linked only in the GC build. Under the substrate
  endgame (ADR-0068: no C in the shipped floor) this is explicitly **transitional**: the
  tag-directed mark walk is ordinary structural code and migrates to `rt.ax`; the interposed
  allocator is a few dozen lines of pointer bookkeeping expressible over the ADR-0050 systems
  layer. `gc.c` must not accrete logic beyond what the port path can absorb.

**6. The mark walk is structural, and the proofs are deterministic.**

- The registry holds a MIX of tagged cells and their raw owned buffers (`Str` bytes, `List`
  items, `Map` keys/vals, `Clos` caps). Buffers are not cells — never read their first word as
  a tag; they are reachable only via their owner's typed slot. `mark(cell)`: read the tag, mark
  the cell, mark its owned buffer(s) live *without recursing*, recurse into element values
  (low-bit filters fixnums). B-step-1 roots are guaranteed cells (handed in explicitly); the
  "is this stack word a cell?" ambiguity is exactly what B-step-2's conservative scan owns.
- **Rung A proof:** the three rt.ax-vs-C differential tests still pass (both sides realloc),
  plus a **deterministic bounded-under-load test** — a growth-churn loop asserting a
  bytes-freed counter > 0 and registry-returns-to-baseline (CI-facing, no RSS flakiness). An
  RSS-ceiling variant is kept `#[ignore]`d alongside the heavy bootstrap tests, runnable on
  demand under the memory watchdog.
- **B-step-1 proof:** build a graph, call `ax_gc_collect` with an explicit root array, assert
  on registry counts: (1) live-retained; (2) dead-freed — registry drops by exactly the dead
  graph's size; (3) **cycle-freed** — an unrooted closure↔list cycle is collected. The money
  test: the thing refcount cannot do.

## Consequences

- The default build stops leaking its dominant churn (growth + `keys()` scratch) with zero
  change to emitted-IR shape; seed refresh required once (growth-path IR changes).
- The collector exists, is provably correct on explicit roots, and is quarantined until the
  platform-fragile stack scan soaks in B-step-2.
- The Boehm incompleteness trade (address-aliasing pins) is accepted and documented; if it ever
  bites, the escape hatch is precise stack maps — a codegen change requiring deliberate re-seed.

Cross-references: ADR-0050 (§3 reversed here), ADR-0035 (tags → precise heap walk), ADR-0045
(replay hazard → refcount rejection), ADR-0036 (honest floor; grows by `gc.c` transitionally),
ADR-0062 (wasm shim behavior), ADR-0068 (substrate endgame — `gc.c` is a port obligation).

---

> **Superseded by ADR-0225:** the collector no longer replaces `malloc` for the whole process, so neither
> §5c-bonus nor the window below applies any more.

**Amendment (2026-09-02, artex-bxnr.11): the loader-window carve-out to §5c-bonus.**

§5c-bonus commits interposition to whole-process capture ("no blind spots"). One class is now
deliberately carved out: allocations made *inside a `dlopen`/`dlsym` crossing*. Loader-internal
blocks (`link_map` et al.) are referenced only from loader-private heap structures the
conservative machine-stack scan (§5d) never walks, so capturing them means the sweep frees live
loader state — the observed `do_lookup_x`-inside-`dlsym`, `_dl_fini`-at-exit, and
`dl-find_object` SIGSEGV/assertion crashes (the artex-ezm0 split). The fix is **loader-window
suppression**: the emitted `sys_dlopen`/`sys_dlsym` lowering brackets every crossing with
`ax_gc_loader_enter`/`ax_gc_loader_exit` (a nesting *counter* in GcState slot 96, rt.ax), and
the interposed `malloc` forwards mid-window allocations untracked — they free cleanly through
the interposed `free`'s exact foreign-pointer bypass (`ax_gci_hdr_idx`). The bracket is emitted
unconditionally and no-ops without GC state, so GC and non-GC builds still emit identical IR —
the §5c fixpoint-by-construction argument is intact (asserted by the gen3-under-AX_GC=1 gate).

**Residual class:** any other libc-internal long-held allocation unreachable from the Artex
stack shares the exposure (stdio `FILE*`, nss, …); every observed crash to date is loader-path.
If new crashes surface in another libc-held path, *widen the window inventory* (bracket that
crossing the same way) — do not re-litigate the seam choice (rejected alternatives are argued
in artex-bxnr.11: registration-time origin filtering perturbs emitted IR; sweep-time origin
bits fight the header protocol; removing interposition breaks the §5c crux).
