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
| `PROVED [native]` | discharged by the built-in solver |
| `PROVED by z3 only` | the built-in solver could not decide it; the external solver Z3, when installed, proved it |
| `REFUTED [native]` / `REFUTED by z3 only` | proven false: every value that can reach the point violates the predicate, or a counterexample exists using only values the `where`s allow. The built-in solver refutes only on a concrete integer input it has evaluated against the predicate |
| `UNDECIDED` | neither proved nor refuted, with the reason: the counterexample depends on a value nothing constrains (an unrefined parameter, a call result), the predicate is outside the fragment, or the built-in solver cannot decide it and Z3 is absent, gave up, or was disabled |

The built-in solver is written in Artex (`compiler/selfhost/lia.ax`): linear integer arithmetic
by Fourier–Motzkin elimination with case splits, `/` and `%` by a constant rewritten exactly
into linear constraints, products bounded by facts about their factors (signs, bounds, squares,
small ranges), and a bounded search for a counterexample. Z3 is consulted only for what it
leaves undecided, and the summary lines count the two engines apart. `ax verify --no-z3` (or
`AX_NO_Z3=1`) runs the built-in solver alone, so a report reads the same on a machine with or
without Z3.

The exit status follows the verdicts: any `REFUTED` makes `ax verify` print `verify FAILED`
and exit `1`; `UNDECIDED` alone exits `0` and the headline says
`ok, with N UNDECIDED obligation(s) — not proved`; a bare `ok` means everything stated was
proved. `ax verify --strict` also exits `1` on `UNDECIDED`. A predicate that is not a
predicate is already an `ax check` error (below).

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
  callsite   inc: `0 <= x` for param `x` at 11:11 — PROVED [native]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     clamp_low: `0 <= result` — PROVED [native]
  refine     inc: `0 <= result` — PROVED [native]
  refine     2 fn refinement(s) proved (2 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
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
  callsite   inc: cannot prove `0 <= x` for param `x` at 8:11 — REFUTED [native] (a caller value reaching this site violates the callee's `where`)
  callsite   0/1 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     inc: `0 <= result` — PROVED [native]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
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
  callsite   bad: `0 <= x` for param `x` at 8:11 — PROVED [native]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     bad: `result < x` — REFUTED [native] (no input admitted by `bad`'s `where`s establishes it)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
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
  refine     inc: `0 <= result` — PROVED [native]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
```

`ax verify --strict` prints the same report under the headline
`verify FAILED (--strict): 2 undecided obligation(s)` and exits `1`. Adding `where 0 <= n` to
`twice` turns both lines into `PROVED`.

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
itself** (`AX0022`).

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
  callsite   sum_to: `0 <= n` for param `n` at 13:11 — PROVED [native]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     sum_to: `0 <= result` — PROVED [native]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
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
```

`ax check` accepts `risky`; the report is advice. Adding `performs raise` to `risky`, or
handling the Failure, clears it.

## `ax spec`

`ax spec file.ax` prints the refinements of a file as `requires`/`ensures` specifications
(`spec inc { requires 0 <= x; ensures 0 <= result; }`), for use by external tools.

## What `ax verify` proves, and what it does not

It proves (`PROVED`) or refutes (`REFUTED`):

- result and parameter refinements over integer arithmetic, at every call site, each with its
  own verdict line naming the engine that decided it;
- a callee's proved postcondition, assumed at its call sites; a recursive function's
  postcondition, by assuming it at the recursive calls (`PROVED [native] (assuming
  termination ...)`: there is no termination argument yet);
- loop invariants (established on entry, preserved by the body);
- the undeclared-Failure surface of each function (advice only: the `CAN FAIL` lines do not
  change the exit status).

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
  callsite   scale: `1 <= x` for param `x` at 21:11 — PROVED [native]
  callsite   scale: `1 <= y` for param `y` at 21:11 — PROVED [native]
  callsite   2/2 call-site `where` obligation(s) discharged (2 native, 0 by z3 only)
  refine     even: `result % 2 == 0` — PROVED [native]
  refine     rem: `0 <= result` — REFUTED [native] (a counterexample exists: an input admitted by `rem`'s `where`s breaks it)
  refine     scale: `result >= x` — PROVED [native]
  refine     square: `0 <= result` — PROVED [native]
  refine     3 fn refinement(s) proved (3 native, 0 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
```

  What the built-in solver leaves undecided goes to Z3 when it is installed, and the line
  says so:

```artex
// x*x + y*y >= 2*x*y needs (x - y)^2 >= 0, which the built-in solver does not find.
// With Z3 installed the verdict is `PROVED by z3 only`; without it, UNDECIDED.
fn amgm(x: i64, y: i64) -> i64 where result >= 2 * x * y {
    x * x + y * y
}

fn main() -> i64 {
    print(amgm(3, 4))
    0
}
```

*Snippet: `snippets/verification_12.ax`*

`ax verify` output with Z3 4.13.3 installed:

```
ok
  failures   no un-declared Failure surface
  refine     amgm: `result >= 2 * x * y` — PROVED by z3 only
  refine     1 fn refinement(s) proved (0 native, 1 by z3 only)
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
```

  Without Z3 the line reads `UNDECIDED (the native solver cannot decide it; z3 not found)`
  and a note counts such obligations once; under `ax verify --no-z3` it reads
  `UNDECIDED (the native solver cannot decide it; z3 escalation disabled)`.

- decide a refinement over a length it cannot see — here the length of a list literal — or
  over other non-arithmetic terms: it is `UNDECIDED` and the call proceeds:

```artex
// The prover does not know the length of a list literal, so this call is UNDECIDED.
// The bad index then dies named at run time.
fn at(xs: List[i64], i: i64 where 0 <= i && i < len(xs)) -> i64 {
    get(xs, i)
}

fn main() -> i64 {
    print(at([1, 2, 3], 5))
    0
}
```

*Snippet: `snippets/verification_11_die.ax`*

`ax verify` output (exit status 0):

```
ok, with 1 UNDECIDED obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  callsite   at: cannot prove `0 <= i && i < len(xs)` for param `xs` at 8:11 — UNDECIDED (a counterexample needs the length of a value the prover cannot see)
  callsite   0/1 call-site `where` obligation(s) discharged (0 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
```

`ax run` of this program stops at `get` with `error: index 5 out of bounds for a list of
length 3` (the run-time check is the backstop the prover does not yet replace).

- assume anything about a call through a closure or function value: its result is an
  unconstrained value;
- reason about the 63-bit range: `PROVED` and `REFUTED` are judged over unbounded integers,
  so a proved postcondition can still be violated by an overflow, which dies named at run
  time ([types](types.md));
- prove termination, memory safety, or anything about code that is not refined.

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

## Not yet available

- Anything beyond refinements, loop invariants and the failure surface: the design calls for
  Lean interop and model checking, but no command in `scripts/ax` exposes them today.
- Reusable refinement aliases: a refinement is written on each parameter or result.

*Design notes: ADR-0094 (decidable floor), ADR-0099 (SMT driver), ADR-0110 (refinement syntax), ADR-0155 (verdicts and exit policy), ADR-0158 (contracts compose), ADR-0162 (the native solver; Z3 as oracle).*
