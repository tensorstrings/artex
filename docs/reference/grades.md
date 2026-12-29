# Grades

A **grade** is an annotation that rides on a type or a parameter and records quantitative
information: how many times a value is used, how much "defect" a function contributes, how
many times an operation may be resumed. Grades are opt-in. An ungraded function carries no
obligation, so none of this is a cliff.

## Shared reads and moves

`fn size(xs: ref List[i64]) -> i64 { len(xs) + len(xs) }` permits repeated
reads. The caller can mutate the list after the call. The first `ref`
implementation supports ordinary named function parameters and direct
reads by `len`, `ord`, `has` (container argument) and `streq`. It rejects
returning, copying, capturing or mutating the borrowed binding. Element
extraction and forwarding a borrow to another function are unsupported.
The check applies to the binding. It cannot exclude mutation through
independent aliases supplied by the caller.

For a parameter with a use ceiling of one (`lin`, `aff`, `gr[1]` or
`gr[0..1]`), `let y = x` moves the value. Reading `x` afterwards is an
`AX0013` error, even when `y` is never used. A new binding named `x`
can be introduced after the move.

## Affine scratch buffers

`let aff p = mem_alloc(8)` at the start of a named function gives the
compiler responsibility for the single release. Consecutive buffers are
released in reverse order. Reads and writes borrow
the buffer. It cannot be copied, returned or explicitly freed.
See [automatic scratch buffer cleanup](tooling.md#automatic-scratch-buffer-cleanup)
for checked exits and restrictions. A [single-field buffer struct](tooling.md#buffer-structs-with-a-release-declaration)
can declare `release mem_free` and use the same `let aff` discipline.

## Consuming a struct by field

Use a single, unguarded `match` as the function body to consume a
single-use struct parameter and bind its fields:

```artex
struct Batch { items: List[i64], label: Str }

fn commit(b: lin Batch) -> i64 {
    match b { Batch(items: xs, label: name) => len(xs) + len(name) }
}

fn main() -> i64 {
    let b = Batch(label: "jan", items: [1, 2])
    print(commit(b))
    0
}
```

The match consumes `b`. Each binder inherits the parameter grade:
`lin` requires exactly one use on every path, and `aff` permits zero
or one. An affine pattern can discard a field with `_` or `..`. Using `xs`
twice, reading `b.label` after the match starts, or leaving a linear
field unused yields `AX0013`.

You can also start the function with consecutive field moves in any order:

```artex
fn commit_by_name(b: lin Batch) -> i64 {
    let name: Str = b.label
    let xs = b.items
    len(xs) + len(name)
}
```

Move each field into a distinct binding. With `lin`, bind every field and
consume it exactly once on each path. With `aff`, you may omit fields.
After the first move, only the remaining moves in that opening sequence
can refer to `b`. Once another statement runs, the whole record and any
unbound fields are unavailable.

Passing a fresh struct to a single-use parameter also checks the caller.
Two consecutive `commit(b)` calls fail; one in each arm of an `if` is fine.
A bare transfer (`let c = b`) moves the same value to `c`.

### Returning a fresh struct

With `Batch` and `commit` as above, these named helpers produce a fresh
record on every return path:

```artex
fn make(k: i64) -> Batch {
    if k > 0 { Batch([k], "one") } else { Batch([], "empty") }
}
fn relay(k: i64) -> Batch {
    let b = make(k)
    b
}
fn submit(k: i64) -> i64 {
    let b = relay(k)
    commit(b)
}
```

The checker follows direct calls, immediately returned locals, and `if`
and `match` arms. `commit(make(1))` and `commit(make(2))` consume separate
records. A helper that returns an argument, stores a record before returning
it, or takes a recursive return path cannot establish freshness here.
Passing such a result to `commit` fails with `AX0013`. A caller forwarding
a parameter should declare it `lin Batch` or `aff Batch`.

These checks apply to concrete struct parameters. Call the consumer and
factory by their unshadowed names; function values do not carry this
ownership information. Ordinary shared results remain usable as before.
The check concerns the record itself and does not establish uniqueness of
its contents or generate destructors.

## Exclusive list parameters

`mut List[T]` gives a named helper exclusive access to a fresh local list
for the duration of a direct call. The helper can read its length and use
`push` and `set` as statements. Both operations return the list, so saving
or returning their result would let the borrow escape.

```artex
fn append(xs: mut List[i64], n: i64) -> i64 {
    push(xs, n)
    len(xs)
}

fn main() -> i64 {
    let xs = [1]
    let view = xs
    let n = len(view)
    append(xs, n)
    print(len(xs))
    0
}
```

The last read of `view` precedes `append`, so the program prints `2`.
Changing the final read to `len(view)` gives `AX0013` at the call. The
checker also rejects passing the same list in two argument positions.
Compute other arguments that read the list before the call.

Direct calls can also borrow a local list in either arm of an `if`.
After the `if`, a list can be borrowed again if both arms preserve the
same unique owner. For example, `if k > 0 { append(xs, 2) } else { 0 }`
allows another `append(xs, 3)` afterward. If either arm stores or returns
an alias of `xs`, the later loan fails. A new local named `xs` inside
one arm cannot restore ownership of the outer list.

### Repeated loans in loops

An outer list can be borrowed on successive iterations of a `while` or
integer range loop. Each call ends its loan before the next one starts:

```artex
fn fill(k: i64) -> i64 {
    let xs = [0]
    for i in 0..k { append(xs, i) }
    append(xs, k)
    len(xs)
}
```

The checker requires a fresh owner at entry and the same unique owner
after every path through the body, including nested loops. Storing `xs`
in another list after `append` fails with `AX0013`: the next iteration
could borrow an aliased list. This rule also applies when a loop might
run zero times. The verifier drops exact length information across the
loop because the number of mutations can vary.

Keep the list binding unchanged and compute bounds that read the list
before entering the loop. Loans of outer lists in collection iteration
and loops with `break` or `continue` are unsupported.

### Disjoint fields and element views

A local struct can lend two list fields to the same call if each field
was initialized with a separate fresh list. The checker follows the
declared field names even when the constructor arguments are reordered.

```artex
struct Pair { left: List[i64], right: List[i64] }
fn bump(xs: mut List[i64]) -> i64 { push(xs, 7) len(xs) }
fn main() -> i64 {
    let p = Pair(right: [3], left: [1, 2])
    let view = p.left
    bump(p.right)
    let n = len(view)
    bump(p.left)
    n - 2
}
```

`bump(p.left)` must follow the last read of `view`. The rule covers
fields of local constructors, including nested paths such as `p.left.rows`
when each intermediate struct was constructed inline. It does not infer
separate ownership from a struct parameter, an existing child record or
two fields initialized with the same list.

An element binding such as `let row = rows[i]` or `let row = get(p.left.rows, i + 1)`
can be a short-lived view of a fresh list. Indices may use integer literals,
local variables, parameters and `+`, `-` or `*`. Compute calls in a separate
binding first. Finish reading `row` before borrowing its list for mutation.
The index still needs to be in bounds at runtime. Two runtime indices are
never assumed to select distinct elements.

A local view may be read by `len` or a unary `ref` helper. Captures,
storage and unknown calls can prevent a later exclusive borrow. Nested
calls, forwarding `mut` parameters, borrowing the element itself for
mutation and returned views are unsupported. Exclusivity concerns the list itself; it does not
establish ownership of objects stored in its elements or enable automatic
destruction.

## Usage grades on parameters

| Written | Means | Violation |
|---|---|---|
| `lin` | used exactly once | used twice, or possibly not at all: `AX0013` |
| `aff` | used at most once | used twice: `AX0013` |
| `ghost` | erased at run time, for specifications only | using it in the body: `AX0013` ("ghost not erased") |
| `gr[n]` | used exactly `n` times | `AX0013` |
| `gr[a..b]` | used between `a` and `b` times | `AX0013` |

The keywords are named points of one scale: `ghost` is `gr[0]`, `lin` is `gr[1]`, `aff` is
`gr[0..1]`. The annotation goes before the type: `t: lin i64`, `x: gr[2] i64`.

Usage grades on function returns and struct fields are rejected. For example,
`fn take(x: lin i64) -> i64 { x }` checks how `take` uses `x`. Its caller can use
the returned integer more than once. Writing `-> lin i64` cannot yet impose a
usage rule on that caller.

A function-typed parameter may carry a grade too. A parameter `g: gr[1] () -> i64` is called
exactly once, so a `lin` value captured by a lambda passed for `g` is still used exactly
once. Without the grade, the checker must assume the lambda may run any number of times and
rejects the capture.

```artex
// lin: used exactly once.  aff: used at most once.  ghost: erased, spec only.
fn consume(t: lin i64) -> i64 {
    t + 1
}

fn maybe(t: aff i64) -> i64 {
    0
}

fn spec_only(w: ghost i64, x: i64) -> i64 {
    x
}

// counted grades: gr[n] is exactly n uses, gr[a..b] a range
fn widest(x: gr[2] i64) -> i64 {
    max(x, 0 - x)
}

fn stretch(y: gr[1..3] i64) -> i64 {
    y + y
}

// a parameter declared gr[1] is called exactly once, so a lin value
// captured by the lambda still counts as used once
fn call_once(g: gr[1] () -> i64) -> i64 {
    g()
}

fn spend(t: lin i64) -> i64 {
    call_once(fn() => t + 1)
}

fn main() -> i64 {
    print(consume(1))
    print(maybe(9))
    print(spec_only(3, 8))
    print(widest(-7))
    print(stretch(4))
    print(spend(41))
    0
}
```

*Snippet: `snippets/grades_1.ax`*

Output:

```
2
0
8
7
8
42
```

```artex
// Expected to FAIL `ax check`: a lin value is used twice.
fn twice_use(t: lin i64) -> i64 {
    t + t
}

fn main() -> i64 {
    print(twice_use(1))
    0
}
```

*Snippet: `snippets/grades_2_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `twice_use`: linear `t` used more than once
 --> docs/reference/snippets/grades_2_err.ax:3:5
  |
3 |     t + t
  |     ^
```

Dropping a `lin` value on some path is also `AX0013` ("may be dropped on a path").

## Where a graded value may not go

The checker counts the uses of a named parameter. A value that flows somewhere the checker
cannot follow would escape the count, so these flows are **refused** with `AX0013` instead of
trusted:

- passed to a function whose parameter declares no grade (including `Dyn`-typed and
  unannotated parameters): an ungraded parameter may use its argument any number of times;
- stored in a list, tuple, enum payload or struct field, or matched by a binding
  pattern outside the whole-struct case above (`let (a, b) = (t, 1)`);
- passed to a local lambda, a function-typed parameter without a grade, or a builtin that
  is not on the checker's consume-once list;
- used in a body that can reach a multi-shot operation (one declared `gr[2] ..`, see
  [effects](effects.md)): multi-shot handling re-runs the body, so even a use before the
  operation may run more than once.

A bare move (`let y = t`), a call to a function whose parameter declares a grade that honours
the argument's, an arithmetic use and `print` are accepted.

```artex
// Expected to FAIL `ax check`: a lin value passed to an ungraded parameter.
fn dup(x: i64) -> i64 {
    x + x
}

fn once(t: lin i64) -> i64 {
    dup(t)
}

fn main() -> i64 {
    print(once(4))
    0
}
```

*Snippet: `snippets/grades_5_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `once`: `t` (graded `lin`) is passed to `dup`, whose parameter `x` declares no grade — an ungraded parameter may use its argument any number of times, so the grade cannot follow it
 --> docs/reference/snippets/grades_5_err.ax:7:9
  |
7 |     dup(t)
  |         ^
help: declare the parameter with a grade that honours `lin` (e.g. `x: lin ..`), or consume `t` here instead
```

Declaring `fn dup(x: lin i64)` makes the call legal, and then `x + x` inside `dup` is the
error.

```artex
// Expected to FAIL `ax check`: a lin value stored in a list.
fn leak(t: lin i64) -> i64 {
    let xs = [t]
    get(xs, 0) + get(xs, 0)
}

fn main() -> i64 {
    print(leak(4))
    0
}
```

*Snippet: `snippets/grades_6_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `leak`: `t` (graded `lin`) is stored by `push` — a container may be read any number of times, so the grade cannot follow the value into it
 --> docs/reference/snippets/grades_6_err.ax:3:15
  |
3 |     let xs = [t]
  |               ^
help: Artex has no linear containers or fields yet; keep `t` in its graded binding and consume it directly
```

```artex
// Expected to FAIL `ax check`: a lin value passed to a local lambda.
fn once(t: lin i64) -> i64 {
    let f = fn(x) => x + x
    f(t)
}

fn main() -> i64 {
    print(once(4))
    0
}
```

*Snippet: `snippets/grades_7_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `once`: `t` (graded `lin`) is passed to `f`, which is not a unit fn with declared parameter grades nor a consume-once builtin (a local closure, a fn-valued parameter, or a builtin off the floor) — its uses of the argument cannot be counted
 --> docs/reference/snippets/grades_7_err.ax:4:7
  |
4 |     f(t)
  |       ^
help: pass `t` to a named fn whose parameter declares a grade (`fn g(x: lin ..)`)
```

```artex
// Expected to FAIL `ax check`: a lin value packed into a tuple and rebound by a pattern.
fn once(t: lin i64) -> i64 {
    let (a, b) = (t, 1)
    a + a + b
}

fn main() -> i64 {
    print(once(4))
    0
}
```

*Snippet: `snippets/grades_8_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `once`: `t` (graded `lin`) is stored in a tuple — a constructed value may be read any number of times, so the grade cannot follow it
 --> docs/reference/snippets/grades_8_err.ax:3:19
  |
3 |     let (a, b) = (t, 1)
  |                   ^
help: Artex has no linear fields yet; consume `t` directly instead of packaging it
```

```artex
// Expected to FAIL `ax check`: a lin value in a body that can reach a multi-shot operation.
effect Choice {
    gr[2] flip() -> Bool
}

fn pick(t: lin i64) -> i64 performs flip {
    let b = flip()
    if b { t } else { t + 1 }
}

fn main() -> i64 {
    print(0)
    0
}
```

*Snippet: `snippets/grades_9_err.ax`*

`ax check` output:

```
error[AX0013]: grade error in `pick`: `t` (graded `lin`) is live in a body that may perform multi-shot op `flip` — a multi-shot continuation replays the enclosing region from its top, so every use of `t` may run more than once
 --> docs/reference/snippets/grades_9_err.ax:8:12
  |
8 |     if b { t } else { t + 1 }
  |            ^
help: perform `flip` outside this fn and pass its result in, or consume `t` in a fn that performs no multi-shot op
```

These refusals are conservative on purpose: the language has no linear fields, linear
returns or `let lin` yet, so the value cannot be tracked and is not allowed to leave. Three
holes remain known: a graded value returned from a function and then used twice by the caller
is not caught; a graded value used before an operation handled by a one-shot, non-tail-resumed
handler runs twice on the interpreter tier (code before such an operation re-runs); and a
multi-shot operation reached only through a closure carries no row and is not seen.

## The `defect` grade

`defect k` after a return type declares that a function contributes `k` units of coherence
defect (a quantity the language tracks for approximate or numerical code). `defect <= k` is a
ceiling the body must respect. Sequencing adds, branching takes the worst arm. This is plain
grade arithmetic checked at `ax check`, with no solver.

```artex
// `defect k` says a function contributes k units of defect;
// `defect <= k` is a ceiling its body must respect.
fn step(x: i64) -> i64 defect 1 {
    x + 1
}

fn two_steps(x: i64) -> i64 defect <= 2 {
    step(step(x))
}

// branches take the worst arm, not the sum
fn either(c: Bool, x: i64) -> i64 defect <= 2 {
    if c { step(x) } else { step(step(x)) }
}

fn main() -> i64 {
    print(two_steps(0))
    print(either(true, 0))
    print(either(false, 0))
    0
}
```

*Snippet: `snippets/grades_3.ax`*

Output:

```
2
1
2
```

```artex
// Expected to FAIL `ax check`: the body accumulates 2 units against a ceiling of 1.
fn step(x: i64) -> i64 defect 1 {
    x + 1
}

fn too_much(x: i64) -> i64 defect <= 1 {
    step(step(x))
}

fn main() -> i64 {
    print(too_much(1))
    0
}
```

*Snippet: `snippets/grades_4_err.ax`*

`ax check` output:

```
error[AX0014]: grade error in `too_much`: defect bound exceeded: body accumulates 2 > declared defect <= 1
 --> docs/reference/snippets/grades_4_err.ax:6:4
  |
6 | fn too_much(x: i64) -> i64 defect <= 1 {
  |    ^
```

How the count is made:

- One thing after another adds. Of `if` and `match` the largest branch counts.
- A call counts what the function's own `defect` clause says. Without a clause its body is counted.
- A function given as a value counts where it is called: `twice(step, x)` is 2 when `twice` calls its argument twice.
- `for i in 0..10` with two written numbers counts one turn ten times. Any other loop, and any recursion, must add up to 0.
- An operation counts the largest of its handlers.
- **What cannot be counted is refused**, never taken for 0: a loop whose number of turns is not written there, a call of a parameter or of a value
  out of a list, an operation whose handler may resume more than once. The message says which it was.
- `defect k` is checked like `defect <= k`: the body may not add up to more than `k`. In a function that calls nothing with a defect,
  `k` is what you state about it, and nothing checks the number.

`defect` is a quantity of the grade system, unrelated to a runtime failure; do not confuse it
with a Failure or a Panic ([effects](effects.md)).

## Operation multiplicity

Operations carry a grade on how often a handler may resume them, written `gr[2] op()`;
`strict effect` makes the default exactly-once. See [effects](effects.md).

## Not yet available

- Run-time enforcement of grades: `ghost` is erased and the others are static checks only.
- Inference of grades for unannotated functions: an unannotated parameter carries no
  obligation, which is why a graded value cannot be passed to one.
- Linear containers, fields and returns, and `let lin`: graded values cannot be stored or
  returned and then tracked.
- Grades on struct fields (not exercised; only parameters and operations are documented
  here).

*Design notes: ADR-0074 (defect), ADR-0126 (multiplicity), ADR-0127 (counted grades), ADR-0157 (graded values refused where they cannot be tracked).*
