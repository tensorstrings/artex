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
of the computation produced. `resume` takes exactly one value of the type that the operation gives; for an operation without a result
write `resume()`. The call of an operation is checked like that of a function: the number of arguments, their types, and the type of its
result.

`with Handler { ... }` installs a handler over a block and is an expression (the value of
the block). A clause that does not end in `resume` can end the block with its own value. If that has another type, the `with` is `Dyn`. Operations are called like functions.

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

The compiler works out for every function which operations leave it: what its body performs, and what the functions it calls
perform, however deep, also through recursion. This is its derived row, and nobody has to write it.

`fn f(...) -> T performs op1, op2 { ... }` is a promise: the derived row has no more than this. If it has, the program is refused
(`AX0010`). An empty clause, `performs`, promises that nothing leaves `f`. A function with no `performs` clause promises nothing, but what
it performs counts for the functions that call it. Nothing can handle an operation that leaves `main`, so every operation must be handled
before (`AX0010`). A Failure (`-> Never`, below) may still end the program at `main`.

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
note: the row allows nothing
```

When the operation is behind other calls, the message shows the way to it:

```artex
// Expected to FAIL `ax check`: `go` allows nothing, and `say` is two calls below it.
effect Out {
    say(s: Str) -> i64
}

fn show(n: i64) -> i64 {
    say("n is ${n}")
}

fn both(n: i64) -> i64 {
    show(n) + show(n + 1)
}

fn go() -> i64 performs {
    both(1)
}

fn main() -> i64 {
    print(go())
    0
}
```

*Snippet: `snippets/effects_16_err.ax`*

```
error[AX0010]: type error in `go`: unhandled effect `say` not in declared effect row: go -> both -> show -> say
  --> docs/reference/snippets/effects_16_err.ax:15:5
   |
15 |     both(1)
   |     ^
help: add `say` to this fn's `performs` row, or install a handler with `with H { .. }`
note: the row allows nothing; both at docs/reference/snippets/effects_16_err.ax:15, show at docs/reference/snippets/effects_16_err.ax:11, say at docs/reference/snippets/effects_16_err.ax:7
```

A row can name an effect: `performs Net` means every operation of `Net`. Operations and effects can be mixed. An effect needs no
import to be named in a row, as a type needs none. Messages name the operation that is missing, not the effect. If a name is an
operation and an effect, the row means the operation. An unknown name in a row is refused.

`performs !Net` states the opposite: the function never performs an operation of `Net`, itself or through what it calls (checked against
the derived row). It can stand beside other effects, `performs Log, !Net`. A function parameter must then state its row, because what it
performs is not known otherwise. `performs !Alloc` declares a function that allocates nothing (checked). A function type cannot say `!Net`.

### What is left out, and why

An operation is left out of a row only for a proven reason: a handler answers it, or it cannot happen in this call.

```artex
effect Out {
    say(s: Str) -> i64
}

effect Fail {
    fail(why: Str) -> Never
}

handler Quiet for Out {
    say(s) => resume(0)
}

fn half(n: i64) -> i64 performs fail {
    if n < 0 { fail("negative") }
    n / 2
}

fn show(n: i64) -> i64 {
    say("n is ${n}")
}

fn each(xs: List[i64], f: (i64) -> i64) -> i64 {
    var t := 0
    for x in xs { t := t + f(x) }
    t
}

// it performs nothing, and says so
fn total(n: i64) -> i64 performs {
    let a = with Quiet { show(1) }
    let b = each([1, 2], fn(x) => x * x)
    let c = half(10)
    a + b + c + if n >= 0 { half(n) } else { 0 }
}

fn main() -> i64 {
    print(total(8))
    0
}
```

*Snippet: `snippets/effects_15.ax`*

`total` performs nothing: `Quiet` answers `say`, `x * x` performs nothing, `half` fails only for a negative number, 10 is none, and the `if`
says that `n` is none. `half(n)` without the `if` is refused. `ax effects f.ax` shows this for each function, or for one with
`ax effects f.ax total`:

```
total (docs/reference/snippets/effects_15.ax:29)  performs nothing; it states nothing
    not say: :30 show, answered by the handler Quiet at :30
    not fail: :32 half, only when n < 0, and here n is 10
    not fail: :33 half, only when n < 0, and here n >= 0
```

This holds for every operation, not only for Failures: `if debug { say("x") }` performs `say` only where `debug` can be true, so
`calc(2, false)` does not. The conditions are carried up through calls. When the compiler does not know, the operation counts.

| It follows | It does not follow |
|---|---|
| `i64` parameters, numbers, `let`, `+ - * / %`, comparisons, `&&`, <code>&#124;&#124;</code>, `!`, `Bool` parameters | text, floats, lengths, fields, elements, what a call gives back |
| `if`, `match` on numbers and `Bool` with guards, a statement that leaves (`if n < 0 { return 0 }`), `assert` | `is_some(x)` and then `unwrap(x)` |
| the function's own `where`, the counter of `for i in a..b` | the range of another number that a loop changes, or that two branches give |

Whole numbers stop the program when they leave their range, they never wrap round, so `n * n` is never negative and `half(n * n)` cannot fail.
A `where` of a function that is called is not taken for granted: `ax check` does not refuse a caller that breaks it, `ax verify` does.

### A parameter whose type states no row

`each` above calls `f`, and its type `(i64) -> i64` states no row. Then `each` performs what `f` performs, and this is filled in at each
call: `each(xs, square)` performs nothing, `each(xs, show)` performs `say`. The same holds for a function that is given back:
`fn compose(f, g) { fn(x) => f(g(x)) }` performs nothing, and to call what it gives performs what `f` and `g` perform.

A function that is kept in a list or a field whose type states no row can be called later, by anyone. For a function that states a row it
counts where it is kept, and a handler around that place does not answer it: only one around the call does. For `main` it does not count, since it
may be called under a handler.

### Row polymorphism

To promise the same in the signature, a bracket parameter stands for "whatever the argument performs":
`fn twice[E](f: () -> i64 performs E) -> i64 performs E`. A call instantiates `E` with the
operations of the function passed in, and the caller handles or declares them. The
higher-order functions in the standard library (`map`, `filter`, `fold`, ...) are written
this way, so a raising lambda is handled by the caller of `map`. A strict bound
`performs <= ask` restricts which operations an argument may perform.

### A function that installs a handler for another

A library can run a function it is given under handlers of its own. The row of the parameter says what the function may perform.
Write a row of more than one name in parentheses, since a comma alone ends the parameter:

```artex
effect Net {
    recv() -> i64
    send(n: i64) -> i64
}
effect Clock {
    now() -> i64
}

handler Fake(start: i64) for Net {
    recv() => resume(start)
    send(n) => resume(n + start)
}
handler At(t: i64) for Clock {
    now() => resume(t)
}

// `f` may perform every operation of `Net`, and whatever else its caller handles
fn run[E](start: i64, f: () -> i64 performs (Net, E)) -> i64 performs E {
    with Fake(start) { f() }
}

fn echo() -> i64 performs Net {
    send(recv())
}

fn main() -> i64 {
    print(run(5, echo))
    let work = fn() => echo() + now()
    print(with At(100) { run(7, work) })
    print(with At(1) { run(1, fn() => run(20, echo) + recv()) + now() })
    0
}
```

*Snippet: `snippets/effects_10.ax`*

Output:

```
10
114
42
```

What `run` handles is no longer the caller's: only `E` is left. Calling `f` counts as performing its row, so a `run` that forgot
the `with` would be refused.

**Which handler does an operation reach?** The nearest one around the *call* (ADR-0295). So `run(f)` uses the handler of `run`, not one around
the call of `run`. The same holds for a function that is kept in a variable, a field or a list and called later:

```artex
effect Log {
    note(s: Str) -> i64
}

handler Say(p: Str) for Log {
    note(s) => {
        print("${p}: ${s}")
        resume(0)
    }
}

fn main() -> i64 {
    let f = with Say("a") { fn() => note("hello") }     // made here, not called
    with Say("b") { f() }
    0
}
```

*Snippet: `snippets/effects_17.ax`*

Output:

```
b: hello
```

A handler whose block has ended never answers. If no handler is around the call, the program stops and names the operation. A function that
must use one certain handler brings it along: `fn() => with Say("a") { note("hello") }`. Only a task of
[`std::task`](stdlib.md#stdtask-tasks-that-belong-to-a-scope) looks at the handlers around the place where it was started.

### A function that meets a function type

A function type can state a row wherever it stands: a parameter, a field, an element of a list, a result, a `let`, an alias. A
function that goes there performs at most what the row says:

```artex
effect Log {
    say(s: Str) -> i64
}

handler Print for Log {
    say(s) => {
        print(s)
        resume(1)
    }
}

// a list of functions that may log, and nothing else
type Step = () -> i64 performs Log

fn run_all(steps: List[Step]) -> i64 performs Log {
    var n := 0
    for s in steps {
        n := n + s()
    }
    n
}

fn hello() -> i64 performs Log {
    say("hello")
}

fn main() -> i64 {
    let steps: List[Step] = [hello, fn() => 5]
    print(with Print { run_all(steps) })
    0
}
```

*Snippet: `snippets/effects_11.ax`*

Output:

```
hello
6
```

A function that performs more is refused, where it is given:

```artex
// Expected to FAIL `ax check`: a `Button` holds a function that performs
// nothing, and `hello` performs `say`.
effect Log {
    say(s: Str) -> i64
}

struct Button {
    text: Str,
    click: () -> i64 performs,
}

fn hello() -> i64 performs Log {
    say("hello")
}

fn main() -> i64 {
    let b = Button("hi", hello)
    print(b.text)
    0
}
```

*Snippet: `snippets/effects_12_err.ax`*

`ax check` output:

```
error[AX0010]: type error in `main`: `hello` performs `say`, which is not in the row of the field `click` of `Button` (`performs`: nothing)
  --> docs/reference/snippets/effects_12_err.ax:17:26
   |
17 |     let b = Button("hi", hello)
   |                          ^
help: state it in that type, `performs say`, or handle it: `fn(..) => with H { .. }`, where the handler `H` has a clause for `say`
```

- The row of a function without a `performs` clause, and that of a lambda, is worked out from its body and from the functions it calls.
- A function that performs less than the type says fits. A type that states no row, `() -> i64`, takes every function, and what the function performs
  counts for the caller (above).
- `fn f() -> () -> i64 performs Log` is the row of `f`. For the row of its result write `-> (() -> i64 performs Log)`.
- Calling a value whose type states a row performs that row. So `(b.click)()` must be handled or declared.

### What the clauses of a handler perform

The clauses run outside of their handler. What they perform goes to the handlers around the `with`, and counts for the function that has
the `with`: with `handler Audit for Db { put(k) => { say(k) resume(1) } }`, a function that says `with Audit { .. }` performs `say`. A
handler cannot state this; the check works it out.

### What the check does not see

- For `main`: a function that is kept in a list or a field whose type states no row.
- A value that has been `Dyn`.
- A list or dictionary under two types: after `let b: List[() -> i64 performs Log] = a` a function that logs can get into `a` through `b`.

An operation that gets past the check and finds no handler stops the program and is named.

## Effects with a type parameter

An effect can leave a type open. The handler says what it is, after `for`:

```artex
// An effect with a type parameter. A handler says what it is.
effect State[S] {
    get_s() -> S
    put_s(x: S) -> i64
}

handler Words(c: List[Str]) for State[Str] {
    get_s() => resume(c[0])
    put_s(x) => {
        set(c, 0, x)
        resume(0)
    }
}

handler Count(c: List[i64]) for State[i64] {
    get_s() => resume(c[0])
    put_s(x) => {
        set(c, 0, x)
        resume(0)
    }
}

fn shout() -> i64 performs State[Str] {
    put_s("${get_s()}!")
}

// works in every state: the call says what `T` is
fn swap[T](x: T) -> T performs State[T] {
    let old = get_s()
    put_s(x)
    old
}

fn main() -> i64 {
    with Words(["hello"]) {
        shout()
        print(swap("bye"))
        with Count([1]) {
            put_s(get_s() + 41)
            print(get_s())
        }
        print(get_s())
    }
    0
}
```

*Snippet: `snippets/effects_13.ax`*

Output:

```
hello!
42
bye
```

The handler that answers a call decides the types there, so each block has its own:

```artex
// Expected to FAIL `ax check`: under `Words` the state is a `Str`.
effect State[S] {
    get_s() -> S
    put_s(x: S) -> i64
}

handler Words(c: List[Str]) for State[Str] {
    get_s() => resume(c[0])
    put_s(x) => {
        set(c, 0, x)
        resume(0)
    }
}

fn main() -> i64 {
    with Words(["hello"]) {
        put_s(3)
    }
    0
}
```

*Snippet: `snippets/effects_14_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: argument 1 of the operation `put_s` is a `Str` here, got `Int`
  --> docs/reference/snippets/effects_14_err.ax:17:15
   |
17 |         put_s(3)
   |               ^
help: the handler around the call says what `State` works with, or the row of the function
```

- A handler of such an effect has to write its type. `for State[Dyn]` takes and gives values of any type.
- A row can write it too, `performs State[Str]`, also in the type of a parameter: `f: () -> i64 performs (State[Str], E)`. A function whose row
  says `State[i64]` cannot be called, or passed on, where the state is a `Str`.
- Where nothing says the type, it is `Dyn` at the call: in a function without a row, in one whose row says only `State`, and for a capability that was passed on as a
  value. The program then stops with a type mismatch when a value of another type reaches the clause or a place that has a type.
- The payload that `try .. handle` gives is `Dyn`, because operations with different types can end the same block.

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

Output:

```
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

## Assigning in a `with` or `try` block

A block may assign a `var` declared outside it.

- When the block ends, the `var` has the last value the block gave it. A clause that works on after
  `resume` sees the block's value and does not see the variables.
- When the block is abandoned, because a clause does not `resume` or a Failure is raised, the `var` keeps
  the value it had before the block.
- `break`, `continue` and `return` out of the block keep what was assigned so far.
- If a clause of the handler may `resume` more than once, the assignment is refused (`AX0018`): the block
  could end several times. Return the value from the block instead.

```artex
// Assigning a `var` from outside in a `with` block.
effect Ask {
    ask(n: i64) -> i64
}

handler Tenfold for Ask {
    ask(n) => {
        let r = resume(n + 1)
        r * 10
    }
}

handler Stop for Ask {
    ask(n) => -1
}

fn main() -> i64 {
    var seen := 0
    let a = with Tenfold {
        seen := ask(3)
        seen + 1
    }
    print("${a} ${seen}")
    // the block stops at `ask`, so `seen` keeps its value
    let b = with Stop {
        seen := 100
        ask(3)
    }
    print("${b} ${seen}")
    0
}
```

*Snippet: `snippets/effects_8.ax`*

Output:

```
50 4
-1 4
```

## Capabilities: named handler instances

`with c = Handler { ... }` binds the installed handler to a name and `c.op(args)` performs an
operation on exactly that instance, past any handler of the same effect installed further in. The
ambient form (`with H { op() }`) and the named form are both available, and a named handler also
takes the plain performs in its block: `op()` goes to the innermost handler, named or not.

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

## Handlers that take values

A handler may have parameters, written as in a function, and its clauses use them as ordinary
locals. `with H(args)` and `with k = H(args)` supply them.

```artex
effect Log {
    log(x: i64) -> i64
}

handler Keep(xs: List[i64]) for Log {
    log(x) => {
        push(xs, x)
        resume(x)
    }
}

handler Scale(by: i64) for Log {
    log(x) => resume(x * by)
}

fn work() -> i64 performs log {
    log(1) + log(2)
}

fn main() -> i64 {
    let seen: List[i64] = list()
    print(with Keep(seen) { work() })
    print(seen)
    // the inner one answers inside its block, the outer one again after it
    print(with Scale(10) { work() + with Scale(100) { work() } + work() })
    with k = Scale(7) { print(k.log(2)) }
    0
}
```

*Snippet: `snippets/effects_9.ax`*

Output:

```
3
[1, 2]
360
14
```

- The arguments are computed once, from left to right, when the `with` is entered. The handler is not
  installed yet, so an operation performed in an argument goes to the next handler out.
- Defaults, named arguments and `where` work as in a function call, and a wrong count or type is
  `AX0005`. Leaving the arguments out, or giving some to a handler that has no parameters, is `AX0025`.
- An operation parameter with the same name hides the handler's parameter in that clause.
- A parameter cannot be assigned or carry a grade such as `lin`. A handler has no type parameters: it writes the type that it
  handles, `for State[Str]`.
- A program is native with such a handler if it is native with one that takes nothing.

## Native and interpreter tiers

`ax run` compiles natively when it can. When one region of a program cannot be compiled
natively, the whole program runs on the interpreter tier, typically 2 to 100 times
slower, after a one-line `note:` that names the region, the construct that forced it, its
position and the reason. `ax check --native f.ax` lists every such construct without building,
and `ax build --native-only` refuses the fallback ([tooling](tooling.md)).

Which handler shapes compile natively (ADR-0166):

- **`try ... handle`** never resumes, so its body runs exactly once. It compiles to an early
  exit whatever the called functions do: typed `let`s, pushes onto lists they were given, I/O,
  a `panic` in some branch. An abort that leaves a `with Region { .. }` closes the region.
- **A function passed as an argument** may perform: the callee is copied for that function, so its performs
  reach the handler directly (ADR-0215). This holds for `map`, `filter` and `fold` of `std::list` and for your own, also when the
  callee installs the handler itself. A lambda with a name (`let f = fn() => ..`, then `run(f)`) counts as passed.
- **A function that performs and is kept as a value** (in a list, a field, a variable) and called later (ADR-0295). The
  program keeps a small table with the handlers in force for the operations of such functions. A program without such functions has no table.
  One case still needs the interpreter: such a function performs inside the block of a handler that can run its block more than once, or of a
  named handler (`with c = H`) with a clause that does not end in `resume(..)` or itself performs such an operation.
- **A handler whose clauses all end in `resume(..)`** (tail position) compiles each operation
  to a direct call of the clause. A perform used as a `match` scrutinee, or inside a loop with
  `continue`, is fine.
- **A handler whose clauses never resume** behaves like `try`: the body runs once and stops at
  its first perform, whose clause gives the value of the block. It may print.
- **A handler with a clause that works on after `resume`** (`let r = resume(x)  r + 1`), or that
  resumes on some paths only, runs its body once too, whatever the body does. The clause runs at the operation,
  up to the `resume`; the rest of it runs when the `with` block ends, the last operation's first. A path without
  `resume` stops the block there. This needs `resume` in the clause itself, not under a `try` or a `with` of the
  clause or in a function it calls.
- **A handler of a multi-shot operation** (declared `gr[2]`, `gr[*]`) replays:
  for every resume the body runs again from its start, re-using the values already decided
  (on both tiers). An operation the body performs on a handler *outside* this one happens once:
  its result is recorded and read back. What the body prints or changes happens again in each run (item 11 of
  [pitfalls](pitfalls.md)). A clause that only resumes, in tail position, answers again in each run. `resume` may stand in a
  loop of the clause or in a function it calls. All this compiles natively
  ([ADR-0252](../adr/0252-a-body-that-runs-again-runs-natively.md)), except where a run could store to raw memory
  (`store64`, `mem_realloc`, ..) from before it: such a store is an error, which only the interpreter can see.
- **A `with` may handle an operation of result `Never`**, alone or among others. Its clause gives the value of the block. The
  innermost `with` or `try` around the operation takes it. In the handler of a `try` the operation goes further out.

```artex
// A `try` never replays its body, so whatever the callees do (typed lets, pushes onto a list
// they were given, a `panic` in a branch not taken) the program compiles natively.
effect Fail {
    fail(code: i64) -> Never
}

fn check(x: i64) -> i64 performs fail {
    if x < 0 { fail(x) } else { x }
}

fn collect(seen: List[i64], xs: List[i64], i: i64) -> i64 performs fail {
    if i >= len(xs) { 0 } else {
        let x: i64 = get(xs, i)
        push(seen, x)
        let v: i64 = check(x)
        if v > 1000 { panic("out of range") } else { v + collect(seen, xs, i + 1) }
    }
}

fn main() -> i64 {
    let seen = list()
    print(try { collect(seen, [1, 2, 3], 0) } handle Fail(c) => c)
    print(try { collect(seen, [4, -5, 6], 0) } handle Fail(c) => c)
    print(len(seen))
    0
}
```

*Snippet: `snippets/effects_7.ax`*

Output (no `note:` line: the program is native):

```
6
-5
5
```

Under a replaying handler the code before an operation runs again (see [pitfalls](pitfalls.md), item 11).

## Effects for the machine, and tests

A handler cannot stand in for `print` or `read_file` (`AX0025`), so code that a test must run without
touching the machine performs operations of a declared effect instead. `std::host` ships such effects
for the clock, the console, random numbers and files, with a real and a deterministic handler for each
([stdlib](stdlib.md#stdhost-the-machine-as-effects-with-fakes-for-tests)).

The clauses of a handler cannot use the variables around the `with`. A handler that must remember
something takes the value as a parameter ([above](#handlers-that-take-values)).

## Not yet available

- Effect rows as named aliases (`type Row = <a, b>` does not parse).
- Effect rows are not first-class values you can store or pass around.

*Design notes: ADR-0008 (operations as row labels), ADR-0009 (capabilities), ADR-0126 (multiplicity grades), ADR-0191 (host effects), ADR-0210 (assignment in a block), ADR-0216 (handlers that take values), ADR-0265 (passed functions), ADR-0295 (the nearest handler, tasks), ADR-0266 (effects in rows), ADR-0294 (functions and function types), ADR-0296 (derived rows), ADR-0298 (types of operations).*
