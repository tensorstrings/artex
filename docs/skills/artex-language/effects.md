# Effects and handlers

An **effect** declares operations. A function **performs** them; a **handler** decides what each
means. Recoverable errors are effects whose operation returns `Never` (a Failure).

## Errors: a Failure and `try ... handle`

```artex
effect ParseFail {
    parse_fail(msg: Str) -> Never
}

fn digit(c: Str) -> i64 performs parse_fail {
    let o = ord(c)
    if o < 48 || o > 57 { parse_fail("not a digit: ${c}") } else { o - 48 }
}

fn main() -> i64 {
    let r = try { digit("x") } handle ParseFail(m) => {
        print(m)
        (-1)
    }
    print(r)
    0
}
```

Rules:

- The row lists **operation** names: `performs parse_fail` (several: `performs a, b`).
- `handle` names the **effect**: `handle ParseFail(m)`. The binder takes the operation's first
  parameter (typed when every operation of the effect has the same first parameter type).
- The value of `try { .. } handle E(x) => h` is the body's value, or `h` if the operation was
  performed. The body stops at the operation; nothing after it runs.
- Every function has a derived row: what it performs through all it calls. `performs` is a promise that is checked against it:
  a missing name is `AX0010`, also when the operation is behind functions that state no row. `AX0010` also covers an operation
  that reaches `main` unhandled. An operation is left out if a handler answers it or if it cannot happen in this call:
  `half(10)`, `if n >= 0 { half(n) }`, `calc(2, false)` for `if debug { say("x") }`. Ask `ax effects f.ax [function]` for the way to
  each operation and why others are left out. A parameter whose type states no row performs what the function given performs. A function given to a function type with a row
  (`click: () -> i64 performs Log`: a parameter, field, element, result, `let`) that performs more is `AX0010` too, and a
  `with H { .. }` performs what the clauses of `H` perform. Only a value that was `Dyn`, or for
  `main` a function kept in a list or an untyped field, gets past the check; it then stops the program ("unhandled effect op").
- Declare operation parameters with types; a struct payload works:
  `parse_fail(e: ParseError) -> Never`, then `handle ParseFail(e) => e.line`.
- Both arms must have the same type. For an empty typed collection in a handler arm, bind it:
  `handle E(e) => { let none: List[Entry] = list()` then `none` on the next line `}`.
- A helper that always fails is declared `-> Never`:
  `fn fail_at(pos: i64, msg: Str) -> Never performs parse_fail { parse_fail(ParseError(pos: pos, msg: msg)) }`.
- Two effects: nest the `try`s, inner for one effect, outer for the other
  (`docs/skills/examples/02-expression-parser`).

`Option`/`Result` are the alternative for a result the caller handles right where it happens:
`Some(v)`/`None`, `Ok(v)`/`Err(e)` need no import; `std::option` has `unwrap_or`, `map`,
`is_some`, ...

## Handlers that resume

```artex
effect Ask {
    ask(prompt: Str) -> i64
}

handler Fixed for Ask {
    ask(prompt) => resume(7)
}

fn total() -> i64 performs ask {
    ask("first") + ask("second")
}

fn main() -> i64 {
    print(with Fixed { total() })
    0
}
```

Prints `14`. `resume(v)` returns `v` to where the operation was performed.

- An operation may be resumed at most once by default (`gr[0..1]`); a clause may also not resume
  (it then ends the whole `with` with the clause's value). `gr[2] op()` allows two resumes;
  `strict effect` requires exactly one. Violations are `AX0027`.
- `resume` takes one value of the operation's result type (`resume()` only for an operation without a result). Arguments of an operation
  are checked like those of a function. A clause that ends the block with a value of another type makes the `with` a `Dyn`.
- An effect with a type parameter, `effect State[S] { get_s() -> S }`: the handler must write the type, `handler Cell(c: List[Str]) for State[Str]`,
  or `State[Dyn]` for any. Rows can: `performs State[Str]`. `handler H[T]` does not exist.
- Named handler instances: `with c = Count { c.tick() }`.
- A handler can take values: `handler Keep(xs: List[i64]) for Log { log(x) => { push(xs, x)  resume(x) } }`,
  then `with Keep(l) { .. }` or `with k = Keep(l) { .. }`.

## What stays native

`ax build`/`ax run` compile natively unless an effect region cannot be; then the **whole
program** runs on the interpreter, 2-100x slower, after a one-line `note: not AOT-native ...`
naming the cause. `scripts/ax check --native f.ax` lists every cause without building.

- `try ... handle`: always native, whatever the body calls.
- A handler whose clauses all end with `resume(..)` in tail position: native.
- A clause that does work after `resume` (`let r = resume(1)  r + 100`): native, and the body runs once.
- A handler of an operation that may be resumed more than once (`gr[2]`, `gr[*]`):
  the body is **replayed** from its start for each resume, on both tiers, so side effects before
  the operation happen again. This is native too. Only a body that could store to raw memory from
  before the handler runs on the interpreter.
- A function that performs, passed to another function or kept in a list, a field or a variable: native.

## Which handler answers

The nearest one around the **call**, also for a lambda that was made elsewhere and kept. A handler whose block
has ended never answers. To bind a handler to a function, write it inside: `fn() => with H { op() }`.
A task of `std::task` uses the handlers around its `scope`. A `with` between `scope` and `spawn` needs a `group`
inside it, or the program stops when the task performs an operation of that handler.

Prefer `try`/`handle` for errors and tail-resumptive handlers for everything else.

## Names

Do not name an operation or a function after a builtin (`log`, `print`, `len`, ...). On the
interpreter tier the builtin wins.
