---
status: accepted
---

# A systems layer for the self-hosted runtime: the value model in Artex over raw-memory intrinsics

> **Amendment (2026-07-05):** decision §3 below ("malloc-and-leak, no GC") is **reversed by
> ADR-0067** — `mem_realloc`/`mem_free` ship in the default build and conservative-root,
> tag-directed mark-sweep is the fixed collector strategy. The rest of this ADR stands; its
> "Artex + LLVM only" framing is sharpened by ADR-0068 (the C floor is now transitional too).

> **Shrink note (2026-09-04, artex-jzbq.5 / ADR-0153 rows 13/17):** the "future rung could give
> them refinement/grade obligations" consequence below is now real for the mem floor: the affine
> free-token discipline (`verify.ax::memtok_obls` + `llvm.ax::mt_report`) PROVES intra-fn manual
> flows — direct-birth alloc/deref/free through visible let-alias spines, branches, and hoisted
> loops — free of double-free and use-after-free, at zero runtime cost, walk-discharged (no
> solver). The honestly-unsafe floor SHRINKS to what the walk refuses by name: foreign pointers
> (params, call results, loaded/laundered addresses — the v2 interprocedural-contract class) and
> the trusted runtime itself (`rt.ax` stays trusted by definition; its `ax_cstr`-class
> helper-born frees are the reported-foreign census, not silent). Nothing is absorbed: every
> undischargeable free is a positioned report-tier line, never a false discharge (ADR-0153's
> "jzbq.5 shrinks it, never absorbs it").

To take the last non-Artex code out of a compiled binary — `selfhost/runtime.c` — the compiler's
**value model** (strings, lists, maps, enums, closures) is rewritten in Artex over a small,
unsafe **systems layer** of raw-memory intrinsics that lower directly to LLVM. `malloc`, `memcpy`,
OS I/O, and the effect runtime's `longjmp` stay as `extern` declarations — the irreducible libc/OS
floor. This shrinks the trusted C from ~460 lines to a ~50-line OS/alloc shim and moves the
interesting logic into Artex, without reaching (unattainable) zero native dependencies.

## Context

The north-star self-host loop is closed (`artex-bj6`) and, as of `artex-ypp.1`, the off-Rust
*self-compile fixpoint* holds: the native `axc1` re-emits the whole compiler byte-for-byte and
`clang` rebuilds it with no Rust. What remains in *every* compiled binary is `selfhost/runtime.c`
(463 lines) — the dynamic value model the emitted LLVM IR calls into (fixnum tagging per ADR-0035;
heap cells for `Str`/`List`/`Map`/`Enum`/`Clos`). It is neither Artex nor LLVM, so it is the
gating gap for "Artex + LLVM/clang only" (`artex-ypp`).

`runtime.c` has three layers:

- **① the value model** (~250 lines): `str_make`/`concat`/`len`/`char_at`/`ord`/`substr`/`str_eq`,
  `int_to_str`↔`str_to_int`, list `push`/`get`/`set`, map `insert`/`has`/`keys`/`copy`, enum
  `ctor`/`is_variant`/`field`, closures. Pure logic — but every op manipulates **raw memory**:
  `malloc(sizeof(Str))`, `p->bytes = malloc(n)`, `memcpy`, tag reads via `*(long*)c`, ptr↔int casts.
- **② the OS/libc floor**: `malloc`/`realloc`/`free`, `memcpy`/`memcmp`, file I/O (`read_file`,
  `print`, `argv`), and int↔string formatting (`sprintf`/`atol`).
- **③ the effect runtime** (~180 lines): `setjmp`/`longjmp` multi-shot replay handlers — **not used
  by the compiler itself** (`axc_main` only lexes/parses/emits); it is runtime support for
  *compiled user programs* that use effects.

The blocking fact: **layer ① cannot be written in Artex-as-it-exists.** Artex is a dynamic language
— no raw pointers, no C-struct layout control, no `char*`, no load/store at byte offsets. Porting
the runtime is therefore not a code port; it requires *adding a small low-level surface to the
language*. That is the decision this ADR records.

## Decision

**1. Add a minimal, unsafe systems layer** — intrinsics that lower straight to LLVM, usable only by
the runtime module (not surfaced in the checked/graded source the compiler accepts from users):

| intrinsic | LLVM lowering | note |
|---|---|---|
| `mem_alloc(n) -> Ptr` | `call i8* @malloc(i64 n)` (as i64) | the irreducible allocator |
| `load64(p, off) -> i64` | `getelementptr` + `load i64` | read a word field |
| `store64(p, off, v)` | `getelementptr` + `store i64` | write a word field |
| `load8(p, off) -> i64` | `load i8` + `zext` | read a byte |
| `store8(p, off, v)` | `trunc` + `store i8` | write a byte |

`Ptr` is just a tagged-i64 heap pointer (low bit 0, per ADR-0035), so **ptr↔int is the identity** —
no separate cast intrinsic is needed. Offsets are byte offsets; the runtime computes them from the
same cell layouts the emitted-inline tag math already assumes, so the two agree. The integer args
(size/offset/byte) are passed as ordinary **tagged fixnums** and untagged inside the intrinsic;
`load8` re-tags the byte it reads. `load64` returns the raw stored word verbatim (a field may hold a
raw `long`, e.g. a `Str`'s `len`, or an already-tagged value).

**Discovered during ypp.3 (a refinement to this decision):** the memory intrinsics alone are *not*
sufficient to write the runtime. Artex's ordinary arithmetic is **tag-aware** (`+`/`*` untag →
operate → re-tag), but the runtime must do **raw** integer work — compute byte offsets, read/compare
raw `len` fields, build tags. So the systems layer also needs a small **raw-integer sublanguage**:
`tag`/`untag` and raw `radd`/`rsub`/`rmul`/`rlt`/`req` (or a per-function "raw mode" for `rt.ax`).
The five memory intrinsics are landed and proven (a native alloc/store/load round-trip, and `load8`
reading a real `runtime.c`-built `Str` through the shared layout); the raw-arithmetic ops are the
next increment before a full value-model primitive can be ported as a drop-in `ax_*` replacement.

**2. Reuse ADR-0035 tagging and the existing cell layouts.** `Str{tag,len,bytes}`, `List{tag,len,
cap,items}`, `Map{tag,len,cap,keys,vals}`, `Enum{tag,name,arity,f[3]}`, `Clos{tag,fn,ncap,caps}` are
unchanged — the Artex runtime targets the *same* memory layout the compiler emits calls against, so
`@ax_concat` et al. keep their C ABI (`i64(i64...)`) and drop-in replace the C definitions.

**3. Allocation: `malloc`-and-leak, no GC** — matching today's `runtime.c`. A compiler process is
short-lived and the leak is bounded by input size; a collector is a later rung. `mem_alloc` is
`extern @malloc`; `free` is never called. *(Superseded by ADR-0067 — the "later rung" arrived.)*

**4. Scope: port layer ① only.** Keep the irreducible floor as `extern` LLVM decls / a thin
`runtime_min.c`: `@malloc`, `@memcpy` (or open-code a byte-copy loop via `load8`/`store8`), the I/O
syscalls (`read_file`/`print`/`argv`), and the **effect runtime ③ stays native** — the compiler
uses no effects, so `setjmp`/`longjmp` remain user-program runtime support, out of the compiler's
self-hosting path.

**5. Port order** (each phase differential-tested against the C version — the value model runs
identically whether the `ax_*` symbols come from `runtime.c` or the Artex `rt.ax`; `artex-ypp.3` is
the first tracer bullet):

- **Phase 1 — readers (no allocation):** `len`, `ord`, `str_eq`, `eq`/`ne`, `map_find`/`get`/`has`,
  `key_cmp`. Read cells via `load*`; prove the load intrinsics + layout offsets against C.
- **Phase 2 — int↔string (arithmetic + one alloc):** `int_to_str`, `str_to_int`, open-coded (drop
  `sprintf`/`atol`).
- **Phase 3 — allocating string ops:** `str_make`, `concat`, `char_at`, `substr`, `chr`.
- **Phase 4 — containers:** list (`list`/`push`/`set`), map (`map`/`insert`/`copy`/`keys`+sort — the
  sort matching runtime.rs/runtime.c per ADR-5dg/`artex-5dg`), enum, closure.

**6. Linking model.** The runtime becomes `selfhost/rt.ax`, compiled to LLVM by the same `llvm.ax`
path and linked alongside the compiler IR; its functions are emitted with the `ax_*` names + C ABI,
replacing `runtime.c`'s value-model definitions. A residual `runtime_min.c` (~50 lines) keeps
`main`/`ax_set_args`, the I/O shims, the `malloc`/`memcpy` externs, and the effect runtime.

**Linking model LANDED (`artex-ypp.6`).** The two enablers exist and the first phase-1 primitive is
linked off C:

- **C-ABI emit mode** — `llvm.ax`'s `ll_sym(name, cabi)`: normal mode (cabi 0) emits `@ax_<name>`
  unchanged (so the bootstrap fixpoint is byte-identical); C-ABI mode (cabi 1) emits an `ax_`-prefixed
  Artex name as its **bare** symbol (`fn ax_len` → `@ax_len`, not `@ax_ax_len`), threaded through the
  fn definition + every call site via `ctr["$cabi"]`.
- **Library mode** — `emit_ll_lib`/`compile_ll_lib`: string globals + the systems-layer declares
  (`malloc` + the f32 box bridge) + C-ABI-named definitions, **no `@main`**. So a `.ax` module compiles
  to a linkable library of `ax_*` definitions.
- **First primitive off C** — `ax_len` (phase 1) written in Artex as `tag(load64(p, 8))`, emitted as a
  library, and linked with the C `ax_len` guarded out (`-DAX_LEN_PORTED`). The emitted program's
  `@ax_len` calls resolve to the Artex definition; identical result (test
  `self_hosted_rt_ax_len_ported_links_over_c_ypp6`).

Remaining for the **wholesale** port (`artex-ypp.6.1`): phases 1(rest)–4 as an actual `rt.ax` module;
cross-port declares (a library that calls *un-ported* helpers needs their declares, omitted for the
single-primitive tracer); a small raw-arith increment (`radd`/`rsub`/`rmul`) for allocating ops whose
size/offset math exceeds tagged arithmetic; and shrinking `runtime.c` to the ~50-line `runtime_min.c`.

**Phase 1 LANDED (`artex-9j2.1`).** The non-allocating readers — `ord`, `str_eq`, `eq`/`ne`, `get`
(list + map dispatch), `has`, plus the intra-module `map_find`/byte-loop helpers — are the first real
`selfhost/rt.ax` module, differential-tested per primitive against the C versions and guarded out with
`-DAX_{ORD,STR_EQ,EQ,NE,GET,HAS}_PORTED` (test `self_hosted_rt_ax_phase1_readers_link_over_c_9j2`).
Two refinements to the plan above:

- **The raw-arith increment shrank to one intrinsic: `isfix`.** The readers need no `radd`/`rsub`/`rmul`.
  Ordered `<` already lowers to an inline `icmp` that preserves order on raw *or* tagged operands, and
  the tagged difference `a - b` is `T(a-b)` — so `if a - b { … } else { /* equal */ }` is raw equality
  with no new op. The *only* thing tagged arithmetic can't express is the ADR-0035 low-bit tag test that
  `ax_eq` dispatches on; that is the added `isfix(v) -> T(v & 1)` intrinsic (`llvm.ax`, in
  `is_mem_intrinsic`/`ll_mem`). `radd`/`rsub`/`rmul` are deferred to the allocating phases (2–3), where
  byte-offset/size math over untagged lengths may genuinely exceed the tagged fixup.
- **Cross-port declares didn't bite Phase 1.** The readers call only intra-module helpers and intrinsics,
  so the library is self-contained (no `@ax_*` declares for un-ported C helpers). One C-side subtlety:
  guarding out `ax_str_eq` leaves its still-native callers (`map_find`, `ax_is_variant`, the effect
  dispatch) without a declaration, so the ported branch keeps a bare **prototype** (`val ax_str_eq(val,
  val);`) that resolves to the Artex definition at link time.

**Phases 2–3 LANDED (`artex-9j2.2` + `artex-9j2.3`).** int↔string (`int_to_str`/`str_to_int`, open-coded
off `sprintf`/`atol`) and the allocating string ops (`concat`, `char_at`, `substr`, `chr`) are ported,
differential-tested (`self_hosted_rt_ax_phase23_strings_link_over_c_9j2`) and guarded out. This is where
Str **cells get built in Artex**: an intra-module `ax_str_alloc(n)` mirrors `str_make`'s layout via
`mem_alloc(24)` + `store64` fields + a `store8` copy loop (`ax_copy`). Two more refinements:

- **Still no raw-arith increment — even for the allocating ops.** `radd`/`rsub`/`rmul` turned out
  unnecessary here too. Sizes/offsets are either literal constants (`0`/`8`/`16`/`24`) or tagged fixnum
  indices/lengths, and *all* the value arithmetic (`% 10`, `/ 10`, `* 10 + digit`, index bumps) is
  ordinary **tagged** arithmetic. The only raw step is writing a computed value into a raw cell field,
  which is exactly `untag(...)` at the `store64`/`store8` boundary (e.g. `store64(cell, 8, untag(len))`
  for the raw `len`, `store64(cell, 0, untag(1))` for the `T_STR` tag). So the whole systems layer the
  value model needs is: the five memory intrinsics + `tag`/`untag` + `isfix`. `radd`/`rsub`/`rmul` are
  now expected to be needed (if ever) only for Phase 4 container growth (`cap * 2`, `n * sizeof(val)`
  over untagged counts) — still an open question.
- **The raw-ABI literal constructor stays in C.** `ax_str_new(i8*, i64)` (and the static `str_make` it
  and the IO shims share) keeps a *non-tagged* ABI dictated by string-literal codegen (a raw `i8*`
  global + a raw `i64` length). Rather than perturb that ABI (and the fixpoint), the ported ops build
  cells through their own tagged-ABI `ax_str_alloc`; `ax_str_new`/`str_make` remain part of the
  irreducible shim. The ported ops have no C-side callers, so — unlike `ax_str_eq` — guarding them out
  needs no prototype.

**Phase 4 LANDED (`artex-9j2.4`) — the value model is fully ported.** Lists (`list`/`push`/`set` +
growth), maps (`map`/`insert`/`map_copy`/`keys`+sort), enums (`ctor`/`is_variant`/`field`), and closures
(`make_closure`/`closure_set`/`closure_fn`/`closure_cap`) are in `rt.ax`, differential-tested
(`self_hosted_rt_ax_phase4_containers_link_over_c_9j2`, 16 cases) and guarded out. With this, all of layer
① is Artex. Details that held:

- **Growth is realloc-via-`mem_alloc`+copy** (there is no `realloc` intrinsic): a doubled buffer
  (`cap ? cap*2 : 4`), a word-copy of the live prefix (`ax_wcopy` over `load64`/`store64`), then the
  cell's `items`/`keys`/`vals` + `cap` fields are repointed. `nc*8` / `i*8` are **tagged** arithmetic —
  so, notably, `radd`/`rsub`/`rmul` were *never* needed anywhere in the port. The final systems layer is
  exactly: five memory intrinsics + `tag`/`untag` + `isfix`. `key_cmp` folds into `keys()` as an in-place
  insertion sort keyed by an Artex `ax_key_less` matching the `runtime.rs` String `Ord` (bytes, then
  shorter-prefix-first; ADR-5dg).
- **The closure `fn` slot and `closure_fn`'s return stay raw** (a code address, `store64`/`load64`
  verbatim, `inttoptr`'d by the caller); `ncap`/`arity`/indices arrive tagged and are `untag`'d into the
  raw cell fields. Stored null pointers are `untag(0)`.
- **More C→Artex prototypes.** The effect runtime (layer ③, staying native) calls `ax_list`/`ax_push`
  (in `eff_trace_extend`/`eff_run`) and `ax_str_eq` — so those three keep a prototype under their guard,
  resolving to the Artex definitions. The now-callerless statics (`map_find`, `ax_key_cmp`) are left as
  harmless unused defs (the build passes no `-Werror`).

**The `runtime_min.c` switchover LANDED (`artex-9j2.5`) — the default build ships the Artex value model.**
`axc` is now built by linking `rt.ll` (the Artex value model, emitted from `rt.ax`) + `runtime_min.c`
(the C floor: OS/alloc/IO shim + the raw-ABI `str_make`/`ax_str_new` + boxed floats + the effect
runtime); the C value model is compiled out. Pieces:

- **`ax emit-lib <file.ax>`** (`cli.rs` + native `axc_main`) emits a `.ax` module as a C-ABI library via
  `compile_ll_lib`. `rebuild-native.sh` re-emits `rt.ll` from the current `rt.ax` with the freshly-built
  `axc` (no Rust), so a `rt.ax` edit is picked up by the native rebuild; a checked-in `seed/rt.ll.gz`
  (beside `seed/axc.ll.gz`) bootstraps stage A.
- **`runtime_min.c`** = `runtime.c` with every `AX_*_PORTED` guard `#define`d, so the C value model drops
  out. `runtime.c` is retained as the C reference and the differential-test oracle — the port is checked
  against C forever, not deleted.
- **`axc build` ships the Artex value model by default** — it links `rt.ll` + `runtime_min.c` (the floor)
  for *every* program, not just `axc` itself. `rt.ll` is a prebuilt `$AX_RT_LIB` if given (the scripts
  emit it once and pass it), else `axc` emits it from `$AX_RT_SRC` (default `selfhost/rt.ax`) at build
  time — a cheap `compile_ll_lib`. `runtime_path()` defaults to `runtime_min.c`; the front door
  `scripts/ax` sets `AX_RUNTIME`/`AX_RT_SRC` accordingly. The full `runtime.c` is never linked by `axc`
  — only the differential tests link it directly (via clang) as the C oracle.
- **A bulk-copy floor op was required.** The first native rebuild ran the compiler's own emit through the
  Artex value model, which builds a ~MB IR string via repeated `concat`. The initial byte-copy
  helpers recursed *per byte* — catastrophic at that scale (it OOM-blew the emit). Fix: a `memcopy`
  intrinsic lowering to libc `@memcpy` (`llvm.ax`), so `ax_copy`/`ax_wcopy` are single bulk calls. Copy
  stays a floor primitive — the one place the byte-loop-in-Artex ideal (ADR "open-code memcpy") gives way
  to keeping `memcpy` extern for the compiler's own throughput.

**A companion perf fix (`artex-jv2d`).** Building the native rebuild surfaced that `llvm.ax`'s `join_nl`
(which assembles the emitted IR from its per-line buffer) was a **left-fold `concat`** — O(N²) copying,
and every growing intermediate leaks (the interpreter frees none mid-crossing). On the ~2MB compiler IR
that blew the *interpreted* `emit_self` to ~105GB RSS. Rewritten **divide-and-conquer** (`join_nl_range`,
O(S·log N)), byte-identical output, `emit_self` dropped to ~0.75GB (and `stage1` from ~95s to ~16s). The
same left-fold pattern remains in `esc` (per string-literal escaping) but is not on the hot path — the
literals it sees are short.

## Consequences

- **The honest floor holds (ADR-0036).** This never reaches zero C: `malloc`, the I/O syscalls, and
  `longjmp` are irreducible — every language rides libc/the OS. What changes is that the **value
  model** (the bulk, and the only *interesting* logic) moves into Artex, shrinking the trusted C to
  a thin OS/alloc shim. "Artex + LLVM only" means the value model is Artex; the substrate is
  LLVM/clang + a minimal libc surface.
- **Bootstrap safety.** The systems intrinsics appear *only* in `rt.ax`, never in the compiler
  proper, so the compiler's own emission — and both fixpoints (the bytecode fixpoint via
  `runtime.rs`, unaffected; the native self-compile fixpoint, `artex-ypp.1`) — stay byte-identical
  until `rt.ax` is actually linked in place of `runtime.c`. The differential-per-phase port keeps
  each step verifiable.
- **A new unsafe surface.** The intrinsics are memory-unsafe by construction; they are deliberately
  runtime-internal (not part of the language the compiler type/grade-checks for users). A future
  rung could give them refinement/grade obligations, but the runtime is trusted by definition.

## References

- ADRs: 0034/0035/0036 (native via textual LLVM IR / fixnum tagging / the honest floor), 0033
  (bootstrap fixpoint), 0045 (effect runtime — layer ③).
- Beads: `artex-ypp` (off-Rust purity epic), `artex-ypp.2` (this spike), `artex-ypp.3` (first
  primitive on the systems layer), `artex-5dg` (`keys()` determinism — the sort in Phase 4).
