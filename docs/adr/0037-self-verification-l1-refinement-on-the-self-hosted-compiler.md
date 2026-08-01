---
status: accepted
---

# Self-verification: an L1 refinement on the self-hosted compiler

The self-hosted Artex compiler carries a **discharged L1 SMT refinement about itself**: a
function in the emitter has a `where`-refinement that Z3 proves Valid. The compiler is no
longer only *written in* Artex — part of it is *verified in* Artex's own Core (artex-bj6.13).

## Context

Artex's identity is a gradient that includes an unverified↔proven axis (`CONTEXT.md`); the L1
rung is a `where`-predicate over decidable integer arithmetic discharged in-process by Z3
(`crate::verify`, ADR-0001). Until now that pillar was exercised only on toy examples
(`examples/refined.ax`) — never on the compiler itself. The "almost no self-hosted compiler
can do this" angle of the self-host epic was to turn the verifier on its own source.

The bytecode emitter (`selfhost/emit.ax`) is back-patch-free: it threads an absolute `base`
offset and computes every jump/instruction target as `base + <forward offset>` — there is no
back-patching because Artex lists have no index-set. So a real, load-bearing invariant is:
**a computed target never precedes the fragment's base** (codegen only ever moves forward).

## Decision

Introduce the emitter helper

```
fn jt(base: i64, off: i64 where 0 <= off) -> i64 where base <= result { base + off }
```

and route the jump-target arithmetic in `emit_if` / `emit_and` / `emit_or` through it
(`base + lc + lr + 4` → `jt(base, lc + lr + 4)`, etc.). `jt(x, y)` is exactly `x + y`, so the
emitted bytecode is unchanged and the bootstrap fixpoint stays **byte-identical**.

The obligation discharged: given `0 <= off`, the body `base + off` satisfies `base <= result`.
`crate::verify` substitutes the body for `result`, takes the param `where` as a hypothesis, and
Z3 returns Valid. Visible via `ax check selfhost/artex.ax` → `refine jt: verified`, and pinned
by `verify::tests::self_hosted_compiler_verifies_part_of_itself` (which also asserts nothing in
the unit is Refuted).

## Consequences

- **The compiler verifies part of itself.** A self-hosted function carries a machine-checked
  invariant, discharged by the same SMT rung user code uses — the verification pillar pointed
  at its own implementation.
- **Honest scope.** This is *one* L1 obligation in the decidable integer fragment. It does
  **not** yet verify caller-side preconditions (the L1 rung checks each function in isolation,
  so `jt`'s `0 <= off` is proved for `jt`'s body but not enforced at call sites — a later
  rung), and it is far from the **Defect** coherence calculus (real-sorted, a still-later rung). The
  self-hosted compiler still does no typechecking/grading of its input; those pillars live in
  the Rust host (see `ARCHITECTURE.md`).
- **Pattern for more.** Slot-allocation non-negativity, offset monotonicity, and exhaustiveness
  obligations are natural next targets as the fragment and the self-hosted front-end grow
  (artex-xnd).
