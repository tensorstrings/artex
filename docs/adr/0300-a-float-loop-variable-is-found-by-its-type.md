# ADR-0300: A float loop variable is found by its type, in every program

- Status: Proposed (2026-12-30); built
- Date: 2026-12-30
- Tags: performance, codegen, loops, floats, ADR-0299
- Beads: artex-qfx4; left open: artex-tpsw, artex-c15d, artex-fxeb, artex-y5j2
- Tests: `compiler/selfhost/tests/opin_tests.ax`, `scripts/ax-generic-fuzz.py` (every second program)

## Context

A loop is a function that calls itself with its variables. An `f64` variable travelled as a `double` only when the source of the loop showed a float
literal in the right place. `fibf(a: f64, b: f64, n: i64)` shows none, so each step made a cell for each new number: 20 million steps used 614 MB.
A `break` had the same effect, since its variables leave through a carrier that held words only. ADR-0299 repaired this for programs with a `structure`.

## Decision

The existing passes decide by type. There is no new pass, and the rules about literals are gone.

1. **One inference gives the kind of each loop variable** (`lpi_infer`, llvm.ax): int, float, or not known. It looks at all calls of the loop and repeats until
   nothing changes. Before, it knew only "int or not".
2. **A float variable is a `double` when the loop works it out anew.** One that a step only reads from a list or a field keeps its cell, which exists already.
3. **The carriers of `break`, `continue` and `return` have slots for doubles**, as have the assignments in branches.
4. **The plan for functions (`fdbl.ax`) covers the loops too**, so a loop and the functions it calls agree on what is a double.
5. **`opin.ax` carries a struct as its fields in each program**, when a loop makes a struct and gives a new value to a variable of which it takes a field.
   The question is asked first, because the types of all loops are needed after it, and they cost 0.4 s for the compiler itself.

Two errors came up and are corrected:

- **A name bound by a pattern or a handler hides an `f64` parameter of the same name.** `match o { Some(x) => x + 1.0 }` in a function with `x: f64` read the parameter.
  This was a wrong answer without a message.
- **A function with an `f64` parameter can give back a new cell, so its result does not leave a region** (AX0032). `push(keep, id(a))` inside `with Region` left a
  dangling cell. Such a program is refused now; it is one that ran before, by luck, in the default memory mode. No tracked program is affected.

## Consequences

CPU time and memory on a quiet machine, the least of five runs, our own backend / LLVM. The answers are the same.

| Program | Before | After |
|---|---|---|
| `fibf`, 20 million steps | 0.18 / 0.17 s, 614 MB | 0.02 / 0.02 s, 7 MB |
| numerical integration | 0.04 / 0.03 s, 7 MB | 0.03 / 0.02 s, 8 MB |
| mandelbrot, 600 x 400, with `break` | 1.02 / 0.98 s, 1835 MB | 0.06 / 0.02 s, 9 MB |
| nested loops, several floats | 0.24 / 0.21 s, 628 MB | 0.00 / 0.01 s, 8 MB |
| a struct of floats, with `sqrt` | 0.25 / 0.20 s, 880 MB | 0.09 / 0.08 s, 156 MB |
| Newton, with `abs` | 1.77 / 1.66 s, 3319 MB | 0.97 / 0.91 s, 2367 MB |

- `bench/floatloop` has literals and was fast already; it does not change.
- 25 of the 472 tracked programs that make IR get other code. Binaries change by -1.7 KB to +0.3 KB.
- The compiler grows by 11.6 KB (0.24 %). It emits itself in 4.65 s and 2153 MB, before 4.59 s and 2123 MB.

## What stays slow

- **`sqrt`, `abs`, `min`, `max`, `clamp`** make a cell for each call (artex-tpsw). This is what is left in the last two rows.
- **Each way out of a loop** makes a cell for a carried float, also when nobody reads it (artex-c15d): once for each call, not for each step.
- **A struct variable of a loop with a `break`, or assigned in a branch**, stays a struct (artex-fxeb).
- The rule about regions does not see a type parameter that is `f64` (artex-y5j2).

## Alternatives

- **More patterns of literals.** Each new form of loop would need one more.
- **Carry structs as fields in every loop that makes one.** Six of 100 random programs get other code, for structs that nobody uses, and the compiler gets 10 % slower.
