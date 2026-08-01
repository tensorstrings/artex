<!-- fable-5 · 2026-07-29 · context: epic artex-vglz, alongside ADR-0116. The corpus survey
     found ~40 hand-rolled fold kernels (12 distinct `contains`, 7 `join`, 11 sum/count, 44
     find-index sites) — the stdlib exists to delete them. dict() rename already landed
     (artex-vglz.1, commit 7fc3c3a): dict = the structure, map = the operation. -->
---
status: accepted
---

# The standard library surface: list/dict/string modules, shipped beside the compiler

## Decision — shape and naming

- **Modules**: `std/list.ax`, `std/dict.ax`, `std/str.ax`, imported as `use std::list` (or
  selector form). Written in Artex, source-shipped — which preserves per-call-site row
  instantiation (`@prow`) for free; a future prebuilt-artifact stdlib must carry it (noted).
- **Subject-first signatures** (`map(xs, f)`), keeping both pipeline futures (|> and UFCS)
  open; the pipeline decision is its own mini-ADR gating corpus propagation (ADR-0116).
- **Row-polymorphic higher-order fns** (ADR-0090 machinery, shipped):
  `fn map[E](xs: Dyn, f: (Dyn) -> Dyn performs E) -> Dyn performs E` — a raising lambda
  instantiates E at the call site and the caller declares/handles it. Same shape for
  filter/fold/each/find/any/all.
- **v1 function set** (~20 list, ~8 dict, ~10 str):
  - list: `map filter fold fold_until each find find_index any all contains reverse append
    flatten flat_map take drop zip sort join index_map range_list` — array-backed honesty:
    `get` O(1), `push` amortized O(1) in-place; no cons-list head/tail matching needed.
  - dict: `from_list get_or insert delete update has_key keys values fold to_list` — with
    the cost model stated in the module header: the runtime dict is an association list;
    `insert`/`has_key`/lookup are **O(n)**. A real hash table (the GC-internal `ax_ht_*`
    machinery, exposed) is the follow-up bead gating any cheap-membership idiom.
  - str: `split join contains starts_with ends_with trim to_upper to_lower replace repeat`.
- **`fold_until`** (early-exit fold — Roc/Elixir/Clojure convergence): v1 ships the tagged
  value protocol (`f` returns `(continue?, acc)`), no row impact. The recorded direction is
  the row-honest spelling — a mult-0 `break_` Operation performed by the lambda and handled
  inside `fold_until` — a keystone dogfood deferred until the abort-evidence cost is
  measured.
- Naming per docs/style-guide.md: one concept one name (`len` not size/count; `dict` the
  structure, `map` the operation); `is_`/`has_` predicates; no `_p` suffixes.

## Decision — shipping mechanism

`module_src` (the resolver's single chokepoint) gains an **`AX_STD_DIR` fallback**: if the
unit-root-relative read is empty and the stem begins `std/`, retry `${AX_STD_DIR}/<stem>.ax`.
`scripts/ax` exports `AX_STD_DIR=$root/lib/std` alongside the existing `AX_RUNTIME`/
`AX_RT_SRC` exports; the stdlib sources live in `lib/std/`. A user project can still shadow
`std/` inside its own unit root (project wins — the fallback only fires on empty read).
Copy-in and builtin-prepended alternatives were rejected (duplication; fixpoint churn).

## Honesty section

- Stdlib internals use `push`-rebuild loops, so they inherit the ADR-0088 carve-out: an
  *effectful* map/filter under a multi-shot region runs at the interpreter tier. Recorded,
  with `lin`-unique buffers (ADR-0116 rung 2) as the future lift.
- The corpus's 12 `contains` / 7 `join` / 11 sum-count kernels retire in propagation slice
  ⑦ — after the pipeline mini-ADR, per ADR-0116's sequencing.
- The GC fix (artex-8uye) precedes propagation: stdlib churn on a leak-everything allocator
  is a memory-regression story otherwise.

## Consequences

New surface area = new tests (`std`-module test units under the existing `axc test`
convention) and a tour chapter (collections) once loops land. The stdlib is the first
library code whose signatures the style guide governs prescriptively — drift gets caught in
review against ADR-0117's table.
