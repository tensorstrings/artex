# Toward a compiler for whole systems: what is worth building here

Date: 2026-12-25. Scope: calculated compilers, distributed-program optimizers, database query planning,
data structure synthesis, incremental computation, and the parts of a deployed system that compilers do
not usually see. Read for one compiler: self-hosted, untrusted search with a small trusted checker, and
the rule that no rewrite may change a result, the kind or place of a run-time death, or an effect.

It extends [sota-compilers.md](sota-compilers.md) and
[sota-languages-logic.md](sota-languages-logic.md). E-graphs, superoptimization, fusion, closed forms
and incrementalization inside one function are covered there and only referred to here.

The question behind it is this claim: *the next compilers will take a proof of what the program is
supposed to do, and be free to use any data structure or optimization as long as the invariants hold.*

How to read the evidence. **[F]** the body was read. **[P]** parts were read. **[A]** only an abstract,
an introduction or a search excerpt was seen. Section 8 says exactly how much. Statements marked
**guess** are mine. Numbers from papers are the authors' and were not reproduced. Numbers for Artex were
measured for this report.

## 1. Conclusions

1. **The claim holds in a weaker form today, and that form pays.** The systems that work do not take one
   proof of a whole program. They take one local fact, such as "a pass whose keys differ changes
   nothing" or "this step commutes", and use it to change how the work is done. A failed proof costs
   speed and nothing else.
2. **The best first step is a query plan for ordinary loops.** Nested loops with an equality test become an
   index join. The prototype on this branch does it: 1000 by 1000 records run
   30 to 70 times faster. It needs no replay, because the original loop body runs at every place that
   is not left out. It is described in [ADR-0209](../adr/0209-nested-loops-as-an-index-join.md).
3. **Sizes should be measured, not estimated.** Query optimizers fail mainly because they guess sizes. A
   compiler that emits both plans can choose when the lists exist.
4. **Order is the best language-level idea to take from distributed systems.** Hydro types a stream as
   unordered or repeating, but leaves the algebra of the fold to the developer. The Artex verifier can
   already prove that algebra for integer steps (section 6, proposal 2).
5. **Choosing machines, placement and cost across a cluster would not pay here now.** There is no
   deployed Artex system to measure, and that work rests on measurement.

## 2. What Artex already has

| idea | what corresponds |
|---|---|
| specification and program kept apart | `implement SPEC by FN using LEMMA` (ADR-0195): the compiler runs the fast function where a proved lemma says it equals the specification |
| untrusted search, small checker | ADR-0046; used by the passes `algebra`, `table`, `fuse` and by proof certificates (ADR-0162, ADR-0164) |
| optimize, and fall back when unsure | replay: run the fast version, and the original from the start if it gives up (ADR-0194, ADR-0199) |
| execution plans | loop fusion (ADR-0199), memo tables with an eviction rule (ADR-0205) |
| effects visible in types | effect rows and handlers; `std::host` with deterministic fakes (ADR-0191) |
| checking a design | `std::mc`, a bounded explicit-state model checker (ADR-0055) |
| semantics on several tiers | two evaluators and native code that must agree, compared by fuzzing |

What it lacks: any notion of a machine boundary, a message, a partial failure, a schema that changes
over time, or a cost other than run time.

## 3. The sources

### 3.1 Calculating compilers

[Meijer's thesis](https://repository.ubn.ru.nl/handle/2066/114054) (1992) [P] starts from a denotational
semantics, writes it as a fold, and splits it into a static part (the compiler) and a dynamic part (the
target machine) by equations. Its own preface says that machine help is needed. It also reports that
higher-order functions make the calculation hard, and that explicit induction with variables is often
easier than calculating without them.

[Bahr and Hutton](https://bahr.io/pubs/entries/calccomp.html) (2015) [P] make it routine. They state one
equation, `exec (comp e c) s = exec c (eval e : s)`, start an induction, and solve for the missing
definitions. The machine falls out of the proof, which Coq checks. Bahr's "Safety First" (2026) [P]
weakens equality so that code may do anything where the source is unsafe.

**For Artex.** That weakening is not available: here a death has a kind and a place, and is defined
behaviour. It fits only the resource deaths, stack and memory.

*Would pay:* for one new pass at a time, when the pass is a loop or fold transformation with a small
statement. The index join was done this way: the theorem came first and dictated the conditions
(section 5). *Would not pay:* deriving the existing back end. `llvm.ax` is far larger than any
calculated compiler, and its meaning rests on LLVM.

### 3.2 Hydro: optimizing distributed programs

[Hydro](https://hydro.run/research) is a Rust framework whose types say where a stream lives, whether its
order is known and whether elements may repeat. Laddad's
[dissertation](https://www2.eecs.berkeley.edu/Pubs/TechRpts/2025/EECS-2025-85.html) [P] gives the rules.
A fold over an unordered stream must commute, and one over a repeating stream must also be idempotent.
The text says it is up to the developer to ensure this. Its Paxos marks 15 places as unsafe.

[DistOptimize](https://arxiv.org/abs/2610.39017) [F] applies two rewrites to such programs: split an
operator chain over two machines, and partition a stream by key. Both are proved in Rocq on a dataflow
calculus. A profile gives costs and an integer linear program picks the plan. The authors report 1.5 to
4 times the throughput, and Paxos going from about 180,000 to 570,000 operations per second. Three limits
matter. Proofs compare final outputs of runs that end. Failures are argued about, not modelled. Latency
is not in the cost model, so one workload got three times slower. A bad estimate never breaks safety.

The [paper on local rewrites](https://arxiv.org/abs/2306.10585) [F] shows semi-naive evaluation appearing
from small rules in an e-graph. Shared sub-plans are left as an open problem, and no performance is reported.

**CALM** [A]: a problem has a consistent implementation without coordination exactly when it is
monotonic. It explains why order and repetition are the right things to put in types.
**Katara** [A] synthesizes replicated data types and checks them with an SMT solver.

**For Artex.** *Would pay:* order and repetition as facts about a fold, proved and not promised.
*Would not pay now:* the placement search. Its gain comes from measured networks and machines.

### 3.3 Query optimizers

**Volcano and Cascades** [A] keep a table of equivalent plans, search it top down with a cost bound, and
treat properties such as sort order as goals with their own operators. **Free Join** [A] unifies hash
joins and worst-case optimal joins, and builds its tries lazily from columns; the authors report a
geometric mean of 2.94 over binary hash joins. **Worst-case optimal joins** [A] matter for cyclic queries over three or
more relations.

Leis and others, ["How good are query optimizers, really?"](https://www.vldb.org/pvldb/vol9/p204-leis.pdf)
[P], report that most of their timeouts came from nested-loop joins picked because a size was guessed too
low. Turning such joins off removed all timeouts and slowed no query, because the possible gain of a
nested loop over a hash join is tiny.

**For Artex.** A user's nested loop *is* the nested-loop join that this advice says never to pick. *Would
pay:* one index, built from the real sizes, original order kept. *Would not pay yet:* a memo table of
plans. With two plans there is nothing to search. Joins over three lists in one loop nest are rare in ordinary
code (**guess**), so worst-case optimal joins come later, if at all. A query language inside Artex would change that.

### 3.4 Data structure synthesis

**RelC** [P] takes relations with functional dependencies and a description of a layout, checks that the
layout can hold the relation, generates the operations and lets an autotuner choose. **Cozy** [P]
synthesizes collections from a specification with bounded checking and a time budget of hours.
**Fiat** [A] refines specifications in Coq to code; the user picks the index, and each step is proved.

**For Artex.** They agree with the claim at the top, and show its price: a declared abstract relation.
*Would pay:* choosing the representation of a private index, as the prototype does. *Would not pay now:* replacing a user's
list by another structure. Lists here are shared, mutable, ordered and printable, so every operation in
the program would need to be seen. That is proposal 5, and it needs a declared abstract type first.

### 3.5 Incremental computation

**DBSP** [P] turns a query into one that maps changes to changes. Linear operators are their own
increment, a join needs state, and the rule composes. The authors proved the theory in Lean, in about
5,000 lines.

**For Artex.** The derivation is not the hard part. If `answer` is a fold, its step *is* the increment, so
the equation `step(answer(xs), x) == answer(xs + [x])` holds by definition, and there is nothing to
prove. The hard cases are deletions, joins and sorting, and there the statement is about the contents of
lists, which the verifier does not reason about. See proposal 4.

### 3.6 Refinement calculus, synthesis and constraint solving

The **refinement calculus** of Back, von Wright and Morgan [A] treats specifications and code as one
language, ordered by "every specification met by S is met by T". It is what `implement .. by` does in one step.
Here refinement must also keep deaths and effects, so a specification that is silent about deaths cannot
be implemented by a partial program. ADR-0195 already takes that position with its `when` clause.

**Synthesis** and **constraint solving** are ways to find a candidate. In this compiler they belong on the
untrusted side. An integer program is worth it when there are many interacting choices, as in
DistOptimize with 397 operators. The present passes make a handful of independent choices.

## 4. The rest of the brief, topic by topic

**Several paradigms in one program.** Relational: the index join and pipelines. Logic: unordered,
duplicate-free facts are the ORDER proposal; a Datalog library is possible, and nothing depends on it
yet. Functional reactive and incremental: DELTA. Concurrent: effects and `std::mc`. Differential:
`std::ad` exists. Probabilistic: replayed bodies (ADR-0193) run a handler more than once; no optimization
over distributions is proposed. The common ground is not one semantics but one obligation: each rewrite
states an equation between Artex programs, deaths and effects included. A denotational semantics for all
of them would be a research project, and the two evaluators already serve as the definition in practice.

**Deriving the physical structure from requirements.** It needs a declared workload, capabilities of
machines, and measured costs. Artex has none of them. Later, and only for a program whose parts are
already separated by effects.

**Partial failure and uncertainty.** `std::host` can already script a failing call. What is missing is a
systematic run over every place where a call can fail. That is a small extension of the fakes and of
`std::mc`, listed as proposal 6. A failure model inside the compiler would not pay: the compiler emits one process.

**Guarantees across a boundary.** ADR-0159 checks a value where it enters typed code. The analogue for a
system is a check at the wire, generated from the same types, with a named refusal. It can carry a proof
receipt but cannot carry trust: the other side may be an older version.

**Multi-objective optimization.** Within one process the visible objectives are time, memory and code
size. The index costs three words per element and is taken without asking. A set of plans that trade
these off has no consumer today. DistOptimize shows the danger: an objective that is not modelled gets worse.

**Evolution of deployed systems and state.** A [study of upgrade failures](https://yonglezh-purdue.github.io/files/sosp21-upgrade.pdf)
[A] collected 123 failures in 8 systems and found 20 new ones with a tester. The checkable obligation is
that the new reader accepts all that the old writer wrote, and that the old reader still copes while both run.
For types without refinements the first is a structural check. This is proposal 7.

**Checking guarantees against the running system.** Cirstea and others
[check logged traces against TLA+ specifications](https://arxiv.org/abs/2404.16075) [A]. They report a
divergence in every system they tried, and say that passing is not a proof. Artex already has the two
halves: a model in `std::mc` and a recorded sequence of effects. Joining them is proposal 6 too. A
profile is also such evidence, but it may decide only speed.

## 5. The claim, tested on one pass

The prototype is a small test of "a proof, then freedom". What it needed:

- **One theorem.** If a pass whose keys differ changes nothing, then visiting only the places in one hash
  chain gives the same state, output and death. `compiler/proofs/index_join.lean` proves it, together
  with the construction of the index, for any hash function and any loop body. Lean 4 checks it in seconds.
- **A checker for the hypothesis.** It evaluates the inner loop with the test false, and shows that every
  state variable comes out as it went in and that nothing can change a key.
- **Freedom after that.** The hash, the table layout and the thresholds were changed freely during the
  work. None of them can cause a wrong result, as long as equal keys get the same chain.

What the theorem did not cover is as useful. `get` on a Str did not die (it does since 2026-12-26, ADR-0128): it printed an error and answered
0. So "reading a key again" was not silent, and leaving a pass out lost a line of output. A test found
it, not the proof. The gap was between the program and its model. That is the general limit of the claim: a proof
frees the compiler only as far as the model of the language is right. Differential testing stays necessary.

## 6. Proposals, ranked

Each names what must be trusted, the smallest useful step and its test.

### 1. PLAN: nested loops with an equality test as an index join

*Why first.* It changes the growth rate of ordinary code, needs no new syntax or proof from the user, and
its fact is cheap to check. *Trusted:* the conditions and the code in `join.ax`, and a library of about 40 lines.
*First step:* done, in the prototype. *Next:* loops that end early (`find` and `lookup` with `return` or
`break`), an equality that is not the first test, a start other than 0, `filter` inside `flat_map`, and
an inner loop under an `if`. *Test:* results, output and deaths with the pass on and off on three tiers.

### 2. ORDER: folds that may see messages in any order, or twice

*Why.* It closes the gap that Hydro leaves to its developers, with a verifier that exists. I ran five
kinds of step through `ax verify`:

| step | any order | twice |
|---|---|---|
| keep the largest | proved, by Z3 only | proved, natively |
| keep the last one | not proved (false) | proved, natively |
| sum of non-negative numbers | proved, natively | not proved (false) |
| sum capped at 100, non-negative | proved, by Z3 only | not tried |
| the same with negative numbers | not proved (false) | not tried |

The answers are right, but a false law is reported as undecided, with no counterexample. *A trap:* the proofs are
over unbounded integers. A sum of mixed signs can overflow in one order and not in another, so a second
lemma must bound the state. *Trusted:* the two law statements and the verifier. *First step:* a library
function `fold_any(xs, z, step)` that is accepted only with a proved commutation lemma, and in tests runs
the step on shuffled and repeated input. No syntax is needed. *Then:* `std::mc` may treat deliveries of
commuting messages as one, which shrinks the state space. *Test:* false laws must be refused, and each accepted fold must
agree over all orders of small inputs. *Limit:* integer and Bool state only, until the verifier knows about dicts.

### 3. CALCULATE: a mechanized theorem for each pass

*Why.* It cost one file here and it dictated the conditions of the pass. *Trusted:* Lean, and the match
between the model and the code, which is read by people. *First step:* done for the index join. *Next:*
replay (ADR-0199): "a pure prefix, then the original from the start" is one short theorem used by two
passes. *Test:* the oracle script checks the files, and a planted wrong hypothesis must fail. *Not
proposed:* calculating an existing large pass.

### 4. DELTA: keep an answer up to date

*Why not higher.* For a fold it is trivial, and for the rest the proof needs list contents. *Trusted:* one
lemma per operator, proved once in Lean. *First step:* a library of a few maintained views (count and sum per key, and a join) with
`insert` and `delete`, each with the law `answer(change(xs, d)) == update(answer(xs), d)`
tested against the batch version. *Then:* a pass that recognizes a batch computation repeated in a loop
after a `push`. *Test:* random change sequences against recomputation.

### 5. LAYOUT: a declared relation with a chosen representation

A module offers `insert`, `remove` and `query` over an abstract relation, and the compiler picks lists,
dicts or indexes from the queries it sees. This is RelC, and the full form of the claim at the top. *Trusted:* one
abstraction function per layout. *First step:* a library type with two layouts and an `implement` lemma per operation. *Test:* both
layouts against a list. Blocked on the verifier: it cannot state what a dict contains.

### 6. TRACE: failures and traces against the model

*Trusted:* nothing new, since it only finds faults. *First step:* run a program under the fakes of `std::host` once for each host call, with that call failing, and
report the runs that die without a name. *Then:* check a recorded trace against a `std::mc` model.
*Test:* a program with a planted unhandled failure. Useful, but it is a testing tool and not an optimization.

### 7. EVOLVE: old data against new types

*First step:* a command that compares two versions of a struct or enum used with `std::wire` or
`std::json`, and lists values that the old writer can produce and the new reader refuses. *Trusted:* the
comparison. *Test:* generate values of the old type and read them with the new one. It waits for a user with stored data.

## 7. What sounds good but would not pay here

- **Placement by integer programming**: nothing to measure yet, and only a few choices per program.
- **A cost model for joins**: the sizes are known when the choice is made. Two fixed limits were enough.
- **Sorting the lists and merging**: it loses the original order, or needs a second sort. The chain keeps it.
- **An e-graph of query plans**: with one join per loop nest there is no phase order to avoid.
- **One proof of the whole program as input**: no source read here works that way. All use local facts.
- **Skew bisimilarity for deaths**: it would let the compiler change them, which the house rule forbids.

## 8. How much was read

- *Body read:* DistOptimize; the paper on local rewrites.
- *In part:* Laddad's dissertation (three sections and the contents); Meijer's thesis (preface, most of chapter
  1, six later pages, read as images because the text layer is damaged); Bahr and Hutton 2015 and Bahr
  2026 (about nine pages each); Leis and others (the passage on nested loops); RelC (four pages); Cozy
  (introduction and searches); DBSP (introduction and list of theorems).
- *Abstract, introduction or excerpt only:* Volcano, Cascades, Free Join, the survey of worst-case optimal
  joins, CALM, Katara, Fiat, the query-rewrite paper, other papers on the Hydro page, the refinement
  calculus, the upgrade study, trace validation.
- *Not read:* Bahr and Hutton on concurrency and on register machines, the original PLDI papers on RelC
  and Cozy, and anything on multi-objective optimization or schema change beyond what is cited.
