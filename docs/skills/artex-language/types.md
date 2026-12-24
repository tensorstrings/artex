# Types, `Dyn` and the boundary

## The gradient

A function may be fully annotated, partly annotated, or not at all. Unannotated parameters and
results are `Dyn`. Both run; the typed version is checked at compile time and is faster.

```artex
fn plus(x, y) {
    x + y
}

fn plus_i(x: i64, y: i64) -> i64 {
    x + y
}
```

`plus(1, 2.5)` is `3.5` (integers and floats mix in arithmetic); `plus_i(1, 2.5)` is a compile
error.

## When to annotate

- Always: function parameters and results, struct fields, `let`s of collections you build up
  (`var xs: List[Str] := list()`), and the element type of lists you pass around.
- Leave out: local `let`s whose type is obvious from the right-hand side.
- Use `Dyn` deliberately: heterogeneous data (a JSON value), a successor function for
  `std::mc` that returns a list of states.

Spell type names exactly: `i64`, `f64`, `Bool`, `Str`, `List[T]`, `Dict[Str, V]`, `Option[T]`,
`Result[T, E]`, `Dyn`, your own struct and enum names. Unknown names are errors even inside
type arguments, tuples and function types. Narrow integer names
(`u8`, `i32`, ...) name a range: arithmetic is 63-bit, and a value outside the range stops the
program where it enters a declared narrow place (`(a + b) % 256` wraps on purpose).

## What `ax check` enforces

- Parameters, results, typed `let`/`var`, struct fields, enum payloads, function types and
  lambda arity, element types of `List`/`Dict` when both sides are known.
- `Bool` is its own type: conditions must be `Bool`; `n != 0` and `bool_to_int(b)` convert.
- Comparing a `Str` with a number, or adding them, is a type error when both are known.
- Exhaustive `match` on enums.

Not enforced at compile time: anything that flows through `Dyn`; an element pushed into a list
whose element type was inferred (`let xs = [1, 2]` then `push(xs, "three")` is accepted and the
read is not checked); a `push` of the wrong type into a declared list (accepted by `ax check`,
dies at run time).

## What happens at run time to a `Dyn` value

Where a `Dyn` value meets a declared type (a typed parameter, `let`, result, field, condition,
`x as T`, an element read out of a declared `List[T]`/`Dict`), it is checked, and a mismatch stops
the program on both tiers:

```
error: type mismatch at the dynamic-to-typed boundary: argument 1 of `double` expects `i64`, but the Dyn value is a Str (ADR-0159)
```

The check is shallow: a `Dyn` list of strings passes a `List[i64]` parameter; each element is
checked only when it is read out. Type parameters (`T`), unannotated lambda parameters, `f32` and
`Array` types are never checked.

`x as T` is the explicit form of the same check: `get(cfg, "port") as i64`. It converts nothing:
`5 as f64` is an error; use `itof(5)`.

## What `Dyn` costs

- Checking: errors move from compile time to run time, and some (inferred containers, shallow
  casts) are not caught at all.
- Speed: integer arithmetic on unknown values takes a run-time tag test; typed integer loops are
  up to 2.2x faster than the same loop on `Dyn` (bench `intloop`). For most other workloads the
  measured difference is small (bench/README.md "Dyn / typed").
- Rendering: a `Bool` that passed through `Dyn` prints `1`/`0`, not `true`/`false`.
- Field reads on an untyped receiver are resolved by name at run time and die named if the field
  is missing.

## Integers and floats

- `i64` range -4611686018427387904 .. 4611686018427387903. A literal outside is `AX0030`.
- `+ - *` overflow dies; `/` truncates toward zero; `%` takes the dividend's sign (`-7 % 3` is
  `-1`); `/ 0` and `% 0` die. `wrapping_add/sub/mul` wrap on purpose.
- `f64` literals have a `.`; `itof`, `ftoi` convert; `2 == 2.0` is `false` (an integer never
  equals a float), but `1 < 2.5` and `1 + 2.0` mix.
- Math builtins (`sqrt`, `pow`, `floor`, ...) return floats.

## Strings

Byte sequences. `len`, `s[i]`, `s[a:b]` (clamped slice), `substr(s, start, len)` count bytes.
`s[i]` past the end dies; `char_at(s, i)` past the end answers `""`. `ord(s[i])` is the byte value
and costs no allocation natively. Build long strings with `std::sb` or by joining a list
(`std::str::join(parts, "")`) rather than `+` in a loop.

## Generics

`fn first[T](xs: List[T]) -> T`, `struct Box[T] { v: T }`, `enum Maybe[T] { Nothing, Just(T) }`.
Type arguments are inferred. There are no trait bounds you should rely on.
