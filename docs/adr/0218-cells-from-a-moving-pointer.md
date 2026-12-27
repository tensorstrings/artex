# ADR-0218: Value cells from a moving pointer, and one constant per literal

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, runtime, ADR-0067, ADR-0159, ADR-0169
- Beads: artex-g5o0

## Context

A program built without the collector never frees a value, but each value still came from `malloc`. In the
ledger app a third of the time was in the C library, and in `binary_trees` most of the rest was the kernel
serving a page fault for every 4 KB.

Constructor names were emitted as a new constant at each constructor, match arm and Cast. Equal names had
different addresses, so every match and every Cast to a struct type compared bytes.

## Decision

1. Blocks that nothing resizes or frees (value cells, the bytes of a Str, the captures of a closure) come from
   `ax_rt_new`. It takes them from a window by moving a pointer, and the code is inlined into the program.
   The items of a List and the tables of a Dict still come from `malloc`, because they are resized.
2. A window is 1 MB. After eight of them a window is 32 MB, aligned and advised for huge pages on Linux.
   A block over 64 KB gets its own `malloc`.
3. `ax_hash_str` reads eight bytes at a time.
4. Under the collector and in manual mode the window stays empty, and the slow path is their `malloc`. Nothing
   changes there apart from one compare.
5. A text is one constant per module. Comparing bytes answers at once when the two pointers are equal.
6. A Cast to a type with one variant, which every struct is, compares that one name inline.
7. `s[i]` of a value known to be a Str is known to be a Str, so `ord(s[i])` has no test of the kind left.

## Consequences

- See the pull request for the measurements. Memory falls too, since a cell has no `malloc` header.
- A program can still call `mem_free` on a list, and the memo tables of ADR-0205 do. `mem_free` and
  `mem_realloc` look the address up in the windows: a free inside one does nothing, and a resize copies out.
- A program that uses more than 8 MB of cells can hold up to 2 MB more than it needs.

## Alternatives

- **Free values in the default build.** It needs ownership (ADR-0168) or the collector, which stays available.
- **A smaller `malloc`.** Any general allocator keeps a size per block, and this build has no use for it.
