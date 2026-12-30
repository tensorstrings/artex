# Artex syntax cheat sheet

Each row was checked with `scripts/ax check` (and run where it matters) at `e65c34a`. "Error" means
`ax check` refuses it; the code is in brackets.

## Bindings and statements

| You might write | Write in Artex | Notes |
|---|---|---|
| `let x = 1;` | `let x = 1` | `;` is a lex error [AX0001]. One statement per line. |
| `let mut x = 1` / `x = 2` | `var x := 1` then `x := 2` | `x = 2` is a parse error [AX0002]; `var x = 1` is [AX0018]. |
| `x += 1` | `x := x + 1` | no compound assignment [AX0002] |
| `const N = 10` | `let LIMIT = 10` at the top level | a capital first letter; a number, `Bool` or `Str` |
| `let x: i64 = 5` | same | typed `let` is checked |
| `var xs: List[Str] = []` | `var xs: List[Str] := list()` | typed `var`; every later `:=` is checked |
| `let (a, b) = pair` | same | also `let P(x, y) = p`, by field name; of enums only one with a single variant |
| `return x` | same | to leave early; the last expression is the result anyway |
| a block ending in `let y = ..` | add the value after it | [AX0002] "a block cannot end with a `let`" |
| `p.x = 5`, `p.x := 5` | `P(x: 5, ..p)` | no field assignment; this makes a changed copy |
| `xs[i] = v` | `set(xs, i, v)` | in place; out of range dies named |

A block `{ ... }` is an expression whose value is its last expression. Write one statement per
line (the compiler's own source sometimes puts two statements on one line separated by two
spaces; do not copy that).

Two lines rule (lexical): a line that starts with `[` or `(` begins a new expression; a line that
starts with a binary operator (`-`, `+`, `&&`) continues the previous line. **So a block whose
last line is a negative literal must write it `(-1)` or `0 - 1`:** after `print(m)`, a line `-1`
means `print(m) - 1`, which passes `ax check` and dies at run time ("arithmetic on a non-numeric
value"). `f(x)(y)` calls the
result of `f(x)`; `f(x) (y)` with a space is two expressions.

## Literals and strings

| Form | Example | Notes |
|---|---|---|
| integers | `42`, `1_000_000`, `0xFF`, `0b1010` | 63-bit: max `4611686018427387903` [AX0030 beyond] |
| floats | `2.5`, `-0.75`, `1e-7` | a literal with a `.` or an exponent |
| strings | `"text"`, `"a\tb\n"`, `"\x41"` | double quotes only; `'x'` is [AX0001] |
| interpolation | `"n=${n + 1} xs=${xs}"` | `{n}` without `$` is literal text |
| Bool | `true`, `false` | prints `true`/`false` |
| list | `[1, 2, 3]`, `list()`, `[x * 2 for x in xs if x > 0]` | |
| dict | `{"a": 1}`, `dict()`, `insert(d, k, v)` | literal keys are strings; `{}` is an empty block |
| tuple | `(1, "a")`, `t.0` | |
| none / null | `None` (an `Option`) | `null` is [AX0003] |

`"n=" + 3` is a type error (`Str + Int`): interpolate instead, `"n=${3}"`, or `int_to_str(3)`.

## Functions and lambdas

```artex
fn add(a: i64, b: i64) -> i64 {
    a + b
}

fn apply_twice(f: (i64) -> i64, x: i64) -> i64 {
    f(f(x))
}

fn make_adder(n: i64) -> (i64) -> i64 {
    fn(x) => x + n
}
```

| You might write | Write in Artex |
|---|---|
| `\|x\| x + 1`, `x => x + 1`, `lambda x: x + 1` | `fn(x) => x + 1` |
| multi-line lambda | `fn(x) => {` then one statement per line, then `}` |
| `x.method()` | works when `x` has a static type and a function `method(x: T, ..)` exists: `p.norm()` calls `norm(p)`; `"hello".substr(1, 3)` works. On an untyped or literal receiver it is an error (`[3, 1].len()` is [AX0025]); write `len(xs)`. |
| `xs.map(f).filter(g)` | `xs -> map(f) -> filter(g)` (the pipe puts the left value first) |
| `f(*args)` | not available |
| `def f(x, y=2)`, `f(1, y=3)` | `fn f(x: i64, y: i64 = 2)`, `f(1, y: 3)`; `fn` functions only |
| `opt?` | the same, with `use std::option::{unwrap}`; performs `opt_fail` on `None`/`Err`, does not return |

Calling a function stored in a field: `(r.f)(x)`; `r.f(x)` is method syntax.

## Control flow

```artex
fn sign(n: i64) -> i64 {
    if n < 0 { -1 } else if n == 0 { 0 } else { 1 }
}

fn size(n: i64) -> Str {
    match n {
        0 => "zero",
        1 | 2 => "small",
        k if k < 10 => "medium",
        _ => "large",
    }
}
```

- `if` needs no parentheses (they are allowed). As a value it needs `else` [AX0000].
- `match` arms are `pattern => expr,`. Patterns: literals (int, string, Bool), `_`, a binder,
  `a | b`, `x if guard`, enum constructors (nested),
  structs `P(x: 0, y, ..)` (`y` is the field `y`, `..` ignores the rest). No ranges.
- `if let Some(x) = opt { .. } else { .. }` matches one pattern.
- A `match` on an enum must cover every variant [AX0005]. A `match` on an integer or string with
  no matching arm dies at run time: end it with `_ =>`.
- Comparisons do not chain: `0 < a < 2` is an error; write `0 < a && a < 2`.
- `for i in 0..n { }` (n excluded), `for i in 0..=n { }`, `for x in xs { }`, `while c { }`,
  `break`, `continue`. No `loop`, no labels, no `break value`. Ranges exist only in `for`.
- `for (a, b) in pairs { }` and `for P(x, y) in ps { }` take the element apart.
- `for i in range(10)` is [AX0004] (`range` is not a function); `std::list::range_list(a, b)`
  builds a list.

## Data

```artex
struct Point {
    x: i64,
    y: i64,
}

enum Shape {
    Dot,
    Circle(i64),
    Rect(i64, i64),
}

fn area(s: Shape) -> i64 {
    match s {
        Dot => 0,
        Circle(r) => 3 * r * r,
        Rect(w, h) => w * h,
    }
}
```

- Build: `Point(x: 1, y: 2)` (all fields required [AX0015]); positional `Point(1, 2)` also works.
- A variant's fields can have names, `Box(w: i64, h: i64)`: build `Box(h: 3, w: 2)`, match `Box(h: x, ..)`.
  A pattern without `field:` or `..` goes by position: `Box(a, b)`. No `s.w` on an enum's value.
- Read: `p.x`, also on an element of a typed list (`ps[i].x`, `for p in ps { p.x }`).
- `==` on structs, enums, lists is structural. `<`/`>` order numbers with numbers and strings with
  strings (byte by byte, so `"B" < "a"`); `<` on two lists or structs dies at run time.
- Generic data: `struct Box[T] { v: T }`, `enum Maybe[T] { Nothing, Just(T) }`.
- Two enums in one program must not share a variant name (variants are used bare).

## Collections

| Operation | Form |
|---|---|
| length | `len(xs)`, `len(s)` (bytes), `len(keys(d))` |
| read | `xs[i]`, `get(xs, i)`, `get(d, "k")` (die if absent); `get_or(xs, i, dflt)`, `get_or(d, "k", dflt)` (total); `has(d, "k")` |
| write | `push(xs, v)` (returns the same list), `set(xs, i, v)`, `insert(d, "k", v)` |
| iterate a dict | `for k in keys(d) { .. get(d, k) .. }` (keys come sorted) |
| copy | `std::list::append(xs, [])`, `dict_copy(d)` |
| slice | `s[a:b]` on strings (clamped) |
| print | `print(xs)` shows `[1, 2]`; a dict prints `{N keys}`: print `keys(d)` or `std::dict::to_list(d)` |

## Effects

```artex
effect Fail {
    fail(msg: Str) -> Never
}

fn parse_pos(s: Str) -> i64 performs fail {
    let n = str_to_int(s)
    if n <= 0 { fail("not positive: ${s}") } else { n }
}

fn main() -> i64 {
    let v = try { parse_pos("x") } handle Fail(m) => {
        print(m)
        (-1)
    }
    print(v)
    0
}
```

- Declare the operations a function performs: `performs fail` (operation names, comma
  separated). It is optional: without it the compiler works the row out for the callers. An empty `performs` means
  "performs nothing".
- `handle` names the **effect** (`Fail`), not the operation. (The `AX0010` help line says
  `handle fail(..)`: that is wrong; use the effect name.)
- More in [`effects.md`](effects.md).

## Interfaces

```artex
structure Show2 { text(a: T) -> Str }
instance Show2[i64] { text(a) = "${a}" }
instance[T: Show2] Show2[List[T]] { text(xs) = "${len(xs)} items" }
fn describe[T: Show2](x: T) -> Str { "<${x.text()}>" }
```

An operation is called as a method, `x.text()`, never as `text(x)`; the type of `x` must be known (a
`Dyn` meets no bound). `[T: A + B]`, `structure B: A { .. }`, defaults `op(a: T) -> R = expr`, and
`T.op()` exist. Ready-made ones (`Eq`, `Ord`, `Show`, `Hash`, `sort`, `max_of`) are in `std::generic`.

## Macros

`macro unless(c, body) = if !c { body } else { 0 }`, called as `unless(done, step())`. An argument is a whole
expression and runs where its parameter stands: never, once or many times. Names of the macro and of the caller
never mix. Use a function unless an argument must not run, must run repeatedly or is a `var` to assign to.
`ax expand f.ax` prints the result.

## Constants

`let LIMIT = 10` at the top level. A constant may call a `pure fn`: `let SEED = hash("a")` runs while the program is
compiled (at most 2000000 steps) and must give an `i64`, `f64`, `Bool` or `Str`.

## Things that do not exist

`loop`, `break value`, labelled breaks, field or index assignment,
compound assignment, semicolons, character literals, `null`,
exceptions (use effects), classes, inheritance, variadic arguments, string formatting functions (use `${}`), threads.
