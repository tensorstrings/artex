# ADR-0078: Systems-layer extensions for stateful native ports

- Status: Accepted
- Date: 2026-07-09
- Tags: substrate-endgame, systems-layer, gc, ADR-0050, ADR-0067, ADR-0068
- Beads: artex-puxf.1 (puxf.4b), artex-3z33 (puxf.4), artex-puxf (epic)

## Context

ADR-0068's endgame is full Artex over LLVM with no C in the shipped floor. ADR-0050's
systems layer (`mem_alloc`, `load64`/`store64`, `tag`/`untag`, `memcopy`, …) was enough
to port the *stateless, tag-directed* parts of the C floor: the value model (rt.ax), the
IO shim (puxf.3), and the GC mark walk (puxf.4). Porting the **GC registry** (puxf.4b) —
a stateful, hash-indexed, self-allocating data structure — hit three capabilities the
systems layer did not have. Rather than leave the registry as C debt, we extended the
substrate with the minimum general primitives that make *any* stateful native structure
expressible in rt.ax. These are the patterns the remaining endgame ports (e.g. puxf.5,
the effect runtime) will reuse, so they are recorded here rather than only in the port's
commit.

The registry also exposed two tagged/raw footguns worth codifying, because every future
raw-pointer port will meet them.

## Decision

**1. Untracked allocation as a named C indirection, not a new libc intrinsic.**
`ax_raw_alloc/realloc/free` are declared in `ll_lib_declares` and called from rt.ax, but
they are *not* lowered to a fixed libc symbol. Each build resolves them:

- default / oracle (runtime.c): plain `calloc`/`realloc`/`free` — portable, no `__libc_*`.
- GC build (gc.c): `__libc_calloc`/`__libc_realloc`/`__libc_free` — bypasses the
  interposed `malloc` so a self-allocating structure never registers itself.

The indirection is the crux: a direct `@__libc_malloc` baked into the shared `rt.ll`
would break every non-glibc default build, since `rt.ll` is emitted once and linked
everywhere. A named symbol keeps `rt.ll` portable and lets the quarantined build override.
This is the same dual-definition discipline as the value-model `-DAX_*_PORTED` guards.

**2. A raw-64-bit escape-hatch intrinsic when the tagged model can't hold the value.**
`hashslot(p, cap)` is a systems-layer intrinsic that emits inline `mul`/`sub`/`and` for
`(p * golden) & (cap-1)`. The golden-ratio constant overflows a tagged fixnum (a fixnum is
63-bit), so it cannot be an rt.ax literal. The rule: when a computation needs full 64-bit
raw arithmetic, add a *single, named, inlined* intrinsic for exactly that computation —
do **not** add a general raw-arithmetic layer. Everything else in the port stays tagged;
the escape hatch is surgical, keeps the ABI legible, and keeps the raw arithmetic auditable
in one place.

**3. Global mutable state via one C-persisted heap cell.**
rt.ax has no module-level mutable state (the value model is stateless). A stateful native
structure gets exactly one C global — a pointer cell (`ax_gcs`/`ax_gcs_set`) — and puts
*all* its state in a heap struct that rt.ax reads and writes through `load64`/`store64`
over a documented byte-offset layout. rt.ax lazily allocates the struct (via `ax_raw_alloc`)
and stores the pointer in the cell; C code that must also touch the state (here, the
conservative stack scan) reads the same layout. The layout lives with the owner (rt.ax),
not the C floor.

**4. Two raw-pointer idioms, codified.** rt.ax's `if`/`-` idioms assume tagged fixnums:

- **Identity:** `tag(a) - tag(b)` is `T(0)` iff `a == b` (use the else arm). A bare
  `if a - b` *inverts* on raw operands — raw `0` reads as true, not the `T(0)`=false the
  idiom wants — so tag both operands first.
- **Null:** `untag(0) < p` (heap addresses are positive; the `0` literal is tagged, i.e.
  raw `1`, and is unusable as a bare machine word). `if p` does **not** test null.

## Consequences

- The GC registry, hash index, and mark-sweep are Artex (rt.ax). `gc.c` shrinks to the
  irreducible C floor: the three interposed symbols (the §5c fixpoint crux), the untracked
  allocator, the state cell, the threshold trigger, and the glibc stack scan (§5d debt).
- The registry is emitted into `rt.ll` unconditionally but is **dead** in a non-GC binary:
  `ax_gcs()` is null and nothing enters it. Fixpoint stays byte-for-byte.
- **Reusable for puxf.5 and beyond.** The effect runtime (setjmp/longjmp today, ADR-0077)
  is likewise stateful (`g_eff` trail) and self-allocating; when it ports, it takes the
  same shape — untracked/normal alloc, a state cell, a raw intrinsic only where forced.
- **Cost accepted:** rt.ax's loop-free style means registry sweeps/rebuilds recurse to
  registry depth. Bounded by the collection threshold and confined to the quarantined,
  test-only GC build, this is acceptable; it would need revisiting only if GC became the
  default build (not currently planned — ADR-0067 keeps it opt-in).

## Alternatives considered

- **A general raw-arithmetic intrinsic set (`radd`/`rmul`/`rand`/…).** Rejected: it fights
  the tagged `if`/`<` conventions at every use site (raw equality/null invert), multiplying
  footguns across the whole port. One surgical `hashslot` beats a raw sub-language.
- **A separate `gc.ax` module compiled to `gc.ll`, linked only in the GC build.** Rejected:
  it needs a second minimal library-emit path (no float defs, no full declares) to avoid
  duplicate symbols against `rt.ll`. Emitting the dead-but-portable registry into the shared
  `rt.ll` and resolving its C floor per-build is simpler and reuses the existing guard
  discipline.
- **Leave the registry as C debt (ADR-0067 §5d's letter).** Rejected for puxf.4b: §5d
  blesses the *glibc stack scan* as debt, but calls the registry "expressible over the
  systems layer." These three extensions are what make that true.
