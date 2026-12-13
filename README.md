# Artex

Artex is a programming language in which dynamic scripting, compiled native code, and
formally verified code are points on one gradient rather than separate languages. The same
source runs in an interpreter at one end and compiles — via LLVM IR and clang — to a
verified native binary at the other; you move along the gradient by adding annotations,
never by rewriting. Algebraic effects are the keystone: recoverable errors, capabilities,
and ordinary effects travel in a single effect row on a function's type, given meaning by
handlers. The compiler is written in Artex itself and rebuilds from a checked-in LLVM IR
seed using clang alone — no Rust, no C runtime, no cargo, no other compiler in the loop.

## A taste

Effects and handlers ([docs/tour/06_effects.ax](docs/tour/06_effects.ax)):

```
effect Cost {
    ask() -> i64
}
effect Fail {
    raise(code: i64) -> Never
}

handler Cpu for Cost {
    ask() => resume(7)
}

// `performs` declares a fn's effect row — the operations that may escape it.
fn estimate() -> i64 performs ask {
    ask() + ask()
}

fn safe_div(x: i64, y: i64) -> i64 performs raise {
    if y == 0 { raise(1) } else { x / y }
}

// A bare `performs` (empty row) declares an effect-free surface.
fn run() -> i64 performs {
    with Cpu {
        let d = try { safe_div(10, 0) } handle Fail(e) => -1
        estimate() + d              // 7 + 7 + (-1)
    }
}
```

Refinements and usage grades ([docs/tour/07_grades.ax](docs/tour/07_grades.ax)) — all
opt-in; `ax verify` discharges the `where` proofs:

```
fn inc(x: i64 where 0 <= x) -> i64 where 0 <= result {
    x + 1
}

fn consume(t: lin i64) -> i64 {
    t + 1                           // exactly one use of `t`
}
```

## Status

Artex is early and pre-1.0. The language and tooling move fast, and there are no stability
promises yet. What works today:

- Native compilation: the self-hosted compiler emits LLVM IR and drives clang itself.
- The dynamic end of the gradient: a tree-walking interpreter, a bytecode VM (written in
  Artex), and an adaptive JIT tier (opt-in, `AX_JIT=1`). A few effect shapes still run on the
  interpreter instead of compiling natively, and are much slower there.
- A soundness floor for the partial operations: integer overflow and division or remainder
  by zero, an out-of-range list/string/tuple index, a missing dict key, `read_file` on a
  missing file and a scalar `match` with no matching arm stop the program with a named,
  positioned error on both tiers instead of answering a wrong value (one known exception: on
  the interpreter, a non-matching `match` in a function's tail position answers `0`). Total forms
  (`get_or`, `has`, `std::list::get_opt`, `std::io::read_file_opt`, `path_exists`,
  `wrapping_add/sub/mul`) are there when you mean it. `i64` is a 63-bit integer today.
- Effects and handlers with opt-in, gradual `performs` row checking, and checked handler
  multiplicity: `gr[n]` operation ceilings and the `strict effect` exactly-once default.
- Verification: `where` refinements, loop invariants, the failure surface, and proof steps
  written in the source (`pure fn`, `lemma`, `assert p`, `decreases`, `spec fn`, `unfold`).
  `ax verify` prints one PROVED / REFUTED / UNDECIDED verdict per obligation and exits 1 on a
  refuted one (`--strict`: on an undecided one too). A built-in solver (linear arithmetic,
  `/` and `%` by constants, some products) decides first and each of its verdicts is checked
  by a small certificate checker; Z3, when installed, is asked only about what it leaves
  undecided (`--no-z3` turns that off). PROVED is over unbounded integers: it means "holds
  whenever the function returns", and overflow still traps at run time.
- Usage grades (`lin`/`aff`/`ghost`, counted `gr[n]`/`gr[a..b]`) and the `defect` grade. A
  graded value may not be passed to an ungraded parameter, stored in a container, or used
  in a body that reaches a multi-shot operation; such flows are refused rather than tracked.
  Linear returns and fields do not exist yet, so a graded value returned from a function is
  unrestricted in the caller.
- Type annotations are enforced at check time for scalars, `Bool`, `List[T]`, `Dict[K, V]`
  and function types where both sides are known, including inside loop bodies. A `Dyn` value
  that reaches a declared type (a typed parameter, `let`, return, field, an element read from
  a declared container, or an explicit `x as T`) is checked when the program gets there and
  stops it with a named error on both tiers. The check is shallow and has known gaps (listed
  in [docs/reference/pitfalls.md](docs/reference/pitfalls.md)).
- Garbage collection: default-on for the dynamic tier; a native program frees nothing
  unless built with `AX_GC=1`.
- Tooling: positioned diagnostics with stable `error[AXnnnn]` codes, a language server
  (`ax lsp`, diagnostics), a tree-sitter grammar, a zero-config formatter (`ax fmt`),
  a test runner (`ax test`), and a REPL.

`scripts/ax-test.sh` runs the test suite, every tour chapter and the examples (not the
reference snippets). A GitHub Actions workflow (`.github/workflows/ci.yml`) runs the fixpoint
gate and that script on pushes to `main` and on pull requests; this repository does not record
whether those runs pass. A reference manual that describes current behaviour, with every snippet run, is in
[docs/reference/](docs/reference/).

## Building

The only prerequisite is `clang` — that is the point. The compiler is reborn from a
checked-in seed (`compiler/seed/axc.ll.gz`, the compiler's own LLVM IR) every build:

```bash
git clone https://github.com/tensorstrings/artex
cd artex
scripts/rebuild-native.sh     # clang + seed + source -> the native compiler `axc`
```

Then:

```bash
scripts/ax check  file.ax     # typecheck + grade-check — names the error, with position
scripts/ax build  file.ax     # compile to a native executable
scripts/ax run    file.ax     # build, then execute (exit code = main's i64)
scripts/ax verify file.ax     # prove `where` refinements + the failure surface
scripts/ax test   file.ax     # run a *_tests.ax unit's test_* fns
scripts/ax fmt    file.ax     # zero-config formatter (--check to verify, not rewrite)
scripts/ax repl               # the interpreter, interactively
```

Other verbs: `emit`, `doc`, `spec`, `lsp`.

The correctness anchor is the self-host fixpoint: `rebuild-native.sh` has the freshly
built compiler re-emit its own source, and the result must reproduce itself
byte-for-byte (`gen2 == gen3`). The script exits nonzero on divergence, and the CI workflow
runs the same gate.

## Editor support

Neovim gets diagnostics through the language server (`scripts/ax lsp`) and highlighting
through the tree-sitter grammar (`editors/tree-sitter-artex/`). Setup instructions:
[docs/editors/neovim.md](docs/editors/neovim.md).

## Documentation

- [docs/tour/](docs/tour/) — eleven small runnable programs that teach the language; start here.
- [docs/reference/](docs/reference/) — a reference manual, one page per area, every snippet run.
- [CONTEXT.md](CONTEXT.md) — the language glossary: gradient, grades, effect rows, casts.
- [VISION.md](VISION.md) — the intent and the pathway.
- [ARCHITECTURE.md](ARCHITECTURE.md) — how the self-hosted compiler is put together.
- [docs/adr/](docs/adr/) — the decision record; every significant design has an ADR.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The short version: build with
`rebuild-native.sh`, test with `scripts/ax-test.sh`, and any change to the compiler must
pass the self-host fixpoint gate.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE))
- MIT license ([LICENSE-MIT](LICENSE-MIT))

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for
inclusion in the work by you, as defined in the Apache-2.0 license, shall be dual
licensed as above, without any additional terms or conditions.
