# ADR-0215: Functions that perform, passed as arguments, compile natively

- Status: Accepted
- Date: 2026-12-27
- Tags: effects, native, ADR-0139, ADR-0166
- Beads: artex-fjuf, artex-hhyk

## Context

`try { map(xs, fn(x) => safe_div(k, x)) } handle Fail(c) => ..` gave the right answer, but on the interpreter:
one such call moved the whole program there. The same held for a performing function passed by name. A plain
call or a loop under the same `try` was native.

ADR-0139 already copies a function for each function passed to it and turns the call through the parameter
into a direct call, and a lambda becomes a top-level function with its captures as parameters. A direct call
that performs is something every handler shape can lower. The pass left out functions with a declared effect
row, because the checker runs the pass too and a copy has no row to account for. `map` has a row.

## Decision

1. The native path runs the pass on functions with a row as well. It works on a program that has been checked,
   and marks its table with `@spznat`. The checker and the interpreter keep the old rule.
2. There, a lifted lambda may also be passed on. The copy passes a small lambda over its capture parameters,
   and the next call uses the lifted function itself. `map` needs this: its loop is a helper that takes `f`.
3. Loop helpers are copied like other functions, with their marks for `break` and loop invariants.
4. A function is not copied when it binds its function parameter again, or has a local or a parameter with
   the name of the function passed in. Pattern variables count as locals everywhere in the pass. Before,
   such programs called the wrong function without a message, on every tier (artex-hhyk).
5. Every lifted lambda has its own number. Its name used to come from its place in the source, and two copies
   of one function share that place: `fn w(f, x) { ap(fn(y) => f(y) + 1, x) }` called with two functions used
   the first one both times, and so did `sort_by` with two orders. A lambda whose copy is still being made is
   not lifted again, so a function that wraps its own argument and calls itself ends the pass.
6. The capture parameters of a lifted lambda have the kind of the variable that was captured, as they did in a
   closure, so an address from `mem_alloc` or `dlsym` can still be captured.

## Consequences

- `map`, `filter`, `fold` and a program's own higher-order functions are native under `try` and under all
  handlers. A test with 200,000 elements took 4.0 MB of binary with the interpreter inside, and takes 68 KB.
- There is one copy of the callee per function passed. Small programs that use lambdas became about 4 KB
  smaller, because no closure is left; a large function called with many different lambdas will grow.
- A function that performs and is stored first and called later still makes the program fall back. So does one
  passed to a function that wraps its own argument and calls itself, since that must store it.

## Alternatives

- **Pass the abort cell to closures.** It would also cover stored functions, but every call of a closure
  would need a test after it, and the other handler shapes would each need their own version.
- **Give copies a row.** Then the checker could use them too. It has no need: it accepts these programs.
