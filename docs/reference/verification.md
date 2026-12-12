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

The predicates are linear arithmetic over integers with `&&`, `||` and comparisons. `ax
verify` judges each function body against its result predicate and each call site against the
callee's parameter predicates, and prints **one verdict line per obligation**:

| Verdict | Meaning |
|---|---|
| `PROVED` | discharged by the built-in linear-arithmetic procedure, or by Z3 when installed |
| `REFUTED` | proven false: every value that can reach the point violates the predicate, or a counterexample exists using only values the `where`s allow |
| `UNDECIDED` | neither proved nor refuted, with the reason: the counterexample depends on a value nothing constrains (an unrefined parameter, a call result), the predicate is outside the linear fragment, or Z3 is absent |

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
  callsite   inc: `0 <= x` for param `x` at 11:11 — PROVED
  callsite   1/1 call-site `where` obligation(s) discharged (lia/z3)
  refine     clamp_low: `0 <= result` — PROVED
  refine     inc: `0 <= result` — PROVED
  refine     2 fn refinement(s) proved (L1 lia + z3 escalation)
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
  callsite   inc: cannot prove `0 <= x` for param `x` at 8:11 — REFUTED (a caller value reaching this site violates the callee's `where`)
  callsite   0/1 call-site `where` obligation(s) discharged (lia/z3)
  refine     inc: `0 <= result` — PROVED
  refine     1 fn refinement(s) proved (L1 lia + z3 escalation)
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
  callsite   bad: `0 <= x` for param `x` at 8:11 — PROVED
  callsite   1/1 call-site `where` obligation(s) discharged (lia/z3)
  refine     bad: `result < x` — REFUTED (no input admitted by `bad`'s `where`s establishes it)
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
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
  callsite   0/2 call-site `where` obligation(s) discharged (lia/z3)
  refine     inc: `0 <= result` — PROVED
  refine     1 fn refinement(s) proved (L1 lia + z3 escalation)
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
  callsite   sum_to: `0 <= n` for param `n` at 13:11 — PROVED
  callsite   1/1 call-site `where` obligation(s) discharged (lia/z3)
  refine     sum_to: `0 <= result` — PROVED
  refine     1 fn refinement(s) proved (L1 lia + z3 escalation)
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
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
```

`ax check` accepts `risky`; the report is advice. Adding `performs raise` to `risky`, or
handling the Failure, clears it.

## `ax spec`

`ax spec file.ax` prints the refinements of a file as `requires`/`ensures` specifications
(`spec inc { requires 0 <= x; ensures 0 <= result; }`), for use by external tools.

## What `ax verify` proves, and what it does not

It proves (`PROVED`) or refutes (`REFUTED`):

- result and parameter refinements that follow from linear integer arithmetic (the built-in
  decision procedure), at every call site, each with its own verdict line;
- loop invariants (established on entry, preserved by the body);
- the undeclared-Failure surface of each function (advice only: the `CAN FAIL` lines do not
  change the exit status).

It does not:

- run at run time: nothing is checked while the program executes, and `ax run` of a program
  with a refuted refinement just runs it;
- prove nonlinear facts (for example `0 <= x * x`) without the external SMT solver Z3. The
  solver is invoked as a subprocess when it is installed; where it is missing such
  obligations are `UNDECIDED` and the report says so:

```artex
// A nonlinear refinement needs the external solver Z3; without it the verdict is UNDECIDED.
fn square(x: i64) -> i64 where 0 <= result {
    x * x
}

fn main() -> i64 {
    print(square(5))
    0
}
```

*Snippet: `snippets/verification_10.ax`*

`ax verify` output (Z3 is not installed on the machine this page was written on):

```
ok, with 1 UNDECIDED obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  refine     square: `0 <= result` — UNDECIDED (outside the linear fragment; z3 not found)
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
  note       z3 not found — 1 obligation(s) undischarged (lia UNKNOWN; install z3 to escalate them)
```

- decide a refinement that mentions `len(..)` or other non-arithmetic terms: it is
  `UNDECIDED (outside the verifiable fragment ...)` and the call proceeds:

```artex
// A refinement that mentions len(..) is outside the verifiable fragment: UNDECIDED.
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
  callsite   at: cannot prove `0 <= i && i < len(xs)` for param `xs` at 8:11 — UNDECIDED (outside the verifiable fragment — linear integer arithmetic over the params)
  callsite   0/1 call-site `where` obligation(s) discharged (lia/z3)
  refine     0 fn refinement(s) proved (L1 lia + z3 escalation)
```

`ax run` of this program stops at `get` with `error: index 5 out of bounds for a list of
length 3` (the run-time check is the backstop the prover does not yet replace).

- assume a callee's postcondition at its call sites, or prove a recursive function: callee
  results are unconstrained values;
- reason about the 63-bit range: `PROVED` and `REFUTED` are judged over unbounded integers,
  so a proved postcondition can still be violated by an overflow, which dies named at run
  time ([types](types.md));
- prove termination, memory safety, or anything about code that is not refined.

Operations that can fail (index out of range, missing key, overflow, division by zero) now
stop the program with a named error instead of answering a wrong value, so a refinement that
rules them out turns a run-time death into a compile-time guarantee only where the verdict is
`PROVED`.

## Not yet available

- Anything beyond refinements, loop invariants and the failure surface: the design calls for
  Lean interop and model checking, but no command in `scripts/ax` exposes them today.
- Reusable refinement aliases: a refinement is written on each parameter or result.

*Design notes: ADR-0094 (decidable floor), ADR-0099 (SMT driver), ADR-0110 (refinement syntax), ADR-0155 (verdicts and exit policy).*
