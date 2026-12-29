<!-- fable-5.2 · 2026-12-13 · context: the owner asked for a borrow check in the manner of
     Rust's, opt-in or opt-out like the proof machinery (ADR-0167). Direction only; nothing
     here is designed in detail or built. -->

# ADR-0168: Ownership and borrow checking as a level on the gradient

- Status: proposed — direction from the owner (2026-12-13); design not started
- Date: 2026-12-13
- Refines: ADR-0126/0127 (multiplicity), ADR-0157 (graded values are sound by refusal),
  ADR-0153 (regions), ADR-0167 (cost is chosen)
- Tracker: artex-ek33 (grades in return types, `let lin`, linear fields) is its first step

## Two sources of memory safety, both first-class

Artex is meant to run without a collector as well as with one (owner, 2026-12-13). So memory
safety has two sources, and a program chooses:

| Memory mode | What frees memory | What makes it safe | Ownership checking |
|---|---|---|---|
| Collected | the collector | the collector | optional: an extra guarantee, not needed for safety |
| Owned (no collector) | the owner going out of scope; regions | the ownership and borrow check, as in Rust | required: it IS the safety argument |
| Manual (C or Zig style) | the program: explicit free, `defer`-style release, arenas and regions, a chosen allocator | the programmer; debug builds can check (below) | none required |

The first draft of this ADR said ownership "is not needed for safety" in Artex. That is true
only in the collected mode. In the owned mode the check carries safety exactly as Rust's does,
and that mode is a goal, not an afterthought: it is what the systems floor, FFI and hardware
targets need (VISION §2.6), and what lets the compiler and runtime themselves stop leaking.

What is opt-in or opt-out is therefore the *pairing*: a build picks a memory mode and an
ownership level, and the compiler refuses pairings that are not safe (owned memory with the
check off is allowed only as an explicitly marked unsafe region, if at all). Code written for
one mode should be usable from the other: owned code is valid under the collector; collected
values entering owned code cross a boundary with a rule (below).

Beyond freeing, checked ownership buys:

1. **Deterministic freeing.** A value with one owner is freed where the owner ends: no
   collector pauses, no collector in the binary, and no leak.
2. **No mutation through an alias.** "Either many readers or one writer" removes a class of
   bugs, and it is the missing fact behind three open items: the verifier cannot keep upper
   bounds on a list's length because the list may be pushed to elsewhere (ADR-0158); the
   purity check cannot see that an accumulator is fresh (ADR-0161); and the solver cannot
   reason about collection contents at all.
3. **Use-once on real data.** `lin` counts uses of a parameter name and cannot say "this
   batch is committed once" for anything with fields (found writing apps/ledger). Ownership
   with moves is what `lin` was reaching for.
4. **Hardware and FFI handles** (VISION §2.6): a device, a buffer, a file descriptor has one
   owner and a defined release.

## Shape (to be designed)

- Levels, chosen like the proof level (project default, per-build override):
  `off` — today's behaviour, everything shared, collector or leak;
  `check` — ownership and borrows are checked where the code states them (owned values,
  shared and unique borrows on parameters, moves), and unannotated code stays shared;
  `strict` — every value has an owner; sharing must be asked for.
- It rides the existing grade machinery rather than a second system: owned is the linear or
  affine grade made to follow values through `let`, returns, fields and patterns (the
  "what tracking would take" section of ADR-0157); a borrow is a use that does not consume,
  scoped to a region the checker can see.
- Lifetimes: prefer scopes and regions the language already has (ADR-0153) over named
  lifetime parameters, and find out how far that goes before adding any.
- The boundary: a `Dyn` or shared value entering owned code needs a rule (a copy, a run-time
  uniqueness check, or a refusal), in the spirit of the Cast at the Dyn-to-typed boundary.
- What it unlocks downstream once sound: freeing without the collector; length and content
  reasoning in the verifier; pure functions over collections; proof-driven removal of
  boundary checks on owned data.

## Open

Everything above. The first concrete step is artex-ek33.

## Owner ruling (2026-12-13): the third mode is Manual, in the style of C and Zig

The three memory modes are **Collected** (Go style), **Owned** (Rust style) and **Manual**
(C or Zig style). "Leak" is not a mode. What native binaries do today, never freeing, is the
Manual mode with one process-wide arena that is never released; it stays available as that
(an allocator choice), and stops being the unnamed default.

What Manual needs, none of it built for user code yet (the runtime's own source already
works this way through `mem_alloc` and friends):

- explicit allocation and release in user code, and a scope-exit release form (`defer`);
- allocators as values a program chooses and passes, Zig style: general purpose, arena,
  fixed buffer, and the never-free arena that is today's behaviour;
- regions (ADR-0153) working without the collector, as the arena case;
- because this mode is unsafe by nature, a checked build: a debugging allocator that detects
  use after free, double free and leaks at run time, as Zig's does. Under ADR-0167's levels
  this is the run-time-check counterpart of what the Owned mode proves at compile time;
- a rule for where Manual code may appear when the rest of a program is Collected or Owned
  (a marked region or module), and what crosses that boundary.

## Owner rulings on the design pass (2026-12-19; design in docs/design/ownership-2026-12-19/)

- **Borrows are spelled `ref` and `mut`**, in the slot grades already use.
- **`strict` does not forbid regions or manual-memory modules**; the receipt records them.
- **Owned mode per build: leaning yes**, pending the case for per-module (below, "Open").
- **Replay and drops: open.** The owner asked why not build native continuation capture
  (ADR-0087) now instead of a deferred-drop rule; see "Open".
- **Ideas adopted from Rattle** (docs/design/rattle-comparison-2026-12-19.md), all of them:
  totality, panic-freedom and I/O as labels in the effect row; operators as proof obligations
  so a proved check disappears (ADR-0167 section 2); ownership classes (linear, affine, copy)
  and `old`/`new` views of a mutable borrow in contracts; a written threat model and
  trusted-base list; instruction packs so a language model can write Artex and its proofs.
- **Priority:** catch up on memory safety (this ADR's staged plan) and on depth of proof (the
  verifier reasoning about data structures, not only integers).

### Open

- Owned mode per build or per module.
- Deferred drops inside replay extents versus native capture first.

## Owner rulings (2026-12-19, second round)

- **Owned mode is per build.** Per module may be targeted later if it is of interest; the
  boundary rules are to be designed so that it stays possible.
- **Native continuation capture for one-shot continuations is built now** (ADR-0087), as the
  real fix for replay: nothing is re-run, so a drop happens once. The general (multi-shot)
  mechanism follows later; until then multi-shot keeps replay, with drops deferred to the end
  of a replayed extent in Owned mode.

## Owner ruling (2026-12-29): Owned is the default

A program that says nothing gets Owned memory once that is ready; see ADR-0258, which also holds the question that is still open.
