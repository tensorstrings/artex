# Automata, algebraic combinatorics and theorem proving: what to build next

Research note, 2026-12-25. Scope: formal languages, symbolic algebra and automated theorem proving,
read for ideas that fit a compiler whose rule is "search is untrusted, a small checker decides"
(ADR-0046, 0162, 0164). Sum-of-squares proofs are excluded because another agent is adding them.

How to read the claims:

- **[read]**: I opened the paper and read the passage relied on.
- **[abstract]**: I read only the abstract or an author's page.
- **[search]**: I saw only search-result excerpts. Check before relying on it.
- **[derived]**: my own argument, given in the text.
- **[prototype]**: I ran it in a throwaway Python script. Nothing in the compiler was built or run.

Line counts for proposed code are estimates, not measurements.

## 1. Conclusions

1. **Many loop and recurrence identities are decidable, and the proof is a short list of polynomials.**
   Pull the claimed identity back through the loop body until the results stop being new. The
   certificate is that list and its coefficients. The checker is polynomial substitution and equality,
   which `algebra.ax` already has. This is the best fit found (proposal 1).
2. **The next performance theorem is modular.** Fibonacci mod m, power mod m, linear congruential
   generators and mixed sums mod m go from N steps to about log2 N doublings. My search found no
   mainstream compiler doing this, which does not show that none does (proposal 2).
3. **One bisimulation checker covers several features**: regex equality, inclusion and emptiness, and
   later the equivalence of two control-flow graphs (proposals 3 and 5).
4. **Lemma discovery needs no new trusted code.** The search writes ordinary `lemma` source, and the
   existing checker judges it (proposal 4).

## 2. Where the compiler stands

- `algebra.ax` solves loops whose step is `s := s + p(..)`. `az_check` proves the closed form by
  polynomial identity. It handles no multiplier on a state (`s := 2*s + 1`), no `%`, and no loop
  body with an `if`.
- `lia.ax` with `cert.ax` proves one inductive step at a time. The user writes the invariant or lemma.
- `spec fn`, `unfold`, `lemma` and `decreases` exist for integer and Bool functions. There is no
  automatic induction. Mutual recursion is neither measured nor unfolded (ADR-0161).
- Strings are outside the verification profile, and `lib/std` has no regex module.
- `std::mc` explores finite state spaces. `std::prop` generates and shrinks test inputs.

## 3. Formal languages and automata

### Derivatives and regular expressions

**What it gives.** The derivative of a regex by a character is the regex for the rest of the input.
Derivatives handle intersection and complement as easily as union, so inclusion is the emptiness of
`A & ~B`.

**Evidence.**
- RE# ([POPL 2025, arXiv 2407.20479](https://arxiv.org/abs/2407.20479)) adds intersection, complement
  and lookarounds. It reports being over 71% faster than the next fastest engine on its baseline
  benchmarks. A single match search is input-linear; finding all matches can be quadratic in the
  worst case. [read]
- .NET ships a derivative engine as `RegexOptions.NonBacktracking`
  ([PLDI 2023](https://dl.acm.org/doi/10.1145/3591262)). [search]
- Both group characters into classes the regex cannot tell apart (minterms). RE# reports at most 64 in
  most cases. [read, for RE#]

**Certificate.** A finite list of regex pairs closed under derivatives, with both sides of each pair
agreeing on whether they accept the empty string. Krauss and Nipkow
([JAR 2012](https://www21.in.tum.de/~nipkow/pubs/jar12.pdf)) state this check, `is-bisimulation`, in
three lines, and say the list acts as a certificate. [read] A counterexample is just a string.

**Fit.** Strong. See proposal 3.

### Faster equivalence: bisimulation up to congruence

HKC ([POPL 2013](https://perso.ens-lyon.fr/damien.pous/hknt/)) needs fewer pairs because it accepts any
pair implied by the others. The authors give examples with an exponential gain over antichains, and most
of the theory is formalized in Coq. [abstract] It makes the checker larger, since the checker must decide
congruence closure. Start with plain bisimulation and add this only if certificates grow too big.

### Kleene algebra with tests, GKAT and NetKAT

**What it gives.** Equivalence of programs whose basic actions are left uninterpreted.

**Evidence.**
- General KAT is PSPACE-complete. GKAT keeps only `if` and `while`, and is decidable in nearly linear
  time for a fixed set of tests ([arXiv 1907.05920](https://arxiv.org/abs/1907.05920)). [read]
- CF-GKAT adds `break`, `return`, `goto` and indicator variables
  ([arXiv 2411.13220](https://arxiv.org/abs/2411.13220)). [read]
- Symbolic versions built on SAT or BDDs checked almost all of 237 Coreutils functions in about
  7 seconds and under 100 MB, and found a Ghidra bug that was then confirmed and fixed
  ([ESOP 2026, arXiv 2601.09986](https://arxiv.org/abs/2601.09986)). [read]
- KATch does the same for NetKAT, building a bisimulation or a counterexample
  ([PLDI 2024, arXiv 2404.04760](https://arxiv.org/abs/2404.04760)). [read]

**Limit.** Actions are opaque, so `x := x + 1; x := x + 1` is not equal to `x := x + 2`.

**Fit.** Good for checking the compiler's own control-flow passes. NetKAT itself is a domain library, not
a language feature. See proposal 5.

### Parsing: context-free derivatives, visibly pushdown languages, semirings

- Parsing with derivatives is cubic, not exponential
  ([arXiv 1604.04695](https://arxiv.org/abs/1604.04695)). [read]
- Visibly pushdown grammars, where brackets are fixed in advance, parse in linear time with a Coq-verified
  core ([arXiv 2109.04258](https://arxiv.org/abs/2109.04258)). [abstract]
- `flap` fuses lexer and parser and runs two to six times faster than ocamlyacc
  ([arXiv 2304.05276](https://arxiv.org/abs/2304.05276)). [abstract]
- Goodman's semiring parsing runs one parser over any semiring to get recognition, counts, best parse or
  probabilities ([1999](https://aclanthology.org/J99-4004.pdf)). [not re-read; summarized from memory]

**Certificate.** The parse tree. The checker replays productions.

**Fit.** A good later library. It should follow the regex work, whose character classes it needs.

### Transducers

Equivalence of deterministic copyless streaming string transducers is in PSPACE
([Alur and Cerny, POPL 2011](https://www.cis.upenn.edu/~alur/Popl11.pdf)), and general versions reduce to
polynomial automata and Hilbert's basis theorem. [search] This would prove that two string-building loops
agree, or that `decode(encode(x)) == x` for simple codecs. The Hilbert route is the same argument as
proposal 1, so revisit it once that works.

## 4. Combinatorics and symbolic algebra

### Finite checks that are proofs

A sequence with a constant-coefficient linear recurrence is called C-finite. Sums and products of such
sequences stay C-finite, so an identity between them holds everywhere once it holds for enough initial
values, and that number is easy to compute
([Ekhad, Yang and Zeilberger, arXiv 1707.04654](https://arxiv.org/abs/1707.04654)). [read]

The same paper warns that this fails for recurrences with polynomial coefficients: a leading coefficient
such as `n - 10^1000000` hides a singular index that must also be checked. [read]

**Fit.** Very strong. Proposal 1 is this idea restated on program states.

### Polynomial invariants of loops

- The strongest polynomial invariant is computable for affine programs with unguarded branching
  ([Hrushovski et al., arXiv 1802.01810](https://arxiv.org/abs/1802.01810)). [abstract]
- For one linear update it takes polynomial space, and polynomial time for a fixed number of variables.
  Checking a proposed invariant is coNP-complete in the dense representation
  ([POPL 2025, arXiv 2407.09154](https://arxiv.org/abs/2407.09154)). [abstract]
- For polynomial updates it is at least as hard as the Skolem problem
  ([POPL 2024, arXiv 2307.10902](https://arxiv.org/abs/2307.10902)), and undecidable with several paths.
  [read]
- Restricting invariants to a chosen vector space makes the problem effective for polynomial loops of any
  degree. The iteration stops because of the Hilbert basis theorem
  ([arXiv 2412.14043, revised January 2026](https://arxiv.org/abs/2412.14043)). [read]
- Karr's affine relations cost O(n k^3), and there is a version for arithmetic modulo 2^w
  ([Müller-Olm and Seidl](http://www2.in.tum.de/bib/files/Muller-Olm05Analysis.pdf)). [search]

**Lesson.** Do not chase the strongest invariant. Bound the degree and the number of pullbacks, and answer
UNDECIDED past the bound.

### WZ and Zeilberger certificates

A summation identity can be proved by one rational function R(n, k). The check is a rational-function
identity plus boundary conditions.

The boundary conditions are where naive checkers are unsound:
- Harrison ([HOL Light, 2015](https://www.cl.cam.ac.uk/~jrh13/papers/wz.html)) says textbook accounts pass
  over "knotty questions about zero denominators". [read]
- The Coq proof about zeta(3) needed a corrected summation lemma with an extra term for singular points
  ([ISSAC paper](https://specfun.inria.fr/zeta-of-3/issac.pdf)). [read]
- A 2026 system combining WZ with an LLM prover in Lean solved 34 of 100 classic identities, with
  boundary and non-vanishing conditions as separate obligations
  ([arXiv 2605.04472](https://arxiv.org/abs/2605.04472)). [read]

**Fit.** Attractive but narrow, since few programs sum hypergeometric terms. It also needs polynomials
larger than the current 2^60 coefficient limit. Defer.

### Closed forms and jumps

LLVM writes induction variables as chains of recurrences and evaluates them with binomials, which gives it
power sums. GCC uses the same analysis but avoids expensive final values
([Walfridsson](https://kristerw.blogspot.com/2019/04/how-llvm-optimizes-geometric-sums.html)). [read via a
page summary] For terms of a linear recurrence, Bostan and Mori
([arXiv 2008.08822](https://arxiv.org/abs/2008.08822)) need O(M(d) log N) operations for order d. [abstract]
Plain matrix squaring is enough for the small d found in loops.

**A useful fact about trapping integers [derived].** Take an integer linear loop without `%`. Its state
satisfies a monic integer recurrence. If a root that affects the state has absolute value above 1, the
values grow exponentially and the program traps after few steps. Otherwise all roots are 0 or roots of
unity, by Kronecker's theorem. So only two families can run for a long time: quasi-polynomials (a
polynomial for each residue of N) and loops with `%`. The first extends the existing SUM theorem by
composing the body with itself k times. The second is proposal 2.

### Semirings for dynamic programming and cost

Loops using `max` and `+` are matrix products over the max-plus semiring, so they can be split and run in
parallel. Sato and Iwasaki did this in a compiler (PLDI 2011), and Morihata and Sato infer the
semiring form from sampled runs ([PLDI 2021](https://dl.acm.org/doi/10.1145/3453483.3454079)). [search]
The certificate would be the matrix plus a proof that it equals the step, using distributivity. Worth
doing when the language has data parallelism to benefit from it.

For cost, automatic amortized analysis infers bounds by linear programming, and the typing derivation is
the certificate ([survey](https://www.cambridge.org/core/services/aop-cambridge-core/content/view/9A47A8663CD8A7147E2F17865C368094/S0960129521000487a.pdf/two_decades_of_automatic_amortized_resource_analysis.pdf)).
[search] The existing linear solver could check such derivations.

### Generating functions and random generation

Boltzmann samplers draw a structure of a given size uniformly, with parameters computed from its generating
function ([Duchon et al., 2004](https://doi.org/10.1017/S0963548304006315)). [search] Tuning several
parameters is a convex problem ([arXiv 2002.12771](https://arxiv.org/abs/2002.12771)), and recent work learns
generator weights offline ([arXiv 2508.14394](https://arxiv.org/abs/2508.14394)). [abstract]

**Fit.** For `std::prop`, exact counting is simpler. Count the values of each size with a DP over the type
declaration, draw an index, and decode it. It gives uniform trees without floating point. This is a small
library improvement, not one of the six proposals.

### The Skolem problem

Deciding whether a linear recurrence ever reaches zero was long open. Two preprints from December 2026 now
claim decidability: [arXiv 2612.20482](https://arxiv.org/abs/2612.20482) and
[arXiv 2612.25347](https://arxiv.org/abs/2612.25347). **Both are unverified here.** The first is marked
"research draft", says an AI model produced the core proof, and gives no practical time bound. [abstract and
first page]

**Practical consequence.** None yet. "This loop never hits zero" should be proved by a residue argument when
one exists. The SKOLEM tool's certificates do this by showing a subsequence is non-zero modulo some m
([arXiv 2204.13417](https://arxiv.org/abs/2204.13417)). [read] A checker for that case evaluates one period.

## 5. Automated theorem proving

### Conjecture synthesis and induction

- QuickSpec lists terms, tests them, and drops those that follow from laws already found
  ([overview, arXiv 2109.03721](https://arxiv.org/abs/2109.03721)). [abstract]
- Adding its lemmas to Vampire raised proofs from 102 to 143 on 486 problems. Trained strategies alone gave
  237, and both together 288 ([IJCAR 2024](https://research.chalmers.se/publication/542301/file/542301_Fulltext.pdf)).
  [read]
- CCLemma takes candidates from a stuck e-graph. It proved 28 of 96 hard problems, against 18 for CVC4 and
  11 for HipSpec. On easier sets it is level with HipSpec
  ([ICFP 2024](https://cseweb.ucsd.edu/~npolikarpova/publications/icfp24.pdf)). [read]
- Ruler and Enumo find rewrite rules the same way ([arXiv 2108.10436](https://arxiv.org/abs/2108.10436),
  [arXiv 2609.14527](https://arxiv.org/abs/2609.14527)). [abstract]

**Lesson.** Goal-directed search wins when the vocabulary is large, and strategy matters as much as lemmas.

**Certificate.** Each lemma's own proof. Conjecturing adds nothing to the trusted code.

### E-graphs, congruence and completion

- egg can explain an equality as a chain of rewrites, and a greedy method keeps the chains short
  ([arXiv 2209.03398](https://arxiv.org/abs/2209.03398)). [abstract]
- Lean's `grind` surrounds congruence closure and E-matching with solvers for linear integers, commutative
  rings, ordered modules and AC operators, and Lean's kernel checks the result
  ([IJCAR 2026](https://link.springer.com/chapter/10.1007/978-3-032-32589-1_7)). [search]
- Twee proves equations by completion in 5300 lines of Haskell. Its trusted checker is "about a page of
  code": reflexivity, symmetry, transitivity, congruence, and use of an axiom or lemma
  ([CADE 2021](https://smallbone.se/papers/twee.pdf)). [read]
- CeTA checks a completed rewrite system from a termination proof and a conversion for each rule
  ([arXiv 1805.10090](https://arxiv.org/abs/1805.10090)). [search]

**Fit.** A Twee-style checker is the right certificate for user-declared algebraic laws and for any future
e-graph optimizer. General superposition is a much larger search engine with little use on current
programs.

### SAT and bit-blasting

LRAT proofs list, for every learned clause, the clauses that justify it, so checking is a simple replay
([arXiv 1612.02353](https://arxiv.org/abs/1612.02353)). [read] Lean's `bv_decide` uses a verified
bit-blaster with this format ([OOPSLA 2025](https://doi.org/10.1145/3763167)). [search]

**Fit.** The LRAT checker is small, but a bit-blaster must also be trusted or checked. I found no bit
operators in the language reference, so demand is low today. Revisit when fixed-width integers arrive.

### Termination and cyclic proofs

- Linear ranking functions are found by linear programming over the rationals. Over the integers the
  question is coNP-complete ([arXiv 1208.4041](https://arxiv.org/abs/1208.4041)). [abstract]
- CeTA checks ranking functions and invariants for integer programs, so certificates of this kind work in
  practice ([paper](https://www.microsoft.com/en-us/research/wp-content/uploads/2017/06/paper.pdf)). [search]
- CycleQ builds cyclic proofs and checks them with size-change graphs. It solved 44 of 85 standard problems,
  40 of them in under 100 ms, and also handles mutual induction. HipSpec, Zeno and CVC4 each solve about 80
  ([arXiv 2111.12553](https://arxiv.org/abs/2111.12553)). [read]

**Fit.** Inferring measures is cheap and fills a documented gap (proposal 6). Matrix interpretations are for
rewrite systems, which users here do not write.

### Certificates at scale, and LLMs

- The proof that BB(5) = 47,176,870 classified 181,385,789 machines in Coq. Most of its deciders show that a
  regular set contains every reachable state ([arXiv 2509.12337](https://arxiv.org/abs/2509.12337)). [read]
  The same shape would let `std::mc` say HOLDS for some infinite systems.
- Off-the-shelf models solved 82% of Dafny, 44% of Verus and 27% of Lean tasks in a 2025 benchmark
  ([arXiv 2509.22908](https://arxiv.org/abs/2509.22908)). These rates count a task as solved if any tested
  model solved it. [abstract; the second point is search]

**Lesson.** An LLM is one more untrusted search. Printing exact failed obligations, and accepting `lemma` text
back, is the right interface. It must stay optional and outside every verdict.

## 6. Ranked proposals

| # | Proposal | New trusted code (est.) | Size | Payoff |
|---|---|---|---|---|
| 1 | Orbit certificates: prove and discover loop laws | ~80 lines | medium | proofs with no user invariant |
| 2 | Logarithmic jumps for modular linear loops | ~60 lines | medium | N steps become about log2 N |
| 3 | Regex with checked equality and inclusion | ~150 lines | medium | a new, widely useful feature |
| 4 | Lemma discovery | none | medium | less manual proof |
| 5 | Control-flow equivalence for compiler passes | ~100 more than 3 | large | catches miscompiles |
| 6 | Inferred termination measures | ~40, for mutual recursion only | small | removes most `decreases` |

### Proposal 1: orbit certificates

**Theorem [derived].** Let the loop body have paths F_1..F_k, each a polynomial map on the state. Let
B = [p_0, .., p_r] be polynomials such that every p_i is zero on the initial state, and every p_i∘F_j is a
linear combination of B. Then every p_i is zero at every loop head.

*Proof.* If all p_i vanish at state s, then p_i(F_j(s)) = Σ c·p_l(s) = 0. Induct on iterations.

**Completeness.** If every F_j is affine, pullback never raises the degree, so the pullbacks of p_0 span a
finite-dimensional space and the search ends. For a loop without tests on its path, a failed base case is a
real counterexample at a known iteration. With `if`s the path conditions are ignored, so a failure there
means only "not proved". Nonlinear bodies need a cap on degree and basis size.

**Certificate.** `["orbit", B, rows]`, where `rows[i][j]` holds the coefficients. The checker does r+1
substitutions for the base and one polynomial equality per row.

**Prototype results [prototype].**

| Claim | Result |
|---|---|
| Cassini: b² − ab − a² = (−1)ⁿ for consecutive Fibonacci numbers | proved, 1 polynomial |
| the same with the wrong sign | refuted at iteration 0 |
| sum of cubes = (sum)² | proved, 3 polynomials |
| (r−1)·s = rⁿ − 1, r symbolic | proved, 1 polynomial |
| F(3n) by triple steps = the recurrence y' = 4y + x | proved, 2 polynomials |
| extended Euclid: a·x + b·y = g, quotient unknown | proved, 2 polynomials |
| n(n−1)..(n−5) = 0, true for the first six iterations | refuted at iteration 6 |

**Discovery.** For an affine body and a concrete start, let M be the number of monomials of degree at most D.
The invariants of degree at most D are exactly the polynomials that vanish on the first M states, by the same
dimension argument. So M test runs are a proof. Given only `a, b := b, a + b` from (0, 1) and D = 4, the
prototype returned one law: (b² − ab − a²)² = 1.

**Algorithm.**

```
prove(p, paths, init):                         # untrusted search
  B := [p]; rows := []
  for i = 0, 1, ..  while i < len(B):
    if subst(B[i], init) != 0:  return FAILED(iteration bound, B[i])
    for each path F:
      for each part t of split(subst(B[i], F)):   # one part per power of an opaque value
        c := solve_linear(t = SUM c[l] * B[l])    # rational Gaussian elimination on monomials
        if no solution:
          append t to B;  c := unit vector for t
          if len(B) > 40 or degree(t) > 8:  return UNDECIDED
        rows[i][F][part] := c
  return ["orbit", B, rows]

check(p, paths, init, ["orbit", B, rows]):     # trusted
  require B[0] == p
  for each b in B:  require subst(b, init) == 0
  for each i, F, part t of split(subst(B[i], F)):
    require t == SUM rows[i][F][part][l] * B[l]

discover(F, init, D):                          # untrusted; every result goes through prove
  mons := all monomials of degree <= D in the loop variables
  run the loop len(mons) steps with exact integers (several random values for parameters)
  E[row t][column m] := value of monomial m at step t
  for each basis vector of nullspace(E):  clear denominators, prove, keep if proved
  drop laws implied by the others (linear reduction)
```

*Opaque values.* An assignment the algebra cannot read (`q := g / h`, a list read, a call) becomes a fresh
unknown on every iteration. The coefficient of each power of that unknown must then lie in the span
separately. This is what proves Euclid for every quotient.

*Overflow.* Coefficients past 2^60 give UNDECIDED, as `az_ok` does now. The theorem is over unbounded
integers, which is already the declared model for PROVED.

**Files.** `algebra.ax` (search, checker, report), `verify.ax` (pass discovered equalities as facts to loop
obligations, near `loopinv_vcs`), `cert.ax` and `certio.ax` (certificate tag, Lean replay), tests.
Recursive functions with constant offsets can reuse the WINDOW analysis to become loops first.

**Risks.** Printing too many laws: show at most a few, lowest degree first. Path conditions are ignored, so
some true laws will be missed.

**Smallest demo.** A Fibonacci loop with no annotations. `ax algebra fib.ax` prints
`law: (b*b - a*b - a*a)^2 == 1  PROVED [native, checked]`. Then an extended-gcd function proves
`a*x + b*y == g` with no invariant written.

### Proposal 2: logarithmic jumps for modular linear loops

**Theorem.** If the step is x := A·x (mod m), then N steps equal A^N·x (mod m), and A^N takes about log2 N
squarings.

**Which loops.** Every state is one of:
- a cursor or polynomial state, already solved by the SUM theorem;
- reduced: `x := (e) % m`, with the same m throughout, a literal or an unassigned name;
- a copy of a reduced state, such as `a := b`.

Here e must be linear in the reduced states. Its coefficients may be polynomials in the cursor or in names the
loop does not assign. This covers Fibonacci mod m, naive power mod m, linear congruential generators, and
`s := (s + i*i + 3*g) % m`.

**Three conditions that make it sound here.**
1. `%` takes the dividend's sign, so A^N mod m matches the program only if nothing goes negative. The first
   version requires non-negative coefficients and a guard `0 <= x < m` on entry.
2. No intermediate value of the original loop may trap. The existing overflow boxes give this bound.
3. The fast code must not trap. Reducing after each product keeps values below about m², so m ≤ 2^30 is safe.

If the guard fails, the original loop runs unchanged, as today.

**Algorithm.**

```
recognise(loop):
  N := iteration count (az_count);  m := the common modulus, else decline
  for each reduced state x:  P[x] := its right side as a polynomial, with every `% m` erased
      decline unless every coefficient is a non-negative constant or a guarded non-negative name
  basis := the reduced states the result needs            # monomials
  for each mu in basis, in order (worklist):
      q := subst(mu, P + cursor step)
      write q as SUM A[mu][nu] * nu over monomials nu in states and cursor
      add each new nu to basis;  decline if len(basis) > 6
  return N, m, basis, A

check(basis, A, P, doubling body):                         # trusted, all by po_same
  1. for each mu:  subst(mu, P) == SUM A[mu][nu] * nu
  2. let M2 be the emitted code for M*M with `%` erased, over symbolic M and v:
         apply(M2, v) == apply(M, apply(M, v))
  3. the emitted guard is the one computed from the overflow bounds and 0 <= x < m

emit:
  if guard and N >= 64:
      v := basis values mod m;  M := A mod m;  n := N
      while n > 0:
          if n % 2 == 1 { v := M*v mod m }
          M := M*M mod m;  n := n / 2
      states := their entries of v;  cursors := their closed forms
  else: the original loop
```

*Why the emitted loop is right.* M^n·v (mod m) never changes. With n = 2q + r, the new pair gives
(M²)^q·(M^r·v) = M^n·v. At n = 0, v is the answer. Check 2 covers the generated squaring code, so the matrix
code generator need not be trusted.

**Prototype [prototype].** Fibonacci(10^18) mod 1000000007 took 60 doublings and gave 209783453. The jump
agreed with the plain loop for a mixed quadratic and geometric sum at seven sizes up to 12,345, for Fibonacci
at 100,000, and with Python's `pow` for 3^(10^12+5).

**Files.** `algebra.ax` only, plus tests and the fuzz script. The pass order and both tiers stay as they are.
The threshold of 64 is a guess to measure.

**Follow-up.** Quasi-polynomial loops (`s := 1 - s`, sign flips): compose the body with itself k times for
k in {2, 3, 4, 6}, then apply the SUM theorem to each residue.

**Smallest demo.** A plain Fibonacci loop mod 1000000007, called with N = 10^18. It answers at once, and
`ax algebra` prints the matrix it proved.

### Proposal 3: regular expressions with checked equality and inclusion

**Theorem.** If a set of regex pairs is closed under derivatives, and each pair agrees on accepting the empty
string, every pair denotes the same language.

**Certificate.** The pairs and one byte per character class. The checker recomputes derivatives, checks
membership in the list, and checks that the classes really separate the character sets used. The derivative
function and its simplifier are trusted.

**Prototype [prototype].** Two differently written IPv4 patterns were proved equal with 25 pairs over 8
character classes. A third that allows leading zeros was refuted with the string `0.0.0.00`.

**Build.** A library `std::re` with `&` and `~`; a compile-time DFA for literal patterns; and `ax verify` support
for `re_same`, `re_subset` and `re_empty`. Later, `s: Str where matches(s, /../)` would let one contract imply
another by inclusion.

**Files.** New `compiler/selfhost/regex.ax` and `lib/std/re.ax`; `verify.ax`, `cert.ax`, `certio.ax`; `llvm.ax`
for the DFA tables. Cap the number of pairs, since complement can blow up.

**Smallest demo.** Change one digit in an IPv4 pattern. The build prints
`not the same language: "0.0.0.00" matches only the new one`.

### Proposal 4: lemma discovery

**Mechanism.** When an obligation about `spec fn`s is UNDECIDED:
1. List small terms over the functions in the goal, using the goal's own subterms first.
2. Evaluate them on test inputs and group terms that agree. Also fit linear and polynomial relations
   (`discover` above).
3. Drop candidates that follow from known lemmas.
4. Try each by induction on the function's own `decreases` measure, with one unfolding.
5. If the original goal now proves, print the lemma as source for the user to paste.

**Certificate.** Each lemma's existing certificate. No new checker, and discovered text never affects a verdict
until it is in the file.

**Files.** New `compiler/selfhost/conjecture.ax`; a command such as `ax prove --suggest`; small hooks in
`verify.ax`.

**Limit.** Integer and Bool functions only, until contracts can speak about lists. That is where most published
benchmarks live, so expect weaker results than the papers report.

**Smallest demo.** A recursive triangular-number function and the claim `2 * tri(n) == n * (n + 1)`, with no
proof. The tool prints the finished inductive lemma, and `ax verify` accepts it.

### Proposal 5: control-flow equivalence for compiler passes

**Theorem.** Two control-flow graphs with the same actions and tests produce the same traces if there is a
bisimulation between them. GKAT makes this nearly linear.

**Certificate.** Pairs of program points, each with a condition on the tests. The checker verifies that both
sides take the same action or exit, and that successors are listed. Tests start as uninterpreted atoms;
implications between them can go to `lia.ax`, which already has certificates.

**Files.** New `compiler/selfhost/equiv.ax`; hooks around the loop hoist in `parse.ax` and branch lowering in
`llvm.ax`, behind a debug flag, run by the test suite.

**Limit.** It cannot justify arithmetic rewrites. Those keep their own certificates.

**Smallest demo.** `ax equiv old.ax new.ax f` on a function whose nested `if`s and early returns were
restructured. It answers "same behaviour for all inputs", or gives the path where they differ.

### Proposal 6: inferred termination measures

**Mechanism.** For each recursive function without `decreases`, try simple measures: a parameter, a difference
of two parameters, or either plus a constant from the guards. The existing solver judges each one. For a
mutually recursive group, find one measure per function that decreases on every call in the group.

**Certificate.** Existing certificates for the inequalities. Only the rule for mutual groups is new.

**Files.** `verify.ax`, tests, and an ADR for the mutual-recursion rule, because ADR-0161 deliberately leaves
that out.

**Smallest demo.** `is_even` and `is_odd` calling each other. Today their termination is assumed; afterwards it
is proved with nothing written.

## 7. Order, and what to leave out

Build 1, then 2. They share the pullback-closure code and both live in `algebra.ax`. Proposal 6 is small
and independent, so it can go at any time. Proposal 3 comes before 5, which reuses its checker. Proposal 4
is easier after 1, because `discover` supplies good candidates.

Not recommended now:

| Idea | Why not |
|---|---|
| Strongest polynomial invariant | Skolem-hard for polynomial loops; bounded degree gives most of the value |
| WZ certificates | few programs need them, and boundary conditions are a soundness trap |
| General superposition prover | large search engine, little demand from current obligations |
| Bit-blasting with LRAT | wait for fixed-width integers |
| Max-plus parallel loops | wait for data parallelism |
| LLM in the verdict path | belongs outside, as an optional author of `lemma` text |

## 8. Gaps in this review

- I could not open the `grind` paper, the HKC full text, the CeTA integer paper or the .NET paper. Statements
  about them come from abstracts, author pages or search excerpts.
- "No compiler found that does proposal 2" rests on one search.
- The prototypes test the mathematics, not the integration, the overflow bounds or the speed in this compiler.
