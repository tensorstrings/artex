---
status: accepted
---

# The collector owns only the memory Artex code allocates

Amends ADR-0067 (§5c and the loader-window amendment). Fixes artex-b3tp.

## Context

The collector was linked in by defining `malloc`, `free` and `realloc` in the program. On Linux that
replaces them for the whole process, so the collector also tracked what C libraries allocate. It finds live
blocks from the stack, the registers and Artex values. A pointer that only a library's own data holds is not
among them, so a sweep freed memory the library was still using:

- OpenSSL's `SHA256`, called through `call3`, crashed on the first call after a collection.
- `setenv` through `call3` lost its value after a collection: libc keeps the text and the table.

ADR-0067 had seen this for the dynamic loader and suspended tracking during `dlopen` and `dlsym`. Its advice
for the next case was to add another such window. A window around `call3` does not work: our own compiled
code (the JIT) is called through `call3` and its blocks must be tracked, and a library may call back into
Artex code.

## Decision

Artex code allocates through its own names, and `malloc` stays libc's.

- `mem_alloc` and `mem_realloc` are emitted as `@ax_rt_malloc` and `@ax_rt_regrow`. In `rt.ll` they are weak
  and forward to `malloc` and `realloc`. The collector (`gc.ll`) and manual mode define them.
- `free` and `realloc` are still replaced. They may be given one of our blocks, which does not start where
  libc's does: Artex code can hand a block to a library that frees or resizes it. A library's own block, or
  a `realloc` of nothing, goes to libc and never starts a collection.
- The loader window is gone, with its two runtime functions. The loader's memory is not tracked, like that of
  every other library.

A program is still emitted the same with and without the collector, so the fixpoint argument of ADR-0067 §5c
holds. The new names carry the attributes by which LLVM knows `malloc`, so it still removes a block that is
never used.

## Consequences

- Memory a C library returns to Artex code (`strdup`, `getline`) is no longer collected. It must be freed, as
  in C.
- The collector does not look inside memory that C allocated. An Artex value whose only reference is stored
  there can be freed. Keep a reference in Artex code for as long as the library uses it.
- Without the collector an allocation is one more jump.
- A region (`with Region`) no longer places a library's blocks in its arena.
