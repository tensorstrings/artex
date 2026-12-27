# ADR-0221: What is known about a container is not tested again

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, native, ADR-0154, ADR-0156, ADR-0159
- Beads: artex-hsa6.3

## Context

`xs[i]` on a `List[i64]` parameter tested on every read that `xs` is a heap value, that its kind is List, that `i`
is an integer, that it is not negative and that it is below the length. The first two were settled when the
argument was checked at the call (ADR-0159). `ord(s[i])` and `len(x)` repeated the same tests, once per byte in a
scan.

A loop with `break`, `continue` or an early `return` also lost the proof that its counter is an integer
(ADR-0156), so each compare and each step in it kept a slow path.

## Decision

1. The cast pass knows the kind of most containers. It passes that on to native code in the span of the call:
   plus 2^40 for `get(l, i)`, `l[i]` and `len(x)`, plus 2^41 for `s[i]` on a Str. The name of the call stays, so
   every pass that looks for `get` still finds it. `ae_span` gives the plain position.
2. Such a read calls `@ax_rt_at` or `@ax_rt_byte`, which are inlined. The index has its tag bit in the lowest
   place. Rotated to the top, one unsigned compare with the length refuses an index that is negative, too big or
   not an integer. The slow path is the old one, with its message and position.
3. `len` of a known Str, List or Dict is one load.
4. The operation by which a loop body leaves gives no value, and its handler gives back what was thrown. So the
   state of such a loop is an integer when it is one on every way out, and the proof goes through.
5. The interpreters are unchanged. They run the same casts, and the pass marks only a native build.

## Consequences

- See the pull request for the measurements.
- A value of unknown type keeps every test.
- A bug in the cast pass that gives a value the wrong kind would now read memory wrongly in one more place.
  Field reads and arithmetic already depend on it in the same way.

## Alternatives

- **Test the kind once before the loop.** It needs a copy of each loop, and helps only loops.
- **Mark the load of the kind as invariant for LLVM.** Measured: it did not move the test out of the loop.
- **A new name for the read.** About thirty places look for `get` by name.
