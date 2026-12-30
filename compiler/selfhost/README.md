# The self-hosted Artex compiler

This is **the Artex compiler written in Artex** — not a demo. It lexes, parses, typechecks,
grade-checks, and either interprets or **compiles** Artex source; it compiles its own source
(the bootstrap fixpoint, ADR-0033) and rebuilds itself with no Rust from the checked-in seed
(ADR-0036, `scripts/rebuild-native.sh`). The Rust host that birthed it is **deleted**
(ADR-0068/0098/0099 — its history: `git log -- compiler/src`).

Subdirectories exist under the unified module system (ADR-0064): `tests/` (the `.ax` suite),
`demos/` (standalone entries over the live modules), `history/` (retired rungs). `axc`
resolves the `use` graph itself from the entry (`artex.ax`) — there is no external module
list to keep in lockstep (the old `mods=` lockstep is dead, ADR-0064 b2).

## The live compiler unit

Rooted at `artex.ax`'s `use` list (axc resolves the graph itself):

| file | role |
|------|------|
| `lexer.ax`  | source → `"kind:lexeme"` token list (escape-aware strings) |
| `ast.ax`    | the AST sum types (`AE`/`AV`/`APat`/`AArm`/…) + token helpers |
| `parse.ax`  | recursive-descent parser for real Artex block syntax |
| `prep.ax`   | the interpreter: a program prepared into native closures over native values (ADR-0198) |
| `eval.ax`   | tree-walk evaluator + builtins (the reference; runs what `prep.ax` refuses) |
| `emit.ax`   | the bytecode emitter (ADR-0031) |
| `llvm.ax`   | the native backend — textual LLVM IR + the `axc` drivers (`emit_ll`/`emit_self`/`axc_main`, ADR-0034) |
| `vm.ax`     | the bytecode VM, itself in Artex (artex-bj6.12) |
| `verify.ax` | VC generation in Artex (ADR-0039) |
| `visibility.ax` | `pub`/visibility lint |
| `restrict.ax` | `ax check --restricted`: the builtin allowlist and the call paths to refused builtins (ADR-0176) |
| `macro.ax` | macros: expansion of the resolved source, hygiene, positions (ADR-0244) |
| `comptime.ax` | constants that call a `pure fn` are worked out here (ADR-0244) |
| `resolve.ax` | module-unit resolution with diagnostics (ADR-0064 slice b) |
| `acir.ax`   | refinement → ACX-IR circuit lowering |
| `typeck.ax` | the typechecker (`tc_ok`/`tc_err`) |
| `grade.ax`  | grade/quantale checks (`gd_ok`/`gd_err`) |
| `rows.ax` | a function that meets a function type performs no more than the type states, and what the clauses of a handler perform (ADR-0294); it collects what derive.ax needs |
| `derive.ax` | the row of every function through all it calls, what cannot happen, and the report of `ax effects` (ADR-0296) |
| `ugrade.ax` | the unified body-grade — one walk producing the effect row + determinism corner (ADR-0059/0076) |
| `lia.ax`    | Fourier–Motzkin LIA discharge, Z3-free (artex-6eq) |
| `smt.ax`    | the native Z3 subprocess driver for nonlinear discharge (ADR-0099 step 3) |
| `artex.ax`  | the entry: `use` list, drivers, `main` |

Plus their transitive `use`s — among them `listops.ax` (list/str helpers), `unified.ax`
(the product grade Q, ADR-0059), `fmt.ax` (`ax fmt`, the zero-config formatter, ADR-0114),
`lsp.ax` (`ax lsp`, the stdio LSP server, ADR-0123), `project.ax` (`ax new` and project commands, ADR-0181), `pkg.ax` (packages, ADR-0249), `jit.ax`, `eps.ax`, `json.ax`, and the
**native proof stack** (`air.ax`/`air_fri.ax`/`air_stark.ax`/`stark.ax`/`cstark.ax`/
`fri.ax`/`fri_prover.ax`/`field.ax`/`merkle.ax`/`ntt.ax`/`poseidon.ax`/`transcript.ax`/
`mtrace.ax`/`laws.ax` — the circuit→AIR arithmetization gone native, ADR-0099 step 4).

## The runtime

| file | role |
|------|------|
| `rt.ax`     | **the value model in Artex** (ADR-0050/artex-9j2) — emitted as `rt.ll` (`axc emit-lib`): the value model, the strtod bridge, and the weak non-GC floor; linked into every binary |
| `gc.ax`     | **the ADR-0067 collector in Artex** (ADR-0124) — emitted as `gc.ll` (`axc emit-gc`): registry glue, adaptive threshold, snapshot, conservative scan + the hand-IR interposed allocator floor; linked into GC-tier binaries |

The C floor is **retired** (ADR-0068 realized by ADR-0124, epic `artex-puxf`): every link is
emitted IR; `extern` decls against libc/OS symbols remain — linking, not source. The former
`runtime.c`/`runtime_min.c`/`gc.c` live in git history.

## History (pre-unit self-hosting rungs)

**`history/`** — `bc_abi.ax` (dependency-free). `lang.ax`, `tc.ax`, and `parser.ax` are kept
history at top level (ARCHITECTURE.md §2 flags them; the live `parse.ax`/`typeck.ax`
replaced them). Note `fmt.ax` is NOT history — the name now belongs to the live `ax fmt`
formatter (ADR-0114), which superseded the Stage-2 toy pretty-printer that once lived there.

## Demos & tracer bullets (standalone entries over the live modules)

**`demos/`** — `grade_demo.ax`, `typeck_demo.ax`, `effects_demo.ax`, `proofck_demo.ax`,
`clos_probe.ax`, `mc.ax` (model-checking tracer), `jit_probe.ax`, `jit_tier_demo.ax`,
`stark_demo.ax`, `emit_enum_ll.ax`, `emit_scalar_ll.ax`, `emit_ll_driver.ax`. Their
`use lexer`-style imports resolve root-relative through `selfhost/artex.pkg` (ADR-0064 b2).
A few standalone entries remain top-level with their demos (`admit(_demo).ax`,
`legible(_demo).ax`, `units(_demo).ax`, `laws_demo.ax`, `proofck.ax`, `hack_elab_demo.ax`,
`staging_demo.ax`).

## Run it

```
scripts/ax run <file.ax>          # the native self-hosted toolchain — no Rust, no cargo
```

See `ARCHITECTURE.md` for the compiler map, `seed/README.md` for the seed rebuild.
