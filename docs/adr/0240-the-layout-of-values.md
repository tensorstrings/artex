# ADR-0240: The layout of values

- Status: Proposed; step 1 is done
- Date: 2026-12-27
- Tags: performance, memory, runtime, ADR-0035, ADR-0067, ADR-0169, ADR-0218
- Beads: artex-quas, artex-qv0s

## Context

After ADR-0235 to ADR-0239 the ledger app (35,000 transactions) needs 0.051 s of processor time with LLVM and 57 MB. The C
program needs 0.019 s and 16 MB. A census of its cells at exit (47 MB, and 6 MB more for the items of lists):

| what | cells | MB |
|---|---|---|
| texts | 339,088 | 21.3 |
| structs, tuples, enum values | 286,889 | 15.7 |
| lists | 321,906 | 10.3 |
| of these, lists that nothing was ever put in | 139,967 | 4.5 |

Today's cells, in words of 8 bytes:

| | layout | size |
|---|---|---|
| Str | tag, length, address of the bytes; the bytes in a second block | 24 + n |
| struct, tuple, enum value | tag, name, number of fields, fields (room for at least three) | 24 + 8 max(f, 3) |
| List | tag, length, room, address of the items; the items in a second block, first for four | 32 + 32 |

The empty lists are no matter of layout. A `return` inside a loop is a variable that holds `[]` until the function returns
(ADR-0200), and that `[]` was a new cell at every call.

### What a layout can give

A C program made the ledger's objects in the ledger's order, then added the amounts up and grouped them by account. Only
the layout differs. Best of 25 runs:

| layout | time | cells |
|---|---|---|
| today | 22.9 ms | 35.1 MB |
| structs 8 + 8f | 20.5 ms | 30.7 MB |
| texts 16 + n | 21.0 ms | 32.6 MB |
| texts 8 + n | 20.6 ms | 30.1 MB |
| structs 8 + 8f, texts 16 + n | 18.5 ms | 28.1 MB |
| the same, and the first four items in the List's cell | 15.7 ms | 32.3 MB |
| the same with texts 8 + n | 14.1 ms | 29.8 MB |

So the whole of it is worth about 7 ms of the ledger's 51 ms. **Layout is about a quarter of the distance to C, not most of
it.** This is a model: it has no Casts, no overflow checks and no parsing. Each step has to show its gain in the real program.

Under the collector the ledger needs 0.181 s and 127 MB. The collector keeps an entry for each block, and a Str is two.
Texts in one block take away about 339,000 of some 1.5 million blocks. That gain was not measured. The collector costs the ledger
about 130 ms, and layout at most some 7 ms, so **the larger prize is a better collector**, and the layout should prepare it.

## Decision

### 1. A `return` in a loop allocates nothing

`$ev$k` starts as one constant empty list. The code only asks for its length and replaces it, and never pushes to it. Done: 139,966 lists and 4 MB less in the ledger, about 2% less time.

### 2. A block says what it is

The collector guesses from the first word of a block whether it is a cell. Its entry for the block will say so instead
(artex-qv0s). Step 3 needs this, because the first word of a struct becomes an address, as in a block of items.

This is also the first step to a collector without an entry for each block: pages that hold blocks of one size, with the marks
in bits beside them. The page then says what its blocks are. That collector needs its own ADR.

### 3. A struct starts with the address of its descriptor: 8 + 8f

    descriptor:  4, number of fields, name (a Str)        one constant per name and number of fields in a module
    cell:        address of the descriptor, field 0, field 1, ..

- The first word of every other cell stays its small tag, so the tests for Str, List and Dict do not change. A first word of
  4096 or more means a struct.
- A Cast to a struct and the test of a match arm compare one word with a constant. Equal types from different modules
  have different descriptors; after a miss, number and name are compared as today.
- The descriptor is a constant, and so is a constructor without fields that points to it. The linker writes a plain address.
- There is no room for three fields any more when there are fewer. `ax_ctor` writes only the fields there are.
- Values built from a name at run time (the interpreter, `wire`) get their descriptor from a table by name and number.

### 4. The bytes of a Str follow its length: 16 + n, one block

The tag and the length stay where they are, so `len` and every test of the kind stay as they are. The bytes are at
the cell's address + 16, and the load of their address goes away. A literal is one constant.

**Open since ADR-0242.** A cut of a text is now a view, and a view needs the address. Three forms are to be measured:

| | own text | view |
|---|---|---|
| tag, length, address; own bytes behind them in the same block | 24 + n | 24 |
| tag and length in one word, address, own bytes | 16 + n | 16 |
| tag, length, bytes; no views | 16 + n | 16 + n, copied |

The first changes no reader and already saves the collector one block for each text. The second is the smallest, but every read
of a length and every test for a Str changes.

### 5. The first items of a List are in its cell

A List made by `[a, b, c]` has room for exactly its items, and one made by `list()` for four, once the first item comes. The address
of the items stays in the cell, so reading does not change. The first growth copies them out. This is the
only step that needs more memory than the one before it, so it is kept only when the ledger and `binary_trees` get faster.

### Order

Each step is its own pull request with the full gate, and is dropped when it does not pay. Before steps 3 and 4, a
change without effect puts the offsets behind named functions (`str_bytes`, `struct_field`, ..). About 610 places
name an offset today, 450 of them in `rt.ax`, 92 in `prep.ax` and 38 in `gc.ax`; the IR must stay the same, byte for byte.

### The three memory modes (ADR-0168)

Steps 1 to 4 are for all of them: Collected, Owned and Manual builds use the same cells. A Str in one block is also one
thing to free and not two.

- **Structs side by side in a typed List do not have to wait for Owned mode.** A struct cannot change after it is made and has no
  identity (`==` compares fields), so no program can tell a copy in the list from the original. What such a list needs is a known type
  of its elements, and a way back to a list of addresses when it is used as `Dyn`. For such lists that is probably better than
  step 5. Not measured.
- **`substr` can return its argument (ADR-0235).** Before anything frees single values, that result has to count as a borrow or
  a move, or a Str is freed twice.
- **Cells from the moving pointer cannot be freed one by one** (ADR-0218). Freeing a value needs its size, which the
  compiler often knows and the cell always tells.
- A struct whose layout the program controls (field order, widths, no header) is another kind of type and not a change to
  these cells. It belongs to Manual mode (artex-e6fb).

### Large arrays, for a GPU or shared memory

Only what would be hard to change later is decided now:

- Tensors and other raw arrays come from one allocation function that takes an alignment, with its own free. Small ones are
  aligned to 64 bytes; large ones start on a page and have a length of whole pages.
- Their elements are dense and have no header between or before them. Shape and type are in a cell beside the array.
- That function can be replaced, so that a device's allocator can take its place.
- The language does not promise that an array's address stays the same or that the processor can read it.

## Consequences

- `load64(s, 16)` of a Str is no longer the address of its bytes. `std::wire`, `std::sb` and programs that read it in raw
  memory have to use the new function. The runtime's layout was never promised, but this is visible.
- The seed changes its value model at steps 3 and 4. The build already gives gen1 the runtime of the seed, for this case.
- Descriptors add 24 bytes for each type and number of fields to a program; cells and code get smaller.

## Alternatives

- **Tag, number of fields and address of the name in one word.** The same size, without the descriptor's load. A constant
  cell would need an address with other bits in it, and a Mac's loader leaves only 8 bits for that.
- **Texts 8 + n**, with tag and length in one word. 1.6 ms better in the model at the end. But every read of a
  length and every test for a Str changes. It can still follow.
- **Structs stored inside every list, as in C.** A List may hold values of any type, so in general an element has to be a cell of its
  own. For typed lists see "The three memory modes".
- **Addresses of 32 bits, and values in the unused bits of a float.** The first limits a program to a few GB, the second takes
  bits from integers.
- **Raw integers in fields.** The collector and `Dyn` have to tell an integer from an address. ADR-0169 has a design for
  raw integers in local variables, which does not touch the layout.
