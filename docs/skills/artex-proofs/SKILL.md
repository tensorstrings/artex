---
name: artex-proofs
description: Write specifications and machine-checked proofs for Artex code — where contracts, pure fn, spec fn, lemma, assert, decreases, unfold, loop invariants — and read ax verify's verdicts and receipt honestly. Use when a task asks to specify, verify or prove a property of Artex code, or to explain an ax verify report.
---

# Proofs in Artex

`scripts/ax verify f.ax` proves integer properties written in the source. It is automatic: you
never write proof terms, only statements and hints (lemma calls, `assert` steps, `unfold`). It is
also narrow: integers and Bools only (the profile `artex-verify-2`). Written against commit
`e65c34a` (2026-12-19); every example in this skill was re-run there.

Read the `artex-language` skill first for the syntax.

## Rules of honesty (follow them exactly)

1. Never say a property is proved unless `ax verify` printed `PROVED` for it. Quote the verdict
   line.
2. `PROVED … modulo X` is **not** proved. Say so and name X.
3. `PROVED (assuming termination …)` is partial correctness only. Say so, or add `decreases`.
4. `PROVED by z3 only` has no certificate; say "proved by Z3 only".
5. Report the `receipt` line's assumed items. A green run always assumes at least "the
   unbounded-integer model": PROVED means "for unbounded integers, whenever the function
   returns normally". It does not mean the function cannot overflow, trap or loop.
6. Never weaken the statement to get PROVED. If the property cannot be proved, say which
   verdict you got and why, and leave the stronger statement with its verdict.
7. UNDECIDED and OUTSIDE PROFILE exit 0; `ax verify --strict` makes them fail. A bare `ok` means
   every obligation printed was PROVED; `ok, with N …` means some were not.

## The forms

```artex
fn bound(x: i64, lo: i64, hi: i64 where lo <= hi) -> i64 where lo <= result && result <= hi {
    if x < lo { lo } else if x > hi { hi } else { x }
}
```

| Form | Where | Meaning |
|---|---|---|
| `p: T where pred` | a parameter | precondition, checked at every call site |
| `-> T where pred` | the result; `result` names it | postcondition, checked against the body |
| `while c where inv { .. }` | a loop | invariant: true on entry, preserved by the body. Checked by `ax check` itself (`AX0022`) |
| `pure fn f(..)` | declaration | no effects, I/O or mutation of arguments. Only pure functions may appear in predicates |
| `spec fn f(..) -> T { .. }` | declaration | a pure function for specifications only, erased at run time; run-time code may not call it |
| `lemma l(p: T where pre) where post { body }` | declaration | a ghost theorem: never runs. Body: lemma calls, `assert` steps, `if`/`match` case splits. `{ }` if the solver proves it alone |
| `decreases e` | last clause of a fn or lemma header, before `{` | termination measure: `0 <= e` and smaller at each direct self-call. Required on a recursive lemma |
| `assert p` | a statement | a proof step with its own verdict; erased at run time. (`assert(p, "msg")` with parentheses is the run-time check) |
| `unfold f(args)` | a statement | unfold the definition of a pure/spec fn once more at this point |
| `l(args)` on its own line | a lemma call | checks `l`'s preconditions here, then adds its postcondition as a fact |

Predicates use `+ - *`, `/` and `%` by a nonzero constant, `& | ^ << >> ~`, comparisons, `&&`, `||`, `!`,
`len(x)` of a variable, and calls to `pure fn`/`spec fn` whose parameters and result are `i64` or
`Bool`. Comparisons do not chain: `0 <= i && i < n`.

## The method

1. **State the property** as a postcondition (or a lemma). Make every precondition it needs
   explicit with `where` on the parameters.
2. **Run** `scripts/ax verify --no-z3 f.ax` (the built-in solver alone, reproducible), then
   without `--no-z3` if Z3 is installed.
3. **Read each line** ([`verdicts.md`](verdicts.md)):
   - `PROVED [native, checked]`: done for that obligation.
   - `REFUTED`: the statement is false for some admitted input. Read the counterexample
     (`AX_VERIFY_CEX=1` prints the replayed input as a `cex` line for postconditions of
     functions with only `i64` parameters). Fix the code or add the missing precondition, if the
     precondition is genuinely part of the contract.
   - `UNDECIDED (… needs a value of n that no in-fragment where … rules out)`: add the
     missing `where` on that parameter, if it is a true requirement.
   - `UNDECIDED` from a solver limit (products, many divisions): give the solver linear facts
     through a lemma or `assert` steps ([`examples.md`](examples.md), "lemma about division").
   - `OUTSIDE PROFILE (<construct> at L:C …)`: restructure so the property only turns on
     integers (bind an `if` with `let`, pass a field's value as a parameter, give the loop a
     `where` invariant), or state the limitation honestly. See [`limits.md`](limits.md).
   - `modulo X`: prove X first.
   For a recursive function, try the plain recursive definition with `decreases` first: each
   self-call assumes the function's own postcondition (the induction hypothesis), so
   `fn triangle(n: i64 where n >= 0) -> i64 where result == n * (n + 1) / 2 decreases n { if n == 0 { 0 } else { n + triangle(n - 1) } }`
   is `PROVED [native, checked]` as written (measured by a fresh agent using this pack).
4. **Help, never weaken**: add `assert` steps for intermediate facts, call lemmas, add `decreases`
   to recursive functions, `unfold` a definition the solver needs one level deeper. Products are
   the usual obstacle: the built-in solver treats `x * y` as an atom with a few facts (signs,
   squares, small ranges). Assert the product identity a human would use
   (`assert (x - y) * (x - y) >= 0`, `assert (i - n) * (i + n) == 0`) and the goal often follows.
   Asserts may stand in function bodies and `if` branches, not in loop bodies: when a loop
   invariant needs one, write the loop as a recursive helper with a contract.
5. **Finish** with `scripts/ax verify f.ax`, `scripts/ax check f.ax`, and a run of the program on
   both tiers (the `artex-language` checklist). Report verdict lines and the receipt.

## A first proof, end to end

```artex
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

`scripts/ax verify --no-z3` (exit 0):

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

Without the loop's `where`, the postcondition reads `OUTSIDE PROFILE (the value of s after a loop
with no where invariant …)`: the result of a loop is known only through its invariant.

More worked proofs (lemmas, induction, `spec fn`, `unfold`) with their real output:
[`examples.md`](examples.md). Shapes that do not work today and what to do instead:
[`limits.md`](limits.md).

## Reporting template

> `ax verify --no-z3 f.ax` printed `ok`. Lines: `refine f: \`…\` — PROVED [native, checked]`, …
> Receipt: `N proved (checked), M assumed, 0 not proved — assumed: the unbounded-integer model`.
> This means: for unbounded integers, whenever `f` returns, `…` holds. It does not rule out
> integer overflow at run time.
