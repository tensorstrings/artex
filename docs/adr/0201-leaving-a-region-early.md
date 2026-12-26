# ADR-0201: Leaving `with Region` early

- Status: Proposed
- Date: 2026-12-25
- Tags: memory, control, ADR-0116, ADR-0153, ADR-0166, ADR-0200
- Beads: artex-jzbq.12

## Context

`with Region { }` is a chain: enter, body, exit. A jump out of the body skips the exit, and the arena
stays open. ADR-0166 fixed this for `raise`. `break` and `continue` still leaked: with the collector on,
a loop of 3 million short regions left by `continue` used more than 30 GB. `return` was refused there.

## Decision

1. `break`, `continue` and `return` write the skipped `region_exit`s before they jump, innermost first.
   The loop hoist and `ret.ax` know how many regions lie between the jump and its target.
2. The returned value, and each variable assigned inside the region and carried out by the jump, is
   copied out (`region_promote`) before each exit. `raise` treats its payload the same way.
3. No tier changes. The jump and the exits are ordinary tree nodes.

## Consequences

- The same loop now runs in 8 MB.
- `return v` from a region needs no `region_result`, unlike the block's own value.
- Copying gives a new list even if `v` was made outside the region. A closure cannot be copied, so
  returning one from inside a region stops the program with a named error when the collector is on.
- When a region contains a `return`, its own value is copied out too, because the escape check cannot
  follow it.
- Still refused: updating a variable from outside inside a region at all (artex-zemi).
