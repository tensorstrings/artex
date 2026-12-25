# ADR-0192: A Stress Mode for Lost References, and Checker Caches Stay Out of Regions

- Status: **proposed** (implemented; the owner has not confirmed it)
- Date: 2026-12-24
- Refines: ADR-0121 (`AX_GC_THRESHOLD`), ADR-0153 (regions, row 14)
- Issue: the `verifywalk_tests` failure under `AX_GC=1`

## Context

Under `AX_GC=1`, `verifywalk_tests` died with "argument 1 of `has` expects `Dict`, but the Dyn value
is a raw word". It looked like a value freed by the collector. The value was freed by a **region**.
The checker runs each definition's checks inside `with Region`. The loop-invariant check, reached from
there, cached a dict (`@nevfs`) in the function table, which outlives the region. The next definition
read the cache after its arena had been freed and reused. Regions exist only when the collector is
linked, so `AX_GC=0` passed, and whether the freed bytes had been reused depended on the heap's layout.
That is why the failure came and went with unrelated changes and with the threshold.

## Decision

1. **The loop-invariant check runs outside the region bracket**, like `@afst` (ADR-0153, row 14). It
   writes four caches into the function table (`@nevfs`, `@vwk`, `@opq:`, `@lossy:`), so seeding one key
   in advance would not cover it.
2. **`AX_GC_STRESS=N`** collects every `N` allocated bytes (`1` is every allocation) with no adaptive
   growth. The sweep and region exit overwrite what they free with an even word that is no valid
   address, and never recycle it. Region exit also names, on stderr, each outer list, dict or
   constructor that still refers into the dying arena.
3. **The tier fuzzer's collected tier runs under stress** instead of a small threshold.

## Consequences

- A stale reference under stress fails at its first use instead of depending on reuse.
- Memory under stress is that of `AX_GC=0`, so long interpreted units need an address-space cap. Time is one collection per `N` bytes, so `N = 1` suits small
  programs and 1 to 4 MB suits the compiler.
- When it is off, it costs one load at each collection, swept block and region chunk, and nothing on the
  allocation path.
- The loop-invariant check's garbage goes to the collected heap. Only loops with an invariant reach it.
