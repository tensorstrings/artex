# ADR-0271: A loop frees what it carried, and the allocator of a program with drops is in line

- Status: Accepted (2026-12-29); built, behind `AX_DROPS`
- Date: 2026-12-29
- Tags: memory, ownership, native code, allocator, ADR-0116, ADR-0169, ADR-0258, ADR-0261
- Beads: artex-820.27

## Context

ADR-0261 frees a value where its last name dies. Two things were missing. A value that a loop carries from turn to turn (`s := s + x`) was never freed, and
that is where loops lose their memory. And every allocation went through a call, so a program that frees nothing was 10 to 16 % slower.

## Decision

1. **A loop is read as a loop.** Artex loops are functions that call themselves last. With drops on, such a call is written as new values into the slots of
   the parameters and a jump. Both backends made the same of it before. The text of a function in which nothing is freed stays as it was.
2. **One value at a time.** If nothing but the new value is alive behind the place that makes it, everything the group of names held before is dead there. One slot holds the
   value of the group; the place frees what is in the slot and stores the new value. If an older value is still read (`let old = a`), nothing is freed at that place.
3. **The new value can be the old one**, when a call gives back its argument. Then it is compared, and kept. That a result *can be* an argument (letter `i`) is now told apart from
   *can point into* it (letter `d`).
4. **The new value can point into the old one** (`s := s[1:]`). Then only a cell that is itself a view is freed, whose bytes belong to another cell.
5. **A value that is returned is freed on the way** as in 2, and given away at the `ret`.
6. **Every result of a loop is known by itself.** A loop with several results leaves them in an area (`@lvr`, ADR-0169). Each has its own summary, and the caller frees it. Two
   results that can reach one new value count as not known, also when both seem to be parts of it only: the slice of a whole text is that text.
7. **The window stays in line until something is freed.** A freed block closes it, so that the next request looks for a freed block of its size. After 16
   requests in a row that found none it opens again, for 4 KB at a time.
8. **Floats are freed too**, and `ax_arith_ok` was missing from the table of runtime functions: every checked `+` counted as a function that keeps its arguments.

## Why it is sound

- For 2: a value can only be read through a name that holds it or points into it. All of these are in the group or depend on it, and liveness is worked out for all of them
  together, on every path, with loops and early exits as ordinary branches. If none but the new one is read again, no read of the old value is left.
- For 1: only a call whose result goes to `ret` untouched is replaced. All arguments are computed before the first is stored, and a parameter is read from its slot only.
- For 6: a result counts as new only when every way to a `ret` has written it, with no call in between that could write the area again.

## Consequences

The numbers are in `docs/design/owned-by-default-2026-12-29.md`, section 6.

- A value that is still read under its old name after the new one is made stays in memory, one for each turn. Two variables that swap do so too.
- `scripts/ax-own-fuzz.py` writes programs in which values are shared, stored, caught, returned early and passed through handlers that resume twice. It was tested by breaking
  the rules one at a time.
- `AX_DROPS` stays off by default.
