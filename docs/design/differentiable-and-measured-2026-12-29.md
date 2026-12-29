# Differentiable, and measured defects that compose

Audit and design, 2026-12-29, issue artex-n6jc. No compiler or library change was made.
Each claim is marked **[run]** (run for this audit at commit 2524184), **[cited]** (a paper, mostly
read as abstract or excerpt) or **[inferred]** (our reasoning, not tested).

## Summary

**Verdict.** The central idea holds for numeric code, and it is smaller than expected. It is not a new
idea: error tools have weighted rounding errors by derivatives for years. What Artex can add is to have
it in the language, across function boundaries, with proof and measurement kept apart. It does not
extend to "the whole language". For strings, effects and discrete choices a number is often meaningless.

**The mechanism.** Write a numeric function once, against an interface `Num`. Run it at different number
types: `f64` for the value, `Du` for the derivative, `Bd` for a bound, `Sh` for a measurement. The types
nest: `Du[Bd]` bounds the derivative over a whole input box. That gives each part two numbers: `L`, how
much it amplifies an incoming defect, and `d`, the defect it adds itself. Parts compose by one rule:

    total after the part = L * total before + d

**What works today [run].**
- Derivatives: 14 of 14 ordinary shapes (loops, early return, match, lists, structs, closures, a handler,
  recursion) gave the right derivative, natively, if written against `Num`. This needs no compiler
  change; it uses operator instances, which are newer than the derivative ADRs.
- Code written on plain `f64`, and `f32` arrays, cannot be differentiated. It fails with a message.
- At a jump or a kink the derivative is a plausible number with no warning.
- The `defect` clause measures nothing. It adds up integers that people declare, and it accepts bodies
  that exceed their bound in five common ways (artex-08uz).
- One thing is really bounded: the rounding defect of a `+`/`-` law of an instance (ADR-0131).

**The probe [run].** A three-part program, 300,000 random inputs checked with 60-digit arithmetic:

| defect | truth (largest seen) | composed bound, 1 box | 16 boxes | 4096 boxes |
|---|---|---|---|---|
| rounding only | 4.25e-17 | 5.03e-16 (11.8x) | 1.45e-16 (3.4x) | 1.21e-16 (2.8x) |
| against `sin`, with a series cut off | 8.65e-6 | 4.25e-5 (4.9x) | 1.12e-5 (1.29x) | 8.84e-6 (1.02x) |

The composed bound was about half of the bound from tracking errors operation by operation. In loops the
picture turns: a chaotic loop's bound was infinite after 40 steps, and a harmless oscillator's bound was
1.9e29 after 10,000 steps, where the real defect was 5e-15.

**Main obstacle.** Generic `f64` code is about 18 times slower than plain `f64` code today (artex-vogk,
see section 5). Until that is fixed, "it costs nothing" is false for code written this way.

## Decisions for the owner

1. **What does `defect` mean while it is unsound?** Recommendation: refuse what it cannot count (an
   undeclared callee, a loop, a lambda), as ADR-0157 did for usage grades. Alternative: remove the clause
   until stage 3. Price: some programs that check today will not; loops need an explicit count.
2. **Which route to derivatives is the main one?** Recommendation: the `Num` interface. Keep handlers for
   the tape and for tensors. Alternative: a compiler pass that differentiates plain `f64` code (as Enzyme
   and Zygote do). Price: users write `[T: Num]` and `T.of(3.0)`; the pass would avoid that, but is a
   large new trusted part of the compiler.
3. **Are proof and measurement separate kinds?** Recommendation: yes, four kinds that never convert
   upwards: proved, checked, measured, declared. Alternative: one number with a note. Price: a result
   built from a measured part is only "measured", even when all other parts are proved.
4. **What about programs that are not numeric?** Recommendation: a distance only where a type declares
   one, and "unknown" otherwise. Alternative: a default distance for each type. Price: no headline that
   every program has a defect.
5. **Which claims go?** Recommendation: stop saying that the numeric defect is also the "self-modelling"
   epsilon of artex-kig, and that every program is differentiable. Alternative: keep them as research
   notes outside VISION. Price: a less grand story.

## 1. State of things

### Defect

| Claim | What happens [run] | Verdict |
|---|---|---|
| `defect k` counts lossy steps (ADR-0074) | `step(step(x))` against `defect <= 1` is refused | true for straight code and branches |
| A bounded body stays in its bound | five shapes below are accepted | **false, silently** |
| The unit is a real distance | fractions are accepted and lose their value: 1.9 passes `<= 1` | false (artex-l3hb) |
| Exact is 0, float is above 0 (ADR-0044) | `x / 3.0 + 0.1` passes `defect <= 0` | not implemented |
| `where defect(result) <= k` (ADR-0047) | `AX0004: unbound fn defect` | gone; the ADR describes deleted code |
| A law can hold up to a proven defect (ADR-0131) | `assoc` for `f32` `+`: proved, 41943041/68719476736 within 1024 | true, for `+` and `-` only |
| The same for `*` | "undecided (outside the ± fragment)" | an honest limit |
| Composition is proved sound (`unified_laws.ax`, `defect_accumulator.lean`) | both check | they prove facts about adding numbers, not about programs |

Shapes that pass although the body does more than declared, with `step` declared `defect 1`:

| Shape | Declared | Real |
|---|---|---|
| calls a helper that has no clause and calls `step` three times | `<= 0` | 3 |
| `for i in 0..n { x := step(x) }`, n = 1000 | `<= 1` | 1000 |
| a lambda, or `step` passed by name | `<= 0` | 4, 2 |
| a handler clause calls `step` twice | `<= 0` | 2 |
| `fn liar(..) defect 0 { step(step(step(x))) }` | 0 | 3 |

**Is the rule itself sound?** Now: add in sequence, take the larger of two branches. As a count of steps
that is right. As a distance it is wrong. Adding assumes that nothing amplifies: `1000 * step(x)` and
`y + y + y` with `y = step(x)` both pass `defect <= 1`, while the result is off by 1000 and by 3. The
larger branch assumes that both runs take the same branch.

So: nothing is measured, and no real distance is computed outside ADR-0131. VISION already says that
nothing computes this number. The language reference does not mention the holes.

### Derivatives

| Claim | What happens [run] | Limits |
|---|---|---|
| Forward, reverse, jets, tape, tensors work | the examples run; `ad_tests` 70 of 70, `ad3dyn_tests` 8 of 8 | the function must be written in named operations: `c.d_mul(x, x)` |
| `grad(f, x)` takes a function | works for `poly` | `f` must take a capability and use its operations |
| Higher order by nesting handlers | right answers | runs on the interpreter |
| Coverage of mathematics | `std::ad` scalars have add, sub, mul, scale | no division, `sqrt`, `exp` or `sin` |

**A better route exists already.** Operators on a struct use an instance of a structure (types.md). So:

```artex
fn f[T: Num](x: T) -> T { x * x + T.of(3.0) * x }
f(2.0)                 // 10.0
f(Du(2.0, 1.0))        // Du(10.0, 7.0): value and derivative
```

Eighteen shapes, each compared with a finite difference. All ran natively, and all but the one that
imports `std::list` ran on the interpreter with the same digits:

| Shape | Result |
|---|---|
| counted loop; Newton `while`; early return in a loop; recursion; `sqrt` and `exp` | right |
| `match` on an enum; recursive tree; list mean; struct state over 20 steps; dict values | right (enums need positional fields, artex-um8x) |
| closure with a captured value; `map` and `fold` from `std::list` | right (lambda parameters need a type) |
| handler that supplies parameters | right |
| `floor(x) * x` away from a jump | right |
| `abs` at 0 | says 1; there is no derivative |
| `if x == 0 { 0 } else { x }` at 0 | **says 0; the derivative is 1** |
| a step function at its step | **says 1; the function jumps there** |
| a loop whose number of turns depends on x, at a change | **says 24; the function jumps there** |

The last three are silent wrong answers of the kind that all such systems have [cited: 6, 7].

Not possible, all with an error message: a function on plain `f64`; `f32` arrays with dual numbers; the
built-in `sqrt(x)` and `x < y` on dual numbers; `3.0 * x` without `T.of`. No function in `std` is written
against such an interface. So the part of *existing* code that can be differentiated is close to nothing,
and the part of the *language* that can be used in new code is large.

## 2. Prior art

### Derivatives

| Work | What it gives | Cost to users |
|---|---|---|
| Zygote [1], Enzyme [2], Tapenade | derivatives of existing code by transforming SSA, LLVM IR or source | a large trusted transformation; gaps for some code |
| JAX and Dex [3, 4] | linearise once, then transpose; formalised for a core language | traced or purely functional style |
| Swift | derivatives in the type checker and compiler | the ML project ended in 2021; the feature is still experimental and outside the standard language [5] |
| Elliott [8], CHAD [9] | correctness by construction from a categorical specification | total, pure languages at first |
| Handlers and continuations [10, 11] | reverse mode without a tape; one library is machine-checked | operations must be effects |

Swift is a warning. It did not fail technically. It was tied to one customer, and the general language
never took the feature in [inferred from 5].

**Jumps and choices.** For programs with branches, derivatives are right except on a set of measure zero
[6, 7]. This is a theorem about random inputs, and Newton steps, zero tests and clamps do hit such points.
Other answers: Clarke derivatives, which return a set (λS [12]); smoothing the program [13]; and
differentiating an integral over the jump (Teg [14]). For random choices there are score-function
estimators [15], ADEV with a correctness proof [16] and stochastic triples [17]. They give the derivative
of an *average*. That is a different question, and the program must ask it explicitly.

### Defects

| Work | What it proves | Cost, limits |
|---|---|---|
| Fuzz [18, 19] | a well-typed function amplifies distance by at most its grade | linear types; a distance for each type |
| NumFuzz [20] | sensitivity types plus a rounding grade bound the relative error, soundly | first version: positive numbers only, no subtraction, no loops |
| Bean [21] | the same for backward error | each variable is used once |
| Quantitative algebra [22] | equations "up to ε" with sound rules | operations must not amplify |
| Differential logical relations [23] | a distance between functions that depends on the input | theory; the distance is not a number |
| Rosa [24], Daisy [25] | bounds on rounding; Rosa separates new error from passed-on error, which is our rule | input ranges; loops need a proof of their own |
| FPTaylor [26], Gappa | tight bounds, with proof files | small expressions; slow optimisation |
| Herbie | finds more accurate expressions | tested by sampling, not proved |
| ADAPT, CHEF-FP [27] | derivative-weighted *estimates* of rounding error | estimates, not bounds |
| Rely, Chisel [28] | probability and size of errors on unreliable hardware | specifications for each kernel |
| Icing, RealCake [29] | verified compilation of float rewrites, judged against real numbers | an external error analyser with proofs |
| Conformal prediction [30] | a promised hit rate without a model of the data | exchangeable data; true on average, not for each input |
| Approximate bisimulation [31] | a distance between two running systems | someone must find a bisimulation function |

**What is new for Artex.** Not the rule; Rosa has it and ADAPT and CHEF-FP use its estimate. What we did
not find in this reading is one ordinary language in which value, derivative, bound and measurement are
the *same source function*, with contracts between functions. That is a statement about our search.

## 3. The design question

### Three options

**(a) Grades.** The user writes the sensitivity and the defect in the signature; the checker verifies them:

```artex
fn smooth(x: sens 0.5 f64) -> f64 defect 1e-16 { .. }          // not real syntax
```

Good at boundaries. Bad inside: sensitivity depends on the input range, so one number for `x * x` is
either infinite or a lie. NumFuzz avoids this with relative error, and pays with subtraction.

**(b) Several meanings of one program.** The user writes `[T: Num]` and picks a type:

```artex
whole(1.25)                                  // value
whole(Du(1.25, 1.0))                         // with the derivative
whole(Bd(0.25, 1.5, 0.0)).e                  // rounding bound for every x in [0.25, 1.5]
whole(Du(Bd(0.25, 1.5, 0.0), Bd(1.0, 1.0, 0.0))).t     // range of the derivative there
```

Instances fit better than handlers. They work through all data structures above, need no special call
style, and stay native when nested. Two orders of derivative have two different types, `Du[Du[f64]]`, so
nesting them by type keeps them apart. Bad: users must write against the interface.

**(c) Shadow execution.** The program runs with a second, more precise number beside each value:

```artex
off(whole(Sh(1.25, 1.25, 0.0)))              // 6.7e-18 measured, at this input
```

Easy, and exact enough on short runs. It says nothing about other inputs.

**Recommendation: (b) as the engine, (a) as the contract between functions, (c) as the test.** The local
and the global view are then one interpretation: `Bd` at a point or on a box.

### The rule

A part has a contract: an input box, `L` for each input, its own defect `d`, an output box, and the kind of
evidence. Parts are the maps `e -> L*e + d`. Composing them is associative with unit (1, 0), so grouping
does not matter. Today's grade is the case where every `L` is 1. With several inputs, add `L_i * e_i`.

The rule is valid if the next part's box contains both the exact and the computed value, and if `L` holds
on that whole box. The probe checks this by widening each box by the defect so far.

### Where it meets, tested

For 2001 inputs each part was measured alone, then weighted by the derivative of what follows. The sum
agreed with the measured total defect to 1.1e-32, with defects near 1e-17 **[run]**. So the derivative
explains a small defect almost exactly, and says which part causes it. This is an explanation at one
input, not a bound.

### Where it fails [run]

| Case | Bound | Measured |
|---|---|---|
| contraction `x/2 + 1/3`, 500 steps | 3.7e-16, stays there | 1.5e-16 |
| Newton for sqrt(2), 200 steps, operation by operation | 7.8e-14, grows with each step | 1.3e-16 |
| the same, composed step by step with `L` | **3.9e-16, stays there** | 1.3e-16 |
| sum of 4096 numbers, in order / as a tree | 2.3e-10 / 1.0e-10 | 1.9e-12 / 1.1e-13 |
| oscillator, 10,000 steps | 1.9e29 | 4.8e-15 |
| logistic map, 20 / 40 steps | 9.5e-5 / infinite | 1.7e-11 / 3.3e-5 |
| three-input quotient (Doppler formula) on its full box | 6.1e-13 | 5.9e-14 |
| a polynomial plus `sqrt(u*u + 1.5)` on a box with u from -100 to 100 | infinite | 9.1e-6 |

- **Feedback.** If a step contracts, the bound is `d / (1 - L)`, for any number of steps. If `L` is above
  1, it grows like `L^n`. For the logistic map that is true behaviour. For the oscillator it is an
  artefact: intervals lose the link between its two variables. It needs a better distance for the pair.
- **Lost links between variables.** In the `sqrt` row, interval arithmetic does not know that `u*u` is
  never negative. "Infinite" here means "this method does not know". It must be reported that way.
- **Jumps.** `if x + 0.2 <= 0.3 { 0 } else { 1 }` at 0.1 computes 1, while decimal arithmetic gives 0.
  `Bd` reported defect **0**. That is unsound. A comparison must answer "unknown" when the two ranges
  overlap; a repaired `le` did. So a bound type may not offer a plain `val()` for use in branches.
- **The measurement can fail too.** The logistic map after 100 steps: the shadow said -0.3198, 400-digit
  arithmetic says -0.3180. After 520 steps the shadow is noise. A shadow needs its own warning.
- **A measured maximum is not a bound.** 2001 points gave 3.6e-17; 300,000 points gave 4.2e-17.

### Programs that are not numeric

| Kind | Sensible distance | Composes? |
|---|---|---|
| integers | absolute difference, when they are quantities | yes; identifiers and hashes have none |
| lists | largest or summed element distance at equal length; otherwise edit distance | `map` and `fold` yes |
| sorting numbers | largest element distance | yes, `L` = 1; seen in one probe |
| `argmax`, search, comparison | 0 or 1 only | no: a change of 0.0002 flipped the answer in the probe |
| strings | edit distance | copying and joining yes; parsing no: one character can change everything |
| trees | tree edit distance | costly and seldom what is wanted |
| effects | distance between traces of operations | only if one is declared for each operation; "payment sent or not" has no useful number |
| random programs | total variation or Wasserstein distance of the results | yes, with rules of their own |
| nondeterminism | Hausdorff distance between sets of results | in theory [22] |

These rows are **[inferred]** except the two that name a probe. The rule for the language: no declared
distance, no number. "Equal or not" is always available and is what tests and proofs use now. Three answers
are honest besides a number: *infinite* (it really can be that large), *unknown* (the method gave up) and
*no distance* (the question has no meaning). They must not look the same.

Probabilities compose differently: failure chances of the parts add up (or, if independent, success rates
multiply), next to the sizes. A conformal guarantee does not survive being composed: the next part sees
other data [inferred].

## 4. Reach into the rest

| Use | Judgement |
|---|---|
| Tests with a tolerance | **Real win, first.** Derive the tolerance from `Bd` in place of a guessed 1e-9 |
| Which part causes the error | **Real win.** The derivative-weighted sum shows it |
| Choosing precision | **Real, later.** The same weights rank the operations [27]; scalar `f32` arithmetic does not exist in Artex yet |
| Compiler steps that change floats | **Real, but little to check now.** A search found no fast-math, contraction or reordering flag in the emitter. Needed before one is added, and for sums done by an outside BLAS |
| Approximate or remembered results | **Real for pure numeric functions:** a hit at distance r adds `L * r` |
| Learned parts | **Half.** Interval bounds of deep networks are mostly far too loose [inferred]; a measured error is evidence only |
| Probabilistic programs | **Library.** Estimators as handlers; a different meaning of "derivative" |
| A model against its implementation | **Mostly a slogan for discrete systems.** Exact refinement is the right tool there; approximate bisimulation suits controllers |
| The compiler's own epsilon (artex-kig) | **Slogan.** Our compiler check is byte equality. No distance between programs is defined |

**Proof and measurement.** A contract carries its kind:

| Kind | Meaning |
|---|---|
| proved | the kernel checked a certificate |
| checked | computed by trusted bound code, such as `Bd` or ADR-0131 |
| measured | seen on stated inputs, with their number and seed |
| declared | someone wrote it |

A composition has the weakest kind of its parts. Nothing is ever promoted.

**What the proof kernel must offer** (artex-a85m, artex-9m8j):
1. Exact rational or dyadic arithmetic with `<=`, on numbers of any size. Today's `i64` rationals overflow.
2. A meaning of a `Num` program over exact numbers, and one over `f64`.
3. One axiom or lemma per float operation: `|fl(x) - x| <= u*|x| + tiny`, outside overflow.
4. `check(term, box, certificate)`, giving the theorem: for all inputs in the box, exact and computed
   result differ by at most `d`. The certificate has the box and the defect at each node.
5. The composition theorem for the rule above, proved once.

For `L`, prefer *slopes* to derivatives: `f(x) - f(y) = s * (x - y)` with an interval for `s`. For
`+ - * /`, `sqrt` and `abs` this needs only algebra, no limits and no mean value theorem, and it holds
across the kink of `abs` [inferred, not probed].

## 5. Cost

- **Not used:** nothing. A program with the unused `Num` code in it had the same `ax emit` output and
  executable size as one without **[run]**.
- **Checker:** nothing for option (b). Contracts at boundaries need one rational comparison per call.
- **Users:** `[T: Num]`, `T.of(3.0)` for literals, a type on lambda parameters, a method in place of `<`.
  A type known only from the result (`let b: Bd = f(10)`) is refused, so a value must be passed in.
  A literal that takes the type of its context would remove most of this.
- **Run time:** 500,000 steps of a small loop, own backend:

| Number type | Time | Peak memory | With `AX_GC=1` |
|---|---|---|---|
| plain `f64` code | below 0.01 s | 1 MB | the same |
| generic code at `f64` | 0.08 s | 78 MB | 0.11 s, 6 MB |
| `Du` | 0.35 s | 390 MB | 0.34 s, 6 MB |
| `Sh` | 1.5 s | 2.2 GB | 2.2 s, 6 MB |
| `Bd` (it reached infinity in this loop) | 8.6 s | 3.0 GB | 11 s, 3 MB |

At 5,000,000 steps plain code took 0.05 s and generic `f64` code 0.90 s, and the `Bd` and `Sh` programs
stopped without a result under an 8 GB limit. types.md says a known type costs nothing at run time. For
`f64` that is not so (artex-vogk). LLVM shows a similar gap.
- **Code size:** 95.8 KB plain, 97.1 KB generic, 100.3 KB `Du`, 106.2 KB `Bd`.

## 6. Plan

Each stage is useful alone. Each names the result that should stop it.

0. **Repair.** Make `defect` refuse what it cannot count (artex-08uz, artex-l3hb). Correct ADR-0047 and
   grades.md. Fix enums with named fields (artex-um8x).
1. **The experiment that could refute the idea.** Most of it is done here, on small programs. What remains:
   twenty published numeric kernels and five real programs from this repository, including one training
   step. Compose the bounds at function boundaries and compare them with exact results. **Drop bounds and
   keep only measurement if** any bound is violated, or if more than half of the programs without a
   chaotic loop are over 100 times too loose at 16 boxes. The oscillator says that loops are the risk.
2. **`std::num`.** `Num`, `Du`, `Sh`, with division, roots, `exp`, `sin`, comparisons. Dual comparisons
   report a tie. Needs generic `f64` at plain speed. **Stop if** that cannot be reached: nobody will write
   numeric code that is 18 times slower.
3. **`Bd` and contracts.** Comparisons with an "unknown" answer; the composition rule; the four kinds in
   the report of `ax verify`; a tolerance for tests. Then replace the integer in `defect` by a real number.
   **Stop if** ordinary functions need more than one annotation each.
4. **Reverse mode over `Num`**, with the existing tape, and `f32` arrays. One gradient for many inputs,
   and an error share for each operation.
5. **Certificates** for `Bd` in the proof kernel, once it exists. Only now does the word "proved" appear.
6. **A compiler pass for plain `f64` code**: only if stage 2 shows that people do not write `[T: Num]`.

**How far can it go?** All first-order and higher-order *numeric* code, with a warning at jumps. As a
library: tensors, the tape, estimators for random programs, distances for lists and strings. To drop: the
derivative of a string or an effect; a defect for every program; loop counts that pretend to be distances;
artex-4ea (differentiating the interpreter) as a route to coverage, since generic code already gives it.

## 7. The probes

All in ordinary Artex, no compiler change, under an 8 GB limit.

- **Pipeline.** `p1`: four terms of the sine series. `p2`: `sqrt(2 + y^3)`. `p3`: `(z-1)/(z^2+3)`. Inputs
  0.25 to 1.5. The model defect of `p1` is the first omitted term, `x^9/9!`, a textbook bound, so *declared*.
- **Truth.** python3 with 60 digits, 300,000 random inputs. Nine printed values agreed bit for bit with
  Python's floats. The nine measured defects agreed with the true ones to 6e-16 relative.
- **Composed against operation by operation** (rounding only): 5.0e-16 against 1.07e-15 on one box,
  1.21e-16 against 2.27e-16 on 4096. The derivative sees that `z` occurs twice in `p3`.
- **Search for a violation.** Two three-input functions, 100,000 points each, compared with the bound at
  the point and on the box: none. For the Doppler formula the worst defect with exact rationals was
  5.9e-14 on 100,000 other points, below the bound of 6.1e-13.
- **What is trusted in `Bd`:** rounding to nearest, `sqrt` correctly rounded, and our outward step of one
  unit. `exp` and `sin` are not covered: their library functions promise no error bound.

The core of the bound type, for the next person:

```artex
struct Bd { lo: f64, hi: f64, e: f64 }      // the range holds the exact and the computed value
// a * b:  e = |a| * b.e + |b| * a.e + u * |a * b|          each step rounded outward
// a / b:  e = a.e / |b| + |a| * b.e / |b|^2 + u * |a / b|  "unknown" if b can be 0
```

**Not done.** Reverse mode over `Num`; `Bd` on arrays; slopes; published benchmark sets; the refutation run
on real programs; checking papers beyond the parts named above.

## Sources

Read as abstract: 1-4, 6-12, 15-17, 19, 21, 23, 24, 27 (CHEF-FP), 30. NumFuzz [20]: most of the text of version 1. The
rest: search excerpts. Tapenade, Gappa, Herbie and Rely are described from general knowledge.

1. Innes, Zygote: https://arxiv.org/abs/1810.07951
2. Moses, Churavy, Enzyme: https://arxiv.org/abs/2010.01709
3. Radul et al., You Only Linearize Once: https://arxiv.org/abs/2204.10923
4. Paszke et al., Dex: https://arxiv.org/abs/2104.05372
5. Swift: https://github.com/tensorflow/swift and
   https://github.com/swiftlang/swift/blob/main/docs/DifferentiableProgramming.md
6. Lee et al., non-differentiable functions: https://arxiv.org/abs/2006.06903
7. Mazza, Pagani, AD in PCF: https://arxiv.org/abs/2011.03335; Bolte, Pauwels: https://arxiv.org/abs/2006.02080
8. Elliott: https://arxiv.org/abs/1804.00746
9. Vákár et al., CHAD: https://arxiv.org/abs/2103.15776
10. Wang et al., shift/reset: https://arxiv.org/abs/1803.10228
11. de Vilhena, Pottier: https://arxiv.org/abs/2112.07292
12. Sherman et al., λS: https://arxiv.org/abs/2007.08017
13. Chaudhuri, Solar-Lezama: https://people.csail.mit.edu/asolar/papers/pldi276-chaudhuri.pdf
14. Bangaru et al., Teg: https://dl.acm.org/doi/abs/10.1145/3450626.3459775
15. Schulman et al.: https://arxiv.org/abs/1506.05254
16. Lew et al., ADEV: https://arxiv.org/abs/2212.06386
17. Arya et al.: https://arxiv.org/abs/2210.08572
18. Reed, Pierce, Fuzz (ICFP 2010), as described in 19
19. Azevedo de Amorim et al.: https://arxiv.org/abs/1702.00374
20. Kellison, Hsu, NumFuzz: https://arxiv.org/abs/2405.04612
21. Kellison et al., Bean: https://arxiv.org/abs/2501.14550
22. Mardare, Panangaden, Plotkin: https://www.cs.mcgill.ca/~prakash/Pubs/lics2016.pdf
23. Dal Lago et al.: https://arxiv.org/abs/1904.12137
24. Darulova, Kuncak, Rosa: https://arxiv.org/abs/1410.0198
25. Daisy: https://link.springer.com/chapter/10.1007/978-3-319-89960-2_15
26. FPTaylor: https://soarlab.org/papers/2018_toplas_sbbjrg.pdf
27. CHEF-FP: https://arxiv.org/abs/2304.06441; ADAPT: https://www.osti.gov/servlets/purl/1488804
28. Chisel: https://people.csail.mit.edu/misailo/papers/oopsla14.pdf
29. RealCake: https://cakeml.org/ecoop22.pdf
30. Angelopoulos, Bates: https://arxiv.org/abs/2107.07511
31. Girard, Pappas: https://georgejpappas.org/papers/J58.pdf
