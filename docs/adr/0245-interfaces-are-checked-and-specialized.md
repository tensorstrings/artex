# ADR-0245: Interfaces are checked, and resolved by a copy for each type

- Status: Accepted
- Date: 2026-12-27
- Tags: types, generics, instances, methods, ADR-0072, ADR-0130, ADR-0134, ADR-0136, ADR-0139, ADR-0151
- Beads: artex-ip4y, artex-ma74.12, artex-ma74.1, artex-bru6, artex-0znw

## Context

An interface is a `structure`, an implementation is an `instance`, and `[T: S]` is a bound. `ax check` accepted many programs
with them that then died:

- An operation resolved only when its receiver was a parameter declared as a bare `T`. `xs[0].lt(xs[1])` with `xs: List[T]`
  reached the run time as an effect that nobody handles. So did a `let`, a field, a loop variable.
- Inside a generic function `T` was the dynamic type. Nothing about `T` was checked.
- An instance could leave operations out. A second instance for the same type replaced the first. `T: A + B` read `A` only.
  `structure Q: S` ignored `S`. A body with `var`, a loop or `return` was not lowered.
- A value of unknown type met a bound without any check, and the operation then died.

## Decision

One rule: **if the check says yes, every operation has been found.** Nothing is looked up at run time.

```
structure Ord {
    lt(a: T, b: T) -> Bool
    le(a: T, b: T) -> Bool = !b.lt(a)          // a default
}
instance Ord[i64] { lt(a, b) = a < b }
instance[T: Ord] Ord[List[T]] {                // an instance for a generic type
    lt(a, b) = {
        for i in 0..len(a) {
            if i >= len(b) || b[i].lt(a[i]) { return false }
            if a[i].lt(b[i]) { return true }
        }
        len(a) < len(b)
    }
}
fn largest[T: Ord](xs: List[T]) -> T {
    var m := xs[0]
    for x in xs { if m.lt(x) { m := x } }
    m
}
```

### Finding the instance

Each call of a function with bounds is compiled to a copy for its types (`largest` for `i64`, for `List[i64]`). In the copy the
types are known, so an operation is an ordinary call of the instance's function. There are no dictionaries, and no cost for a
program without bounds: the pass does not run there.

- Copies are made once for each combination of the *bounded* parameters. A parameter without a bound stays erased, as before,
  so `[T: Ord, U]` makes no copy for `U`.
- The generic function itself is checked once, with `T` as a type of its own that has the operations of its bounds and nothing
  else. An error in it is reported there, not in a copy. The copies are then checked as well, for rows, grades and types.
- Recursion with the same or finitely many types works. A function that calls itself with an ever larger type
  (`f[T](x: T)` calling `f([x])`) needs endlessly many copies and is refused.
- A type that is not known (`Dyn`, the element of an empty list) does not satisfy a bound. The call is refused, with the help to
  annotate the value. Choosing by the run-time value was considered: a list has no element type at run time, and an empty one
  could not choose, so the check could not promise that the program works.
- A function with bounds is no value, because a value has no types to choose with: `sort_by(xs, fn(a: i64, b: i64) => f(a, b))`
  instead of `f`.
- A bound on a `struct` or `enum` is checked where a value is built. It gives no operations: a function that needs them says so
  in its own header.

### Which instance

- One instance for one structure and one type. A second one anywhere in the program is refused, at its place.
- The type is the name before the brackets: `Ord[List[T]]` is the instance for all lists. `Ord[Pair[i64]]` for one of several
  applied types stays refused. So does an instance for an alias, a narrow integer (`u8` is an `i64` at run time), `Dyn`, a tuple
  or a function type.
- An instance may be declared in any module of the program, also when neither the structure nor the type is declared there.
- An instance has all operations of its structure (or the structure has a default), no others, each with the right number of
  parameters.

### Superclasses and several bounds

`structure Num: Add + Mul { }` requires that a type with `Num` has `Add` and `Mul`, checked at the instance. `T: Num` then gives
the operations of all three. `T: A + B` requires both. If two bounds have an operation of the same name, a call of it is refused as ambiguous.

### Default operations

`op(a: T) -> R = expr` in a structure. An instance that leaves the operation out gets the expression, checked for its type.

### Calls

- `x.op(y)`, where `x` is the first argument. The receiver may be any expression whose type is known, a list too.
- `T.op()` and `i64.op()`, for an operation without a receiver (`zero() -> T`).
- `op(x, y)` alone does not find an operation. A plain name means a function, an effect or a local, and an instance must not
  change what it means; the error names the spelling `x.op(y)`.
- `+ - * /` and `==` on a struct or enum use the instances' `add`, `sub`, `mul`, `div`, `eq`, as before (ADR-0136, ADR-0151).
  On a `T` they do so when a bound has the operation. `==` on a `T` without one compares structurally.
- `x.op(..)` on a value of unknown type is an effect operation, or it is refused.
- A method call reaches a function of another module only when it is `pub`. It need not be imported: the type of the receiver
  brings it. When the module has or imports another function of that name, the call is refused, because `f(x)` and `x.f()` would
  mean two functions there. Files without `use a::b` have no private names, and a test may use private ones, as for plain calls.
- `==` on a list, a struct or an enum with a part whose type has its own `eq` is refused, unless the outer type has an instance
  too. The derived comparison looks at the fields and cannot call the instance; it used to end the program (ADR-0151).

### Effects

The body of an instance may perform effects, and states no row. The check takes the operations its body performs as its row, so a
caller with `performs`, and `main`, are checked for them. The copy of a generic function is an ordinary function: a `performs` row
on the generic function holds for each copy.

### Types that flow through a call

A typed library needs more than bounds: in `map(xs, fn(x) => x.show())` the type of `x` comes from `xs`, and the element type of the
result from the lambda.

- The parameters and the result of a function argument bind the type parameters in `(A) -> B`. So
  `let xs: List[i64] = map([1, 2, 3], fn(x) => "s")` is an error.
- A lambda parameter without a type takes the one the call gives it.
- A variable changed in a loop or in the branches of an `if` keeps its type, also when several change at once.

The last two, and an error for two different types for one parameter found in a function argument, apply only in a program that has a
`structure` or an `instance` (its own or of a library it uses). A program without them compiles to the same text as before.

### The library

`std/generic` has `Eq`, `Ord`, `Show`, `Hash` with instances for the built-in types and lists, and `map`, `filter`, `fold`, `sort`,
`is_sorted`, `contains`, `index_of`, `dedup`, `min_of`, `max_of`, `join_show`. `std/list` stays as it is, over `Dyn`: its functions
take lists of mixed values, and much code uses them.

| best of 5 | `std::list::sort` | `std::generic::sort` |
|---|---|---|
| 1,000,000 integers, own backend / LLVM | 175 / 126 ms | 116 / 94 ms |
| 300,000 texts | 278 / 250 ms | 238 / 250 ms |
| 1,000,000 integers in order | 76 / 47 ms | 43 / 32 ms |

### What is not covered

- `==` inside a generic function *without* a bound still ends the program when the type has its own `eq` (ADR-0151): the function
  does not know its type. With any bound, or `[T: Eq]`, it uses the instance.
- An instance for `Array` keeps the older way (ADR-0147): an array is passed as it is, without a box, so it has no copies.
  Each operation is one expression. These are refused, with the way out in the message: an array for a type parameter with
  a bound, and in an operation a method call, a call of a function with a bound, or arithmetic on the array itself.
- There are no interface values (a list of different types with one interface).

### What changes in ADR-0134

- "The bound is a licence, and a value of type `Dyn` meets it" no longer holds. `T` is a type, and `Dyn` does not meet a bound.
- "An operation without a match stays dynamic" holds for effects only.
- "A method on a value of unknown type stays dynamic when no effect has the operation" no longer holds: it always died.
- "Native execution waits for evidence arguments (F5)": not needed. No operation is passed as a value.
- "List methods are deferred": lists have methods by instances and by functions whose first parameter is a list.
- "A type that does not resolve leaves an instance unchecked": it is refused.
- Applied carriers are refused except in the form `instance[T: S] S[List[T]]`.

ADR-0129 and ADR-0130 rejected a copy per type for *all* generics. That stands. Only bounds make copies, because only bounds
need to know the type.

## Rulings needed

1. **Instances anywhere.** An instance far from both the structure and the type is allowed. Refusing it would make a program
   independent of what its modules import, but then no library can join two others.
2. **`Dyn` at a bound is refused.** Programs that relied on the old silence must annotate. (Amended by ADR-0251: it is a warning now, and
   the value chooses the instance when the program runs. `--native-only` keeps the error.)
3. **No plain `op(x, y)`.** `x.op(y)` is the only form, and the error for the plain one says so.
4. **The name `std::generic`**, and whether `std::list` should one day be these functions.
