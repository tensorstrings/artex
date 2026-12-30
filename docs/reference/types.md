# Types

Artex sits on a gradient between dynamic and typed code. You can write a whole program
with no annotations, or annotate every function. This page lists the types that exist and
says which annotations the compiler enforces today.

## Numbers

### `i64`: a 63-bit tagged fixnum

The integer type is named `i64`, but **today it is a 63-bit tagged fixnum**, not a full
64-bit integer. One bit of every integer is used as a tag. The consequences:

- The largest integer is 4611686018427387903 (2^62 - 1) and the smallest is
  -4611686018427387904 (-2^62).
- A literal outside that range is a compile error (`AX0030`).
- **Arithmetic that leaves the range dies** with a named, positioned error. It does not wrap.
  This holds for `+`, `-`, `*`, unary minus and `abs` of the most negative value, on both the
  native and the interpreter tier.
- `wrapping_add`, `wrapping_sub` and `wrapping_mul` are the deliberate way to wrap: they
  compute modulo 2^63 over the same range.
- `/` truncates toward zero, `%` is the matching remainder (`-7 / 2` is `-3`,
  `-7 % 3` is `-1`).
- `&`, `|`, `^`, `~`, `<<` and `>>` work on the 63 bits. `<<` lets bits fall off and never overflows. A shift by a number outside
  0..62 dies ([operators](lexical.md#operators)).
- **Division or remainder by zero dies** with a named, positioned error.

```artex
// Integer overflow dies with a named, positioned error; it does not wrap.
fn main() -> i64 {
    let top = 4611686018427387903      // 2^62 - 1, the largest i64
    print(top)
    print(top + 1)
    0
}
```

*Snippet: `snippets/types_6_die.ax`*

`ax run` output (the first line is the `print` before the failing operation; the process
exits with status 1):

```
4611686018427387903
error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)
 --> docs/reference/snippets/types_6_die.ax:5:11
  |
5 |     print(top + 1)
  |           ^
```

```artex
// wrapping_add, wrapping_sub and wrapping_mul wrap on purpose.
fn main() -> i64 {
    let top = 4611686018427387903
    print(wrapping_add(top, 1))
    print(wrapping_add(top, 2) == 0 - top)
    print(wrapping_sub(0 - top, 3))
    print(wrapping_mul(top, 2))
    0
}
```

*Snippet: `snippets/types_7.ax`*

Output:

```
-4611686018427387904
true
4611686018427387902
-2
```

Division and remainder by zero:

```artex
// Division by zero dies named.
fn main() -> i64 {
    let n = 0
    print(10 / 2)
    print(10 / n)
    0
}
```

*Snippet: `snippets/types_8_die.ax`*

`ax run` output:

```
5
error: integer division by zero in `/` (ADR-0154)
 --> docs/reference/snippets/types_8_die.ax:5:11
  |
5 |     print(10 / n)
  |           ^
```

```artex
// So does remainder by zero.
fn main() -> i64 {
    let n = 0
    print(10 % 4)
    print(10 % n)
    0
}
```

*Snippet: `snippets/types_9_die.ax`*

`ax run` output:

```
2
error: integer division by zero in `%` (ADR-0154)
 --> docs/reference/snippets/types_9_die.ax:5:11
  |
5 |     print(10 % n)
  |           ^
```

### Narrow integers

`u8`, `i8`, `u16`, `i16`, `u32` and `i32` name a range. A value of one is an ordinary `i64` when
the program runs, and arithmetic on it is `i64` arithmetic, so `(a + b) / 2` with two `u8`
operands does not overflow at 255. The range is checked where a value enters a place declared
with the narrow type: a parameter, a declared result, a typed `let` or `var` (every assignment),
a struct field or enum payload, an element of a declared `List[u8]` or `Dict[K, u8]`, an effect
operation's argument, and `x as u8`. A value outside it stops the program with a named,
positioned message, the same on both tiers:

```artex
// A computed value outside a narrow type's range stops the program.
fn add8(a: u8, b: u8) -> u8 {
    a + b
}

fn main() -> i64 {
    print(add8(200, 55))
    print(add8(200, 100))
    0
}
```

*Snippet: `snippets/types_23_die.ax`*

`ax run` output:

```
255
error: integer out of range: the return value of `add8` expects `u8` (0..255), but the value is 300 (ADR-0154)
 --> docs/reference/snippets/types_23_die.ax:3:5
  |
3 |     a + b
  |     ^
```

- An out-of-range literal in a typed `let` or a call argument is a compile error (`AX0005`).
- There are no narrow wrapping operations. Reduce the value yourself: `(a + b) % 256`.
- Passing a narrow value where the range is contained (`u8` to `i32`) costs nothing; an `i64`
  result entering a narrow place costs a compare.
- Not checked: a component of a declared tuple (`-> (u8, u8)`), a type argument of a generic
  type (`Option[u8]`), and the result of an effect operation declared `-> u8`. Each is checked when
  it next enters a place declared narrow.

### `f64` and `f32`

A literal containing `.` is an `f64` (IEEE 754 double). `+ - * /` and the comparisons work
on floats. `itof(n)` converts an integer to a float; `ftoi(x)` truncates toward zero.
`f32` exists as an element type of vectors and matrices (see [stdlib](stdlib.md)); scalar
arithmetic is on `f64`.

Mixing is lenient in arithmetic and ordering (`1 + 2.0` is `3.0`, `1 < 2.5` is true) but an
integer never `==` a float: `2 == 2.0` is false. `-x` of a float turns its sign, so `-x` of `0.0` is `-0.0`, while `0 - x` is
`0.0`. An annotation `let f: f64 = 1` is rejected.
Float division by zero follows IEEE (`1.0 / 0.0` prints `inf`).

```artex
fn main() -> i64 {
    let a: i64 = 7
    let b: f64 = 2.0
    print(a / 2)              // integer division truncates
    print(a % 4)              // remainder
    print(b / 4.0)            // float division
    print(itof(a) / 2.0)      // explicit i64 -> f64
    print(ftoi(7.9))          // f64 -> i64 truncates toward zero
    print(1.0 < 2.0)          // comparisons give Bool
    print(sqrt(16))           // math builtins accept either kind
    print(max(3, 9))
    0
}
```

*Snippet: `snippets/types_1.ax`*

Output:

```
3
3
0.5
3.5
7
true
4.0
9
```

### Math builtins

`sqrt cbrt exp log log2 log10 pow sin cos tan asin acos atan atan2 sinh cosh tanh floor
ceil round trunc hypot` accept an integer or a float and return a float. `abs`, `min`,
`max` and `clamp` keep an integer an integer and widen to float if either side is a float.

## Bool

`Bool` has the values `true` and `false`. Comparisons (`== != < > <= >=`) produce Bools;
`&&`, `||` and `!` take Bools and produce a Bool. `if` and `while` conditions and match
guards must be Bools. `has(c, k)` and the float predicates `flt`, `fle`, `feq` answer a Bool.
When the program runs, a Bool is its own value, `true` or `false`, on both tiers: it is not an
integer. A `Dyn` value used as an `if`/`while` condition, a match guard, or an operand of `!`,
`&&` or `||` is checked to be a Bool (the
[`Dyn` boundary](#checks-where-a-dyn-value-meets-a-declared-type)): a `Dyn` integer (including
`0` and `1`), string, list or float stops the program with a named error, on both tiers.

`Bool` is its own type at check time, not a number:

- `true + 3`, `-b` and ordering on Bools (`true < false`) are type errors (`AX0005`);
  compare Bools with `==` and `!=`.
- `if 5 { .. }`, `while n { .. }` with `n: i64`, `!n` and `n && b` are type errors.
- A Bool where an `i64` is declared, or an integer where a `Bool` is declared (parameters,
  typed `let`s, returns, struct fields), is a type error. `Dyn` stays compatible with both.
- A `true`/`false` pattern needs a Bool scrutinee; an integer pattern cannot match a Bool.

The conversions are explicit: `n != 0` turns an integer into a Bool, and `bool_to_int(b)`
turns a Bool into `1` or `0`. `bool_to_int` is the only way from a Bool to a number.

A Bool prints as `true` or `false` wherever it appears: `print(b)`, `to_str(b)`, `${b}`, inside
a list (`print([true])` shows `[true]`), a tuple, a struct field or an enum payload printed
whole (`print(Some(false))` shows `Some(false)`), after passing through `Dyn`, and as a generic
`T` instantiated at `Bool`. Through `Dyn`, `true == 1` is `false` (a Bool never equals an
integer), and ordering or arithmetic on a Bool stops the program with a named error, as the
checker refuses the typed forms. A Bool can be a dict value but not a dict key (keys are `Str`,
see [data](data.md)). `isfix(v)` and `is_null(h)` answer a Bool too (ADR-0172).

```artex
// Bool is a type of its own: conversions are explicit, and it prints as true or false.
fn is_even(n: i64) -> Bool {
    n % 2 == 0
}

fn main() -> i64 {
    let b: Bool = is_even(4) && !is_even(3)
    print(b)
    let n = 7
    print(n != 0)              // i64 -> Bool
    print(bool_to_int(b) + 1)  // Bool -> i64
    print(match b { true => "yes", false => "no" })
    0
}
```

*Snippet: `snippets/types_18.ax`*

Output:

```
true
true
2
yes
```

```artex
// Arithmetic on a Bool is a type error.
fn main() -> i64 {
    let flag = 3 > 2
    print(flag + 1)
    0
}
```

*Snippet: `snippets/types_19_err.ax`*

```
error[AX0005]: type error in `main`: Bool + Int
 --> docs/reference/snippets/types_19_err.ax:4:11
  |
4 |     print(flag + 1)
  |           ^
```

## `Str`: bytes

A `Str` is an immutable sequence of **bytes**. It is usually UTF-8 text, but nothing keeps it
valid:

- `len(s)` is the byte length (`len("héllo")` is 6).
- `s[i]` is the one-byte `Str` at byte `i`; `s[a:b]` is the half-open byte slice, clamped
  to the string. Cutting through a multi-byte character yields invalid UTF-8.
- `ord(s[i])` is the byte value; `chr(n)` makes a one-byte string.
- `==` compares by content. `+` and `concat` join two strings.
- Case mapping in `std::str` is ASCII only.

## `Dyn`

`ax check` and `ax verify` resolve names inside type arguments, tuples and
function types. This covers named function signatures, struct fields, enum
payloads, aliases, and typed locals and lambda parameters in function bodies.
For example, `fn f(xs: List[Strng]) { xs }` reports `AX0005` at `Strng`.
Use `List[Str]` for strings or `List[Dyn]` for intentionally dynamic elements.
Type parameters are scoped to their declaration. A type declared later in
the same unit is visible. Dimension expressions have their own checks.

Resolving the names in `List[Str]` is separate from inspecting the contents
of a list received through `Dyn`. The runtime boundary check is shallow.

`Dyn` is the dynamic type: a value of any kind. It is the type of untyped list, dict and
tuple contents, of many standard-library parameters, and of anything you leave unannotated.
A `Dyn` value can be passed where a specific type is expected; `ax check` accepts it and the
program checks it when it arrives (see [checks at the `Dyn` boundary](#checks-where-a-dyn-value-meets-a-declared-type)
below). Arithmetic and
ordering on `Dyn` and unannotated values follow the same rules on the native and the
interpreter tier: integers with integers, floats with floats, mixed integer and float
promoted to float (`plus(1, 2.5)` is `3.5`). Strings order with strings (byte by byte).
The result of `+ - * / %` on two `Dyn` values, or on a `Dyn` and an `i64`, is a `Dyn`: it is an
integer, a float or (for two values and `+`) a string, depending on what the operands hold.

Ordering a string against a number (`"a" < 1` through `Dyn` values) stops the program with
``error: `<`/`<=`/`>`/`>=` between a Str and a number is not defined - compare like with like (ADR-0156)``;
with both types known it is a type error (`AX0005`).

```artex
// Arithmetic on unannotated parameters follows the same rules on every tier.
fn plus(x, y) {
    x + y
}

fn main() -> i64 {
    print(plus(1, 2))
    print(plus(2.5, 1.0))
    print(plus(1, 2.5))
    0
}
```

*Snippet: `snippets/types_17.ax`*

Output:

```
3
3.5
3.5
```


## Collections

| Type | Literal / constructor | Notes |
|---|---|---|
| list | `[1, 2, 3]`, `list()` | array-backed, any element kinds; `len`, `get`, `xs[i]`, `push`, `set` |
| dict | `dict()` | keys must be `Str` (any other key kind dies with a named error at run time); `insert`, `get`, `get_or`, `has`, `keys`, `dict_copy` |
| tuple | `(1, "a")` | fixed arity; `t.0`, `t.1`, or `let (a, b) = t` |

Lists and dicts are **mutable and shared**: `push`, `insert` and `set` change the value in
place and a second name for the same list sees the change. `keys(d)` returns the keys in
sorted order. A dict prints as `{N keys}`; use `keys`, `get` and `std::dict::to_list` to
see contents.

```artex
fn main() -> i64 {
    let xs = [10, 20, 30]
    print(len(xs))
    print(get(xs, 1))
    print(xs[2])
    let d = dict()
    insert(d, "one", 1)
    insert(d, "two", 2)
    print(get(d, "two"))
    print(has(d, "three"))
    print(keys(d))
    let t = (1, "two", 3.5)
    print(t.1)
    let (a, b, c) = t
    print(a + len(b))
    print(c)
    0
}
```

*Snippet: `snippets/types_2.ax`*

Output:

```
3
20
30
2
false
[one, two]
two
4
3.5
```

Reading outside a list, string or tuple, or a missing dict key, **dies** with a named,
positioned error ([data](data.md)); `get_or`, `has` and `std::list::get_opt` are the total
forms. A fixed-length array type `Array[i64, 3]` carries its length in
the type, and a constant index past the end is a compile error.

## Structs, enums and records

`struct` and `enum` declare nominal types; see [data](data.md).

## Generics

Types, functions, structs and enums take type parameters in square brackets:
`struct Box[T]`, `enum Maybe[T]`, `fn first[T](xs: List[T]) -> T`. Parameters are inferred at
the call.

```artex
struct Box[T] {
    v: T,
}

enum Maybe[T] {
    Nothing,
    Just(T),
}

fn first[T](xs: List[T]) -> T {
    get(xs, 0)
}

fn unbox[T](b: Box[T]) -> T {
    b.v
}

fn main() -> i64 {
    print(first([4, 5, 6]))
    print(first(["a", "b"]))
    print(unbox(Box(v: 3)))
    match Just(9) {
        Just(n) => print(n),
        Nothing => print(0),
    }
    0
}
```

*Snippet: `snippets/types_5.ax`*

Output:

```
4
a
3
9
```

The `[E]` in `fn twice[E](f: () -> i64 performs E)` is a *row* parameter; see
[effects](effects.md). What a type parameter can do is said
by a bound, `[T: Ord]`; see the next section.

## Interfaces

A `structure` names the operations a type must have. An `instance` gives them for one type. A
bound `[T: S]` lets a generic function use them.

```artex
// what a type must be able to do, and types that can
structure Area {
    area(a: T) -> f64
    label(a: T) -> Str = "area ${a.area()}"       // a default
}
struct Square { side: f64 }
struct Circle { r: f64 }
instance Area[Square] { area(s) = s.side * s.side }
instance Area[Circle] {
    area(c) = 3.0 * c.r * c.r
    label(c) = "round, ${c.area()}"
}
instance[T: Area] Area[List[T]] {                // an instance for every list of such things
    area(xs) = {
        var sum := 0.0
        for x in xs { sum := sum + x.area() }
        sum
    }
}

fn largest[T: Area](xs: List[T]) -> T {
    var best := xs[0]
    for x in xs {
        if best.area() < x.area() { best := x }
    }
    best
}

fn main() -> i64 {
    let squares = [Square(1.0), Square(3.0), Square(2.0)]
    print(largest(squares))
    print(largest(squares).label())
    print(Circle(2.0).label())
    print(squares.area())
    0
}
```

*Snippet: `snippets/types_24.ax`*

Output:

```
Square(3.0)
area 9.0
round, 12.0
14.0
```

- **An operation is a method**: `x.area()`, on any expression whose type is known. An operation
  without a value of the type, `zero() -> T`, is called on the type: `T.zero()`, `i64.zero()`.
  `area(x)` does not find it.
- **An instance** is for a struct, an enum, `i64`, `f64`, `f32`, `Bool`, `Str`, or all lists or dicts
  (`instance[T: Area] Area[List[T]]`), and for generic types of your own in the same way. It has all
  operations that have no default, and no others. A structure has one instance for a type in a
  program; it may be declared in any module. The operations take their types from the structure.
  Not possible: a narrow integer (`u8` is an `i64` when the program runs), a tuple, a function type,
  `Dyn`, the other name of a type, or one kind of list only (`Area[List[i64]]`).
- **A structure can require others**: `structure Ord: Eq { .. }` needs an `Eq` instance for each type
  with `Ord`, and `[T: Ord]` then has the operations of both. `[T: Ord + Show]` requires two.
- **State the type at the call.** With `let xs: List[i64] = ..` the check knows which instance is
  meant. A lambda's parameter takes its type from the call: `map(squares, fn(s) => s.area())`.
- **When the type is not known** (`xs: Dyn`), `ax check` prints a warning and each operation chooses
  its instance by the value it gets, when the program runs. A value that has no instance ends the
  program there. An empty list needs none. If two values of an operation differ in type, the first
  one chooses and the other is an error. `T.zero()` has no value to choose by, so such a call is
  refused. `--native-only` or `AX_NATIVE_ONLY=1` turns the warning into an error.
- **Inside the function** `T` is a type of its own. Only the operations of its bounds are there.
- **At a known type it is as fast as the function written by hand**, for numbers and for small
  structs of numbers. The compiler makes one copy of the function for each combination of types with
  a bound, and writes the body of each small operation in place of its call. A struct that only
  passes values from one operation to the next is not made. An operation that calls itself, or has a
  loop, a lambda, a `match` or a handler, stays a call. So does one that would make the program much
  larger, as with structs nested four deep
  ([ADR-0299](../adr/0299-operations-of-an-instance-are-written-out.md)).
- **Refused**: a function that calls itself with an ever larger type (`f(x)` calling `f([x])`), and
  a function with bounds used as a value: write `fn(x: i64) => f(x)`.
- **Bounds on a `struct` or `enum`** (`struct Heap[T: Ord] { .. }`) are checked where a value is
  made. A function that uses the operations states the bound in its own header.
- **Operators**: `+ - * /` and `==` on a struct or enum use the operations `add`, `sub`, `mul`, `div`
  and `eq` of an instance. A list of a type with its own `eq` needs an instance for lists too
  (`std::generic` has one), or `==` on it is refused.
- **Effects**: an instance may perform effects. Its callers are checked for them.

The library module [`std::generic`](stdlib.md#stdgeneric) has `Eq`, `Ord`, `Show` and `Hash` with
instances for the built-in types, and `sort`, `max_of`, `dedup`, `map` and others on them.

```artex
use std::generic::{sort, map}

struct Card { rank: i64 }

fn main() -> i64 {
    let names: List[Str] = map([Card(2), Card(1)], fn(c) => "card ${c.rank}")
    print(names)
    print(sort([Card(2), Card(1)]))      // Card has no Ord
    0
}
```

*Snippet: `snippets/types_25_err.ax`*

```
error[AX0016]: type error in `main`: no instance of `Ord` for `Card`
 --> docs/reference/snippets/types_25_err.ax:8:11
  |
8 |     print(sort([Card(2), Card(1)]))      // Card has no Ord
  |           ^
help: write one, `instance Ord[Card] { .. }`
```

## What annotations are, and are not, enforced

| Annotation | Enforced today? |
|---|---|
| fn parameter types (`x: i64`, `s: Str`) | Yes at call sites with a known type: `double("five")` is a compile error (`AX0005`) |
| fn return type | Yes: a body of the wrong type is `AX0006` |
| `let x: T = e` for a scalar `T` | Yes: `let a: i64 = "hello"` is `AX0005` |
| `Dyn` | Accepts anything, in either direction; a `Dyn` value reaching a declared type is checked when the program runs (below) |
| `List[T]`, `Dict[K, V]`, function types `(A) -> B` | Yes, when both sides' types are statically known: `let xs: List[i64] = ["a"]`, passing a `List[Str]` for a `List[i64]` parameter, and passing a function of the wrong type are `AX0005`. A `Dyn` element (or `List[Dyn]`) accepts anything. At run time an element read out of a declared `List[T]`/`Dict[K, V]` is checked (below) |
| lambda arity | Yes where the expected function type is known (a parameter of type `(i64) -> i64` given a two-parameter lambda) |
| narrow integers (`u8`, ...) | Yes: `let b: u8 = 300` is `AX0005`, and a computed value out of range stops the program ([above](#narrow-integers)) |
| builtin calls | Yes, the number of arguments and each argument whose type is known: `len([1, 2], 3)` and `len(5)` are `AX0005` |
| `Bool` | Yes: `let b: Bool = 5`, `true + 1`, `if 5 { .. }` and a Bool passed for an `i64` parameter are `AX0005` |
| unannotated parameters and results | Not checked; arithmetic on them follows the dynamic rules (see `Dyn` above) |
| `Array[T, n]`, `Vec`, `Mat` | At check time, including length checks; a `Dyn` value reaching an `Array` type is not checked at run time |
| refinements (`where`) | Parsed and scope-checked by `ax check`; proved only by `ax verify` ([verification](verification.md)) |

```artex
// Dyn accepts anything, and a Dyn value passes where i64 is expected.
fn describe(x: Dyn) -> Str {
    "got ${x}"
}

fn double(n: i64) -> i64 {
    n * 2
}

fn main() -> i64 {
    print(describe(5))
    print(describe("text"))
    let anything: Dyn = 5
    print(double(anything))
    0
}
```

*Snippet: `snippets/types_3.ax`*

Output:

```
got 5
got text
10
```

Annotated lets, typed calls and element types are enforced:

```artex
// Expected to FAIL `ax check`: the element type of List[i64] is enforced.
fn main() -> i64 {
    let xs: List[i64] = ["a", "b"]
    print(xs)
    0
}
```

*Snippet: `snippets/types_10_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: this `let` is annotated `List[i64]` but its initializer has type `List[Str]` — the value must match the declared type (ADR-0149 W1)
 --> docs/reference/snippets/types_10_err.ax:3:13
  |
3 |     let xs: List[i64] = ["a", "b"]
  |             ^
help: a `List`/`Dict`/function type carries its element / signature types — they must reconcile (a `Dyn` element, or `List[Dyn]`, accepts any)
```

```artex
// Expected to FAIL `ax check`: a list of Str passed where List[i64] is declared.
fn total(xs: List[i64]) -> i64 {
    var s := 0
    for x in xs {
        s := s + x
    }
    s
}

fn main() -> i64 {
    print(total(["a", "b"]))
    0
}
```

*Snippet: `snippets/types_11_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: in call to `total`: argument 1 is `List[Str]`, but the declared type is `List[Int]`
  --> docs/reference/snippets/types_11_err.ax:11:11
   |
11 |     print(total(["a", "b"]))
   |           ^
help: the element types are statically known and differ — convert the elements, or declare the parameter `Dyn` / `List[Dyn]` to accept any list
```

The same holds for writes. `push(xs, v)`, `set(xs, i, v)` and `insert(d, k, v)` are check errors
when the container's element type is known, whether declared or inferred from a list literal,
and the type of `v` is known and does not match it:

```artex
// Expected to FAIL `ax check`: an i64 pushed onto a List[Str].
fn main() -> i64 {
    let ys: List[Str] = list()
    push(ys, 3)
    print(len(ys))
    0
}
```

*Snippet: `snippets/types_23_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: `push` writes a value of type `Int` into a `List[Str]` — the value must match the element type `Str` (ADR-0167)
 --> docs/reference/snippets/types_23_err.ax:4:14
  |
4 |     push(ys, 3)
  |              ^
help: convert the value, or declare the container's element type `Dyn` to hold mixed values
```

A `Dyn` value is accepted and checked when the program runs, if the element type was declared. A
list born empty without an annotation (`let xs = list()`), a `List[Dyn]` and a mixed literal
(`[1, "a"]`) have no single element type and accept any value.

```artex
// Expected to FAIL `ax check`: a Dict[Str, i64] holding the wrong value type.
fn main() -> i64 {
    let d: Dict[Str, i64] = dict()
    let e: Dict[Str, Str] = d
    print(len(keys(e)))
    0
}
```

*Snippet: `snippets/types_15_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: this `let` is annotated `Dict[Str,Str]` but its initializer has type `Dict[Str, Int]` — the value must match the declared type (ADR-0149 W1)
 --> docs/reference/snippets/types_15_err.ax:4:12
  |
4 |     let e: Dict[Str, Str] = d
  |            ^
help: a `List`/`Dict`/function type carries its element / signature types — they must reconcile (a `Dyn` element, or `List[Dyn]`, accepts any)
```

A function of the wrong type, a lambda of the wrong arity, an out-of-range literal and a
wrong builtin arity are check errors too. The first two are reported inside a generated copy
of the callee, so the message carries a mangled name (`run$spz$0$inc`) and the position of
the call inside the callee, not in `main`:

```artex
// Expected to FAIL `ax check`: a function of the wrong type passed as an argument.
fn inc(n: i64) -> i64 {
    n + 1
}

fn run(f: (Str) -> i64) -> i64 {
    f("x")
}

fn main() -> i64 {
    print(run(inc))
    0
}
```

*Snippet: `snippets/types_16_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `run$spz$0$inc`: bad call to `inc`: the argument types do not match its parameters
 --> docs/reference/snippets/types_16_err.ax:7:5
  |
7 |     f("x")
  |     ^
```

```artex
// Expected to FAIL `ax check`: a lambda with the wrong number of parameters.
fn apply(f: (i64) -> i64, x: i64) -> i64 {
    f(x)
}

fn main() -> i64 {
    print(apply(fn(a, b) => a + b, 3))
    0
}
```

*Snippet: `snippets/types_12_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `apply$spz$0$lam$45`: `apply$lft$0$45` expects 2 argument(s), got 1
 --> docs/reference/snippets/types_12_err.ax:3:5
  |
3 |     f(x)
  |     ^
```

A lambda assigned to a local with a function-type annotation (`let f: (i64) -> i64 = fn(a, b)
=> a + b`) is not checked.

```artex
// Expected to FAIL `ax check`: a literal outside the range of a narrow integer type.
fn main() -> i64 {
    let b: u8 = 300
    print(b)
    0
}
```

*Snippet: `snippets/types_13_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: the literal 300 is out of range for `u8` (0..255)
 --> docs/reference/snippets/types_13_err.ax:3:12
  |
3 |     let b: u8 = 300
  |            ^
help: narrow ints are i64 at run time — a value outside the range stops the program; use `i64` for a wider value
```

```artex
// Expected to FAIL `ax check`: a builtin called with the wrong number of arguments.
fn main() -> i64 {
    print(len([1, 2], 3))
    0
}
```

*Snippet: `snippets/types_14_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: the builtin `len` takes 1 argument(s), got 2
 --> docs/reference/snippets/types_14_err.ax:3:11
  |
3 |     print(len([1, 2], 3))
  |           ^
help: builtins have a fixed arity — see docs/style-guide.md for the canonical builtin vocabulary
```

```artex
// Expected to FAIL `ax check`: annotated lets and typed calls are enforced.
fn double(n: i64) -> i64 {
    n * 2
}

fn main() -> i64 {
    print(double("five"))
    0
}
```

*Snippet: `snippets/types_4_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: bad call to `double`: the argument types do not match its parameters
 --> docs/reference/snippets/types_4_err.ax:7:11
  |
7 |     print(double("five"))
  |           ^
```

## Checks where a `Dyn` value meets a declared type

`ax check` lets a `Dyn` value go wherever a type is declared. When the program runs, the value
is checked at that point, on both tiers. The check looks at what kind of value it is: an
integer (in range, for a narrow integer), a Bool for `Bool` (a `Dyn` `1` is not a Bool, and a `Dyn` `true` is not an integer), a float, a `Str`, a list, a dict, a
function, a tuple of the declared size, or a value of the declared enum or struct. A
mismatch stops the program with a named, positioned message and exit code 1. The places:

- an argument passed to a typed parameter, a typed `let`, a function's declared result, and a
  typed struct field or enum payload when the value is built;
- a function used as a value and called through it: its typed parameters are checked when
  it is entered ([functions](functions.md)); a direct call with arguments of known type costs
  nothing. A generic function checks its parameters that are not of a type parameter; a
  function with a declared `performs` row is checked the same way;
- an `if`/`while` condition, a match guard, and an operand of `!`, `&&`, `||`, against
  `Bool` (the site reads `a condition`, `a match guard`, `` the operand of `!` ``, ...);
- a typed lambda parameter (`fn(n: i64) => ..`), when the lambda is entered;
- the value a handler clause ends a `with` with (when it does not resume), against the
  enclosing function's declared result;
- an explicit `x as T` (below);
- an element read out of a declared `List[T]` or `Dict[K, V]` (`get`, `xs[i]`, `get_or`,
  `for x in xs`), and a `Dyn` value written into one (`push`, `set`, `insert`);
- an operand of a builtin that needs a particular kind of value, such as `len`, `concat`,
  `substr`, `push`, `insert` or `keys`: `len(v)` with `v` a `Dyn` `4096` stops with
  `` argument 1 of `len` expects `Str, List or Dict` ``.

```artex
// An element read out of a declared List[i64] is checked when it is read.
fn total(xs: List[i64]) -> i64 {
    var acc := 0
    for x in xs {
        acc := acc + x
    }
    acc
}

fn main() -> i64 {
    let mixed: Dyn = [1, 2, "three"]
    print(total(mixed))
    0
}
```

*Snippet: `snippets/types_20_die.ax`*

`ax check` output: `ok`. `ax run` output:

```
error: type mismatch at the dynamic-to-typed boundary: an element read from `List[i64]` expects `i64`, but the Dyn value is a Str (ADR-0159)
 --> docs/reference/snippets/types_20_die.ax:4:5
  |
4 |     for x in xs {
  |     ^
```

The list itself passed the `List[i64]` parameter: a list is not walked when it is passed, its
elements are checked as they come out. Only declared container types are checked this way; a
list whose element type `ax check` inferred is not ([pitfalls](pitfalls.md)).

`x as T`, for a named type `T` other than `f32` and the vector types, states the type of a
`Dyn` value. It converts nothing. On a `Dyn` value it is checked like the cases above; on a
value whose type is already known it must be `T`, so `5 as f64` is a check error (use `itof`).

```artex
// `x as T` states the type of a Dyn value; the claim is checked when the program runs.
fn port_of(cfg: Dyn) -> i64 {
    let port = get(cfg, "port") as i64
    port + 1
}

fn main() -> i64 {
    let cfg: Dyn = insert(dict(), "port", 8080)
    print(port_of(cfg))
    0
}
```

*Snippet: `snippets/types_21.ax`*

Output:

```
8081
```

```artex
// Expected to FAIL `ax check`: `as` converts nothing, and 5 is not an f64 (use itof).
fn main() -> i64 {
    print(5 as f64)
    0
}
```

*Snippet: `snippets/types_22_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: cannot cast `Int` to `f64`: the value's static type does not reconcile with the cast target (ADR-0130)
 --> docs/reference/snippets/types_22_err.ax:3:13
  |
3 |     print(5 as f64)
  |             ^
```

## Not yet available

- Casts with a conversion or a validating schema (`x as T via s`); `x as T` only checks.
  `as (i64, Str)` and other non-named targets are refused.
- Interfaces as values: a list whose elements have different types with one interface.
- An ordering for compound values: `[1] < [2]` and `[1] < 5` pass `ax check` and die when run
  ([pitfalls](pitfalls.md)).
- Checking the elements of a container whose type is inferred rather than declared, an
  unannotated lambda parameter, a generic `T`, or an `Array` type, at run time.
- A recoverable form of the boundary check (a failed check always stops the program).
- Unicode-aware strings (code points, graphemes, case mapping).
- A full 64-bit integer.

*Design notes: ADR-0245 (interfaces), ADR-0128 (numeric floor), ADR-0149 (annotation enforcement), ADR-0151 (equality), ADR-0159 (the Dyn-to-typed boundary cast).*
