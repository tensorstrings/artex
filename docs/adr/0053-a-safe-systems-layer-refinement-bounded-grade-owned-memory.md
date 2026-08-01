---
status: accepted
---

# A safe systems layer: refinement-bounded + grade-owned raw memory

The systems-layer intrinsics (`mem_alloc`/`load64`/`store64`/`load8`/`store8`/`load_f32`/`store_f32`,
ADR-0050) are **unsafe by construction** — a raw pointer and a raw byte offset, no bounds, no
ownership. This ADR adds **Rust-like memory safety** *over* them without a new checker: **spatial**
safety from Artex's **refinements** (discharged by the self-hosted `lia.ax`), **temporal/ownership**
safety from Artex's **grades** (`lin`/`aff`/`ghost`, checked by `grade.ax`). The raw intrinsics stay
as the **unsafe core** (Rust's `unsafe`); the safe surface is ordinary Artex functions whose
*signatures* carry the obligations. Borrowing/lifetimes — the aliasing-XOR-mutation rung — is
explicitly deferred.

## Context

`ypp.3` landed the raw intrinsics and `ypp.4.3` built `Array[f32,N]` on them (`arrf_add` loops
`store_f32(dst, i*4, load_f32(a, i*4) + load_f32(b, i*4))`). Every one of those accesses is an
unchecked `ptr + offset` — exactly the shape that, unbounded, is a buffer overflow. To port the
runtime value model to `rt.ax` (`ypp.6`) with confidence, the runtime's *own* accesses want to be
*proven* in-bounds and its allocations *owned*, not audited by eye.

Artex already has the two machineries this needs, as first-class front-end pillars:

- **Refinements** (`where` clauses) → VC generation (`verify.ax`) → decidable L1 discharge
  (`lia.ax`, Fourier–Motzkin + integer tightening, Z3-free; ADR-0039). A parameter/return predicate
  becomes a verification condition proved or refuted with no solver.
- **Grades** (`lin`/`aff`/`ghost`, ADR-0009-lineage) → path-sensitive use-count discipline
  (`grade.ax`): `lin` = exactly once, `aff` = at most once, `ghost` = erased. This *is* move
  semantics — the Grade↔Move correspondence (`artex-0hz`).

So the safe layer is not new code; it is a **discipline over existing signatures**.

## Decision

**1. Keep the raw intrinsics as the unsafe core.** `load_f32(p, off)` etc. remain byte-addressed and
unchecked — the primitive a safe API is built from, used directly only inside proven-safe wrappers
(the analogue of code inside `unsafe { }`).

**2. Spatial safety = refinements, discharged by `lia.ax`.** A safe accessor states its in-bounds
obligation as a `where` clause. For an f32 element `i` of an `n`-element buffer, the read touches
bytes `[4i, 4i+4)`, so the access is in-bounds iff `4*i + 4 <= 4*n` — which follows Z3-free from
`i < n`:

```
fn f32_at(n: i64, i: i64 where i < n) -> i64 where result + 4 <= 4 * n { 4 * i }   // lia.ax: Valid
fn f32_over(n: i64, i: i64 where i <= n) -> i64 where result + 4 <= 4 * n { 4 * i } // lia.ax: Invalid
```

The off-by-one (`i <= n`, the classic one-past-the-end) is **refuted**, not merely unproven — the
dark-shadow elimination finds the `i = n` counterexample. This is the obligation the raw
`load_f32(buf, i*4)` carries; `lia.ax` now discharges it, self-hosted, matching the host `lia.rs`.

**3. Ownership safety = grades.** A pointer is a `lin`/`aff`-graded `i64` (a raw address; the grade,
not the type, carries the discipline). `grade.ax` then enforces move semantics over the intrinsics:

```
fn read_once(p: lin i64) -> i64 { load64(p, 0) }                            // ok — consumed once
fn alias(p: lin i64) -> i64 { load64(p, 0) + load64(p, 0) }                 // ill — aliased (no shared mut)
fn moved(p: lin i64) -> i64 { let q = p  load64(q, 0) }                     // ok — moved to q
fn use_after_move(p: lin i64) -> i64 { let q = p  load64(q, 0) + load64(p, 0) }  // ill — use-after-move
```

`lin` gives no-alias + exactly-one-consumer (so no double-free); use-after-move / use-after-free are
"used more than the grade allows". `ghost` erases (a proof-only address). All differential-checked
against host `grade.rs`.

**4. Dogfood target.** The safe surface is the API `rt.ax` (`ypp.6`) builds its cells with: allocate
returns a `lin` buffer pointer; every field access states its in-bounds `where`. The value model is
then *memory-safe by the front end*, not by review.

## What this does NOT cover (the deferred rung)

- **Loop-carried bounds.** The per-access obligation is proved for a *given* index precondition; that
  *every* iteration of `arrf_add`'s `i` satisfies `0 <= i < n` is an inductive **loop invariant**,
  outside the per-call L1 fragment. (Needed to lift a whole loop into "provably safe".)
- **Borrowing / lifetimes.** Temporal safety of *shared* references (aliasing-XOR-mutation, region
  lifetimes) needs a region/lifetime system Artex lacks. Grades give *move/ownership*, not *borrow*.
  This is the genuine hard rung, deferred with eyes open.

## Consequences

- **No new checker.** Safety is a *usage discipline* over `verify.ax`/`lia.ax` + `grade.ax` that were
  already the compiler's front-end pillars — the layer is signatures, not machinery. Cheap, and it
  keeps the bootstrap fixpoint untouched (no `selfhost/*.ax` change; `ypp.5` is design + a
  differential test).
- **Two-tier, like Rust.** An audited unsafe core + a safe API whose *contracts are checked*. Runtime
  code can drop to raw intrinsics where a proof is out of reach, and the boundary is explicit.
- **`rt.ax` can be safe-by-construction** where its accesses are affine in known sizes; where they
  aren't (yet), it stays in the unsafe core with a noted obligation.

## References

- ADRs: 0050 (the raw systems layer this makes safe), 0039 (VC generation + L1 discharge), 0035
  (fixnum tagging — why a pointer is a raw `i64`), 0051/0052 (the f32 arrays whose accesses are the
  motivating obligation).
- Beads: `artex-ypp.5` (this), `artex-ypp.3` (the raw layer), `artex-ypp.6` (the `rt.ax` port that
  dogfoods it), `artex-0hz` (the Grade↔Move correspondence), `artex-ypp` (the off-Rust epic).
- Code: `selfhost/verify.ax` (`vc_for`/`vcgen_fn`), `selfhost/lia.ax` (`lia_fn`, discharge),
  `selfhost/grade.ax` (`gd_ok`, the use-count algebra); test `self_hosted_safe_systems_layer_ypp5`.
