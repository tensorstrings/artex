# ADR-0216: Handlers that take values

- Status: Accepted
- Date: 2026-12-27
- Tags: effects, native, interpreter, ADR-0166, ADR-0193, ADR-0215
- Beads: artex-p4t

## Context

A handler clause cannot use the variables around the `with`. A handler that had to remember something needed
an extra argument on every operation, as `std::host` does. A handler should be able to take its values itself:

```
handler Keep(xs: List[i64]) for Log { log(x) => { push(xs, x)  resume(x) } }
with Keep(l) { .. }        with k = Keep(l) { .. }
```

## Decision

1. The parser turns the parameters into a function. `handler H(a: A, b: B)` adds `H$with(a, b)`, which returns
   its arguments as one value: the argument itself, or a tuple of them. `with H(x, y) { .. }` calls it and binds
   the result before the `with`. So order, count, types, defaults, named arguments, `where` and the casts of
   `Dyn` arguments are those of a function call, with no second set of rules.
2. Each clause gets one more parameter at the end, the value, and starts by binding the names from it. An
   operation parameter with the same name wins.
3. The interpreters keep the value in the handler's frame and pass it when a clause runs.
4. Native code has no frame for a handler whose clauses resume last. There the value is an extra argument of
   the clause, and of each function copied for that `with` that can reach it. Clauses that need the frame of
   the driver keep the value in the captures of that frame. A named handler's variable holds the value.
5. A clause that performs an operation goes to the next handler out, on every tier. Four kinds of program
   did something else, with or without parameters. They are fixed here:
   - a clause that performs another operation of its own handler reached itself in native code, depending on
     the order of the clauses;
   - a tail clause called through a name (`k.op()`) that performs its own operation reached itself;
   - two `with k = T { .. }` under different outer handlers shared one compiled clause, and both used the
     first outer handler;
   - a tail clause inside a handler that needs the driver, inside a tail handler of the same operation, reached
     the outer one of the two in native code. Such a program uses the interpreter now.
6. A function that calls itself inside a `with` whose clause performs outward would need a new copy for every
   level. The compiler did not finish on it. It stops after six levels now and uses the interpreter.

## Consequences

- A handler without parameters has no value, no extra argument and no extra code.
- A program that is native with a handler that takes nothing is native with one that takes values.
- A function that performs inside a `with` of its own body, for an outer handler, still falls back in some
  cases, with or without parameters.
- `std::host` keeps its `Host` argument. Changing it would break its callers.
- Parameters have no usage grade, and a handler has no type parameters. Both are refused at the header.

## Alternatives

- **Let clauses capture variables.** Then a handler could only be written where the variables are, or its
  meaning would depend on where it is installed.
- **Keep the values in a global stack.** It is simple, but every perform would load from memory, and a
  resumption that runs twice would have to save and restore the stack.
- **Copy the handler for each `with`.** It works only for constant arguments.
