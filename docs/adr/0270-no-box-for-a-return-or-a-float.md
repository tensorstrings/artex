# ADR-0270: A `return` out of a loop and an f64 that passes through a function allocate nothing

- Status: Accepted (2026-12-29); built
- Date: 2026-12-29
- Tags: memory, native code, floats, loops, ADR-0116, ADR-0169, ADR-0258
- Beads: artex-xnpo, artex-xz1m

## Context

Two things allocated although nobody wrote anything that needs memory, and nothing ever freed them:

1. A loop with a `return` in it carried its answer as a list: `[]` while it runs, `[v]` after the `return`. That is 80 bytes for each call.
2. A float is a cell on the heap. A float read through a pointer or from a field, given to a function or returned by one, got a new cell each time.

Neither needs to know who owns a value, so they are done before the stages of ADR-0258 that do.

## Decision

1. **The answer of a loop travels as one word** (`evret.ax`): the address of a constant that only this has, or the value itself. The checkers, the verifier and the
   interpreter still read the list form. The rewrite happens for native code, right before IR is written.
2. **All or nothing, by group.** Functions that hand the word to each other must agree on its form. They are collected first. If one place in a group is not of a known shape,
   the whole group keeps the list. This happens for loops with a `Region` around the `return`.
3. **A parameter declared `f64` arrives as a double** when nothing in the function needs it as a value of the model. A result declared `f64` comes back as the 64 bits of
   the double in the integer register (`fdbl.ax`). So `ret i64` stays, and a call in tail position stays one.
4. **`@ax_f` stays as a door** with the old form, for closures and other modules. `@axd_f` is the function itself.
5. **A result keeps its box when a tail call would stop being one**: the function it calls must give back bits too.

## Consequences

| Program | Memory before | after | Time before | after |
|---|---|---|---|---|
| 5 million calls of a loop that returns early | 390 MB | 1.6 MB | | 0.02 s |
| floats through a pointer | 262 MB | 9.4 MB | 0.05 s | 0.01 s |
| floats from an extern struct | 315 MB | 1.9 MB | 0.35 s | 0.05 s |
| floats returned by a function | 629 MB | 2.0 MB | 0.19 s | 0.04 s |

- `%` on floats still goes through the runtime (`ax_fmod`), and so do floats in lists, dicts, closures and handlers.
- A float that is used twice as a value may now get two cells instead of one. The choice counts the uses and keeps the cell when it would lose.
- The compiler takes about half a percent longer on itself, for looking at each function.

## Alternatives

| Way | Why not |
|---|---|
| Free the list and the cells afterwards (ADR-0261) | works only where ownership is proved, and costs time that need not be spent |
| Return a `double` in a float register | a function whose type is `i64 (..)` everywhere would need a second form in both backends, and tail calls between the two forms are lost |
| Floats inside the word (NaN boxing) | changes every value of the language |
