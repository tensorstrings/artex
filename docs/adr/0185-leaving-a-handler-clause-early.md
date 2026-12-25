# ADR-0185: Leaving a Handler Clause Early

- Status: **proposed** (implemented; the owner has not confirmed it)
- Date: 2026-12-24
- Refines: ADR-0082 (nested regions), ADR-0135 V3 (the abort cell), ADR-0116 (loops are self tail
  calls), ADR-0159 (the Cast)
- Issues: artex-z0o, artex-xa5, artex-xni

## Context

`resume(v)` runs the rest of the `with` body. That body can leave through the clause that resumed it:

- it aborts to a `try` outside the `with`, or
- it reaches an undecided operation of an outer replaying handler, whose clause must run next.

The interpreter unwinds the clause in both cases. The native tier returned a placeholder to the
clause and the clause ran on: `try { with Twice { fail(amb() * 10) } } handle Fail(e) => e + 1`, where
`Twice` is `resume(1) + resume(2)`, gave 21 instead of 11, and a clause that used the result as a
list died.

Two more faults were in the same place. Each native `try` had its own abort cell and took any abort
stored in it, so in `try { try { fail(1) } .. handle Oops } handle Fail` with `fail` in a helper the
`Oops` arm ran. And with three nested `with` blocks the third read an outer cursor as a frame and crashed.

## Decision

1. **After every native `resume`, the clause asks whether the body left.** If the abort cell is set,
   or an outer frame has a pending operation, the clause returns at once. The cell and the outer
   frames are captured by the `with`, and the clause now loads them, so a clause can also abort and
   perform outer operations itself without falling back to the interpreter. A `resume` inside a
   closure or a helper cannot stop the clause, so it is not native; the program falls back.
2. **A `try` in the clause does not catch what the resumed body aborts.** In
   `amb() => try { resume(1) } handle Fail(e) => 0`, a `fail` in the body goes to the `try` around the
   `with`. A body sees the handlers around its `with`, not those around the `resume`. This is what the
   interpreter already did; it is written down here because the other reading is also common.
3. **One abort cell per nest of trys, holding which effect was aborted.** A `try` inside another uses
   the outer cell. When an abort arrives it compares the effect: its own is taken and the cell is
   cleared; any other is passed outward.
4. **An operation with no enclosing `try` in the native frame never uses the cell.** It takes the
   existing fallback, and the interpreter reports it as unhandled or finds the handler.

Two related rules, decided in the same change:

5. **Every stack slot is emitted in the entry block of its function**, not only in bodies with a Cast.
   LLVM turns a self tail call into a loop only when no `alloca` sits after a branch. A narrower rule
   would have to predict which slots LLVM promotes first. Of 300 generated Cast-free loop functions,
   71 kept a recursive self tail call before and none do now; 21 of those overflowed an 8 MB stack
   within 30 million iterations. The compiler, the runtime and the bench programs have no self tail
   call left, their sizes change by less than 0.1%, and no bench time moved beyond noise.
6. **`print(x)` and `eprint(x)` return `x`**, as docs/program-io.md says and the native tier did. The
   interpreter returned the printed text. The checker gives the call the type of `x`, except where the
   call ends a branch of an `if`, `match` or `try`: there it stays `Dyn`, because
   `if bad { print(msg) } else { 0 }` is a common statement.

## Consequences

- A `-> i64` function whose last expression is `print(s)` with a Str is now a check error. It used to
  pass the check and die at the return. Three demos were written that way and are fixed; no other
  tracked file changes verdict.
- A helper that can abort to two effects, called where only one of them has a `try`, sends the program
  to the interpreter. It compiled before, but an abort of the other effect ran the wrong arm.
- Not covered: an operation of an outer handler performed before the resume point still runs again on
  each replay, on both tiers (artex-8lw).
- Not covered: a helper called inside two nested replaying handlers gets only the inner frame. If it
  performs an operation of the outer handler the native answer is wrong. That fault is older than this
  change and separate from it.
