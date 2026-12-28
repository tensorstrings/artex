# Bindings

Three forms introduce or change a name: `let`, `var`, and `:=`.

## `let`: single assignment

`let name = expr` binds a name for the rest of the enclosing block. A `let` binding never
changes. Annotate with `let name: T = expr` (see [types](types.md) for what is enforced).

A later `let` of the same name **shadows** the earlier one; it creates a new binding, it
does not modify the old.

## `var` and `:=`: rebindable locals

`var name := expr` declares a local that may be rebound; `name := expr` rebinds it. The two
marks mean one thing each: `=` defines, `:=` updates. `:=` is a statement, not an
expression, and it only works on a name introduced with `var`.

- `var x: T := expr` declares a **typed** rebindable: the initializer is checked against `T`
  exactly like `let x: T = expr` (including the run-time check of a `Dyn` value), and so is
  every later `x := ..`, inside loops too. `var xs: List[Raw] := list()` is the way to start an
  empty typed list.
- `var x = 1` and `var x: T = 1` are errors: `var` declares with `:=` (`AX0018`).
- `let x = 1` followed by `x := 2` is an error: a `let` is single-assignment forever.
- A lambda may not capture a `var` (`AX0021`); copy it into a `let` first.
- An assignment inside a `with H { }` or `try { }` block to a `var` from outside counts when the block
  ends. If the block is abandoned, the `var` keeps its earlier value
  ([effects](effects.md#assigning-in-a-with-or-try-block)).
- You cannot assign to a field (`p.x := 5` is an error) or an index. Build a new value, or
  use `set(xs, i, v)` on a list.

## Constants

`let NAME = value` outside any function declares a constant. Its name starts with a capital letter.

```artex
// constants are worked out by the compiler: a use costs nothing at run time.
let PAGE = 4096
let POOL = PAGE * COUNT          // the order of the declarations does not matter
pub let COUNT: i64 = 16
let TINY = 1e-7
let BANNER = "pool of ${COUNT} pages"

fn kind(n: i64) -> Str { match n { PAGE => "page", POOL => "pool", _ => "other" } }
fn slot(i: i64 where 0 <= i && i < COUNT) -> i64 { i * PAGE }

fn main() -> i64 {
    print("${BANNER}: ${POOL} bytes, ${kind(65536)}")
    print(slot(3))
    0
}
```

*Snippet: `snippets/bindings_3.ax`*

```
pool of 16 pages: 65536 bytes, pool
12288
```

- The value is built from literals, operators, `if`, `${..}`, other constants and
  [calls](#constants-that-call-a-function), and is an `i64`, `f64`, `Bool` or `Str`. For a list or a dict write a
  function: `fn primes() -> List[i64] { [2, 3, 5] }`.
- A constant works wherever its literal does: in patterns, `where` clauses and lengths such as
  `Vec[f32, SIZE]`.
- `pub let` exports it: `use config::{PAGE}` or `config::PAGE` ([modules](modules.md)).
- Any broken rule is `AX0036`.

### Constants that call a function

A constant may call a function that is declared `pure`. The call runs while the program is compiled, and the
constant is its result.

```artex
// a constant may call a `pure fn`: it runs while the program is compiled.
pure fn hash(s: Str, i: i64, h: i64) -> i64 {
    if i >= len(s) { h } else { hash(s, i + 1, (h * 31 + ord(char_at(s, i))) % 1000003) }
}
let STOP = hash("stop", 0, 7)
let SEED = STOP % 100 + 1
let RATIO = sqrt(5.0) / 2.0 + 0.5

fn main() -> i64 {
    print("${STOP} ${SEED} ${RATIO}")
    print(match hash("stop", 0, 7) { STOP => "stop", _ => "other" })
    0
}
```

*Snippet: `snippets/bindings_4.ax`*

```
5611 12 1.618033988749895
stop
```

- The function must be a `pure fn` ([verification](verification.md)): no input, no output, no effects. It may
  use lists, dicts, structs, loops and strings on the way. Only the result must be a number, a `Bool` or a `Str`.
- The value is the one the program would have computed. `ax expand f.ax` shows it.
- Where the program would have died, compiling fails with the same message:

```artex
pure fn weekday(n: i64) -> Str {
    let names = ["mon", "tue", "wed"]
    names[n]
}
let FIRST = weekday(3)

fn main() -> i64 {
    print(FIRST)
    0
}
```

*Snippet: `snippets/bindings_5_err.ax`*

```
error[AX0036]: the constant `FIRST`: index 3 out of bounds for a list of length 3 - get_or(xs, i, default) is the total form (ADR-0154 F2)
 --> docs/reference/snippets/bindings_5_err.ax:5:5
  |
5 | let FIRST = weekday(3)
  |     ^
note: it happens here, docs/reference/snippets/bindings_5_err.ax:3:10: names[n]
```

- One constant may take 2000000 steps, and its calls may nest 10000 deep. A step is a call, a turn of a loop, an
  element of a list or 16 bytes of text that an operation makes or compares. Steps are counted, so the same
  program always compiles or never does. The most a constant can cost is about a quarter of a second.
- A result that no literal can write is an error: infinity, NaN, and -4611686018427387904.

## Blocks

A block `{ ... }` is an expression: its value is its last expression. A `let` inside a
block is visible only inside it.

```artex
fn main() -> i64 {
    let x = 10              // single assignment
    let y = x * 2
    var total := 0          // a rebindable local
    total := total + x
    total := total + y
    print(total)
    // shadowing: a new `let` of the same name hides the old one
    let x = x + 1
    print(x)
    // a block is an expression; its last expression is its value
    let z = {
        let a = 3
        a * a
    }
    print(z)
    0
}
```

*Snippet: `snippets/bindings_1.ax`*

Output:

```
30
11
9
```

```artex
// Expected to FAIL `ax check`: a `let` binding cannot be rebound with `:=`.
fn main() -> i64 {
    let x = 1
    x := 2
    print(x)
    0
}
```

*Snippet: `snippets/bindings_2_err.ax`*

`ax check` output:

```
error[AX0018]: cannot rebind `x`: it was bound with `let` (single-assignment forever) — declare it `var x := ...` to make it rebindable
 --> docs/reference/snippets/bindings_2_err.ax:4:5
  |
4 |     x := 2
  |     ^
```

## Tuples and structs

A tuple destructures in a `let`: `let (a, b) = pair`. So does a struct, by field name:
`let Point(x, y) = p`. An enum value is taken apart with `match` or `if let`. See
[data](data.md).

## Not yet available

- Destructuring `let` for enums.
- Assignment to fields and indices with `:=`.
- Constant lists and dicts: write a function with no parameters.

*Design notes: ADR-0226 and ADR-0244 (constants), ADR-0116 (rebindable locals and loops), ADR-0210 (assignment in a `with` block).*
