# ADR-0250: The seed is refreshed when it has to be

- Status: Accepted
- Date: 2026-12-28
- Tags: bootstrap, build, ADR-0033, ADR-0064, ADR-0068, ADR-0098
- Beads: artex-497u

## Context

The seed is the compiler's own LLVM IR, 5.4 MB compressed. The rule was to refresh it after every change of the compiler, and
CI refused a seed that was not the newest. On 2026-12-28 `main` had 260 versions of it, about 790 MB of history, and any two
branches that touched the compiler conflicted in it.

The build never needed that. It compiles the source with the seed (gen1), and the source again with the result (gen2). Today's
source was built from four old seeds:

| Seed of | Refreshes ago | Result |
|---|---|---|
| 2026-12-28 | 4 | the same compiler, byte for byte |
| 2026-12-27 | 15 | the same compiler, byte for byte |
| 2026-12-27 | 30 | stops: the build needs a command (`own-seed`) that this seed does not have |
| 2026-12-26 | 60 | stops, for the same reason |

## Decision

1. The seed stays as it is until it cannot build the source any more.
2. Then it is refreshed at a commit that it can still build and that already knows the new thing. The source uses the new thing
   after that. `compiler/seed/README.md` has the steps.
3. A changed seed must be what the source of its commit compiles itself to. `scripts/seed-check.sh` checks it in CI and in the
   full gate. An unchanged one needs no check beyond building.
4. The full gate no longer writes to the tree.
5. When the seed cannot compile the source, the build shows the error and says what to do.

## Consequences

Most pull requests hold no binary file. The full gate is one rebuild shorter.

The first build from a seed takes as long as before. There is no extra round.

A new seed is still a file that nobody reads. Point 3 ties it to its source, given that the seed before it was honest. That
chain is as long as before, with fewer links.

The history that is there stays. Rewriting it would break every clone.

## Later

Ready-made downloads of the toolchain (artex-o7ll), and a first build without LLVM (artex-r6zx).
