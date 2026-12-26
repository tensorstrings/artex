# ADR-0211: Assigning an outer variable inside `with Region`

- Status: Accepted
- Date: 2026-12-25
- Tags: memory, control, ADR-0116, ADR-0153, ADR-0201
- Beads: artex-zemi

## Context

`c := c + len(t)` inside `with Region { }` was refused with AX0032 when `c` was declared outside, even for
an integer. The loop hoist hands assigned variables on in a list. That list was built in the arena, so the
escape check saw a region-born value leaving.

## Decision

1. An assigned outer variable is copied out before the region closes, as ADR-0201 does for a jump. The
   hoist writes `region_promote(c, 1)` between the block's value and the `region_exit`.
2. `region_promote(v, 1)` copies only what dies. A cell that lives outside the closing region stays as it
   is, and a cell reached twice, also from two variables, is copied once. So every alias the program can
   see is kept, and a build that frees arenas prints the same as one that does not. `break`, `continue`
   and `return` now use this form too. `region_result(v)` still copies everything.
3. The statements after the block's body are nested inside it, so no list carries the variables. When
   those statements read a name that the body binds, a list is used, and each element is copied out of it.
4. When the emitter can prove the variable is an integer, it writes no call.
5. The escape check stays on. The block's own value and stores into outer containers are checked as
   before. A variable that may hold a closure or a raw buffer made in the region is refused by name,
   because those are not copied.

Refusing heap values by name was the other choice. It would treat `c := t` and `c := t  continue`
differently, and a list kept from outside would need a proof.

## Consequences

- A loop of millions of regions that assigns a list and a Str in each runs in constant memory.
- A list made in the region and assigned is copied once per region, which costs its size. A list from
  outside costs one test, whatever its size.
- `rows := push(rows, [i])` is still refused: it stores a region-born list into an outer one. Write
  `push(rows, region_result([i]))`.
- A closure that the check cannot see (returned from the block, or reached through a container) still
  stops the program with a named error when the collector is on. One made outside may now leave.
- The interpreters free nothing. There `region_promote(v, 1)` returns `v` and records that its lists and
  dicts now belong to the enclosing region.
- The check also follows a name through a copy out of a nested region, and reads the code after a region
  that contains a `return`. It missed both before, so a few unsafe programs are newly refused.
