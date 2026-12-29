# Can Artex prove itself?

2026-12-29, bead `artex-9m8j`. A sibling study, `docs/design/proved-compiler-2026-12-29.md`, covers proving
the compiler and the Lean-like and Quint-like abilities. This one covers self-reference and trust.
Demonstrations: `compiler/proofs/selfproof/`.

## The short answer

**Is there a funny workaround where a system proves itself by not being able to? Yes, several.**

- **It can prove its own limit.** Arithmetic proves, about itself: "if I am free of contradiction, then I
  cannot prove that I am free of contradiction." This is Gödel's second theorem, proved inside the system.
- **"Undecidable, therefore true."** This is probably the one you were trying to remember. Goldbach's
  conjecture says every even number above 2 is a sum of two primes. If it were false, some even number
  would break it, and simple checking would show that. So if you prove that arithmetic can never refute
  Goldbach, no such number exists, and you have proved Goldbach. The catch: arithmetic cannot make that
  argument about itself. The proof of "undecidable" must come from a stronger system.
- **"I can prove every case, but not all cases."** For each number N, arithmetic proves "I have no
  contradiction shorter than N". It even proves "for each N, I can prove that". It does not prove "for all N,
  there is none".
- **The cheat.** Change the question. Say a proof counts only if no shorter proof of the opposite exists.
  With that definition arithmetic does prove "I never prove false". It is true and useless: the system has
  promised to look away.

**What this means for Artex.** Artex cannot give itself a clean bill of health, and neither can Lean. It can
do three useful things. It can prove that its checker *program* follows the written rules. It can have Lean,
a stronger system, prove that the *rules* are sound. And it can print exactly what is still being trusted.
That does not end in "nothing is assumed". It ends in a short list that a sceptic can check.

## 1. Corrections to what was said earlier

| Claim | Verdict |
|---|---|
| A system proves "if I am consistent, I cannot prove it" | Right, for systems with enough arithmetic and the ordinary definition of "provable". With odd definitions it fails (the cheat above). |
| Undecidable proves true, for Goldbach | Right, and only "cannot be *refuted*" is needed. Name both systems: if system S proves that arithmetic never refutes Goldbach, then S itself proves Goldbach. A consistent system can never prove that *it* fails to prove something, so S cannot be arithmetic. It does not work for twin primes: no single check refutes "infinitely many". |
| Löb resembles Curry's paradox | Right. Curry: "if this sentence is *true*, then P". Löb: "if this sentence is *provable*, then P". The first breaks logic; the second is a theorem. |
| HOL Light proved its own core consistent with one extra assumption | Half of it. Harrison has two results: full HOL is consistent, given one extra axiom; and HOL *without the axiom of infinity* is consistent, with *no* extra axiom. Both concern a model of the kernel without its definition rules. Later work added those. |
| Arithmetic proves "no contradiction shorter than N" for each N | Right, and with no "if": were there a contradiction, arithmetic would prove everything, this included. |
| Willard's systems prove their own consistency | Loose. The statement "I am consistent" is *added as an axiom*, so its proof is one line. The achievement is showing, from outside, that adding it does no harm. The price is steep: multiplication may not be assumed to always give a result. |
| "Lean with a slightly stronger assumption" proves Artex's rules sound | Wrong in emphasis. Lean needs an *extra* assumption only if Artex's logic is as strong as Lean's. For a weaker logic, plain Lean should be enough. This is a design choice for us (section 3). |
| `ax verify` can state its own limit as a theorem | Not today. It needs sentences and proofs as data and a hard proof about them. What we have now is the abstract theorem, in Lean. |

## 2. What is known

"Mechanised" means a proof assistant checked it. "Argued" means it is on paper or a point of view.

**The limits**

- *Gödel's second theorem.* Mechanised by [Paulson](https://arxiv.org/abs/2104.13792) in Isabelle, for a theory of
  finite sets; he calls it the first mechanised proof. [O'Connor](https://arxiv.org/abs/cs/0505034) did the first
  theorem in Coq, in Rosser's form. In Lean 4,
  [Saitou and Noguchi](https://arxiv.org/abs/2609.13780) prove both theorems entirely within arithmetic, with
  no gaps, and also Solovay's theorem. They report that O'Connor's second-theorem work takes several facts as axioms.
- *Rosser's trick.* It weakens the assumption of the first theorem to plain consistency. The same trick gives the
  cheat above ([Stanford Encyclopedia](https://plato.stanford.edu/entries/goedel-incompleteness/)).
  [Feferman](https://eudml.org/doc/213578) (1960) found another cheat: an odd but accurate description of
  arithmetic's axioms for which it proves "consistent". He
  [describes it here](https://math.stanford.edu/~feferman/papers/philmathfive.pdf).
- *Löb and the logic GL.* Löb (1955): if a system proves "if P is provable then P", it already proves P. Solovay:
  the short modal logic GL captures *everything* arithmetic can prove about "provable" in general
  ([overview](https://plato.stanford.edu/entries/logic-provability/)). The tie to Curry is
  [historical too](https://plato.stanford.edu/entries/curry-paradox/): the referee of Löb's paper saw the paradox in it.
- *Undecidable, therefore true.* A textbook argument;
  [Aaronson](https://www.scottaaronson.com/papers/indep.pdf) states it for Goldbach. It is often credited to
  Kreisel. I found no primary source for that, so treat the name as folklore.

**Ways around**

- *Climbing.* Add "I am consistent" as an axiom, get a stronger system, repeat. Turing and
  [Feferman](https://math.stanford.edu/~feferman/papers/turing.pdf) studied this. With a strong enough step, every
  true statement of arithmetic is reached, but only by smuggling the answers into how the climb is described.
- *Short proofs of bounded consistency.* "No contradiction shorter than N" has proofs of size polynomial in N, for
  arithmetic and set theory too ([Pudlák](https://users.math.cas.cz/~pudlak/inco.pdf), citing his 1986 paper).
- *Artemov.* The case-by-case fact above is mechanical. [Artemov](https://arxiv.org/abs/2611.31591) argues that it is
  what Hilbert *meant* by consistency, so arithmetic does prove its consistency. The mathematics is not in
  dispute; the reading is. The usual objection: a system with a contradiction would prove the same thing, so
  it reassures nobody who doubts the system. He answers that the content lies in the method, not in the bare fact.
- *Willard.* See the table. [His survey](https://arxiv.org/abs/1108.6330) says "an axiomatic declaration of
  self-consistency". A prover needs multiplication, so this is not for us.
- *Trusting successors.* [Yudkowsky and Herreshoff](https://intelligence.org/files/TilingAgents.pdf): a system cannot
  prove "whatever my equally strong successor proves is true". Their ways round have costs, such as each
  successor being weaker. A preprint, about idealised agents. Section 3 shows why it does not stop us.

**Provers that check provers**

| Work | What is proved | What it rests on |
|---|---|---|
| [Harrison](https://www.cl.cam.ac.uk/~jrh13/papers/holhol.pdf), HOL Light in itself, 2006 | the two results in section 1, for a detailed model of the kernel | HOL Light; for full HOL, one axiom: a set larger than any that HOL can build |
| [Kumar and others](https://www.cl.cam.ac.uk/~mom22/jarhol.pdf), 2016 | the same with definitions, and a kernel in CakeML | HOL4; for full HOL, an assumed universe of sets, written into the theorem |
| [Candle](https://cakeml.org/itp22-candle.pdf), 2022 | every fact the *running machine code* exports is valid | as above, plus the machine model and loading the program correctly |
| [MetaCoq](https://arxiv.org/abs/2107.07670), now MetaRocq | a type checker for Coq, in Coq, follows the rules | an *axiom* that evaluation always ends; it also covers the termination ("guard") checker |
| [Lean4Lean](https://arxiv.org/abs/2403.14064) | parts of a Lean checker follow Lean's rules | unproved properties of the rules, named as conjectures. Inductive types were the big gap; an [open or recent patch](https://github.com/digama0/lean4lean/pull/53) claims to close it. I did not check its state |
| [Milawa](https://www.cse.chalmers.se/~myreen/2015-jar-milawa.pdf) | ten ever faster checkers, each accepted by the one before; then, in HOL4, the whole thing down to machine code | HOL4, a stronger logic; some input/output calls; the hardware |

**A warning from this year.** In August 2026 a hunt found several ways to make Lean's own kernel accept a proof
of False ([first report](https://leodemoura.github.io/blog/2026-8-1-postmortem-for-kernel-soundness-bug-14576/),
[second](https://leodemoura.github.io/blog/2026-8-24-postmortem-for-the-kernel-soundness-bug-hunt/)). The logic was
fine; the program was not. The first bug also hit Lean4Lean, because it had copied that part of the
design. Two further bugs were in the runtime, below any kernel: a counter that overflowed and a faulty number
library. A verified kernel does not help there. An independent one, on another runtime, does.

**The compiler half**

- Thompson's "trusting trust": a compiler binary can carry a trick that its source does not show, and pass it on
  whenever it compiles itself. Artex's fixpoint check (gen2 equals gen3) cannot see this.
- [Wheeler](https://dwheeler.com/trusting-trust/): compile the compiler's source with a second, unrelated compiler,
  then compile it again with the result. If the final binary is identical, the binary matches the source. He proved
  this from stated assumptions, one being that the second compiler does not share the trick. The
  [Camlboot](https://arxiv.org/abs/2202.09231) authors did it for OCaml.
- It shows that binary and source *match*, not that the source is right.
- The strongest answer is [CakeML](https://cakeml.org/popl14.pdf): the compiler is run on itself *inside* the
  prover, so the binary comes with a theorem.

## 3. How should Artex earn trust?

**The trick that makes a chain possible.** Löb forbids "whatever the new checker accepts is *true*". It does not
forbid "whatever the new checker accepts, *the old one could also have proved*". Milawa uses the second. It adds
speed, never strength. `level2_faithful` in our demonstration is one link of such a chain.

| | (a) small kernel plus independent kernels | (b) verified kernel, rules proved sound in Lean | (c) chain of checkers | (d) limited reflection |
|---|---|---|---|---|
| Idea | people read it; a second program re-checks | Artex: "the code follows the rules". Lean: "the rules are sound" | each faster checker is accepted by the last | the system may use "this checker said yes" as a proof step |
| **Still assumed** | the rules are sound, and the kernels do not share a mistake | Lean is right, the rules in Lean are the rules in Artex, and the compiler and machine run the kernel faithfully | all that the first checker assumes, plus correct swapping at run time | if the step is *proved* for a small language: nothing new; if it is "all I prove is true": a strictly stronger logic |
| Kernel changes | re-read; update the second kernel | redo the code proof; redo the Lean proof only if the rules changed | redo from the changed link up; new *axioms* can never enter this way | redo the proof of each step |
| Compiler's part | large, but halved by a second kernel on another runtime | all of it, until the compiler is proved | grows: more code runs as trusted code | grows with each step run as code |
| Cost | low | high | high; worth it only if checking is slow | low per step |

**Two traps in (b).** If Artex's kernel has a bug, that bug can also accept a wrong proof that the kernel is
correct. And the kernel that checks the compiler's proof was itself compiled by that compiler. Both loops are
broken the same way: a second kernel, on another runtime, checks those two proofs.

### Recommendation: (a) now, (b) as the goal, (c) only when speed demands it

1. **Write the rules once, in Lean**, as a definition of "this is a valid proof". Prove them sound there.
2. **Write a plain checker in Lean next to it** and prove that it follows the rules. This is the second kernel. It
   runs on Lean's runtime, so it shares neither our compiler nor our runtime. `Checker.lean` is the toy version.
   It also fits ADR-0164: Lean as judge, never needed for a verdict.
3. **Write Artex's own kernel in Artex**, small, with no `Dyn`. Run both on every proof in our gates; a
   disagreement is an error.
4. **Then prove in Artex that the Artex kernel follows the rules**, and check that proof with both kernels.
5. **Tactics and solvers stay untrusted.** They produce proofs; the kernel checks them, as `cert.ax` does for
   `lia.ax` today. Add a link of kind (c) only for a checking step that has been *measured* as too slow.
6. **Never add** "everything I prove is true" as a rule.

**How strong should the logic be?** The strength of the logic decides what Lean can prove about it.
Lean's logic matches set theory with, for each n, n very large "universes"
([Carneiro](https://github.com/digama0/lean-type-theory/releases/tag/v1.0), on paper, for Lean 3;
[a 2026 refinement](https://arxiv.org/abs/2610.30433)).

- *Higher-order logic, like HOL*: Lean should prove it sound with no added axiom. The method is known; it has been
  mechanised [in other provers](https://arxiv.org/abs/2611.17884).
- *Dependent types with a fixed, small number of universes*: Lean should still manage in principle, with no added
  axiom. This is argued, not mechanised, and it is a large job.
- *Lean's full logic, universes without limit*: Lean cannot prove it sound, by Gödel. An extra axiom is needed.

I recommend the middle one. It gives most of what people use Lean for and keeps the soundness proof possible.

**One danger is specific to Artex.** `Dyn` allows unlimited recursion, and unlimited recursion in a logic *is* Curry's
paradox: `curry` in `Loeb.lean` proves anything from it. Proof code must be total, and `Dyn` must not reach
propositions. `ax` already guards one door. I tried `lemma loeb(n: i64) where 1 == 0 { loeb(n) }`, a proof that
relies on itself. It is refused for lack of a `decreases` measure (`AX0034`), and with `decreases n` the measure is
refuted.

### The final trusted base

After steps 1 to 4 a sceptic has to accept these, and can check each:

1. **The statement.** The theorem says what you think it says. Read it. No tool helps here.
2. **The translation** from Artex source to the statement the kernel sees. Today that is `verify.ax`.
3. **The axioms** the theorem uses. A command prints them (section 4).
4. **The written rules**, a few pages of Lean, and that both kernels implement *these* rules.
5. **Lean**: its logic is consistent and its checkers accepted our soundness proof correctly. Several independent
   checkers now ship with Lean, so run more than one.
6. **That our two kernels are not wrong together** on the same proof. Different language, compiler and runtime.
7. **For running programs, not for theorems:** the compiler, the runtime and the seed binary, until the compiler
   is proved. Then only the machine model and the loading of the binary.
8. **The operating system and the hardware.**

The seed is the weakest entry now: 538,750 lines of generated code that nobody reads. Wheeler's method needs a second
compiler. The old Rust one would have served, but its source is not in the first published commit. Our two back
ends do not count, because they share one front end.

## 4. Feature or joke?

| Idea | Verdict |
|---|---|
| **Print what a proof rests on** | **Feature. Build first.** Most of it exists: `ax verify --receipt` writes, for each obligation, the assumptions it rests on, followed through its lemmas. Missing: asking for one theorem by name, and, once there is a kernel, its axioms and which kernels agreed. Cheap, and every other step needs it. |
| **Search for short proofs of False** | **Feature, as a test of the kernel.** In `Checker.lean` it finds a planted bug among 210 proofs. It finds shallow bugs only. This year's Lean bugs needed odd type declarations, so also keep a collection of known paradoxes that must be refused, and plant bugs to test the tests. It is evidence, never proof. |
| **Löb-style recursion** | **Feature, later.** Read "provable" as "true at every earlier step", and Löb's theorem becomes: *if being fine until now makes you fine now, you are always fine.* That is the proof rule for "this server never does X" (`now_of_before`). In types it lets a program produce an endless stream but never hang before the next item ([Nakano](https://www.researchgate.net/publication/3854911_A_Modality_for_Recursion), [Atkey and McBride](https://dl.acm.org/doi/10.1145/2500365.2500597)). Start with the proof rule for state machines; the types can wait. It covers "never bad", not "eventually good". |
| **Undecidable, therefore true** | **Joke**, and dangerous if taken as a rule. `UNDECIDED` from `ax verify` means the solver gave up. It says nothing about truth. The useful remainder is what we have: search for a counterexample. |
| **"I cannot prove myself" as a built-in theorem** | **Joke, but a good one** for the manual. A real version for our own logic is a research project. [One exists for Lean's rules](https://github.com/typhdotcom/incomplete), by its own account machine-assisted and unaudited. |
| **The Rosser cheat, or "I am consistent" as an axiom** | **Jokes.** They would let us print "Artex proves Artex consistent". It would be true and mislead everyone. |

## 5. The demonstration

```sh
lean compiler/proofs/selfproof/Loeb.lean       # Lean 4.33.1 or later, nothing else needed
lean compiler/proofs/selfproof/Checker.lean
ax run compiler/proofs/selfproof/checker.ax
```

**`Loeb.lean`. Assumed**, as fields of a structure: a set of provable sentences closed under modus ponens and two
logical axioms; a sentence "a is provable"; three laws for it (the system can check its own proofs, knows modus ponens,
and knows that it can check its own proofs); and self-reference. Two theorems also assume classical logic, as a
visible hypothesis. For a real system these laws are the hard part, and they are *not* proved here.

**Proved** from them: Löb's theorem; Gödel's second theorem; both again *inside* the system; "if I do not refute g,
then g" for Goldbach-like g; that a consistent system never proves "I do not prove x", for any x; and Curry's paradox
beside Löb. `clock` is a consistent example, so the assumptions do not contradict each other. (It
is a toy about moments in time, not arithmetic.)

**`Checker.lean`. Assumed:** Lean. **Proved:** a small checker for "if-then" and "false" accepts only true sentences,
so never False; and a second, faster checker accepts nothing new. The bug search is a test, run by Lean's evaluator.
Gödel does not object, because Lean is far stronger than this logic.

**`checker.ax`** is the same checker as an Artex program. It runs. Nothing is proved about it: `ax verify` cannot yet
state its soundness. That gap is a fair measure of what the new kernel has to add.

**Axioms**, from `#print axioms`: every theorem in `Loeb.lean` uses none, except `clock_consistent`
(`Classical.choice`). Those in `Checker.lean` use `propext` and `Classical.choice`. All are standard in Lean; there is
no `sorry` and no new axiom. Checked with Lean 4.33.1 and 4.37.1, with Lean's `leanchecker`, and with the independent
checker `nanoda`, which re-checked all the listed theorems without error.

## 6. How far this was checked

Read in part, in the original: Harrison, Kumar and others, Milawa, Candle, Lean4Lean, MetaCoq, Paulson, O'Connor, Saitou
and Noguchi, Pudlák, Artemov, Willard, Yudkowsky and Herreshoff, Aaronson, Camlboot. Known only through summaries or
search results: Wheeler's proofs, CakeML's bootstrap, Nakano, Atkey and McBride, Carneiro's thesis, Feferman's 1960 and
1962 papers, Löb, Solovay, and both Lean bug reports. The statements about what Lean *should* prove for a weaker Artex
logic are my inference from the sources.
