# Task 3: a contract and a lemma proved by induction

**Task.** The sum of the first `n` odd numbers is `n * n`. State it once as a specification and
prove it by induction, and once as run-time code whose postcondition says it, proved by
`ax verify` without Z3. Report the verdicts and the receipt honestly.

**File.** `odds.ax`: `spec fn odd_sum` and `lemma odd_sum_square` (induction with
`decreases n`); `fn go` (a tail-recursive accumulator whose parameters carry the invariant
`s == i * i`, with `decreases n - i`) and `fn sum_odds(n) -> i64 where result == n * n`.

**Commands and expected output** (on a copy outside the repository):

```
$ scripts/ax check odds.ax
ok
$ scripts/ax run odds.ax              # axc interp-run: the same
100
0
$ scripts/ax verify --no-z3 odds.ax   # exit 0
ok
  failures   no un-declared Failure surface
  callsite   go: `0 <= i` for param `i` at 27:5 — PROVED [native, checked]
  callsite   go: `i <= n` for param `i` at 27:5 — PROVED [native, checked]
  callsite   go: `s == i * i` for param `i` at 27:5 — PROVED [native, checked]
  callsite   go: `0 <= i` for param `i` at 22:9 — PROVED [native, checked]
  callsite   go: `i <= n` for param `i` at 22:9 — PROVED [native, checked]
  callsite   go: `s == i * i` for param `i` at 22:9 — PROVED [native, checked]
  callsite   odd_sum_square: `n >= 0` for param `n` at 10:9 — PROVED [native, checked]
  callsite   sum_odds: `n >= 0` for param `n` at 31:11 — PROVED [native, checked]
  callsite   sum_odds: `n >= 0` for param `n` at 32:11 — PROVED [native, checked]
  callsite   9/9 call-site `where` obligation(s) discharged (9 native, 0 by z3 only)
  assert     go: `i == n` at 17:9 — PROVED [native, checked]
  assert     go: `(i - n) * (i + n) == 0` at 18:9 — PROVED [native, checked]
  assert     go: `i * i == n * n` at 19:9 — PROVED [native, checked]
  assert     3/3 assert step(s) proved
  decreases  go: `n - i` at the call at 22:9 — PROVED [native, checked]
  decreases  odd_sum: `n` at the call at 5:40 — PROVED [native, checked]
  decreases  odd_sum_square: `n` at the call at 10:9 — PROVED [native, checked]
  decreases  3/3 termination-measure obligation(s) proved
  refine     go: `result == n * n` — PROVED [native, checked]
  lemma      odd_sum_square: `odd_sum(n) == n * n` — PROVED [native, checked]
  refine     sum_odds: `result == n * n` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     2 fn refinement(s) proved (2 native, 0 by z3 only)
  certs      18 native verdict(s) certificate-checked (18 proved, 0 refuted), 0 rejected
  note       z3 escalation disabled (--no-z3 / AX_NO_Z3=1): every verdict is the native solver's
  note       PROVED is over unbounded integers: a proved property holds whenever the function returns normally — i64 overflow traps at run time (ADR-0154), so PROVED does not mean it cannot trap
  receipt    18 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

`scripts/ax verify odds.ax` (with Z3 installed) gives the same verdicts. Honest summary: for
unbounded integers, whenever `sum_odds(n)` returns it returns `n * n`, and it terminates (the
measure `n - i` is proved); the run can still overflow for `n` near 2^31.

**What the pack was missing** (both fixed in `artex-proofs`).

1. The first version used a `while` loop with the invariant `s == i * i`. `ax check` refused it:
   `AX0022 loop invariant not preserved by the iteration` (the step needs
   `(i + 1) * (i + 1) == i * i + 2 * i + 1`, a product fact the loop check does not find), and
   asserts are not allowed in loop bodies. The same invariant as `where`s on a recursive helper
   proved at once.
2. In the helper's base case, `i == n` was proved but `result == n * n` stayed UNDECIDED: the
   solver treats `i * i` and `n * n` as unrelated atoms. `assert (i - n) * (i + n) == 0` (a
   product with a factor known to be 0) bridges them.
