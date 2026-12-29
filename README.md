> [!CAUTION]
> # ⚠️ INCOMPLETE AND EXPERIMENTAL
>
> **Artex is unfinished research software. Do not use it for anything that matters.**
>
> - It has known bugs, including some that crash, corrupt memory or silently give wrong answers.
> - The language, library and tools change without notice, and code that works today may not tomorrow.
> - `ax verify` and the restricted sandbox are experimental too. Do not rely on them for safety or security.

# Artex

**Start with a script. Compile it to native code. Prove the properties you care about.**

Artex is an experimental, self-hosted programming language. You can sketch a function with
dynamic values, give it a precise interface, then ask the verifier to check a contract.
The body stays the same. You choose how far to go, function by function.

[Quick start](#quick-start) · [Everyday code](#everyday-code) · [Language tour](docs/tour/) · [Reference](docs/reference/) ·
[Trust model](docs/trust/) · [Feature catalogue](docs/feature-catalogue.md) · [Benchmarks](bench/)

## One function, three levels of precision

Suppose you're writing a ledger. You need to know how much money remains after a withdrawal.
Start with the arithmetic:

```artex
fn withdraw(balance, amount) { balance - amount }
```

Use integer amounts in cents and make the interface explicit:

```artex
fn withdraw(balance: i64, amount: i64) -> i64 { balance - amount }
```

Both arguments can be integers and still leave the account overdrawn. Add a rule for callers
and a guarantee for the result. Save this version as `withdraw.ax`:

```artex
fn withdraw(balance: i64, amount: i64 where 0 <= amount && amount <= balance)
    -> i64 where result >= 0 {
    balance - amount
}

fn main() -> i64 {
    print(withdraw(1000, 250))
    0
}
```

The caller must show that the withdrawal fits the balance. The function must show that the
remaining balance is nonnegative. `ax verify` checks both. The `where` clauses are proof
obligations; use an explicit runtime check for untrusted input.

## Quick start

On x86-64 Linux, use Bash, gzip and LLVM 17 or newer (the package `llvm`). On Apple
Silicon macOS (experimental), use a native arm64 shell and LLVM
(`brew install llvm`). The compiler and runtime
are written in Artex. The build starts from a [checked-in LLVM IR seed](compiler/seed/),
so you don't need an existing Artex installation. Z3 is optional.

```bash
git clone https://github.com/tensorstrings/artex
cd artex
scripts/rebuild-native.sh
scripts/ax docs/tour/01_hello.ax
scripts/ax -c 'print("${2 * 21}")'
scripts/ax                                         # the prompt
```

To use `ax` outside the checkout, build a self-contained directory and add its
`bin` directory to your path:

```bash
scripts/package-native.sh "$HOME/artex-tools"
export PATH="$HOME/artex-tools/bin:$PATH"
ax new hello && cd hello
ax run && ax test && ax verify
ax build --release                                 # target/release/hello
```

Choose a new directory with no spaces or shell metacharacters. The package
includes the compiler, runtime, collector, interpreter and standard library.
Keep the directory together when moving it. It needs no C compiler and no linker;
only `--release`, for optimized programs, needs LLVM's `opt` and `llc`.
See [tooling](docs/reference/tooling.md) for platform and installation details.

With `withdraw.ax` in the repository root:

```bash
scripts/ax check withdraw.ax
scripts/ax run withdraw.ax                         # prints 750
scripts/ax verify --receipt receipt.json withdraw.ax
```

Try changing `250` to `1250`. The types still check. The verifier can now refute the
caller's obligation. This is the difference between checking that an amount is an integer
and proving that you have enough money.

For a larger example, [the double-entry ledger](apps/ledger/) parses a journal, checks that
each transaction balances, and model-checks the lifecycle of a transaction.

```bash
scripts/ax build -o /tmp/ledger apps/ledger/main.ax
/tmp/ledger balance apps/ledger/examples/sample.journal
```

[A shell for SQLite files](apps/sqlite/) reads databases with no C library; the [package behind it](lib/sqlite/) can be used in other programs.

## Everyday code

Most programs need no proofs. Constants, structs, lists and dicts look the way you would expect:

```artex
use std::list::{sum}

let FREE_SHIPPING = 5000    // cents

struct Item { name: Str, cents: i64, count: i64 }

fn shipping(total: i64) -> i64 {
    if total >= FREE_SHIPPING { return 0 }
    490
}

fn main() -> i64 {
    let cart = [Item("tea", 450, 2), Item("kettle", 3900, 1), Item("cup", 700, 0)]
    let total = sum([it.cents * it.count for it in cart if it.count > 0])
    for Item(name, count, ..) in cart { print("${count} x ${name}") }
    let bill = {"goods": total, "shipping": shipping(total)}
    print("goods ${bill["goods"]}, shipping ${bill["shipping"]}")
    0
}
```

It prints:

```
2 x tea
1 x kettle
0 x cup
goods 4800, shipping 490
```

- **Constants cost nothing.** The compiler puts the value of `FREE_SHIPPING` at each use, also in patterns and
  `where` clauses.
- **A list built by a loop is that loop.** `[e for x in xs if c]` compiles like the loop with `push`, and
  `ax check` knows the type of its elements.
- **Failures have names.** A missing key, an index out of range or an integer overflow ends the program with a
  message and, where known, the line. It does not go on with a wrong value.

The [standard library](docs/reference/stdlib.md) has lists, dicts, sets, JSON, dates, matrices and property tests.

## Effects and resource use

An effect names an operation. A handler decides what happens when the program asks for it.
Here `estimate` asks for a price twice. You can change the pricing policy by supplying a
different handler.

```artex
effect Cost {
    ask() -> i64
}

handler Cpu for Cost {
    ask() => resume(7)
}

fn estimate() -> i64 performs ask {
    ask() + ask()
}

fn run() -> i64 performs {
    with Cpu { estimate() }  // 14
}
```

`performs ask` lets `ask` escape to the caller. The bare `performs` on `run` declares that
no operation escapes. The [effects tour](docs/tour/06_effects.ax) also shows recoverable
errors and handlers that resume a computation more than once.

[Usage grades](docs/tour/07_grades.ax) constrain how often a value can be used: `lin` means
exactly once, `aff` at most once, and `ghost` only in specifications. Counted grades such as
`gr[2]` express a specific budget.

## What does a proof cover?

| Command | What you learn |
| --- | --- |
| `scripts/ax check withdraw.ax` | Do names, declared types, effect rows and usage grades check? |
| `scripts/ax verify withdraw.ax` | Which source-level obligations were proved, refuted or left open? |
| `scripts/ax verify --profile` | Which language constructs does the verifier model? |
| `scripts/ax verify --receipt receipt.json withdraw.ax` | Which results have checked certificates, which depend on assumptions, and what remains unproved? |

The built-in solver produces certificates that a separate checker validates. Optional Z3
can settle additional questions; the receipt marks Z3-only results as assumptions.
Use `--strict` to fail verification on undecided and out-of-profile obligations as well
as refutations.

**Proofs concern the source program as the verifier models it.** Arithmetic proofs use
unbounded integers and describe normal returns. At runtime, `i64` currently holds a signed
63-bit value, and overflow traps. The code generator (and LLVM, where you use it) is trusted: Artex
doesn't prove that the executable preserves the source semantics.

See [what a green result means](docs/trust/), the [trusted components](docs/trust/trusted-base.md)
and [known limitations](docs/trust/threat-model.md#known-holes).

## Running and measuring Artex

Artex is **pre-1.0**. Syntax, diagnostics and performance can change.

- **Execution:** Explore code in `scripts/ax repl` or compile it to a native program.
  The dynamic tier prepares a program into native closures and runs those, with a tree-walking
  interpreter as its reference, a bytecode VM and an opt-in adaptive JIT (`AX_JIT=1`).
  Some handler patterns still require the interpreter. `scripts/ax check --native file.ax`
  explains what prevents native compilation.
- **Memory:** The dynamic tier collects garbage by default. Native builds retain allocations
  until exit by default. Choose `AX_MEMORY=collected` for collection or `AX_MEMORY=manual`
  for scoped arenas without a collector. [Moves and shared reads](docs/reference/grades.md)
  are checked for annotated parameters. Full Owned mode remains under development.
- **Two backends:** On x86-64 Linux and Apple Silicon the default is a [backend written in
  Artex](docs/reference/tooling.md#the-two-backends). It builds a small program in about 10 ms, without a C compiler or
  a linker. It doesn't optimize: use `--backend=llvm` when speed counts.
- **Performance:** Native code uses stack slots for control-flow updates and can read individual
  bytes without allocating strings. The [benchmark suite](bench/) compares typed and dynamic
  Artex across execution modes with C, Rust, Python and JavaScript
  ([results of 2026-12-27](bench/results/2026-12-27-12942a4.md)). See the
  [implementation notes](docs/adr/0169-native-code-does-not-allocate-for-control-flow.md).
- **Bootstrapping:** The build compiles the compiler with itself and compares the LLVM IR
  from two successive generations byte for byte. This checks reproducibility. See the
  [compiler architecture](ARCHITECTURE.md) and [CI workflow](.github/workflows/ci.yml).

## Related languages

| Project | Design focus |
| --- | --- |
| **Artex** | Progressively add types, effects, usage rules and source-level proofs to dynamic code. |
| [Rattle](https://github.com/anthropics/rattle) · Anthropic | Carry proofs from a Rust-like language's intermediate representation through a verified backend to executable bytes. |
| [Blood](https://blood-lang.org/) · Kit Langton and Anomaly | Build memory-safe systems software with value semantics, typed effects and refinement types, without a garbage collector. |

The [Rattle design comparison](docs/design/rattle-comparison-2026-12-19.md) looks more
closely at the two verification models and where their guarantees end.

## Explore and contribute

- [Eleven runnable tour chapters](docs/tour/) · [Language reference](docs/reference/) · [Common pitfalls](docs/reference/pitfalls.md)
- [CLI and tooling](docs/reference/tooling.md) · [Neovim setup](docs/editors/neovim.md) · [Standard library](lib/std/)
- [Writing proofs](docs/reference/verification.md) — loop invariants, lemmas, assertions and termination measures.
- [Vision](VISION.md) · [Glossary](CONTEXT.md) · [Design decisions](docs/adr/)
- [Contributing](CONTRIBUTING.md) — run `scripts/ax-test.sh` for the suite. Compiler changes
  must also pass the self-hosting check in `scripts/rebuild-native.sh`; `scripts/full-gate.sh` runs everything.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE))
- MIT license ([LICENSE-MIT](LICENSE-MIT))

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for
inclusion in the work by you, as defined in the Apache-2.0 license, shall be dual
licensed as above, without any additional terms or conditions.
