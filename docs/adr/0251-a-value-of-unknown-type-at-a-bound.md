# ADR-0251: A value of unknown type at a bound chooses the instance when the program runs

- Status: Accepted
- Date: 2026-12-28
- Tags: types, generics, instances, gradual typing, diagnostics, ADR-0159, ADR-0166, ADR-0245, ADR-0246
- Beads: artex-0gic, artex-ip4y
- Amends: ADR-0245, ruling 2

## Context

ADR-0245 refused `sort(xs)` when `xs` is a `Dyn`: no instance of `Ord` can be chosen at compile time. The ruling of 2026-12-28 was to
refuse it for now, but to let such a program run later, with a warning, advice on how to state the type, and an option that makes it an error. The
expectation was that it would run on the interpreter.

ADR-0245 gave one reason against choosing by the value: a list has no element type at run time, and an empty one could not choose. That is a
problem for choosing once, at the call. It is none for choosing at each operation: an empty list has no element to call one on.

Every value already carries its kind, on every tier. The checks at the `Dyn` boundary (ADR-0159) test for an integer, a float, a text, a Bool, a list or
a dict, and since ADR-0246 for a struct or enum by comparing one number.

## Decision

**A type that is not known counts as `Dyn`, and there is a copy for `Dyn`.** In it an operation tests what its value is and calls the instance for
that. The result is compiled natively by both backends, and both interpreter engines give the same answers. The interpreter is not needed.

`x.lt(y)` in the copy for `Dyn` becomes, in the compiler's tree:

```
let a = x
let b = y
if a is an i64 { Ord[i64].lt(a, b) } else if a is a Str { Ord[Str].lt(a, b) } else if .. else { stop: no instance }
```

- Tests come in the order integer, float, text, Bool, list, dict, then structs and enums as they stand in the program.
- A generic instance is called in its own copy for `Dyn`: `Ord[List[T]]` compares elements that are looked at one by one. So a list of
  mixed values can be shown, if each has a `Show`.
- One new node was needed: `@is:<kind>(e)`, the test of `@cast:<kind>` as a Bool.
- The chain stands at each operation, not in a shared function. Messages then have the place of the operation, and the effects of all instances count as
  effects of the function that holds it.

**The check gives one warning for each call**, code AX0016, with the place and the help that the error had. It does not change the exit
status. `ax check --json` prints it with `"severity":"warning"`, and `ax lsp` shows it. What the called function calls in turn gives no
warnings of its own.

**`--native-only` and `AX_NATIVE_ONLY=1` make it the error of ADR-0245 again.** `ax check` takes the option now too. The name fits only in part, since the program would
run natively. A second option for "nothing is left to the run" was not worth its place.

### The cases

- **An empty list** needs no instance.
- **A value without an instance** ends the program at the operation: ``error: `sh` needs an instance of `Sh` for its value, as in
  `instance Sh[..] { .. }`, and there is none for a `Q` value``.
- **Values of different types** in one operation: the first one that is a `T` chooses. The others are checked as arguments of that instance:
  ``argument 2 of `Ord[i64].lt` expects `i64`, but the Dyn value is a Str``.
- **One value of known type is enough.** In `contains(d, 7)` the `7` says that `T` is `i64`. There is no warning, and an element of `d` that is
  no integer is stopped at the boundary, as before.
- **An operation without a value of the type**, `T.zero()`, stays refused, also when a function deeper down calls it. The error stands at the program's call.
- **Several bounds and superclasses**: each operation looks for the instance of its own structure. A value that has `Eq` but not `Ord` fails only when an operation of
  `Ord` is reached.
- **`f32`** is an `f64` once the program runs. The instance for `f64` is taken, or the one for `f32` if it is the only one.
- **Narrow integers and other names of a type** have no instances of their own (ADR-0245), so nothing has to be told apart.
- **`Array`** has no test: it is passed without a box. An array inside a `Dyn` has no instance.
- **A type parameter that stands in no parameter's type** stays refused: no value can tell it.
- **A structure without any instance** stays refused.
- **A type that is known and has no instance** stays refused.
- **`x.op()` on a `Dyn`** outside a function with bounds stays refused. It could also mean an effect operation. The way out is a function with a bound.
- **`==` between lists of unknown elements** outside a function with bounds compares structurally, as before, and gives no warning.

## Measurements

Best of 5, own backend / LLVM, `std::generic::sort`:

| | type known | type unknown | `std::list::sort` |
|---|---|---|---|
| 1,000,000 integers | 111 / 96 ms | 111 / 92 ms | 170 / 124 ms |
| 300,000 texts | 94 / 84 ms | 101 / 82 ms | 108 / 90 ms |

The compiler grows by 20 KB (0.5 %), and checking its own source takes 0.5 % longer. All 539 programs of the repository that do not use this (examples, demos,
library, and the tests with interfaces) compile to the same text as before.

## Alternatives

- **Run the program on the interpreter.** It would need the same choice there, and would be slower for the whole program.
- **A table of functions passed along with the value** (as Rust's `dyn`). Values would need a second form. It is the way to interface values, which are a
  feature of their own.
- **One shared function for each operation.** Smaller when a program has many instances and many operations on unknown types, but its messages
  could not say where. Worth another look if such programs appear.

## Consequences

- A program can pass the check and still stop for a missing instance. The warning is the notice of that.
- The size of a copy for `Dyn` grows with the number of instances of the structures it uses.
- An instance that performs an effect counts at every operation on an unknown type, even if no such value ever arrives.
