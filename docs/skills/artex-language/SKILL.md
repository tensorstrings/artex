---
name: artex-language
description: Write, fix or review Artex (.ax) programs — syntax, types and Dyn, collections, effects and handlers, modules, tests, diagnostics and performance. Use whenever a task asks for Artex source code or for changes to it.
---

# Writing Artex

Artex is a language with a type gradient: the same source runs untyped (`Dyn`) or typed, on a
tree-walking interpreter or as native code through LLVM. Its syntax looks like Rust, but many
details differ. Read this page fully before writing code; open the sibling files when the task
needs them.

Written against commit `e65c34a` (2026-12-19). Every rule here was checked by running a program.

## The things you will get wrong first

1. **The last expression is the result.** `return x` is only for leaving early
   (`if n < 0 { return -1 }`). It is refused in handler clauses.
2. **A block cannot end with `let`.** Add the result expression after it.
3. **Bindings.** `let x = e` never changes. A rebindable local is `var x := e`, updated with
   `x := e`. `x = 2`, `x += 1` and `var x = 1` are errors. A lambda may not capture a `var`
   (copy it to a `let` first).
4. **No semicolons.** One statement per line. `;` is `AX0001`.
5. **Struct literals use parentheses and names:** `Point(x: 1, y: 2)`. `Point { x: 1 }` is a
   parse error. A changed copy is `Point(x: 5, ..p)`. There is no field assignment
   (`p.x := 5`).
6. **Lambdas are `fn(x) => expr`** (or `fn(x) => { .. }`). Not `|x|`, not `x => ..`.
7. **`Bool` is not a number.** `if 1`, `true + 1`, `n && b` are type errors. Convert with
   `n != 0` and `bool_to_int(b)`.
8. **`i64` is 63-bit and checked.** Range -2^62 .. 2^62-1. Overflow, `/ 0`, `% 0`, a bad
   index or a missing key stop the program with a named error. `wrapping_add` etc. wrap.
9. **Strings are bytes.** `len("é")` is 2. `s[i]` is a one-byte `Str`; `ord(s[i])` its value.
   String literals use double quotes only; `${expr}` interpolates. No `'c'` characters.
10. **Lists and dicts are mutable and shared.** `push`, `set`, `insert` change them in place
    and every name for the same list sees it. Copy with `std::list::append(xs, [])` or
    `dict_copy(d)`. Dict keys must be `Str`.

11. **A line that starts with an operator continues the line before.** A block ending in a
    negative literal on its own line (`print(m)` then `-1`) computes `print(m) - 1`. Write
    `(-1)` or `0 - 1`. A line that starts with `[` or `(` is a new expression.

The full cheat sheet with examples is [`syntax.md`](syntax.md).

## A complete program

```artex
struct Item {
    name: Str,
    qty: i64,
}

fn total(items: List[Item]) -> i64 {
    var sum := 0
    for it in items {
        sum := sum + it.qty
    }
    sum
}

fn main() -> i64 {
    let items: List[Item] = [Item(name: "a", qty: 2), Item(name: "b", qty: 3)]
    print("total=${total(items)}")
    0
}
```

`main() -> i64` is the entry point; its result is the exit status. Run it with
`scripts/ax run file.ax` (prints `total=5`).

## How to work

1. Write typed code by default: annotate every function's parameters and result. Types are
   cheap, catch mistakes at `ax check`, and make native code faster. Use `Dyn` only where a
   value really has several shapes.
2. `scripts/ax check f.ax` after every edit. Fix the first error; its code and help line usually
   say what to do ([`errors.md`](errors.md) lists the codes with fixes).
3. Run on both tiers before you say it works (checklist at the end).

## Types in one paragraph

Scalars: `i64`, `f64`, `Bool`, `Str`. Collections: `List[T]`, `Dict[Str, V]`, tuples `(A, B)`,
`Option[T]` (`Some`/`None`) and `Result[T, E]` (`Ok`/`Err`) come from `std::option`.
Functions: `(i64) -> Bool`. Generics: `fn first[T](xs: List[T]) -> T`. User types: `struct` and
`enum` (variants used bare: `Circle(2)`, not `Shape::Circle(2)`). `Dyn` is any value; a `Dyn`
value is checked when it reaches a declared type, and only its outer shape is checked. A
misspelled type name is an error even inside `List[Strng]`.
Details and costs: [`types.md`](types.md).

## Control flow in one paragraph

`if c { a } else { b }` is an expression (no parentheses needed; `else` required when used as a
value). `match v { 0 => .., 1 | 2 => .., k if k < 10 => .., _ => .. }`; enum arms
`Circle(r) => ..`; a struct pattern goes by field name: `P(x: 0, y, ..) => ..`. A scalar `match` without a
matching arm dies at run time: end it with `_ =>`. Enum matches must be exhaustive.
`while c { }`, `for i in 0..n { }` (half-open; `0..=n` inclusive), `for x in xs { }`,
`for (a, b) in pairs { }`, `[e for x in xs if c]`, `break`, `continue`, `return v`. Loops are statements: results leave through `var`s.

## Effects and errors in one paragraph

Recoverable errors are effects. Declare `effect Fail { fail(msg: Str) -> Never }`, perform
`fail("bad")` inside a function that declares `performs fail`, and catch with
`try { body } handle Fail(m) => fallback`. Handlers that resume: `handler H for E { op(x) =>
resume(v) }`, installed with `with H { body }`. `panic(msg)` and `assert(c, msg)` stop the program
(exit 101) and cannot be caught. Full rules and what stays native: [`effects.md`](effects.md).

## Modules

A file is a module. `use std::list::{map, filter}` imports names; `use model::{Txn, parse}`
imports from `model.ax` relative to the unit root (the nearest directory with an `artex.pkg`
file, else the entry file's directory). Only `pub` items are visible to importers: mark functions, structs and effects you export
(`pub fn`, `pub struct`, `pub effect`), and import every name you use, including the effect name
you write in `handle E(..)` and the struct name you construct. Prefer selector imports: they put
the unit in the module dialect, where privacy is enforced.

## Tests

A test file has functions `fn test_name() -> i64` that return the number of failed checks (0 =
pass). `scripts/ax test f_tests.ax` checks the file, runs them and prints `PASS`/`FAIL` per test
(`--only=NAME` runs one, `--failed` the last failures). A failing `assert(a == b)` prints both sides
and its position, and ends that test only. Pattern:

```artex
fn check(name: Str, ok: Bool) -> i64 {
    if ok { 0 } else {
        print("  check failed: ${name}")
        1
    }
}

fn test_total() -> i64 {
    check("two items", total([Item(name: "a", qty: 2), Item(name: "b", qty: 3)]) == 5)
}
```

A test file imports what it tests (`use inventory::{Item, total}`); it has no `main`, so keep
`main` in its own file (`main.ax`) and the code under test in a library module. Tests run in
alphabetical order. Worked examples with tests: `docs/skills/examples/`.

## Standard library

Builtins need no import: `print len get get_or push set list dict insert has keys
dict_copy concat substr char_at ord chr int_to_str str_to_int to_str itof ftoi abs min max
read_file write_file argv getenv panic assert exit bool_to_int`. Modules: `std::list`
(`map filter fold sort sort_by reverse append range_list enumerate join contains ...`),
`std::str` (`split join trim lines parse_int starts_with replace ...`), `std::dict`,
`std::option` (`unwrap_or map is_some ...`), `std::io`, `std::sb` (string builder),
`std::mc` (model checking). Do not name your own functions or operations after builtins or runtime exports: `ax check`
refuses any function whose name matches a runtime symbol with `AX0031` (measured: `len`, `clamp`,
`render`; the list is longer than the builtins above), so rename when you see it.
Quick reference: [`stdlib.md`](stdlib.md).

## Performance

Typed native code runs within 1-2.3x of C on scalar and string loops. Allocation is the cost:
a native build frees nothing unless built with `AX_GC=1`. A handler of a multi-shot
operation (`gr[2]`, `gr[*]`) around a body with side effects sends the whole program to the interpreter (2-100x slower). Check with
`scripts/ax check --native f.ax`. Details: [`performance.md`](performance.md).

## Before you say it works

Run all of these and quote their results; do not claim a step you did not run.

1. `scripts/ax check f.ax` prints `ok`, for every file of a multi-file program (library, `main`,
   tests) and `scripts/ax check --native main.ax` if speed matters (for a test file, `ax test`
   prints a `note:` line when it falls back).
2. `scripts/ax fmt --check f.ax` exits 0 (or run `scripts/ax fmt f.ax` to format in place).
3. `scripts/ax run f.ax` (native) gives the expected output and exit status. It passes no
   program arguments: for a program that reads `argv`, `scripts/ax build f.ax` then `./f args`. If it printed a
   `note: not AOT-native` line, the program ran on the interpreter; say so.
4. The interpreter tier gives the same output:
   `AX_STD_DIR=lib/std compiler/target/native/axc interp-run f.ax` (from the repository root).
   It skips the type checker, so step 1 must pass first.
5. `scripts/ax test f_tests.ax` for test files; for the interpreter tier,
   `AX_STD_DIR=lib/std compiler/target/native/axc interp-test f_tests.ax`.
6. If the code has contracts, `scripts/ax verify f.ax` (see the `artex-proofs` skill).

Run every command under a memory cap and a timeout (see the `artex-toolchain` skill):
`bash -c 'ulimit -v 6000000; timeout 120 scripts/ax run f.ax'`.
`ax run` and `ax build` write `f`, `f.ll` and `f.rt.ll` next to the source: work on a copy outside
the repository.
