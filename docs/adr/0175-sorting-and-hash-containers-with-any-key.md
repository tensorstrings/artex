# ADR-0175: Merge sort, and hash containers with any key, as library code

- Status: proposed
- Date: 2026-12-24
- Bead: artex-o58
- Extends: ADR-0117 (library surface); keeps ADR-0152 (builtin dict keys are `Str`)

## Context

`std::list::sort` was an O(n^2) insertion sort, and dicts and sets accepted only `Str` keys.

## Decision

1. **One stable bottom-up merge sort** in `std/list.ax` behind `sort`, `sort_by` and the new
   `sort_by_key`. It uses two buffers in total. Results for `sort` and `sort_by` are unchanged for
   any order that is a total order; the sequence of comparator calls is not part of the contract.
2. **New library types** `HashDict[K, V]` (`std/hashdict.ax`) and `HashSet[T]` (`std/hashset.ax`),
   not a change to the builtin dict. The builtin's key law, its sorted `keys`, and the runtime
   stay as they are.
3. **A key is hashed through its rendered text**, `to_str`, because library code has no portable
   way to look at a value's kind on both tiers. Equal keys render equally (ADR-0151's `==` reads
   what the renderer reads), except `0.0 == -0.0`, which the hash normalises. The converse is
   false, so candidates are always confirmed with `==`.
4. **Iteration order is insertion order.** Arbitrary keys have no order to sort by, and an order
   that followed the hash would change whenever the hash did.
5. **A type with its own `eq` instance is not a key.** ADR-0151's dispatch law makes `==` on it
   die from library code. Every operation compares its key with the first entry, so a direct key
   of such a type dies named instead of being filed under the wrong notion of equality.

## Consequences

- If the renderer ever distinguishes two values that `==` calls equal, `hd_hash` must follow it.
- Hashing allocates the key's text; a runtime structural hash would be faster and would remove
  item 3's coupling. It needs a builtin on both tiers, so it is left for later.
- `d1 == d2` on these types compares the internal table; `hd_equal` and `hs_equal` are the
  comparisons to use.
