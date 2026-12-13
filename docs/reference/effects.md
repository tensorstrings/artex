# Effects and handlers

Effects are how Artex expresses anything a computation needs from its context: input, state,
choices, and also recoverable errors. A function *performs* **operations**; a **handler**
decides what each operation means and may *resume* the suspended computation. The set of
operations a function may perform is its **effect row**.

## Declaring effects and handlers

```
effect Ask {
    ask(prompt: Str) -> i64       // an operation: its result is what resume supplies
}

handler Fixed for Ask {
    ask(prompt) => {
        print("asked: ${prompt}")
        resume(7)                 // continue the suspended computation with 7
    }
}
```

An **operation** is declared inside an `effect` with a signature `op(args) -> Result`. A
**handler** `handler Name for Effect { op(args) => body }` gives each operation a body.
Inside the body, `resume(v)` returns `v` to the point where the operation was performed and
runs the rest of that computation; the handler clause then continues with the value the rest
of the computation produced.

`with Handler { ... }` installs a handler over a block and is an expression (the value of
the block). Operations are called like functions.

```artex
// An effect declares operations; a handler says how they are served.
effect Ask {
    ask(prompt: Str) -> i64
}

handler Fixed for Ask {
    ask(prompt) => {
        print("asked: ${prompt}")
        resume(7)
    }
}

fn total() -> i64 performs ask {
    let a = ask("first")
    let b = ask("second")
    a + b
}

fn main() -> i64 {
    // `with H { .. }` installs a handler over the block
    let t = with Fixed { total() }
    print(t)
    0
}
```

*Snippet: `snippets/effects_1.ax`*

Output:

```
asked: first
asked: second
14
```

## Effect rows: `performs`

`fn f(...) -> T performs op1, op2 { ... }` states which operations may escape `f`. The
checker infers the body's row and requires it to fit the declaration (`AX0010` if an
operation escapes). The row is **opt-in**: a function with no `performs` clause is not
checked (the gradual end), and an empty clause `performs` says the function is effect-free,
so everything is handled inside.

```artex
// Expected to FAIL `ax check`: `bump` performs `tick` but declares an
// empty row, so the operation escapes its declared surface.
effect Counter {
    tick() -> i64
}

fn bump() -> i64 performs {
    tick()
}

fn main() -> i64 {
    print(bump())
    0
}
```

*Snippet: `snippets/effects_6_err.ax`*

`ax check` output:

```
error[AX0010]: type error in `bump`: unhandled effect `tick` not in declared effect row
 --> docs/reference/snippets/effects_6_err.ax:8:5
  |
8 |     tick()
  |     ^
help: add `tick` to this fn's `performs` row, or install a handler with `with H { .. }`
```

Rows are labelled by operation names, not effect names. A row can be negated for memory:
`performs !Alloc` declares a function that allocates nothing (checked).

### Row polymorphism

A bracket parameter on a function may stand for "whatever the argument performs":
`fn twice[E](f: () -> i64 performs E) -> i64 performs E`. A call instantiates `E` with the
operations of the function passed in, and the caller handles or declares them. The
higher-order functions in the standard library (`map`, `filter`, `fold`, ...) are written
this way, so a raising lambda is handled by the caller of `map`. A strict bound
`performs <= ask` restricts which operations an argument may perform.

## Failures: `try ... handle`

A **Failure** is an operation whose type is `-> Never`: it never resumes. Declare it like any
operation and `try { body } handle Effect(binder) => fallback` catches it; the value of the
`try` is the body's value, or the fallback if the failure was raised. This is the same
mechanism as any handler where the clause does not call `resume`.

A **Panic** is different: `panic`, a failed `assert`, an out-of-memory stop or a named
runtime death ends the program (exit code 101 for the first two) and is not an operation and
not catchable.

```artex
effect Fail {
    raise(code: i64) -> Never
}

fn safe_div(a: i64, b: i64) -> i64 performs raise {
    if b == 0 { raise(1) } else { a / b }
}

// no `performs` here: the failure is handled inside
fn div_or_minus_one(a: i64, b: i64) -> i64 {
    try { safe_div(a, b) } handle Fail(code) => -1
}

// `[E]` makes the row polymorphic: whatever `f` performs, `twice` performs
fn twice[E](f: () -> i64 performs E) -> i64 performs E {
    f() + f()
}

fn main() -> i64 {
    print(div_or_minus_one(10, 2))
    print(div_or_minus_one(10, 0))
    // the caller handles what the lambda raises
    let r = try { twice(fn() => raise(8)) } handle Fail(c) => 999
    print(r)
    0
}
```

*Snippet: `snippets/effects_2.ax`*

Output (the first line is printed by the compiler driver; see [tooling](tooling.md)):

```
note: effect shape not AOT-native yet — running on the dynamic tier (interpreter)
5
-1
999
```

## Multiplicity: how often a handler may resume

An operation carries a **multiplicity** grade bounding how many times a handler clause may
`resume` it. The default is `gr[0..1]`: at most once, so a clause may also drop the
resumption (it then aborts the whole `with` block with the clause's value, which is how
`try ... handle` works). Writing `gr[2] flip() -> i64` raises the ceiling to two: a clause
may resume twice and the rest of the computation runs once per answer. `strict effect`
changes the default to exactly one: every clause must resume once, no more, no less.

The checker holds every handler clause to this contract (`AX0027`).

```artex
effect Choose {
    gr[2] flip() -> i64
}

// a clause may resume twice because flip declares a ceiling of two
handler Both for Choose {
    flip() => resume(0) + resume(10)
}

fn pick() -> i64 performs flip {
    flip() + 1
}

effect Probe {
    peek() -> i64
}

// by default an operation may be resumed at most once, so a clause may drop it
handler Abort for Probe {
    peek() => -1
}

fn probe_twice() -> i64 performs peek {
    peek() + peek()
}

// `strict` requires every clause to resume exactly once
strict effect Clock {
    now() -> i64
}

handler Frozen for Clock {
    now() => resume(99)
}

fn main() -> i64 {
    print(with Both { pick() })
    print(with Abort { probe_twice() })
    print(with Frozen { now() + 1 })
    0
}
```

*Snippet: `snippets/effects_3.ax`*

Output:

```
12
-1
100
```

- `with Both { pick() }`: `flip() + 1` runs twice, `(0 + 1) + (10 + 1) = 12`.
- `with Abort { probe_twice() }`: the first `peek()` drops its resumption, so the block is
  `-1`.
- `with Frozen { now() + 1 }`: `99 + 1 = 100`.

```artex
// Expected to FAIL `ax check`: a strict effect's handler clause must resume.
strict effect Clock {
    now() -> i64
}

handler Leak for Clock {
    now() => 0
}

fn main() -> i64 {
    print(with Leak { now() })
    0
}
```

*Snippet: `snippets/effects_4_err.ax`*

`ax check` output:

```
error[AX0027]: grade error in handler clause `now`: clause realizes [0..0] resumptions of `now` and may drop the resumption — below the multiplicity floor [1..1] the op declares
 --> docs/reference/snippets/effects_4_err.ax:7:14
  |
7 |     now() => 0
  |              ^
```

An operation declared `-> Never` is a multiplicity-0 operation (a Failure), and a
multiplicity-0 operation with a result type other than `Never` is `AX0028`.

## Capabilities: named handler instances

`with c = Handler { ... }` binds the installed handler to a name and `c.op(args)` performs an
operation on exactly that instance. The ambient form (`with H { op() }`) and the named form
are both available.

```artex
effect Counter {
    tick() -> i64
}

handler Count for Counter {
    tick() => resume(1)
}

fn go() -> i64 performs tick {
    tick() + tick()
}

fn main() -> i64 {
    // a named capability: `with c = H { .. }`, performed as `c.op(..)`
    with c = Count {
        print(c.tick())
    }
    // the ambient form
    print(with Count { go() })
    0
}
```

*Snippet: `snippets/effects_5.ax`*

Output:

```
1
2
```

## Native and interpreter tiers

`ax run` compiles natively when it can. Some effect shapes (for example a `try` around a
row-polymorphic call that is given a raising lambda, as in the example above) are not
native-compilable yet; the driver then prints the `note:` line shown above and runs the
program on the interpreter tier. It is much slower there, and a few results differ: code
before a non-tail-resumed operation runs twice, and an operation named like a builtin calls
the builtin (see [tooling](tooling.md) and [pitfalls](pitfalls.md), items 8 and 11).

## Not yet available

- Effect rows as named aliases (`type Row = <a, b>` does not parse).
- Passing a function that performs operations as a bare value on the native tier.
- Effect rows are not first-class values you can store or pass around.

*Design notes: ADR-0008 (operations as row labels), ADR-0009 (capabilities), ADR-0126 (multiplicity grades).*
