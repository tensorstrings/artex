---
status: accepted
---

# Modules: file = module, `use` builds one entry-driven compilation unit

> **Revised by [ADR-0064](0064-unified-module-system-pure-artex.md) (proposed):** the flat
> namespace and deferred visibility are replaced by the unified pure-Artex module system once
> 0064 lands; this ADR describes the system as shipped and still current until then.

A **module is a file**; `use name` imports the sibling module `name.ax`. A
**compilation unit** is an entry file plus the transitive closure of its `use`s,
unioned into one `Program` with a single **flat namespace**. All declarations are
public; qualified names (`mod::fn`) and visibility are deferred.

## Context

Stage-1 (`artex-8au`) is the last data-plumbing piece before self-hosting
(`artex-bj6`): a compiler-in-Artex spans many files (lexer, parser, ast, typeck, …)
that must call one another. Until now a program was a single `parse_program` over one
`.ax` file. The bead asked for a decision: file = module or explicit `module {}`
decls? import surface? visibility? name resolution across modules?

## Decision and rationale

- **File = module.** The lightest model with no new block syntax — the unit of
  reuse is the unit of editing, as in Go/Python/Rust-2018. An explicit `module {}`
  declaration buys nested namespaces we do not yet need and costs surface complexity
  against ADR-0007's sigil budget.
- **`use name` imports a sibling.** `name` resolves to `<entry-dir>/name.ax`. `use`
  is a soft keyword (no lexer change) parsed to `Item::Use(name)`; the loader
  (`cli::load_unit`) resolves and **strips** it, so a unioned `Program` contains only
  real declarations and typeck/runtime are untouched.
- **One entry-driven compilation unit, flat namespace.** `ax check|build|run
  <entry.ax>` loads the entry, transitively loads each `use`d module once (a visited
  set absorbs cycles and diamonds), and unions all items. Within a unit every name is
  visible to every module — `kind_of`/`is_open` resolve directly across files. This is
  the smallest thing that lets the self-hosted compiler's files cooperate, and it
  matches the existing flat `Program::function(name)` resolution exactly.
- **Public by default; no qualified access yet.** Visibility (`pub`) and qualified
  names (`lexer::kind_of`) are real features but orthogonal to "many files cooperate";
  deferring them keeps this bead a tracer-bullet vertical slice.

## Consequences / open

- **Name clashes are unresolved:** two modules defining the same name both land in the
  unit and `Program::function` returns the first. Acceptable at MVP scale; a duplicate-
  definition error (or namespacing) is the natural follow-up when it bites.
- **`ax build <dir>` keeps its per-file semantics** (build every `.ax`'s front-end
  independently). The *compilation unit* is entry-driven via `use`, not directory-
  driven — the standard model — so the two coexist without conflict.
- Resolution is flat-directory only (`<entry-dir>/name.ax`); nested module paths and a
  future `artex.toml` manifest (search roots, unit boundaries) are deferred.
- Imports are unordered and erased before typeck, so there is no initialization-order
  or shadowing semantics to specify yet.
