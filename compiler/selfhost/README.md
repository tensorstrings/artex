# The self-hosted Artex compiler

This is **the Artex compiler written in Artex** — not a demo. It lexes, parses, typechecks,
grade-checks, and either interprets or **compiles** Artex source; it compiles its own source
(the bootstrap fixpoint, ADR-0033) and rebuilds itself with no Rust from the checked-in seed
(ADR-0036, `scripts/rebuild-native.sh`).

This directory is flat because module resolution is sibling-based (ADR-0012) — every `use`d
module must sit next to its importer. Until ADR-0064 (unified module system) allows
subdirectories, the taxonomy below is the map; only the **live unit** is the compiler.

## The live compiler unit

Transitively `use`d from `artex.ax` (order mirrors `SELFHOST_SRC` in `src/cli.rs` and `mods`
in `scripts/rebuild-native.sh` — keep all three in lockstep until ADR-0064):

| file | role |
|------|------|
| `lexer.ax`  | source → `"kind:lexeme"` token list (escape-aware strings) |
| `ast.ax`    | the AST sum types (`AE`/`AV`/`APat`/`AArm`/…) + token helpers |
| `parse.ax`  | recursive-descent parser for real Artex block syntax |
| `eval.ax`   | tree-walk evaluator + builtins (the dynamic pole) |
| `emit.ax`   | the bytecode emitter (ADR-0031) |
| `llvm.ax`   | the native backend — textual LLVM IR (`emit_ll`/`emit_self`/`axc_main`, ADR-0034) |
| `vm.ax`     | the bytecode VM, itself in Artex (artex-bj6.12) |
| `verify.ax` | VC generation in Artex (ADR-0039) |
| `acir.ax`   | refinement → ACX-IR circuit lowering |
| `typeck.ax` | the typechecker (`tc_ok`/`tc_err`), differential-tested vs the host |
| `grade.ax`  | grade/quantale checks (`gd_ok`/`gd_err`), differential-tested vs the host |
| `lia.ax`    | Fourier–Motzkin LIA discharge, Z3-free (artex-6eq) |
| `artex.ax`  | the entry: `use` list, self-hosted module resolution, drivers, `main` |

## The runtime

| file | role |
|------|------|
| `rt.ax`     | **the value model in Artex** (ADR-0050/artex-9j2) — emitted as `rt.ll` (`axc emit-lib`): the value model, the strtod bridge, and the weak non-GC floor; linked into every binary |
| `gc.ax`     | **the ADR-0067 collector in Artex** (ADR-0124) — emitted as `gc.ll` (`axc emit-gc`): registry glue, adaptive threshold, snapshot, conservative scan + the hand-IR interposed allocator floor; linked into GC-tier binaries |

The C floor is **retired** (ADR-0068 realized by ADR-0124, epic `artex-puxf`): every link is
emitted IR; `extern` decls against libc/OS symbols remain — linking, not source. The former
`runtime.c`/`runtime_min.c`/`gc.c` live in git history.

## History (pre-unit self-hosting rungs — standalone, each with its own `main`)

**`history/`** — `bc_abi.ax` (dependency-free). The rest of the tier — `lang.ax`, `tc.ax`,
`parser.ax`, `fmt.ax` — **stays top-level until Rung 2**: host-tier tests load them with the
sibling-only host resolver and they (transitively) depend on the live `lexer.ax`.
ARCHITECTURE.md §2 flags all five as kept history; the live `parse.ax`/`typeck.ax` replaced
them.

## Demos & tracer bullets (standalone entries over the live modules)

**`demos/`** — `grade_demo.ax`, `typeck_demo.ax`, `effects_demo.ax`, `proofck_demo.ax`,
`clos_probe.ax`, `mc.ax` (model-checking tracer), `emit_enum_ll.ax`, `emit_scalar_ll.ax`,
`emit_ll_driver.ax`. Their `use lexer`-style imports resolve root-relative through
`selfhost/artex.pkg` (ADR-0064 b2). **Still top-level, pinned by host-tier tests** (the
frozen host is sibling-only and rejects path imports): `admit(_demo).ax`,
`legible(_demo).ax`, `units(_demo).ax`, `proofck.ax`, `hack_elab_demo.ax`,
`staging_demo.ax`. They move when the host tier retires (Rung 2 / artex-ypp).

## Run it

```
scripts/ax run <file.ax>          # the native self-hosted toolchain (no Rust)
compiler/target/release/ax run …  # the Rust host (interpreter/JIT tiers)
```

See `ARCHITECTURE.md` for the two-compiler map, `seed/README.md` for the no-Rust rebuild.
