# Functions

## Declaring a function

```
fn name(param: Type, ...) -> ReturnType { body }
```

The body is a block and its last expression is the result. To leave earlier, write
`return v` ([below](#return)).

Annotations may be left off; the result is then `Dyn`. `main() -> i64` is the entry point
of a program and its result is the process exit code. A result of another kind (an unannotated
`main` that ends in a `print`, say) is dropped, and the exit code is 0.

Recursion is the basic repetition. A self call in tail position runs in constant stack in a
native program, so a million-step loop written as recursion is fine there. On the interpreter
tier it runs in constant memory too, but it is slower than native code. Any other recursion takes
stack for each call; when the stack is full, the program ends with `error: the stack is full: the
calls are nested too deeply` and exit code 1.

A call through a local name uses what that name holds, also when a function, builtin or effect
operation has the same name. The builtins that loops, literals and slices call are not affected by
your names, so a parameter may be called `len`. If the local holds no function, the program ends with a named error:

```artex
// The body of a function is a block; its last expression is the result.
fn add(a: i64, b: i64) -> i64 {
    a + b
}

fn fact(n: i64) -> i64 {
    if n <= 1 { 1 } else { n * fact(n - 1) }
}

// A loop written as tail recursion runs in constant stack.
fn count_down(n: i64, acc: i64) -> i64 {
    if n == 0 { acc } else { count_down(n - 1, acc + n) }
}

fn main() -> i64 {
    print(add(2, 3))
    print(fact(10))
    print(count_down(1000000, 0))
    0
}
```

*Snippet: `snippets/functions_1.ax`*

Output:

```
5
3628800
500000500000
```

## `return`

```artex
// `return v` leaves the function at once.
fn first_positive(a: i64, b: i64) -> i64 {
    if a > 0 { return a }
    if b > 0 { return b }
    -1
}

// It also leaves the loops around it.
fn index_of(xs: List[Str], want: Str) -> i64 {
    var i := 0
    for x in xs {
        if x == want { return i }
        i := i + 1
    }
    -1
}

// In a lambda, it leaves the lambda.
fn main() -> i64 {
    let cap = fn(n: i64) => { if n > 10 { return 10 }  n }
    print(first_positive(-1, 2))
    print(index_of(["a", "b"], "b"))
    print(cap(50) + cap(3))
    0
}
```

*Snippet: `snippets/functions_return.ax`*

Output:

```
2
1
13
```

- `return v` leaves the nearest function or lambda. `v` must fit the declared result type.
- A bare `return` gives `0`. It is only bare before `}`, `)` or `,`: otherwise the expression that
  follows is the value, even on the next line.
- A call after a guard is still a tail call: `if n == 0 { return acc }  go(n - 1, acc + 1)` runs in
  constant stack. So is `return go(n - 1)` as the last thing a function does.
- `return` inside `try` or `with H { }` leaves the function too. Leaving a `with` block that way can
  move the program to the slower interpreter; `ax build` prints a note when it does.
- `return` leaves a multi-shot handler's block at the first path that reaches it.
- Out of `with Region { }`, the value is copied to the memory outside first, so no `region_result` is
  needed. A closure made in the region cannot be copied out this way when the collector is on.
- It is refused in a handler clause, a loop header and a match guard.

```artex
// Expected to FAIL `ax check`: a handler clause is not a function body.
effect Ask { ask() -> i64 }
handler Zero for Ask { ask() => { return 0 } }

fn main() -> i64 {
    print(with Zero { ask() })
    0
}
```

*Snippet: `snippets/functions_4_err.ax`*

`ax check` output:

```
error[AX0019]: `return` outside a function body - a handler clause answers with `resume(v)`, or ends without resuming to leave the `with` block
 --> docs/reference/snippets/functions_4_err.ax:3:35
  |
3 | handler Zero for Ask { ask() => { return 0 } }
  |                                   ^
```

## Named and default arguments

An argument can be given by name, and a parameter can have a default value:

```artex
// Arguments can be named, and a parameter can have a default value.
fn volume(w: i64, h: i64 = 2, d: i64 = 3) -> i64 { w * h * d }

// The list is a new one at every call that leaves it out.
fn collect(x: i64, into: List[i64] = []) -> i64 {
    push(into, x)
    len(into)
}

fn main() -> i64 {
    print(volume(1))
    print(volume(1, d: 10))
    print(volume(d: 1, w: 5))
    print(collect(7))
    print(collect(8))
    0
}
```

*Snippet: `snippets/functions_named_args.ax`*

Output:

```
6
20
10
1
2
```

- Positional arguments come first and fill the parameters from the left. Named ones follow, in any
  order. Arguments are evaluated in the order the parameters are **declared**, as in a named struct
  literal.
- A default is built from literals, constructors, lists, dicts and operators. It cannot name or call
  anything. It is evaluated anew at each call that needs it.
- A `where` goes before the default: `n: i64 where n > 0 = 1`.
- Only functions defined with `fn` have names to match. Pass arguments by position to builtins,
  effect operations and function values. A function used as a value takes all its parameters.
- Renaming a parameter of a `pub fn` can break callers that name it.

## Function references and closures

Two different things are both "a function used as a value":

- A **function reference** is the name of a top-level `fn` used as a value
  (`apply_twice(inc, 5)`). It captures nothing.
- A **closure** is a lambda `fn(x) => body` that captures local bindings from where it is
  written. Lambda parameters need no annotations. A closure may be returned
  (`make_adder`).

A function type is written `(i64) -> i64`; a function that takes no arguments is
`() -> i64`. A lambda may not capture a `var` (see [bindings](bindings.md)).

```artex
fn inc(x: i64) -> i64 {
    x + 1
}

fn apply_twice(f: (i64) -> i64, x: i64) -> i64 {
    f(f(x))
}

// returns a closure: it captures `n`
fn make_adder(n: i64) -> (i64) -> i64 {
    fn(x) => x + n
}

fn main() -> i64 {
    // a function reference: names a top-level fn, captures nothing
    print(apply_twice(inc, 5))
    // a lambda that captures a local
    let k = 100
    let add_k = fn(x) => x + k
    print(apply_twice(add_k, 5))
    let add7 = make_adder(7)
    print(add7(1))
    print(make_adder(2)(40))
    0
}
```

*Snippet: `snippets/functions_2.ax`*

Output:

```
7
205
8
42
```

Call syntax works on any expression that yields a function, not only on a name: a call
result (`make_adder(2)(40)`), an index (`fs[0](1)`, `get(fs, 0)(1)`) or a parenthesised
expression. A function stored in a struct field is called as `(r.f)(x)`; `r.f(x)` is method
syntax and looks for a method named `f` (the error says so). After a name, `(` is a call with
or without a space (`g (4)` calls `g`); after any other expression it should touch it
(`f(x)(y)`), because `f(x) (y)` with a space is two expressions, and a `(` or `[` that starts a
line begins a new expression ([lexical](lexical.md)). Calling a value that is
not a function (`let k = 3` then `k(4)`) is a check error.

A function that performs effect operations can be passed to another function, by name or as a lambda,
and still compiles natively. The type of the parameter can say what it may perform, `f: () -> i64 performs Log`, and the check
refuses a function that performs more ([effects](effects.md#a-function-that-meets-a-function-type)). One that is stored in a list or a field and called from there makes the
program run on the interpreter tier; see [effects](effects.md) and [pitfalls](pitfalls.md).

A function used as a value keeps its parameter types: wherever it ends up (a list, a `Dyn`
value, another function's parameter), a call through it checks its typed parameters when the
function is entered. So does a lambda with typed parameters. An unannotated lambda parameter
is not checked. A generic function used as a value checks its parameters that are not of a type
parameter, and a function with a declared `performs` row checks its parameters the same way. A
mismatch stops the program named ([types](types.md)):

```artex
// A function used as a value checks its typed parameters when it is entered.
fn inc(x: i64) -> i64 {
    x + 1
}

fn main() -> i64 {
    let fs: Dyn = [inc]
    let f = get(fs, 0)
    print(f(1))
    print(f("one"))
    0
}
```

*Snippet: `snippets/functions_5_die.ax`*

`ax check` output: `ok`. `ax run` output:

```
2
error: type mismatch at the dynamic-to-typed boundary: argument 1 of `inc` expects `i64`, but the Dyn value is a Str (ADR-0159)
 --> docs/reference/snippets/functions_5_die.ax:2:4
  |
2 | fn inc(x: i64) -> i64 {
  |    ^
```

The position is the function's declaration: the check runs when `inc` is entered.

## The pipe `->`

`x -> f(a, b)` means `f(x, a, b)`: the left value becomes the **first** argument.
`x -> f` is `f(x)`. A single `_` in the call chooses the position instead:
`x -> f(a, _)` is `f(a, x)`. The right side must be a call or a bare function name; chains
associate left to right; the pipe is the loosest operator, so `1 + 2 -> add(10)` is
`add(1 + 2, 10)`. It is pure syntax sugar, resolved when the file is parsed.

```artex
use std::list::{map, filter, range_list, sort}

fn add(a: i64, b: i64) -> i64 {
    a + b
}

fn main() -> i64 {
    // `x -> f(a)` means f(x, a)
    print(5 -> add(10))
    // `_` marks where the piped value goes
    print(5 -> add(100, _))
    // chains read top to bottom
    let result = range_list(1, 8)
    -> filter(fn(n) => n % 2 == 1)
    -> map(fn(n) => n * n)
    print(result)
    print([3, 1, 2] -> sort)
    0
}
```

*Snippet: `snippets/functions_3.ax`*

Output:

```
15
105
[1, 9, 25, 49]
[1, 2, 3]
```

## Generic functions

A **method call** `x.f(y)` finds, by the type of `x`, an operation of an interface
([types](types.md#interfaces)), a function `f` whose first parameter has that type, or a builtin.
The type of `x` must be known, and a parameter `Dyn` does not count: `std::list::map` takes `Dyn`,
so it needs the pipe, and `std::generic::map` can be called as `xs.map(f)`. A function of another
module must be `pub`; it need not be imported. If the module has or imports another function with
the name, the call is refused.

Type parameters go in brackets after the name: `fn first[T](xs: List[T]) -> T`. A bracket
parameter used as `performs E` is a row parameter (see [effects](effects.md)).

## Declaration extras

| Clause | Written after the return type | See |
|---|---|---|
| effect row | `performs op1, op2` | [effects](effects.md) |
| usage grades | `x: lin i64`, `gr[2] i64` on parameters | [grades](grades.md) |
| defect bound | `defect 1`, `defect <= 2` | [grades](grades.md) |
| refinements | `where 0 <= x`, `where 0 <= result` | [verification](verification.md) |

## Not yet available

- Native code for a performing function that is stored in a list or a field and called from there
  ([pitfalls](pitfalls.md) 9). Passing one to a function is native.

*Design notes: ADR-0109 (blocks as expressions), ADR-0118 (the pipe), ADR-0200 (`return`), ADR-0159 (checks on function values and lambda parameters).*
