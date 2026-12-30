# Pitfalls

Sharp edges that remain. Items 1–14 were reproduced by running the snippet shown, and item 15
by small programs on both tiers, with the compiler as of **2026-12-13** (`490c59b`). Several older sharp edges were fixed on 2026-12-12 and
2026-12-13; they are listed at the end so that a reader of older material is not confused.

## 1. `i64` is a 63-bit integer

The type is named `i64`, but one bit of every integer is a tag, so the range is
-2^62 .. 2^62-1 (-4611686018427387904 .. 4611686018427387903). A larger literal is a compile
error, and arithmetic that leaves the range dies at run time (see [types](types.md)). Values
that need the full 64 bits, such as hashes, cannot be held in an `i64`; use
`wrapping_add`/`wrapping_mul` for modular arithmetic or `f64` for large magnitudes.

```artex
// Expected to FAIL `ax check`: i64 is a 63-bit fixnum, so 2^62 is not a literal.
fn main() -> i64 {
    let big = 4611686018427387904
    print(big)
    0
}
```

*Snippet: `snippets/pitfalls_1_err.ax`*

`ax check` output:

```
error[AX0030]: integer literal `4611686018427387904` exceeds the fixnum ceiling 4611686018427387903 (2^62-1: ints are tagged 63-bit fixnums)
 --> docs/reference/snippets/pitfalls_1_err.ax:3:15
  |
3 |     let big = 4611686018427387904
  |               ^
```

## 2. Strings are bytes

`len`, indexing and slicing count bytes, so non-ASCII text behaves surprisingly.

```artex
// Strings are byte sequences: len, indexing and slicing count bytes.
fn main() -> i64 {
    let s = "héllo"
    print(len(s))            // 6, not 5: é is two bytes
    print(s[0:1])
    print(s[1:2])            // half of é: not valid UTF-8
    print(ord(s[1]))
    print(len("日本"))
    0
}
```

*Snippet: `snippets/pitfalls_2.ax`*

Output (the third line is a lone byte, shown here as a replacement mark):

```
6
h
�
195
6
```

## 3. `push`, `insert` and `set` mutate, and names alias

`let b = push(a, 3)` does not make a copy: `a` and `b` are the same list. The same goes for a
second name bound to a dict. Make a copy with `std::list::append(xs, [])` or `dict_copy`.

```artex
// push, insert and set mutate in place; bindings alias, they do not copy.
use std::list::{append}

fn main() -> i64 {
    let a = [1, 2]
    let b = push(a, 3)       // b IS a
    print(a)
    let c = a
    push(c, 4)
    print(a)
    let d = dict()
    insert(d, "k", 1)
    let e = d
    insert(e, "j", 2)
    print(keys(d))
    // to copy, use a copying function
    let f = append(a, [])
    push(f, 99)
    print(a)
    print(f)
    let g = dict_copy(d)
    insert(g, "z", 0)
    print(keys(d))
    0
}
```

*Snippet: `snippets/pitfalls_3.ax`*

Output:

```
[1, 2, 3]
[1, 2, 3, 4]
[j, k]
[1, 2, 3, 4]
[1, 2, 3, 4, 99]
[j, k]
```

## 4. Native programs do not collect garbage by default

For native scratch allocations, `AX_MEMORY=manual` activates region arenas
without a collector. `AX_MEMORY=collected` enables the collector. The
measurements below describe the default and `AX_GC=1` builds.

A natively compiled program never frees heap memory by default. This loop builds 300,000
short-lived lists:

```artex
// Builds 300,000 short-lived lists. Without the collector none are freed.
fn main() -> i64 {
    var i := 0
    var keep := 0
    while i < 300000 {
        let tmp = [i, i + 1, i + 2]
        keep := keep + get(tmp, 1)
        i := i + 1
    }
    print(keep)
    0
}
```

*Snippet: `snippets/pitfalls_4.ax`*

Built plain, it reached 30 MB of resident memory (`/usr/bin/time -f %M`); built with
`AX_GC=1 scripts/ax build`, 10.6 MB, on the machine this page was written on. A long-running
or allocation-heavy program should be built with `AX_GC=1`, or should use `region`
([stdlib](stdlib.md)) for scratch work. The interpreter tier collects by default, but its loops
do not run in constant memory: this snippet ran out of a 6 GB address-space limit there
(item 15).

## 5. A `Dyn` value is checked only where it meets a declared type

`ax check` accepts a `Dyn` value wherever a type is declared. The program checks it when it
gets there, and stops with a named error if it is the wrong kind of value:

```artex
// A Dyn value is checked where it meets a declared type: here, the i64 parameter.
fn double(n: i64) -> i64 {
    n * 2
}

fn main() -> i64 {
    let anything: Dyn = 21
    print(double(anything))
    let text: Dyn = "text"
    print(double(text))
    0
}
```

*Snippet: `snippets/pitfalls_5_die.ax`*

`ax check` output: `ok`. `ax run` output:

```
42
error: type mismatch at the dynamic-to-typed boundary: argument 1 of `double` expects `i64`, but the Dyn value is a Str (ADR-0159)
  --> docs/reference/snippets/pitfalls_5_die.ax:10:18
   |
10 |     print(double(text))
   |                  ^
```

The check is shallow and happens at fixed places ([types](types.md) lists them). What it does
not see:

- A list passed for a `List[i64]` parameter is checked to be a list; its elements are checked
  one by one when they are read out, not when the list is passed.
- Only **declared** container types are checked on read. A list whose element type `ax check`
  inferred (`let xs = [1, 2]`) is not, so a `Dyn` holding a `Str` pushed into it comes back out
  unchecked (pushing `"three"` directly is a check error, see [types](types.md)):

```artex
// The element type of `xs` is inferred, not declared, so nothing checks what comes out of it.
fn main() -> i64 {
    let xs = [1, 2]
    let v: Dyn = "three"
    push(xs, v)
    print(get(xs, 2))
    0
}
```

*Snippet: `snippets/pitfalls_15.ax`*

Output:

```
three
```

- An unannotated lambda parameter, a generic `T`, an `f32` and an `Array` type are never
  checked. The elements of a list held in a `Dyn` are checked only when they are read out of a
  declared `List[T]` (item 15 has the consequences).
- A `Dyn` value used as a condition (`if`, `while`, a match guard, `!`, `&&`, `||`) must be
  exactly `true` or `false` (the integers `1`/`0`): `if x` with `x` a `Dyn` `5` or `"s"` stops
  the program (`` a condition expects `Bool` ``). There is no truthiness.

## 6. A Bool is not a number, and an integer never equals a float

A Bool is its own value when the program runs (ADR-0172), so it prints as `true` or `false`
wherever it appears, including after passing through a `Dyn` value, inside a list and as a
generic `T`, and it is never `==` an integer: through `Dyn`, `true == 1` is `false`. Ordering
or arithmetic on a Bool that passed through `Dyn` stops the program with a named error (the
checker already refuses the typed forms; see [types](types.md)). `bool_to_int(b)` is the one
conversion to a number. Likewise an integer is never `==` a float, although arithmetic and
ordering mix them.

```artex
// A Bool prints as true/false everywhere and never equals an integer; an int never equals a float.
fn pass(x: Dyn) -> Dyn {
    x
}

fn main() -> i64 {
    print(1 < 2)
    print("flag=${2 > 3}")
    print(pass(true))
    print(pass(true) == pass(1))
    print([true, false])
    print(2 == 2.0)
    print(itof(2) == 2.0)
    0
}
```

*Snippet: `snippets/pitfalls_6.ax`*

Output:

```
true
flag=false
true
false
[true, false]
false
true
```

## 7. `ax check` passes programs that fail when run

`ax check` reports an operation that reaches `main` with no handler around it, whether `main`
performs it directly or calls a function that declares it in `performs`:

```artex
// Expected to FAIL `ax check`: `main` calls a function that performs `ask`, and no handler
// encloses the call.
effect Ask {
    ask() -> i64
}

fn needs() -> i64 performs ask {
    ask() + 1
}

fn main() -> i64 {
    print(needs())
    0
}
```

*Snippet: `snippets/pitfalls_7_err.ax`*

`ax check` output:

```
error[AX0010]: type error in `main`: unhandled effect `ask` (performed by `needs`): no handler encloses it, and `main` has no caller to install one
  --> docs/reference/snippets/pitfalls_7_err.ax:12:11
   |
12 |     print(needs())
   |           ^
help: wrap the call in `with H { .. }`, where handler `H` has a clause for `ask`
```

It does **not** report the operation when the path to it goes through a function without a
`performs` clause, or a lambda. Those are the unchecked end of the
gradient ([effects](effects.md#what-the-check-does-not-see)), and the program stops when the operation is performed:
`` error: unhandled effect op `ask` — no enclosing `try`/`with` region handles it ``. A Failure
(an operation of type `-> Never`) that reaches `main` is accepted too: stopping the program is
what it means there.

An unknown handler name in `with` is an error:

```artex
// Expected to FAIL `ax check`: `with` must name a declared handler.
fn main() -> i64 {
    let r = with NoSuchHandler { 1 }
    print(r)
    0
}
```

*Snippet: `snippets/pitfalls_14_err.ax`*

`ax check` output:

```
error[AX0025]: `with NoSuchHandler`: the handler position must be a static handler name — `NoSuchHandler` is not a declared handler
 --> docs/reference/snippets/pitfalls_14_err.ax:3:18
  |
3 |     let r = with NoSuchHandler { 1 }
  |                  ^
help: declare it with `handler NoSuchHandler for E { .. }`, or import the module that does
```

Ordering a compound value is only caught when the program runs:

```artex
// `ax check` accepts ordering on compound values; the run dies named.
fn main() -> i64 {
    print(1 < 2)
    print([1] < [2])
    0
}
```

*Snippet: `snippets/pitfalls_13_die.ax`*

`ax check` output: `ok`. `ax run` output:

```
true
error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)
 --> docs/reference/snippets/pitfalls_13_die.ax:4:12
  |
4 |     print([1] < [2])
  |            ^
```

## 8. An operation named like a builtin hides the builtin

Once a program declares the effect operation `log`, every call `log(..)` in it performs the
operation, on both tiers, and the math builtin `log` is out of reach. A mock such as
`effect Files { write_file(..) }` therefore never runs the real builtin. (Before 2026-12-24 the
interpreter called the builtin, so this program printed `-inf` and a mocked write was real.)
A few names cannot be operations and are refused (`AX0031`): `list`, `push`, `len`, `get`,
`concat`, `to_str`, `index_at`, `slice_of`, `slice_from`, `fval` and `assert`, which the language's
own syntax calls, and the raw runtime calls such as `sys_exit`, `mem_alloc` and `fadd`:

```artex
// An operation named like a builtin (`log` is the math function). The operation wins.
effect Log {
    log(msg: Str) -> i64
}

handler Printer for Log {
    log(msg) => {
        print("log: ${msg}")
        let r = resume(5)
        r
    }
}

fn work() -> Dyn performs log {
    let r = log("start")
    print("r=${r}")
    r
}

fn main() -> i64 {
    let b = with Printer { work() }
    print(b)
    0
}
```

*Snippet: `snippets/pitfalls_8.ax`*

Output:

```
log: start
r=5
5
```

(Until ADR-0208 this program ran on the interpreter, because `Printer` does not resume in tail
position; a handler of ordinary operations now runs its body once, natively.)

A **function** may have any name, also that of a builtin or of something in the runtime (`fn pow`, `fn field`). In the module
that defines or imports it, the name is the function (ADR-0280).

Avoid builtin names for functions and operations (see the list in [stdlib](stdlib.md)).

## 9. A performing function kept in a list or a field runs on the interpreter

A lambda or a named function that performs an operation can be passed to a function: `map(xs, fn(x) =>
safe_div(8, x))` under `try` compiles natively (ADR-0215), because the compiler makes a copy of `map` for
that lambda. When the function is stored first and called later, the compiler cannot tell which one the
call reaches. The result is correct, only slower:

```artex
// A function that performs, kept in a list and called from there, under `try`: the compiler cannot
// see which function the call reaches, so the program runs on the interpreter tier.
effect Fail {
    raise(code: i64) -> Never
}

fn safe_div(a: i64, b: i64) -> i64 performs raise {
    if b == 0 { raise(1) } else { a / b }
}

fn first(fs: Dyn) -> Dyn {
    let f = get(fs, 0)
    f()
}

fn main() -> i64 {
    let r = try { first([fn() => safe_div(8, 2)]) } handle Fail(c) => 999
    print(r)
    0
}
```

*Snippet: `snippets/pitfalls_9.ax`*

Output:

```
note: not AOT-native — this program runs on the dynamic tier (the embedded interpreter, typically 2-100x slower): `safe_div` performs the unhandled effect op `raise` — the fn has no native form (neither this region's handler, an outer region, nor a `try` handles the op; handle it or drop the perform). See artex-5ccu, artex-17n0. (the native code would call a fn that has no native form here)
4
```

To stay native, pass the function straight to the one that calls it.

## 10. `argv(i)` out of range answers `""`

Reading past the last command-line argument is not an error:

```artex
// argv(i) past the last argument answers "" rather than failing.
fn main() -> i64 {
    print(len(argv(0)) > 0)
    print(len(argv(7)))
    print(argv(7) == "")
    0
}
```

*Snippet: `snippets/pitfalls_10.ax`*

Output:

```
true
0
true
```

Test `len(argv(i)) > 0` before using the result.

## 11. Under a handler that resumes more than once, code before an operation runs again

Each `resume` of an operation declared `gr[2]` or `gr[*]` runs the body of the `with` block from its start again, so side
effects before the operation repeat: `start` prints three times below. This is the same natively
and on the interpreter.

```artex
// `Twice` resumes more than once, so the code before the operation runs again: "start" prints
// three times.
effect Ask {
    gr[2] ask() -> i64
}

fn fib(n: i64) -> i64 {
    if n < 2 { n } else { fib(n - 1) + fib(n - 2) }
}

fn body() -> i64 performs ask {
    print("start")
    let a = ask()
    fib(24) + a
}

handler Twice for Ask {
    ask() => resume(1) + resume(100)
}

fn main() -> i64 {
    let r = with Twice { body() }
    print(r)
    0
}
```

*Snippet: `snippets/pitfalls_11.ax`*

Output:

```
start
start
start
92837
```

A `defer` in such a body runs once for each run, at its end.

The same repetition applies to changes: under such a handler, a `push` onto a list that existed before the handler happens again
for every resume. A `try`, and a handler of ordinary operations, run the body once, also when the clause works on after `resume`
(ADR-0208; before that they replayed it).

One thing is refused: a second run may not store to raw memory (`store64`, `mem_realloc`, ..) from before that run. Native code
cannot check this, so a program in which it could happen runs on the interpreter, after a one-line `note: not AOT-native — ...`
that names the cause (`ax check --native` lists all of them; `ax build --native-only` refuses instead, [tooling](tooling.md)).
The interpreter is slower: about 8 times for the `fib` below, and more where native code can keep a loop in registers. A
program that uses raw memory or a foreign call runs there on the reference evaluator, which is 20 to 200 times slower again
([tooling](tooling.md), `AX_INTERP`). If a program feels slow, look for the note line.

```artex
// The same fib(24), compiled natively with no effect handler involved.
fn fib(n: i64) -> i64 {
    if n < 2 { n } else { fib(n - 1) + fib(n - 2) }
}
fn main() -> i64 {
    print(fib(24))
    0
}
```

*Snippet: `snippets/pitfalls_12.ax`*

Output:

```
46368
```

## 12. Smaller things

- `"\u{e9}"` is `é`, and its `len` is 2: a `Str` is bytes, and the character is written as UTF-8. Character literals `'x'` do not
  exist.
- There is no field assignment (`p.x := 5`). A changed copy is `P(x: 5, ..p)`, with `..p` last.
- A name in a struct pattern is a field, not a position: `P(a, b)` is refused unless `a` and `b` are
  the fields ([data](data.md)).
- `ax check` cannot tell what a `Dyn` holds, so a `match` on one without a `_` is accepted. A value that no
  arm takes stops the program.
- `ax run` and `ax build` leave `.ll` files and an executable next to your source.
- Dicts print as `{N keys}`, not their contents; use `keys`, `get` and `std::dict::to_list`.
- `use mod` with no selector keeps the unit in the flat dialect, where private names are
  visible ([modules](modules.md)).
- A mismatched function type, or a lambda of the wrong arity, is reported inside a generated
  copy of the callee, with a mangled name and the position of the call in the callee
  ([types](types.md)).
- A line that starts with an operator continues the line before: `let x = 5` followed by a
  line `- 1` sets `x` to `4`. A line that starts with `[` or `(` is a new expression
  ([lexical](lexical.md)).
- `f(x) (y)`, with a space, is two expressions; `f(x)(y)` calls the result of `f(x)`. A name
  followed by `(` is a call with or without a space (`g (y)` calls `g`).
- `r.f(x)` is a method call even when `r` has a function-valued field `f`; call the field as
  `(r.f)(x)` ([functions](functions.md)).

## 13. Proof steps: `assert p` is not `assert(p, msg)`

- `assert x > 0` is a static proof step: `ax verify` gives it a verdict, nothing happens at
  run time. `assert(x > 0, "msg")` is the run-time builtin that stops the program. The parser
  tells them apart by the parenthesis: `assert` followed by `(` is the builtin, unless the
  closing `)` is followed by an operator (`assert (a + b) / 2 <= b` is a proof step). A
  `pure fn` or a lemma may not call the run-time builtin (`AX0034`).
- A lemma call or `assert` inside a statement-position `if` (`if c { lemma(x) }`) gives its
  fact after the `if` only as one side of a disjunction: `(c && fact) || !c`. It is usable
  after the join when the later step follows on both sides; otherwise use it inside the branch.
- A ghost statement inside a loop body is refused (`AX0034`); state the fact as the loop's
  `where` invariant.
- Only `pure fn`s may be called in a `where`, `decreases` or `assert` predicate. A `where`
  that called an ordinary function used to pass `ax check` (and was UNDECIDED at verify); it
  is now `AX0034`. Standard-library functions the check accepts are now marked `pure`
  ([stdlib](stdlib.md) lists which and why the rest are not).
- Five divisions in one obligation are more than the built-in solver lowers at once. A lemma
  that turns `x / 2` into linear bounds (`2 * h <= x && x <= 2 * h + 1`) lets a caller chain
  many of them ([verification](verification.md)).

## 14. Functions in specifications: what the solver sees of a call

A call to a `pure fn` or `spec fn` over integers and Bools inside a `where`, `assert` or lemma
statement is a term the solver reasons about (ADR-0161, round 2), but only as far as it was
told:

- Two calls are one value only when their arguments are known equal. `f(n - 1)` and `f(1)`
  under `n == 2` need a congruence step the solver may not afford next to several unfoldings
  (16 cases per obligation); `unfold f(n - 1)` rather than `unfold f(1)` names the term that is
  already there.
- A function's definition is unfolded once, at each mention in a lemma's statement and its
  asserts, and at each `unfold f(args)`. The calls the unfolding produces (`f(n - 1)` from
  `f(n)`) are not unfolded again by themselves.
- A function's contract is a fact only where its precondition is proved at that mention.
- No counterexample is reported for an obligation over a function call: it is PROVED or
  UNDECIDED.
- A `spec fn` cannot be called from run-time code (`AX0034`); write a `pure fn` when the
  program needs the value too, and `implement` the `spec fn` by it (ADR-0195).

## 15. Known holes and tier differences (measured 2026-12-13)

Each of these was reproduced on 2026-12-13 with a small program on both tiers (native
`ax run`, interpreter `axc interp-run`); the programs are not kept as snippets. Items marked
*bug* contradict a decision record and are expected to be fixed.

- A graded value returned from a function is unrestricted in the caller:
  `fn pass(x: lin i64) -> i64 { x }`, then `let u = pass(t)` and `u + u`, passes `ax check` and
  runs ([grades](grades.md)).
- After a loop that uses `break` or `continue`, the variables it updated are usually `Dyn`, so
  `flag + 1` with `flag: Bool` passes `ax check` after such a loop ([control](control.md)); since
  ADR-0172 it stops with a named error when it runs.
- A narrow integer inside a declared tuple or a generic type argument (`-> (u8, u8)`,
  `Option[u8]`) is not range-checked there; every other declared narrow place is
  ([types](types.md#narrow-integers)).
- `char_at(s, i)` past the end answers `""` (like `argv`, item 10), while `s[i]` dies.
- On the interpreter, loops and tail calls run in constant memory. The reference evaluator
  (`AX_INTERP=eval`, and programs with raw memory or foreign calls) does so only because the
  collector runs, which is the default there; with `AX_GC=0` it leaks about 1.3 KB per
  iteration of a small `while`. The interpreter is also still slower than native code.

## 16. `ax verify` models a declared fragment, and says when you leave it

`ax verify` reasons about integers and Bools on the statement spine (the profile
`artex-verify-2`, `ax verify --profile`). An obligation that turns on anything else reads
`OUTSIDE PROFILE`, naming the construct, rather than `UNDECIDED`. Some shapes leave the profile
without looking different:

```artex
// An `if` used as a value INSIDE an arithmetic expression hides it from `ax verify`: `max_v` is
// OUTSIDE PROFILE. Bound by a `let` of its own (`max_l`) or on the statement spine (`max_s`), the
// same `if` is proved.
fn max_v(a: i64, b: i64) -> i64 where result >= a {
    let m = (if a > b { a } else { b }) + 0
    m
}

fn max_l(a: i64, b: i64) -> i64 where result >= a {
    let m = if a > b { a } else { b }
    m
}

fn max_s(a: i64, b: i64) -> i64 where result >= a {
    if a > b { a } else { b }
}

fn main() -> i64 {
    print(max_v(2, 5))
    print(max_l(2, 5))
    print(max_s(2, 5))
    0
}
```

*Snippet: `snippets/pitfalls_16.ax`*

`ax run` prints `5` three times. `ax verify` (exit status 0):

```
ok, with 1 OUTSIDE PROFILE obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  refine     max_l: `result >= a` — PROVED [native, checked]
  refine     max_s: `result >= a` — PROVED [native, checked]
  refine     max_v: `result >= a` — OUTSIDE PROFILE (`… + 0` at 5:17 — an expression form the profile does not model)
  refine     2 fn refinement(s) proved (2 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (2 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  note       OUTSIDE PROFILE = the obligation turns on a construct the declared verification profile artex-verify-2 does not model (`ax verify --profile` lists it); not proved, and `ax verify --strict` fails on it
  receipt    2 proved (checked), 1 assumed, 1 not proved — assumed: the unbounded-integer model
```

The same holds for a value read from a record field, a call to a function that has no contract
and is not a `pure fn` over integers, a call under a `with` handler, and a branch condition or
match arm built from any of these: no refutation is made on a path that passes one. Read the `receipt` line
too: a run can be green while resting on a lemma or contract that is not proved, and the receipt
names it.

## Changed on 2026-12-30 (rows are checked where a function meets a function type)

- **A function that performs more than a function type states is refused** ([effects](effects.md#a-function-that-meets-a-function-type)).
  `pure(helper)`, where `pure` takes `() -> i64 performs` and `helper` logs, was accepted. Fields, lists, results and `let` had no check.
- **`with H { .. }` performs what the clauses of `H` perform.** A function with an empty row could log through its handler.
- **`let f: () -> i64 performs Log = helper` and `type Job = () -> i64 performs Log` parse.** An unknown name in the row of a field is refused.

## Changed on 2026-12-29 (functions that perform, given to functions)

- **A comma ends the row of a parameter.** In `fn run(f: () -> i64 performs recv, send)` the word `send` is a second parameter. The
  check says so where `send` is an operation. Write `performs (recv, send)`.
- **Calling a parameter that has a row counts for the row of its function.** `fn a(f: () -> i64 performs Net) -> i64 performs { f() }`
  was accepted and let `Net` escape. Handle it or declare it.
- **A name in a row that is no operation, effect or parameter in brackets is refused.** It was accepted and meant nothing.
- **A passed function reaches the innermost handler on both tiers.** With `fn attempt(f) { try { f() } handle Bad(n) => -1 }` called inside
  another `try` for `Bad`, native code caught the Failure in `attempt` and the interpreter in the outer `try` when `attempt` had a row.
- **`defer S` works for every statement in every block** ([control](control.md#defer)). `defer` at another place than the start of a function was
  refused.
- **The clause of a handler with no `resume` at all runs before the cleanup of the block it ends**, as it did when another clause of the
  handler resumed.
- **A slice of an f32 array is a list.** `v[1:3]` passed the check and died at run time. A matrix cannot be sliced, and the check says so.

## Changed on 2026-12-29 (small things in the way)

- **`-x` of the float `0.0` was `0.0`.** It is `-0.0` now, as in IEEE 754, on every tier and in a constant.
- **A `///` between two variants was a variant**, and inside an expression an error. Where no `fn`, lemma or macro follows, `///` is a
  comment like `//`.
- **`c::Red => ..` in a pattern, and `type A = m::T`, hid the declarations after them**: another module read "`second` is not pub in `q`".
  A path to a function in a pattern (`m::helper => ..`) took every value; it is an error.
- **`for k in 0..SEEN` with a constant** was "not imported" from its own module in a package.
- **`Result[(i64, i64), i64]`** and any other type with a tuple among its arguments was read as one with more arguments, which was a
  type error at an early `return Err(r)`.
- **`ax test` ran a file with a wrong constant, a type declared twice or a wrong macro.** It refuses what `ax check` refuses, in the
  same words.
- **`read_line()` made a system call for each byte of a file**, and its time grew with the square of the length of a line. A file is
  read in pieces now, and set back to the end of the line, so that `read_n` and a child process find the rest. A pipe has no way back
  and is still read byte by byte, in linear time; `std::stream` reads one in pieces.
- **An `if` or a `match` whose value nobody uses** needed branches of one type, so `{ add_str(b, s)  0 } else { 0 }`. The `0` is not
  needed now.
- **A function named like something in the runtime** (`field`, `copy`, `digits`, `round`) was refused with `AX0031`. Any name works
  now, and that of a builtin (`len`) as well (ADR-0280).
- **`std::str::to_upper("a")` without `use std::str`** said that no module defines `to_upper`. It says which `use` is missing. With a
  path to no module at all, `junk::helper(1)` called any `helper` of the program; it is an error too.
- **The lowest integer had no literal.** `-4611686018427387904` is one now, in patterns and contracts as well. A pattern may be any
  negative integer (`-1 =>`), which was a syntax error. At the start of a line, `-1 =>` is the next arm; `- 1` without the `=>` still
  goes on with the line before.
- **`"\u{1F600}"`** was an unknown escape. It is the character with that number.
- **The clauses of a handler that is never installed** stayed in the program, with all they call. They are left out now: `use std::fake`
  costs a program nothing until it installs one of its handlers.

## Changed on 2026-12-29 (names, mixed programs)

- **A parameter name twice in one list** (`fn(k, k)`, `fn f(a, a)`, `ask(k, k)`) was accepted, and LLVM refused to build it. It is
  `AX0009` now.
- **A `let` of a function is recursive also when a top-level function has its name.** In `let parse = fn(s) => parse(s) + 1` the inner
  `parse` is the local. Native code called the top-level function there, the interpreter the local. Give the local another name to wrap it.

## Changed on 2026-12-28 (a body that runs again is native, ADR-0252)

- A body under a handler that resumes more than once may print and change lists, and still compiles natively. It answers as before.
- `resume` in a loop of a clause, or in a function the clause calls, is native, and so is a `with` for an operation of result `Never`.
- A second run that stores to raw memory from before it, through a closure or in a clause, stops the program. Some of these gave an
  answer natively.
- An operation performed in the handler of its own `try` goes further out. The compiler used to run out of memory on it.

## Changed on 2026-12-28 (accepted before, refused now)

The check passed these programs, and then the later of two declarations won, a clause never ran, or the program
always died:

- a type, variant, field, effect, operation, handler or handler clause declared twice; one name for a struct and
  a variant (`struct Circle` and `enum Shape { Circle(..) }`);
- `enum E { A = 3 }`, `x: i64 where x > 0` as a field, `fn f((a, b): ..)`, and `return(x) => ..` in a handler:
  the language has none of them, and each message says what to write;
- an effect or operation that nothing declares, in `performs`, `handle` and `handler H for`. `performs` lists
  operations: `performs ask`, not `performs Ask`;
- a name bound twice in one pattern: `Q(a, a)`;
- `use` of a module that is not there, `use m::*` and `pub use`; a plain number for a C function (an address from `dlsym`) in `call3`; `Dict[i64, ..]`, since a key is a `Str`; `1 @ 2`; `for` over a dict literal;
- an array whose size is not the declared one: `fn g[M, N](a: Array[f32, M], b: Array[f32, N]) -> Array[f32, N] { a }`.
  A `where M == N` on a parameter makes them equal, and `a as Array[f32, N]` measures the array at run time.

## Changed on 2026-12-27 (every failure has a name, ADR-0220)

- **A full stack ended the program with a bare `Segmentation fault`** (exit 139). It now prints
  `error: the stack is full: the calls are nested too deeply` and exits with 1, on both tiers.
- **`ax run` and `ax test` ran the program with an unlimited stack**, so an endless recursion took all
  memory. The program now has the stack limit of your shell, as when you start it without `ax`. For a very
  deep recursion raise it first: `ulimit -s unlimited`.
- **A function and an effect operation of the same name in one file** passed the check, and every bare call
  went to the operation. Such a call is now `AX0023`.
- **A call through a local name that holds no function fell through on the interpreter** to a
  function, builtin or operation of that name. Both tiers now stop with
  `error: the called value is not a function, it is an i64`.
- **`t.2` past the end of a `Dyn` tuple, `let (a, b) = ..` on another value, and a function value
  called with the wrong number of arguments** now name their position natively too, in the words of
  the interpreter. So does every error of a built program that runs on the embedded interpreter.
- **`for x in d` on an empty `Str` or dict did nothing.** A `for` walks a list or an `f32` array;
  anything else is a check error, or a named error when it came through `Dyn`.
- **A native program printed the result of `main` when it was no integer**, so
  `fn main() { print("hi") }` printed `hi` twice. The result is dropped, as on the interpreter.
- `axc interp-run` refuses a builtin called with the wrong number of arguments, as `ax check` does.
- **A local named `len`, `get`, `push` or like another builtin broke the code around it.** Loops, list
  literals, `${..}` and slices call these builtins, and the call went to the local: a check error, or a
  wrong call. Any such name is now fine for a local. Your own call `len(x)` still means the local.
- **`let f: (i64) -> i64 = fn(a, b) => a + b` passed the check** and died at the first call. `ax check`
  now refuses a lambda whose number of parameters is not the one in its declared type.

## Changed on 2026-12-19 (Bool has its own run-time value, ADR-0172)

- **A Bool that lost its type printed as `1` or `0`.** A Bool is now its own value on both
  tiers, not the integer `1`/`0`: it prints `true`/`false` after passing through `Dyn`, inside a
  list, tuple, struct or enum printed whole (`print([true])` shows `[true]`, `print(Some(true))`
  shows `Some(true)`), and as a generic `T` (item 6).
- **`true == 1` was true through `Dyn`.** A Bool never equals an integer now, and ordering or
  arithmetic on a Bool that passed through `Dyn` stops with a named error (`<`/`<=`/`>`/`>=` on a
  Bool is not defined; arithmetic on a non-numeric value) instead of computing on `1`/`0`. This
  also catches `flag + 1` after a loop with `break`/`continue` (item 15) when it runs.
- **The boundary Cast could not tell a Bool from `0`/`1`.** A `Dyn` `1` crossing into a `Bool`
  parameter, `let`, result, field or element dies named ("the Dyn value is an i64"), and a `Dyn`
  `true` crossing into an `i64` dies named ("the Dyn value is a Bool"). A `Dyn` `0`/`1` used as a
  condition dies the same way (it used to pass).
- `isfix(v)` and `is_null(h)` answer a `Bool` (they answered an integer-shaped `Dyn`), so
  `isfix(v) == 1` is now a type error; write `isfix(v)`.

## Changed on 2026-12-13 (native code stops allocating for control flow)

Native programs allocate much less (ADR-0169); no output, error message, position or exit code
changed, and the interpreter is unchanged.

- An `if` or `match` statement that assigns `var`s, and a loop that carries several `var`s out
  (or uses `break`/`continue`), no longer builds a heap list per branch, per iteration or per
  loop exit: the values travel through stack slots.
- `s[i]`, `char_at(s, i)`, `chr(n)` and a one-byte `substr` return shared, preallocated
  one-byte strings, and `ord(s[i])`, `ord(char_at(s, i))` and `s[i] == "x"` (a one-byte
  literal, either side, `!=` too) read the byte without building a string. `s[i]` out of range
  still dies with the same message and position.
- A string literal and a constructor without fields (`Nil`, `None`) are constants: evaluating
  one allocates nothing. They live in read-only memory, so writing into a literal's bytes
  through the raw memory intrinsics (`store8`, `store64`) now crashes instead of changing that
  literal for every later use; `std::sb` and `std::wire` never did this.
- The smallest runtime functions (`len`, `get`, `push`, `ord`, field reads, closure entry) are
  inlined into the program.

Item 4's advice still stands for programs that allocate data, but scanning loops no longer
need the collector: the ledger application now runs in about 90 MB without it (was 2.4 GB).

## Changed on 2026-12-13 (the verify walk)

`ax verify` refuted correct code because the walk that builds obligations lost what a path
knows; the engines and the certificate checker only see the obligation, so they could not
notice. Fixed ([verification](verification.md), "What a path knows"):

- **`if a && b`, `if a || b`, `if !c` and `if ok` (a Bool `let`) dropped the condition.**
  `if k <= 0 || k >= 5 { 1 } else { k }` with `where result > 0` was `REFUTED [native, checked]`.
  The condition is now a fact of each branch (its negation, by De Morgan, of the other).
- **A branch that never returns was read as a value.** `if r < 0 { bug(..) } else { r }` with
  `bug` a `-> Never` operation (or `panic`, `exit`, `assert(false, ..)`, a `-> Never` function
  whose body never returns) is now vacuous on that branch. A match arm knows the earlier arms
  did not match.
- **Loop invariants ignored `if`s in the body**, and a `:=` inside an `if` broke any invariant
  (`AX0022` on `if s == 0 { acc := acc + s }` with `where acc == 0`). An invariant may now also
  name a parameter or an enclosing `let` the loop does not assign.
- **Facts of a nested `if` were lost at its join** (in lemmas: an `assert` or lemma call inside
  a statement-position `if`). After `if c { A } else { B }` the path holds
  `(c && facts(A)) || (!c && facts(B))`; a `let` bound to an `if`/`match`/block likewise. The
  former item 16 example (`let m = if a > b { a } else { b }`) is now proved.
- **`ax verify` died with an overflow trap** on `id(4611686018427387903)` when `id` has a `where`
  on its parameter. An obligation with a constant or coefficient beyond 2^32 is now UNDECIDED
  (`coefficient out of range`).
- **A self-recursive `pure fn` with a proved `decreases`** read `PROVED … modulo the contract of
  `f` as used in ghost code`; it is plainly PROVED, like the same function without `pure`.
- **Smaller:** positions in a multi-module program counted from the start of the assembled unit
  (an imported module's length shifted every line); a loop inside a function that declares
  `performs fail` was reported as `CAN FAIL via an un-declared raise`; the `certs` line counted a
  can-fail witness as "refuted"; `--cert`/`--receipt` were ignored next to `--lean`/`--oracle`; a
  spec-fn call in a parameter's `where` put every call site outside the fragment; a postcondition
  of three or more clauses with `/`/`%` was UNDECIDED while each pair proved (it is one
  obligation per conjunct now).
- **New:** a condition the verifier cannot read (a call to a function with no contract, a match
  on a string) makes no refutation on its path (OUTSIDE PROFILE, naming it), and every REFUTED
  postcondition over `i64` parameters is replayed by running the function on the counterexample;
  one that does not replay is an `INTERNAL ERROR`, never a REFUTED.

## Changed on 2026-12-28 (where errors are printed)

- **A program that dies prints its error on standard error**, compiled or interpreted: an index out
  of bounds, a division by zero, an unhandled effect, a full stack, out of memory. It went to
  standard output, into the middle of the program's own output; only `panic` and `assert` used
  standard error. The exit status is as before. A script that searched the output for the error
  needs `2>&1`.
- The compiler's own errors, warnings and notes go to standard error too ([tooling](tooling.md)).

## Changed on 2026-12-24 (element writes, ADR-0167)

- **`push`, `set` and `insert` check the value against a known element type.** `push(ys, 3)`
  with `ys: List[Str]`, `insert(d, "k", "v")` with `d: Dict[Str, i64]`, and
  `push(xs, "three")` with `let xs = [1, 2]` are `AX0005`. They passed `ax check` before. To hold
  mixed values, declare the container `List[Dyn]` or `Dict[Str, Dyn]`
  ([types](types.md)).
- **A builtin given a `Dyn` of the wrong kind stops the program with a named message.**
  `len(v)`, `concat(v, "x")`, `push(v, 1)`, `keys(v)` and similar with `v` the integer `4096`
  crashed natively and gave a made-up answer (`0`, `"x"`, `[1]`) on the interpreter.

## Changed on 2026-12-13 (typed data, ADR-0170)

- **An element read out of a declared container has the element's type.** With
  `ps: List[Posting]`, `ps[i].amount`, `get(ps, i).amount`, `let p = get(ps, i)` then
  `p.amount`, and `for p in ps { total := total + p.amount }` all pass `ax check` (they were
  `AX0005`, "the receiver's struct type is statically unknown"). So do `Dict[K, Posting]`
  values, nested typed fields (`ledger.txns[i].postings[j].amount`), tuple slots, payloads bound
  by `match`, and calls through function values. The element type is now *checked*: a wrong
  field name, or using a `Str` field as a number, is a check error where it was accepted
  through `Dyn` before.
- **A field read on an unannotated or `Dyn` value is allowed** and resolved by name when the
  program runs, on both tiers; a value without the field dies named and positioned
  ([data](data.md#field-access-and-update)). A bare type parameter still has no fields.
- **The binder of `try .. handle E(e) => ..` has the operation's declared parameter type** (when
  every operation of `E` declares the same first parameter type; otherwise `Dyn`). An error in
  the arm is reported at the arm, not at the function's name ("type error in try").
- **`var x: T := e`** declares a typed rebindable; every `x := ..` is checked against `T`.
  `var x: T = e` is now an `AX0018` error with the fix (it was accepted, then reported as a
  missing `var` at the next `:=`) ([bindings](bindings.md)).
- **String escapes:** `\r`, `\0` and `\xNN` are recognised; any other escape is an error (it
  was kept as written) ([lexical](lexical.md#string-escapes-and-interpolation)).
- **Reading a directory as a file:** `read_file_opt` answers `None` and `read_file` dies
  named. Both answered a string of length -1, whose printing aborted the native program and
  crashed the interpreter. Any failed read (an I/O error mid-read included) is the named death;
  a file that shrinks while read gives the bytes actually read. `std::io::file_readable(path)`
  is new; `path_exists` is unchanged (true for a directory).
- **`axc interp-run f.ax a b`**: `argv(1)` is `a` and `argv(0)` the source path, as for a native
  build (it read the interpreter's own command line: `argv(1)` was `interp-run`), and the
  arguments now reach the program (they were dropped).

## Changed on 2026-12-13 (receipt, profile, purity)

- **Every `ax verify` report ends with a `receipt` line** (when it judged anything): proved with
  a checked certificate, assumed (named), not proved. `ax verify --receipt out.json` writes the
  full receipt ([verification](verification.md#the-receipt-what-a-run-established), ADR-0164).
  A test or script that compared a whole report byte for byte gains that line.
- **Some `UNDECIDED` verdicts now read `OUTSIDE PROFILE`**: a variable divisor, a field read, an
  opaque call result, a call under a handler, a loop with no invariant (item 16). They are still
  not proved and still exit `0`; `--strict` fails on them as it did. In the tour, the examples
  and the reference snippets no verdict changed.
- **`pure fn` accepts loop accumulators, calls of function-typed parameters and `break`**
  ([verification](verification.md), ADR-0161 round 3). Passing an impure function to a pure
  higher-order function from pure code is now an `AX0034` error naming the argument. 65 more
  library functions are `pure fn` (225 of 381, [stdlib](stdlib.md)); nothing changed at run time.

## Changed on 2026-12-13 (tier agreement)

Each of these was a difference between the native tier and the interpreter; both tiers now give
the same answer or the same named, positioned error (ADR-0152). `tieragree_tests.ax` pins them.

- A `match` with no matching arm in a function's result position now stops the program on the
  interpreter too (it answered `0`), also with a `Str` scrutinee or a guarded arm.
- A `Dyn` value used as a condition, a match guard, or an operand of `!`, `&&`, `||` is checked
  to be a Bool (`1` or `0`); a `Dyn` string there was true natively and false interpreted. A
  declared `Bool` parameter, `let` or result now also refuses a `Dyn` integer other than `0`/`1`
  (it accepted any integer).
- A function with type parameters or a declared `performs` row, called through a value, checks
  its typed parameters when entered, like every other function.
- `"a" < 1` through `Dyn` values stops the program (`between a Str and a number is not
  defined`); it answered `0` natively and `1` interpreted.
- An `f32` array prints as its elements (`print([1.0, 2.5])` is `[1.0, 2.5]`), and an
  `Array[f32, n]` bound by a typed `let` works like an untyped one (`len`, `a[i]`, `for`).
- `axc interp-run` refuses a function named like a runtime export (`AX0031`), as `ax check` does.
- A non-`Str` dict key in `insert`, `has` or `get` now names its position natively too.
- An operation with no handler reads `` error: unhandled effect op `ask` — no enclosing
  `try`/`with` region handles it `` on both tiers.
- A function called only from a match guard no longer breaks the native build
  (`use of undefined value`).
- `axc interp-run` runs with the collector on (as `ax run` already did for the programs it hands
  to the interpreter): a 300,000-iteration `while` now peaks at about 23 MB instead of 3.3 GB.
  The interpreter and the compiler also allocate less: a `match` arm test no longer creates a
  string for the variant name (interpreted loops about 4x faster, the self-compile 21% faster).

## Changed on 2026-12-13 (native under abort handlers, ADR-0166)

- A `try` no longer sends a program to the interpreter because a called function has a typed
  `let`, can `panic`, pushes onto a list it was given, or prints: a `try` never replays, so its
  body compiles to an early exit. A handler that resumes in non-tail position allows typed
  `let`s and `panic` too.
- `continue` in a loop whose body can fail, and a perform used directly as a `match`
  scrutinee, now build natively (`ax build` used to refuse them although `ax check` passed).
  Any program that passes `ax check` and still has no native form now falls back to the
  interpreter with the note rather than failing the build.
- The fallback note names the region, the construct, its position and the reason. New:
  `ax check --native`, `--native-only` and `AX_NATIVE_ONLY=1` ([tooling](tooling.md)).
- An abort out of a `with Region { .. }` now closes the region on the native tier (before, the
  arena stayed open: 20,000 such aborts held 925 MB under `AX_GC=1`).
- Item 9's dictionary-key crash is gone: the program runs on the interpreter instead.

## Changed on 2026-12-13 (later)

- `spec fn`, `unfold f(args)`, and calls to pure functions inside specifications (ADR-0161,
  round 2; [verification](verification.md)). `spec` and `unfold` are contextual words: existing
  names keep working.
- Library functions the purity check accepts are now declared `pure fn` ([stdlib](stdlib.md));
  no run-time behaviour changed.
- `ax doc` lists `spec fn`s and lemmas; `ax spec` renders a refinement that calls a function.
- The built-in solver also tries a product multiplied out over monomials, and decides a
  comparison between constants as it builds its case split: some obligations that were
  `PROVED by z3 only` are now proved natively (none changed verdict in the tour, the examples or
  the oracle corpus).
- A lemma call or `assert` inside the arm of a statement-position `if` with several statements
  now reaches the end of that arm (it did only when it was the arm's sole statement).

## Changed on 2026-12-13

- **A Bool printed as `1` or `0` everywhere.** A Bool whose type is known now prints `true` or
  `false` in `print`, `to_str` and `${}` (only one that lost its type still prints a number,
  item 6).
- **Code inside a loop body was barely type-checked.** Variables used inside a `while` or `for`
  body were treated as `Dyn` there, so `flag + 1` with `flag: Bool`, or passing a `Str` to an
  `i64` parameter, was accepted inside a loop and refused outside it. Loop bodies are now
  checked exactly as the same code outside a loop ([control](control.md), ADR-0163).
- **More `Dyn` crossings were unchecked.** Since 2026-12-12 a `Dyn` value is checked where it
  meets a typed parameter, `let`, result or field (listed below). Now so are a function called
  through a value, a typed lambda parameter, the value a handler clause ends a `with` with, an
  explicit `x as T`, and an element read out of (or a `Dyn` value written into) a declared
  `List[T]` or `Dict[K, V]` (item 5, [types](types.md), ADR-0159 round 2).
- **`x as i64` was refused.** `as` with a named type is now the explicit, checked form of the
  same check: `get(cfg, "port") as i64` stops the program if the value is not an integer.
  `5 as f64` is still a check error: `as` converts nothing (use `itof`).
- **The interpreter's test runner reported failures as passes.** On the interpreter tier
  (`ax test` on a unit that runs there, after a `note:` line), a test whose body stopped with a
  run-time error (an unknown function, a failed `Dyn` check, `get` out of range, division by
  zero, an unhandled effect) printed `PASS`. So did every test in a unit whose import could not
  be found, and a unit that did not parse ran no tests and passed. These are now failures, and a
  test that calls `exit(0)` fails on both tiers ([tooling](tooling.md#testing)).
- **`ax test` ran files that `ax check` rejects**, on the interpreter, and could exit 0. It now
  prints the diagnostic and runs nothing ([tooling](tooling.md#testing)). `assert` on a comparison
  now shows both sides.
- **`get(fs, 0)(10)` did not call the function.** The interpreter printed `<closure>` and a
  native program printed nothing: the `(10)` was read as a second argument to `print`. Call
  syntax now works on any expression; an argument followed by anything but `,` or `)` is a
  parse error ([functions](functions.md)).
- **A line starting with `[` indexed the line before.** `let a = f()` followed by a line
  `[1, 2]` was read as `f()[1, 2]`; a line starting with `[` or `(` is now a new expression
  ([lexical](lexical.md)).
- **A `let` at the end of a loop body crashed `ax check`** with an internal `index out of
  bounds` message, as did an empty loop body. The `let` is now the named error a trailing `let`
  gets in any block; an empty loop body does nothing ([control](control.md)).
- **Calling a value that is not a function passed `ax check`** (`let k = 3` then `k(4)`) and
  crashed natively. It is now a check error.
- **A literal list's length was unknown to `ax verify`.** `at([1, 2, 3], 5)` read UNDECIDED; a
  literal argument's length is now known, so that call is REFUTED (and a let-bound literal gives
  `len(xs) >= 3`) ([verification](verification.md), ADR-0161).
- **A length bound through `/` survived a `push`.** `ax verify` dropped a hypothesis such as
  `len(xs) <= 3` once the list could have grown, but not `len(xs) / 2 <= 3`: after eight pushes
  a false postcondition `len(xs) / 2 <= 3` read `PROVED`. Such a hypothesis is now not used
  (the obligation reads UNDECIDED). The certificate checker found it ([verification](verification.md), ADR-0164).

## Changed on 2026-12-12

Older material (earlier drafts of this reference, the style guide, issue discussions) may
describe these as sharp edges. They no longer are:

- **Out-of-range reads answered `0`.** `get(xs, 10)`, `xs[7]`, a string index past the end, a
  missing dict key, `read_file` on a missing file, `10 / 0`, `10 % 0` and an integer `match`
  with no matching arm all now stop the program with a named, positioned message on both
  tiers (one interpreter exception for `match`, item 15). Total forms: `get_or`, `std::list::get_opt`, `has`, `std::io::read_file_opt`,
  `path_exists`. Slicing (`s[a:b]`) still clamps.
- **Integers wrapped silently at 2^62.** Overflow now dies named; `wrapping_add`,
  `wrapping_sub` and `wrapping_mul` wrap on purpose. The most negative value prints correctly.
- **`List[i64]` did not check element types.** `let xs: List[i64] = ["a"]`, `Dict[K, V]`
  mismatches, function-type and lambda-arity mismatches, out-of-range narrow-int literals
  and wrong builtin arity are check errors.
- **Arithmetic on unannotated or `Dyn` values differed between native and interpreter.**
  `plus(2.5, 1.0)` printed a meaningless integer natively; both tiers now agree and answer
  `3.5` ([types](types.md)).
- **`ax verify` exited `0` on a refuted obligation, printed nothing for an unprovable result
  refinement, and ignored a refinement mentioning `len(..)`.** Every obligation now has a
  PROVED, REFUTED or UNDECIDED line and a refuted one exits `1` ([verification](verification.md)).
- **Garbage in a `where` was accepted.** It is now a check error.
- **A `Dyn` value crossed into typed code unchecked.** A `Dyn` value passed to a typed
  parameter, a typed `let`, a declared result or a typed field was trusted: a `Str` passed to an
  `i64` parameter printed a meaningless number natively. It is now checked where it crosses, on
  both tiers ([types](types.md), ADR-0159).
- **The same program verified differently with and without Z3.** Products such as `x * x`
  were decided only by Z3, `%` and `/` not at all, and with Z3 installed every obligation
  containing `!=` was silently undecided (the query sent to Z3 did not parse). The built-in
  solver now decides products, and `/` and `%` by a constant, with the run-time semantics
  (truncating division); each verdict names its engine, and `ax verify --no-z3` runs the
  built-in solver alone ([verification](verification.md), ADR-0162).
- **A Bool was a number.** `true + 3` ran and printed `4`, `let b: Bool = 5` was accepted, and
  `if 5 { .. }` was a valid condition. `Bool` is now its own type at check time: arithmetic
  and ordering on a Bool, a non-Bool condition, and a Bool/`i64` mismatch are `AX0005`. Use
  `n != 0` and `bool_to_int(b)` to convert ([types](types.md), ADR-0160).
- **A `lin`, `aff` or `gr[n]` value could escape counting** by being passed to an ungraded
  parameter, stored in a list or tuple, rebound by a pattern, passed to a local lambda, or
  used in a body that can reach a multi-shot operation. Each is now a check error
  ([grades](grades.md)).

*Design notes: ADR-0154 (the soundness floor), ADR-0155 (verify verdicts), ADR-0156 (integer fast path), ADR-0157 (graded values), ADR-0159 (the Dyn-to-typed boundary cast), ADR-0119 (collector tiers), ADR-0149, ADR-0160 (Bool is a type), ADR-0161 (proof authoring), ADR-0162 (native solver, Z3 as oracle), ADR-0163 (loop bodies are typed), ADR-0164 (certificates, Lean as oracle).*
