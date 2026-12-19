# Worked proofs

Each program is a copy of a reference snippet (`docs/reference/snippets/verification_N.ax`) that
verifies at `e65c34a`. The output is what `scripts/ax verify --no-z3` printed there on 2026-12-19
(the `note` lines are omitted except where they matter; every report also carries the note
"PROVED is over unbounded integers ...").

## 1. A lemma that turns division into linear facts (verification_13)

Five divisions in one obligation are more than the built-in solver lowers at once. A lemma gives
each step as linear bounds, and the caller calls it after each division.

```artex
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

```
ok
  ...
  assert     halve_bounds: `2 * (x / 2) <= x` at 6:5 — PROVED [native, checked]
  assert     shrink: `4 * b <= x` at 14:5 — PROVED [native, checked]
  assert     2/2 assert step(s) proved
  lemma      halve_bounds: `2 * h <= x && x <= 2 * h + 1 && h >= 0` — PROVED [native, checked]
  refine     shrink: `32 * result <= x` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      15 native verdict(s) certificate-checked (15 proved, 0 refuted), 0 rejected
  receipt    15 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

(The elided lines are 11 `callsite … PROVED [native, checked]` lines for the lemma calls.) The
pattern: a lemma whose parameters are the values involved, with `where`s that tie them together
(`h == x / 2`), and a postcondition the caller can use linearly.

## 2. An inductive lemma (verification_14)

The recursive call is the induction hypothesis; `decreases n` is required and checked.

```artex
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
  receipt    8 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

## 3. A `spec fn` and a real induction over it (verification_22)

Inside a lemma, every mention of a function in the lemma's statement is unfolded once, so the
step `sum_to(n) = n + sum_to(n - 1)` is a known fact.

```artex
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
  receipt    4 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

## 4. A `pure fn` proved equal to a closed form, used at run time (verification_23)

Run-time code may call a `pure fn` (not a `spec fn`). The run-time call `dbl_rec(n)` is the same
term the lemma speaks about.

```artex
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

```
ok
  ...
  lemma      dbl_closed: `dbl_rec(n) == 2 * n` — PROVED [native, checked]
  refine     odd_of: `result == 2 * n + 1` — PROVED [native, checked]
  lemma      1/1 lemma(s) proved (1 native, 0 by z3 only)
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      7 native verdict(s) certificate-checked (7 proved, 0 refuted), 0 rejected
  receipt    7 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

`ax run` prints `41`.

## 5. `unfold` when one level is not enough (verification_24)

At `n == 2` the proof needs the values of `fib(n - 1)` and `fib(n - 2)`, which the automatic
unfolding of `fib(n)` produces but does not unfold again.

```artex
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

fn main() -> i64 {
    0
}
```

(Shortened from the snippet, which also proves `fib_ge`.) The full snippet's report ends:

```
  lemma      fib_ge: `fib(n) >= n - 1` — PROVED [native, checked]
  lemma      fib_nonneg: `fib(n) >= 0` — PROVED [native, checked]
  lemma      fib_pos: `fib(n) >= 1` — PROVED [native, checked]
  lemma      3/3 lemma(s) proved (3 native, 0 by z3 only)
  refine     0 fn refinement(s) proved (0 native, 0 by z3 only)
  certs      15 native verdict(s) certificate-checked (15 proved, 0 refuted), 0 rejected
  receipt    15 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

Write `unfold fib(n - 1)` (the term as it already appears), not `unfold fib(1)`.

## 6. What `modulo` looks like (verification_27)

```artex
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

```
ok, with 1 UNDECIDED obligation(s) — not proved (`ax verify --strict` fails on these)
  failures   no un-declared Failure surface
  refine     last_index: `result >= 0` — PROVED [native, checked] modulo the lemma `nonempty` (UNDECIDED), which is not proved
  lemma      nonempty: `len(xs) >= 1` — UNDECIDED (a counterexample needs a value of `len(xs)` the prover cannot rule out (no in-fragment `where` bounds it, or the collection may have grown since) — add one to decide)
  ...
  receipt    1 proved (checked), 3 assumed, 1 not proved — assumed: the unbounded-integer model; the lemma `nonempty` (UNDECIDED); the builtin model of `len`
```

`last_index`'s postcondition is **not proved**. The honest fix is a precondition on
`last_index`, not the lemma:

```artex
fn last_index(xs: List[i64] where len(xs) >= 1) -> i64 where result >= 0 {
    len(xs) - 1
}
```

```
ok
  failures   no un-declared Failure surface
  callsite   last_index: `len(xs) >= 1` for param `xs` at 6:11 — PROVED [native, checked]
  callsite   1/1 call-site `where` obligation(s) discharged (1 native, 0 by z3 only)
  refine     last_index: `result >= 0` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (2 proved, 0 refuted), 0 rejected
  receipt    2 proved (checked), 2 assumed, 0 not proved — assumed: the unbounded-integer model; the builtin model of `len`
```

(The call `last_index([4, 5])` is proved because a literal list's length is known.)

## 7. Helping the solver with a product (not in the reference)

`x * x + y * y >= 2 * x * y` is UNDECIDED for the built-in solver alone (the reference's
verification_12 shows `PROVED by z3 only`). Asserting the square it needs makes it native:

```artex
fn amgm(x: i64, y: i64) -> i64 where result >= 2 * x * y {
    assert (x - y) * (x - y) >= 0
    x * x + y * y
}

fn main() -> i64 {
    print(amgm(3, 4))
    0
}
```

`scripts/ax verify --no-z3`:

```
ok
  failures   no un-declared Failure surface
  assert     amgm: `(x - y) * (x - y) >= 0` at 2:5 — PROVED [native, checked]
  assert     1/1 assert step(s) proved
  refine     amgm: `result >= 2 * x * y` — PROVED [native, checked]
  refine     1 fn refinement(s) proved (1 native, 0 by z3 only)
  certs      2 native verdict(s) certificate-checked (2 proved, 0 refuted), 0 rejected
  receipt    2 proved (checked), 1 assumed, 0 not proved — assumed: the unbounded-integer model
```

The method in general: when a non-linear goal is UNDECIDED, assert the product fact a human proof
would use (a square is non-negative, a product of non-negatives is non-negative); each assert gets
its own verdict and becomes a fact for the goal.
