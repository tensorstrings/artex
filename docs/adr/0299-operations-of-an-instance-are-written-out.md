# ADR-0299: The operations of an instance are written out at a known type

- Status: Proposed (2026-12-30); built
- Date: 2026-12-30
- Tags: generics, structures, performance, codegen, ADR-0250
- Beads: artex-vogk; left open: artex-elia (structs through a call that stays), artex-qfx4 (programs without a structure)
- Tests: `compiler/selfhost/tests/opin_tests.ax`, `scripts/ax-generic-fuzz.py`

## Context

`fn k[T: Num](x: T, ..) -> T` gets a copy for each type it is used at. In the copy for `f64`, `x * y` was still a call of the function `mul` of the
instance. No later pass could see that this is a product of two floats, so each result went into a box, each literal `T.of(0.5)` was read from its
text again, and the variables of a loop stayed boxed. A loop of 5 million steps took 0.9 s and 783 MB, against 0.05 s and 2 MB for the same loop by hand.

## Decision

A new pass, `opin.ax`, runs right after the copies are made and before all other passes. It works on the syntax tree. The backends get no new path.

1. **The body of a small operation takes the place of its call.** The arguments are worked out once each, in the same order. Names of the body are made new.
2. **What the instance says holds, also for `f64`.** The pass knows nothing about `add` or `mul`; an instance that defines `add` as something else gets that.
3. **A struct that only gives away its fields is not made.** `Du(a, b).v` is `a`. A field of a parameter that is surely read more than once is read once.
4. **A struct that a loop carries is carried as its fields**, when that makes fewer structs in each pass.
5. **A loop variable whose type is `f64` is a float in a register**, also where no float literal shows it.
6. **There are limits**, in nodes of the syntax tree: no function grows by more than 3,000, and the program by no more than 7,000. Above them a call stays a call.

A program without a `structure` does not run the pass, and its code is the same byte for byte.

## Consequences

Time and memory, our own backend / LLVM. The machine was busy, so small differences mean nothing.

| Program | Before | After | By hand |
|---|---|---|---|
| loop with `f64`, 5 million steps | 0.9 / 0.9 s, 783 MB | 0.05 / 0.03 s, 2 MB | 0.05 / 0.03 s, 2 MB |
| polynomial in a function, 5 million | 1.14 / 0.89 s, 861 MB | 0.06 / 0.03 s, 2 MB | 0.08 / 0.05 s, 82 MB |
| matrix product, `f64`, 160 x 160 | 0.06 / 0.05 s, 197 MB | 0.02 / 0.02 s, 4 MB | 0.04 / 0.03 s, 68 MB |
| dual numbers `Du[f64]`, 3 million | 1.81 / 1.26 s, 2.2 GB | 0.03 / 0.02 s, 2 MB | 0.03 / 0.02 s, 2 MB |
| dual numbers with error bounds `Du[Er]`, 1 million | 1.42 / 1.13 s, 2.7 GB | 0.24 / 0.09 s, 2 MB | not measured |
| four levels, `Du[Du[Du[Er]]]` | 0.71 / 0.53 s, 1.2 GB | 0.45 / 0.32 s, 0.7 GB | not measured |

- Programs that use instances over nested structs get larger: `Du[Er]` 101 to 117 KB, the four levels 110 to 221 KB (the largest seen).

## What stays a call

- An operation that calls itself, or has a loop, a lambda, a `match` or a handler, and one above the limits.
- `AX_MEMORY=manual-debug` runs without the pass, since it reports on each struct.

What is left to win, in order of size:

- **Structs passed to and returned from a call that stays.** The fix is a second form of such a function that takes the fields as parameters and gives them
  back in registers, as is done for one `f64` now (`fdbl.ax`). It is a change of the calling convention, so it is a step of its own.
- **Programs without a `structure`.** Rules 4 and 5 would help them too: `fibf` by hand takes 1.5 s where the generic one takes 0.15 s. It would change the
  code of every such program, so it was left out here.

## Alternatives

- **A special path in the backend for the operations of `f64`.** It would have to check that the instance is the usual one, and does nothing for structs.
- **Write everything out, without limits.** Each level of nesting multiplies the body by about four.
- **Leave it to LLVM.** LLVM did not remove the boxes, and our own backend is the default.

A function that reaches out of the program (a file, a shell command, native code), by itself or through what it calls, stays a
call: that work takes longer than a call, and `ax restricted` names the functions on the way to it.
