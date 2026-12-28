# ADR-0243: The collector keeps cells in pages

- Status: Proposed
- Date: 2026-12-27
- Tags: performance, memory, collector, ADR-0067, ADR-0124, ADR-0153, ADR-0192, ADR-0218, ADR-0240, ADR-0242
- Beads: artex-gd7b, artex-qv0s, artex-ynwy

## Context

With `AX_GC=1` every block comes from `calloc` with 16 bytes in front of it, and gets an entry of 24 bytes in a registry. To
find the block an address belongs to, a collection sorts the addresses of all blocks and then searches them.

The ledger (35,000 transactions, texts as views) needs 0.175 s of processor time that way, and 0.045 to 0.07 s without a
collector. It collects three times: 34 ms to mark, 15 ms to sort, 3 ms to sweep. The other 75 ms or so are outside of the
collections. `malloc` and the entries are the likely cause; that was not measured by itself.

## Decision

### What moves

Only blocks from `ax_rt_new`: cells, the bytes of a Str, the captures of a closure. Nothing resizes them, and the runtime
never frees them one by one. Blocks that can grow or be freed (`ax_mem`, `mem_alloc`) keep the registry, and so does
everything above the largest size of a page. A `mem_free` of an address in a page does nothing, as with the windows of ADR-0218.

### Pages

- Memory comes in chunks of 1 MB, aligned to 1 MB, each cut into pages of 64 KB. The first page holds the chunk's tables.
- A page has blocks of one size (steps of 8 bytes at first, then wider) and one kind: cell, bytes, or values.
- Each block has one byte of flags in the chunk's tables, not beside the block. They are today's three: live, walked as a
  cell, walked conservatively.
- No address space is reserved ahead, because programs run under `ulimit -v`.

### Address to block

A range test, a small table of chunks, then a mask and a division. Any address inside a block finds it. There is no sorting for
these blocks. The registry's snapshot stays for the rest, which is far smaller.

### Allocation and sweep

Each size and kind has a current page and a list of free blocks. A sweep goes over the flags, not the blocks, and gives a page
without live blocks back to the chunk, for any size. Collections start by the same rule as today.

### What must stay true

- Roots are found conservatively, and a block reached from one is walked conservatively too, also one that is half built.
- A block made during a collection survives it.
- `AX_GC_STRESS` fills freed blocks and never uses them again. `AX_GC_STATS` counts both sorts of blocks.
- Regions and the explicit-roots entry behave as now.

### Afterwards

The kind of a page ends the guess from a block's first word for these blocks (artex-qv0s). Views under the collector
(artex-ynwy) then need the root scans to look at odd words, and a rule for a small piece that keeps a large text alive.

## How it is judged

The ledger and `binary_trees` with `AX_GC=1`, time and memory; the default build must not change. It is dropped if the ledger
does not get clearly faster. The fuzzers run it under `AX_GC_STRESS`.

## Alternatives

- **Cells of any size behind one pointer, reclaimed by lines (Immix).** The fastest allocation, and compiled code already has
  the pointer. But an address inside a block must lead to its start, and the bytes of a Str do not say how long they
  are. Possible once a text is one block (ADR-0240, step 4).
- **Only the kind in the registry entry.** Correct, but it saves no time.
- **A search tree in place of the sorted snapshot.** Moves the cost to each allocation.
