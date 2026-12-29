# ADR-0272: A container that nobody shares is freed with its parts

- Status: Accepted (2026-12-29); built, behind `AX_DROPS`
- Date: 2026-12-29
- Tags: memory, ownership, native code, ADR-0258, ADR-0261, ADR-0271
- Beads: artex-820.26

## Context

ADR-0261 frees a list, a struct or a tree node and leaves what is in it. A tree is nothing but nodes in nodes, so `binary_trees` freed nothing.
A part may only go with its container when nobody else knows it, and an untyped word in a cell may be an address or not.

## Decision

1. **`drops.ax` works out which containers own all their parts.** For each value that is put into one, all of this must hold:
   - it was made here or came as a parameter, and escapes in no other way;
   - it is not itself a part of something, and no view into another value. A word that is read out of memory by its place, as from the frame of a handler,
     is a part as well;
   - it is not a machine word. A drop tells an integer from an address by the last bit, and a raw address does not have that mark;
   - behind the line no name for it, for a part of it or for something that points into it is read again.

   If one of these fails, the container and the value both count as known elsewhere, and both keep their parts.
2. **A part that is read is a second name for the container.** The container lives as long as the part is read. A part that is returned, stored elsewhere or given to an unknown
   function takes away the ownership.
3. **A parameter that is put into a container makes it *held*.** The function does not free the parts, because only its caller knows whether the conditions above hold for the
   argument. The summary says so (letter `V`), and the caller checks them at the call.
4. **The summary of a function has a second half**: for each argument B, Q, X or V (nothing becomes known, the result is a part of it, parts of it become known, it moves), and `D` when
   a new result owns all its parts. A recursive function starts from the best summary and gets worse until nothing changes, as before.
5. **The emitter says which words are integers and which are texts**, as a comment line in the IR, only with drops on and only in a program that uses no raw memory. The hint is written
   where the static type is one that the program checks at run time (ADR-0159); a value of a generic type gets none.
6. **`ax_rt_drop_deep` needs no stack and no memory.** The cells that wait are chained through their own first word.
7. A function is read again only when the summary of one that it calls has changed, callees first, and what is read once is used for all values of the function.

## Why it is sound

A part is freed only through its container. By the first condition nothing outside the function knows it; by the last no name in the function reads it after it went in, except through the
container, and those names keep the container alive (2). It is in one container only, because going into a second one would be a read behind the first. So when the container dies, its parts
are dead, and each is freed once. For an argument the same is shown at the call, for the whole chain of calls. What cannot be followed (an unknown call, a closure, an effect, a value read
out of something else) fails the first condition.

## Consequences

`binary_trees` runs in 16 MB, not 690, and is faster than without drops. The numbers and the checks are in `docs/design/owned-by-default-2026-12-29.md`, section 6.

Not freed, and left for the next stage: the parts of a container when one of them is shared, returned or kept elsewhere; an element that `set` or `insert` replaces; a text of
which a view was taken; closures and what they hold; parts of a list made by `a + b`, a slice, `keys` or `copy`, which share their items with the list they came from.

This is done on the IR and not in the typed tree, as the plan had it: the pass already sees every name, all calls and both kinds of branches there, and one place that decides about
freeing is easier to check than two. Both backends read its result.
