# Optimizing compilers, 2022 to 2026: what is worth building here

Date: 2026-12-25. Scope: optimization research and practice, read for one compiler: self-hosted,
textual LLVM IR out, `clang -O2` behind it, integers that trap outside [-2^62, 2^62-1], untrusted
search with a small trusted checker.

How to read the evidence. **[P]** means the relevant parts of the paper, post or source file were read
for this report. **[A]** means only an abstract or search excerpt was seen. Statements marked
**unverified** are from memory or are estimates. Nothing was built or run for this report: every
expected win is an estimate, and the measured numbers for this compiler come from its own ADRs and
`bench/results/2026-12-13-ed9cd34-adr0169.md`.

## 1. Conclusions

1. **The overflow trap is the opportunity.** LLVM already does most textbook scalar optimization. It
   cannot do it across trapping arithmetic, because the trap is an observable exit. The profitable
   passes supply the fact LLVM lacks (nothing here can overflow) and leave the rest to LLVM.
2. **Purity plus replay is a general licence.** If a region is pure, a fast version may give up at any
   point, and the original can be run from the start to die the original death. This handles rewrites
   that change the order of evaluation, which box guards alone do not.
3. **E-graphs are not the next step.** The best production evidence says that keeping several
   representations buys about 0.1% in a general compiler.
4. **The recurrence solver has a second customer.** The same certified closed forms can serve as loop
   facts in `ax verify`, where loops without a written invariant currently leave their results unknown.

## 2. The constraints that decide what pays

- A plain `+` becomes `llvm.sadd.with.overflow` and a branch to a death with a message and position
  (`llvm.ax`, ADR-0154). Two programs that both die, but with different messages, are different.
- Native code is already near C on several scalar benchmarks: floatloop 1.0x, enum_interp 1.2x,
  list_sum 1.4x, intloop 1.8x, fib 2.0x. The outliers are closures (20x), ledger (5.5x) and
  effect_resume (4.9x). The closures run also peaks at 1,165 MB uncollected.
- `pure fn` exists and is checked (`verify.ax`, ADR-0161), including fresh accumulators inside loops.
- `cert.ax` checks linear-arithmetic certificates (Farkas combinations, cuts, case splits). Its numbers
  are limited to 2^60, which matters in proposal 6.
- `algebra.ax` has polynomial arithmetic, a solver, an induction checker and overflow boxes.
- Every pass output must be the same on the interpreter and native tiers.

**A limit on closed forms.** Because integers trap near 2^62, a loop whose state grows by a factor r
each step survives only about 62/log2(r) steps. Doubling dies after 62 iterations and Fibonacci at
about n = 90. So general C-finite and P-finite solving has almost no run-time value here, except
when the loop reduces modulo m. Polynomial growth, already handled, is the case that runs long.

## 3. Survey

### 3.1 Equality saturation and e-graphs

**What it gives.** All rewrites are kept at once and the cheapest result is extracted, which avoids
phase ordering. [egg](https://arxiv.org/abs/2004.03082) [P, in part] made it practical with deferred
rebuilding and e-class analyses. [egglog](https://arxiv.org/abs/2304.04332) [P, in part] joins it with
Datalog; its authors report a points-to analysis 4.96x faster than Souffle, and note that Herbie's
e-graph used unsound rewrites that had to be validated afterwards.

**Production evidence.** Chris Fallin's [2026 retrospective on Cranelift](https://cfallin.org/blog/2026/04/09/aegraph/) [P]:

- The acyclic e-graph pipeline generates code about 2% faster than a classical pipeline using the same
  rules, for about 7-8% more compile time.
- Keeping several values per class, against picking the best eagerly, gives about 0.1% at run time.
  The average class holds 1.13 nodes.
- Not returning to fill in later equalities mattered 2 times in about 4 million nodes.
- What worked was the shape: pure nodes float, side effects stay in a control-flow skeleton, and code
  is placed at the end.
- His explanation includes that the rules deliberately leave out associativity and commutativity.

**Extraction.** Optimal extraction is hard with sharing. It is tractable for
[low treewidth](https://arxiv.org/abs/2408.17042) [P, in part].
[eggcc](https://ztatlock.net/pubs/2026-oopsla-eggcc/2026-oopsla-eggcc.pdf) (OOPSLA 2026) [P] solves
extraction with effects by dynamic programming, yet the prototype averages 7.9 s outside extraction and
1.5 s inside it, where LLVM -O3 averages 0.83 s on the same programs.

**Certificates.** An e-graph can export a proof: the chain of rule uses joining two terms.
[Small Proofs from Congruence Closure](https://arxiv.org/abs/2209.03398) [P, in part] reports proofs
72.8% the size of Z3's on average. This fits the house rule.

**Mapping.** Reassociation is where e-graphs would shine, and trapping `+` is not associative:
`(a + b) + c` can die where `a + (b + c)` does not. Rules would hold only under a range fact. Inside such
a box, polynomial normal form already decides equality without search. Do not build one now. Reconsider
for a tensor or linear-algebra IR, where alternatives are large and cost differences are real.

### 3.2 Superoptimization

- [Souper](https://arxiv.org/abs/1711.04422) [P, in part] found about 7,900 distinct optimizations while
  building LLVM. The resulting Clang was 4.4% smaller but about 2% slower, and first builds were often
  5x to 25x slower.
- [STOKE](https://arxiv.org/abs/1211.0557) [A] searches x86 code stochastically and matches or beats
  `gcc -O3` on small loop-free kernels.
- [Minotaur](https://arxiv.org/abs/2306.00229) [P, in part] targets SIMD: 1.5% mean on SPEC CPU 2017
  (4.5% best) and 7.3% on GMP (13% best). A cold SPEC build took 2,337 minutes against 3; a warm cache
  costs about 3%.
- [LPO](https://arxiv.org/abs/2508.16125) (ASPLOS 2026) [P, in part] has an LLM propose rewrites and
  Alive2 judge them, with failures fed back. It found up to 22 of 25 known missed optimizations (Souper
  15, Minotaur 3), and 62 new ones, 28 confirmed and 13 fixed.

**Mapping.** A 1-2% mean gain does not justify an online search. The LPO pattern does match the house
rule: a model may propose rules offline, and only checked rules enter the compiler. General peepholes
belong upstream in LLVM. Only the tagged-integer idioms would be local.

### 3.3 Translation validation and verified rules

- [Alive2](https://users.cs.utah.edu/~regehr/alive2-pldi21.pdf) [P, in part] checks LLVM functions before
  and after a pass. It found 47 new bugs, but unrolls loops to a bound, so it cannot establish a
  loop-to-closed-form rewrite for all n.
- [Crocus](https://www.cs.cornell.edu/~avh/veri-isle-preprint.pdf) [P, in part] verifies Cranelift
  lowering rules. It reproduced 3 known bugs, one a 9.9/10 CVE, and found 2 new ones.
- Its successor [Arrival](https://cs.wellesley.edu/~avh/scaling-isa-preprint.pdf) (OOPSLA 2025) [P, in part]
  derives most machine specifications from Arm's own, and verifies 97.8% of in-scope rule expansions
  within 11 minutes.
- [Lean bitvector procedures](https://dl.acm.org/doi/10.1145/3763148) [A]: `bv_decide` proved 7,904 of
  7,978 goals from LLVM rewrites at fixed width.
- [Trivet](https://arxiv.org/abs/2609.19583) (2026) [P, in part] pairs an LLM with Lean, and settled 147 of
  148 LLVM transformations, including 27 from a restricted class of loop transformations.

**Mapping.** ADR-0178 has the right distinction between a well-formed core and preserved meaning. The
cheap addition is an oracle in the style of ADR-0162: check the few arithmetic templates in `llvm.ax`
(tagged add, multiply, divide) with Alive2 or Lean, once per template. This is test work, not an
optimization, so it is not ranked. 64-bit multiplication may time out in an SMT solver (unverified).

### 3.4 Recurrences and loop summaries

**What LLVM does.** Scalar evolution models
[polynomial recurrences on the trip count](https://github.com/llvm/llvm-project/blob/release/21.x/llvm/include/llvm/Analysis/ScalarEvolutionExpressions.h) [P],
and can replace unchecked polynomial sums. Its
[tail-recursion pass](https://github.com/llvm/llvm-project/blob/release/21.x/llvm/lib/Transforms/Scalar/TailRecursionElimination.cpp) [P]
introduces an accumulator only for associative, commutative operations. Checked `+` does not qualify,
which is why `algebra.ax` has something to add.

**Analysis.** [Compositional recurrence analysis](https://www.cs.princeton.edu/~zkincaid/pub/fmcad15.pdf) [P, in part]
summarizes loop bodies as formulas, extracts recurrences and solves them.
[Its non-linear successor](https://research.cs.wisc.edu/wpis/papers/popl18.pdf) [P, in part] proved 54 of 77
assertions needing non-linear invariants, against 44, 20 and 11 for three model checkers, in less time.
It handles closed forms with irrational roots symbolically.

**Loop acceleration.** [Frohn and Fuhs](https://arxiv.org/abs/2111.13952) [P, in part] give a calculus for
summarizing loops with conditions that change truth value. They separate exact summaries from
under-approximations, a distinction any extension of `algebra.ax` should keep.

**Polyhedral.** [Polly](https://polly.llvm.org/) [A] reorders affine loop nests. It needs memory
independence and exception-free bodies, and this language has few dense array nests. Its scheduling
theory is still useful: a legal order is an affine function that decreases along every dependence, which
is a Farkas certificate (proposal 4).

### 3.5 Algebraic program analysis

Tarjan's idea is to compute a regular expression of paths, then interpret it in a semiring. Newton's
method generalizes to such equations: over idempotent, commutative semirings, n equations need at most
n rounds ([Esparza, Kiefer and Luttenberger](https://dl.acm.org/doi/10.1145/1857914.1857917) [A]). Tarjan's
paper was not located, so that attribution is unverified. An
[incremental version](https://arxiv.org/abs/2412.10632) [A] reports 160x to 4761x over recomputation
on Java programs.

**Mapping.** The grades here already form a quantale, so the theory fits. The immediate use is
narrower: verifier loop summaries. A general framework should wait for a second analysis that needs it.

### 3.6 Incrementalization

- [Incremental lambda calculus](https://arxiv.org/abs/1312.0658) [A]: a static derivative maps input
  changes to output changes, with an Agda proof. The gains depend on hand-supplied derivatives of
  primitives.
- [DBSP](https://arxiv.org/abs/2203.16684) [P, in part]: over streams in an abelian group, linear operators
  are their own incremental version, and joins need state.
- [rustc's red-green scheme](https://github.com/rust-lang/rustc-dev-guide/blob/main/src/queries/incremental-compilation-in-detail.md) [P, in part]
  reuses a query when its inputs are unchanged, or when re-running it gives the same result.

**Mapping.** Automatic derivatives need a change structure for lists and dicts that the language does not
have, and aliased mutation breaks them. For the compiler's own speed, ADR-0150's unbuilt K(a), a
content-hash check skip, is the right first step and needs no new theory.

### 3.7 Fusion

- [Stream fusion](https://www.cs.tufts.edu/~nr/cs257/archive/duncan-coutts/stream-fusion.pdf) (2007) [P, in part]:
  3% average improvement on Haskell programs, 6 of them above 15%, one above 50%, one 24% slower.
- [Stream fusion, to completeness](https://arxiv.org/abs/1612.06668) [P, in part] and
  [its successor](https://arxiv.org/abs/2211.13461) [P, in part] guarantee fusion by staging and report
  the speed of hand-written loops. The lesson is to generate the fused loop directly, and not hope a
  general optimizer discovers it.

**Mapping.** Fusion fits, with a catch. `map(f)`, then `filter(g)`, runs all of `f` before any `g`; the
fused loop interleaves them. If `f` traps on element 5 and `g` on element 1, the fused loop dies the
wrong death. Haskell escapes by making exceptions
[deliberately imprecise](https://www.microsoft.com/en-us/research/publication/a-semantics-for-imprecise-exceptions/) [A].
That is not allowed here, so proposal 1 replays instead.

### 3.8 Parallelism by homomorphism

If a list function can be computed both left-to-right and right-to-left, it can be computed by divide and
conquer ([Gibbons](https://ora.ox.ac.uk/objects/uuid:9d4f43b2-b06b-4441-acee-86a8972bc1b2) [A]).
[ParSynt](https://www.cs.toronto.edu/~azadeh/resources/papers/pldi17.pdf) [P, in part] synthesizes the join,
adds accumulators where needed, and generates machine-checked proofs. Speedups were linear to about 32
cores, on arrays of about 2 billion elements.

**Mapping.** Checked addition is not associative, so a join is valid only under a bound; proposal 3
supplies it. There is no shared-memory parallel runtime today (ADR-0143 chose processes), so the first
target is SIMD through LLVM. Synthesized joins should wait for threads.

### 3.9 Tupling and automatic dynamic programming

- [Wimmer, Hu and Nipkow](https://home.cit.tum.de/~wimmers/papers/Memoization_DP.pdf) [P, in part] memoize
  recursive functions in Isabelle and prove each result equal to the original.
- [Liu and Stoller](https://link.springer.com/article/10.1023/A:1023068020483) [A] derive dynamic programs by
  incrementalizing recursion.

No mainstream optimizing compiler doing this automatically was found (one search, so weak evidence).
The WINDOW rewrite in `algebra.ax` is the one-dimensional case. Proposal 4 is the next.

### 3.10 Reuse, regions and ownership

- [Perceus](https://xnning.github.io/papers/perceus.pdf) [P, in part]: precise reference counts plus cell
  reuse put a functional red-black tree within 10% of C++ `std::map`. Turning the optimizations off
  more than doubled its time, but heavily shared data gained little.
- [FP2](https://webspace.science.uu.nl/~swier004/publications/2023-icfp.pdf) [P, in part] identifies functions
  that run fully in place. In its figure the ordinary versions are up to about 2.5x slower.
- [Tail recursion modulo context](https://www.antonlorenzen.de/papers/trmc-jfp.pdf) [P, in part] turns
  recursion under an associative or constructor context into a loop. Its `map` beat every alternative
  measured.

**Mapping.** ADR-0153 chose regions over reference counts, and replayed handlers make uniqueness subtle.
binary_trees is already 2.0x C. Reuse needs a static uniqueness fact, which is the ownership work of
ADR-0168. Revisit when owned values follow lets, fields and patterns.

### 3.11 Partial evaluation and staging

- [weval](https://arxiv.org/abs/2411.10559) [P, in part] specializes an existing interpreter to its bytecode:
  2.17x on SpiderMonkey's interpreter and 1.84x on Lua after three hours' work. A full optimizing JIT
  remained well ahead.
- [Copy-and-patch](https://arxiv.org/abs/2011.13127) [P, in part] stitches prebuilt machine-code pieces. It
  compiles about 100x faster than `LLVM -O0`, with code 14% faster than `-O0`'s.

**Mapping.** Specializing the tree-walker would give a small multiple, while the measured gap to native is
in the thousands, and a JIT already exists. Copy-and-patch would fix JIT start-up, now a `clang` process,
but needs a machine-code loader. The piece worth taking is specialization of higher-order library
functions to a known lambda, inside proposal 1.

### 3.12 Removing safety checks

This was not on the original list, but it is the closest match.

- Regehr's [2016 measurement](https://blog.regehr.org/archives/1384) [P]: signed overflow checks cost 11.8%
  on SPEC CINT 2006, about 40% on HMMER, mostly from blocked loop optimization; patches cut the mean
  to 8.7%.
- [CedarDB](https://cedardb.com/blog/vectorized_overflows/) [P], on the same CPU model as this project's
  benchmark machine (Ryzen 9 7950X): a checked scalar sum took 15.92 s, an unchecked vectorized sum
  3.66 s, and a hand-vectorized checked sum 3.92 s. The code uses AVX-512 intrinsics on 32-bit integers.
- [ODeSSy](https://arxiv.org/abs/2611.17737) (2026) [P, in part] proves checks dead with a solver, or
  synthesizes a cheap guard and clones the loop: 1.44x on Swift Base64, 4.01x on a Julia LZ77. Its fast
  mode takes a median 0.36 s per kernel. This is the `algebra.ax` guard-and-slow-copy design, found
  independently.
- LLVM 21 vectorizes some early-exit loops, but its
  [legality check](https://github.com/llvm/llvm-project/blob/release/21.x/llvm/lib/Transforms/Vectorize/LoopVectorizationLegality.cpp) [P]
  rejects them when they contain a reduction, a store, or more than one uncountable exit. A checked sum is
  a reduction with an early exit, so clang 21, used here, should not vectorize it (read from source, not
  tested).

## 4. Proposals, ranked

Effort is relative size: S is a few hundred lines beside existing code, M a new module plus emitter
changes, L more than that.

### 1. FUSE: one loop for a list pipeline, with replay

**Theorem.** (a) Fusion: folding over `filter p (map f xs)` equals one fold whose step applies `f`, tests
`p` and accumulates. (b) Replay: let `slow` be pure, and let `fast` either return `slow`'s value or
report failure. Then "run `fast`; on failure run `slow`" behaves exactly like `slow`, including its death.

**Side conditions.** Every stage must be pure. Each lambda must also be sure to finish, so the first
version accepts only straight-line bodies: otherwise the fused loop could hang in `g` where the original
dies in `f`. Intermediate lists must have one use and not escape. The fast loop may write only to fresh
data.

**Certificate.** For each pipeline: the stage list, the lambda bodies and the fused step. The checker
composes the stages symbolically, compares normal forms, then checks purity, single use and straight-line
bodies. It must also check that every trap in the fast loop goes to the replay exit.

**Files.** New `fuse.ax`, called near `algebra` in `parse.ax`; `llvm.ax`, for a trap target other than
death; the purity walk in `verify.ax`; `lib/std/list.ax`, whose definitions the pass must recognize by
identity, not name. The interpreter can always run the slow path, since the results are equal.

**Effort.** M. Redirecting traps is the new mechanism.

**Expected win.** closures is 10.1 ns per element, 20x C. An estimate is 5x to 15x faster, and constant
memory instead of 1,165 MB. The C reference also materializes its lists.

**Smallest demo.** `bench/closures` unchanged, plus a three-element list where `f` traps late and `g` traps
early, showing the same message and position with the pass on and off.

### 2. SUMMARY: closed forms as loop facts in `ax verify`

**Theorem.** If P(0) is the entry state and P(t+1) = step(P(t)), then after any loop that finishes there is
an N >= 0 with state = P(N). No overflow box is needed: if the loop finished without trapping, its
arithmetic was exact.

**Certificate.** The existing one, checked by `az_check`. The verifier then adds a fresh N, `N >= 0`, one
equation per state (multiplied through by the denominator), and the bound on N from the loop condition.
Resulting proofs go through `cert.ax` as now.

**Files.** `verify.ax` (`sw_join`, which today gives loop results fresh names and only the negated loop
condition and any written invariant), `algebra.ax` (export solve and check), `certio.ax`. The receipt
should name the summary as a source. Loops with `break` or `continue` stay excluded, as now.

**Effort.** S to M.

**Expected win.** Provability, not speed: assertions after counting and summing loops without a written
invariant. The published result for this method is 54 of 77 against 44 for the next tool. `lia.ax`
allows at most 4 product terms, so expect linear and quadratic cases first.

**Smallest demo.** A loop summing `0..n` with the postcondition `2 * result == n * (n - 1)`, for `n >= 0`,
with no invariant written, PROVED natively and accepted by the Lean oracle.

### 3. BOUND: vectorizable integer reductions

**Theorem.** If |s0| <= 2^61 - 1, n * 2^k <= 2^61, and every x_i lies in [-2^k, 2^k), then every prefix sum
stays inside the range. So no check can fire, and the additions may be reordered.

Per-lane overflow flags are not enough: lane sums differ from the original prefix sums, so clean lanes do
not prove that the original order was safe. The bound on elements does.

**Mechanism.** Choose k from n at entry. The loop adds without checks and ORs together `x + 2^k`. After the
loop, one test on the high bits says whether all elements were in range; if not, replay the checked loop.
Both reductions are ones LLVM vectorizes. Fixnum tag bits can be ANDed the same way.

**Certificate.** The step as a polynomial in x and the loop constants, and k. The checker recomputes the
bound with the `az_bound` method. The first version is sums and sums of polynomials of one element.

**Files.** `algebra.ax` (recognizer and bound), `llvm.ax` (unchecked arithmetic allowed only with a
certificate; direct element loads), the replay exit from proposal 1.

**Effort.** M.

**Expected win.** CedarDB's 4x is a ceiling from 32-bit elements and AVX-512. Builds here pass no `-march`,
so the default is SSE2 with two 64-bit lanes: expect perhaps 1.5x to 2.5x in cache, less on lists larger
than cache. More needs run-time CPU dispatch.

**Smallest demo.** `total` from `bench/list_sum` on a 10,000-element list, repeated; then the list
`[max, 1, -1]`, which must still die at the original position.

### 4. TABLE: automatic dynamic programming in several dimensions

**Theorem.** Memoizing a deterministic, pure function preserves its value and its first death: the first
evaluation of each argument happens in the original order, and later ones would only repeat a success.
This holds for a lossy cache too, provided a hit compares the whole key. Overlap is assured when at least
two self-calls subtract constant offsets that commute, so many paths meet at the same point.

**Certificate.** Memoization in the original order needs only purity, plus equality of all varying
arguments; arguments passed unchanged need no key. A later bottom-up version needs an affine order that
drops by at least 1 on each call, which `cert.ax` can check, and proof that points evaluated early cannot
trap.

**Files.** `algebra.ax` (a sibling of WINDOW), `rt.ax` (a scratch table), the purity walk, and
`cert.ax` in the second step.

**Effort.** M for the memo version. The bottom-up version is separate.

**Expected win.** Exponential to roughly the number of distinct points while they fit in the table. A
lossy table gives correctness but no complexity guarantee beyond that. Small calls must skip the table
or they will slow down.

**Smallest demo.** Grid paths, `p(i, j) = p(i-1, j) + p(i, j-1)`, at 30 by 30; then longest common
subsequence over two lists.

### 5. POWER: modular linear loops in logarithmic time

**Theorem.** An affine step modulo m is a matrix over Z/m. Matrix product is associative, so n steps equal
the n-th power, computed by repeated squaring. This is the known
[jump-ahead for linear congruential generators](https://www.pcg-random.org/pdf/hmc-cs-2014-0905.pdf) [P, in part].

**Certificate.** The matrix. The checker expands it and compares it with the loop body as polynomials.
It also checks from the constants that `a * (m-1) + c`, and each product in the squaring, stay in range;
m up to 2^31 works if every product is reduced before adding. A start value outside [0, m) uses the
original loop, since `%` truncates.

**Files.** `algebra.ax`, and a small power routine as an ordinary table function.

**Effort.** S.

**Expected win.** O(n) to O(log n) on a narrow class: generators, Fibonacci modulo m, some rolling hashes
with constant input. Rare in ordinary code. It is ranked for cost and for showing the idea clearly.

**Smallest demo.** `x := (x * 1103515245 + 12345) % 2147483648` for 10^15 steps, returning x.
`bench/intloop` itself will **not** collapse: it also sums `x / 65536`, which is not linear modulo m.

### 6. GUARDS: every missing check carries a proof

**Theorem.** If the path conditions imply lo <= e <= hi inside the integer range, the overflow check on e
is dead.

**Certificate.** Two ordinary `cert.ax` proofs. Because that checker stops at 2^60, use a tighter target
such as +-2^59.

**Files.** `llvm.ax` (generalizing `ll_ltb_inc`, which already drops the check on `x + 1` under `x < b`),
`verify.ax` for path facts, `lia.ax`, `cert.ax`, and `core.ax`. It answers ADR-0178's first open
question: an instruction may omit a guard if it carries a reason that the checker accepts.

**Effort.** M. Solver time per function needs a strict cap.

**Expected win.** Small on scalar code: single-digit percent is likely, since a predicted branch is cheap.
Larger where it enables vectorization. The main value is trust: codegen loses an unproved special case.

**Smallest demo.** A nested loop with `where n <= 1000000` whose emitted IR has no overflow intrinsic, and
the same loop without the contract, which keeps them.

**Order of work.** 2 is independent and cheapest. 1 introduces the replay exit that 3 needs. 4 and 5 extend
`algebra.ax`. 6 should follow the ADR-0178 decision.

## 5. What sounds good but would not pay here

| Idea | Why not |
|---|---|
| A general e-graph middle end | About 0.1% from multiple representations in Cranelift; LLVM runs afterwards anyway |
| Online superoptimization | 1-2% mean gains, with very slow cold builds |
| Our own constant folding, common subexpressions, inlining, unchecked loop closing | LLVM does these well; supply facts instead |
| Closed forms for exponential recurrences without a modulus | The loop traps within about 90 steps |
| Polyhedral scheduling | Few dense affine nests, and traps forbid reordering |
| Lane-wise overflow flags on reordered sums | Unsound for exact deaths (proposal 3) |
| Reference counting with reuse | Conflicts with ADR-0153; needs ownership first |
| Automatic incremental programs | No change structure for mutable, aliased data |
| Synthesized parallel joins | No shared-memory runtime yet |
| Partially evaluating the tree-walker | About 2x published, against a gap in the thousands |

## 6. Risks common to all proposals

- **Resource deaths change.** Removing recursion, allocation or time removes some stack-overflow and
  out-of-memory deaths. An ADR should say that only semantic deaths are preserved.
- **The checker must cover the emitted form.** A correct certificate does not help if code generation
  redirects one trap wrongly. Extend the existing differential fuzzer (`scripts/ax-algebra-fuzz.py`)
  with traps placed at different stages and elements.
- **Purity becomes safety-critical for code generation.** Today a purity error weakens a proof. With
  replay it could repeat an effect. The purity walk then joins the trusted base.
- **Code growth.** Each guarded rewrite keeps a slow copy. Measure IR size and compiler self-build time.

## 7. Gaps in this survey

Not opened: Tarjan's path-expression papers, the full text of the Newtonian analysis, imprecise
exceptions, third homomorphism and Liu-Stoller papers, and any measurement of query-based incremental
compilation. No claim here about clang's treatment of this compiler's IR was tested; the first step for
proposal 3 should be reading clang's vectorization remarks on the emitted loop.
