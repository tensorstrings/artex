# ADR-0295: The handler nearest to the call answers, and a task keeps to handlers that wait for it

- Status: Accepted (owner, 2026-12-30); built, with the gaps listed below
- Date: 2026-12-30
- Tags: effects, handlers, closures, tasks, native code, standard library
- Changes: ADR-0139 (decision 2, a kept lambda keeps the handlers of its creation), ADR-0265 (decision 2, the same), ADR-0294 (what a lambda performs)
- Beads: artex-1ppl, artex-gc55; open: artex-1ies, artex-14tl, artex-ns4b, artex-30d9
- Tests: `nearest_tests.ax`, `nearest_replay_tests.ax`, `task_tests.ax`, `tieragree_tests.ax`, `rows_tests.ax`, `scripts/ax-kept-fuzz.py`

## Context

There were two rules. A function that is passed used the handler nearest to the call. A lambda that is kept in a value used the handlers around the place where
it was made, also after their blocks had ended. So a reader had to know how a function came to a call to say what the call does. A kept lambda that raised after its `try`
had ended was caught by a `try` that had nothing to do with it, or the program ended with status 0 and no message (artex-gc55). Natively a kept function that performs was not possible at
all, and the whole program went to the interpreter.

A task is the one case where the place of making is what people mean: they write `spawn` inside `with Log` and expect that log.

## Decision

1. **The handler nearest to the call answers.** For a named function, a lambda, a function that is passed, and one that is kept in a variable, a field or a list.
2. **A handler whose block has ended never answers.** With no handler around the call, the program stops, names the operation, and its status is not 0.
3. **`spawn` ties its task to the handlers that answer around the `spawn`.** The author of a task writes nothing.
4. **A tied handler may answer only if its block waits for the task**, so if a `scope` or `group` stands inside the `with`. Otherwise the program stops and names the operation,
   the handler and the repair:

   ```
   error: a task performs `note`, and the block of `with Say` that answers it does not wait for the task
   help: open a `group` or `scope` inside `with Say`, or give the task its own `Say`
   ```

5. **`std::task` has `scope`, `group` and `spawn`** (ADR-0255 point 5).

## Tasks, more exactly

- A task runs inside its scope, so the handlers around the scope are the ones that answer. The tie only has to find the handlers that stood *between* the scope and `spawn`.
- A `try` between the two is not tied. A Failure of a task belongs to its scope: it leaves the scope, the tasks after it do not run, and the `try` around the scope gets it (ADR-0060).
- A handler around the scope that does not resume ends the scope in the same way. One that can run its block more than once is refused with a message, since the tasks
  would run again with it.
- An operation that nobody performs is no error: the check is at the operation, not at `spawn`.
- `spawn` is `task_put(task_tie(f))`. `task_tie` is a builtin that only `std::task` uses.

**There are no turns yet.** A task runs from its start to its end, after the function given to `scope`, in the order of `spawn`. Tasks that wait for each other or for a socket need a
stack each, and the collector and regions must know those stacks (ADR-0255, artex-30d9). `std::task` does not pretend: it has no operation that waits. The rules above do not change when it gets one.

## Who keeps the state of a handler alive (ADR-0293)

| Mode | A kept function or a task uses the handler | Who frees its state |
|---|---|---|
| Owned (`AX_DROPS`) | it borrows it. The handler belongs to its block, and points 2 and 4 make sure that the block is still open | the block. Today values of a handler in the table stay until the program ends, a safe leak (artex-14tl) |
| Collected | the same. The collector reads the table, so an open block holds its values | the collector, after the block |
| Manual | the same. The entry lies in the memory of the table, nothing is allocated for a handler | the entry goes with the block; what the program made, the program frees |

So no mode has to keep a handler for a function that may come later. With the old rule each would have needed an answer: a count, a longer life, or a pointer to freed memory.

## How it is built

- **Interpreters:** a call looks through the handlers around it. The captured handlers of ADR-0139 are gone.
- **Native:** each operation that a kept function performs has a number, and a table holds the handler in force for it. A `with` or `try` that handles such an operation enters itself and takes itself
  out. A kept function is compiled once and asks the table. Functions that are passed, and all others, are resolved at compile time as before.
- **It costs only who uses it.** The code of the table is not in the runtime but is compiled into a program that keeps a performing function; the part for tasks only into one that spawns.

| | before | after |
|---|---|---|
| a kept lambda called 2,000,000 times | 0.86 s, 7.1 MB program (interpreter) | 0.01 s, 98 KB |
| a loop through a handler, without kept functions | 97,920 bytes | the same size and time |
| `print("hello")` | 95,040 bytes | the same |
| 2,000,000 tasks started and run | - | 0.15 s, 102 KB program |
| the compiler | 4,645,312 bytes | 4,680,832 bytes |

## What is not native, or not checked

| Case | What happens |
|---|---|
| a kept function performs in the block of a handler that can run its block more than once | the program runs on the interpreter, with a note (artex-1ies) |
| the same with a named handler (`with c = H`) that has a clause which does not end in `resume(..)`, or that performs such an operation | the same |
| `AX_MEMORY=manual-debug` and a handler that works on after `resume` | the checked build stops, as before this decision (artex-ns4b) |
| a function that `main` keeps in a list or a field whose type states no row is called with no handler around, or one that has been `Dyn` | not seen by `ax check` (ADR-0296); the program stops at the operation and names it |
| a task and a handler that does not wait for it | seen when the program runs, not by `ax check`: the types do not say where a handler stands |

A lambda counts where it is called, and for a function that states a row also where it is kept (ADR-0296). The handlers around the place where it is made or kept do not take anything away, since they do not answer it.

## Alternatives

| Way | Why not |
|---|---|
| the handlers of the creation, for kept functions (ADR-0139) | two rules; needs a rule for ended blocks; needs an answer in each memory mode |
| the handlers of the creation, for all functions | `attempt(f)` of a library would do nothing inside a handler of the same effect |
| a task uses the handlers around its scope and says nothing | the log of `with Fields(..)` around `spawn` would be left out in silence |
| a handler lives on as long as a task needs it | the block has given its value already; memory without an owner |
| `scope` in every `with` that has a `spawn`, put there by the compiler | hides that the block waits |
