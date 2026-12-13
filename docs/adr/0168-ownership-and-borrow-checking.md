<!-- fable-5.2 · 2026-12-13 · context: the owner asked for a borrow check in the manner of
     Rust's, opt-in or opt-out like the proof machinery (ADR-0167). Direction only; nothing
     here is designed in detail or built. -->

# ADR-0168: Ownership and borrow checking as a level on the gradient

- Status: proposed — direction from the owner (2026-12-13); design not started
- Date: 2026-12-13
- Refines: ADR-0126/0127 (multiplicity), ADR-0157 (graded values are sound by refusal),
  ADR-0153 (regions), ADR-0167 (cost is chosen)
- Tracker: artex-ek33 (grades in return types, `let lin`, linear fields) is its first step

## Why Artex can make it optional and Rust cannot

In Rust the borrow checker is what makes memory safe, so it cannot be turned off. In Artex
memory safety comes from the collector (or regions) and the run-time floor, so ownership
checking is not needed for safety. It can therefore be a level the programmer chooses, and
what it buys is different:

1. **Memory without the collector.** A value with one owner can be freed where the owner
   ends. Today native binaries never free unless the collector is linked. Checked ownership
   is the route to deterministic freeing with no collector and no leak.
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
