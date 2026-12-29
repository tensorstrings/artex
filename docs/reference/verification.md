# Verification

Verification in Artex is opt-in and layered. `ax check` runs the type, effect and grade
checks you have already seen. `ax verify` adds a prover for **refinements**: predicates
written with `where`.

## `where` refinements

A `where` clause on a parameter states what the caller must provide; a `where` on the result
states what the body must establish (`result` names the returned value):

```
fn inc(x: i64 where 0 <= x) -> i64 where 0 <= result { x + 1 }
```

The predicates are integer arithmetic (`+`, `-`, `*`, and `/` and `%` by a nonzero constant),
comparisons, `&&`, `||` and `len(..)`. `ax verify` judges each function body against its result
predicate and each call site against the callee's parameter predicates, and prints **one
verdict line per obligation**:

| Verdict | Meaning |
|---|---|
| `PROVED [native, checked]` | discharged by the built-in solver, and its certificate accepted by the independent checker (below) |
| `PROVED by z3 only` | the built-in solver could not decide it; the external solver Z3, when installed, proved it |
| `REFUTED [native, checked]` / `REFUTED by z3 only` | proven false: every value that can reach the point violates the predicate, or a counterexample exists using only values the `where`s allow. The built-in solver refutes only on a concrete integer input it has evaluated against the predicate, and the checker re-evaluates that input |
| `UNDECIDED` | inside the verification profile, neither proved nor refuted, with the reason: the counterexample depends on a value nothing constrains (an unrefined parameter, a length, a callee's postcondition that is too weak), or the built-in solver cannot decide it and Z3 is absent, gave up, or was disabled |
| `OUTSIDE PROFILE (<construct> at L:C — <row>)` | the obligation turns on a construct the declared profile `artex-verify-2` does not model (a record field, a string, an opaque call, a variable divisor, an effect, ...): the construct is named and positioned, with the profile row it falls under ([below](#the-verification-profile-artex-verify-2)) |

The built-in solver is written in Artex (`compiler/selfhost/lia.ax`): linear integer arithmetic
by Fourier–Motzkin elimination with case splits, `/` and `%` by a constant rewritten exactly
into linear constraints, products bounded by facts about their factors (signs, bounds, squares,
small ranges), and a bounded search for a counterexample. Z3 is consulted only for what it
leaves undecided, and the summary lines count the two engines apart. `ax verify --no-z3` (or
`AX_NO_Z3=1`) runs the built-in solver alone, so a report reads the same on a machine with or
without Z3.

### Certificates: every built-in verdict is checked

The built-in solver does not just answer; for every `PROVED` and `REFUTED` it gives `ax verify` a
**certificate**, and a small, separate checker written in Artex
(`compiler/selfhost/cert.ax`) re-verifies it with arithmetic only — no search, every integer
bounded and every sum and product overflow-checked. A `REFUTED` certificate is the
counterexample, re-evaluated against the predicate. A `PROVED` certificate records why: the
fresh names that stand for `x / k`, `x % k` and products, the facts assumed about them (the
truncating-division bounds, square and sign facts, factor bounds each with its own proof), and,
for every case of the hypotheses and the negated goal, a derivation of `0 < 0`-style
contradiction by non-negative combinations and integer rounding. `[native, checked]` on a
line and the `certs` summary line say the checker accepted them. A certificate the checker
rejects is an internal error, never a silent `PROVED`: the obligation reads
`UNDECIDED (INTERNAL ERROR: …)`, the report ends with an `INTERNAL ERROR` line naming the
obligation, and `ax verify` exits `1` with `verify FAILED: INTERNAL ERROR`.

`ax verify --cert out.json f.ax` also writes every checked certificate, one JSON record per
distinct condition (`{"verdict", "obligation": {"hyps", "goal"}, "certificate"}`; the format is
in ADR-0164, for bits in ADR-0260). `ax verify --lean dir f.ax` writes `dir/<stem>.lean`: each condition as a Lean 4
theorem over `Int` (Artex `/` and `%` as `Int.tdiv` / `Int.tmod`), and each `PROVED` certificate
replayed step by step for Lean's kernel to check. `scripts/ax-lean-oracle.sh` runs Lean over the
oracle corpus and fails on any disagreement; it skips, with exit 0, where no Lean is installed.

The exit status follows the verdicts: any `REFUTED` makes `ax verify` print `verify FAILED`
and exit `1`; `UNDECIDED` alone exits `0` and the headline says
`ok, with N UNDECIDED obligation(s) — not proved`; a bare `ok` means everything stated was
proved. `OUTSIDE PROFILE` counts like `UNDECIDED`: not proved, exit `0`, named in the headline.
`ax verify --strict` also exits `1` on `UNDECIDED` and on `OUTSIDE PROFILE`. A predicate that is
not a predicate is already an `ax check` error (below). The last line of every report that judged
something is the `receipt` summary ([below](#the-receipt-what-a-run-established)).

```artex
// `where` refines a parameter or the result. `ax verify` proves them.
fn inc(x: i64 where 0 <= x) -> i64 where 0 <= result {
    x + 1
}

fn clamp_low(x: i64) -> i64 where 0 <= result {
    if x < 0 { 0 } else { x }
}

fn main() -> i64 {
    print(inc(4))
    print(clamp_low(-5))
    0
}
```

*Snippet: `snippets/verification_1.ax`*

`ax run` output:

```
5
0
```

`ax verify` output:

```
ok
  failures   no un-declared Failure surface
  callsite   inc: `0 <= x` for param `x` at 11:11 — PROVED [native, checked]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     clamp_low: `0 <= result` — PROVED [native, checked]
  refine     inc: `0 <= result` — PROVED [native, checked]
  refine     2 fn refinement(s) proved (2 native, 0 by z3 only)
  certs      3 native verdict(s) certificate-checked (3 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    3 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

Refinements are **not** checked when the program runs. `ax run` of a program that violates
one just runs it:

```artex
// `ax verify` refutes a call that cannot satisfy the callee's `where`.
// `ax run` still runs it: refinements are not checked at run time.
fn inc(x: i64 where 0 <= x) -> i64 where 0 <= result {
    x + 1
}

fn main() -> i64 {
    print(inc(-3))
    0
}
```

*Snippet: `snippets/verification_3.ax`*

`ax run` output: `-2`. `ax verify` output (exit status 1):

```
verify FAILED: 1 refuted, 0 unparsed, 0 undecided obligation(s)
  failures   no un-declared Failure surface
  callsite   inc: cannot prove `0 <= x` for param `x` at 8:11 — REFUTED [native, checked] (a caller value reaching this site violates the callee's `where`)
  callsite   0/1 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     inc: `0 <= result` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (1 proved, 1 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    1 proved (checked), 1 assumed, 1 not proved — assumed: the unbounded-integer model
```

### A false postcondition is REFUTED

A result predicate that the body cannot establish for any admitted input gets its own line:

```artex
// A postcondition that is false: `ax verify` prints REFUTED and exits 1.
// `ax run` still runs the program.
fn bad(x: i64 where 0 <= x) -> i64 where result < x {
    x + 1
}

fn main() -> i64 {
    print(bad(3))
    0
}
```

*Snippet: `snippets/verification_6.ax`*

`ax run` prints `4`. `ax verify` output (exit status 1):

```
verify FAILED: 1 refuted, 0 unparsed, 0 undecided obligation(s)
  failures   no un-declared Failure surface
  callsite   bad: `0 <= x` for param `x` at 8:11 — PROVED [native, checked]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     bad: `result < x` — REFUTED [native, checked] (no input admitted by `bad`'s `where`s establishes it)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (1 proved, 1 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    1 proved (checked), 1 assumed, 1 not proved — assumed: the unbounded-integer model
```

### An unconstrained value is UNDECIDED

`twice` below calls `inc` with `n`, which has no `where` of its own. A caller could pass a
negative `n`, but nothing says one will, so the obligation is not refuted:

```artex
// An argument that nothing constrains is UNDECIDED, not REFUTED.
fn inc(x: i64 where 0 <= x) -> i64 where 0 <= result {
    x + 1
}

fn twice(n: i64) -> i64 {
    inc(n) + inc(n)
}

fn main() -> i64 {
    print(twice(3))
    0
}
```

*Snippet: `snippets/verification_7.ax`*

`ax verify` output (exit status 0):

```
ok, with 2 UNDECIDED obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  callsite   inc: cannot prove `0 <= x` for param `x` at 7:5 — UNDECIDED (a counterexample needs a value of `n` that no in-fragment `where` of `twice` rules out — add one to decide)
  callsite   inc: cannot prove `0 <= x` for param `x` at 7:14 — UNDECIDED (a counterexample needs a value of `n` that no in-fragment `where` of `twice` rules out — add one to decide)
  callsite   0/2 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     inc: `0 <= result` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      1 native verdict(s) certificate-checked (1 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    1 proved (checked), 1 assumed, 2 not proved — assumed: the unbounded-integer model
```

`ax verify --strict` prints the same report under the headline
`verify FAILED (--strict): 2 undecided obligation(s)` and exits `1`. Adding `where 0 <= n` to
`twice` turns both lines into `PROVED`.

### What a path knows

An obligation is the path that reaches it plus the claim. Every way a function can branch adds
to the path; a branch that never returns ends it:

- **Conditions** written with `&&`, `||` and `!`, a Bool `let` (`let ok = 0 < k && k < 5`
  then `if ok`), a Bool parameter, a Bool `pure fn`, and comparisons. In
  `if k <= 0 || k >= 5 { 1 } else { k }` the `else` branch knows `0 < k && k < 5`.
- **Match arms** know the earlier arms did not match: in `match k { 0 => 1, _ => k }` the
  catch-all knows `k != 0`; after a guarded arm `j if j < 0 => ..`, the later arms know `k >= 0`.
- **A branch that never returns** — `panic(..)`, `exit(..)`, `assert(false, ..)`, an operation
  declared `-> Never` (a Failure), or a call to a function declared `-> Never` whose body never
  returns — proves any postcondition on its path: PROVED means "holds whenever the function
  returns normally". A function declared `-> Never` whose body can return a value is an
  error (`AX0006`). After a run-time `assert(c, msg)` returns, `c` holds.
- **A `let` bound to an `if`, a `match` or a block** knows which branch produced the value:
  after `let m = if a > b { a } else { b }`, the path holds `(a > b && m == a) || (a <= b && m == b)`.
  The same join applies to a statement-position `if`: after `if c { A } else { B }` the known
  facts are `(c && facts of A) || (!c && facts of B)`, so a lemma call or `assert` inside a branch
  survives the join, and a `:=` inside an `if` in a loop body updates the state on its path only.

A join is a disjunction, and the built-in solver splits disjunctions within its budget of 16
cases per obligation. A join over more than 8 live branches is not attempted (the value is
unconstrained), and a disjunction past the budget is dropped by the solver; both only weaken
what is known, so the obligation reads UNDECIDED, never wrongly REFUTED.

A condition the verifier cannot read (a call to a function with no contract, a match on a
string or a constructor) leaves the path weaker than the program. A proof from it is still
sound, but a counterexample of it might be no execution, so no refutation is reported on such a
path: the obligation reads OUTSIDE PROFILE, naming the construct.

Every REFUTED postcondition of a function over `i64` parameters is **replayed**: `ax verify`
runs the function on the counterexample (an evaluator for the integer fragment, with the
run-time `/` and `%`, capped at 200000 steps). If the run returns a value that satisfies the
postcondition, or does not return at all, the verdict is withdrawn and the report fails with an
`INTERNAL ERROR` naming the input: it is a verifier bug, not a property of the program.

A conjunctive postcondition is one obligation per conjunct, each with its own certificate, so a
four-clause postcondition with `/` and `%` does not exhaust one obligation's case budget.

A constant or coefficient beyond 2^32 in an obligation without bit operators is not computed with: the obligation is
UNDECIDED (`coefficient out of range`). The solver works in 63-bit fixnums, and a verdict on
wrapped numbers would be meaningless.

### Bits

Contracts can use `&`, `|`, `^`, `<<`, `>>` and `~`:

```artex
fn pack(hi: i64, lo: i64) -> i64 where 0 <= result && result <= 65535 {
    ((hi & 255) << 8) | (lo & 255)
}

// `x & -x` is the lowest 1 of x: one bit, or none
fn lowest(x: i64) -> i64 where result & (result - 1) == 0 {
    x & -x
}

fn parity(x: i64) -> i64 where result == 0 || result == 1 {
    var p := 0
    for i in 0..63 where 0 <= p && p <= 1 { p := p ^ ((x >> i) & 1) }
    p
}

fn main() -> i64 {
    print(pack(1, 2))
    print(lowest(12))
    print(parity(7))
    0
}
```

*Snippet: `snippets/verification_34.ax`*

All of these are `PROVED [native, checked]`. `~x`, `x >> 8` and `x & 255` are linear facts for the solver above. An obligation
that needs more is written down bit by bit and searched by a small SAT solver (`compiler/selfhost/bitsat.ax`); the checker follows its proof
step by step, and a counterexample is evaluated as always. The search stops after a fixed number of steps, a few seconds, and
then the obligation goes to Z3. What to know:

- **A shift by a count outside 0..62 ends the program**, so nothing is proved from its result or about it. If only such a count breaks
  the contract, the report says `UNDECIDED` and which `where` decides it: `where 0 <= n && n <= 62`.
- **A run has numbers of 63 bits**, and the proof uses that: a longer number has ended the program. A counterexample has no such number either.
- **A lemma, a `spec fn` and a `pure fn` in ghost code do not run**, so there a name can be an integer of any size. `(x ^ y) ^ y == x`
  holds for them all. `x & y <= x` needs a bound: `where 0 <= x && x <= 1000000`. A `pure fn` that is proved for 63 bits only is proved for its
  calls in running code, and a proof in ghost code that uses it says `modulo the contract of ..`.
- **Products of two variables are hard.** With a wide range on both, expect UNDECIDED.

`ax verify --lean` leaves these obligations out. *Design notes: ADR-0260.*

In a program of several modules, every position in the report and the receipt is the file's
own: `L:C` in the file given to `ax verify`, `path:L:C` in an imported module.

### Predicates are checked when they are read

A `where` that is not one predicate, or that names something that is not a parameter, is an
`ax check` error:

```artex
// Expected to FAIL `ax check`: a `where` that is not a predicate.
fn f(x: i64 where 0 <= x banana) -> i64 {
    x
}

fn main() -> i64 {
    print(f(1))
    0
}
```

*Snippet: `snippets/verification_8_err.ax`*

`ax check` output:

```
error[AX0002]: unexpected token 'banana' in a `where` refinement — a refinement is ONE boolean predicate over the fn's params (and `result` after `->`), e.g. `where 0 <= result`
 --> docs/reference/snippets/verification_8_err.ax:2:26
  |
2 | fn f(x: i64 where 0 <= x banana) -> i64 {
  |                          ^
```

```artex
// Expected to FAIL `ax check`: an unbound name in a `where`.
fn f(x: i64 where 0 <= y) -> i64 {
    x
}

fn main() -> i64 {
    print(f(1))
    0
}
```

*Snippet: `snippets/verification_9_err.ax`*

`ax check` output:

```
error[AX0003]: unbound variable `y` in a `where` refinement of `f`: a refinement may name only the fn's params
 --> docs/reference/snippets/verification_9_err.ax:2:24
  |
2 | fn f(x: i64 where 0 <= y) -> i64 {
  |                        ^
help: a variable `x` is in scope — did you mean that?
```

## Loop invariants

A `while` loop may carry an invariant: `while cond where inv { ... }`. The invariant must hold
when the loop is entered and be preserved by every iteration. Unlike the refinements above,
an invariant that is false on entry or not preserved is a **compile error from `ax check`
itself** (`AX0022`). An invariant that holds only because of a function the
loop calls may lean on that function's postcondition (the loop walk assumes callee contracts,
ADR-0161); `ax verify` then prints that invariant on its own `loopinv` line, `PROVED modulo ...`
if the contract it used is not proved.

An invariant speaks over the loop's `var`s and over any name in scope that the loop does not
assign — a parameter, an enclosing `let` — which keeps its value for the whole loop:
`while i < n where 0 <= i && i <= n`. The check is path-sensitive inside the body: an `if`
condition is known in its branch, and an assignment inside an `if` changes the state on that
branch only, so `if s == 0 { acc := acc + s }` preserves `acc == 0`.

```artex
// A loop invariant is a `where` after the loop condition.
fn sum_to(n: i64 where 0 <= n) -> i64 where 0 <= result {
    var i := 0
    var s := 0
    while i < n where 0 <= s && 0 <= i {
        s := s + i
        i := i + 1
    }
    s
}

fn main() -> i64 {
    print(sum_to(10))
    0
}
```

*Snippet: `snippets/verification_2.ax`*

`ax run` output: `45`. `ax verify` output:

```
ok
  failures   no un-declared Failure surface
  loopinv    1 loop invariant(s) discharged (established on entry + preserved by the iteration)
  callsite   sum_to: `0 <= n` for param `n` at 13:11 — PROVED [native, checked]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     sum_to: `0 <= result` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      3 native verdict(s) certificate-checked (3 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    3 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

```artex
// Expected to FAIL `ax check`: the loop invariant is false on entry.
fn f(n: i64 where 0 <= n) -> i64 {
    var i := 0
    while i < n where i < 0 {
        i := i + 1
    }
    i
}

fn main() -> i64 {
    print(f(3))
    0
}
```

*Snippet: `snippets/verification_5_err.ax`*

`ax check` output:

```
error[AX0022]: type error in `f`: loop invariant not established on entry: the state reaching the loop may not satisfy `i < 0`
 --> docs/reference/snippets/verification_5_err.ax:4:5
  |
4 |     while i < n where i < 0 {
  |     ^
```

### An invariant on a `for` loop

`for i in a..b where inv { ... }` takes one too, also with `a..=b`. In `inv`, `i` is the next number to visit: `a` on
entry, and the first number not visited once the loop has run to its end.

```artex
fn twice(n: i64 where 0 <= n) -> i64 where result == 2 * n {
    var s := 0
    for i in 0..n where s == 2 * i && i <= n { s := s + 2 }
    s
}

fn main() -> i64 {
    print(twice(21))
    0
}
```

*Snippet: `snippets/verification_32.ax`*

`ax run` prints `42`, and `ax verify` proves `result == 2 * n`. If the range starts at a number, that `a <= i` holds is
known without being written. `i <= n` must be written, because it is false when `n` is below `a`. A loop
over a list takes no `where`; loop over `0..len(xs)`.

### `break`, `continue` and `return` in a loop with an invariant

`continue` must keep the invariant, like the end of the body. `break` and `return` need not. What is known after the loop
depends on them:

| the loop has | the invariant holds after it | the condition is false after it |
|---|---|---|
| no `break`, no `return` | yes | yes |
| `return` only | if each `return` keeps it | yes |
| `break` | if each `break` and `return` keeps it | no |

```artex
fn count(xs: Dyn, n: i64 where 0 <= n) -> i64 where 0 <= result {
    var c := 0
    for i in 0..n where 0 <= c && i <= n {
        let x = get(xs, i)
        if x < 0 { break }
        if x == 0 { continue }
        c := c + 1
    }
    c
}

fn main() -> i64 {
    print(count([1, 0, 2, -1, 3], 5))
    0
}
```

*Snippet: `snippets/verification_33.ax`*

`ax run` prints `2`, and `ax verify` proves `0 <= result`. Nothing is known yet of the value that a `return` inside a loop
gives, so a postcondition on it stays UNDECIDED.

### Loops without an invariant

A loop that only counts and adds polynomials needs no annotation. `ax verify` works out what it
computes, writes that as the invariant, and proves it like a written one. For

```text
fn sum_squares(n: i64 where n >= 0) -> i64 where 6 * result == n * (n + 1) * (2 * n + 1) {
    var s := 0
    for i in 1..=n { s := s + i * i }
    s
}
```

the report has a `loopinv` line marked `(inferred)`, and the postcondition is PROVED. The names
`$i$1` and `$b$1` in that line are the loop's cursor and its bound. If the inferred invariant does
not prove, it is dropped and the report is as before. A loop with an effect or a
`break` still needs a written invariant (ADR-0194).

Some loops have no formula but still obey a law. Extended Euclid keeps `a * x + b * y == g`; `ax verify`
finds that equation, proves it, and uses it. The loop may have an `if` or `match` in its body: a law
has to hold on every branch. The bound that the loop condition gives (`i <= n` after `while i < n`) is
added when it proves. `ax algebra f.ax` prints every law it found.

## Writing proofs: `pure fn`, `assert`, `lemma`, `decreases`

When the solver cannot see a property in one step, you can write the proof in the program
(ADR-0161). Four forms, all checked by `ax check` and judged by `ax verify`:

| Form | Where | Meaning |
|---|---|---|
| `pure fn f(..) -> T { .. }` | declaration | `f` performs no effect, does no I/O, and mutates nothing it was given; it calls only `pure fn`s, pure builtins and its own function-typed parameters. It may build and mutate a fresh local `list()`/`dict()`, also as a loop accumulator, and may stop a loop early with `break` (below). Checked; violations are `AX0034`. |
| `assert p` | a statement in a fn or lemma body | a proof step: `ax verify` gives it its own verdict line, and `p` is a known fact on the path after it. It is erased: nothing happens at run time, on either tier. |
| `lemma name(params where pre) where post { body }` | declaration | ghost code: checked and verified, never run, emits no code. Its body is the proof (asserts, calls to other lemmas, `if`/`match` case splits). |
| `decreases e` | the last header clause of a fn or lemma, before `{` | a termination measure: at each recursive call `ax verify` proves `0 <= e` for the caller and that `e` at the call's arguments is strictly smaller. |

Calling a lemma as a statement, `name(args)` on its own line, checks the lemma's
preconditions at that point (a call-site line like any other) and, when they are proved, adds
its postcondition at those arguments to the known facts. A lemma cannot be called for a value,
passed as a value, or called in a predicate. The predicates of `where`, `decreases` and
`assert`, and a lemma call's arguments, may call only `pure fn`s and non-mutating builtins.

A lemma that turns integer division into linear facts, used by a function that halves five
times:

```artex
// A lemma about integer division, used by a function. `halve_bounds` pins `x / 2` between
// two linear bounds. `shrink` halves five times and calls the lemma after each step, so
// every fact its postcondition needs is linear. Without the lemma calls the built-in solver
// cannot prove `shrink`: five divisions are more than it lowers in one obligation.
lemma halve_bounds(x: i64 where x >= 0, h: i64 where h == x / 2) where 2 * h <= x && x <= 2 * h + 1 && h >= 0 {
    assert 2 * (x / 2) <= x
}

fn shrink(x: i64 where x >= 0) -> i64 where 32 * result <= x {
    let a = x / 2
    halve_bounds(x, a)
    let b = a / 2
    halve_bounds(a, b)
    assert 4 * b <= x
    let c = b / 2
    halve_bounds(b, c)
    let d = c / 2
    halve_bounds(c, d)
    let e = d / 2
    halve_bounds(d, e)
    e
}

fn main() -> i64 {
    print(shrink(1000))
    0
}
```

*Snippet: `snippets/verification_13.ax`*

`ax run` output: `31`. `ax verify` output:

```
ok
  failures   no un-declared Failure surface
  callsite   halve_bounds: `x >= 0` for param `x` at 11:5 — PROVED [native, checked]
  callsite   halve_bounds: `h == x / 2` for param `x` at 11:5 — PROVED [native, checked]
  callsite   halve_bounds: `x >= 0` for param `x` at 13:5 — PROVED [native, checked]
  callsite   halve_bounds: `h == x / 2` for param `x` at 13:5 — PROVED [native, checked]
  callsite   halve_bounds: `x >= 0` for param `x` at 16:5 — PROVED [native, checked]
  callsite   halve_bounds: `h == x / 2` for param `x` at 16:5 — PROVED [native, checked]
  callsite   halve_bounds: `x >= 0` for param `x` at 18:5 — PROVED [native, checked]
  callsite   halve_bounds: `h == x / 2` for param `x` at 18:5 — PROVED [native, checked]
  callsite   halve_bounds: `x >= 0` for param `x` at 20:5 — PROVED [native, checked]
  callsite   halve_bounds: `h == x / 2` for param `x` at 20:5 — PROVED [native, checked]
  callsite   shrink: `x >= 0` for param `x` at 25:11 — PROVED [native, checked]
  callsite   11/11 call-site `where` obligation(s) discharged (11 native, 0 by z3 only)
  assert     halve_bounds: `2 * (x / 2) <= x` at 6:5 — PROVED [native, checked]
  assert     shrink: `4 * b <= x` at 14:5 — PROVED [native, checked]
  assert     2/2 assert step(s) proved
  lemma      halve_bounds: `2 * h <= x && x <= 2 * h + 1 && h >= 0` — PROVED [native, checked]
  refine     shrink: `32 * result <= x` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      15 native verdict(s) certificate-checked (15 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    15 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

Without the five `halve_bounds(..)` lines the last line reads `refine shrink: ... — UNDECIDED`
under `--no-z3`: five divisions in one obligation are more than the built-in solver lowers at
once (Z3 proves it, `PROVED by z3 only`). Each lemma call contributes linear facts instead.

An inductive lemma. The recursive call is the induction hypothesis, and `decreases n` is checked
at that call:

```artex
// An inductive lemma. A counter that starts at 1 and gains 3 per step is, after n steps, at
// least n + 1. The recursive call is the induction hypothesis; `decreases n` is the measure
// `ax verify` checks at that call (non-negative and strictly smaller).
lemma steps(n: i64 where n >= 0, a: i64 where a == 3 * n + 1) where a >= n + 1 decreases n {
    if n > 0 {
        steps(n - 1, a - 3)
    }
}

fn after(n: i64 where n >= 0) -> i64 where result > n {
    steps(n, 3 * n + 1)
    3 * n + 1
}

fn main() -> i64 {
    print(after(4))
    0
}
```

*Snippet: `snippets/verification_14.ax`*

`ax run` output: `13`. `ax verify` output:

```
ok
  failures   no un-declared Failure surface
  callsite   after: `n >= 0` for param `n` at 16:11 — PROVED [native, checked]
  callsite   steps: `n >= 0` for param `n` at 11:5 — PROVED [native, checked]
  callsite   steps: `a == 3 * n + 1` for param `n` at 11:5 — PROVED [native, checked]
  callsite   steps: `n >= 0` for param `n` at 6:9 — PROVED [native, checked]
  callsite   steps: `a == 3 * n + 1` for param `n` at 6:9 — PROVED [native, checked]
  callsite   5/5 call-site `where` obligation(s) discharged (5 native, 0 by z3 only)
  decreases  steps: `n` at the call at 6:9 — PROVED [native, checked]
  decreases  1/1 termination-measure obligation(s) proved
  refine     after: `result > n` — PROVED [native, checked]
  lemma      steps: `a >= n + 1` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      8 native verdict(s) certificate-checked (8 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    8 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

(This statement is linear, so the built-in solver would also prove it without the induction; the
lemma shows the mechanism. When a product is not decided as one atom, the solver also tries it
multiplied out over monomials — `(n - 1) * c` as `n·c - c` — so an inductive step that needs
`n * c == (n - 1) * c + c` is decided natively; see `sum_closed` below.)

A recursive function whose proof no longer says "assuming termination":

```artex
// `decreases` on a function: with the measure proved, the recursive proof no longer says
// "assuming termination". `pure fn` marks the function as having no effects (checked).
pure fn count_down(n: i64 where n >= 0) -> i64 where result == 0 decreases n {
    if n == 0 { 0 } else { count_down(n - 1) }
}

fn main() -> i64 {
    print(count_down(5))
    0
}
```

*Snippet: `snippets/verification_15.ax`*

`ax run` output: `0`. `ax verify` output:

```
ok
  failures   no un-declared Failure surface
  callsite   count_down: `n >= 0` for param `n` at 8:11 — PROVED [native, checked]
  callsite   count_down: `n >= 0` for param `n` at 4:28 — PROVED [native, checked]
  callsite   2/2 call-site `where` obligation(s) discharged (2 native, 0 by z3 only)
  decreases  count_down: `n` at the call at 4:28 — PROVED [native, checked]
  decreases  1/1 termination-measure obligation(s) proved
  refine     count_down: `result == 0` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      4 native verdict(s) certificate-checked (4 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    4 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

(Fixed on 2026-12-13: a `pure fn`'s run-time self-call was also requested as a ghost mention of
the postcondition, so the refine line read `PROVED ... modulo the contract of `count_down` as
used in ghost code` and was not counted. The run-time call already carries the contract under
the run-time label; the duplicate ghost request is gone, and `pure` no longer changes the
verdict.)

Without the `decreases n` clause the refine line reads `PROVED [native, checked] (assuming termination —
the recursive call(s) assume this postcondition; no termination argument)`. Mutually recursive
functions keep that label even with a measure: only direct self-calls are measured.

### What a proof step may lean on

A fact from a lemma, or from an earlier `assert`, is only as good as that lemma or assert. As
with postconditions (ADR-0158), a verdict that leans on one that is not proved prints
`PROVED modulo ...` and is not counted as proved:

```artex
// A lemma that is false, used by a caller. The caller's proof leans on the lemma, so it is
// reported as PROVED only modulo the lemma, never plainly; the refuted lemma fails the run.
lemma big(n: i64) where n > 5 {
    0
}

fn count(xs: List[i64]) -> i64 where result > 5 {
    let n = len(xs)
    big(n)
    n
}

fn main() -> i64 {
    print(count([1, 2]))
    0
}
```

*Snippet: `snippets/verification_16.ax`*

`ax run` prints `2`. `ax verify` output (exit status 1):

```
verify FAILED: 1 refuted, 0 unparsed, 0 undecided obligation(s)
  failures   no un-declared Failure surface
  lemma      big: `n > 5` — REFUTED [native, checked] (a counterexample exists: an input admitted by the lemma's `where`s breaks it)
  refine     count: `result > 5` — PROVED [native, checked] modulo the lemma `big` (REFUTED), which is not proved
  lemma      0/1 lemma(s) proved (0 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (1 proved, 1 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    1 proved (checked), 3 assumed, 1 not proved — assumed: the unbounded-integer model; the lemma `big` (REFUTED); the builtin model of `len`
```

The rules that keep ghost code from proving false things:

- A lemma's facts are added only after its preconditions are proved at the call; otherwise the
  call-site line says why and nothing is added.
- A lemma that calls itself must carry `decreases` (`AX0034` otherwise); if the measure is not
  proved, the lemma is not established and every verdict leaning on it reads `modulo`. Lemmas
  may not call each other in a cycle (`AX0034`).
- A lemma, and a function's contract used inside ghost code (an `assert`, a lemma argument, a
  lemma body), is established bottom-up: never by assuming itself, except as the induction
  hypothesis under a proved measure. A `pure fn` whose contract is used in ghost code must also
  terminate (no loop, every recursive call measured), because a ghost call never runs.
- `assert false` after a branch that cannot be reached is PROVED (vacuously); on a path that
  can be reached it is REFUTED, and the run fails.

```artex
// Expected to FAIL `ax check`: a `pure fn` may not perform I/O.
pure fn noisy(x: i64) -> i64 {
    print(x)
    x
}

fn main() -> i64 {
    print(noisy(1))
    0
}
```

*Snippet: `snippets/verification_17_err.ax`*

`ax check` output:

```
error[AX0034]: `pure fn noisy` calls `print`, which is not a pure builtin (I/O, process, clock and raw-memory builtins are effects) (ADR-0161)
 --> docs/reference/snippets/verification_17_err.ax:3:5
  |
3 |     print(x)
  |     ^
help: keep the call out of pure code — a pure function computes its result from its arguments alone
```

```artex
// Expected to FAIL `ax check`: a lemma that calls itself needs a `decreases` measure.
lemma anything(x: i64) where x == x + 1 {
    anything(x)
}

fn main() -> i64 {
    0
}
```

*Snippet: `snippets/verification_18_err.ax`*

`ax check` output:

```
error[AX0034]: lemma `anything` calls itself but has no `decreases` measure — an unfounded recursive call would prove anything (ADR-0161)
 --> docs/reference/snippets/verification_18_err.ax:3:5
  |
3 |     anything(x)
  |     ^
help: add `decreases e` before the body, with `e` an integer that is non-negative and strictly smaller at every recursive call
```

`ax verify --oracle` decides the assert, lemma and decreases obligations with both engines too,
on the same hypotheses (lemma facts and earlier asserts included).

### `pure fn`: loop accumulators, function parameters, `break`

The purity check (ADR-0161, round 3) accepts three shapes it used to refuse:

- **A loop accumulator.** A `var out := list()` (or `dict()`) updated in a `while` or `for` loop
  and returned is a fresh local: the check follows it through the loop's state, and through a
  `break`. It stays fresh only while nothing else can reach it: assigning an argument to it
  (`out := xs`, on any path), storing it into an argument, or capturing it in a lambda makes the
  mutation an `AX0034` error, as before.
- **A function-typed parameter.** A `pure fn` may call its parameter `f: (i64) -> i64`. It is
  pure *relative to* that argument, so a call from pure code (another `pure fn`, a `where`, an
  `assert`, a lemma argument) must pass a pure function value: a lambda (its body is checked
  the same way), a `pure fn` by name, or the caller's own function-typed parameter. An ordinary
  function may pass anything; its result is not used in a specification. Function types carry
  no purity of their own: a function value read out of a list or a record cannot be called in
  pure code.
- **An effect handled inside the body.** A `try` whose effect is handled in the same body
  cannot leak it: an operation of that effect in the `try` body is allowed (the handler runs
  outside it). `break` and `continue` are exactly this. A `with` handler is still refused.

```artex
// `pure fn` sees a loop accumulator, a function-typed parameter, and an early exit by `break`.
// `squares` builds a new list in a loop and calls its parameter `f`; `member` stops at the first
// hit. `count_pos` may call them in its `where` because both are pure (and so is `succ`, the
// function passed for `f`) — but the solver sees a list only through `len` of a variable, so
// that `where` is outside the verification profile.
pure fn squares(xs: List[i64], f: (i64) -> i64) -> List[i64] {
    var out := list()
    for x in xs {
        out := push(out, f(x) * f(x))
    }
    out
}

pure fn member(xs: List[i64], y: i64) -> Bool {
    var found := false
    for x in xs {
        if x == y {
            found := true
            break
        } else { 0 }
    }
    found
}

pure fn succ(v: i64) -> i64 { v + 1 }

fn count_pos(xs: List[i64] where len(squares(xs, succ)) == len(xs)) -> i64 {
    if member(xs, 0) { 0 } else { len(xs) }
}

fn main() -> i64 {
    print(squares([1, 2, 3], succ))
    print(member([1, 2, 3], 2))
    print(count_pos([1, 2]))
    0
}
```

*Snippet: `snippets/verification_29.ax`*

`ax run` output:

```
[4, 9, 16]
true
2
```

`ax verify` output:

```
ok, with 1 OUTSIDE PROFILE obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  callsite   count_pos: cannot prove `len(squares(xs, succ)) == len(xs)` for param `xs` at 34:11 — OUTSIDE PROFILE (`len(squares(xs, succ))` at 27:34 — the length of an expression that is not a variable)
  callsite   0/1 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  note       OUTSIDE PROFILE = the obligation turns on a construct the declared verification profile artex-verify-2 does not model (`ax verify --profile` lists it); not proved, and `ax verify --strict` fails on it
  receipt    0 proved (checked), 0 assumed, 1 not proved
```

What this buys today: a list, string or higher-order library function (`map`, `filter`,
`fold`, `reverse`, `split`, `contains`, ...) may now be **called** in a `where`, an `assert` or a
lemma statement, and a `pure fn` may use them. What it does not buy: the solver reasons about
integers and Bools only, so the value of such a call is unknown to it, and an obligation that
turns on it is `OUTSIDE PROFILE`. A newly pure function over `i64` and `Bool` only is a term the
solver reasons about (below).

```artex
// Expected to FAIL `ax check`: a pure fn may call its function-typed parameter, so what is
// passed for it must be pure too. `noisy` prints, so `scaled` cannot be a `pure fn`.
pure fn apply_all(xs: List[i64], f: (i64) -> i64) -> List[i64] {
    var out := list()
    for x in xs {
        out := push(out, f(x))
    }
    out
}

fn noisy(x: i64) -> i64 {
    print(x)
    x * 2
}

pure fn scaled(xs: List[i64]) -> List[i64] {
    apply_all(xs, noisy)
}

fn main() -> i64 {
    print(scaled([1, 2]))
    0
}
```

*Snippet: `snippets/verification_30_err.ax`*

`ax check` output:

```
error[AX0034]: `pure fn scaled` passes `noisy` to the function parameter of `apply_all`, but nothing shows that function value is pure (ADR-0161)
  --> docs/reference/snippets/verification_30_err.ax:17:5
   |
17 |     apply_all(xs, noisy)
   |     ^
help: pass a lambda (its body is checked), a `pure fn` by name, or a function-typed parameter of this pure fn
```

## Functions inside specifications: calls, `spec fn`, unfolding

A `where`, an `assert`, or a lemma statement may call a `pure fn` (ADR-0161, round 2). When the
function's parameters and result are all `i64` or `Bool`, `ax verify` treats the call as a
term the solver can reason about:

- **Equal arguments, equal results.** `f(a)` and `f(b)` are the same value when `a == b` is
  known; nothing is assumed when it is not.
- **Its contract, where its precondition holds.** At each mention the solver knows
  `pre(args) ⇒ post(args, f(args))`. A mention whose precondition cannot be proved there gets
  nothing usable from the contract (`half(x) >= 0` is UNDECIDED for an arbitrary `x` when `half`
  requires `n >= 0`).
- **Its definition, unfolded on request.** `f(args) == body(args)`, the body's `if` and `match`
  becoming a case split, again only where the precondition holds. Inside a lemma, every mention
  of a function in the lemma's statement and in its `assert` steps is unfolded once. Anywhere
  else (and for a function the unfolding produced, like `f(n - 1)` from `f(n)`), write
  `unfold f(args)` as a statement to unfold that call once more at that point.

Only a body in the solver's fragment can be unfolded: integer arithmetic, `if`, a `match` on an
integer or Bool with a catch-all last arm, `let`, and calls to such functions. A function that
calls itself can be unfolded only if it carries a `decreases` measure, and a definition is never
unfolded through mutual recursion: `bad(x) = bad(x) + 1` would prove anything (`ax check`
refuses `unfold bad(x)`, and a lemma statement mentioning `bad` is simply not unfolded). An
unfolding, and a contract used in ghost code, are only as good as the function's termination
measure and postcondition: if those are not proved, the verdict reads `modulo` them.

`spec fn` declares a pure function that exists only for specifications. It is erased on both
tiers, like a lemma, and may be called only from predicates, lemma bodies and other spec fns;
a call from run-time code is an `AX0034` error unless the function has an
[`implement`](#running-a-specification-implement-and-carry) declaration. It can therefore be written for clarity rather
than speed.

A spec fn and a real inductive lemma about it:

```artex
// A function inside a specification, and a real inductive lemma about it. `sum_to` is a
// `spec fn`: it exists only for proofs (erased on both tiers). Inside a lemma, every mention of
// it in the statement is unfolded once, so the step `sum_to(n) = n + sum_to(n - 1)` is a known
// fact; the recursive call is the induction hypothesis.
spec fn sum_to(n: i64) -> i64 decreases n {
    if n <= 0 { 0 } else { n + sum_to(n - 1) }
}

lemma sum_closed(n: i64 where n >= 0) where 2 * sum_to(n) == n * (n + 1) decreases n {
    if n > 0 {
        sum_closed(n - 1)
    }
}

fn main() -> i64 {
    0
}
```

*Snippet: `snippets/verification_22.ax`*

`ax verify` output (the same with `--no-z3`: the step is proved natively):

```
ok
  failures   no un-declared Failure surface
  callsite   sum_closed: `n >= 0` for param `n` at 11:9 — PROVED [native, checked]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  decreases  sum_closed: `n` at the call at 11:9 — PROVED [native, checked]
  decreases  sum_to: `n` at the call at 6:32 — PROVED [native, checked]
  decreases  2/2 termination-measure obligation(s) proved
  lemma      sum_closed: `2 * sum_to(n) == n * (n + 1)` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      4 native verdict(s) certificate-checked (4 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    4 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

The inductive step needs `(n - 1) * n` and `n * (n + 1)` to be related. When a product has no
other way through, the built-in solver multiplies both out over the monomial `n·n`, so the step
is linear in it.

A recursive function proved equal to a closed form, then used at a run-time call site (a
`pure fn`, since run-time code calls it):

```artex
// A recursive `pure fn` proved equal to a closed form, then used at a run-time call site. The
// call `dbl_rec(n)` in `odd_of` is the same term the lemma speaks about, so the lemma's fact
// `dbl_rec(n) == 2 * n` proves the caller's postcondition.
pure fn dbl_rec(n: i64) -> i64 decreases n {
    if n <= 0 { 0 } else { 2 + dbl_rec(n - 1) }
}

lemma dbl_closed(n: i64 where n >= 0) where dbl_rec(n) == 2 * n decreases n {
    if n > 0 {
        dbl_closed(n - 1)
    }
}

fn odd_of(n: i64 where n >= 0) -> i64 where result == 2 * n + 1 {
    let d = dbl_rec(n)
    dbl_closed(n)
    d + 1
}

fn main() -> i64 {
    print(odd_of(20))
    0
}
```

*Snippet: `snippets/verification_23.ax`*

`ax run` output: `41`. `ax verify` output:

```
ok
  failures   no un-declared Failure surface
  callsite   dbl_closed: `n >= 0` for param `n` at 16:5 — PROVED [native, checked]
  callsite   dbl_closed: `n >= 0` for param `n` at 10:9 — PROVED [native, checked]
  callsite   odd_of: `n >= 0` for param `n` at 21:11 — PROVED [native, checked]
  callsite   3/3 call-site `where` obligation(s) discharged (3 native, 0 by z3 only)
  decreases  dbl_closed: `n` at the call at 10:9 — PROVED [native, checked]
  decreases  dbl_rec: `n` at the call at 5:32 — PROVED [native, checked]
  decreases  2/2 termination-measure obligation(s) proved
  lemma      dbl_closed: `dbl_rec(n) == 2 * n` — PROVED [native, checked]
  refine     odd_of: `result == 2 * n + 1` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      7 native verdict(s) certificate-checked (7 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    7 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

`unfold` where the automatic unfolding is not enough. Here the lemma statement's `fib(n)` is
unfolded automatically; at `n == 2` the proof also needs `fib(n - 1)` and `fib(n - 2)`:

```artex
// `unfold f(args)` asks for one more unfolding at a point. `fib(n)` in the statement is unfolded
// automatically; at n == 2 the proof also needs the values of `fib(n - 1)` and `fib(n - 2)`.
spec fn fib(n: i64) -> i64 decreases n {
    if n <= 1 { n } else { fib(n - 1) + fib(n - 2) }
}

lemma fib_nonneg(n: i64 where n >= 0) where fib(n) >= 0 decreases n {
    if n >= 2 {
        fib_nonneg(n - 1)
        fib_nonneg(n - 2)
    }
}

lemma fib_pos(n: i64 where n >= 1) where fib(n) >= 1 decreases n {
    if n == 2 {
        unfold fib(n - 1)
        unfold fib(n - 2)
    } else if n >= 3 {
        fib_pos(n - 1)
        fib_nonneg(n - 2)
    }
}

lemma fib_ge(n: i64 where n >= 0) where fib(n) >= n - 1 decreases n {
    if n >= 3 {
        fib_ge(n - 1)
        fib_pos(n - 2)
    } else if n == 2 {
        unfold fib(n - 1)
        unfold fib(n - 2)
    }
}

fn main() -> i64 {
    0
}
```

*Snippet: `snippets/verification_24.ax`*

`ax verify` proves all three lemmas natively (`lemma 3/3 lemma(s) proved (3 native, 0 by z3
only)`, 15 certificate-checked verdicts). Write the unfolded call the way the terms already read:
`unfold fib(n - 1)` names the term `fib(n)` unfolds to; `unfold fib(1)` also works (arguments
equal as integers are one term), but costs more case splits.

```artex
// Expected to FAIL `ax check`: a `spec fn` exists only for specifications; run-time code may
// not call it.
spec fn sq(x: i64) -> i64 {
    x * x
}

fn main() -> i64 {
    print(sq(3))
    0
}
```

*Snippet: `snippets/verification_25_err.ax`*

`ax check` output:

```
error[AX0034]: `main` calls the `spec fn sq` from run-time code — a spec fn exists only for specifications and is erased from both tiers (ADR-0161)
 --> docs/reference/snippets/verification_25_err.ax:8:11
  |
8 |     print(sq(3))
  |           ^
help: call it only from `where` predicates, `assert` steps, lemma statements and bodies, and other spec fns; for a run-time value write a `pure fn`, or prove one equal to it and declare `implement sq by ..`
```

```artex
// Expected to FAIL `ax check`: a definition that may not terminate cannot be unfolded —
// `bad(x) = bad(x) + 1` would prove anything.
pure fn bad(x: i64) -> i64 {
    bad(x) + 1
}

lemma oops(x: i64) where 1 == 0 {
    unfold bad(x)
}

fn main() -> i64 {
    0
}
```

*Snippet: `snippets/verification_26_err.ax`*

`ax check` output:

```
error[AX0034]: `bad` calls itself but has no `decreases` measure, so its definition cannot be unfolded — unfolding a definition that may not terminate would prove anything (ADR-0161)
 --> docs/reference/snippets/verification_26_err.ax:8:5
  |
8 |     unfold bad(x)
  |     ^
help: give `bad` a `decreases e` measure (proved at every recursive call)
```

Limits: a function over other types (lists, strings, records) stays opaque — its calls are
outside the fragment, as before; the solver's case-split budget (16 cases per obligation) bounds
how many unfoldings one obligation can use; and a counterexample is never reported for an
obligation that applies a function (a value the solver picks for `f(x)` is not the real `f`),
so such an obligation is PROVED or UNDECIDED, never REFUTED, unless its negation is proved.

## Running a specification: `implement` and `carry`

A `spec fn` has no run-time code. Prove a fast `pure fn` equal to it, and `implement` lets the program
call the specification and run the fast function (ADR-0195, proposed):

```artex
// `pages` says what is meant; `pages_fast` is what runs.
spec fn pages(n: i64) -> i64 decreases n {
    if n <= 0 { 0 } else { 1 + pages(n - 10) }
}

pure fn pages_fast(n: i64) -> i64 { (n + 9) / 10 }

lemma pages_same(n: i64 where 0 <= n && n <= 1000000000) where pages(n) == pages_fast(n) decreases n {
    if n > 10 {
        pages_same(n - 10)
        unfold pages_fast(n - 10)
    } else if n > 0 { unfold pages(n - 10) }
}

implement pages by pages_fast
    when 0 <= n && n <= 1000000000
    using pages_same

fn main() -> i64 {
    print(pages(95))
    print(pages(1000000000))
    0
}
```

*Snippet: `snippets/verification_31.ax`*

It prints `10` and `100000000`. The second call would take a hundred million steps by the
specification.

- **`when`** is tested at every call. It may compare `i64` parameters with each other and with integer
  literals, joined by `&&` and `||`. A call outside it ends the program on both tiers, with exit code
  101: ``panic: contract violation: `pages(-25)` is outside the `when` of `implement pages by
  pages_fast` ``, positioned at the `when`. Leave `when` out if the lemma has no precondition.
- **The lemma** states exactly `pages(n) == pages_fast(n)`, over all its parameters.
- **The proof is required to build.** `ax check`, and every command that builds or runs the program,
  refuses unless the built-in solver proves the lemma, proves that both functions terminate, and
  proves that `when` implies the lemma's precondition. A proof by Z3 only does not count.
  `ax verify` prints one line for each declaration and exits 1 if one is not established.
- **The implementation** may not reach the specification through run-time calls. A specification has
  one implementation, and every parameter and result is `i64` or `Bool`.
- Contracts of callers are still proved about the specification.

If `pages_fast` were `n / 10 + 1`, `ax check` would report:

```
cannot run `pages_fast` for `pages`: lemma `pages_same` is false: `pages(0)` is 0, but `pages_fast(0)` is 1
```

If the lemma is true and UNDECIDED, try leaving `where` off the implementation: it adds case splits,
and the `when` already guards the call.

`carry` restates a theorem about the specification for the implementation:

```
carry pages_mono to pages_fast using pages_same as pages_fast_mono
```

From `pages(n) <= pages(m)` this makes an ordinary lemma `pages_fast(n) <= pages_fast(m)`, and proves
it by calling `pages_same` and then `pages_mono`. The precondition of `pages_same` is added for each
argument, and `ax verify` shows what was added.

The built-in solver does not split on a `Bool` parameter, so a pair of functions that branches on one is
refused even when Z3 proves the lemma. Use an `i64` flag.

An executable function cannot be replaced this way, and an implementation can still overflow.

## The failure surface

`ax verify` also lists every function that can raise an operation it does not declare in a
`performs` row (a Failure the caller is not told about):

```artex
// `ax verify` also reports the failure surface: functions that can raise
// an operation they do not declare.
effect Fail {
    raise(code: i64) -> Never
}

fn risky(n: i64) -> i64 {
    if n < 0 { raise(n) } else { n }
}

fn guarded(n: i64) -> i64 {
    try { risky(n) } handle Fail(c) => 0
}

fn main() -> i64 {
    print(guarded(-2))
    0
}
```

*Snippet: `snippets/verification_4.ax`*

`ax verify` output:

```
ok
  failures   risky: CAN FAIL via an un-declared raise (1 site(s))
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      1 native verdict(s) certificate-checked (0 proved, 1 refuted), 0 rejected
  receipt    0 proved (checked), 0 assumed, 1 not proved
```

`ax check` accepts `risky`; the report is advice. The `1 refuted` on the `certs` line is the
certificate behind the `CAN FAIL` claim, not a refuted obligation, so the headline stays `ok`. Adding `performs raise` to `risky`, or
handling the Failure, clears it.

## `ax spec`

`ax spec file.ax` prints the refinements of a file as `requires`/`ensures` specifications
(`spec inc { requires 0 <= x; ensures 0 <= result; }`), for use by external tools. Lemmas are
listed like functions, and a refinement that calls a function is rendered with the call
(`ensures dbl_rec(n) == 2 * n;`). `ax doc` lists `spec fn`s and lemmas beside functions.

## What `ax verify` proves, and what it does not

It proves (`PROVED`) or refutes (`REFUTED`):

- result and parameter refinements over integer arithmetic, at every call site, each with its
  own verdict line naming the engine that decided it;
- a callee's proved postcondition, assumed at its call sites; a recursive function's
  postcondition, by assuming it at the recursive calls (`PROVED [native, checked] (assuming
  termination ...)`, unless the function carries a proved `decreases` measure);
- `assert` steps, lemmas, and `decreases` measures (above), each with its own line;
- facts about calls to `pure fn`s and `spec fn`s over integers and Bools: congruence, their
  contracts where their preconditions hold, and one-level unfoldings (above);
- loop invariants (established on entry, preserved by the body);
- the undeclared-Failure surface of each function (advice only: the `CAN FAIL` lines do not
  change the exit status).

Every built-in verdict among these rests on a certificate the checker accepted. What the
checker trusts: the conditions `ax verify` generates from the program, that a `len(..)` is never
negative and may only grow, and Artex's own integer operations. The composition around a verdict
(which postconditions may be assumed, the `modulo` and `assuming termination` wording) is the
report's bookkeeping, not part of a certificate; a certificate lists the hypotheses it used.

It does not:

- run at run time: nothing is checked while the program executes, and `ax run` of a program
  with a refuted refinement just runs it;
- decide every nonlinear fact. Products, `/` and `%` by a constant are decided by the
  built-in solver in the common cases — signs and bounds of factors, squares, small ranges,
  and counterexamples it can find by a bounded search; `/` and `%` follow the run-time
  semantics (division truncates toward zero, `%` keeps the sign of the dividend):

```artex
// Products, `/` and `%` by a constant are decided by the built-in solver.
fn square(x: i64) -> i64 where 0 <= result {
    x * x
}

fn scale(x: i64 where 1 <= x, y: i64 where 1 <= y) -> i64 where result >= x {
    x * y
}

fn even(x: i64) -> i64 where result % 2 == 0 {
    x * 2
}

// `%` keeps the sign of the dividend: -7 % 3 is -1, so this is false for negative x.
fn rem(x: i64) -> i64 where 0 <= result {
    x % 3
}

fn main() -> i64 {
    print(square(5))
    print(scale(2, 3))
    print(even(4))
    print(rem(-7))
    0
}
```

*Snippet: `snippets/verification_10.ax`*

`ax run` prints `25`, `6`, `8`, `-1`. `ax verify` output (exit status 1):

```
verify FAILED: 1 refuted, 0 unparsed, 0 undecided obligation(s)
  failures   no un-declared Failure surface
  callsite   scale: `1 <= x` for param `x` at 21:11 — PROVED [native, checked]
  callsite   scale: `1 <= y` for param `y` at 21:11 — PROVED [native, checked]
  callsite   2/2 call-site `where` obligation(s) discharged (2 native, 0 by z3 only)
  refine     even: `result % 2 == 0` — PROVED [native, checked]
  refine     rem: `0 <= result` — REFUTED [native, checked] (a counterexample exists: an input admitted by `rem`'s `where`s breaks it)
  refine     scale: `result >= x` — PROVED [native, checked]
  refine     square: `0 <= result` — PROVED [native, checked]
  refine     3 fn refinement(s) proved (3 native, 0 by z3 only)
  certs      6 native verdict(s) certificate-checked (5 proved, 1 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    5 proved (checked), 1 assumed, 1 not proved — assumed: the unbounded-integer model
```

  What the built-in solver leaves undecided goes to Z3 when it is installed, and the line
  says so:

```artex
// The Cauchy-Schwarz inequality needs (a*y - b*x)^2 >= 0, which the built-in solver does not find.
// With Z3 installed the verdict is `PROVED by z3 only`; without it, UNDECIDED.
fn cauchy(a: i64, b: i64, x: i64, y: i64) -> i64 where result <= (a * a + b * b) * (x * x + y * y) {
    (a * x + b * y) * (a * x + b * y)
}

fn main() -> i64 {
    print(cauchy(1, 2, 3, 4))
    0
}
```

*Snippet: `snippets/verification_12.ax`*

`ax verify` output with Z3 4.13.3 installed:

```
ok
  failures   no un-declared Failure surface
  refine     cauchy: `result <= (a * a + b * b) * (x * x + y * y)` — PROVED by z3 only
  refine     1 fn refinement(s) proved (0 native, 1 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    0 proved (checked), 1 assumed, 0 not proved — assumed: refinement `cauchy`: `result <= (a * a + b * b) * (x * x + y * y)` at 3:56 (z3 only)
```

  Without Z3 the line reads `UNDECIDED (the native solver cannot decide it; z3 not found)`
  and a note counts such obligations once; under `ax verify --no-z3` it reads
  `UNDECIDED (the native solver cannot decide it; z3 escalation disabled)`.

- know a length it cannot see, or reason about other non-arithmetic terms. The length of a
  list literal it does know: here the call is REFUTED, and the bad index still dies named at run
  time, since nothing is checked while the program runs:

```artex
// The prover knows a list literal's length, so `ax verify` refutes this call.
// Nothing is checked at run time: the bad index dies named there.
fn at(xs: List[i64], i: i64 where 0 <= i && i < len(xs)) -> i64 {
    get(xs, i)
}

fn main() -> i64 {
    print(at([1, 2, 3], 5))
    0
}
```

*Snippet: `snippets/verification_11_die.ax`*

`ax verify` output (exit status 1):

```
verify FAILED: 1 refuted, 0 unparsed, 0 undecided obligation(s)
  failures   no un-declared Failure surface
  callsite   at: cannot prove `0 <= i && i < len(xs)` for param `xs` at 8:11 — REFUTED [native, checked] (a caller value reaching this site violates the callee's `where`)
  callsite   0/1 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      1 native verdict(s) certificate-checked (0 proved, 1 refuted), 0 rejected
  receipt    0 proved (checked), 0 assumed, 1 not proved
```

A length that is not a literal's (a parameter's, or one the program may have grown) stays
UNDECIDED unless a `where` bounds it.

`ax run` of this program stops at `get` with `error: index 5 out of bounds for a list of
length 3` (the run-time check is the backstop the prover does not yet replace).

- assume anything about a call through a closure or function value: its result is an
  unconstrained value;
- reason about the 63-bit range, except with bit operators ([bits](#bits)): `PROVED` and `REFUTED` are judged over unbounded integers,
  so a proved postcondition can still be violated by an overflow, which dies named at run
  time ([types](types.md));
- prove termination without a `decreases` measure, measure mutual recursion, reason about
  memory safety, or anything about code that is not refined;
- refute an obligation whose path passes a condition it cannot read (it is OUTSIDE PROFILE,
  above), or join more than 8 live branches of one value;
- accept a proof step inside a loop body.

### Lengths of borrowed lists

In a result refinement, `len(xs)` refers to the length **at return**.
Save the entry length in a local to express a change:

```artex
fn grow(xs: mut List[i64]) -> i64 where result == 1 {
    let before = len(xs)
    push(xs, 7)
    len(xs) - before
}
```

`ax verify --strict --no-z3` proves this refinement with a checked native
certificate. The verifier models each `push` as adding one and each `set`
as preserving length. A `ref List[T]` helper that only reads the list
can also retain an upper bound from its parameter refinement.

This rule covers a single borrowed list in a straight-line helper with
direct length reads, integer literals, variables, addition, subtraction
and discarded writes. An unknown call could mutate a shared list through
another parameter. For such calls, branches and other unsupported bodies,
the verifier falls back to its ordinary mutable-length rules.

A program that makes a list shorter (`list_cut`, or `truncate`, `clear` and `pop` of `std::list`) loses
the assumption that lists only grow: facts about lengths are then not used, and an obligation that needs
one is UNDECIDED.

The verifier can also track independent fresh lists through consecutive direct
calls. It checks each precondition using the length **before** the call
and instantiates the result refinement using the length **after** it.

```artex
fn add(xs: mut List[i64] where len(xs) == 1) -> i64 where result == len(xs) {
    push(xs, 2)
    len(xs)
}
fn pair(xs: ref List[i64] where len(xs) == 2) -> i64 { len(xs) }

fn size() -> i64 where result == 4 {
    let xs = [1]
    let n = add(xs)
    pair(xs)
    len(xs) + n
}
```

Here `add` grows the list to two elements. The call to `pair` satisfies
its precondition, and `n` and `len(xs)` are both `2`. Replacing `pair(xs)`
with a second `add(xs)` fails strict verification.

The caller calculation starts with a list literal, including `[]`, and
uses the helper body to count writes even when there is no result
refinement. Use variables or integer literals as arguments, with one
tracked list per call. An alias or an unknown call can end tracking.
The receipt lists the
builtin length model as an assumption even when all lengths fold to constants.

After an `if` with a simple guard, the verifier keeps each length that
agrees across the arms. For example, if `a` and `b` start with one item
each and only one arm appends to `a`, `len(b) == 1` still follows.
The exact length of `a` is unknown, although the caller may still borrow
`a` again. If both arms append once to `a`, `len(a) == 2` follows too.

## The receipt: what a run established

A green run is only as good as what it rests on. The last line of every report that judged
something is a **receipt summary**: how many obligations were proved with a checked
certificate, how many things those proofs lean on without this run having proved them, and how
many obligations were not proved, with the assumed items named. `ax verify --receipt out.json
f.ax` writes the whole receipt as JSON (ADR-0164).

```artex
// The receipt: what a run rests on. `nonempty` is a lemma the solver cannot establish (a
// list's length is never refuted), and `last_index` proves its postcondition only by leaning
// on it. Its line says "modulo"; the receipt lists the lemma under "assumed".
lemma nonempty(xs: List[i64]) where len(xs) >= 1 { }

fn last_index(xs: List[i64]) -> i64 where result >= 0 {
    nonempty(xs)
    len(xs) - 1
}

fn main() -> i64 {
    print(last_index([4, 5]))
    0
}
```

*Snippet: `snippets/verification_27.ax`*

`ax run` output: `1`. `ax verify` output:

```
ok, with 1 UNDECIDED obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  refine     last_index: `result >= 0` — PROVED [native, checked] modulo the lemma `nonempty` (UNDECIDED), which is not proved
  lemma      nonempty: `len(xs) >= 1` — UNDECIDED (a counterexample needs a value of `len(xs)` the prover cannot rule out (no in-fragment `where` bounds it, or the collection may have grown since) — add one to decide)
  lemma      0/1 lemma(s) proved (0 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      1 native verdict(s) certificate-checked (1 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    1 proved (checked), 3 assumed, 1 not proved — assumed: the unbounded-integer model; the lemma `nonempty` (UNDECIDED); the builtin model of `len`
```

The three groups:

| Group | What is in it |
|---|---|
| proved | every obligation whose verdict is `PROVED` with a certificate the checker accepted, including one proved only `modulo` something, which then *rests on* an assumed item |
| assumed | what the proved obligations lean on that this run did not prove: a contract, lemma, `assert` or measure that is not established (by name, with its verdict); "assuming termination" of a recursion; the integer model (unbounded integers; PROVED means "whenever it returns normally"); the builtin model of `len`; raw-memory or foreign builtins (`mem_alloc`, `store8`, `sys_*`, ...) a proved function calls; and verdicts accepted without a certificate (`PROVED by z3 only`, the ε-law floor, the memory-token bookkeeping, a `decreases` with no recursive call) |
| not proved | `REFUTED`, `UNDECIDED`, `OUTSIDE PROFILE`, `UNPARSED`, `CAN FAIL` |

Dependencies are followed: a proof that uses a proved callee's contract also rests on whatever
that contract rests on. Dropped hypotheses are not listed as assumptions: dropping one only
weakens what the solver may use (the certificate's `uses.dropped` in `--cert` lists them).

The JSON (`"format": "artex-receipt-1"`) records the profile name, the tool (the `axc` binary,
its SHA-256, and the git commit of its checkout with a dirty flag), the flags, the SHA-256 of
the entry file and of the resolved unit that was verified, which oracles are installed (z3,
Lean, Quint: reported, never run), the headline and exit status, and one record per obligation:
kind, function, obligation, position, verdict, engine (`native`, `z3 only`, `bookkeeping` or
`none`), certificate (`checked` or `none`), group, reason, the assumed items it rests on, and
the exact report line. For the snippet above (abridged):

```
  "summary": {"proved": 1, "assumed": 3, "not_proved": 1},
  "assumed": [
    {"id": "A1", "kind": "integer-model", "what": "the model: unbounded integers, ...", "used_by": [1]},
    {"id": "A2", "kind": "lemma", "what": "the lemma `nonempty` (UNDECIDED) — leaned on, not proved in this run", "used_by": [1]},
    {"id": "A3", "kind": "builtin-model", "what": "the builtin model of `len`: ...", "used_by": [1]}
  ],
  "obligations": [
    {"id": 1, "kind": "refinement", "fn": "last_index", "obligation": "`result >= 0`", "at": "6:43", "verdict": "PROVED", "engine": "native", "certificate": "checked", "group": "proved", "reason": "modulo the lemma `nonempty` (UNDECIDED), which is not proved", "rests_on": ["A2", "A3", "A1"], ...},
    {"id": 2, "kind": "lemma", "fn": "nonempty", ..., "verdict": "UNDECIDED", "engine": "none", "certificate": "none", "group": "not proved", ...}
  ]
```

The receipt is built from the same verdicts the report prints, at the same place, so the two
cannot disagree.

## The verification profile: `artex-verify-2`

`ax verify` models a declared, named and versioned fragment of the language. A verdict that turns
on something outside it reads `OUTSIDE PROFILE`, naming the construct, its position and the row
below; `UNDECIDED` means the obligation is inside the profile and the solver could not decide
it. `ax verify --profile` prints the table (the code's single table, `verify.ax vprof_table`);
a receipt records the profile name.

| Kind | Inside the profile |
|---|---|
| type | `i64` values and integer literals, as unbounded integers (overflow traps at run time, ADR-0154) |
| type | `Bool` values, as 0/1; `Field[p]` parameters, as integers in `[0, p)` |
| type | a list, array or `Str` through `len(x)` of a variable: a non-negative integer; only lower bounds survive a call |
| expression | `+`, `-`, `*`; `/` and `%` by a nonzero integer constant (truncating); comparisons; `&&`, `\|\|`, `!` over comparisons |
| expression | `&`, `\|`, `^`, `<<`, `>>`, `~`, on numbers of 63 bits; a shift by a count that is not shown to be in 0..62 has an unknown result |
| expression | a call to a `pure fn` / `spec fn` whose parameters and result are all `i64` or `Bool` (a term with its contract, unfolded in lemmas and by `unfold`) |
| expression | a call to a fn whose `where` contract is in the profile (its postcondition assumed once its preconditions prove) |
| statement | `let`, `var`, `:=`, `if` and `match` (integer, Bool and variable patterns) on the statement spine; `while c where inv` and `for i in a..b`, through the invariant; `assert p`, `unfold`, lemma calls |
| function | `fn` with `where` pre- and postconditions (partial correctness); `pure fn`, `spec fn`, `lemma`; `decreases e` on direct self-recursion; recursion without a measure, as "assuming termination" |

| Kind | Outside the profile (`OUTSIDE PROFILE`) |
|---|---|
| type | floating-point values; strings (other than their `len`); the contents of lists, dicts and records |
| expression | a record field read; a call to a fn with no in-profile contract that is not a `pure fn` over `i64`/`Bool`; a builtin other than `len`; `len` of an expression that is not a variable; `/` or `%` by a divisor that is not a nonzero constant |
| expression | function values (a lambda, a call through a parameter or closure); an `if`, `match` or block used as a value inside an expression; a constructor or enum value; a `Bool` variable used directly as a predicate |
| statement | effects: a call under a `with` handler, `try`, an operation; the result of a loop without a `where` invariant, or with a `break` that does not keep it |
| function | termination of loops and of mutually recursive functions |

```artex
// A postcondition that turns on a record field is outside the verification profile: the
// verdict names the construct and its position instead of reading UNDECIDED.
struct Account {
    balance: i64,
}

fn balance_of(a: Account) -> i64 where result >= 0 {
    a.balance
}

fn floor0(x: i64) -> i64 where result >= 0 {
    if x < 0 { 0 } else { x }
}

fn main() -> i64 {
    print(balance_of(Account(balance: 3)))
    print(floor0(-2))
    0
}
```

*Snippet: `snippets/verification_28.ax`*

`ax run` prints `3` and `0`. `ax verify` output (exit status 0; 1 with `--strict`):

```
ok, with 1 OUTSIDE PROFILE obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  refine     balance_of: `result >= 0` — OUTSIDE PROFILE (`a.balance` at 8:5 — a record field read)
  refine     floor0: `result >= 0` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      1 native verdict(s) certificate-checked (1 proved, 0 refuted), 0 rejected
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  note       OUTSIDE PROFILE = the obligation turns on a construct the declared verification profile artex-verify-2 does not model (`ax verify --profile` lists it); not proved, and `ax verify --strict` fails on it
  receipt    1 proved (checked), 1 assumed, 1 not proved — assumed: the unbounded-integer model
```

Which reasons are which: an unrefined parameter, a length, a callee postcondition too weak to
rule out a counterexample, an unproved precondition, a lemma or assert that is not proved, and
a solver or Z3 limit are `UNDECIDED`. A predicate or obligation term outside the rows above, a
value the walk could not model (an opaque call result, a field, a string, a value computed by
an `if` used as an expression, a loop with no invariant), and a call under a handler are
`OUTSIDE PROFILE`. On the tour, the examples and the reference snippets no verdict changed; in
the oracle corpus one did (`hard.ax`'s `vdiv`, `x / y`, now `OUTSIDE PROFILE`).

## The oracle gate

Z3 is not a dependency of any verdict; it is kept to judge the built-in solver.
`ax verify --oracle f.ax` decides every obligation with both engines independently and prints
one line per verification condition (`P` proved, `R` refuted, `U` undecided).
`scripts/ax-oracle.sh` runs that over the corpus in `compiler/selfhost/tests/oracle/` and fails
when one engine proves what the other refutes; what Z3 decides and the built-in solver does not
is printed as the solver's worklist. It is part of `scripts/ax-test.sh` and skips, saying so,
where Z3 is not installed.

Operations that can fail (index out of range, missing key, overflow, division by zero) now
stop the program with a named error instead of answering a wrong value, so a refinement that
rules them out turns a run-time death into a compile-time guarantee only where the verdict is
`PROVED`.

## Model checking: `std::mc`

Refinements prove facts about one function. A model checker answers a different question:
does a system of steps (two processes sharing a lock, a protocol, a buffer) stay safe under
*every* order in which its steps can happen? `std::mc` explores every reachable state of a
state machine written in ordinary Artex and reports, for each property, one of three
verdicts:

| Verdict | Meaning |
|---|---|
| `HOLDS` | every reachable state was generated and checked; the search ran to the end within its caps |
| `VIOLATED` | a reachable state breaks the property; the result carries a shortest trace of states leading to it |
| `BOUND` | a cap (states, depth or time) stopped the search first; this is not a proof, and is never reported as `HOLDS` |

A machine is three things:

- a list of initial states;
- a successor function `next(s)` returning the list of states one step can lead to (several
  entries for a nondeterministic choice, an empty list when no step is possible);
- named invariants, each a pair `[name, pred]` where `pred(s)` returns a `Bool`.

States are ordinary values (integers, strings, lists, tuples, structs) compared structurally:
two equal states, however they were built, are one state. `mc_check(inits, next, invariants,
opts)` returns one `McResult` per invariant (fields `property`, `verdict`, `states`, `depth`,
`trace`, `loop_at`, `reason`), and `mc_report` prints them, returning the number of violations.

### A worked example: a lock with a race

The lock below tests "is it free?" in one step and takes it in the next. That gap is the bug.

```artex
// A lock whose "is it free?" test and "take it" step are separate: both processes can see it
// free before either takes it. The model checker finds the interleaving.
use std::mc::{mc_check, mc_opts, mc_report}

// pc: 0 idle, 1 saw the lock free, 2 in the critical section
struct St { pc0: i64, pc1: i64, locked: Bool }

fn set_pc(s: St, who: i64, pc: i64, locked: Bool) -> St {
    if who == 0 { St(pc0: pc, pc1: s.pc1, locked: locked) } else { St(pc0: s.pc0, pc1: pc, locked: locked) }
}

// the steps process `who` can take from `s`, appended to `out`
fn steps(s: St, who: i64, out: Dyn) -> Dyn {
    let pc = if who == 0 { s.pc0 } else { s.pc1 }
    if pc == 0 && !s.locked { push(out, set_pc(s, who, 1, false)) }
    else if pc == 1 { push(out, set_pc(s, who, 2, true)) }
    else if pc == 2 { push(out, set_pc(s, who, 0, false)) }
    else { out }
}

// every successor: either process may move
fn next(s: St) -> Dyn { steps(s, 1, steps(s, 0, list())) }

fn mutual_exclusion(s: St) -> Bool { !(s.pc0 == 2 && s.pc1 == 2) }

fn main() -> i64 {
    let start = St(pc0: 0, pc1: 0, locked: false)
    let results = mc_check([start], next, [["mutual_exclusion", mutual_exclusion]], mc_opts())
    mc_report(results)
}
```

*Snippet: `snippets/verification_19.ax`*

Output (exit status 1, the number of violations):

```
VIOLATED mutual_exclusion at depth 4 (13 states explored)
  0: St(0, 0, false)
  1: St(1, 0, false)
  2: St(1, 1, false)
  3: St(2, 1, true)
  4: St(2, 2, true)
```

Read the trace as an interleaving: process 0 sees the lock free (state 1), process 1 sees it
free too (state 2), process 0 takes it (state 3), and process 1 takes it as well (state 4): both
are inside. No shorter interleaving exists, because the search is breadth-first. The Bool field
prints as `0`/`1` because the trace holds states as `Dyn`.

### The fix, a liveness question, and a cap

Making the test and the take one step removes the race. `mc_eventually(inits, next, name, p,
opts)` asks a liveness question: does every run eventually reach a state where `p` holds? It
answers with a *lasso* when some run can avoid `p` forever: the trace ends in a state that steps
back to `trace[loop_at]`. There is no fairness: a process that is never scheduled is a legal run.
`McOpts` sets the caps and asks for the deadlock check (a reachable state with no successors).

```artex
// The same lock with an atomic test-and-set, a liveness question, and a search that a cap stops.
use std::mc::{McOpts, mc_check, mc_eventually, mc_report}

struct St { pc0: i64, pc1: i64, locked: Bool }

fn set_pc(s: St, who: i64, pc: i64, locked: Bool) -> St {
    if who == 0 { St(pc0: pc, pc1: s.pc1, locked: locked) } else { St(pc0: s.pc0, pc1: pc, locked: locked) }
}

// test-and-set in one step: idle and unlocked -> critical and locked
fn steps(s: St, who: i64, out: Dyn) -> Dyn {
    let pc = if who == 0 { s.pc0 } else { s.pc1 }
    if pc == 0 && !s.locked { push(out, set_pc(s, who, 2, true)) }
    else if pc == 2 { push(out, set_pc(s, who, 0, false)) }
    else { out }
}

fn next(s: St) -> Dyn { steps(s, 1, steps(s, 0, list())) }

fn mutual_exclusion(s: St) -> Bool { !(s.pc0 == 2 && s.pc1 == 2) }

fn p0_inside(s: St) -> Bool { s.pc0 == 2 }

// a counter with no upper bound: no search can exhaust it
fn up(n: i64) -> Dyn { [n + 1] }

fn small(n: i64) -> Bool { n < 1000000 }

fn main() -> i64 {
    let caps = McOpts(max_states: 1000, max_depth: 100, max_ms: 10000, deadlock: true)
    let start = St(pc0: 0, pc1: 0, locked: false)
    let safety = mc_check([start], next, [["mutual_exclusion", mutual_exclusion]], caps)
    // without fairness, process 1 may take the lock forever while process 0 never gets in
    let live = mc_eventually([start], next, "p0_gets_in", p0_inside, caps)
    let capped = mc_check([0], up, [["small", small]], caps)
    mc_report(push(safety, live))
    mc_report(capped)
    0
}
```

*Snippet: `snippets/verification_20.ax`*

Output:

```
HOLDS mutual_exclusion (3 states, depth 1, exhausted)
HOLDS deadlock (3 states, depth 1, exhausted)
VIOLATED p0_gets_in: lasso of 2 states, loops back to step 0 (3 states explored)
  0: St(0, 0, false)  <- loop target
  1: St(0, 2, true)
  (step 1 -> 0)
BOUND small: depth cap 100 hit (101 states, depth 100) - not exhausted, not a proof
BOUND deadlock: depth cap 100 hit (101 states, depth 100) - not exhausted, not a proof
```

The lasso is process 1 taking and releasing the lock forever while process 0 waits. The counter
has no last state, so its search stops at the depth cap and says so.

### Writing `next` as straight-line code

A multi-shot handler can enumerate the choices for you: `choose(n)` stands for "any of `n`
branches", and the handler resumes every branch and collects the states. The program runs on the
interpreter tier, because multi-shot handlers are not compiled natively yet (the first line of the
output is the driver saying so).

```artex
// The successor function written as straight-line code: `choose(n)` picks one of n branches, and
// a multi-shot handler resumes every branch and collects the states.
use std::mc::{McOpts, mc_check, mc_report}

effect Choose {
    gr[*] choose(n: i64) -> i64
}

handler All for Choose {
    choose(n) => {
        let out = list()
        var i := 0
        while i < n {
            for s in resume(i) { push(out, s) }
            i := i + 1
        }
        out
    }
}

struct St { pc0: i64, pc1: i64, flag: Bool }

// pick a process, then take its step (an empty list: that process is blocked)
fn step(s: St) -> Dyn performs choose {
    let who = choose(2)
    let pc = if who == 0 { s.pc0 } else { s.pc1 }
    if pc == 0 && !s.flag { [put(s, who, 1, s.flag)] }
    else if pc == 1 { [put(s, who, 2, true)] }
    else if pc == 2 { [put(s, who, 0, false)] }
    else { list() }
}

fn put(s: St, who: i64, pc: i64, flag: Bool) -> St {
    if who == 0 { St(pc0: pc, pc1: s.pc1, flag: flag) } else { St(pc0: s.pc0, pc1: pc, flag: flag) }
}

fn next(s: St) -> Dyn { with All { step(s) } }

fn mutex(s: St) -> Bool { !(s.pc0 == 2 && s.pc1 == 2) }

fn main() -> i64 {
    let rs = mc_check([St(pc0: 0, pc1: 0, flag: false)], next, [["mutex", mutex]], McOpts(max_states: 1000, max_depth: 100, max_ms: 0, deadlock: false))
    mc_report(rs)
}
```

*Snippet: `snippets/verification_21.ax`*

Output (exit status 1):

```
VIOLATED mutex at depth 4 (13 states explored)
  0: St(0, 0, false)
  1: St(1, 0, false)
  2: St(1, 1, false)
  3: St(2, 1, true)
  4: St(2, 2, true)
```

### Limits

- `next` must be total: the successors of a state that breaks an invariant are still explored
  (one search judges every property).
- State identity uses the `print` rendering as a hash and `==` to decide. A float `NaN` is not
  equal to itself and `0.0`/`-0.0` render differently, so states holding them can be visited more
  than once; a closure inside a state stops the program (closures have no `==`).
- The time cap reads the clock through `std::time`, which works only on the native tier; on the
  interpreter pass `max_ms: 0`.
- Speed: about 200 000 states a second natively for small struct states; the interpreter is
  roughly 200 times slower.

### The Quint oracle

The checker is judged against [Quint](https://quint-lang.org). `scripts/ax-model-oracle.sh`
runs every machine in `compiler/selfhost/tests/model/`, each written once in Artex and once in
Quint, and compares: an Artex `HOLDS` that Quint's random simulation violates is a failure; every
Artex counterexample is replayed step by step against the Quint model; and every state Quint's
simulation reaches must be one the Artex search found. Quint's simulator can only fail to
contradict a `HOLDS`; it does not prove one. The script skips, saying so, where Quint is not
installed.

## Not yet available

- Writing or importing Lean proofs (`ax verify --lean dir` only exports obligations and
  certificate replays for Lean to judge), and model
  checking as syntax: `std::mc` is a library; there is no `spec` block, no `always`/`eventually`
  operators, no fairness, and no `ax model` command.
- Reusable refinement aliases: a refinement is written on each parameter or result.
- Quantifiers, and facts about collection contents; a `pure fn` over lists, strings or records
  may be called in a `where` but is outside the verification profile (`OUTSIDE PROFILE`).
  Unfolding is one level per mention, with no automatic induction.
- Purity in function types (`pure fn(i64) -> i64`): a function value stored in data cannot be
  called in pure code, and a named helper that mutates an accumulator passed to it as an
  argument is not pure even when every caller passes a fresh one.

*Design notes: ADR-0094 (decidable floor), ADR-0099 (SMT driver), ADR-0110 (refinement syntax), ADR-0155 (verdicts and exit policy), ADR-0158 (contracts compose), ADR-0161 (proof authoring), ADR-0162 (the native solver; Z3 as oracle), ADR-0164 (certificates; Lean and Quint as oracles), ADR-0055 (model checking).*
