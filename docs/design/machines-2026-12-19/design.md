# Design pass: state machines described as data, the `spec` surface (ADR-0055 / ADR-0164 step 3 / ADR-0167 ruling 2026-12-19)

Status: a proposal for the owner to review. Nothing here is built. Experiments are in
`/tmp/axspecm/` (scratch, outside the repository). Every claim marked **[ran]** was checked by
running it. Claims not marked are design or reasoning.

## 0. The recommendation in one paragraph

Describe a machine as **variables with finite domains plus named actions** (a guard and a
simultaneous update in a small expression fragment), plus invariants, temporal properties, fairness
and bounding constraints. Build it **data-first**: the machine is an ordinary library value
(`std::machine`: `Machine`, `Action`, and a reflective expression type `Ex`). That value is what
`std::mc`, the Quint printer, the lemma generator and the monitor all consume. On top of it goes a
**thin declaration form, `machine Name { ... }`**, which the compiler type-checks and elaborates
into exactly that value. The data layer is the kit primitive. The syntax is sugar that buys
`ax check` errors and readable specs. The keyword is `machine`, not `spec`: `spec fn` and `ax spec`
already exist and mean something else.

What I ran to ground this:

- I hand-lowered the lifecycle machine to today's `std::mc` with action labels. The results were
  identical to `apps/ledger` (37 states and depth 7 for the correct machine, 229 states for the
  broken one). **[ran]**
- I lowered the same machine to Quint. It typechecks, simulation agrees, and the three native
  counterexamples replay exactly by action name through `quint test`. **[ran]**
- The inductive-invariant obligations prove `[native, checked]` for unbounded amounts, but only
  after generator-style flattening. **[ran]**
- A working prototype of the data realisation interprets the value into `next` and prints a Quint
  module that Quint accepts and replays. Its cost against compiled code is +15% on 27,000 states.
  **[ran]**

---

## 1. The surface

### Keyword: `machine`

- `spec fn` (ADR-0161 round 2) already means "a ghost function usable only in specifications",
  erased from both tiers. `ax spec` renders contracts. A `spec Name { }` block would be
  parse-distinguishable (`spec` then an identifier then `{`, against `spec fn`), but not
  human-distinguishable. Worse, a machine is *not* ghost: the checker runs it, and monitors compile
  it into the binary.
- `machine` collides with nothing. I found zero uses as an identifier in `.ax` files. **[ran,
  grep]**
- It follows the contextual rule of ADR-0161: `machine` is a keyword only at declaration position,
  directly followed by an identifier and `{`.
- Inside the block, `var`, `init`, `action`, `when`, `invariant`, `property`, `fairness`, `bound`,
  `const` and `assume` are contextual. Outside a machine body they mean nothing new.
- ADR-0055's word "spec" survives as the *name of the concept* in documentation: "a machine is
  Artex's spec form".

### Shape

```artex
machine Name {
    const N: i64 = 2                      // instance constants, overridable per check
    assume N >= 1                         // a fact about constants (checked; an assumption for verify)
    enum Proc { P0, P1 }                  // finite domains are enums, ranges, Bool, and products of those

    var x: i64 in 0..=N                   // every variable has a type and a finite domain
    var f: Map[Proc, Bool]                // total map over a finite enum

    init { x := 0  f := fill(false) }     // one initial state; `init(p: D) { .. }` gives several

    action step(p: Proc, d: i64 in [-1, 1])   // parameters range over finite domains
        when x + d in 0..=N && !f[p]          // the guard: enabledness, not a caller's precondition
    {
        x := x + d                            // simultaneous: every right side reads the pre-state
        f[p] := true                          // unassigned variables keep their value
    }

    invariant small: x <= N                               // safety, over every reachable state
    property p0_eventually: eventually f[P0]              // liveness
    property answered: (x == 1) leads_to (x == 0)
    fairness weak step                                    // or `strong step(P0, _)`
    bound x <= 100                                        // a state constraint (TLC CONSTRAINT): explore only these
    inductive ind: x >= 0 && x <= N                       // a user-supplied inductive strengthening, for `ax verify`
}
```

- **`when`, not `where`.** `where` on a `fn` is an obligation on the caller. A guard is a
  condition for the step to exist. Reusing `where` would blur the two at exactly the place
  (section 4 (vi)) where they must be related explicitly.
- **Updates reuse `x := e`.** Their meaning inside an action body is TLA's primed assignment:
  simultaneous, with at most one assignment per variable per action (a check error otherwise) and
  an implicit frame. The generated Quint writes `x' = x` for the frame. Writing it by hand is the
  main tedium in the corpus twins.
- **Nondeterminism enters only through action parameters and `init` parameters.** An action plus
  its arguments is therefore one label, which makes replay exact (section 4 (i)).

### Machine 1: the two-process lock with the race

Proposed (14 lines):

```artex
machine RacyLock {
    enum Proc { P0, P1 }
    enum Pc { Idle, Checked, Critical }
    var pc: Map[Proc, Pc]
    var flag: Bool
    init { pc := fill(Idle)  flag := false }

    action check(p: Proc) when pc[p] == Idle && !flag { pc[p] := Checked }
    action take(p: Proc) when pc[p] == Checked { pc[p] := Critical  flag := true }
    action release(p: Proc) when pc[p] == Critical { pc[p] := Idle  flag := false }

    invariant mutex: !(pc[P0] == Critical && pc[P1] == Critical)
    property p0_gets_in: eventually pc[P0] == Critical
}
```

The existing hand-written pair is `compiler/selfhost/tests/model/mutex_bug.ax` (36 lines) and
`mutex_bug.qnt` (21 lines). Its core:

```artex
fn steps(s: St, who: i64, out: Dyn) -> Dyn {
    let pc = if who == 0 { s.pc0 } else { s.pc1 }
    if pc == 0 && !s.flag { push(out, with_pc(s, who, 1, s.flag)) }
    else if pc == 1 { push(out, with_pc(s, who, 2, true)) }
    else if pc == 2 { push(out, with_pc(s, who, 0, false)) }
    else { out }
}
```
```
action check0 = all { pc0 == 0, not(flag), pc0' = 1, pc1' = pc1, flag' = flag }
action take0 = all { pc0 == 1, pc0' = 2, pc1' = pc1, flag' = true }
... (six actions: each process written out, each frame written out)
```

The Artex version has no action names at all, and its guards and updates are fused into
`if/else` over `push`. That is why replay today has to sample. The prototype in
`/tmp/axspecm/mdata.ax` generates this machine from data. It reports `VIOLATED mutex at depth 4
(13 states)`, the same as the corpus twin. The recovered labels are
`init.then(check0).then(check1).then(take0).then(take1)`, and that run passes `quint test` against
the *generated* module. **[ran]**

### Machine 2: the transaction lifecycle (`apps/ledger/lifecycle.ax`)

```artex
machine Lifecycle {
    const BROKEN: Bool = false                  // the faulty variant is a constant, not a copy
    enum Status { Draft, Balanced, Posted, Reversed }
    enum Acct { A, B }
    var status: Status
    var amt: Map[Acct, i64 in -2..=2]
    var frozen: Map[Acct, i64 in -2..=2]
    var books: Map[Acct, i64]                   // no finite domain: reachable values are finite here,
                                                //   `bound` makes it explicit for the reopening variant
    init { status := Draft  amt := fill(0)  frozen := fill(0)  books := fill(0) }

    action edit(a: Acct, d: i64 in [-1, 1])
        when (status == Draft || status == Balanced || (BROKEN && status == Posted))
             && amt[a] + d in -2..=2
    {
        amt[a] := amt[a] + d
        status := if status == Posted { Posted } else { Draft }
    }
    action balance when status == Draft && sum(amt) == 0 && amt[A] != 0 { status := Balanced }
    action post when status == Balanced {
        status := Posted  frozen := amt  books := map(books, fn(a, v) => v + amt[a])
    }
    action reverse when status == Posted {
        status := Reversed  books := map(books, fn(a, v) => v - amt[a])
    }

    invariant books_balance: sum(books) == 0
    invariant posted_frozen: (status == Posted || status == Reversed) => amt == frozen
    invariant reversal_restores: status == Reversed => all(Acct, fn(a) => books[a] == 0)
    inductive ledger_ind:
        (status == Draft => books == fill(0))
        && (status == Balanced => books == fill(0) && sum(amt) == 0)
        && (status == Posted => books == amt && sum(amt) == 0 && amt == frozen)
        && (status == Reversed => books == fill(0) && amt == frozen)
}
```

Compare `lifecycle.ax`, which is 143 lines. Its state is a struct with seven `i64` fields. The
statuses are `fn draft() -> i64 { 0 }`. Every successor rebuilds the whole struct by hand (`Life(status:
posted(), a: s.a, b: s.b, frozen_a: s.a, ...)`). The broken variant is a second `next` function.

**[ran]** `/tmp/axspecm/life_gen.ax` is the lowering a generator would produce: enums become
ordinals, a total map over an enum becomes a list indexed by ordinal, each action becomes a
guarded successor builder that records its label, and `BROKEN` becomes a flag. Its output:

```
ok      HOLDS books_balance (37 states, depth 7, exhausted)      [x3 properties]
broken  VIOLATED books_balance at depth 6 (229 states explored)
broken  replay  books_balance  init.then(edit(A, -1)).then(edit(B, 1)).then(balance).then(post).then(edit(A, -1)).then(reverse)
broken  VIOLATED posted_frozen at depth 5 ...
```

These numbers are identical to `apps/ledger/main model`: 37 states and depth 7, 229 states, and
violation depths 6, 5 and 6. The trace is a *different* shortest trace from the app's (it starts
`edit(A,-1)` where the app starts `a=1`), because action enumeration order differs. Shortest
traces are not unique, so label-based replay is the right comparison, not state-list equality.
`/tmp/axspecm/lifecycle.qnt` is the Quint lowering. With it:

- `quint typecheck` passes;
- `quint run --invariant all_invs` on the correct instance finds no violation in 2,000 runs;
- on `BROKEN = true` it finds a violation;
- the three native replays, pasted as `run ...Test = init.then(..)...expect(not(prop))`, all pass
  `quint test`. **[ran]**

### Machine 3: two-phase commit (`tests/model/tpc.ax`/`.qnt`)

```artex
machine TwoPhase {
    enum RM { R1, R2 }
    enum RState { Working, Prepared, Committed, Aborted }
    enum TState { Init, TCommitted, TAborted }
    var rm: Map[RM, RState]
    var tm: TState
    init { rm := fill(Working)  tm := Init }

    action prepare(r: RM) when rm[r] == Working { rm[r] := Prepared }
    action choose_abort(r: RM) when rm[r] == Working { rm[r] := Aborted }
    action rcv_commit(r: RM) when tm == TCommitted && rm[r] == Prepared { rm[r] := Committed }
    action rcv_abort(r: RM) when tm == TAborted && (rm[r] == Working || rm[r] == Prepared) { rm[r] := Aborted }
    action tm_commit when tm == Init && all(RM, fn(r) => rm[r] == Prepared) { tm := TCommitted }
    action tm_abort when tm == Init { tm := TAborted }

    invariant consistent: !any(RM, fn(r1) => any(RM, fn(r2) => rm[r1] == Committed && rm[r2] == Aborted))
    property decided: eventually all(RM, fn(r) => rm[r] == Committed || rm[r] == Aborted)
    fairness weak tm_commit, weak tm_abort, weak rcv_commit, weak rcv_abort
}
```

The hand-written twin uses strings for states and `[a, b]` lists indexed by `0`/`1`. The Quint
twin uses `List[str]` with `replaceAt`, and `tm_commit` is spelled `rm[0] == "prepared", rm[1] ==
"prepared"`, so it does not scale with the number of RMs. **[ran]** The generated-style Quint
(`/tmp/axspecm/tpc_gen.qnt`, with sum types, `RM -> RState` maps, `forall`/`exists`, the
`temporal` property and `weakFair`) typechecks, and its simulation finds no violation of
`consistent`. The `temporal`/`weakFair` lines can only be *judged* by `quint verify`
(Apalache), which is not installed.

---

## 2. The expression fragment

The rule: a construct is admitted if it has (a) a native lowering, (b) a mechanical Quint
lowering, and (c) either a lowering into the `artex-verify-1` integer/Bool core or a stated
"bounded checking only" status. The Quint column below was checked by `quint typecheck` on
`/tmp/axspecm/frag.qnt`, all in one module **[ran]**.

| Construct (guards, updates, properties) | Native (`std::mc`) | Quint 0.35 | `ax verify` (induction) |
|---|---|---|---|
| `i64` literals, `+ - *`, `/ %` by a nonzero constant, comparisons | as is | `int` ops | in profile |
| `Bool`, `&& \|\| !`, `=>` (properties only) | as is | `and or not implies` | in profile |
| `if c { a } else { b }` as a value | as is | `if (c) a else b` | generator case-splits (profile has `if`-as-value outside) |
| `enum` without payloads (finite domains) | ordinals | sum type `A \| B`, `match` | ordinals plus a range fact; generator splits per constructor |
| range domain `i64 in a..=b`, set literal `in [-1, 1]` | enumerated | `a.to(b)`, `Set(..)` | a range hypothesis |
| `Map[E, T]` total over an enum `E`: `m[k]`, `m[k] := v`, `fill(v)`, `map(m, fn(k, v) => ..)`, `sum(m)` | list by ordinal **[ran]** | `E -> T`, `get/set/mapBy`, `fold` **[ran]** | flattened to one scalar per key |
| records (`struct` values) and tuples | struct, tuple | `{x: ..}` + `with`, `(a, b)` + `._1` **[ran]** | flattened to scalars (field reads are outside the profile, so the generator must flatten) |
| quantifiers `all(D, fn(x) => p)`, `any(D, ..)` over a finite domain | a loop | `D.forall/exists` **[ran]** | expanded (the domain is finite and small); the unbounded-parameter case is out |
| `Set[E]` over an enum: `contains`, `add`, `remove`, `size` | std/set | `Set`, `union`, `size` **[ran]** | out: bounded checking only |
| bounded `List[T]` (declared max length): `len`, `[i]`, `append`, `tail`, `replace_at` | list | `List`, `append`, `tail`, `replaceAt` **[ran]** | out: bounded checking only |
| `Str` | as is | `str` | out |
| calls to a `pure fn` whose body is in the fragment | a call | `pure def` **[ran]** | inlined |
| calls to a `spec fn` | **not in guards or updates** (no run-time body); allowed in `inductive` only | `pure def` | inlined (see below) |
| temporal operators: `eventually p`, `always p`, `p leads_to q` | section 4 (i) | `eventually/always/implies` **[ran]** | out (CHC is ADR-0055's other path) |
| `fairness weak a` / `strong a` | section 4 (i) | `weakFair(a, vars)` **[ran]** | out |

**Left out, deliberately:**

- floats (`NaN` breaks state identity, and Quint has none);
- `Dyn` and dicts with string keys (unbounded domains);
- unbounded lists or sets, and recursion in fragment functions;
- effects inside guards or updates;
- function values stored in state (no `==`).

**Mismatch to state openly:** Quint integers are unbounded, while Artex `i64` traps on overflow.
A native check that overflows dies named. It never reports a wrong verdict. Finite domains keep
the fragment far from the edge.

**The escape hatch** is an action whose update is ordinary Artex:

```artex
action compact(p: Proc) when queue_len(p) > 0 by compact_impl   // compact_impl: fn(State, Proc) -> State
```

`by f` makes the action opaque. The native checker runs `f` (so the machine still checks, with
labels and exact native replay). There is **no Quint twin**: the printer emits nothing for the
whole machine and says why ("action `compact` is opaque"), rather than emitting a module with a
hole. There is also no induction, so any `inductive` clause becomes `OUTSIDE PROFILE (opaque
action compact)`. The general `next(s) -> [state]` library form stays exactly as it is, as the
widest escape.

---

## 3. Data or syntax?

**(a) Syntax only.** A new declaration the compiler parses, checks and elaborates straight into
generated `next`, Quint text and lemmas.

- Gains: `ax check` errors at the right source position; typed expressions for free (the ordinary
  type checker sees guards and updates); the best readability.
- Costs: everything that consumes a machine lives *in the compiler*. A user who wants a new
  analysis (a coverage metric, a custom reduction, a different oracle, generating a machine from a
  config file) has to edit `compiler/selfhost`. That fails invariant 7 directly.

**(b) Data only.** `Machine(vars: [...], actions: [Action(name, guard: Ex, upd: [...])], ...)`
built by ordinary code. **[ran]** The 167-line prototype `/tmp/axspecm/mdata.ax` has an `enum Ex
{ I, B, V, Add, Eq, Not, And }`, an evaluator, simultaneous update, label recovery and a Quint
printer. The process actions come from an ordinary Artex function `proc_actions(i)`: a machine
generated by code. It checks natively, and its printed module passes `quint typecheck`, `quint
test` (exact replay) and simulation. **Cost measured**: on a 27,000-state, six-action machine,
interpreting `Ex` took 0.42 s against 0.36 s for the hand-compiled `next` (the search and `to_str`
hashing dominate). **[ran]**

- Gains:
  - user-defined analyses are ordinary functions over `Machine`;
  - machines can be generated from code (N processes, from a table);
  - refinement between two machines is a function of two values;
  - one shared interpreter means one semantics.
- Costs:
  1. **Writing guards as constructor trees is miserable**:
     `And(Eq(V("pc0"), I(0)), Not(V("flag")))`.
  2. **Errors arrive late.** Artex has no GADTs, so `Ex` is untyped. A guard comparing a Bool to
     an Int is found when `validate(m)` runs, not by `ax check`.
  3. Variable names are strings, so a typo is a run-time `validate` error.

**Recommendation: (b) as the foundation, (a) as sugar over it.** `machine Name { ... }` elaborates
to a `pub fn Name() -> Machine` whose body is the constructor tree. The compiler type-checks every
guard, update and property *as an ordinary Artex expression over the declared variables* before
quoting it. That restores costs 2 and 3, and the readable surface fixes cost 1. Everything
downstream (checker, Quint printer, lemma generator, monitor) is library code over the value. So
"building your own checking discipline" means writing a function over `Machine`. A user can
also skip the sugar and build `Machine` values programmatically.

**The general facility this needs, named precisely: typed quotation of the fragment.** It is an
expression form, `quote[S] e` (spelling open), with these properties:

- `e` is checked as an Artex expression in a scope where the declared state variables are bound
  with their types;
- `e` must lie in the fragment of section 2;
- the result is a `std::machine::Ex` value (the constructor tree), not the result of evaluating
  `e`.

The `machine` block is this facility applied to every clause.

What exists today is *not* this:

- `macro NAME(params) = EXPR` (`parse.ax` ~2121, the "open elaborator") rewrites calls at
  elaboration time. It produces code, not an inspectable value.
- The compiler's own AST type `AE` is reachable from user code only by importing the compiler's
  modules (`staging_demo.ax` does exactly that). It exposes compiler internals and couples user
  programs to the bootstrap fixpoint.

A small quotation into a *library-owned* `Ex` is the right kit primitive. It reuses the type
checker and leaves the compiler's AST private. If it later generalises (quote any pure expression
into a public, versioned AST), invariant 7 gets a real metaprogramming axis. I would not start
there. The fragment quote is enough for machines, and it is a contained first instance.

**Compiling the data for speed** (generating `.ax` from the value and building it) is a later,
optional step. The measurement says the interpreter is not the bottleneck at today's sizes.

---

## 4. One description, many uses

### (i) Explicit-state checking with `std::mc`

- **Derivation:** `next_labeled(s) = [[label, s'] for each action, each parameter tuple, if guard]`.
  `next` is its projection.
- **Exact replay:** `std::mc` needs no change for this. Labels are recovered by a post-pass: for
  each consecutive pair in a trace, find an enabled labelled successor equal to the next state
  (done in both experiments **[ran]**). If two actions produce the same successor, either label is
  a valid replay. A later `mc_graph_l` can store labels on edges to avoid the re-expansion.
- **Deadlock freedom:** the hand-written `deadlock_free` (the disjunction of the guards, written
  by hand in each Quint twin today) is generated.
- **Fairness and `leads_to`:**
  - `leads_to p q` reduces to "eventually q" from every reachable p-state;
  - weak/strong fairness needs a fair-SCC search: an SCC that violates the goal, in which every
    weakly-fair action enabled everywhere in the SCC is taken somewhere in it (strong: enabled
    somewhere implies taken somewhere). Labels on edges are what make "taken" decidable. This is
    the concrete reason fairness had to wait for named actions.
- **Later options:** declared symmetry (`symmetric enum RM`: the canonical representative is the
  sorted permutation, and soundness is an obligation that guards and properties are
  permutation-invariant, which the generator can check syntactically for the fragment) and
  partial-order reduction (actions touching disjoint variables commute, and the fragment makes
  read/write sets syntactic).

I would drop ADR-0055 §2's "the explorer is a multi-shot handler" as the primary path. It is not
AOT-native, it runs on a tier about 200x slower, and named actions give fan-out more directly.

### (ii) Quint and the oracle gate

- **Derivation:** a printer from the value. Each fragment row in section 2 is a direct Quint form,
  the frame is generated, and parameters become `nondet x = D.oneOf()` in `step`.
- **The gate gets strictly stronger:**
  - native VIOLATED: replay becomes a `run ...Test = init.then(a1).then(a2)...expect(not(P))`
    judged by `quint test`. This is deterministic, with no `--init/--observation` sampling.
    Negative controls fail: a step through a disabled action gives `QNT508 Cannot continue`, and a
    wrong expectation gives `Expect condition does not hold`. **[ran]**
  - native HOLDS: still simulation, so it can only fail to contradict.
- **Remaining weakness:** the printer is now a single point of failure (a printer bug makes both
  sides agree on the wrong machine). Mitigations:
  - keep the seven hand-written `.qnt` twins for one release, as a cross-check of the printer
    (generated against hand-written, by `quint test` on shared runs and by state coverage);
  - keep a small set of permanently hand-written Quint machines as printer tests.
- With Apalache, `quint verify` would judge HOLDS by bounded symbolic checking and judge
  `temporal` properties with fairness. Quint compiles to TLA+, so TLC/TLAPS become reachable too.
  That would turn the oracle from "fails to contradict" into an independent decision.

### (iii) Inductive invariants by `ax verify`

- **Obligations:**
  - `Init ⇒ Ind`;
  - for each action and each parameter value, `Ind ∧ guard ⇒ Ind[update]`;
  - `Ind ⇒ P` for each invariant P.
- **Generated as lemmas.** These cover *unbounded* parameters (amounts of any size, where the
  checker covers -2..2).
- **What I found running it:**
  - Written naively (one `spec fn ind(...)` with the per-status disjunction), z3 proves all six
    correct obligations and does not prove the broken one. The native solver decides none: it does
    not unfold `spec fn` calls in hypotheses. **[ran]** (`life_ind.ax`, `life_ind2.ax`)
  - Written the way a generator would (status fixed by the guard and the update, so only that
    status's conjuncts are selected, and everything inlined to scalars), all five correct
    obligations are **PROVED [native, checked]**. **[ran]** (`life_ind3.ax`)
- **So the generator should:**
  - flatten maps and records over enums to scalars (field reads are outside `artex-verify-1`
    anyway);
  - split per constructor of any enum variable the guard fixes;
  - inline fragment functions.
- **Bug found:** the broken obligation (which is false) gave `INTERNAL ERROR: REFUTED certificate
  rejected: the solver could not build its certificate`. It fails safe: not trusted, run FAILED.
  The minimal reproducer is `/tmp/axspecm/cert_bug.ax`: a lemma with seven `i64` parameters,
  hypotheses `la == a && lb == b && a + b == 0 && a == fa && b == fb && d == 1`, goal
  `la == a + d`. Smaller versions refute with a checked certificate. This should be a bead
  independent of this design.
- **Not automated:** finding `Ind`. The user writes `inductive`; the checker helps by
  model-checking `Ind` itself as an invariant first (a non-invariant `Ind` is refuted with a
  trace before any proof is attempted). Counterexamples to induction can be shown as "a state
  satisfying Ind from which action X leaves Ind", found by bounded search over the domains.

### (iv) Run-time monitors and trace conformance (ADR-0167 §5)

- **Invariant monitors:** invariants are fragment expressions, so they compile to `pure fn`s. A
  `monitor Lifecycle.books_balance on abs(book)` statement (or a library call) checks one at
  chosen points under the `--contracts` flag word of ADR-0167 §4.
- **Trace conformance:** the real program logs `(label, args)` at each action point. A library
  `conforms(m, init_abs, log)` steps the machine by label: is the action enabled in the current
  abstract state, and does the next observed abstract state equal the update? The answer is
  "conforms" or "first nonconforming step k, action X, guard false / state differs at variable v".
  This is exact because actions are named. It is the same code path as replay.
- **What it proves:** this run is a behaviour of the machine, at the logged points, under the
  abstraction. Nothing about other runs.

### (v) Refinement

A concrete machine C implements an abstract machine A under a refinement mapping
`abs: C.State -> A.State` (a fragment function) and an action map: each C action is either some A
action or a stutter.

- **Bounded check:** explore C, and for every C edge check that `abs` of the edge is an enabled A
  step with the matching update, or a stutter. This is a product search, a library function over
  two `Machine` values. Here (b) pays off directly.
- **Unbounded proof:** a simulation lemma per C action, `IndC ∧ guardC ⇒ (abs-pre stutters) ∨
  (guardA(abs) ∧ abs(updC) == updA(abs))`. These are the same generator and the same verifier as
  (iii).
- Liveness refinement (fairness preservation) is deferred.

### (vi) Connecting a spec to real code: the smallest honest link

First, an honest observation: **the ledger has no lifecycle code.** `apps/ledger/{model,book}.ax`
parse transactions and compute balances. Nothing drafts, posts or reverses. **[ran, grep]** The
lifecycle machine describes a protocol the application does not implement. So today there is
nothing to link, and the first link needs a real target: a small posting module in the ledger
(see stage 6).

The proposed link is **actions annotated onto functions, with contracts generated from guards and
updates**:

```artex
pure fn abs(b: Book, t: TxnId) -> Lifecycle.State { ... }         // abstraction function (fragment)

fn post_txn(b: Book, t: TxnId) -> Book
    implements Lifecycle.post via abs(b, t)
{ ... }
```

`implements M.a via abs` generates and attaches:

```artex
where Lifecycle.post.guard(abs(b, t))                       // precondition: callers must prove it
where abs(result, t) == Lifecycle.post.update(abs(b, t))    // postcondition: the body must prove it
```

These are checked by the existing contract machinery, by `ax verify` where inside the profile and
as run-time contracts under `--contracts=unproved` otherwise (ADR-0167 §3).

- **What it proves:** every annotated function, called in a state where the action is enabled,
  produces the abstract state the action describes. Every call site proves the action is enabled.
  The verified callers' sequences of annotated calls are therefore paths of the machine, so the
  machine's invariants hold of `abs(state)` along them.
- **What it does not prove:**
  1. That *only* annotated functions change the state. Any other function could mutate a `Book`.
     Closing that needs ownership (ADR-0168: the book uniquely owned and passed through annotated
     functions) or an effect boundary (below).
  2. That the real concurrency matches the machine's interleavings.
  3. Liveness.
  4. Anything the abstraction function hides: a wrong `abs` makes every proof vacuous. `abs` is
     the trusted part, and should be short and named in the receipt.
- **Practical limit today:** the profile treats field reads as outside, so these contracts land
  as run-time checks until the profile grows records (or the state is passed flattened). That is
  still useful, because `--contracts=unproved` turns the spec into an executable oracle on the
  real code.

The alternative, effects as actions, closes gap 1 by construction and is the subject of
section 5. I recommend annotation first (small, uses existing machinery) and effects second.

---

## 5. Effects as machines (a sketch: later stage)

A protocol is a machine whose actions are an effect's operations, and whose state is the client's
position in the protocol.

```artex
effect File { open(path: Str) -> i64  read(fd: i64) -> Str  close(fd: i64) }

machine FileProtocol for File {           // `for E`: the actions are E's operations
    enum St { Closed, Open }
    var st: St
    init { st := Closed }
    action open when st == Closed { st := Open }
    action read when st == Open { }
    action close when st == Open { st := Closed }
    final st == Closed                    // a handled region must end here
}
```

Three checks fall out, in increasing strength:

1. **Run-time protocol monitor (buildable today as user code).** A handler for `File` that steps
   the machine on each operation, dies named on a disabled operation ("`read` in state Closed"),
   checks `final` when the `with` block ends, and forwards to the real handler. Exact, cheap, and
   it uses only existing effect machinery.
2. **Static client check (typestate-like).** Interpret the client's control flow over the
   machine's finite state set. Each `perform op` steps the abstract state. A branch is a join (a
   set of states). A loop is a fixpoint over the finite powerset, which always terminates. Errors:
   an operation possibly disabled, or an exit in a non-final state. This is a dataflow analysis,
   decidable because the machine is finite, and it needs no solver. It is session-type-like for
   one channel. Arguments (which `fd`) are ignored, so it is per-effect-instance, not per-handle.
3. **Handler check.** A handler that *implements* the protocol (its state abstraction refines the
   machine) is section 4 (v) with the handler's state as the concrete machine.

**Relation to `lin` and ownership (ADR-0168).** "A handle closed exactly once" is the two-state
machine above, *per handle value*:

- `lin` today counts uses of a name. That is the degenerate protocol "one action, once".
- A per-value protocol needs the typestate to travel with the value through `let`, fields and
  calls, which is exactly the ownership-with-moves that ADR-0168 describes.

The clean division of labour, then:

- **ownership** guarantees each handle has one owner, so its protocol state is well defined;
- **the machine** says which sequences of operations on it are legal;
- **the check** (2) runs per owned handle.

Multiplicities (`gr[1]`, `gr[*]`) constrain how often a *handler resumes*. They are orthogonal to
the order in which a client performs operations.

---

## 6. Verdicts, receipts and the profile

Each model result becomes a receipt record of kind `model`, with: machine, property, verdict,
engine (`explicit-state native`, `quint simulation` (oracle only), `apalache` (oracle only),
`verify` for inductive), and **the instance**.

| Result | Receipt group | Text |
|---|---|---|
| exhausted HOLDS, no `bound` | **proved, for this instance**, with assumed items: "instance: Acct = {A, B}, amounts in -2..=2", "the machine, not the code" | `HOLDS books_balance for instance {Acct: 2, amt: -2..=2} (37 states, exhausted) — a fact about this finite model` |
| exhausted HOLDS under `bound` | proved for this instance, plus assumed "states outside `bound` were not explored" | the same, with `within bound x <= 100` |
| BOUND (a cap) | **not proved** | `BOUND ... not exhausted, not a proof` (unchanged) |
| VIOLATED | not proved (refuted), with the labelled trace and the replay status if Quint ran | trace plus `replayed by quint test` |
| liveness HOLDS with fairness | proved for this instance, plus assumed "fairness: weak tm_commit, ..." | named |
| inductive invariant PROVED [native, checked] | **proved**, for all values of the unbounded variables; assumed: the integer model, and the `assume` facts about constants | `PROVED ledger_ind for all amounts` |
| Quint agreement or disagreement | oracle lines only; never changes a verdict (ADR-0164) | as today |
| any of the above with `implements` links | adds "abstraction `abs` (trusted)" as an assumed item | |

The rule the owner asked for: "HOLDS for this instance" never appears under plain *proved*. It
always carries the instance and "the model, not the code" as assumed items, until a refinement or
`implements` link discharges the second. BOUND never reads as HOLDS (already true).

**Profile:** `artex-verify-2` (a new name, since rows move) adds these rows:

- inside:
  - "machine fragment: finite-domain variables, named actions" (model checking);
  - "inductive obligations over flattened i64/Bool/enum state";
- outside:
  - "opaque action (`by f`)" for Quint and induction;
  - "temporal property" for verify (model-checked only);
  - "`Set`/`List` state" for induction.

`ax verify --profile` prints them. A machine that is entirely inside gets an exact Quint twin and
induction. One opaque action marks the whole machine "native checking only", named.

---

## 7. Staged plan (each stage ships alone)

| # | Stage | Size (rough) | Gate that proves it |
|---|---|---|---|
| 0 | **Exact replay for today's twins**: label recovery, plus `quint test` runs in `ax-model-oracle.sh`, using action names supplied by each Artex twin's `next_labeled` | ~150 lines (Artex + bash) | the 5 existing counterexamples replay by `quint test`; the negative controls (tightened guard, wrong expect) go RED |
| 1 | **`std::machine` data library**: `Machine`/`Action`/`Ex`, `validate` (types, single assignment, finite domains), interpreter to `next_labeled`, Quint printer, `deadlock_free` generation | ~800-1,200 lines Artex | the 7 corpus machines re-expressed as values give the same verdicts, state counts and depths as today; their generated Quint passes the full oracle (simulation, exact replay, coverage) |
| 2 | **Generated twins replace hand-written ones.** For one release the oracle runs both, with the hand-written `.qnt` as a printer cross-check (shared `run`s and coverage); then the `.qnt` twins are deleted, apart from 2 kept as printer tests | ~100 lines plus deletions | oracle green on generated modules only; a mutated printer (drop a frame, flip a guard) goes RED against the kept twins |
| 3 | **`machine` syntax** elaborating to the stage-1 value; fragment quotation with type checking | ~1,000-1,500 lines in parse/typeck plus fmt/LSP | `ax check` names fragment violations and type errors at position; `ax fmt` idempotent; `lifecycle.ax` rewritten as `machine Lifecycle` and `ledger model` prints identical counts |
| 4 | **Inductive invariants**: `inductive` generates flattened, per-constructor, inlined lemmas | ~600 lines plus the solver fixes found here (spec-fn unfolding in hypotheses or inlining; the certificate bug) | `Lifecycle.ledger_ind` PROVED [native, checked] for unbounded amounts; the broken edit REFUTED [native, checked], not INTERNAL ERROR |
| 5 | **Monitors and trace conformance** | ~400 lines | a program logging actions conforms; a mutated program gives "first nonconforming step k" |
| 6 | **First link to real code**: write a small real posting module in `apps/ledger` (draft/post/reverse over a `Book`), then `implements Lifecycle.post via abs` with generated contracts | ~500 lines plus the app module | contracts PROVED or run-time-checked on the real functions; a mutated `post_txn` (edit after post) is caught by verify or by a contract at run time |
| 7 | **Fairness and `leads_to`** in the native checker (fair-SCC over labelled edges) | ~400 lines | Peterson `eventually` HOLDS with weak fairness and VIOLATED without; Apalache cross-check if installed |
| 8 | **Refinement** between two machines (bounded product check plus simulation lemmas) | ~500 lines | a two-variable abstract lifecycle refined by `Lifecycle`; a broken refinement mapping refuted with a trace |
| 9 | **Effects as machines**: protocol monitor handler, then the static client check | ~800 lines | file-protocol clients: a double close and a read-after-close caught statically and at run time |

Stage 2 retires the hand-written Quint twins. Stage 6 is the first to connect a spec to real
code, and it has to start by writing that code.

---

## 8. Open questions for the owner

1. **Keyword.** `machine` (recommended) or `spec` (ADR-0055's word, which collides with `spec fn`
   and `ax spec`)? Inner words: `when` for guards (recommended over `where`), and `action`,
   `invariant`, `property`, `fairness`, `bound`, `inductive`.
2. **Data-first or syntax-first.** I recommend data-first (stages 1-2), then syntax (stage 3). The
   alternative ships readable specs sooner, but puts all consumers in the compiler. Related: do you
   want *typed fragment quotation* as a named kit primitive, starting narrow (machines), with a
   general public quotation as a later axis?
3. **How much temporal logic.** I recommend `eventually`, `always` (over state predicates) and
   `leads_to` only: the Quint fragment ADR-0055 already chose. No nested temporal operators, no
   past-time logic, no CTL.
4. **Fairness.** I recommend weak and strong fairness per action (or per action instance), with
   fairness listed as an assumption in the receipt. The default is no fairness (today's semantics).
   Also open: the stuttering convention. Today a deadlock ends a behaviour, while TLA+/Apalache add
   stuttering. That must be fixed before liveness results are compared across engines.
5. **Apalache.** Install it (a JVM dependency, one-time) to make the Quint oracle decide HOLDS
   (bounded) and liveness, rather than only failing to contradict? I recommend yes, as an optional
   oracle that skips loudly when absent, as Lean and Z3 already do.
6. **Where specs live.** I recommend beside the code in the same `.ax` unit, with `implements`
   naming them (VISION §2.5: one source), and separate files only for machines that describe
   protocols with no code yet.
7. **Instances.** `const` values in the machine, overridden per check (`mc_check(Lifecycle(),
   with: [["N", 3]])`)? Or parameters on the machine (`machine Lifecycle(n: i64)`)? I recommend
   `const` with override: it maps directly to Quint `const` and instance modules (**[ran]**:
   `import lifecycle(BROKEN = true).*`).
8. **Escape hatch policy.** Does one opaque `by f` action make the whole machine native-only (my
   recommendation: say so, emit no partial Quint), or should the Quint printer emit a stub for the
   user to fill in?

---

## Where I think the direction could go wrong

- **"Described as data", taken literally, gives late, untyped errors.** Artex has no GADTs, so a
  bare data machine is type-checked only when it runs. The sugar layer is not optional polish: it
  is what keeps errors at `ax check` time.
- **The printer becomes trusted.** Generated twins remove review, but a printer bug makes both
  sides agree on the wrong machine. Keep hand-written printer tests permanently. Apalache would
  add a genuinely independent decision.
- **The spec-to-code link is the weakest part.** The flagship example has no code behind it.
  Without ownership or an effect boundary, `implements` proves the annotated functions correct
  and says nothing about other code touching the state. The receipt must say "abstraction
  trusted, frame not checked" until ADR-0168 lands.
- **The native solver is not ready for generated obligations as written.** It needs inlining and
  case-splitting by the generator, plus the certificate bug fixed. Stage 4 carries solver work,
  not just generation.
- **Generated names must be mangled.** A generated function named `render` was refused:
  `AX0031 collides with the runtime export ax_render` **[ran]**.

## Experiment index (`/tmp/axspecm/`)

- `frag.qnt`, `neg.qnt`: the Quint construct survey, and the replay negative controls.
- `life_gen.ax`, `lifecycle.qnt`: the lifecycle lowered to both targets, with labels and exact
  replay.
- `life_ind.ax`, `life_ind2.ax`, `life_ind3.ax`: the inductive obligations (naive, specialised,
  inlined).
- `cert_bug.ax`: the certificate-rejection reproducer.
- `mdata.ax`, `mutex_data.qnt`: the realisation-(b) prototype, and its generated Quint.
- `mperf_code.ax`, `mperf_data.ax`: interpreter cost.
- `tpc_gen.qnt`: two-phase commit with enums, maps, temporal properties and fairness (typecheck and
  simulation).
