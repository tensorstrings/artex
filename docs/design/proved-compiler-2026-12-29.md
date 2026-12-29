# A proved compiler and interpreter for Artex: the plan

2026-12-29, bead `artex-a85m`. Status: proposal, nothing here is decided. Evidence:
[verified-compilers-2026-12-29.md](../research/verified-compilers-2026-12-29.md). The part about proofs and models as
features of Artex: [proof-and-models-in-artex-2026-12-29.md](proof-and-models-in-artex-2026-12-29.md). Facts about Artex
were read or run at commit `2524184`. Sizes of future work are estimates from comparable projects, not promises.

## 1. One page

**Why not prove the whole compiler and interpreter? We can, and it should be the end goal. We cannot start with it,**
for a reason that has little to do with proofs: there is no exact statement to prove. "The compiler is right" needs a
definition of what a program means, and a compiler whose steps have clear inputs and outputs. Today the
syntax tree has no types, names are text, and one 13,593-line file turns that tree directly into LLVM text.

**The plan in six steps:**

1. **One executable definition of a small core language**, in Lean. It runs, so it is a test oracle from day one.
   *Begun: `compiler/proofs/core/`.*
2. **Put a typed core inside the compiler**, on the path of every build. Names are resolved once, types are written on
   the nodes. A typed core exists already (`core.ax`, ADR-0178) and nothing uses it.
3. **Check every compile where the code is clever**: register allocation first, then each optimiser. The clever code
   stays unproved and free to change. A small checker looks at each result.
4. **Prove the plain steps from core to machine words**, one at a time, starting now with the smallest.
5. **Run the interpreter on the same core**, then prove it against the definition.
6. **Move the proofs into Artex** when it has a proof kernel, and close the circle: the compiler checks its own proof,
   and Lean checks it again.

**Is that the path that was proposed?** Mostly. The evidence changes four things:

| Proposed | Better | Why |
|---|---|---|
| core, primitives, interpreter, then checks, then passes | core, primitives, **typed core in the compiler**, checks, passes, **interpreter later** | Most recorded wrong answers come from the step between the untyped tree and LLVM text. The interpreter is already our reference |
| start with a new core | **finish the one from ADR-0178** | it has a checker, an evaluator and fixtures |
| proving passes comes last, because it is expensive | **plain passes can be proved now**; only clever ones wait | proof labour became much cheaper in 2026. The scarce thing is a stable, reviewed statement |
| the language moves, so wait | **let the core stand still and the language move above it** | syntax, macros and inference change often; integers, calls and branches do not |

**What the first piece shows.** Lean proves that the instructions we emit for `+ - * / %` and the comparisons give the
exact result or the right trap for every input, and that a small compile step with calls and recursion keeps the
meaning. The same definition then ran 1,290 random programs against both interpreters and native code. It found
a **wrong answer in our own back end** (`artex-j9ry`): a loop that starts with the wrong value. It is
on `main`, so the existing gates do not catch it. It is in the register allocator, exactly the kind of code CompCert checks on every compile.

## 2. Decisions for the owner

Seven in all. The last three are explained in the other design document.

| # | Question | Recommendation | Alternative | Price of the recommendation |
|---|---|---|---|---|
| 1 | Which route? (section 6) | **Route B, "checked compiler", now; route D, "Artex proves Artex", as the goal** | Route R beside it: a second, small, fully proved compiler | roughly 15,000 to 40,000 lines of Lean over time, and 3,000 to 5,000 lines of Artex |
| 2 | Does the typed core become the path of every build, with names resolved once? | **Yes, as the next large compiler project** | keep the tree and go on fixing cases | new language features wait or are done twice while it moves; compile time must be measured, limit 5% |
| 3 | Which text defines the language when they disagree? | **The executable core, feature by feature as it is covered.** `eval.ax` until then (ADR-0198) | `eval.ax` for ever | every language change also changes the core or its translation |
| 4 | New optimisations | **From now on: core to core, each with a checked certificate or a proof** | tests and fuzzers only, as today | slower to add one; some checks refuse correct code, which then stays unoptimised |
| 5 | The proof kernel in Artex | **A new small one, in the style of HOL Light, replacing `proofck.ax`** | dependent types as in Lean | no types that depend on values inside proofs |
| 6 | ADR-0001 | **Keep the decidable core; replace "external Lean tier" by "Artex kernel, with Lean as a second judge"** | leave it, and Lean stays the only place for hard proofs | a new ADR, and ADR-0054 rewritten |
| 7 | Models like Quint's | **A spec is ordinary Artex: its choices are effects and the checker is a handler** | a separate spec language inside Artex | a small `spec` surface and time operators must be designed |

## 3. The pipeline as it is

"Defined" means: is there a text, other than the code, that says what the output must be?

| Step | File (lines) | From → to | Defined | Hard to prove | Bugs seen |
|---|---|---|---|---|---|
| Lexer | `lexer` (631) | text → tokens | grammar only | easy, low value | few |
| Parser | `parse` (7,613) | tokens → tree, 28 node kinds, no types; loops become functions, notes travel as names such as `@ty:` | partly | medium, tedious | some |
| Names, macros, comptime, shadowing | `resolve` (1,421), `macro` (890), `comptime` (134), `shadow` (358) | tree → tree | no | easy once names are numbers, hard with text | **many** |
| Types and grades | `typeck` (7,075), `grade` (2,775), `ugrade` (592) | tree → yes or no; the types are mostly thrown away | reference pages | hard; needs a type system on paper first | many: accepts wrong programs |
| Small rewrites | `ret`, `csplit`, `ifparse`, `iface`, `consts`, `structform`, `nestlit`, `namedargs` (2,861) | tree → tree | no | easy each | few |
| Optimisers | `algebra` (1,765), `floop` (745), `fuse` (726), `table` (554), `join` (430) | tree → tree | ADRs; the mathematics of two is proved in Lean | medium; a certificate is easier | 3 to 5, all silent wrong values |
| **Tree → LLVM text** | `llvm` (13,593 with the command line) | tree → text; types are guessed again (`fs_*`) | **no** | **very hard as it is** | **most of them** |
| Reference interpreter | `eval` (3,042) | tree → behaviour | it *is* the definition (ADR-0198) | medium | some |
| Fast interpreter | `prep` (1,689), `emit` + `vm` (1,421) | tree → behaviour | must equal `eval` | medium | some |
| Own back end | `own` (2,658), `x64` (330), `elf` (676); arm64: `owa` (598), `a64` (170), `macho` (550) | LLVM text → machine code | LLVM's manual, for a small subset | medium; allocation by checking | 1 known, found by this work |
| Runtime, collector | `rt` (3,124), `gc` (806) | – | ADRs | hard: raw memory, conservative scan | about 15 |
| Prover | `verify` (4,637), `lia` (2,603), `smt` (878), `cert` (871) | contracts → verdict | VC notes | the checker `cert` is small and worth proving | about 16 |

### Where the bugs were

I sorted the 346 bug beads by hand from their titles. One bug can be in two classes; read each number as plus or
minus ten.

| Class | About | What would have prevented it |
|---|---|---|
| Handlers, replay, resumption | 55 | one written meaning for `perform`, `handle`, `resume`, and one implementation of it |
| Representation: boxed or tagged, float or Str or `Dyn`, wrong field slot | 45 | **types on the nodes**, checked |
| Names and scope, a decision made by a name | 27 | **names resolved once, to numbers** |
| The prover said something false or skipped something | 16 | certificates (done for part of it) |
| Collector, regions | 15 | heap checks; later a proof |
| Pattern matching | 9 | one lowering to decision trees, proved |
| Optimisers, back end | 5 | a check on each compile |

So types and names on a real intermediate language would address the second and third class, about seventy bugs,
*before any proof*. That is the best argument for decision 2. `artex-b0ks` and the new `artex-mjql` (a
user function called `tag` silently becomes the internal `tag`) are the same mistake in new places.

## 4. The core language

```text
types    T ::= i64 (63 bits) | Bool | f64 | f32 | Str | Unit | Data D | Array T | T.. -> T ! E | Dyn
           (E: the set of operations a call may perform)
terms    e ::= x#n | literal | let x = e in e | e op e          x#n is a number, never text
             | if e then e else e | switch e { tag k (x..) -> e }
             | construct D.k (e..) | field e i | array ops
             | fn#n (e..) | closure fn#n [e..] | apply e (e..)  top-level call, closure, call of a value
             | loop l (x = e..) in e | next l (e..)             a loop is a loop, not a hidden function
             | perform op#n (e..) | handle e with { op#n (x..) k -> e ; return x -> e } | resume k e
             | cast T => T' at place | trap reason at place
results  r ::= value | trap reason | no more time | asks op#n (values), then a function from the answer to r
```

**The meaning is an interpreter with a clock.** "No more time" at every clock is a program that does not end. The
last kind of result carries an operation out to its handler. With it, resuming twice is ordinary: call the function twice.

**Replay needs its own sentence.** Native code resumes many times by running the body again (ADR-0045, ADR-0252), and
the documented meaning repeats the body's side effects. The core must define *that*, not the textbook meaning. The
theorem to prove is: for a body whose only effects are the handled ones, replay and resumption agree. We found
no machine-checked proof of it anywhere, so it would be new.

**What becomes core and disappears**

| Artex | Core |
|---|---|
| `a && b`, `a \|\| b`, `!a`, `-a` | `if` and `0 - a`. Done this way today |
| `while`, `for` | `loop`. Today they become hidden recursive functions, a source of scope and grade bugs |
| `var`, `:=` | values passed round a loop, or a cell if a closure captures it |
| Generics | one copy for each use, as today; `Dyn` where that is impossible |
| Methods, interfaces, operators on types | a call of a numbered function |
| `try`, `fail`, `?` | a handler that never resumes |
| `match` | `switch`, after one shared lowering |
| Macros, `comptime`, string holes | gone before the core |
| Contracts, grades | checked before; kept as notes that a proof may use |

**What does not fit, honestly**

- **Foreign calls, raw memory, threads.** They are operations with an assumed meaning. The proof stops there.
- **Floats.** Bits go through unchanged; what `fadd` computes is assumed.
- **Out of memory and out of stack.** The theorem says "or the machine ran out", as CakeML's does.
- **Which error comes first.** Fusion once moved an error (`p2eh.11`). The core fixes the order; an optimiser must keep it.
- **The collector.** Ours scans the stack conservatively. We know of no proof of such a collector. It is assumed to
  "never free what is still reachable" until someone proves it.
- **`Dyn`.** It is a value with its type beside it. A cast checks or traps. Fits well, and gets smaller as the
  gradient work reduces `Dyn`.

## 5. Which prover for these proofs

| | For | Against |
|---|---|---|
| **Lean 4** | already used in the repository; fast; agents have done large compiler proofs in it in 2026; runs our definitions as programs | large kernel with a bad summer (research, section 6); no CompCert library of its own until the 2026 port |
| Rocq | CompCert, the most experience | not installed here, a second foreign tool |
| HOL4 with CakeML | the only finished example of our end goal; small logic | small community, harder to learn, not installed |
| Artex | the goal | has no kernel for this today. `proofck.ax` cannot do induction or equality |

**Recommendation: Lean now, Artex as the end state.** Write the Lean files so that they move easily: plain
definitions, inductions on a clock or on a tree, no Mathlib, no clever type classes. This matches the principle that
Lean and Quint are judges and never needed for a verdict (ADR-0164): `ax` never calls Lean.

## 6. The routes

Sizes come from the research table: CompCert needs 1,500 to 3,000 lines for each pass; Axon 38,000 for a whole small
compiler; the CompCert port 392,000 in Lean.

| | **A. Oracle** | **B. Checked compiler** | **C. Prove what exists** | **D. Artex proves Artex** | **R. Small second compiler** |
|---|---|---|---|---|---|
| Idea | the definition runs beside the compiler in tests | A, plus a typed core in every build; clever steps checked each time, plain steps proved | model all of today's files in Lean and prove them | B, then proofs and checkers in Artex, and the binary itself has a theorem | core → simple machine code, all in Lean, no optimisation |
| **What you get** | no guarantee; finds bugs | at the end: "if this build passed, the code means what the core means" | the same, for all programs in advance | the same, checked by our own kernel and by Lean | a proved compiler, about 2 times slower code, for tests and for the seed |
| **Still trusted** | everything | parser to core, Lean, the model of the machine, runtime and collector | parser, Lean, machine model, collector | the statement, two kernels, machine model, hardware | Lean, machine model, a small runtime |
| **Survives change** | very well | well: proofs hang on the core and on small checkers | **badly: every edit breaks a proof** | well, after B | very well: it changes only when the core does |
| **Size** | 2,000 to 4,000 lines of Lean | plus 15,000 to 35,000 Lean; 3,000 to 5,000 Artex, part of it replacing `llvm.ax` | 150,000 to 400,000 Lean, for about 57,000 lines of compiler and runtime | B, plus a kernel and library, plus moving the proofs | about 38,000 Lean (Axon) |
| **Compile time** | none | register check: +20% of allocation in the 2010 study. Our whole back end takes 0.27 s of a build of over 4 s, so little. Certificates: measure | none | as B | none |
| **Compiler size** | none | about +2,000 lines of checkers; less code in `llvm.ax` | none | + kernel | none |

**Recommendation: B, starting with A today, aiming at D.** C is the literal answer to "prove the whole compiler". It would
freeze a compiler that still has 78 open bugs, some of them in the very design we want to change. R is the
ambitious start. It is attractive for two reasons: it is a second compiler that shares no code with ours, so it
can attack the trusting-trust problem, and 2026 results say it is within reach of one person with agents.
It proves nothing about the compiler people use. I would do R only after the core has data, closures and
handlers, because then most of its cost, the core's meaning, is already paid.

### Route B, stage by stage

Each stage is useful if we stop after it.

| Stage | Work | Done when |
|---|---|---|
| **B0** (done) | integers, Bools, calls, recursion in Lean; `check.sh` | see section 7 |
| **B1** | fix `artex-j9ry`. Then a **register allocation checker** in Artex, run on every build with our back end: follow values backwards through registers and slots. About 400 to 600 lines | the planted and the real allocation bug are refused; time measured |
| **B2** | **names once**: after `resolve`, a name is a number, and a call says which kind it is: builtin, function, local, constructor, operation | `b0ks` and `mjql` cannot be written any more |
| **B3** | the typed core on the path for functions with integers and branches, then loops, data, Str, floats, closures, `Dyn`, handlers. The old path serves the rest until it is empty | `ax check --native` says how much goes through the core; the checker runs in every build |
| **B4** | the Lean core grows with it. Programs from the test suite run in Lean too | each feature has a definition before its lowering |
| **B5** | proofs of the plain steps: core → words for data and calls, `match` → `switch`, loops → jumps. The B1 checker proved, about 1,000 to 2,000 lines | theorem in the gate, axioms printed |
| **B6** | optimisers move to core → core and give certificates | `fuse`, `algebra`, `floop`, `join`, `table` |
| **B7** | the interpreter runs the core and is proved against the definition; **replay theorem** | `eval.ax` on the tree retires |

**Which first proof pays most?** Of new work, B1's checker: small, in the default path of every build, and there is a
live bug it would catch. Then the evidence rules in B3.

## 7. The first piece

`compiler/proofs/core/`, plain Lean 4 (made with 4.37.1), about 1,200 lines. Run `compiler/proofs/core/check.sh`.

**Proved**

- `Fixnum.lean`: ten theorems. For **all** operands in range, each run of instructions ends in the tagged word of the
  exact result, or in the right trap: overflow for `+ - * /`, division by zero for `/ %`. No undefined LLVM
  division is reached; `-2^62 / -1` is caught. The *missing* overflow test for `x + 1` under `x < b` is safe.
- `Core.lean`, `compile_correct`: for every program that passes the core's checker, every closed expression and every
  clock, the compiled words give the word of the value, or the same trap, or are also still running. Never stuck.
- Axioms used: `propext`, `Classical.choice`, `Quot.sound`. All standard. No `sorry`.

**Assumed**

- That our model of eleven LLVM instructions is what LLVM and `own.ax` do. `artex-j9ry` shows that this matters.
- That `compile` is what `llvm.ax` does. It is a second text of the same rules. `check.sh` compares the instruction
  runs with the text of `ax emit`: 16 of 16 agree. The rest is compared by results only.
- One known difference of shape: for `if a < b`, `llvm.ax` branches on the comparison directly; the model first makes
  the Bool word.

**Tested**: 1,290 random programs, about 11,000 results, on `eval.ax`, `prep.ax` and native code. The two
interpreters agreed on all. Native code differed on one program, which is `artex-j9ry`:

```text
fn steps(n: i64, last: i64, c: i64) -> i64 { if n < 1 { c } else { steps(n - 1, n, c + 1) } }
print(steps(3, 9, 0))      // prints 9, must be 3
```

With LLVM as the back end it is right. `last` is never read, so it shares a register with `n`, and on entry the value of
`last` overwrites `n`. (The cause is read from the machine code and the source; no fix was tried.)

**Not in it**: names, closures, heap, handlers, floats, `Dyn`, the interpreter, the machine.

`scripts/full-gate.sh` runs only `compiler/proofs/*.lean`, not this directory. Adding `check.sh` is one line, once
`artex-j9ry` is fixed. That is for the maintainer of the gate.

## 8. What should change in the compiler now

These help even if nothing is ever proved.

1. **No decision by a name.** After `resolve`, no code may ask "is this called `len`?". Kinds are constructors, not
   prefixes such as `@ty:` or `$loop$`.
2. **Keep the types.** `typeck` knows them; `llvm.ax` guesses them again. Write them on the node once.
3. **Loops stay loops** until the core. At least six bugs come from hiding them in functions (for example `dxkq`, `do34`, `hq2q`, `8b2y`).
4. **One lowering for `match`** and one meaning for replay, shared by all tiers.
5. **Each optimiser is a separate step** from core to core, can be switched off, and says why the change is right.
6. **A list of runtime calls** with a one-line contract each. That list becomes the set of assumptions.
7. **The LLVM subset that `own.ax` reads gets a written grammar.** It is the border between two proofs.
8. **Small correction:** `docs/trust/typed-core.md` gives `Bool` as 1 and 0. Since ADR-0172 the words are 6 and 2.

## 9. Risks

- **A true theorem about the wrong thing.** The main risk with agents. In a 2026 audit, 1,091 statements had become
  `True`. Rule: a person reads each top statement; the definitions are run against the compiler; a planted bug must break the proof.
- **Two compilers for a while.** During B3 the old and the new path live together. A counter must show the old one shrinking.
- **The core is wrong.** Then the proof is about another language. That is why it must run, from the first day.
- **Compile time.** The typed core adds a step but removes re-guessing. Not measured. The limit in decision 2 is a stop rule.
