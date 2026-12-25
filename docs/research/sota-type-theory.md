# Type theory for a compiler: what homotopy type theory and its neighbours can do here

Research note, 2026-12-25. The question: what is the smallest honest mechanism that gives a working programmer the univalence payoff, "prove two implementations or two representations equivalent once, then the compiler may swap one for the other everywhere, and every theorem moves with it"?

How to read the claims:

- **[ran]**: I ran it here with `ax verify --no-z3` or `axc interp-run`, using the `axc` binary already built in the main checkout at `5a14e19`. Nothing was compiled or built.
- **[argued]**: my own argument in this note, not machine-checked.
- **[unverified]**: I did not open the primary source, or saw only a search excerpt.
- Everything else is taken from the linked source. For long papers I read the abstract and the sections named here, not every page.

## 1. Answer

The payoff does not need univalence. It needs four things:

1. two pure functions and a proved lemma saying they are equal on a stated domain;
2. a rewrite of the *definition* of the slow one, so that every caller in the program is covered;
3. a proof that the fast one cannot trap on the domain where it is used;
4. a rule against circular replacement.

Artex already has item 1. Its current solver proves the worked example in section 4, including a theorem moved from the slow function to the fast one with no new induction. Items 2 to 4 are missing.

The proposed declaration is:

```
implement pages by pages_fast
    when 0 <= n && n <= 1000000000
    using pages_same
```

Univalence would add the ability to replace a *type* inside other types and inside proofs. Artex has no types that depend on program values in that way, so there is nothing for it to act on. For representations, the right tool is the older one: an opaque type, an abstraction function, and one lemma per operation (section 6).

The closest working precedents are not HoTT systems:

| System | Mechanism | Lesson |
|---|---|---|
| Lean 4 | [`@[csimp]`](https://github.com/leanprover/lean4/blob/master/src/Lean/Compiler/CSimpAttr.lean) registers a theorem of the exact shape `@f = @g`; compiled code uses `g` | Accept one rigid theorem shape. Its own linter warns that code compiled before the theorem may still call the slow definition; rewriting the definition avoids that |
| Dafny | [function by method](https://leino.science/papers/krml283.html): ghost calls use the function, compiled calls use the method, which must prove `y == F(x)` | Logic sees one, the machine runs the other. An [open issue](https://github.com/dafny-lang/dafny/issues/1376) shows a verified body that still halts at run time through `expect` |
| ACL2 | [`mbe`](https://www.cs.utexas.edu/~moore/acl2/v6-2/MBE.html), described in [Greve et al. 2008](https://www.khoury.northeastern.edu/home/pete/pub/jfp-efficient-execution.pdf) | Equality alone allows an implementation that calls itself through its own specification and never returns. `defexec` adds the termination proof |
| Isabelle | [Data refinement in the code generator](https://isabelle.in.tum.de/~haftmann/pdf/data_refinement_in_isabelle_hol_haftmann_krauss_kuncar_nipkow.pdf) | The homomorphism theorems are themselves the glue code, so no separate refinement manager has to be trusted |
| GHC | [Rewrite rules](https://downloads.haskell.org/ghc/latest/docs/users_guide/exts/rewrite_rules.html) | The counterexample: GHC makes "absolutely no attempt" to verify a rule, and none to check confluence or termination |

## 2. What Artex has today

From ADR-0161, 0164, 0167, `verification.md`, `verify.ax`, `lia.ax` and `algebra.ax`:

- `pure fn` and `spec fn` whose parameters and result are all `i64` or `Bool` are terms in the solver. Lemmas do induction with `decreases`. Verdicts carry certificates that a separate checker accepts.
- PROVED is over unbounded integers and means "whenever the function returns". `+ - *` trap outside [-2^62, 2^62-1].
- The solver declines any obligation whose magnitude exceeds 2^32, so it cannot state the real overflow bound (section 5).
- Lists, strings and record fields are outside the profile. A lemma about a function taking a two-field struct reports OUTSIDE PROFILE [ran].
- `algebra.ax` already does an automatic version of this idea. It finds a closed form, checks the induction by polynomial identity, keeps the original as `f$slow`, and enters the fast path only behind a size guard. The design below reuses that shape with a user's theorem in place of the built-in one.
- ADR-0167 already proposes that a certificate-checked proof may buy speed, and that "by z3 only" and "modulo" verdicts may not. This is another instance of that rule.

## 3. The design

### 3.1 Two forms

**Form A, an executable specification.** `spec fn S` cannot be called at run time today. `implement S by F using L` makes it callable, and the call runs `F`. No slow code ever runs, so there is no earlier behaviour to preserve. This is the smallest useful step. It needs no range proof: if `F` overflows, it traps honestly. It does need the domain: `pages_fast(-25)` is -1 where the specification says 0. So a run-time call must either prove `L`'s precondition at the call site or go through a guard that dies with a named error outside it.

**Form B, replacing running code.** `S` is a `pure fn` that programs already call. The compiler rewrites its definition:

```
pages(n)      = if 0 <= n && n <= 1000000000 { pages_fast(n) } else { pages$spec(n) }
pages$spec(n) = the original body, with self-calls renamed to pages$spec
```

Changing the definition covers calls from other modules, calls through function values and calls from `Dyn` code. It is a table-to-table rewrite, so the interpreter and native code get the same program.

### 3.2 What the checker verifies

For `implement S by F when G using L`:

| # | Check | Mechanism |
|---|---|---|
| C1 | `S` and `F` are solver-eligible, with the same parameter and result types | exists (`sp_elig`) |
| C2 | `L` states exactly `S(x..) == F(x..)`, or the reverse, over distinct parameters, with precondition `P` | syntactic |
| C3 | `L` is PROVED [native, checked], with no `modulo`, and `S` and `F` both have proved termination measures or no recursion | exists; the policy is new |
| C4 | `G` implies `P`; `G` compares parameters with literals only, so evaluating it cannot trap | one linear obligation |
| C5 | form B only: under `G`, no arithmetic operation in `F` or its callees leaves the integer range | new obligation generator, existing solver |
| C6 | `F` cannot reach `S` in the call graph, counting every other `implement` as an edge; at most one `implement` per function | graph walk |
| C7 | the proof is re-checked, or found in a cache keyed by the full definitions of `S`, `F`, `L` and what they call | new cache |

A failed check is a compile error. Quietly keeping the slow version would break the rule that the tool must not say "ok" about something it did not prove.

C6 is not a formality. This lemma is PROVED today [ran], and without C6 the replacement would loop forever:

```
pure fn spec1(x: i64) -> i64 { x + 1 }
pure fn impl1(x: i64) -> i64 { spec1(x) }
lemma silly(x: i64) where spec1(x) == impl1(x) { }
```

### 3.3 How theorems move

**Theorems about `S`** need no work. The verifier keeps reasoning about `S`, and the machine returns the same value, so every contract proved against `S` still holds of the running program.

**Theorems about `F`** follow from theorems about `S` by calling `L` at each application. The mechanical form is `carry T to F using L`:

1. copy the statement of `T`, replacing `S` with `F`;
2. add `P(t)` as a precondition for each application `S(t)`, and show it to the user;
3. generate the proof body: call `T`, then `L(t)` for each application;
4. verify the result as an ordinary lemma.

The generator is untrusted: if it is wrong, the lemma fails to verify.

### 3.4 Soundness [argued]

Write `S*` and `F*` for the mathematical functions over unbounded integers that the verifier reasons about.

**Agreement.** If a run of an eligible function `h` on `x` returns `v`, then `v = h*(x)`. Each `+ - *` either gives the exact integer or traps. Division traps on zero and otherwise matches the solver's truncating division. Branches therefore go the same way, and induction on the finite call tree finishes it. Calls that violate a callee's `where` need care: `where` is not checked at run time, so a contract may be used only where its precondition is proved. ADR-0161 already states contracts as "precondition implies postcondition".

**T1, right values.** If the rewritten function returns `v` on `x`, then `v = S*(x)`. Outside `G`, form B ran the original body and form A died without returning. Inside `G`, C4 gives `P(x)`, the lemma gives `F*(x) = S*(x)`, and agreement gives `v = F*(x)`.

**T2, no new deaths (form B).** If the original returned `v` on `x`, the rewritten one returns `v`, unless memory, stack or time runs out. Inside `G`, C5 rules out traps in `F`, its measure rules out non-termination, and T1 fixes the value. C6 ensures that the `F` being run is the one that was measured.

**T3, whole programs.** `S` is pure, so the only thing a caller can observe is its value or its death. The rewritten program therefore shows the same output as the original up to the point where the original would have died inside `S`, and may continue past it. This is refinement, not identity. A user who wants identical deaths must also prove C5 for `S` on `G`. That is the "same deaths" policy in `algebra.ax`; form B should state which policy applies.

**Not covered by T1 to T3:** stack depth, memory and running time. A non-tail-recursive `F` can exhaust the stack where `S` did not. The first version should accept only an `F` that is loop-free or self-tail-recursive. Tail calls run in constant stack in native code but not in the interpreter.

**Several replacements at once.** Every rule has the form "constant to constant", with one rule per left side and no cycles. Rewriting terminates, and there are no overlapping rules to reconcile. Which path was taken cannot matter either, because results are plain integers.

**What must be trusted:** the certificate checker, the obligation generator (including the new one for C5), and the rewrite itself, which is a wrapper and a renaming. The lemma's author, the search and the `carry` generator are not trusted.

## 4. Worked example, end to end

The specification is obviously right and takes linear time. The implementation is constant time and easy to get wrong by one.

```
pure fn pages(n: i64) -> i64 decreases n {
    if n <= 0 { 0 } else { 1 + pages(n - 10) }
}
pure fn pages_fast(n: i64) -> i64 { (n + 9) / 10 }

lemma pages_same(n: i64 where n >= 0) where pages(n) == pages_fast(n) decreases n {
    if n > 10 {
        pages_same(n - 10)
        unfold pages_fast(n - 10)
    } else if n > 0 { unfold pages(n - 10) }
}

lemma pages_nonneg(n: i64) where pages(n) >= 0 decreases n {
    if n > 0 { pages_nonneg(n - 10) }
}
lemma pages_mono(n: i64, m: i64 where n <= m) where pages(n) <= pages(m) decreases m {
    if m > 0 {
        if n > 0 { pages_mono(n - 10, m - 10) } else { pages_nonneg(m) }
    }
}

// what `carry pages_mono to pages_fast using pages_same` would generate
lemma pages_fast_mono(n: i64, m: i64 where 0 <= n && n <= m) where pages_fast(n) <= pages_fast(m) {
    pages_mono(n, m)
    pages_same(n)
    pages_same(m)
}

fn sheets(n: i64 where n >= 0, extra: i64 where extra >= 0) -> i64 where result >= 0 {
    let a = pages(n + extra)
    pages_mono(n, n + extra)
    a - pages(n)
}
```

Everything above works today [ran]:

- `ax verify --no-z3` proves all 4 lemmas, all 4 termination measures and the contract of `sheets`. The receipt reads `17 proved (checked), 1 assumed, 0 not proved`; the assumption is the unbounded-integer model.
- The moved theorem needs no induction and no unfolding.
- With the off-by-one version `n / 10 + 1`, `pages_same` is UNDECIDED and `pages_fast_mono` becomes "modulo", so C3 would refuse it.
- Without the precondition `n >= 0`, `pages_same` is UNDECIDED. That is right: `pages(-25)` is 0 and `pages_fast(-25)` is -1.

The missing part is the swap. It would accept the `implement` declaration from section 1 after two range obligations, which I wrote by hand as lemmas and which prove natively [ran]:

```
|n + 9|        <= 2^31 - 1   when 0 <= n <= 10^9
|(n + 9) / 10| <= 2^31 - 1   when 0 <= n <= 10^9
```

`sheets` then runs in constant time on that domain, with its contract untouched.

**Why C5 matters here.** `pages_fast(4611686018427387900)` dies with an overflow in `n + 9` [ran]. The specification performs no addition that large, so on unlimited hardware it would return. The lemma is true, and an unguarded swap would still add a death.

## 5. Limits found by running it

- **The overflow bound cannot be stated directly.** `n + 9 <= 4611686018427387903` is UNDECIDED, "coefficient out of range", because of the 2^32 limit. The workaround is to prove the tighter bound 2^31-1, which implies the real one. The cost is a smaller domain.
- **Products are weak.** `a * b <= 1000000` for `a, b` in 0..1000 proves. `a * b <= 2147483647` for `a, b` in 0..30000 does not.
- **Nested applications are weak.** The standard two-accumulator Fibonacci lemma, `fib_go(i, fib(k), fib(k+1)) == fib(k+i)`, is proved by Z3 only. The native solver has no full congruence closure, and C3 rejects Z3-only verdicts. This is the most valuable solver improvement for the feature.
- **`%` inside a recursive definition is costly.** Counting multiples of 3 one at a time against `n / 3` was never established in the five versions I tried. The likely cause is the budget of 16 case splits.
- **False equivalences are UNDECIDED, not REFUTED**, because functions are uninterpreted in the solver. Evaluating both functions on small inputs would give a real counterexample: at `n = 10` the bad version returns 2, not 1. `verify.ax` already has a replay evaluator (`rp_eval`) that looks reusable; I did not try it.
- **The induction can probably be generated.** For each self-call of `S`, use the hypothesis if the domain condition holds and unfold `S` otherwise, then unfold `F`. One layout of that template proved natively and a slightly different one needed Z3 [ran], so generation should try a few layouts. The idea matches [Godlin and Strichman's](https://ofers.dds.technion.ac.il/publications/acta1.pdf) rule, which proves partial equivalence by treating the paired recursive calls as one uninterpreted function and handles termination by a separate rule.

## 6. Two representations

The honest version of "swap the type" is an opaque type with:

- a concrete representation `C` and an invariant `inv(c)`;
- an abstraction function `abs : C -> A`;
- for each operation, `inv(c)` implies `abs(op_c(c)) == op(abs(c))` and `inv(op_c(c))`;
- for each observer, `inv(c)` implies `obs_c(c) == obs(abs(c))`.

A client that can touch the type only through these operations cannot tell the two apart. An inverse is not needed, and several concrete values may stand for one abstract value.

I tried this with a clock stored as hours and minutes against total minutes, one function per component [ran]. The simulation lemma for "add d minutes", its invariant, and both directions of the comparison prove natively. The comparison stated as a single Bool equation is proved by Z3 only.

Two things block the general feature:

1. **The solver does not see record fields.** Fields that are integers would have to be split into separate variables first.
2. **`Dyn` breaks the abstraction.** If a client can print the value, compare it with built-in `==`, use it as a dictionary key or cast it to `Dyn`, it can see the representation. The checker must refuse all of those for an opaque type, and built-in `==` must be replaced by an operation proved to respect `abs`.

Theorems move in one direction for free: from "for all a, T(a)" to "for all c with inv(c), T(abs(c))". The other direction needs every abstract value to have a representation.

## 7. The literature, and what each part gives

### Univalence, transport and proof transfer

- [Cubical Agda](https://www.cse.chalmers.se/~abela/jfp21.pdf) transports unary addition to binary numbers. The authors call the transported function "very inefficient": it converts to unary, adds, and converts back. They then define a fast adder, prove it equal, and move associativity across. **The fast program is still written by hand and proved equal**, which is exactly the work in section 4.
- [The Marriage of Univalence and Parametricity](https://arxiv.org/abs/1909.05027) makes the same point: univalent transport is a black box that keeps the slow computation, and efficient code needs user-supplied equivalences between functions.
- [Trocq](https://arxiv.org/abs/2310.14022) grades relations between types by how much structure they carry, from a bare relation to a full equivalence, and uses the univalence axiom only where the grade demands it. This supports asking only for an abstraction function.
- [CoqEAL, "Refinements for free!"](https://staff.math.su.se/anders.mortberg/papers/refinements.pdf) proves correctness on proof-oriented types and carries it to efficient ones by parametricity.
- [Internalizing Representation Independence with Univalence](https://arxiv.org/abs/2009.05547) shows why isomorphism is too strict for programming: a two-list queue has many states for one abstract queue. The paper quotients first, then applies the structure identity principle.
- [PUMPKIN Pi](https://arxiv.org/abs/2010.00774) rewrites proof terms from one type to an equivalent one. A [POPL 2027 paper](https://arxiv.org/abs/2610.36669) shows that its configurations are algebra isomorphisms and that repair **does not require univalence**.
- A [2026 transfer tactic for Lean 4](https://arxiv.org/abs/2609.32115) follows Isabelle's Transfer package: registered rules plus search. `carry` is a very small case of it.

### Quotients, observational equality, higher inductive types

- [Observational Equality Meets CIC](https://pujet.fr/pdf/toplas25_cicobs.pdf) gives quotients and function extensionality with decidable conversion and a Coq implementation. This is the cheaper route for a dependently typed kernel.
- [Narya](https://narya.readthedocs.io/en/latest/hott.html) derives univalence in a higher observational theory, but transport currently computes only for function types, some records and codatatypes, and glue types.
- For Artex, a quotient is an opaque type with its own `==` and a proof that every exported operation respects it (section 6).

### Rewriting, coherence, patches

- [Squier's theorem](https://arxiv.org/abs/1402.2587): for a terminating and confluent system, the critical branchings generate all the relations between rewrite paths. [Kraus and von Raumer](https://arxiv.org/abs/2107.01594) carry the construction into HoTT.
- The part usable in a compiler is the classical one: check overlapping rules and check termination. The `implement` rules have no overlaps, so nothing is needed. It would matter if users could declare general rewrite rules. The higher coherence only matters when a proof of equality carries data, and here it does not.
- [Homotopical Patch Theory](https://www.cs.cmu.edu/~rwh/papers/htpt/paper.pdf) treats patches as paths. It is a good model for version control and gives nothing for this compiler.

### Quantitative and graded types

- [QTT](https://bentnib.org/quantitative-type-theory.pdf) uses grade 0 for data that types may use and run time erases. Artex's erased lemmas and `spec fn` are the same discipline.
- [Graded Modal Dependent Type Theory](https://arxiv.org/abs/2010.13163) has a prototype that sends grade constraints to an SMT solver, a working precedent for symbolic grades.

### Two-level type theory and staging

- [Kovács 2022](https://arxiv.org/abs/2209.09729) proves that staging is sound and stable: the generated program is convertible to the source, and no compile-time code remains.
- [Kovács 2024](https://andraskovacs.github.io/pdfs/2ltt_icfp24.pdf) uses it to guarantee that monads and stream fusion compile without closures, instead of relying on the optimizer.
- This is real machinery and would suit higher-order library functions. It answers a different question from this note, so it is not ranked below.

### Effects as algebraic theories

- [Kammar and Plotkin](https://denotational.co.uk/publications/kammar-plotkin-algebraic-foundations-for-effect-dependent-optimisations.pdf) tie optimizations to laws: dropping an unused computation is valid exactly when the effect theory is affine, and swapping two is valid when their operations commute. For these laws, checking each operation is enough (their Theorem 13).
- [Plotkin and Pretnar](https://arxiv.org/abs/1312.1399) show that deciding whether even very simple handlers respect a theory is Π₂-complete, so the user must supply proofs. [Local Algebraic Effect Theories](https://arxiv.org/abs/2005.13654) puts the equations in the types and obliges handlers to respect them.
- For handlers whose state is integers, the laws are ordinary lemmas. "Two ticks fuse", "ticks commute", "the second put wins" and the fusion law for a counter that saturates at 100 (non-negative steps) all prove natively. The false law "puts commute" is UNDECIDED [ran].

### Relational logic and product programs

- [Naumann's survey](https://par.nsf.gov/servlets/purl/10292863) explains the central fact: a relation between two programs can be proved as an ordinary property of one combined program. The practical question is how to align the two. The induction template in section 5 is the simplest alignment. Benton 2004 and [Barthe, Crespo and Kunz 2011](https://link.springer.com/chapter/10.1007/978-3-642-21437-0_17) are the usual references [unverified: not opened].

### Free theorems

- Wadler's "Theorems for free!" derives laws such as `map f . map g = map (f . g)` from types alone [unverified: my copy had no readable text]. Such laws assume that a generic function cannot inspect its argument. `Dyn`, printing and built-in equality break that assumption, as do traps and effects. A law would need a checker-enforced "does not inspect" property before the compiler could rely on it.

### Internal languages, categories with families, normalization by evaluation

- Categories with families organize soundness proofs. They supply no algorithm here.
- Normalization by evaluation decides equality by computing normal forms. Artex already does the useful first-order version: `algebra.ax` compares polynomials in canonical form. Extending canonical forms is worthwhile; a dependent-type normalizer has no use without dependent types. [Normalization for cubical type theory](https://arxiv.org/abs/2101.11479) is proved, so cubical systems are real implementations, but at the cost of a full cubical kernel.

### Directed type theory

- It aims at one-way transport, which would suit refinement ("may die less, never more"). [Directed univalence](https://arxiv.org/abs/2407.09146) has been constructed, but the authors state that their theory lacks canonicity, meaning closed programs can get stuck. A related theory is only conjectured to compute.
- [Rzk](https://arxiv.org/abs/2607.12207) (2026) is a working proof assistant for the simplicial version, with directed univalence still in progress.
- Nothing here can be used as compiler machinery yet. T3 gets the one-way direction by ordinary simulation.

## 8. Ranked proposals

Effort is relative size, not a time estimate.

### 1. `implement S by F using L`, form A then form B

- **Theorem:** T1 for form A; T1 to T3 for form B.
- **Trusted check:** C1 to C7, the certificate checker and a small table rewrite.
- **Effort:** form A small to medium. Form B adds the guard and depends on proposal 2.
- **Payoff:** the clear specification stays in the source and in the proofs, and the fast code runs.
- **Smallest demo:** section 4 with `pages` as a `spec fn`: it runs, the off-by-one version is a compile error, and so is `silly`.

### 2. Range obligations: prove that a function cannot overflow

- **Theorem:** if every operation is proved in range under the function's `where`, and every call meets its callee's `where`, no run overflows.
- **Trusted check:** a new generator with one obligation per arithmetic operation; existing solver and certificates.
- **Effort:** medium. The 2^32 limit and weak products will restrict it at first.
- **Payoff:** wider than this feature. It closes the gap that PROVED does not mean "cannot trap", and supports the check removal proposed in ADR-0167.
- **Smallest demo:** `pages_fast` proved trap-free for `n <= 10^9`, and refused without the bound.

### 3. `carry T to F using L`, plus better failure messages

- **Theorem:** none new; the output is an ordinary lemma.
- **Trusted check:** none added.
- **Effort:** small.
- **Payoff:** theorems move in one line. Trying small inputs turns "UNDECIDED" into a concrete counterexample.
- **Smallest demo:** generate `pages_fast_mono`; report `n = 10: 1 vs 2` for the bad version.

### 4. Opaque types with a proved representation

- **Theorem:** representation independence for clients that use only the exported operations [argued, section 6].
- **Trusted check:** one simulation lemma per operation, and a checker rule that keeps the type away from `Dyn`, printing, built-in `==` and hashing.
- **Effort:** large. It needs integer record fields in the solver and the opacity rule.
- **Payoff:** the full "two representations" promise for small integer records. Lists and trees wait for collection contents in the solver.
- **Smallest demo:** the hours-and-minutes clock.

### 5. Handler laws as lemmas

- **Theorem:** if a handler's clauses satisfy a declared law, the matching rewrite of the handled code preserves its result.
- **Trusted check:** the law as an integer lemma over the handler's state function, plus a rewrite restricted to regions where that handler is known.
- **Effort:** medium to large. Handlers must first be readable as pure state functions, and ADR-0157's replay behaviour has to be settled for affected handlers. The overflow question returns: fusing two ticks can change which addition traps.
- **Payoff:** removes or fuses effect operations in loops.
- **Smallest demo:** fuse consecutive ticks on a counter handler, and refuse to swap two puts.

**Order:** 1A, 3, 2, 1B, then 4 or 5. Congruence closure in the native solver should come early, because it decides how many real equivalences reach a checked verdict.

## 9. Inspiration only: no machinery here

- **Univalence as an axiom or a computing rule.** It acts on types used inside types and proofs, which the decidable Core excludes on purpose (ADR-0001).
- **Paths, higher paths and higher inductive types.** Results here are integers and Bools, where any two proofs of an equality are interchangeable. Quotients reduce to section 6.
- **Cubical type theory.** Sound and implemented, but it would mean replacing the kernel for a payoff available without it.
- **Squier's theorem beyond critical pairs, and homotopical patch theory.**
- **Directed univalence**, until some version computes.
- **Categories with families and internal languages**, except as a way to organize a future soundness proof.

What HoTT does contribute is the question: when may two things be treated as the same, and what must be checked first? Here the answer is an equality lemma, a domain, a range proof and an acyclic order.

## 10. Out of reach today

- Equivalences about lists, strings, trees, floats or records.
- Functions with effects, and functions taking other functions.
- Preserving stack use, memory or running time.
- Proving that the replacement is faster. The compiler checks that it is right; the author claims that it is fast.
- Mutually recursive pairs, whose termination is not proved today.
- Finding `F` automatically, except in the cases `algebra.ax` covers.
