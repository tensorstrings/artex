# ADR-0259: Derivatives come through number types, and through the compiler

- Status: Accepted as a direction (owner, 2026-12-29); the compiler pass is not built
- Date: 2026-12-29
- Tags: derivatives, defects, interfaces, ADR-0074, ADR-0131, ADR-0245
- Beads: artex-783b (what `defect` still refuses)
- Design: `docs/design/differentiable-and-measured-2026-12-29.md`

## Decision

1. **Number types are one way.** A function written once against an interface runs with `f64` for the value, a pair for the derivative, an interval for a bound. It
   needs no new compiler code and works through loops, lists, closures and handlers.
2. **A compiler pass is the other.** Plain `f64` code that nobody wrote with derivatives in mind can be differentiated too. The two must agree, and each tests the other.
3. **At a jump or a kink the program is told.** Neither way may give a plausible number in silence.
4. **Four kinds of evidence, never turned into a better one:** proved, checked, measured, declared.
5. **`defect` counts exactly or refuses** (built, PR #50). A distance exists only for a type that declares one.
6. **We do not claim that every program has a derivative or a defect.**

## Alternatives

| Way | Why not alone |
|---|---|
| number types only | users must write `[T: Num]`, and existing code cannot be differentiated |
| the pass only | a large part of the compiler to trust, and nothing to compare it with |

## Consequences

- Generic `f64` code is about 18 times slower than plain code today (artex-vogk). That has to be fixed before the first way is worth recommending for speed.
