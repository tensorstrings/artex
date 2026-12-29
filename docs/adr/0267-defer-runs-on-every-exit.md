# ADR-0267: `defer` runs on every exit of its block

- Status: Accepted (2026-12-29)
- Tags: control flow, effects, resources
- Extends: ADR-0168 (checked cleanup of scratch buffers), ADR-0200 and ADR-0201 (leaving a function, a loop, a region), ADR-0208 (one-shot handlers)
- Tests: `defer_tests.ax`, `tests/prep/ok_defer*.ax`, `die_defer.ax`, `scripts/ax-split-fuzz.py`, `ax-replay-fuzz.py`, `ax-mix-fuzz.py`

## Context

A file or a socket must be closed whichever way the code leaves. `defer` existed for one shape only: `mem_alloc` of a literal size at the start of a
function. A library has to close after an error, a time-out and a cancelled task, and those are aborts and handlers that do not resume.

## Decision

1. `defer S` runs `S` when the rest of its block is left: at the end, by `return`, `break`, `continue`, by a Failure passing through, and by a handler
   that does not resume. The newest runs first. The block's value is computed before.
2. **A body that runs again.** Each run of the body is left once, so each run cleans up once. A run that a replaying handler stops at an operation is over
   there: its cleanup comes before the clause. A handler whose body runs once has the clause first and the cleanup after it, because the clause still
   decides whether the body goes on.
3. A `panic`, a failing `assert` and `exit` run nothing: the process is gone, as in Go's `os.Exit` and Zig's `@panic`.
4. `S` is a function made at the `defer`. So it sees the values from there, and it may not use a `var`.
5. `S` may not perform an operation that leaves it, and may not `return` or `break` out of it.
6. The checked form of ADR-0168 stays as it is: `let p = mem_alloc(16)  defer mem_free(p)` at the start of a function. With braces the general form is meant.

## How it is built

The parser writes `let $dfc = fn() => { S; 0 }  let $unwind = { rest }  let $defer = $dfc()  $unwind`. A jump that the parser lowers (`return`, `break`,
`continue`) calls `$dfc` itself, in order with the regions it closes. For aborts, frontiers and handlers that stop the block, native code keeps the
cleanups that wait in a function as a list while it emits it and writes them before each branch or return that leaves; there is no table and no unwinder at run time, and
a function without a `defer` has the same code as before. The interpreters run `$defer` when a signal passes `$unwind`. They used to run a replaying
clause before the body was left; now they do it after, as native code does.

## Alternatives

| Way | Why not |
|---|---|
| cleanup at the end of the function, as in Go | a loop would hold every file until the function ends |
| destructors, or a type that closes itself | needs ownership on every binding (ADR-0153 decided against it). A `lin` value already forces an explicit close |
| `with File(path) as f { .. }` | a second construct per resource, and it nests. A library can write it with `defer` |
| `S` sees the latest value of a `var` | the hoist would have to carry each variable to every exit. The refusal says how to fix the value |
| `S` may raise | then two Failures are under way, and one is lost. Handling it inside `S` says which |
| under a replaying handler only the last run cleans up | no run knows that it is the last one |
| refuse `defer` under a replaying handler | whether a function runs under one is not known where it is written |

## Cost

About 200 lines in the compiler. A block with a `defer` makes one closure per round, and a call in its last place is not a tail call.
