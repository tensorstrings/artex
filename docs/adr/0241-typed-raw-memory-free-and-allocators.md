# ADR-0241: Typed raw memory, freeing one value, and allocators as values

- Status: Accepted; section 1 (typed raw memory) is built, and of section 2 `free` and `copy` of a text (ADR-0293); the rest of 2 and 3 are designed
- Date: 2026-12-27
- Tags: memory, types, runtime, C interop, ADR-0153, ADR-0168, ADR-0201, ADR-0218, ADR-0225, ADR-0235, ADR-0240
- Beads: artex-e6fb

## Context

ADR-0168 promises a Manual mode: the control that C and Zig give. `AX_MEMORY=manual` exists, and `manual-debug` finds
leaks, double frees and uses after a free. Three things are missing:

1. **Typed raw memory.** Raw memory is `load64(p, 8)`: a number of bytes from an address, with no type. A C struct cannot
   be described. No earlier document designs this. `docs/design/ownership-2026-12-19/design.md` has the untyped `Word` and
   `Ptr` only.
2. **Freeing one ordinary value.** `mem_free` takes the result of `mem_alloc`. A `Str`, `List`, `Dict` or struct is freed
   at the end of a region, by the collector, or never.
3. **Choosing an allocator.** The same design document has an `Allocator` value and `with Using(a) { .. }`. Nothing of it is
   built, and ADR-0153 row 1 says the family of allocators is closed.

## Order

Typed raw memory, then freeing one value, then allocators.

- Typed raw memory needs nothing from the other two, and nothing from ADR-0240: it never touches a value's cell. It also
  gives allocators something to hand out: `a.alloc[V](n)` has no meaning without `Ptr[V]`.
- Freeing one value depends on how a cell looks (is it a constant, are its items inside the cell), so it comes after the
  layout of ADR-0240.
- An allocator needs both, because it must answer what `free` does to a value it made. It also needs a ruling of the owner.

## Decision

### 1. Typed raw memory

```
extern struct Vertex { x: f32, y: f32, id: u32, on: Bool }

fn main() -> i64 {
    let v = alloc[Vertex](1000)          // zeroed; a Ptr[Vertex]
    for i in 0..1000 { v[i].id := i  v[i].x := 0.5 }
    v[3] := Vertex(x: 1.0, y: 2.0, id: 7, on: true)
    v[4] := v[3]                         // copies the 16 bytes
    let p = v[4]                         // the address of element 4, not a copy
    p.y := p.x + 1.0
    let n = p.id
    free(v)
    n
}
```

**Declaration.** `extern struct` (Zig's words) has the layout of C: fields in the order written, each at a multiple of its
alignment, the size rounded up to the largest alignment, no header. A field is one of `u8 i8 u16 i16 u32 i32 u64 i64 f32
f64`, `Bool` (one byte), `Ptr[T]`, another extern struct (inside, not a pointer), or `Array[T, N]` of these with a literal
`N`. Anything else is refused at check: a `Str` or a `List` is a cell that the collector and `free` manage, and raw memory
is seen by neither.

**Pointers.** `Ptr[T]` is the type of an address. `T` is a scalar, an extern struct or a `Ptr`. At run time a pointer is
an ordinary integer. So it may be kept in a `List`, passed as `Dyn`, compared and printed, and no part of the runtime can
take it for a cell. `0 as Ptr[T]` is the null pointer. A plain integer is not accepted for a pointer without `as`.
The size of `T` is known only to the checker, so a pointer that went through a `Dyn` (also the payload of a `Some`) needs
`as Ptr[T]` before it is used, and that test sees an integer, not the right `T`. `Ptr[T]` of a type parameter is refused; a
generic function may pass a pointer on as its `T`.

**Reading and writing.** `p.f` reads a field and `p.f := v` writes it, in place. `p[i]` and `p[i] := v` do so for element
`i`. When the field or element is itself an extern struct or an array, `p.f` and `p[i]` are its address. `p[i] := q` with a
pointer to the same type copies the bytes. `p[i] := V(..)` writes all fields. There is no value of type `V` outside memory;
`V(..)` is allowed only on the right of `:=`.

**Numbers.** Integers are read as `i64`, floats as `f64`. A write that does not fit the field stops the program with a
message, as `as u8` does. A `u64` or `i64` field whose content does not fit Artex's 63-bit integer stops the program when it
is read; a wrong number is never returned.

**Size.** `sizeof[T]` and `alignof[T]` are constants.

**Memory.** `alloc[T](n)` takes zeroed memory from the C library, and `free(p)` gives it back. The collector never sees
it, in any mode, because it does not know that the integer is an address. So typed memory is freed by hand in every mode,
also in Collected. It is not freed by a region.

**The edge to today's raw words.** `untag(p)` is the word that `call3` and `memcopy` take, and `tag(w) as Ptr[T]` makes
a pointer of a word that C returned.

**Checks.** In a normal build an access is one load or store, as in C: no bounds, no null check. In `manual-debug` each
access is checked against its block: freed, out of bounds, null. An address the debug allocator did not make (C's own
memory) is let through.

**The interpreter** runs the same program with the same results. It reads and writes the same memory, and it has no checks: a
wrong program does there what it does in a normal native build.

**Restricted** programs may not use any of this, as with `load64`.

**What it costs.** Nothing in a program that does not name `Ptr`, `extern`, `alloc`, `sizeof` or `alignof`. An access is the
load or store of C and a test that the number fits. One cost is left: a loop variable that sums `f64` fields is boxed, because
the parser decides that before the types are known.

### 2. Freeing one value

```
let parts = split(line, ",")
let n = len(parts)
for p in parts { free(p) }
free(parts)
```

`free(v)` gives back the blocks that belong to `v` alone: the cell, and the block with its bytes, items or table. **It does
not free what is inside.** Artex values share their parts freely, so a deep free would free a part twice or free one still in
use. To free a whole graph, build it in an arena.

- **Constants.** A literal and a constructor without fields are not in the heap: `free` does nothing. ADR-0240 makes them
  constants, and must give the runtime a way to see it on the cell (one bit of the first word).
- **Shared texts.** `substr(s, 0, len(s))` is `s` itself (ADR-0235), and so are other functions when nothing changes. After
  `free(t)` such an `s` is freed as well. The rule for the user: a function that may return its argument gives no new value
  to free. The reference has to list them, and `copy(v)` gives a value that is certainly new.
- **Default build.** Cells come from a window (ADR-0218) and are not given back one at a time. `free` gives back the
  blocks of long lists and dictionaries, and does nothing to the rest. It never gives back a text there: a cut of a text is a
  view into its bytes in this build (ADR-0242). In Manual and Collected a cut is a copy, and has to stay one while `free`
  has no way to see the views.
- **Region.** Nothing happens; the region frees the block.
- **Collected.** `free(v)` is safe: it hands `v` to the collector (owner's ruling, 2026-12-27). See below.
- **Manual** gives everything back. **manual-debug** marks the block, and reports a second free or a later use.
- **Interpreter.** Nothing happens. It holds the value as long as anything refers to it.
- An integer, `Bool` or float in a `Dyn` stops the program with a message. A `Ptr` is an integer at run time, so its static
  type must be known where it is freed.

`free` is one runtime function, and Owned mode calls the same one.

**Under the collector** `free(v)` says "I am done with this". It never frees a value that something still refers to.

- The value goes into a queue, and its size counts towards the start of the next collection, which so comes earlier when much was
  given up. That collection frees it if nothing else holds it, like any other garbage.
- The name ends, as with `del` in Python: using a local variable after `free(v)` is an error of the check.
- With a debug switch, a collection reports each queued value that is still held. So a program can be tested for the
  places where Manual or Owned mode would go wrong, without going wrong.
- It is the same word in all modes: at once in Manual, by the collector in Collected.

What it can gain is open: early frees that a compiler inserts gave Go programs about 2% of time. Large values are where it should
help. It is measured before the queue is kept; the check of the name and the report are useful without it.

### 3. Allocators as values

```
let a = arena()
with Using(a) { let t = parse(text)  use(t) }     // every allocation of ordinary values in here
let v = a.alloc[Vertex](1000)                      // typed memory of this allocator
a.reset()
a.free_all()
```

`arena()`, `fixed(p, bytes)`, `general()` and `never_free()` return an `Allocator`, an ordinary value that can be passed to
functions and kept in structs.

Artex code already takes small cells from a window: a pointer that moves forward to an end (ADR-0218). A region replaces the
window. So an allocator is a window and a rule for when it is full, and `with Using(a)` replaces the window:

| | full | `free(v)` |
|---|---|---|
| arena | take another block | nothing |
| fixed | stop with a message | nothing |
| never free | take another block | nothing |
| general | always full: go to `malloc` | gives the block back |

So a program that names no allocator pays nothing, and one that does pays only at `with Using`.

- **Growing.** A list grows where it lives. A push inside `Using(a)` to a list made outside must not move it into `a`. The
  runtime finds the owner of a block by its address, as it does for regions, and only when the program made an allocator.
- **Leaving.** What leaves a region is checked today (AX0032). `with Using(a)` gives no such check: the value stays alive
  until `a.free_all()`. That is the point of Manual, and `manual-debug` has to report a use after it.
- **Your own allocator** (`Allocator { alloc: fn .., free: fn .. }`, as in Zig) is wanted (owner's ruling, 2026-12-27) and
  follows the four above. The runtime then calls Artex code when a window is full, not for each cell. While that code runs, the
  allocator from before is in force, or it would call itself.
- **Interpreter.** Sizes are counted for `fixed`, everything else does nothing.

## Rulings of the owner (2026-12-27)

1. Programs may write their own allocators. This replaces the closed family of ADR-0153, row 1, for section 3; `Region` keeps its rules.
2. `free` of an ordinary value is allowed in Collected, as a safe hand-over to the collector (section 2).

## Consequences

- C libraries that take structs can be called without counting bytes by hand. An array of plain structs is as dense as in C.
- `Ptr` is not safe. Nothing stops a program from using freed typed memory, except `manual-debug`. This is as it was with
  `load64`, and the Owned mode is the place for safety.
- The bytes of typed memory are the same on both backends and both interpreters, so the layout can be tested against libc.
- An address has to fit 63 bits. User addresses do on every target we have.
- `defer` today accepts one narrow pattern (ADR-0201 has the machinery for all exits of a block). Manual code needs the
  general form. It is filed as its own issue.

## Alternatives

- **An attribute on `struct`** (`repr(C)`). The two kinds differ in more than layout: one is a value, the other a place in
  memory. A word at the declaration says so.
- **A pointer as a raw word**, as `mem_alloc` returns it. A raw word looks like a cell address to `print`, to `==` and to
  the Cast of a `Dyn`, and each would read memory that is not a cell.
- **Boxed pointers** with bounds, like a slice. Safe, but each is an allocation, and it is not what C takes. A checked slice
  can be built on top.
- **`p[i]` as a copy** of the struct. It allocates, and `p[i].x := 1` would change the copy.
- **Typed memory from the collector.** It would have to find pointers that look like integers, or refuse to keep them in
  lists.
- **A deep `free`.** See section 2.
