---
status: proposed
---

# One dependent property in the native core: length-indexed bounds

**Status: Proposed** — the tracer `artex-fa6.3`, the dependency factor of the unified grade
(ADR-0059's factor D) fired end-to-end in the *self-hosted* compiler. Realized in
`compiler/selfhost/typeck.ax`; demonstrated by `compiler/examples/dependent_index.ax`. Brings the
fa6.2 Rust spike (`spike_gradual_dependent.rs`) into the real native core. Builds on ADR-0059 (the
unified calculus and its phase factor Φ), ADR-0001 (the decidable Core it stays inside), and
ADR-0071 (native-only surface).

## What this closes

ADR-0059 names dependency — *values occurring in types* — as one factor of the unified graded
construct, and ADR-0001 permits it in a restricted, decidable form (**Index**es over decidable
domains). The fa6.2 spike showed, in throwaway Rust, that one dependent property (length-indexed
`head`, legal only on a provably non-empty vector) can be checked soundly *if* the phase discipline
`run ↛ spec` holds. But nothing dependent was checked in the **actual** compiler: `Array[T, N]`
shapes were checked for *arithmetic conformance*, never for a *predicate read off the index*. This
tracer fires one such property inside the self-hosted checker, with no external tier.

## Decision

Make array indexing `a[k]` a **dependent bounds check** whose well-typedness is **decided by reading
the length value in the type**.

- Surface `a[k]` desugars to `get(a, k)` (`parse.ax`). When `a : Array[T, N]` — a length-indexed
  type, `N` a value in the type — and `k` is a **static literal**, the checker requires
  **`0 ≤ k < N`**, else the access is **refuted in-core** ("index k out of bounds for Array[_, N]").
- `a[0]` on `Array[_, 0]` is the spike's **head-of-empty** as a special case (`0 < 0` is false).
- The `get` accessor is shared with maps/lists, so the dependent check fires **only** on an
  `Array`-typed base with a literal index; every other `get` is unchanged (permissive `Dyn`).

**Phase discipline (ADR-0059 Φ = spec | run).** Artex's indexed-array dimensions are **literals**
(`parse.ax` encodes `Array:<elem>:<dim>` with a numeric dim), so the length index is `Φ = spec`
(static) *by construction* — there is no surface for a runtime-unknown length to enter the index
position. Only a **static literal index** is decided against it. A **dynamic (`Dyn`) array**, or a
**non-literal (run-phase) index** (`a[k]` with `k` a variable), is the gradual edge — permissive,
never coerced into a spec bounds proof. That is exactly the spike's `run ↛ spec` law, the one that
averts GRIP *wildcard trivialization* (a runtime-unknown value must not masquerade as a static
proof). Here it holds structurally rather than by an explicit phase check, because the only
spec-index inhabitants are literals.

**Lowering is untouched.** Nothing new is emitted: `a[k]` already lowers via `get`/`load_f32`. The
dependent check is purely a typecheck-time refinement; a well-typed access compiles and runs exactly
as before (`dependent_index.ax` runs to 40).

## Why this shape

- **It stays inside ADR-0001's decidable Core.** The property (`0 ≤ k < N`) is a decidable predicate
  over `Nat` **Index**es; reading two literals and comparing is total. No dependent *function* type,
  no undecidable conversion, no proof term — the tracer demonstrates dependency *without* reversing
  ADR-0001's exile of full dependency to the external tier. That reversal (a real graded-dependent
  Π) is ADR-0059's long-horizon claim; this is the smallest true instance under it.
- **Reuse `get`, invent nothing.** Indexing is already surface, already resolves, already lowers,
  already runs. Attaching the property to it (rather than a new `head` builtin) means zero changes to
  the resolver, the interpreter, or codegen — and no collision with user code (`head` is a legal
  user function name; an earlier draft that reserved it broke an existing test). The dependent check
  lives entirely in one typechecker refinement.
- **In-bounds stays `Dyn`, only out-of-bounds is newly refused.** The self-hosted `get` already
  returned `Dyn`; keeping that for in-bounds means no new *acceptance* divergence from the host
  (which does not bounds-check), and no downstream retyping of existing code. The only new verdict is
  a *rejection* of a statically out-of-bounds literal — which no valid program contains. So the
  fixpoint, the self-check, and the host/native parity gate all hold.

## Scope and non-goals (this slice)

- **One property.** In-bounds literal indexing (with head-of-empty as its `k=0, N=0` case). Not
  length algebra through `cons`/`append`/`tail`, not a dependent `Π`, not dependent *element* typing
  (in-bounds `a[k]` stays `Dyn`, matching the status quo rather than narrowing to `T`).
- **Literal indices only.** No computed/variable index reasoning (`a[k]`, `k` a binding), hence no
  need yet for the explicit `run ↛ spec` phase check — it is structural. Admitting computed indices
  (with a refinement like `k < N` discharged by `lia.ax`) is the next rung, and is where the phase
  check becomes load-bearing (a `?`/`Dyn` index must be blocked from the spec decision explicitly).
- **No Promotion.** Nothing here escalates to the external Proof tier; the property is decided in the
  Core. Promotion (ADR-0001) remains the path for properties the Core cannot decide.

## Consequences

- The dependency factor of ADR-0059 now has **type-level presence in the native compiler**, joining
  usage grade, effects (ADR-0073), and cost/Defect (ADR-0074). **All four factors of the unified
  graded construct now do real checking work** in the self-hosted core — the `fa6` epic's premise is
  no longer only on paper.
- **Next rungs** (to file): computed/variable indices bounds-checked via `lia.ax` refinements + the
  explicit `run ↛ spec` phase check (the spike's `check_index_enters_spec` made real); dependent
  *element* typing (`a[k] : T`); length algebra through `cons`/`append`/`tail`; and, the long
  horizon, fusing this index-dependency with the grade so ADR-0059's single graded-dependent binder
  is one construct, not four cooperating checks.
