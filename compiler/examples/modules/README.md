# Module-system test corpus — ADR-0064 / artex-0tb.1

Small programs for the unified module system from
[ADR-0064](../../../docs/adr/0064-unified-module-system-pure-artex.md):
private-by-default, `pub` exports, qualified `module::name`, `use` imports
(`use foo`, `use foo::{a, b}`, `use foo as f`), and in-module duplicate rejection.

They were written as failing tests before the module system existed. Every case now has the
outcome below.

File = module. A module's name is its filename stem (e.g. `pub_qualified_lib.ax` is
module `pub_qualified_lib`). Paired cases share a provider (`*_lib.ax`) and a consumer.

## Cases

| Case | Files | Outcome |
| ---- | ----- | ---------------------------- |
| (a) `pub` used qualified | `pub_qualified_lib.ax` + `pub_qualified_use.ax` | **COMPILE.** `use pub_qualified_lib` then `pub_qualified_lib::add1(41)` = 42. |
| (b) private referenced cross-module | `private_lib.ax` + `private_access_use.ax` | **REJECT.** `private_lib::secret` is not `pub`, so it is private to its module; `AX0007` at the reference. |
| (c) qualified vs unqualified | `resolution_lib.ax` + `resolution_use.ax` | **COMPILE.** Local `id` and imported `resolution_lib::id` are distinct; `id(0) + resolution_lib::id(41)` = 42. No flat union, no last-wins. |
| (d) selector import `{a, b}` | `selectors_lib.ax` + `use_selector.ax` | **COMPILE.** `use selectors_lib::{alpha, beta}` brings both unqualified; `alpha(0) + beta(31)` = 42. `gamma` deliberately not selected. |
| (d) alias import `as` | `selectors_lib.ax` + `use_alias.ax` | **COMPILE.** `use selectors_lib as sel` then `sel::gamma(-58)` = 42. |
| (e) duplicate def in one module | `duplicate_def.ax` | **REJECT.** Two `fn dup` in the same module is a hard error, `AX0009` (subsumes 0tb.2). |

The COMPILE cases evaluate to **42** at `main()`; run one with
`scripts/ax run compiler/examples/modules/use_alias.ax`. The consumer finds its `*_lib.ax` in this
directory.

`main.ax`, `lexer.ax` and `chars.ax` are an older three-file program that uses whole-module `use`
without `pub`; its `main()` is 1.

## Same name in two modules

Case (c) works because the compiler renames one of the two definitions when it puts the program
together (`resolution_lib__id`) and every reference that means it, also inside `${..}`
(ADR-0122, ADR-0226). `AX0023` remains for a bare name that could mean either: one that is
selector-imported from two modules, or an import that collides with a local definition.
