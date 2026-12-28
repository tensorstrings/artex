# ADR-0244: Programs that write programs

- Status: Accepted (macros, constants), Proposed (computing macros and generators)
- Date: 2026-12-27
- Tags: macros, hygiene, compile time, constants, ADR-0042, ADR-0043, ADR-0063, ADR-0122, ADR-0226
- Beads: artex-1ko1, artex-xdzf
- Changes: ADR-0042 (points 1 to 3), replaces the algorithm of ADR-0043, amends ADR-0226 (point 4: calls)

## Context

Lisp showed that a language is more useful when its programs can write programs. It also showed the price:
names captured by accident, errors that point into code nobody wrote, and compile-time code that may do
anything. Later languages paid for other mistakes. Rust's token macros are a second language, and its
procedural macros are programs with full access to the machine. Dart gave up on macros that ask for the types
of code that other macros still change. Scala made its macros depend on the inside of its compiler.

Artex had a small version: `macro twice(x) = x + x`, replaced in the syntax tree after all checks had run.
Six bugs were confirmed. Expansions were not checked, two kinds of captured names gave wrong answers without
a message, and a parameter was not replaced inside `match`, lambdas and handlers.

## State

Built: macros (all nine points), `ax expand`, and constants that call a `pure fn` with a scalar or text result.
Not built: lists and structs as constants, computing macros, generators.

## The system in one table

| tool | what it is | what it sees | when it runs |
|---|---|---|---|
| `macro` | a named piece of code with holes | its arguments, as whole expressions | before every check |
| constant that calls | a value worked out by a `pure fn` | values | after expansion |
| computing macro (later) | a `pure fn` from code to code | its arguments, as a public description | with expansion |
| generator (later) | a computing macro that adds declarations | one declaration | after expansion, before names are resolved |

One rule holds for all four: **what comes out is an ordinary Artex program, and the ordinary compiler checks it.**
There is no second type system and nothing to trust. `ax expand` prints that program.

## Decision: macros

1. **Form.** `[pub] macro NAME(params) = EXPR`. A parameter stands for one whole expression, not for text or
   tokens, so precedence cannot change what an argument means. The body is one expression, and a block is one.
2. **Use.** `NAME(args)`, by position or by parameter name. An argument runs each time and wherever its
   parameter stands: never, once or many times. That is the reason to use a macro. For everything else there are
   functions. The body may assign to a parameter; the argument must then be the name of a `var`. A `return` in the
   body returns from the function that holds the call.
3. **Phase.** Expansion works on the resolved program: the modules are read, imports and visibility are checked,
   functions with equal names are told apart (ADR-0122), and then the calls of macros are replaced. Everything
   after that sees the result alone: constants, types, effects, grades, proofs, both tiers, the formatter.
4. **Hygiene, both ways.**
   - A name that the body binds is a new name in every expansion.
   - A free name of the body means what it means where the macro is defined, private functions of that module
     included. If a local of the caller has the same name, that local is renamed.
   - The name of a macro follows scope as a function's does: a local of the same name hides it.
   There is no way to capture a name on purpose. A macro that should set a name takes it as an argument.
5. **Names between modules** are those of functions: private unless `pub`, imported by name or used by path,
   renamed when two modules use the same one. A macro is not a value.
6. **Recursion.** A body holds no compile-time decision, so a macro that reaches itself can never finish. This
   is an error at the definition, with the path. The size of all expansions of a unit is limited as well, since
   nesting can double it at every step.
7. **Errors.** The position is in code the user wrote: the argument, if the fault is there, else the call. A
   note for each macro on the way shows the line of its body. A wrong number of arguments, a macro used as a
   value, and a call where no expression can stand are errors of the expansion itself.
   The syntax and the free names of a macro are checked even when it is never called.
8. **Tools.** `ax expand f.ax` prints the module after expansion, as `ax fmt` would write it. The formatter and
   the language server treat a macro as a declaration. `ax doc` lists macros with their comments.
9. **Costs.** A unit without macros is scanned once for the word, on tokens it needed anyway.

```
use lib::{unless}

macro swap(a, b) = { let t = a  a := b  b := t }

fn main() -> i64 {
    var t := 1
    var u := 2
    swap(t, u)                 // the macro's own `t` becomes `t_1`
    unless(t == 2, print("no"))
    t
}
```

### How it is built

Hygiene comes from closures and not from marks on names. The body of a macro is analysed once: which token binds
a name, which use belongs to which binder, which names are free. An argument is kept together with the scope it
was written in. Writing out an expansion looks each use up in its own scope, so names from two places never mix,
and no name has to be compared after the fact. This gives what ADR-0043 wanted from scope sets, without a set on
every name and without a change to any later pass.

The scopes are read from the tree that the parser itself builds. There is no second copy of the grammar.

The result is source text with a map from every place back to where it came from. The program already went through
such a step when two modules shared a name, so positions, tests, proofs and both tiers needed no change. A macro
never sees that text.

## Decision: values at compile time

1. A constant may call a function that is declared `pure`. The value stands in the program as a literal, as in
   ADR-0226, and may be used where only a literal can: in patterns, in `where` clauses, as a length.
2. The interpreter runs the call. The answer is the one the program would have computed. Where the program would
   have died, compiling fails with the same message, at the constant, with a note at the place of the death.
3. **What such code may do is decided by a list of what is allowed**, not by effect rows: a row does not show that a
   function reads a file (ADR-0176, F1). `pure` already means a closed set of builtins, calls of `pure`
   functions only, and no effects that leave the function. The same check runs before anything else does.
4. A constant may take 2000000 steps, with calls nested at most 10000 deep. A step is a call, a turn of a loop, a
   list element or 16 bytes of text that an operation makes or compares. This bounds time and memory, and it
   counts instead of measuring, so the same program always builds or never does.
5. Input from files comes later, and only as a declared operation whose answers are recorded with the build.
6. The result is an `i64`, `f64`, `Bool` or `Str`. Lists and structs are left out. A list can change (`push`), so a
   constant list would be shared and open to change, or made anew at each use. Neither is what `let` promises,
   and ADR-0226 refused both. It needs a list that cannot change, which the language does not have.

**Measured first.** The interpreter makes about 25 million calls a second, so the limit is reached after 0.2 to
0.4 seconds and 20 MB. That is little enough to run for `ax check` and in an editor. There are 559 functions
without parameters that give a scalar or a text in the library, the applications and the compiler. 450 of them call nothing,
and most of the other 109 are demos or read the clock and the environment. So this repository itself needs the feature
little; the gain is for hashes, masks and derived sizes in programs.

**How it is built.** It runs on the resolved text without macros, and writes the literal in place of the
expression. The rest of the compiler still knows only ADR-0226. The limit is part of the prepared program and
exists only there, so a program that is interpreted pays nothing for it. `prep.ax` does not run when the compiler itself is
interpreted, so the tests of this part run natively only.

## Decision: computing macros and generators (not built)

1. A computing macro is a `pure` function over `Code`, an ordinary public enum in `std`, which describes
   expressions by what they mean and not by how the compiler stores them. `quote(..)` builds and matches it, and
   `$x` is a hole. The rules above for names, errors, phases and limits hold unchanged.
2. It cannot ask for the type of other code. That question has no fixed answer while macros still run.
3. A generator reads one declaration and only adds declarations. It cannot change or remove one. The names it adds
   follow from the call alone, so that names can be resolved, and an editor can work, without running it.
4. Tried by hand first: JSON for a struct of two fields and a recursive enum. The language can say all of it
   (`shape_json(v: Shape) -> Json`, `point_of_json(j: Json) -> Option[Point]`), at about four lines for a struct
   and one for each variant in one direction, and nested `if let`s in the other. The type of a field picks the function to call. So a
   generator needs a fixed rule from a type to a name (`Point` to `point_json`), also for `List[T]` and for
   types of other modules. That rule has to be settled before `quote(..)` is.
5. Not wanted: macros over tokens, new syntax per file, compile-time access to files, network or clock.

## What changes in earlier decisions

- **ADR-0042.** A template macro is not a function from tree to tree, and `@name(..)` is not the way to call it.
  Its points on computing macros stay the plan, with a public `Code` in place of the compiler's own tree.
- **ADR-0043.** The promise stays: hygiene both ways, by default. Scope sets are not needed for it. The marked
  escape is dropped.
- **ADR-0226.** Point 4 no longer refuses calls of `pure fn`s. It still refuses lists and dicts.
- **ADR-0063.** Rung 2 is real for templates. The check that follows an expansion is the whole front end.

## Alternatives

- **Repair the pass on the syntax tree.** Loops, `return` and `var` are compiled away while parsing, into helper
  functions. A parameter inside a loop would have to be replaced in a function that is already elsewhere.
- **Scope sets.** They pay off when macros define macros and work on trees they did not build. Every pass that
  looks up a name would have to know them.
- **Arguments run once, before the body.** Then `unless(c, die())` cannot be written, and a function does the rest.
- **A mark at each call, such as `unless!(..)`.** It tells the reader that arguments may not run. The first version
  had none. Ruled out, see below.

## Rulings

1. A call of a macro has no mark (user, 2026-12-27).
2. The fixed limit of 2000000 steps for one constant stays (user, 2026-12-28). Rust has the same number and Clang about half;
   both let a program raise it. That can be added when a program needs it.
