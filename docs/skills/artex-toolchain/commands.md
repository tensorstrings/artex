# Commands, flags and environment variables

All verbs go through `scripts/ax <verb>`, which sets the environment (`AX_STD_DIR`, the runtime
sources, the rt.o cache, `ulimit -s unlimited`) and runs `compiler/target/native/axc`. Checked at
`e65c34a` against the dispatcher in `compiler/selfhost/llvm.ax` and by running each verb.

## `scripts/ax` verbs

| Verb and flags | Notes |
|---|---|
| `check [--json] f.ax` | `ok` or the first error, exit 0/1. `--json`: one object per diagnostic, nothing for a clean file |
| `check --native f.ax` | `ok: f.ax compiles natively` (exit 0), or `not native: ...` with every cause (exit 1). For programs with `main` |
| `build [-o PATH] [--release] [--native-only] f.ax` | native executable at `PATH`, or `f` plus `f.ll` beside the source. In a project without a file: `target/debug/<name>`, with `--release` `target/release/<name>`. Falls back to embedding the interpreter (with a `note:`) unless `--native-only` |
| `new <name>` | create a project: `artex.pkg`, `main.ax`, a module with a proved contract, a test |
| `run [-o PATH] [--release] [--native-only] f.ax [args]` | build then run with the arguments; options stand before the file; the exit status is `main`'s result |
| `f.ax [args]`, `-c 'code' [args]`, `- [args]` | run at once and leave no files. Code is a whole program, or statements after any `use` items |
| `test [--native-only] f.ax` | every `fn test_NAME() -> i64`: 0 = pass, else the number of failed checks. Prints `PASS`/`FAIL` lines and a count, exit 1 on any failure. A test whose body dies is a failure |
| `verify [--strict] [--no-z3] [--oracle] [--cert out.json] [--lean dir] [--receipt out.json] f.ax` | see the `artex-proofs` skill. `--strict`: UNDECIDED and OUTSIDE PROFILE also exit 1 |
| `verify --profile` | prints the verification profile `artex-verify-1` |
| `emit f.ax` | LLVM IR on stdout |
| `doc f.ax` | functions, `spec fn`s and lemmas with `///` comments (no parameter types) |
| `spec f.ax` | refinements as `requires`/`ensures` |
| `fmt [--check\|--verify] path..` | format in place; `--check` exits 1 if a file would change; a directory walks its `.ax` files |
| `explain [AXnnnn]` | a paragraph per code; no argument lists the codes; `10` means `AX0010` |
| `repl` | expressions from stdin; `:quit` or Ctrl-D exits |
| `lsp` | language server on stdio (diagnostics on edit) |
| `help` | summary (incomplete: omits `test`, `--receipt`, `--profile`) |

## `axc` subcommands not routed by `scripts/ax`

Call `compiler/target/native/axc` directly, with `AX_STD_DIR=lib/std` so `use std::..` resolves:

| Subcommand | Use |
|---|---|
| `interp-run f.ax [args..]` | run on the interpreter. No type check. Collects garbage by default |
| `interp-test f_tests.ax` | run a test unit on the interpreter (what the tier-difference gate does) |
| `front-check`, `unit-check`, `test-check`, `interp-test-run`, `emit-lib`, `emit-gc`, `emit-applib` | internal to the driver and the build |

## Environment variables

| Variable | Effect |
|---|---|
| `AX_GC=1` | at build time, link the collector into a native program |
| `AX_GC=0` | collector off everywhere |
| `AX_GC_THRESHOLD=<bytes>` | bytes allocated between collections (default 4 MB; 0 = no automatic collection) |
| `AX_GC_STATS=1` | one line per collection on stderr |
| `AX_NATIVE_ONLY=1` | same as `--native-only` |
| `AX_NO_Z3=1` | same as `verify --no-z3` |
| `AX_LEAN=<path>` | the `lean` binary the Lean oracle script uses |
| `AX_JIT=1` / `AX_JIT_DIR=<dir>` | interpreter JIT and its cache directory (default: a private per-user directory; an explicit one must be writable only by you) |
| `AX_DEATH_JSON=1` | interpreter-tier deaths as one JSON object |
| `AX_STD_DIR=<dir>` | where `use std::..` looks (set by `scripts/ax`) |
| `AX_PHASE_MEM=1`, `AX_DFE_STATS=1` | compiler diagnostics |
| `AX_RT_SRC`, `AX_GC_SRC`, `AX_INTERP_SRC`, `AX_INTERP_LIB`, `AX_RT_CACHE` | set by `scripts/ax`; leave alone |

## Exit statuses

| Situation | Exit |
|---|---|
| `ax check` ok / error | 0 / 1 |
| a program's `main` returns n | n |
| a named run-time death | 1 |
| `panic`, failed `assert(c, msg)` | 101 |
| `exit(n)` | n |
| a full stack (calls nested too deeply) | 1 |
| `ax verify`: REFUTED, UNPARSED, INTERNAL ERROR | 1 |
| `ax verify`: UNDECIDED or OUTSIDE PROFILE only | 0 (1 with `--strict`) |
| `ax test`: any failure, a file the checker rejects, or no test selected | 1 |
| `std::mc::mc_report(rs)` returned from `main` | the number of violations |

## Projects

A directory containing a file named `artex.pkg` is a unit root; `use a::b` reads `<root>/a/b.ax`.
Without one, the entry file's directory is the root. In this repository the marker files contain
the word `unit`; it can also hold `name = ...` and `entry = ...`. With no file, `check`, `run`,
`build`, `test` and `verify` act on the enclosing project (`run -- args` passes arguments). A project may provide its own `std/` to shadow the shipped library.

`dep NAME = ../dir` in `artex.pkg` makes the package in that directory usable: `use NAME::{f}` takes from its `lib.ax`,
`use NAME::mod::{f}` from a module its `artex.pkg` lists in `public = mod`. Only directories work so far, no URLs or versions.
