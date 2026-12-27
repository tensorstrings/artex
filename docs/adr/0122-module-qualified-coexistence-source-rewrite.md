<!-- fable-5 · 2026-07-31 · context: bead artex-cr8r (follow-up to artex-a1t3). Produced by a
     design draft + one adversarial code-verification review that broke the draft's
     architecture twice (no shared ftable — the pipeline is string-typed and every pass
     re-parses; span-keyed parse metadata fails on interpolation holes, parser arity, and
     measured dict cost) and confirmed the salvage below. Design ACCEPTED; implementation is
     sliced and queued — no slice has landed yet. -->
---
status: accepted (implemented)
---

<!-- Execution status (fable-5 · 2026-08-01): all five slices landed — f82aebd (full-stem
     maps), 8e6a330 (the rewriter at cx_src), 433c288 (selector-import refs), 1215a71
     (entry-first assembly deleted; the trap confirmed as Rust-host residue), 3c453e9
     (diagnostics demangle + user-source back-mapping). Acceptance: qualified
     std::list::fold + std::dict::fold coexist and run (in-suite); resolution_use.ax
     COMPILE=42 pinned; AX0023 pinned for genuine ambiguity. Deviations amended in-body:
     `main` outside the coexistence domain; flat-dialect units exempt; collision-precise
     reserved-pattern lint. Every slice: fixpoint + re-bless + gen1==gen2 no-op proof. -->

# Module-qualified coexistence: collision-only mangling as a source-to-source resolve

A unit cannot hold two modules' same-named fns: assembly is text concat (`unit_src`), one
flat parse, last definition wins. artex-a1t3 made every reference that means a LOSING
module's definition a hard AX0023 — nothing misbinds silently, but `std/list`'s `fold` and
`std/dict`'s `fold` cannot coexist even qualified.

## Decision

**Collision-only mangling, applied as a source-to-source rewrite at the assembly
chokepoint** (`dep_modules_of` pairs → rewritten sources → concat; one place feeding every
consumer — native build, eval fallback, VM, JIT, `ax test`, the GC interp children, doc).

- Names defined in exactly one module keep bare keys — **zero change**; the compiler's own
  unit is collision-free (a1t3's detector enforces it), so the pass is a no-op on the
  bootstrap and the fixpoint is safe by construction.
- For each colliding name, the dep-order winner stays bare; each LOSING module's def is
  textually renamed to a **lexable reserved-pattern mangle** — `<mod with '/'→'__'>__<name>`
  (e.g. `std__list__fold`) — with a lint rejecting user defs that match the pattern. The
  mangle must be lexable (`$` is not an identifier char) precisely so the rewrite can happen
  before any parse and everything downstream (the hoist's `$loop$<fn>$` helper names, TCE's
  key equality, `@row:`/`@fpre:`/`@s:` per-name metadata, both tiers) inherits correctness.
- Refs rewrite per **module-local token coordinates** (each module parsed standalone, AST
  spans = module-local indexes; token→byte splice): qualified `m::f` chains that resolve to
  a loser; selector-imported bare refs meaning a loser (shadow-aware — the walk tracks
  binders exactly as eval/emit's scope-first lookup does); a losing module's own internal
  refs to its renamed defs, transitively (a recovered def's private colliding helpers
  recover too). Full-stem selector/alias maps (today's maps hold final segments only —
  `list`, not `std/list` — and must be rebuilt on `use_path_at` stems).
- **AX0023 stays** for genuinely ambiguous bare refs (two selector imports of one name).
  **New hard errors**: type-level collisions (struct/enum/effect-op/handler names — today
  undetected, and lethal under recovery since field elaboration would use the winner's slot
  order), and qualified refs to colliding names inside string-interpolation holes (spans
  cannot identify them — the a1t3-era hole misclassification is a filed bug).
- Visibility: the existing `res_selectors`/`res_quals` pub checks run before rewriting; the
  rewrite cannot bypass pub because every rewritten target is a validated selector, a
  validated qual, or the module's own def.

## Implementation order (each behind the self-host gate; from the review)

1. Full-stem selmap/alias/qual maps + type-collision detection (extends resolve.ax, no
   behavior flip).
2. The source rewriter for QUALIFIED refs only (syntactically explicit, no shadowing) +
   loser-def rename with transitive internal-ref rewrite — flips
   `test_qualified_misbind_refused`; adds the acceptance test: qualified `std::list::fold`
   and `std::dict::fold` side by side compile and run. First gen2-perturbing slice.
3. Selector-import bare-ref case — flips `test_cross_module_misbind_refused` and the std
   fold coexistence test.
4. Wire the chokepoint into `ax test` + the artex.ax `run_file*` drivers; kill or
   winmap-correct ENTRY-FIRST assembly (`unit_src_entry_first` makes the last-wins winner
   the opposite module from dep-order — any dep-order winmap is wrong on those drivers
   today).
5. Diagnostics demangle + delete the a1t3 `$loop$` exemption with a behavioral
   loser-loop test (the exemption's "losers are dead code" justification dies when losers
   become live).

## Consequences

- `run_program`/lenient `ax test` inherit the rewrite through the chokepoint — colliding
  test units stop silently last-winning (they do today; the suite's `tst_pick` must match
  test names by surface suffix so a mangled loser's `test_*` still runs, or test-name
  collisions are forbidden).
- Losers' recovered defs carry their `performs` rows/`@fpre:`/bounds automatically (textual
  rename precedes parse — the metadata keys follow the mangled name).
- Out of scope, documented: eval's `is_local_closure` non-closure-local divergence from the
  native scope-first rule (pre-existing tier divergence, not widened by this design).

## Amendments (implementation, artex-cr8r slice 2)

- **`main` is outside the coexistence domain.** The "compiler unit is collision-free"
  premise was false in reality: every standalone-runnable module deliberately carries a
  `fn main` (lexer.ax, fmt.ax ride the axc unit; every test unit's deps likewise), so
  `main` collisions are endemic and *positional* — the entry owns `main` by assembly
  order. Renaming dep mains would emit dead entries into every binary and could flip a
  unit's effect-shape tier (`ir_uses_runtime_effects` scans the whole IR). The rewrite
  skips `main`; refs meaning a losing `main` keep the a1t3 AX0023. With that exclusion
  the pass is a verified no-op on the whole existing corpus (probe: only `main` collides
  in any gated unit), so the fixpoint premise holds as designed.
- **The rewrite honors the ADR-0064 dialect gate.** Flat units (no pathy `use`, no
  alias, no visible `::` chain) keep their exact last-wins bytes — "flat units resolve
  as today" is a standing promise, and a deliberate override-by-redefinition in the flat
  world must not change meaning. Module-dialect units get coexistence.
- **The reserved-pattern lint is collision-precise, not spelling-broad.** `__` appears in
  legitimate names (`__ax_tr`, dunder idioms); rejecting the pattern wholesale would
  break them. Instead, a unit that already defines a name equal to a mangle the rewrite
  *introduces* is refused, positioned at that def.
- **An effect operation keeps its name (2026-12-27, artex-5kn).** A function that another module names like an
  operation is a loser too, whatever the order of the modules: it is renamed with the references of its own
  module and of its importers. Before, the check refused such a unit with a wrong "not imported", and without
  the check the function's own module called the operation. In one module a bare call of
  a name that is both is ambiguous (AX0023), and so is one of an own operation and an imported function.
- **A builtin keeps its name (2026-12-27).** A module may define `to_str`. Other modules, loops, literals and
  `${..}` still call the builtin. Before, a library that uses the builtin was refused.
- **Renames reach predicates, lemmas and `${..}` (2026-12-27, artex-aen, artex-hag, ADR-0226).** The calls in
  `where` and `decreases` were left as they were and could mean another module's function. A lemma's name now
  counts like a function's.
