# Module-system test corpus — ADR-0064 / artex-0tb.1

These are **RED tests** (TDD). They exercise the unified module system from
[ADR-0064](../../../docs/adr/0064-unified-module-system-pure-artex.md):
private-by-default, `pub` exports, qualified `module::name`, `use` imports
(`use foo`, `use foo::{a, b}`, `use foo as f`), and in-module duplicate rejection.

The compiler cannot parse the module surface yet, so **every file here is expected to
fail today** — that is the point. As phases 1–2 (`lexer.ax`/`parse.ax`/`resolve.ax`)
land, each case should reach its intended outcome below.

File = module. A module's name is its filename stem (e.g. `pub_qualified_lib.ax` is
module `pub_qualified_lib`). Paired cases share a provider (`*_lib.ax`) and a consumer.

## Cases

| Case | Files | Expected once ADR-0064 lands |
| ---- | ----- | ---------------------------- |
| (a) `pub` used qualified | `pub_qualified_lib.ax` + `pub_qualified_use.ax` | **COMPILE.** `use pub_qualified_lib` then `pub_qualified_lib::add1(41)` = 42. |
| (b) private referenced cross-module | `private_lib.ax` + `private_access_use.ax` | **REJECT.** `private_lib::secret` is not `pub`, so it is private to its module; visibility/resolution error naming the ref site and that `secret` is not exported. |
| (c) qualified vs unqualified | `resolution_lib.ax` + `resolution_use.ax` | **COMPILE.** Local `id` and imported `resolution_lib::id` are distinct; `id(0) + resolution_lib::id(41)` = 42. No flat union, no last-wins. |
| (d) selector import `{a, b}` | `selectors_lib.ax` + `use_selector.ax` | **COMPILE.** `use selectors_lib::{alpha, beta}` brings both unqualified; `alpha(0) + beta(31)` = 42. `gamma` deliberately not selected. |
| (d) alias import `as` | `selectors_lib.ax` + `use_alias.ax` | **COMPILE.** `use selectors_lib as sel` then `sel::gamma(-58)` = 42. |
| (e) duplicate def in one module | `duplicate_def.ax` | **REJECT.** Two `fn dup` in the same module is a hard error (subsumes 0tb.2); error should point at both sites. |

All the COMPILE cases are also arranged to evaluate to **42** at `main()`, so once they
pass they double as runnable (`axr`) checks, not just `axc` (parse/typecheck) checks.

## Wiring notes (for later)

- Paired cases must be compiled as a **multi-module unit**: the consumer file plus its
  `*_lib.ax` provider(s) in this same directory.
- Negative cases (b, e) should assert **rejection with the stated reason**, not merely a
  nonzero exit — today they fail with a *parse* error; the target failure is a
  *visibility* (b) / *duplicate-definition* (e) error.
- Cross-module same-name is legitimate: case (c) is the positive control that in-module
  duplication (case e) is what gets rejected, not name reuse across modules.
- **Coexistence landed (ADR-0122, artex-cr8r):** case (c) **COMPILES to 42** — the
  collision-only source rewrite at unit assembly renames the LOSING module's def to the
  reserved mangle (`resolution_lib__id`) and splices every qualified chain that means it;
  the dep-order winner stays bare. `AX0023` remains for genuinely ambiguous bare refs
  (one name selector-imported from two modules, an import colliding with a local def) and
  for refs inside `${..}` interpolation holes that mean a loser (holes cannot be
  rewritten). The a1t3 halfway state (every loser-meaning ref a hard error) is history.
