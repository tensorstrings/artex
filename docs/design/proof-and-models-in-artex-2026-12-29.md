# Proofs like Lean's and models like Quint's, inside Artex

2026-12-29, bead `artex-a85m`. Status: proposal. The owner's goal: "the same capabilities as Lean and Quint and all of them,
built into Artex". It is taken as a goal here; this page says what is hard and in which order. Sources:
[verified-compilers-2026-12-29.md](../research/verified-compilers-2026-12-29.md), sections 6 and 7. Compiler plan and all
seven decisions: [proved-compiler-2026-12-29.md](proved-compiler-2026-12-29.md); this page explains 5, 6 and 7.

## 1. One page

**It can be done, and the two halves are at very different distances.**

- **Models (Quint) are close.** A visiting model checker exists and agrees with Quint. Effects give us something Quint
  does not have: the *same* function can be explored, simulated, or compared with a recorded run, by changing only
  the handler. A 60-line Artex program does all three today. Missing: time operators with fairness, a search over
  unbounded data, and a readable surface.
- **Proofs (Lean) are far.** `ax verify` is a good *automatic* prover for integer facts. There is no way to state "for
  all lists", no equality reasoning, no induction over data, no tactics. The existing `proofck.ax` is a demonstration,
  not a kernel. A real kernel is small, perhaps 1,500 to 2,500 lines. The library of theorems and the tactics on top
  are the long road.

**The design in five sentences.** One small kernel, written in Artex, accepts or rejects proofs that are plain data.
Everything that *finds* a proof is ordinary Artex and need not be trusted: `lia.ax`, Z3, tactics, a language model, a
person. A proposition is written with the same types and functions as the program. A model is an Artex function that performs
choices; checkers are handlers. `ax check` never searches for a proof, so it stays fast.

**Lean's place:** the tool for the first compiler proofs, then a second judge of our proofs. It can leave when a second
independent checker exists and Artex has checked its own.

## 2. What Artex has today

"Works" means it was tried for this study. Built with the compiler at `2524184`.

| Capability | Lean | Quint and others | Artex today | Needed |
|---|---|---|---|---|
| Contracts on functions, proved automatically | through libraries; Dafny and Verus do it best | – | **works** for integers: linear facts, loops with invariants, some nonlinear facts | lists, strings, enums in the logic |
| Facts by induction on a number | yes | – | **works**: `len2(n) == n` was proved | – |
| Induction on data (lists, trees) | yes | – | **missing**: `plus(a, Z) == a` over an enum and a list sum are "outside profile" | datatypes in the kernel |
| "For all", "there is" | yes | over finite sets | **missing** | the kernel's logic |
| Pure logic on Bools | `decide` | yes | **missing**: a De Morgan law is "outside profile" | small: truth tables |
| Equality, rewriting, `simp` | yes | – | **missing** | kernel rule, one tactic |
| A small trusted checker | yes, large in practice | – | **partly**: `cert.ax` (871 lines) checks each integer proof. Good, and narrow. `proofck.ax` accepts an axiom anywhere and has no implication, no "for all", no induction | the kernel |
| Tactics written in the language | yes | – | **missing** | plain functions, section 3 |
| A decision procedure with checked output | `omega`, `grind`, `bv_decide` (trusts compiled code) | – | **works** for linear integers: `lia.ax`. Lean replayed 12 of 12 certificates | bit vectors later |
| Print what a proof rests on | `#print axioms` | – | **partly**: `ax verify --receipt` | by theorem name |
| Library of theorems | Mathlib | – | **missing** | the long road |
| Editor shows the open goals | yes | – | **missing** | after tactics |
| State machine, visit every state | possible | TLC, Quint | **works**: `std::mc`. 7 machines, 24 properties: 23 agree with Quint, 1 is ours only, 0 disagree | symmetry, more states |
| Shortest counterexample as a trace | – | yes | **works**; 5 were replayed in Quint | – |
| Random simulation | Plausible | `quint run` | **partly**: `std::prop`; by a handler, section 4 | in the box |
| "Eventually" | – | yes, with fairness | **partly**: `mc_eventually`, no fairness | section 4 |
| Search without visiting states | Veil | Apalache | **missing** | steps into `lia` and `smt` |
| Inductive invariant for any size | by hand; Veil, Ivy | Apalache | **partly**: can be written as a contract on `step`, integers only | same as above |
| Compare a running program with the model | – | Quint Connect, PObserve | **possible, not offered** | section 4 |
| Readable spec text | – | Quint's strength | **missing**: `spec` blocks were proposed in ADR-0055, never built | decision 7 |

## 3. The proof half

### The kernel (decision 5)

**What it is.** A program that takes a proposition and a proof, both plain data, and says yes or no. It never searches.
It has no `Dyn`, no effects, no floats, and always ends.

| | **HOL style (recommended)** | Dependent types, few universes | Lean's full logic |
|---|---|---|---|
| Idea | typed functions and "for all" over any type, functions included | types may mention values | the same, universes without limit |
| Kernel size elsewhere | HOL Light about 400 lines | several thousand | 6,000 to 8,000 (forum number) |
| Reported soundness bugs | 3 (HOL Light), 24 (HOL4) | – | 24 (Lean), 118 (Rocq) |
| Lean can prove it sound, no new axiom | should, by known methods | should, hard | no, by Gödel |
| What you lose | a type such as "vector of length n" *inside proofs*. `Array[f32, N]` in programs is not affected | some automation | nothing |
| Enough to prove our compiler? | yes: CakeML and seL4 were done in such logics | yes | yes |

The self-reference study prefers the middle column. I prefer the first: the bugs of 2026 were in inductive types and
universes, the compiler proofs do not need them, and starting small leaves the middle column open. The other direction is not open.

**Contents**, about ten rules: assume, `=>` in and out, "for all" in and out, equality (same on both sides, replace equals),
compute one step of a total function, induction for a declared enum, true and false different, and a leaf that calls
`cert.ax` for linear integers. Definitions are allowed only for total functions with a `decreases` that was checked, and for
enums whose recursion is plainly fine. Everything else is refused.

**Two doors must stay shut.** `Dyn` in a proposition allows unlimited recursion, and that proves anything. So does a
function that does not end. Neither may enter a proposition.

**Integers.** A proof is about the program's `i64`: 63 bits, traps on overflow. The kernel has unbounded integers, and "fits" is
a fact that must be shown. `lia.ax` already works this way.

### Tactics are functions

```text
type Goal   = { known: List[Prop], want: Prop }
type Tactic = (Goal) -> Proof performs fail, subgoal
```

- A tactic returns a proof or fails. The kernel checks the result, so a wrong tactic cannot prove a wrong fact.
- `subgoal(g)` asks for a proof of a smaller goal. **It is an effect**, so "try this, otherwise that" is a handler, and
  "all ways" is a handler that resumes many times. Lean has a special monad for this. We have the language feature.
- They run at compile time in the interpreter, as `comptime` code does. `ax check` does not run them; `ax verify` does.
- First tactics: `auto` (today's prover), `induct x`, `rewrite h`, `cases x`, `unfold f`, `compute`. A text for them:

```text
lemma plus_zero(a: Nat) where plus(a, Z) == a by { induct a { Z => compute, S(b) => { unfold plus; rewrite plus_zero(b) } } }
```

The `by { .. }` syntax is a sketch, not a proposal for the parser.

### Keeping `ax check` fast

Three tiers, which matches ADR-0167 (proof levels off, check, full) and ADR-0152:

| Command | Does | Time |
|---|---|---|
| `ax check` | types, grades; finds which facts still need a proof. Never searches | as today |
| `ax check` with stored proofs | also runs the kernel on stored proofs | linear in their size |
| `ax verify` | runs tactics and solvers, stores proofs in a file beside the source | with limits |

A stored proof has the hash of its proposition and of the definitions it uses. When they change, it is stale, and it says so.

### Proofs and running code

A proved fact may remove a run-time check only if the kernel accepted it (ADR-0167). The first use is ready: our Lean proof
that `x + 1` under `x < b` cannot overflow is the general form of what `ll_ltb_inc` does by a name rule today.

## 4. The model half

### A model is a function that performs choices (decision 7)

`compiler/proofs/core/model_handlers.ax` runs today. One function `step` describes a lock for two processes and performs
`choose(2)`. Then:

| Handler | It does | Quint's word | Result of the run |
|---|---|---|---|
| `All` resumes with every answer | visits every state | `verify` with TLC | `HOLDS mutex (3 states, depth 1, exhausted)` |
| `Pick(k)` resumes with one | one random run | `run` | a run of 12 steps |
| `follow` on a recorded run | is each recorded step a step of the model? | Quint Connect | good run: no bad step; planted run: step 1 is bad |

So the owner's idea is right: *the actions of a spec are effects, and the handler is the explorer.* No other tool in the research
table was seen to do this inside the programming language itself.

**The link from model to program** comes almost for free, and it is where the studies found the bugs. A server written with
effects (`send`, `recv`, `now`) runs under the real handler in production. Under a *recording* handler it writes each step.
Under the model's handler it runs against a simulated network with losses and reordering. The program under test is then the program, not
a copy of it. Only the relation "this program state looks like that model state" must be written by hand.

**The limits.** The effects of a body that runs again are repeated (ADR-0252). So exploring a real program needs all its outside
effects handled. The type system can check that: the body's effect row must be covered by the model's handlers. And each
state is reached by running the body again, which is slow for long runs (`artex-yona`: time grows with the square). For
exploring, prefer models whose steps are short, as above.

### What to add, in order

1. **`std::mc` gets the three handlers** and `mc_simulate`, `mc_follow`. Library only, no language change.
2. **Record and replay.** A recording handler for any effect, JSON in Quint's trace format, so both tools can read it.
3. **Time operators as a library:** `always(p)`, `eventually(p)`, `leads_to(p, q)`, `weak_fair(action)`, `strong_fair(action)`.
   The finite case is a search for a bad cycle in the graph that `mc` has already built. Moderate work. Fairness needs the
   *name* of the action on each edge, so `choose` gets a named form.
4. **Search without visiting:** turn `step` into a formula for k steps and give it to `lia.ax`, or to Z3 as an untrusted
   helper. The code for contracts does most of this for straight code. First for integers, Bools and enums. Honest limit: Apalache is
   years of work on sets and maps; we will have less for a long time.
5. **Invariants for any size:** "true at the start" and "each step keeps it" as two contracts. `ax verify` proves them where
   it can, a tactic proof does the rest. **This is where the two halves meet:** the same model, first explored, then proved.
6. **The surface.** Only when 1 to 5 have been used on real programs, a `spec` block that turns into the functions above:

```text
spec Lock {
    state { pc: Array[Pc, 2], held: Bool }
    init  { State(pc: [Idle, Idle], held: false) }
    action enter(p) when s.pc[p] == Idle && !s.held { .. }
    always mutex: !(s.pc[0] == In && s.pc[1] == In)
    fair enter: eventually s.pc[0] == In
}
```

It must be sugar and nothing more. A command should show the functions behind it.

## 5. ADR-0001 and ADR-0054 (decision 6)

ADR-0001 says two things. **The decidable core inside `ax check` stays.** It is the reason checking is fast and
predictable, and nothing here weakens it. **The external Lean tier for hard proofs goes.** The owner's principle since
(ADR-0162, ADR-0164) is that the native prover decides and Lean and Quint are judges. The new ADR should say:

- Hard proofs are Artex data, checked by the Artex kernel.
- Any tool may *find* a proof. Lean, Z3 and language models are such tools.
- Lean also *judges*: our gate exports proofs and a checker written in Lean checks them again.
- ADR-0054 has this idea already and overstates `proofck.ax`. Rewrite it with the kernel above.

## 6. What Lean is for, and when it can go

| Period | Lean does | Leaves when |
|---|---|---|
| Now | holds the core's definition and the first compiler proofs | the kernel exists and one of these proofs was moved as a trial |
| Kernel built | holds the rules of our logic, a proof that they are sound, and a second checker that follows them | never needs to go: it costs users nothing and is the outside view |
| Proofs moved | checks exported proofs in our gate | when another checker that shares no code with ours does the same |

**Moving is real work.** Lean proofs written with tactics do not translate line by line. That is a reason to keep them plain and few.

**The assumption under all this.** No prover can show from inside that its own logic is free of contradiction. Our design needs
this one assumption from outside: *Lean's logic is consistent, and it checked our soundness proof correctly.* Under it, "accepted
by the Artex kernel" means "true". The reasons, the ways round and the remaining list of trusted things are in
`docs/research/self-proof-2026-12-29.md` (branch `self-proof`), and are not repeated here.

## 7. Order and size

| Step | Lines, roughly | Based on | Useful alone? |
|---|---|---|---|
| M1 handlers, simulate, follow, record | 300–500 Artex | the 60-line demonstration | yes: tests for the new network code |
| M2 time operators with fairness | 400–800 | `std::mc`'s size | yes |
| P1 kernel with a file of proofs that must be refused | 1,500–2,500, tests included | HOL Light 400, `cert.ax` 871, Milawa 1,700 | yes |
| P2 rules and second checker in Lean | 1,000–3,000 Lean | the toy in the self-reference study: 140 | yes: finds kernel bugs |
| P3 datatypes and lists in `ax verify`, through the kernel | 1,000–2,000 | `lia.ax` | **yes, most for users** |
| P4 tactics and the `by` text | 1,000–2,000 | – | yes |
| M3 search without visiting | 1,000–2,000 | `verify.ax` | yes |
| M4 `spec` surface | 500 | – | comfort |
| P5 move the compiler proofs | as large as they are then | – | end goal |

M1 needs no decision beyond 7 and could start now. P1 and P2 belong together. These sizes are guesses from the named
neighbours; the library of lemmas is not counted and will be larger than all of it.

## 8. What will stay worse than the originals, for long

- **Mathlib.** No plan here replaces it. Use Lean for real mathematics.
- **Apalache on sets and maps**, and TLC's speed on many machines.
- **Lean's editor.** Live goals need work in `ax lsp` after P4.
- **Quint's error messages and documentation** for people who only want to write a spec.
