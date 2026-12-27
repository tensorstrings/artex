# Contributing to Artex

## Build and test loop

Build on x86-64 Linux with LLVM 17 or newer (`lli`, `opt`, `llc`: the package `llvm`), or on
Apple Silicon macOS with the same (`brew install llvm`). Use a native arm64 shell on macOS. From the repo root:

```bash
scripts/rebuild-native.sh     # rebuild the compiler `axc` from the checked-in seed + source
scripts/native-smoke.sh       # native and interpreter checks, file I/O, proofs and GC
scripts/ax-test.sh            # the .ax test suite (every *_tests.ax unit + the examples sweep)
```

For the full suite on Apple Silicon, install Bash 5 and GNU `timeout`
(`brew install bash coreutils`). If `/bin/bash` comes first on your path, run
`PATH="$(brew --prefix)/bin:$PATH" AX_TEST_J=1 scripts/ax-test.sh`.
The bootstrap and native smoke test also work with the system Bash.

Convention: wrap gate and suite runs in a memory guard. Some failure modes interpret
large workloads and can exhaust a development machine before they fail:

```bash
( ulimit -v 16777216; timeout 1800 scripts/ax-test.sh )
```

## The self-host gate (non-negotiable for compiler changes)

The compiler is written in Artex and compiles itself. There is no other compiler to
check it against, so correctness is anchored by a fixpoint: the freshly built compiler
re-emits its own source, and the output must reproduce itself **byte-for-byte**
(`gen2 == gen3` in `rebuild-native.sh`). If your change makes the compiler emit even
slightly different IR for its own source on the second and third pass, the build fails —
that divergence is exactly the class of self-compilation bug the gate exists to catch.

After **any** change to `compiler/selfhost/*.ax` or codegen:

1. Run `scripts/rebuild-native.sh --refresh-seed`. This checks the fixpoint and
   refreshes both [bootstrap seeds](compiler/seed/) in their canonical Linux ABI.
2. Run `scripts/rebuild-native.sh` again to confirm the fresh seed converges.
3. Run `scripts/native-smoke.sh` and `scripts/ax-test.sh`.

CI runs the same gate (plus the demo sweep and a GC smoke test) on every commit — a PR
that skips it locally will fail there.

## Grammar changes

Any change to surface syntax must keep the tree-sitter grammar
(`editors/tree-sitter-artex/`) in step. The executable spec is the corpus check — every
tracked `.ax` file in the repo must parse without ERROR or MISSING nodes:

```bash
editors/tree-sitter-artex/corpus-check.sh
```

CI runs this too.

## Where decisions live

Design decisions are recorded in `docs/adr/`. A significant change — new syntax, a
semantics change, anything that resolves a design question — comes with an ADR in the
same PR. Read the neighboring ADRs first; the numbering is the project's memory, and
many "obvious" alternatives were already tried and written down.

## Code style

- `.ax` code is formatted by the compiler's own formatter: `scripts/ax fmt <file>`
  (`--check` in CI-style verification). Formatted code is expected; there is no config.
- Naming, casing, and the canonical builtin vocabulary are in `docs/style-guide.md`.
- Vocabulary matters here: use the terms as fixed in `CONTEXT.md` (Grade, Effect row,
  Failure vs Panic, Cast, Boundary, …).

## Finding work

Check the issue tracker at `https://github.com/tensorstrings/artex/issues`. Good first
contributions are tour chapters, diagnostics polish, standard-library functions
(`lib/std/`), and grammar/editor support; the deep end is the compiler itself
(`compiler/selfhost/`) — effect-row inference, verification, and codegen. If you want to
work on something substantial, open an issue first so the design can be discussed before
the code exists.

## License of contributions

Artex is dual-licensed under Apache-2.0 and MIT (see [README.md](README.md)).

Unless you explicitly state otherwise, any contribution intentionally submitted for
inclusion in the work by you, as defined in the Apache-2.0 license, shall be dual
licensed as above, without any additional terms or conditions.
