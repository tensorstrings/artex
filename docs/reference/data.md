# Data: structs, enums and patterns

## Structs (records)

```
struct Point {
    x: i64,
    y: i64,
}
```

A struct is built with its name and **named** fields, in any order, using parentheses:
`Point(x: 3, y: 4)`. Positional construction `Point(3, 4)` also works but named
construction cannot silently swap two fields of the same type. Every field is required; a
missing or unknown field is `AX0015`. Fields are read with `p.x`, on a variable or directly
on a call result (`flip(p).x`). Printing a struct shows `Point(3, 4)`.

Structs are immutable by convention: there is no field assignment and no "update" syntax
(`P { x: 5, ..p }` is a parse error). Build a new value:
`Point(x: 5, y: p.y)`.

`==` on structs is structural: same type and equal fields.

```artex
struct Point {
    x: i64,
    y: i64,
}

fn flip(p: Point) -> Point {
    Point(x: p.y, y: p.x)
}

fn main() -> i64 {
    let p = Point(x: 3, y: 4)
    print(p)
    print(p.x + p.y)
    print(flip(p))
    // positional construction also works
    let q = Point(1, 2)
    print(q.y)
    // structural equality
    print(Point(x: 1, y: 2) == q)
    0
}
```

*Snippet: `snippets/data_1.ax`*

Output:

```
Point(3, 4)
7
Point(4, 3)
2
true
```

Structs cannot be taken apart with a pattern. `match p { P(a, b) => ... }` is rejected
(`AX0005`, "ill-typed match"); read the fields instead.

```artex
// Expected to FAIL `ax check`: a struct has no pattern form and `P(a, b)` is
// rejected as a match pattern; read fields with `p.x` instead.
struct P {
    x: i64,
    y: i64,
}

fn main() -> i64 {
    let p = P(x: 1, y: 2)
    let r = match p {
        P(a, b) => a + b,
    }
    print(r)
    0
}
```

*Snippet: `snippets/data_3_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: ill-typed match — the arms' body types do not agree, or a pattern is unsound for the scrutinee
  --> docs/reference/snippets/data_3_err.ax:10:19
   |
10 |     let r = match p {
   |                   ^
```

## Enums

An enum is a sum type. Variants are `UpperCamel`, either nullary (`Dot`) or carrying
positional payloads (`Circle(i64)`, `Rect(i64, i64)`). An enum may refer to itself
(`Cons(Shape, Shapes)`) and may take type parameters (`enum Maybe[T] { Nothing, Just(T) }`).
Variants are used bare (`Circle(2)`, not `Shape::Circle(2)`), so two enums in one program
must not reuse a variant name.

`match` takes an enum apart. Sub-patterns nest, `_` ignores a value, and a binder names a
payload. The checker enforces that every variant is covered (see [control](control.md)).

```artex
enum Shape {
    Dot,
    Circle(i64),
    Rect(i64, i64),
}

enum Shapes {
    Nil,
    Cons(Shape, Shapes),
}

fn area(s: Shape) -> i64 {
    match s {
        Dot => 0,
        Circle(r) => 3 * r * r,
        Rect(w, h) => w * h,
    }
}

// nested patterns, wildcards and a fall-through arm
fn first_circle(ss: Shapes) -> i64 {
    match ss {
        Cons(Circle(r), _) => r,
        Cons(_, rest) => first_circle(rest),
        Nil => 0,
    }
}

fn main() -> i64 {
    print(area(Dot))
    print(area(Circle(2)))
    print(area(Rect(3, 4)))
    print(first_circle(Cons(Rect(1, 1), Cons(Circle(9), Nil))))
    if let Circle(r) = Circle(5) { print(r) } else { print(-1) }
    0
}
```

*Snippet: `snippets/data_2.ax`*

Output:

```
0
12
12
9
5
```

## Patterns in one place

| Where | Patterns allowed |
|---|---|
| `match` arm | literals, `_`, binders, `p1 \| p2`, `x if guard`, enum constructors (nested) |
| `if let P = e { } else { }` | one pattern, same forms |
| `let (a, b) = t` | tuples only |

String literals work as patterns (`match s { "a" => 1, _ => 0 }`), including inside
constructors (`Err("divide by zero") =>`). A Bool scrutinee matches `true` and `false`.

## Out of range, missing, and the total forms

Reading a position or key that is not there **dies** with a named message, positioned at the
read when the position is known. It does not answer `0`.

```artex
// A list index past the end dies named. `get(xs, i)` and `xs[i]` behave alike.
fn main() -> i64 {
    let xs = [1, 2, 3]
    print(xs[2])
    print(xs[7])
    0
}
```

*Snippet: `snippets/data_4_die.ax`*

`ax run` output (exit status 1):

```
3
error: index 7 out of bounds for a list of length 3 - get_or(xs, i, default) is the total form (ADR-0154 F2)
 --> docs/reference/snippets/data_4_die.ax:5:13
  |
5 |     print(xs[7])
  |             ^
```

`get(xs, 7)` dies the same way. A missing dict key:

```artex
// A dict key that is not present dies named.
fn main() -> i64 {
    let d = dict()
    insert(d, "a", 1)
    print(get(d, "a"))
    print(get(d, "b"))
    0
}
```

*Snippet: `snippets/data_5_die.ax`*

`ax run` output:

```
1
error: key "b" is not in the dict - has(d, k) / get_or(d, k, default) are the total forms (ADR-0154 F2)
 --> docs/reference/snippets/data_5_die.ax:6:11
  |
6 |     print(get(d, "b"))
  |           ^
```

A string index past the end dies too, while a **slice** clamps to the string (`"abc"[1:10]`
is `"bc"`). `get` does not read a string (use `s[i]`), and a slice takes only a string or a list: a
`Dyn` value of the wrong kind ends the program at that place.

```artex
// String and tuple indexes die when out of range; slices clamp instead.
fn main() -> i64 {
    let s = "abc"
    print(s[1:10])
    print(s[5])
    0
}
```

*Snippet: `snippets/data_6_die.ax`*

`ax run` output:

```
bc
error: index 5 out of bounds for a Str of length 3 - get_or(s, i, default) is the total form (ADR-0154 F2)
 --> docs/reference/snippets/data_6_die.ax:5:12
  |
5 |     print(s[5])
  |            ^
```

A constant tuple index past the arity (`t.5` on a pair) is an `ax check` error. When the
arity is only known at run time, the value is checked where it meets the declared tuple type,
so a pair passed for `(i64, i64, i64)` stops at the call, before `t.2` runs:

```artex
// A tuple index past the end of a value whose arity is only known at run time dies named.
fn third(t: (i64, i64, i64)) -> i64 {
    t.2
}
fn main() -> i64 {
    let ys = [(1, 2, 3), (1, 2)]
    print(third(get(ys, 1)))
    0
}
```

*Snippet: `snippets/data_7_die.ax`*

`ax run` output:

```
error: type mismatch at the dynamic-to-typed boundary: argument 1 of `third` expects `(i64,i64,i64)`, but the Dyn value is a tuple (ADR-0159)
 --> docs/reference/snippets/data_7_die.ax:7:17
  |
7 |     print(third(get(ys, 1)))
  |                 ^
```

The message says "a tuple" without the arity it found. Writing the parameter untyped does not
get past this: `t.2` on a `Dyn` receiver is refused by `ax check` (the receiver's type is
unknown).

A dict key must be a `Str`; `insert`, `has` and `get` refuse any other kind (`std::hashdict`,
[stdlib](stdlib.md), is the dict for other keys). A Bool is a fine dict value, and prints as
`true`/`false` when read back (ADR-0172). A set (`std::set`) is a dict, so its elements are `Str` too:

```artex
// A dict key must be a Str; any other key kind dies named.
fn main() -> i64 {
    let d = dict()
    insert(d, 1, "one")
    0
}
```

*Snippet: `snippets/data_9_die.ax`*

`ax run` output:

```
error: dict key must be a Str - a non-string key has no dict identity, `insert`/`has`/`get` refuse it named (ADR-0152)
 --> docs/reference/snippets/data_9_die.ax:4:5
  |
4 |     insert(d, 1, "one")
  |     ^
```

The **total forms** never die: `get_or(xs_or_d, key_or_index, default)` for lists and dicts,
`has(d, k)` for membership, and `get_opt(xs, i)` from `std::list`, which answers an `Option`.

```artex
// The total forms: get_or, has and std::list::get_opt never die.
use std::list::{get_opt}

fn main() -> i64 {
    let xs = [10, 20, 30]
    print(get_or(xs, 7, -1))
    print(get_or(xs, 1, -1))
    print(get_opt(xs, 7))
    print(get_opt(xs, 0))
    let d = dict()
    insert(d, "a", 1)
    print(get_or(d, "zzz", 0))
    print(has(d, "a"))
    print(has(d, "zzz"))
    0
}
```

*Snippet: `snippets/data_8.ax`*

Output:

```
-1
20
None
Some(10)
0
true
false
```

## Field access and update

`value.field` reads a struct field and `t.0` a tuple slot. There is no in-place update. For a
changed copy write the constructor again. A dict or list is updated with `insert` or `set`,
which mutate in place ([types](types.md)).

The receiver's type is whatever `ax check` knows about it, from any source: a parameter or
`let`, a call's declared result, an element read out of a declared container
(`ps[i].amount`, `get(ps, i).amount`, `for p in ps { p.amount }` with `ps: List[Posting]`, a
`Dict[Str, Posting]` value), a field whose declared type is a struct or container
(`ledger.txns[i].postings[j].amount`), a tuple slot, or a payload bound by `match` or by a
`try .. handle E(e)` arm (which takes the operation's declared parameter type). A wrong field
name on such a receiver is a check error with a suggestion.

A receiver whose type is not known (an unannotated parameter, a `Dyn` value) is read
**dynamically**: the field is looked up by name in the value's own struct when the program runs,
on both tiers. A value without that field, or one that is not a struct, stops the program with
a named, positioned error. A bare type parameter `T` has no fields (a check error).

```artex
// A field read on an unannotated parameter is resolved when the program runs.
struct P {
    a: i64,
}

struct Q {
    a: i64,
    b: i64,
}

fn get_a(r) {
    r.a
}

fn main() -> i64 {
    print(get_a(P(a: 1)))
    print(get_a(Q(a: 2, b: 3)))
    0
}
```

*Snippet: `snippets/data_10.ax`*

Output:

```
1
2
```

A value without the field stops the program: `get_a(5)` prints
`` error: dynamic field read `.a` failed: the receiver has no field `a` — the value is an i64 (ADR-0159) ``
with the position of `r.a`, and exits 1.

## Option and Result

The standard library defines `Option[T]` (`Some(v)` or `None`) and `Result[T, E]`
(`Ok(v)` or `Err(e)`) as ordinary enums; see [stdlib](stdlib.md).

## Not yet available

- Struct patterns, struct update syntax, enum variants with named fields.
- Field and index assignment.
- Pattern ranges and string-prefix patterns.
- Deriving ordering for compound values.

*Design notes: ADR-0112 (named construction), ADR-0151 (structural equality).*
