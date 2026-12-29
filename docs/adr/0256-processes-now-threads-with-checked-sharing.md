# ADR-0256: Processes for several cores now, threads later, and the compiler refuses unsafe sharing

- Status: Accepted as a direction (owner, 2026-12-29); threads not built
- Date: 2026-12-29
- Tags: concurrency, memory, standard library, ADR-0143, ADR-0168, ADR-0255
- Beads: artex-30d9
- Design: `docs/design/std-for-real-programs-2026-12-29.md` section 4

## Context

A process is a running program with memory of its own; a thread is one of several lines of work inside a process, which share its memory. The operating
system spreads both over the cores, so both can use all of them. Python's threads do not run Python code side by side in the usual build. Those of C, C++ and
Rust do, and in C and C++ nothing stops two of them from changing the same value at once.

## Decision

1. **Processes now.** They work today, share nothing and fail alone.
2. **Threads later, each with a heap of its own.** What crosses is copied, or moved when the checker knows that nobody else holds it.
3. **Rust's rule holds:** the compiler refuses a program that shares a value between threads in a way that can race. It is not a warning.
4. **Until moves can be checked, a channel between threads copies.**

## Alternatives

| Way | Why not |
|---|---|
| threads on one heap, as in Go | races are found by luck or by a tool while the program runs |
| one lock for the whole program, as in Python | no gain from more cores |
| threads now | every allocation of the runtime would race today; ownership must follow values first (ADR-0168) |

## Consequences

- Threads wait for the runtime's globals to become per-thread and for ownership to follow values through fields and returns.
- Starting a process and getting a small answer costs about 150 microseconds, so small pieces of work are not worth a process.
