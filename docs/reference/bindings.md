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

- The value is built from literals, operators, `if`, `${..}` and other constants, and is an `i64`, `f64`, `Bool`
  or `Str`. For a list, a dict or a call write a function: `fn primes() -> List[i64] { [2, 3, 5] }`.
- A constant works wherever its literal does: in patterns, `where` clauses and lengths such as
  `Vec[f32, SIZE]`.
- `pub let` exports it: `use config::{PAGE}` or `config::PAGE` ([modules](modules.md)).
- Any broken rule is `AX0036`.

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
- A constant keyword: a named constant is a function with no parameters
  (`fn limit() -> i64 { 100 }`).

*Design notes: ADR-0116 (rebindable locals and loops), ADR-0210 (assignment in a `with` block).*
