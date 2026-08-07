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
  Artex), and an adaptive JIT tier.
- Effects and handlers with opt-in, gradual `performs` row checking, and checked handler
  multiplicity: `gr[n]` operation ceilings and the `strict effect` exactly-once default.
- Verification: `where` refinements and the failure surface, discharged by a built-in
  decidable linear-arithmetic solver first, escalating to Z3 (as an external subprocess)
  for the rest.
- Usage grades (`lin`/`aff`/`ghost`, counted `gr[n]`/`gr[a..b]`) and the `defect` grade.
- Garbage collection, default-on for the dynamic tier.
- Tooling: positioned diagnostics with stable `error[AXnnnn]` codes, a language server
  (`axc lsp`, diagnostics), a tree-sitter grammar, a zero-config formatter (`ax fmt`),
  a test runner (`ax test`), and a REPL.

Every claim above is exercised by CI: the tour chapters compile and run on every commit.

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
byte-for-byte (`gen2 == gen3`). The script exits nonzero on divergence, and CI runs the
same gate on every commit.

## Editor support

Neovim gets diagnostics through the language server (`scripts/ax lsp`) and highlighting
through the tree-sitter grammar (`editors/tree-sitter-artex/`). Setup instructions:
[docs/editors/neovim.md](docs/editors/neovim.md).

## Documentation

- [docs/tour/](docs/tour/) — ten small runnable programs that teach the language; start here.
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
