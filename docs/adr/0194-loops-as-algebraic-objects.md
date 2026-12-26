# ADR-0194: Loops and recursions as algebraic objects

- Status: proposed
- Date: 2026-12-25
- Scope: `compiler/selfhost/algebra.ax`, its calls in `parse.ax`, the `ax algebra` report, inferred
  invariants in `ax verify`, one certificate item in `cert.ax`

## Context

ADR-0046 set the rule for clever compilation: an untrusted search, a small check, and no rewrite
without a proof. LLVM already turns some native loops into formulas. It does nothing for the
interpreter or for overlapping recursion, and our checked arithmetic (ADR-0154) hides most loops
from it, because every `+` may trap. The solver (ADR-0162) proves polynomial facts, but a programmer
had to write the loop invariant that says what a loop computes. Both problems need the same object:
the closed form of a loop.

## Decision

A pass over the function table runs last in `elaborate` and `elaborate_run`, so native code, the JIT
and the interpreter all run its output. Type and grade checks use other tables, so diagnostics do
not change.

1. **SUM.** A loop or self-recursion that steps a cursor by a constant and adds polynomials of the
   cursor, of already solved states and of unchanged names has a polynomial closed form P.
   `az_solve` finds it. `az_check` accepts it only if P(0) is the start state and P(t+1) equals one
   step from P(t), as polynomial identities.
2. **WINDOW.** A pure recursion that calls itself at constant offsets, `f(n-1) + f(n-2)`, visits only
   the points below n. It is evaluated upwards with the last few values: linear time, constant space.
3. **POWER.** A loop whose states are updated linearly modulo m, with 0 < m <= 2^30 and non-negative
   states, is one matrix. From 64 steps on, N steps are its N-th power, about log2 N squarings. A
   WINDOW helper is such a loop too, so `fib(n) mod p` at n = 10^18 is immediate.
   `compiler/proofs/matrix_power.lean` proves the jump and lists what must be checked: every variable is
   reduced by the step, or is the cursor and moves by exactly k, or is passed on as it is. The last two are read
   off the code, not off polynomials with `%` erased: those of `s % m + 0` and `s` are equal (artex-51ev).
4. **The loop itself is untouched.** The call that enters a loop first jumps ahead by as many steps
   as are proved safe, then runs the loop from there. If nothing is safe, it starts at step 0.
5. **The same deaths by overflow.** Integers trap outside [-2^62, 2^62-1]. Each formula has size
   limits, computed from sums of absolute coefficients, inside which neither the formula nor any
   value of the original iterations leaves the range. The limits are tested at run time. Outside
   them the original code runs and dies with its own message and position.
6. **Invariants for free.** `ax verify` writes the closed form as the invariant of a loop that has
   none, with the cursor's bounds, and proves it like a written one. The report marks it
   `(inferred)`. One that does not prove is dropped. Nothing about it is trusted.
7. **Equations in products.** A loop's exit leaves `i == n` and a polynomial in `i`; the claim is a
   polynomial in `n`. The solver now multiplies hypothesis equations by the factors it needs, and the
   checker has one new item for it (`"zero"`, ADR-0164). Monomials with the same factors are one atom.

8. **Laws.** A loop without a closed form can still have polynomial equations it never breaks. The
   compiler runs the loop modulo a prime from random starts and takes the null space of the table of
   monomial values: every law of that degree is in it. It keeps those that are zero on entry and whose
   image under each path of the body is a combination of the kept ones, in exact integers. By
   induction these hold after every step. A value the algebra cannot read, such as `g / h`, is an
   unknown, new in each step. From an unannotated Fibonacci loop this finds Cassini's identity
   `b*b - a*b - a*a == (-1)^N`; from extended Euclid, `a*x + b*y == g` and four more. `ax verify`
   uses the laws without `(-1)^N` as inferred invariants, proved again by its own solver.

`ax algebra f.ax` lists what was found, with the size limits. `AX_ALGEBRA=0` turns the pass off;
invariant inference then stops too. The compiler's own runtime units are skipped.

## What changes for a program

A program that used to run out of stack or memory in a deep recursion may now finish. That is the only
intended difference in outcome.

## Evidence

- `tests/algebra_tests.ax`: each rewrite against a value computed another way.
- `tests/algebralaws_tests.ax`: what is found and proved, with false neighbours that must not be. It
  runs natively only; the interpreter is too slow for it (`difftier_quarantine.txt`).
- `scripts/ax-algebra-fuzz.py [seed] [programs] [jobs]`: random programs run with the pass on and
  off, natively and interpreted. Output, exit code and the position of a death must agree.
- `tests/oracle/equations.ax`: the solver's new step against z3.
- Measured 2026-12-25: 620 generated programs, 3321 rewrites, 64 overflow deaths, no difference.
  A program with loops of 10^6 and 10^9 steps, build included, 2.18 s to 0.40 s; one with `fib(40)`,
  0.81 s to 0.35 s.

## Fixed on the way

The JIT cache was keyed by a hash of the source alone, so an object built by an older compiler, or
with this pass off, could be loaded by a newer one. It is now keyed by the emitted code. An object
also gets its final name only when complete.

## Limits

- Loops with an effect, a call, a branch, or more than one self-call in the body are left alone.
- An exponential without a modulus (`s := s * 3`) is left alone: it leaves the range in under 40 steps.
- A step that is not linear modulo m (`s * s + 1`) has no matrix.
- Invariants are inferred from closed forms and laws, not for POWER or WINDOW, and need loop states
  that are proved integers. A law that holds only because of a path condition is missed.
- Laws are searched up to degree 4 and 66 monomials, at most 4 paths, lowest degree with a result
  first. The search sees no further law of a higher degree.
- A statement that assigns several variables in its branches reaches `ax verify` as one equation per
  variable and branch (`verify.ax` `ph_*`), at most 8 branches. Past that the values are unknown.
- The rewrite is checked by the compiler, not certified outside it. `az_check` and the size limits
  are trusted code.

## Alternatives

- *Cloning the loop into a fast and a slow version* broke the native protocol for loops that return
  several states. Jumping ahead at the entry leaves the loop as it was.
- *Leaving it to LLVM.* It cannot see through trapping arithmetic, never runs for the interpreter, and
  gives the verifier nothing.
