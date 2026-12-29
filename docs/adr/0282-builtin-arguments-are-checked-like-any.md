---
status: accepted (implemented)
---

# The arguments of a builtin are checked like those of a function

`match s { B(w, h) => len(w), .. }` passed `ax check` with a `w` that is an `i64`, and died when it ran. The
check knew the type of `w`, as it does for a call of a user's function. The rule for builtins threw it away:
once, `a + b` over two lists had the type `i64`, so only a literal counted as a number for certain. ADR-0214
gave such a sum the type `Dyn`, and the exception had lost its reason. Besides, only half of the builtins had
the rule at all, and reading an element of a number (`x[0]`) had none.

**Decision.** Every builtin with a test at run time has the same test in the check, by one table. A value of a
known type that can never pass is refused, whether it comes from a pattern, a loop, a tuple, a field, a lambda
or a sum. A value of unknown type goes to the test at run time, as before. An error in an arm of a `match` is
now shown at its place in the arm, and a body that has no type is refused even when no message knows why.

- `Dyn` means unknown. `if c { 1 } else { d }` with a `d: Dyn` counts as an `i64`, as it did for calls of a
  user's function. A value that is one or the other is declared so: `let x: Dyn = if c { 1 } else { d }`.
  The compiler had two such places, the library, the applications and the examples none.

**Considered.** *Refusing only what is certain in each branch*: a join with a `Dyn` would then be `Dyn`, for
builtins and for functions. It would be the cleaner rule, but it takes the type from many values that have one
now, and with it the errors found and the tests saved. *Leaving it to the run*: the check would keep saying
`ok` for programs that always die.
