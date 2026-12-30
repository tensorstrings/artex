# ADR-0255: Waiting is an effect, and its handler is the scheduler

- Status: Accepted as a direction (owner, 2026-12-29); not built, except that `std::task` has scopes whose tasks run one after the other (ADR-0295)
- Date: 2026-12-29
- Tags: concurrency, effects, runtime, standard library, ADR-0060
- Changes: ADR-0087 (which refused to switch the machine stack), ADR-0146 (which chose the bytecode VM for waiting code)
- Beads: artex-30d9
- Design: `docs/design/std-for-real-programs-2026-12-29.md` sections 3 and 4, `docs/design/native-capture-2026-12-19/design.md`

## Context

Servers and clients wait for many things at once. The owner was torn between a stack for each waiting task and `async`/`await`.
They differ in two ways that need not go together: what the *programmer writes*, and what the *compiler makes of it*.

## Decision

1. **Code that waits is ordinary code.** There is no `async` keyword and no `await`. A function that can wait has an operation in its effect row,
   so the reader and the checker see it, as they see any other effect. A function whose row is empty never waits.
2. **The handler of the operation is the scheduler.** A real one uses `epoll` or `kqueue`. A test installs another that needs no socket and picks the order from a seed.
3. **Each task has a stack of its own at first.** The handler switches stacks at the operation, and nowhere else.
4. **State machines are a later choice of the compiler**, not of the programmer: where it can see all places a task waits, it may keep the task in a small
   record instead of a stack. The meaning is the same, so no source changes. It is also the way for wasm, which has no stacks to switch.
5. **A task belongs to a scope**, and the scope ends when its tasks have ended (ADR-0060). A Failure in one cancels the others.

## Alternatives

| Way | Why not |
|---|---|
| `async` and `await` as in Rust, Python and JavaScript | splits all libraries into two kinds, and says by hand what the effect row says already |
| stacks that are never replaced | each task costs a few KB for good; no way on wasm |
| the bytecode VM (ADR-0146) | runs code about a thousand times slower than native (measured for ADR-0146), and is one more execution to keep equal |
| tasks interrupted at any point, as in Go | everything can then change between any two lines |

## Consequences

- The collector and the regions break on a second stack today; both were made to crash. They must know every waiting stack first.
- Each CPU needs about 20 lines of assembly from our own backend.
- A long computation holds up the other tasks of its thread. The scheduler reports one that runs too long.
