# ADR-0214: Arithmetic on a `Dyn` operand gives a `Dyn`

- Status: Accepted
- Date: 2026-12-26
- Tags: types, gradual, ADR-0134, ADR-0159
- Beads: artex-56z5

## Context

The checker gave `d + e` the type `i64` when both operands were `Dyn`, and also for `Dyn` with `i64`. The
program computes with whatever the values hold, so the type was wrong for floats and strings.
`fn add(d: Dyn, e: Dyn) -> f64 { d + e }` was refused although it returns the right number. Variables
that leave a loop with `break`, or a `with` block, are `Dyn`. So a loop that keeps two float totals and may
stop early could not return their sum.

## Decision

`+ - * / %` with a `Dyn` operand beside a `Dyn` or an `i64` has type `Dyn`. The other rules stay: a float
beside a `Dyn` is a float, `+` with a string beside a `Dyn` is a string, and two `i64` give an `i64`.

## Consequences

- A result that meets a declared type is tested when the program runs (ADR-0159), with its position.
- Two mistakes move from check time to run time: `d + 1` returned as a `Str`, and `d + 1` used as a
  condition. Both still stop the program with a message at the same place.
- Generated code computes such an operation as before. Three integer loops over untyped values ran at the
  same speed, and the compiler has the same size.

## Alternatives

- **A "number" type for `Dyn` with `i64`,** to keep those two mistakes at check time. It would be a new
  type in every rule of the checker, for a case that already stops with a clear message.
- **Give variables that leave a block their own types.** Useful for speed and possible later, but it does
  not help `Dyn` parameters or values read from a container.
