---
name: artex-toolchain
description: Build, run, test, format, verify and debug Artex code with scripts/ax and axc, on both tiers, and work safely in the Artex repository (memory caps, timeouts, the self-host gate). Use when a task involves running Artex tools, reading a run-time death, or changing the compiler.
---

# The Artex toolchain

Written against commit `e65c34a` (2026-12-19). Commands run from the repository root.

## Safety first (non-negotiable on a shared machine)

- Wrap every run of `axc`, `scripts/ax`, a built Artex program, `scripts/rebuild-native.sh`, the
  oracle scripts, `z3` or `lean` in a memory cap and a timeout:
  `bash -c 'ulimit -v 6000000; timeout 120 scripts/ax run f.ax'`.
  Caps used in this repository: 6 GB / 60-120 s for small programs and `ax verify`; 27 GB / 300 s
  for test units; 30 GB / 900 s for `rebuild-native.sh` and units that import the compiler.
- One such process at a time. No background jobs.
- **Never run the full suite `scripts/ax-test.sh` uncapped**, and in a shared session not at all
  unless asked: it runs every unit on both tiers and takes tens of minutes and many GB.
- Never run `axc interp-run` or `interp-test` on the compiler's own sources or on units that
  import the compiler: the interpreter is 2-100x slower (2000x where it falls back to `eval.ax`) and has used many GB.
- `ax run` and `ax build` write `f`, `f.ll`, `f.rt.ll` next to the source. Work on copies outside
  the repository (`$TMPDIR`), never leave build products in the tree.
- Do not pass a file name you did not choose to `ax run`/`ax build`/`ax test`: the driver passes
  it to a shell unquoted (a name containing `$(..)` is executed).
- No network. Do not run `lean`, `lake` or `elan` through the `elan` proxy (it downloads); call a
  toolchain binary under `~/.elan/toolchains/<version>/bin/lean` directly.

## Build the compiler

`scripts/rebuild-native.sh` builds `compiler/target/native/axc` from the checked-in seed and the
current source with LLVM's tools alone, and must end with `fixpoint byte-for-byte`. About 4 minutes and
2.3 GB on a loaded machine. Needed once per checkout, and after any change to
`compiler/selfhost/*.ax`.

## Everyday commands

| Command | What it does |
|---|---|
| `scripts/ax check f.ax` | type, effect, grade and proof-rule checks; prints `ok` or the first error |
| `scripts/ax check --json f.ax` | one JSON object per diagnostic |
| `scripts/ax check --native f.ax` | also lists every construct that sends the program to the interpreter |
| `scripts/ax run f.ax` | check, compile natively (or fall back with a `note:`), run; exit status = `main`'s result. `scripts/ax run f.ax a b` passes `a` and `b` to the program |
| `scripts/ax f.ax a b` | the same as `run`, but leaves nothing beside the source. `scripts/ax -c 'code'` runs a piece of code, `scripts/ax -` reads it from standard input |
| `scripts/ax build -o out f.ax` | compile only, to `out`; without `-o` it leaves `f` and `f.ll` beside the source. `--release`: optimized by LLVM |
| `scripts/ax test f_tests.ax` | check the file, then run every `fn test_*() -> i64`; `PASS`/`FAIL` lines and a count. `--list`, `--only=NAME`, `--failed` choose tests |
| `scripts/ax verify f.ax` | proofs; see the `artex-proofs` skill |
| `scripts/ax effects f.ax [fn]` | what each function performs, the way to each operation, and why others are left out |
| `scripts/ax lint f.ax` | code that is legal and probably wrong: dropped test checks, ignored outcomes, unread values. Repair a finding; `// ax:allow rule: reason` on the line above is only for code that is right as it stands |
| `scripts/ax fmt f.ax` / `--check` | format in place / exit 1 if a file would change |
| `scripts/ax doc f.ax` | functions with their `///` comments |
| `scripts/ax spec f.ax` | refinements as `requires`/`ensures` |
| `scripts/ax explain AX0005` | a paragraph on an error code |
| `scripts/ax emit f.ax` | the LLVM IR |
| `scripts/ax repl` | the prompt; from a pipe it runs a session and prints values and errors |
| `scripts/ax lsp` | the language server (diagnostics only) |

`scripts/ax help` prints a summary; it omits `test`, `verify --receipt` and `verify --profile`,
which exist (see [`commands.md`](commands.md)).

## The two tiers

The same source runs as native code (LLVM, through `ax run`/`ax build`/`ax test`) or on the
tree-walking interpreter. Native is the default. A program falls back to the interpreter only when
an effect region cannot be compiled; the driver then prints one line starting
`note: not AOT-native`. To run the interpreter on purpose (to compare tiers):

```
bash -c 'ulimit -v 6000000; timeout 120 env AX_STD_DIR=lib/std compiler/target/native/axc interp-run f.ax'
bash -c 'ulimit -v 6000000; timeout 300 env AX_STD_DIR=lib/std compiler/target/native/axc interp-test f_tests.ax'
```

`interp-run` does **not** type-check: run `scripts/ax check` first. `interp-run f.ax a b` passes
program arguments (`argv(1)` is `a`, as in a built binary).

Every build prints `warning: overriding the module target triple ... [-Woverride-module]` and
`1 warning generated.` on stderr: harmless, ignore it. Both tiers are meant to print
the same bytes and exit codes; a difference is a bug worth reporting (known ones are listed in
`docs/trust/threat-model.md`).

## Reading a run-time death

```
error: index 7 out of bounds for a list of length 3 - get_or(xs, i, default) is the total form (ADR-0154 F2)
 --> f.ax:5:13
  |
5 |     print(xs[7])
  |             ^
```

Printed on standard output; exit status 1 (`panic` and failed `assert(c, msg)`: 101). The caret
is where the check fired. The death of a full stack
(deep non-tail recursion) has no place. A list of messages with fixes is in the `artex-language`
skill (`errors.md`).

## Memory: `AX_GC`

- A native program frees nothing by default. Build with `AX_GC=1 scripts/ax build f.ax` to link
  the conservative collector (2-3x slower on allocation-heavy code). The interpreter collects by
  default.
- `AX_GC=0` forces the collector off everywhere; `AX_GC_THRESHOLD=<bytes>` sets the trigger;
  `AX_GC_STATS=1` prints a line per collection to stderr.
- A run that did not die says nothing about memory: measure with `/usr/bin/time -f '%M KB'`.

More variables: [`commands.md`](commands.md).

## Gates (for compiler changes)

After editing `compiler/selfhost/*.ax`: `scripts/rebuild-native.sh` must reach the fixpoint, then
the relevant test units, then (if asked) the full suite. Individual gates, each sequential and
skipping loudly when its tool is missing:

| Gate | Checks |
|---|---|
| `scripts/ax-oracle.sh` | native solver vs Z3 on 307 obligations |
| `scripts/ax-lean-oracle.sh` | Lean proves the exported obligations and replays certificates (set `AX_LEAN` to a toolchain binary) |
| `scripts/ax-verify-fuzz.sh` | generated integer programs: verdicts vs running them |
| `scripts/ax-model-oracle.sh` | `std::mc` vs Quint (needs `NODE_OPTIONS=--max-old-space-size=4096`) |
| `scripts/ax-test.sh` | everything, including the tier-difference gate; the orchestrator's job |

The re-bless rule after a compiler change is in `CLAUDE.md`. Do not commit or push unless asked.

Details on every subcommand, flag and variable: [`commands.md`](commands.md).
