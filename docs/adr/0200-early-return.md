# ADR-0200: Early `return`

- Status: Accepted (owner approval 2026-12-25 of the design in ADR-0154, section 5)
- Date: 2026-12-25
- Tags: surface, control, ADR-0116, ADR-0120, ADR-0154
- Beads: artex-msvc.73

## Decision

1. `return v` leaves the nearest function or lambda with `v`. Its meaning is that of ADR-0154: one
   operation that never resumes, handled at the function's own boundary. It has no name a program can
   use. A bare `return` gives `0`.
2. The pass `ret.ax` removes it before the loop hoist, in the first of these ways that fits:
   1. **Structure.** After `if c { return a }`, the rest of the block becomes the `else`. The same for
      a `match` where at most one arm goes on, unless a pattern name would capture a name in the rest.
   2. **In a loop**, the value goes into a variable the loop carries, and the loop breaks.
   3. **Otherwise** the statement runs under a `try` for a private `$lx$` operation, the shape the loop
      hoist uses for `break`. Native code turns it into two stack slots and a branch.
3. It is refused by name in a handler clause, a loop header, a match guard and a function that uses
   `defer`. Out of `with Region { }` it follows ADR-0201.
4. In the block of a handler that resumes more than once, the first path that returns wins.

5. An `if` without `else` ends its statement, so a `-1` or `[a, b]` after `if c { return a }` is the
   next statement and not a subtraction or an index. Such an `if` has no value, so no valid program
   changes.

## Change from the signed sketch

ADR-0154 put one `try` around the whole body. Then `if n == 0 { return acc }  go(n - 1, acc + 1)` is no
longer a tail call, and deep recursion overflows the stack. Way 1 keeps it a tail call, keeps the types
of the values, and lets the verifier see each path. In way 3 only the statement is inside the `try`.

## Consequences

- A body without `return` is unchanged, so the compiler still reproduces itself.
- A loop with `return` costs what the same loop with `break` costs.
- In ways 2 and 3 the value passes through a `Dyn` slot. It is checked against the declared result
  type at the `return`, but a refinement on the result is not proved through it.
- `return` out of `with H { }` runs on the interpreter in the cases where `break` already does.
- A `return` in a loop sets `@loopbc:`, so nothing assumes the loop condition is false afterwards.

## Correction, 2026-12-25

The first version refused a plain guard in a function whose result is not a number:
`fn f(a: i64) -> Str { if a < 8 { return "low" }  "high" }`. The `0` that ends a block without a value
was kept as code after the `return`, and its type met the type of the result. That `0` is now dropped,
and real code after a `return` is checked in a branch of its own. In the same way, a jump out of a
statement that assigns took its slot's type from the way that goes on; the slot is `Dyn` now. The tests
had covered these forms only with integer results. The tier fuzzer found it once it generated `return`.
