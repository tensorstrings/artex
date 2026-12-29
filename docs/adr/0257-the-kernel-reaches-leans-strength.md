# ADR-0257: Artex's proof kernel reaches Lean's strength, and Lean checks behind it

- Status: Accepted as a direction (owner, 2026-12-29); not built
- Date: 2026-12-29
- Tags: verification, trusted base, ADR-0039, ADR-0162, ADR-0164, ADR-0167
- Changes: ADR-0001 (hard proofs leave for an external Lean tier), ADR-0054 (the kernel's shape)
- Design: `docs/design/proof-and-models-in-artex-2026-12-29.md`, `docs/research/self-proof-2026-12-29.md`

## Context

Artex is to have what Lean and Quint have, inside the language. The study recommended a small kernel in the style of HOL Light, because it is easy to
get right. The owner ruled for more: right up to the edge of Lean's logic, with room to be stronger.

## Decision

1. **The logic is dependent type theory with declared inductive types and universes `Type 0, Type 1, ..` without a fixed last one.** That is the strength of
   Lean's logic. The kernel takes a statement and a proof, both plain data, and says yes or no. It does not search.
2. **Room to be stronger is made of named axioms.** A program may add one, by name. The kernel has no switch that makes it stronger in silence.
3. **Every theorem lists what it rests on:** its axioms, the solver answers it trusts and the parts that were only measured. `ax verify` prints the list.
4. **The kernel is written in stages, each complete and usable:** first functions, "for all", equality and induction over plain enums, which is what the proofs about
   our compiler need; then types that mention values; then the universes. The format of proofs has the place for universes from the first stage.
5. **A second checker is written in Lean.** It reads the same proofs and shares no code with ours. It runs in our own gate and never in a user's build. It is there
   to catch our mistakes and it is the target for parity.
6. **The decidable core of `ax check` stays** (ADR-0001's first half). Checking stays fast and predictable, and searching for proofs happens in `ax verify`.
7. **`Dyn` and functions that may not end stay out of statements.** Either one proves anything.

## What cannot be had

No consistent logic of this kind proves its own consistency, and Lean's is no exception. So Lean cannot prove that a kernel of its own full strength is sound without assuming
something more. What we can have: a proof in Lean that a kernel with N universes is sound, for each N we choose, and the assumption for the rest written down
as one line in the list of trusted things. This is the price of the owner's choice over the smaller kernel, whose soundness Lean should be able to prove outright.

## Alternatives

| Way | Why not |
|---|---|
| HOL style kernel, about ten rules | types may not mention values inside proofs; the owner wants Lean's reach. Stage 1 is close to it, so its early use is kept |
| a fixed, small number of universes | a wall that the first general library would hit |
| call Lean for hard proofs, as ADR-0001 says | an Artex program would need a second language and toolchain to be proved |

## Consequences

- Inductive types and universes are where checkers of this kind have had their mistakes. Hence the stages and the second checker.
- A kernel of this strength is several thousand lines elsewhere. It must not be loaded by an ordinary build.
