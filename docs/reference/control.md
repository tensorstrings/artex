# Control flow

## `if`

`if cond { a } else { b }` is an expression. When used as a value both branches are
required, and they have one type; an `if` with no `else` is allowed only as a statement (its value is discarded).
The branches of an `if` or a `match` that is not the last thing in its block, or that ends the body of a loop, may have
any types: `if full { flush(w) } else { "wait" }`.
After `else`, another `if` continues the chain without nesting braces. The condition must be
a Bool and needs no parentheses.

## `match`

`match scrutinee { pattern => expr, ... }` tries the arms in order and is an expression.
Arms accept:

| Pattern | Example |
|---|---|
| integer, string or Bool literal | `0 =>`, `-1 =>`, `"a" =>`, `true =>` |
| or-pattern, also inside another pattern | `1 \| 2 =>`, `Some(1 \| 2) =>`, `A(x) \| B(x) =>` |
| binder with guard | `k if k < 10 =>` |
| wildcard | `_ =>` |
| enum constructor, with nested patterns | `Cons(Circle(r), _) =>` |
| struct ([data](data.md)) | `Point(x: 0, y) =>`, `Point(x, ..) =>` |
| bare nullary variant | `Red =>` |

Trailing commas are allowed. Ranges (`1..=3`) are not patterns.

The alternatives of a `|` must bind the same names; the check refuses `A(x) | B(y)`. The first one
that matches binds them. A guard is then tried once, with those values.

`if let Pat(x) = value { a } else { b }` is `match` for a single pattern.

```artex
fn sign(n: i64) -> i64 {
    if n < 0 { -1 }
    else if n == 0 { 0 }
    else { 1 }
}

fn size(n: i64) -> Str {
    match n {
        0 => "zero",
        1 | 2 => "small",
        k if k < 10 => "medium",
        _ => "large",
    }
}

fn main() -> i64 {
    print(sign(-7))
    print(sign(0))
    print(size(2))
    print(size(7))
    print(size(70))
    // match on strings and on Bool
    let word = match "b" { "a" => 1, "b" => 2, _ => 0 }
    print(word)
    print(match 3 > 2 { true => "yes", false => "no" })
    // if without else is allowed as a statement
    if word == 2 { print("two") }
    0
}
```

*Snippet: `snippets/control_1.ax`*

Output:

```
-1
0
small
medium
large
2
yes
two
```

### Exhaustiveness

For an **enum** scrutinee the checker requires every variant to be covered, or a `_` arm.
A missing variant is a compile error (`AX0005`):

```artex
// Expected to FAIL `ax check`: the match misses the `Blue` variant.
enum Color {
    Red,
    Green,
    Blue,
}

fn code(c: Color) -> i64 {
    match c {
        Red => 1,
        Green => 2,
    }
}

fn main() -> i64 {
    print(code(Blue))
    0
}
```

*Snippet: `snippets/control_3_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `code`: this match is not exhaustive — variant `Blue` is unhandled; add an arm `Blue => ..` or a catch-all `_ => ..`
 --> docs/reference/snippets/control_3_err.ax:9:11
  |
9 |     match c {
  |           ^
```

Exhaustiveness is **not** checked at compile time for integer, string or Bool scrutinees. A
`match` on such a value with no matching arm **dies** with a named, positioned error; end a
scalar `match` with a `_` arm unless you mean the failure:

```artex
// A scalar match with no matching arm dies named.
fn name(n: i64) -> Str {
    match n {
        1 => "one",
        2 => "two",
    }
}

fn main() -> i64 {
    print(name(2))
    print(name(5))
    0
}
```

*Snippet: `snippets/control_4_die.ax`*

`ax run` output (exit status 1):

```
two
error: no `match` arm matched the value `5` - add a `_ =>` arm (ADR-0154 F2)
 --> docs/reference/snippets/control_4_die.ax:3:11
  |
3 |     match n {
  |           ^
```

The same holds for a payload or a tuple field that no arm covers. `ax check` accepts
`match o { Some(3) => 1, None => 2 }`, and the program dies when `o` is `Some(5)`. So
does a match on a `Dyn` that holds none of the variants its arms name. A match with a struct pattern
is stricter: it must cover every value ([data](data.md)).

## Loops

`while` and `for` are **statements**, not expressions; results come out through `var`s that
stay in scope after the loop.

- `while cond { ... }`
- `for x in a..b { ... }` walks the half-open range `a, a+1, ..., b-1`; `a..=b` includes `b`.
  Ranges exist only in this position.
- `for x in xs { ... }` walks a list or an f32 array. The loop variable is a fresh immutable
  binding per iteration. Nothing else can be walked: for a `Str` write `for i in 0..len(s)` and
  `s[i]`, for a dict `for k in keys(d)`. The check refuses another type, and a `Dyn` that holds
  another value ends the program with a named error.
- `for (a, b) in pairs { ... }` and `for P(x, y) in points { ... }` take each element apart, with the
  patterns and the rules of `let` ([bindings](bindings.md), [data](data.md)).
- `[e for x in xs if c]` is a list built by a loop: `e` for every `x` for which `c` holds. The `if` is optional, and
  more `for` and `if` parts may follow; each one runs inside those to its left. It costs what the
  loop with `push` costs.
- `break` exits the innermost loop; `continue` skips to the next iteration. Neither carries a
  value.

A loop may state an invariant for `ax verify`: `while cond where inv { ... }`, or
`for i in a..b where inv { ... }` (see [verification](verification.md)). Loops compile to tail recursion, so they run in constant
stack. A lambda inside a loop may capture the loop variable but not a `var`.

The compiler replaces some loops by a formula it has proved equal: sums of polynomials, and updates
that are linear modulo a number. `fib(n - 1) + fib(n - 2)` style recursion runs in linear time. The
results and the overflow traps are the same. `ax algebra f.ax` lists what was found, and
`AX_ALGEBRA=0` turns it off (ADR-0194).

A pure recursion that reaches the same integer arguments on many paths, such as
`p(i - 1, j) + p(i, j - 1)`, longest common subsequence or knapsack, computes each point once and keeps
it in a table during the call. Values and deaths are the same; small calls run the plain recursion.
`ax algebra` lists these functions too (ADR-0205).

A pipeline of `std::list` calls, `fold(filter(map(xs, f), p), z, g)`, runs as one loop that builds no
list between the stages, when every stage is a lambda over integers and Bools without calls, and each
intermediate list is used once. If a value is not an integer, or so large that some stage might
overflow, the pipeline is run again stage by stage, so it dies where it always did. `ax algebra`
lists these too, and `AX_ALGEBRA=0` turns them off (ADR-0199).

Two nested `for` loops whose inner body is one `if` that starts with an equality,
`for x in xs { for y in ys { if x.id == y.id { .. } } }`, visit only the elements of `ys` with the same
key once the lists are long enough. The order, the output and any death are those of the plain loops. The
keys must be integers or strings, and nothing in the loops may `set` an element, perform an effect
other than printing, or call a function value. `ax algebra` lists these too (ADR-0209).

```artex
fn main() -> i64 {
    // while
    var i := 0
    var sum := 0
    while i < 5 {
        sum := sum + i
        i := i + 1
    }
    print(sum)
    // for over a half-open range, and an inclusive one
    var a := 0
    for k in 0..4 { a := a + k }
    var b := 0
    for k in 0..=4 { b := b + k }
    print(a)
    print(b)
    // for over a list, with continue and break
    var found := -1
    for x in [4, -2, 9, 12, 3] {
        if x < 0 { continue }
        if x > 8 {
            found := x
            break
        }
    }
    print(found)
    0
}
```

*Snippet: `snippets/control_2.ax`*

Output:

```
10
6
10
9
```

```artex
fn main() -> i64 {
    // the element of a list of tuples, taken apart
    var total := 0
    for (name, price) in [("tea", 3), ("cake", 5)] {
        print("${name}: ${price}")
        total := total + price
    }
    print(total)
    // a list built by a loop
    print([x * x for x in 1..=6 if x % 2 == 0])
    print(["${row}${col}" for row in ["a", "b"] for col in 1..=2])
    0
}
```

*Snippet: `snippets/control_7.ax`*

Output:

```
tea: 3
cake: 5
8
[4, 16, 36]
[a1, a2, b1, b2]
```

A loop body is type-checked like any other code: the variables it uses keep their types inside
it, and a `var` the loop updates keeps its type after the loop. A `var` that the body
reassigns to a value of a different type is `Dyn` inside the loop (as a rebinding of a
different type would make it outside one). Two exceptions: in a loop that uses `break` or
`continue`, a `var` the loop updates usually comes back as `Dyn`, so after such a loop
`flag + 1` with `flag: Bool` passes `ax check`; and loops inside `instance` method bodies are
not typed.

```artex
// Expected to FAIL `ax check`: a loop body is checked like any other code.
fn count_on(flags: List[Bool]) -> i64 {
    var n := 0
    for f in flags {
        n := n + f
    }
    n
}

fn main() -> i64 {
    print(count_on([true, false, true]))
    0
}
```

*Snippet: `snippets/control_5_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `count_on`: Int + Bool
 --> docs/reference/snippets/control_5_err.ax:5:14
  |
5 |         n := n + f
  |              ^
```

Count with `n := n + bool_to_int(f)`.

A loop body's value is discarded, so a body that ends with a `var` or `:=` statement is fine,
and an empty body (`for k in 0..3 { }`, or one holding only comments) does nothing. A body
that ends with a `let` is an error, as at the end of any block: the binding could never be
used.

```artex
// Expected to FAIL `ax check`: a block cannot end with a `let`, a loop body included.
fn main() -> i64 {
    var i := 0
    while i < 3 {
        i := i + 1
        let doubled = i * 2
    }
    i
}
```

*Snippet: `snippets/control_6_err.ax`*

`ax check` output:

```
error[AX0002]: expected expression, got '}' - a block cannot end with a `let`: add the block's result after it, or drop the unused binding
 --> docs/reference/snippets/control_6_err.ax:7:5
  |
7 |     }
  |     ^
```

## The `?` operator

`e?` takes the value out of an `Option` or a `Result`:

```artex
// `e?` takes the value out of an Option or a Result, or leaves through `opt_fail`.
use std::option::{unwrap, Some, None, Ok, Err}

fn half(n: i64) -> Option[i64] { if n % 2 == 0 { Some(n / 2) } else { None } }
fn positive(n: i64) -> Result[i64, Str] { if n > 0 { Ok(n) } else { Err("not positive") } }

fn quarter(n: i64) -> i64 performs opt_fail { half(half(n)?)? }

fn main() -> i64 {
    print(try { quarter(12) } handle OptFail(code) => -code)
    print(try { quarter(6) } handle OptFail(code) => -code)
    print(try { positive(-3)? + 1 } handle OptFail(code) => -code)
    0
}
```

*Snippet: `snippets/errors_question.ax`*

Output:

```
3
-1
-2
```

- `e?` means `unwrap(e)`, so `unwrap` must be imported from `std::option`.
- On `None` it performs `opt_fail(1)`, on `Err` it performs `opt_fail(2)`. It does **not** make the
  enclosing function return `None` or `Err`: the nearest `try ... handle OptFail(code)` takes over.
  With no handler, the program stops with a named error.
- The value inside `Err(e)` is not passed on. Use `match` when you need it.
- `Option[T]` and `Result[T, E]` give a `T`. A `Dyn` operand gives a `Dyn`. A value that can be
  neither, such as a number or a `Str`, is refused.
- `?` binds like `.field` and `[i]`: `load(p)?.name`, `a()?[0]`, `-n()?`.

## `return`

`return v` leaves the function, and any loop in it; `break` leaves only the loop. See
[functions](functions.md#return).

## `defer`

`defer S` runs `S` when the block it stands in is left, whichever way that happens. `S` is an expression or a block in braces.

```artex
// The cleanup runs on every way out of the block it stands in: at the end, on `return`, on `continue`
// and when a Failure passes through.
effect Bad {
    ghost bad(n: i64)
}

fn work(n: i64) -> i64 performs bad {
    defer print("close ${n}")
    if n == 1 { return 10 }
    if n == 2 { bad(n) }
    print("work ${n}")
    n
}

fn main() -> i64 {
    for i in 0..3 {
        defer print("next")
        let r = try { work(i) } handle Bad(e) => 0 - e
        if r == 10 { continue }
        print(r)
    }
    0
}
```

*Snippet: `snippets/control_8.ax`*

Output:

```
work 0
close 0
0
next
close 1
next
close 2
-2
next
```

**When it runs**

- At the end of the block, on `return`, `break` and `continue`, when a Failure passes through, and when a handler ends the block
  without `resume`. The block is the innermost pair of braces: a function body, a loop body (so once per round), a branch of an `if`.
- Several run in the reverse of their order. One that was not reached does not run.
- The value of the block, or of `return`, is computed first. The cleanup cannot change it.
- Before the handler part of a `try`, and before a `with Region` around it closes. A handler clause that does not `resume` runs first, and the
  cleanup after it.
- Under a handler that resumes more than once, the body runs again for each `resume` ([pitfalls](pitfalls.md)), and each run cleans up what
  it opened. There a run ends at the operation, so its cleanup comes before the clause.
- It does not run when the program ends: a `panic`, a failing `assert`, `exit(n)`, a division by zero.

**What `S` may do**

- It uses the names that are bound where it stands, with the values they have there. A `var` is refused, because its value could change before
  `S` runs. Fix it first: `let n_now = n`.
- It cannot perform an operation or raise a Failure, also not through a function it calls. Inside its own `try` or `with` it can:
  `defer { try { flush(f) } handle Io(e) => 0 }`. A parameter without a row cannot be checked; a Failure from one is dropped when another
  exit is under way.
- It cannot `return`, or `break` a loop around it.

A call in the last place of a block with a `defer` is no tail call, because the cleanup follows it.

`let p = mem_alloc(16)` with `defer mem_free(p)` at the start of a function is a stricter form, where the check follows the buffer
([tooling](tooling.md)). `defer { mem_free(p) }` with braces is the ordinary one, for any size and any use of `p`.

## Ending the program

`panic("message")` and a failing `assert(cond)` stop the program with exit code 101 and a
positioned message. When `cond` is a comparison, a failure also prints its two sides. `exit(n)` stops with code `n`. A normal `main` result `n` becomes the
exit code. These are not catchable; for recoverable errors use effects ([effects](effects.md))
or `Option`/`Result` ([stdlib](stdlib.md)).

## Not yet available

- `loop { }` and `break` with a value. (Older diagnostic text mentions `loop` as reserved; it is not a keyword.)
- Range patterns and string-prefix patterns in `match`.
- Labelled breaks.
- Loops as expressions.

*Design notes: ADR-0105, ADR-0109, ADR-0116, ADR-0120, ADR-0163, ADR-0267.*
