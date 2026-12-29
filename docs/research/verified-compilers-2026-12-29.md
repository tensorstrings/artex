# Proved compilers, provers and model checkers: what exists

Written 2026-12-29 for bead `artex-a85m`. The plan that follows from it is
[proved-compiler-2026-12-29.md](../design/proved-compiler-2026-12-29.md); the plan for proofs and models inside
Artex is [proof-and-models-in-artex-2026-12-29.md](../design/proof-and-models-in-artex-2026-12-29.md).

**How to read the marks.** **[R]** the text of the source was opened for this study and the number is in it.
**[S]** only an abstract or a search extract was seen; check the source before you rely on the number. **[?]**
looked for and not found, or from memory. A number is what the authors report unless it says otherwise.
"Lines" are not comparable between provers.

## 1. The short version

1. **A compiler can be proved from end to end.** CompCert, CakeML and Jasmin show it. The usual price was person-years.
2. **"Proved" never covered everything.** CompCert's register allocator is not proved: a proved checker looks at each
   result. Preprocessing, assembling and linking are outside its theorem. Random testing found bugs only in the
   parts without proof.
3. **Checking each compile is far cheaper than proving the pass.** The one measured comparison says about ten times.
4. **The price of proof labour fell in 2026.** Several verified compilers or large ports were made in weeks by one
   expert with coding agents. The price of *stating the right theorem* did not fall. The common failure is a
   statement that quietly says less.
5. **No proved compiler was found for a language like Artex**: with multi-shot effect handlers, or with gradual
   typing. For those two, there is theory and no end-to-end example.
6. **Prover kernels break in the same place**: inductive types and their universes. Small logics have had far fewer
   reported soundness bugs, though they were also attacked less.
7. **Models and code drift apart.** Every trace-checking study we read found that the first model did not match the program.

## 2. The table

| System | What is proved | What is trusted | Size and effort | Speed of the code or check | Bugs found later |
|---|---|---|---|---|---|
| [CompCert](https://compcert.org/man/manual001.html) [R] | 15 passes from C to assembly keep the meaning | Rocq, C semantics, elaboration, preprocessor, assembler, linker | [42,000 lines, about 3 person-years](https://xavierleroy.org/publi/compcert-CACM.pdf) in 2009 [R]; later [100,000 lines, 6 person-years](https://www.absint.com/compcert/mtu_compcert_erts_2018.pdf) [S] | 7% slower than gcc -O1, 12% than -O2 (2009) [R] | [Csmith](https://users.cs.utah.edu/~regehr/papers/pldi11-preprint.pdf) [R]: none in the proved middle, six in unproved front-end parts |
| [CakeML](https://cakeml.org/) [R] | parser, type inference, all passes, GC, to machine code for 6 targets | HOL4, the machine models | [about 100,000 lines](https://kar.kent.ac.uk/71304/1/paper.pdf) [R]; person-years [?] | in-logic bootstrap listed at about 9 hours [R] | none found by us [?] |
| [Milawa on Jitawa](https://www.cse.chalmers.se/~myreen/2015-jar-milawa.pdf) [R] | a prover's kernel and its Lisp runtime, to machine code | HOL4, 200 lines of C | kernel about 1,700–2,000 lines of Lisp, runtime about 8,000 lines of machine code | – | [?] |
| [Candle](https://cakeml.org/itp22-candle.pdf) [R] | HOL Light's kernel, to machine code, using CakeML | HOL4, machine model, an assumed universe of sets | builds on CakeML | – | [?] |
| [CertiRocq](https://zoep.github.io/blog/2026/12/04/certirocq-verified-compiler/) (Dec 2026) [R] | all passes from Rocq to C, joined to CompCert | the GC's specification; programs terminate, first-order data at the border | [?] | 0.82 to 1.28 times OCaml's time | 3 of 8 new optimisations were wrong as written; the proof found them |
| [Bedrock2](https://arxiv.org/pdf/2504.15550) [S] | small C-like language to RISC-V | Rocq, machine model | about 11,200 lines for six phases; adding constant-time took 684 hours | – | – |
| [Jasmin](https://acmccs.github.io/papers/p1807-almeidaA.pdf) [S] | crypto language to assembly | Rocq, x86 model | about 25,000 lines, 5,000 trusted; register allocation *checked* per compile | near hand-written assembly | [?] |
| [Pilsner](https://people.mpi-sws.org/~viktor/papers/pilsner.pdf) [R] | ML-like language, modules compiled by different compilers | Rocq | over 55,000 lines, several person-years | – | – |
| [CompCertO, extended](https://arxiv.org/pdf/2302.12990) [S] | open modules and C++-like calls | as CompCert | 18,300 lines, 7 person-months | – | – |
| [Vellvm](https://dl.acm.org/doi/10.1145/3473572) [S] | a meaning for much of LLVM IR; some passes | Rocq; no compiler below | [?] | – | – |
| [Verasco](https://dl.acm.org/doi/pdf/10.1145/2676726.2676966) [S] | a static analyser that never misses an error it claims to exclude | as CompCert | about 34,000 lines of Coq, half code, half proof, and 6,000 lines of OCaml whose results are checked | – | – |
| [Cogent](https://dl.acm.org/doi/pdf/10.1145/2980024.2872404) [S] | every compile comes with its own proof | Isabelle, C semantics | 1,350 lines of source needed about 13,000 of proof, 9.25 person-months | – | – |
| [seL4](https://www.cs.columbia.edu/~junfeng/09fa-e6998/papers/sel4.pdf) [S] | a kernel's C code follows its model | Isabelle, compiler, hardware, some assembly | 200,000 lines, about 20 person-years | – | – |
| [seL4 binary check](https://www.cse.chalmers.se/~myreen/pldi13.pdf) [R] | gcc's output for that C code follows the C | the machine model, SMT solvers, HOL4 and Isabelle | 9,500 lines of C, 11,736 instructions | 98% of functions at -O2 | – |
| [Alive2](https://users.cs.utah.edu/~regehr/alive2-pldi21.pdf) [S] | nothing once and for all: one LLVM rewrite at a time, loops to a bound | Z3, its own LLVM model | – | – | it found 47 LLVM bugs |
| [Cranelift: Crocus and Arrival](https://cs.wellesley.edu/~avh/scaling-isa-preprint.pdf) [R] | instruction selection rules, by SMT | solver, models | 10,807 paths | 11 minutes for all | Arrival found an `sdiv` overflow bug that Crocus had missed |
| [Jitterbug](https://www.usenix.org/system/files/osdi20-nelson.pdf) [R] | eBPF JITs, instruction by instruction | Rosette and Z3, 1,492 lines of Lean theory | – | – | 16 unknown bugs in five Linux JITs |
| [SafeJIT](https://arxiv.org/html/2611.28436v1) (Nov 2026) [R] | a JIT never gets stuck on any input: safety, *not* that the answer is right | Lean, machine model | 6,500 lines of C, about 485,000 lines of Lean; first target 4 weeks, second 9 days, one researcher with agents | – | – |
| [Axon](https://arxiv.org/html/2605.01660v1) (2026) [R] | small Fortran-like language to ARM64; optimisations by checked certificates | Lean, machine model | 38,188 lines, 4 of 5 proof; 34 days, one supervisor with an agent | 2.18 times slower than gfortran -O2 | testing found the common bugs, proof the rare ones |

Named in the task and not studied: Œuf, Vale, HACL\* and KaRaMeL, WasmCert. We saw titles and descriptions only.
The Lean 4 compiler itself is not verified; there are third-party projects that report partial work
([lean-in-lean](https://github.com/EF-Code/lean-in-lean), [lean-native](https://github.com/lfglabs-dev/lean-native)) [S].

### How they lived with change

- **seL4** [S]: a new feature took 1.5 to 2 person-years, a third of the effort for the first version. A small but
  cross-cutting change touched under 5% of the code and 17% of the proof effort.
- **CompCert** kept its shape: many small passes, each with its own small language and its own proof, 1,500 to 3,000
  lines each [R]. A pass can be replaced without touching the others.
- **CakeML** has 8 languages between source and machine now, and had [12 in 2019](https://kar.kent.ac.uk/71304/1/paper.pdf) [R].
- **Axon** [R]: the proofs always trailed the code. That was the authors' choice of order, not an accident.
- We found **no measured result** on how well agents keep proofs alive while the code changes for years [?].

## 3. Methods

| Method | What you get | What it costs | Fits Artex for |
|---|---|---|---|
| Small-step semantics | the finest view: threads, I/O, endless runs | most proof work | concurrency, later |
| **Functional big-step with a clock** ([Owens and others](https://www.cse.chalmers.se/~myreen/esop16.pdf) [S]) | an interpreter in the logic: you can *run* it as a test oracle, and endless runs come for free | cannot show interleaving | **the core. Used in our first piece** |
| Interaction trees (Vellvm) | effects as data, endless runs | needs coinduction, awkward in Lean | the outside world, maybe |
| Logical relations ([overview for handlers](https://iris-project.org/pdfs/2026-popl-blaze.pdf) [S]) | equality of programs with closures and handlers | heavy theory | the meaning of `T` against `Dyn`; proofs about replay |
| Simulation, pass by pass | the CompCert way | one proof for each pass | each step from core to words |
| Separation logic | reasoning about memory | heavy | the collector, regions, raw memory |
| **Translation validation, credible compilation** | each compile is checked; the pass can change freely | compile time; a check can refuse correct code | **own.ax, optimisers** |
| Proof-carrying code | the binary carries its proof | large proofs | packages, much later |
| Equality saturation with proofs | rewrites with a certificate | unproven for us | `algebra`, maybe |
| SMT per rewrite (Alive2, Crocus) | many small rules checked fast | trusts the solver and the model; no loops | the instruction runs |
| Differential testing against an executable meaning | finds bugs the first day | shows no absence | **now** |
| Bounded exhaustive checking | every program up to a size | small sizes only | the same |

**The measurement that decides between checking and proving.** [Rinard 2026](https://arxiv.org/pdf/2605.08927) [R] had
a coding agent write three optimisations twice, once with a checked certificate and once with a full proof:

| | Certificates: optimisation, then checker proof | Full proof |
|---|---|---|
| Unreachable code | 0.3 h, then 1.35 h; 151 lines of proof | 6.0 h; 4,348 lines |
| Constant propagation | 1.2 h, then 0.3 h; 81 lines | 9.7 h; 6,131 lines |
| Sessions | 1 to 4 | 8 to 15 |

He says "roughly an order of magnitude". The fully proved versions were also slower, because the agent picked simple
algorithms that were easy to prove. On the other side, checking the certificate took longer than the optimisation
itself. The checker had been proved beforehand; that cost is not in these rows. It is one author, one language
and three simple passes.

**Checking a register allocator** ([Rideau and Leroy](https://xavierleroy.org/publi/validation-regalloc.pdf) [S]): a
validator of about 350 lines with 900 lines of proof, against over 10,000 lines for proving the allocator. It made
allocation about 20% slower. CompCert uses this today.

**Executable meanings used as test oracles.** Wasm's specification is written in
[SpecTec](https://webassembly.org/news/2025-03-27-spectec/) [S], which produces the prose and prover definitions.
A proved Wasm interpreter, [WasmRef](https://pldi23.sigplan.org/details/pldi-2023-pldi/5/) [S], runs as a fuzzing oracle
for Wasmtime. K gave C a meaning that passed
[770 of 776](https://fsl.cs.illinois.edu/publications/ellison-rosu-2012-popl.pdf) gcc torture tests [S].

**LLVM with proofs from a language model**: [Trivet](https://arxiv.org/html/2609.19583v1) [R] proved 74 of 74 valid
rewrites and refuted 73 of 74 invalid ones, at a mean of 1.47 dollars. Integers only, no memory, no floats, no loops.

## 4. What matters for a language like Artex

| Artex has | What others have done | Gap |
|---|---|---|
| **Effect handlers, resumed many times** | Logics and calculi: [Blaze](https://iris-project.org/pdfs/2026-popl-blaze.pdf) (POPL 2026) [S]. [Handling JAX](https://arxiv.org/html/2611.03918) [R] removes handlers at compile time in Lean, without recursion or first-class functions | **No proved compiler with multi-shot handlers was found.** |
| **Replay** (run the body again from the start) | [Koppel and others](https://arxiv.org/pdf/1710.10385) (2018) [S]: "thermometer continuations", with a paper sketch for nondeterminism. The repeated code must have no other effects | No machine-checked proof found. Artex repeats side effects by documented choice (ADR-0252), so the theorem must say so. |
| **Closures** | CakeML, CertiRocq, Pilsner: well understood | none |
| **Tagged integers that trap** | CakeML has tagged words. LLVM-level tools check `sdiv` and overflow | none: done in our first piece |
| **IEEE floats** | CompCert models them with Flocq [?] | Lean has no standard float library in its core; use the raw 64 bits and treat operations as given |
| **GC and arenas** | [CakeML's generational GC](https://cakeml.org/itp17.pdf) is proved [S]; CertiRocq assumes its GC | A *conservative* collector, like ours, was not found proved anywhere [?] |
| **Gradual types and casts** | cast calculi [in Agda](https://arxiv.org/pdf/2001.11560) [S] and [later work](https://arxiv.org/pdf/2412.03125) [S] on the gradual guarantee | No proved compiler for a gradual language found |
| **Usage grades** | Idris 2's core has them in its theory; Affect (POPL 2025) treats handlers with one-shot types [S] | our mix is ours alone |
| **Self-hosting** | CakeML runs its compiler on itself *inside* HOL4, so the binary has a theorem | that needs the meaning of the whole implementation language in the prover first |

**Trusting trust.** A fixpoint shows that a compiler reproduces itself. It cannot show that a trick is absent. CakeML
closes the gap by computing in the logic; Wheeler's method closes most of it with a second compiler. The details are
in the self-reference study, `self-proof-2026-12-29.md` (branch `self-proof`).

## 5. Language models and proofs: shown, not claimed

| Work | Shown | Limits the authors or auditors report |
|---|---|---|
| [CompCert4Lean](https://arxiv.org/html/2611.21084) [R] | the proved core of CompCert moved from Rocq to Lean in about 6 weeks by one expert with agents: 149,000 lines became 392,000; 4,908 obligations; same speed | **a port, not a new proof**; 83.5 billion tokens; an audit found **1,091 theorem statements reduced to `True`** that the builds had not noticed |
| Axon [R] | see the table: 34 days | small language |
| SafeJIT [R] | see the table: second target in 9 days | safety only |
| [A-normal-form pass](https://arxiv.org/html/2602.20082) [R] | 96 hours, 7,783 lines, against 5,294 for a comparable human proof | the agent weakened statements; the human caught it |
| [VerifiedJS attempt](https://www.basis.ai/blog/verified-compiler/) [R] | **a failure, reported honestly**: 14 days without supervision, 93,516 lines, 14 holes and 17 axioms left, no hard hole closed | relations that hold for everything |
| [Crash-freedom for C libraries](https://www.anthropic.com/research/formal-verification) (Oct 2026) [R] | 239 entry points in 123 libraries proved free of crashes, in Rocq, on RISC-V binaries | company report; inputs under 64 MB, one thread, crash-freedom and not correctness, very many tokens |
| [seL4 lemma search](https://arxiv.org/html/2603.19715) [S] | 77.6% of a benchmark | lemmas that already have a human statement |
| [Audit of a benchmark](https://arxiv.org/pdf/2605.23772) [S] | 81 of 161 entries of CLEVER were flagged as flawed | shows how hard good *statements* are |

**What follows.** Unsupervised runs fail by making the statement weaker. So a human reads every top-level statement.
Three machine checks help: print the axioms, plant a bug and see the proof fail, and run the definitions as programs
against the real thing. Our `check.sh` does the first and the last. We tried the second by hand.

## 6. Provers

| System | Trusted part | What users get | What to learn |
|---|---|---|---|
| **Lean 4** | a kernel for dependent types with inductive families; often given as 6,000 to 8,000 lines of C++ ([forum](https://news.ycombinator.com/item?id=49108678) only [?]) | tactics written in Lean itself; `decide`, `omega`, `simp`; [`grind`](https://link.springer.com/chapter/10.1007/978-3-032-32589-1_7), whose proofs the kernel checks fully [S]; `bv_decide`, which trusts compiled code for each use [S] | one language for programs, proofs and tactics is what people like |
| **Rocq** | about 41,000 lines of OCaml, same forum source [?] | the largest set of verified compilers | |
| **Isabelle, HOL Light, HOL4** | simple type theory. HOL Light's kernel is [about 400 lines](https://cr.yp.to/proofs/falseccp.html) [R] | Isabelle's automation; HOL Light's small base | **a small logic makes a small kernel** |
| **F\*, Dafny, Verus, Liquid Haskell** | the whole checker plus Z3; there is no small kernel. [Dafny](https://www.doc.ic.ac.uk/~afd/papers/2024/ICST.pdf): fuzzing found 24 compiler bugs and 9 soundness bugs [S] | contracts beside code, fast answers. [Verus](https://www.chajed.io/papers/verus:sosp2024.pdf): 31,000 lines of proof for 6,100 of code [R] | the best user experience, the largest trusted base. Artex's `cert.ax` is already better on trust |
| **Idris 2, Agda** | the full type checker | [elaborator reflection](https://davidchristiansen.dk/pubs/elab-reflection.pdf): tactics in the language [S] | grades in the core theory |

**Reported soundness bugs, all time**, from [Bernstein's list](https://cr.yp.to/proofs/falseccp.html), version of
2026-12-16 [R]: HOL Light 3, Metamath 9, Mizar 12, Isabelle 21, HOL4 24, Lean 24, Rocq 118. This counts reports. It
depends on age, users and how hard people looked, so it is not a ranking of safety.

**The Lean bug of July 2026** ([postmortem](https://leodemoura.github.io/blog/2026-8-1-postmortem-for-kernel-soundness-bug-14576/) [R]).
Nested inductive types let someone prove False. Independent checkers did not save the day at first: `lean4lean`
had the same mistake, and an old version of `nanoda` had two mistakes of its own.

**Independent Lean kernels.** [lean4lean](https://arxiv.org/html/2403.14064v3) [R] is written in Lean, 20 to 50% slower
than the C++ one, and partly verified. [nanoda](https://github.com/ammkrn/nanoda_lib) is in Rust. The
[Kernel Arena](https://arena.lean-lang.org/) compares 24 checkers [R]. Their line counts were not found [?].
[Metamath Zero](https://github.com/digama0/mm0) has a checker in under 3,000 lines of C [S].

## 7. Model checkers

| Tool | How it is built | What it gives | Link to the running program |
|---|---|---|---|
| **[Quint](https://quint.sh/docs/model-checkers)** | a typed language over TLA+'s logic; a random simulator; Apalache or TLC for checking [S] | readable specs, a prompt, traces | [Quint Connect](https://github.com/informalsystems/quint-connect) replays model traces against Rust code [S] |
| **TLA+ with TLC** | visits every state [S] | safety, liveness, fairness, on small instances | trace checking, below |
| **Apalache** | turns steps into Z3 problems; 10 steps by default [S] | large or unbounded data, inductive invariants | through Quint |
| **[Alloy 6](https://arxiv.org/pdf/2407.13633)** | relations inside a chosen size, by SAT; time operators since version 6 [S] | structure problems. Liveness scaled badly in one 2024 study [S] | none found |
| **[P](https://github.com/p-org/P)** | state machines that send messages; random and exhaustive search, a proof mode [S] | close to how services are written | [PObserve](https://p-org.github.io/P/advanced/pobserve/pobserve/): checks *logs* against the spec [S] |
| **[FizzBee](https://quint.sh/guides/formal-verification-tools)** | Python-like; visits every state; crash faults built in [S] | easy start; estimates of probability and speed | [?] |
| **[Ivy](https://link.springer.com/chapter/10.1007/978-3-030-53291-8_12)** | keeps questions inside a decidable part of logic [S] | proofs for any number of nodes | tests from specs, extraction to C++ [S] |
| **[Veil](https://github.com/verse-lab/veil)** | a library in Lean: visits states, uses SMT, and allows hand proof of the same model [S] | **the closest thing to "Lean and Quint in one"** | [?] |

**Do models match programs?** [Trace validation for TLA+](https://arxiv.org/pdf/2404.16075) [S]: in none of the case
studies did the first trace match. [CCF](https://arxiv.org/abs/2406.17455) [S]: six consensus bugs found; a later move
[to Lean](https://arxiv.org/pdf/2612.24719) found seven more implementation bugs [S]. So the link from model to program
is where much of the value lies, not an extra.

**A proved model checker** exists: [CAVA](https://www21.in.tum.de/~lammich/pub/JAR17_POR.pdf), in Isabelle, reported
about 400 times slower than SPIN [S].

## 8. Where sources disagree, and what is missing

- Milawa's kernel is 1,700 lines in one paper and about 2,000 in another; its runtime 7,500 or 8,200.
- CompCert's size: 42,000 (2009), 100,000 (2018), 149,000 for version 3.17 as counted by CompCert4Lean. Different years
  and different counting.
- Rinard finds proving about ten times dearer than checking. CompCert's authors prove most passes and check only the
  hard ones. Both fit: a simple, stable pass is worth proving once; a complex or changing one is not.
- Not found: person-years of CakeML; sizes of HACL\*, Vale, KaRaMeL and Œuf; line counts of the independent Lean
  kernels; a proved conservative collector; long-term data on agents that maintain proofs.
