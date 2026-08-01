---
status: accepted
---

# First-class numeric arrays in the off-Rust path: scalar-loop LLVM over buffers, i64-first

Bringing arrays to the self-hosted / off-Rust codegen path (`llvm.ax` → clang) is **greenfield** —
there is no array expression surface in the `.ax` tier, and the host's array support is an MLIR-only
typed-region (f32 SIMD) that the scalar/dynamic tier can't reach. So it is built incrementally as an
epic: a new `[...]` / `a[i]` surface, arrays represented as **heap buffers** with **scalar-loop**
elementwise codegen (not SIMD — that stays the host's perf path), **`i64`-first** (reusing the
existing List value model so it works across all tiers today), and **`f32` later** (the numeric
payload, needing a raw buffer + f32 intrinsics and enabling a differential against the host).

## Context

`artex-ypp` is taking the last non-Artex code out of the compiled binary. `artex-ypp.4` ("arrays in
the off-Rust path") was scoped as "one elementwise op," but investigation shows it is much larger:

- **No array expression surface exists in `.ax`** — no literal `[...]`, no index `a[i]`, no
  elementwise AE node. `Array[elem,N]` is only *shape-checked* (`typeck.ax` `TyArray`, `7d1`); it is
  never constructed, indexed, or given codegen in any `.ax` tier.
- **The host array path is MLIR-only.** `Array[f32,N]` is `Rc<RefCell<Vec<f32>>>` compiled to SIMD
  kernels via `jit.rs`/`melior`. The dynamic interpreter *explicitly rejects* `+` on arrays
  ("elementwise arithmetic belongs to a typed kernel, not the dynamic tier"). So arrays are a
  specialized numeric path entirely separate from the scalar/dynamic tier `llvm.ax` compiles.
- **`f32` doesn't fit the tagged-i64 value model** (ADR-0035): a float can't be a tagged fixnum, so
  an `Array[f32,N]` must be a raw buffer of `f32`, needing f32 memory ops + `fadd` in codegen.
- **No host differential is possible for an i64 shortcut** — the host has no i64 arrays.

## Decision

**1. Off-Rust arrays are heap buffers with scalar-loop codegen, not MLIR-SIMD.** `llvm.ax` emits an
ordinary loop (load pair, op, store) for an elementwise operation. SIMD/MLIR stays the *host's* perf
path. This is a deliberate **tier asymmetry** (like the interpreter/bytecode/native split already):
it is sound because the *results* match — SIMD is a performance realization, not a semantic one.

**2. `i64` element type first, reusing the existing List value model.** An `Array[i64,N]` is a List
(fixed length): `list`/`push` build it, `get` indexes it — all of which already work across the
interpreter, bytecode, and native tiers (`runtime.c`). So the *value model needs no change* for i64
arrays; only the **surface + type-directed codegen** are new. `f32` is deferred to its own slice
because it needs a raw `f32` buffer (the systems layer, `ypp.3`) + f32 load/store intrinsics + `fadd`
— the List value holds tagged words, not raw floats.

**3. New surface, cross-tier.** An array **literal** `[e0, e1, ...]` and **indexing** `a[i]` become
new AE nodes (`AArr`, `AIndex`) parsed by `parse.ax` and lowered in every tier (eval/bytecode/llvm).
Elementwise `a + b` is a **type-directed operator**: codegen recognizes Array-typed operands (from
the `Array:elem:N` type the parser already records) and emits an elementwise loop instead of a scalar
op. (Type-directed `+` is its own slice — it needs operand types threaded into emission.)

**4. Differential strategy.** i64 arrays validate against the interpreter (Lists) and known answers.
`f32` arrays validate against the host's pure-Rust array stand-in (`a.iter().zip(b).map(+)`), the one
place a real host comparison exists — closing genuine parity for the numeric case.

## Slice breakdown (child tracer bullets)

- **`ypp.4.1` — `Array[i64,N]` literal + indexing.** `[e0,..]` and `a[i]` surface (parser + `AArr`/
  `AIndex` AE), lowered in all tiers over the List value model. Verified native + interpreter vs
  known answers. Foundation; no new value model, no f32.
- **`ypp.4.2` — elementwise `a + b` (and `*`) on `Array[i64,N]`.** Type-directed operator → scalar
  loop building a fresh array. Cross-tier; differential vs a hand-written loop / the interpreter.
- **`ypp.4.3` — `f32` element type.** f32 memory intrinsics (`load_f32`/`store_f32`) + `fadd` in
  `llvm.ax`; `Array[f32,N]` literal/index/elementwise over a raw buffer (systems layer, `ypp.3`);
  **differential against the host's pure-Rust array stand-in** — the first real host-comparable
  numeric result off Rust.
  **LANDED.** As anticipated, `Array[f32,N]` is a raw `mem_alloc`'d f32 buffer, distinct from the
  List value model i64 arrays reuse. Realization details that diverge from §3 above:
  - **No new AE nodes.** Like `ypp.4.1`, literals/indexing desugar in `parse.ax` (not `AArr`/`AIndex`):
    an f32 literal (first element a float token) wraps its parsed List in `arrf_lit`, which packs the
    boxed floats into a buffer; elementwise `+`/`*` on `Array:f32:N` params rewrites (in `rw_bin`) to
    `arrf_add`/`arrf_mul` carrying the dim `N` from the ptype, looping `store_f32`/`load_f32`+`fadd`.
    The prelude helpers are injected only when an f32 feature fires (`used["yf"]`), so the fixpoint holds.
  - **The boxed-f64 ↔ raw-f32 bridge** is the two intrinsics: `load_f32` reads a raw `f32`, `fpext`s to
    `f64`, and BOXES it (`ax_boxf`) into the scalar float value model (ADR-0052); `store_f32` UNBOXES
    (`ax_unboxf`), `fptrunc`s `f64→f32`, and writes the raw cell. `ax_boxf`/`ax_unboxf` (runtime.c) keep
    the `{tag,double}` layout in one place. The differential's narrowing case (`2^24+1` → `2^24`) proves
    the store actually narrows to f32 rather than passing an f64 through.
  - **Surface `[]`, `len`, and nesting followed in `artex-bic`** (type-carried N, no runtime header —
    so `load_f32`/`store_f32` stay raw byte-offset intrinsics, ypp.4.3's contract intact). `parse.ax`'s
    elementwise-rewrite pass now threads the ftable + a growing arrset of f32-array-typed names through
    `let`s and infers an expression's `Array:f32:N` type from a tracked var, an `arrf_lit` literal (dim =
    element count), an `arrf_add`/`arrf_mul` result (dim = its ANum arg), or a `-> Array[f32,N]` call
    return. With that: surface `z[i]` (parser-desugared to `get(z,i)`) folds to `load_f32(z, i*4)`,
    `len(z)` to the constant N, and NESTED `(a+b)+c` chains (the inner result self-describes its dim).
    A runtime length header remains the alternative if a dynamically-sized f32 array is ever needed.

## Consequences

- **Off-Rust arrays are correctness-first, not SIMD.** The host keeps MLIR for array performance; the
  off-Rust binary gains array *capability* via scalar loops. An honest, documented tier asymmetry.
- **i64-over-Lists is cheap** (no value-model change), so the surface + type-directed codegen — the
  genuinely new work — can land first and be validated before `f32` raises the raw-buffer/tagging
  bar. Each slice is independently shippable and fixpoint-safe (the compiler's own source uses no
  array literals, so the bootstrap fixpoint is untouched until array code is compiled).
- **`f32` remains the gate on host parity.** Only `ypp.4.3` yields a host-comparable numeric result;
  the earlier slices establish the machinery.

## References

- ADRs: 0035 (fixnum tagging — why f32 needs a raw buffer), 0050 (the systems layer f32 ops build on),
  0017/0022 (the MLIR/typed-region path that stays the host's perf realization).
- Beads: `artex-ypp` (off-Rust purity epic), `artex-ypp.4` (this epic), `artex-ypp.4.1/.2/.3` (the
  slices), `artex-7d1` (host-side f32/array value model, MLIR path).
