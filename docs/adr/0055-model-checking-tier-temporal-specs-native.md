---
status: proposed
---

# Model-checking tier: temporal specs (TLA+/Quint style) as a native verification mode

Artex's verification pillar (ADR-0001, ADR-0039) is a **deductive** stack today: L1 SMT
refinements over the decidable **Core**, L2 external Lean via **Promotion**, and an L3 temporal
leg whose *primary* path carries `(Φμ, Φν)` fixpoint predicates on the **Effect row** and
discharges them through the **same CHC/SMT substrate** as L1 (ADR-0001 §L3; bead artex-6ok). That
primary path is deductive-by-construction: no state space is ever enumerated.

This ADR adds the **secondary L3 path** that ADR-0001 named but left *unconfirmed* — an
**explicit-state model-checking mode**: a temporal-property surface (safety invariants +
liveness/□◇ under weak/strong fairness) checked by **finite state-space exploration** over an
Artex-defined transition system. It is a *first-class verification mode alongside* deduction, not
a replacement for it — the two are chosen per property, not ranked.

The reference points are **TLA+/TLAPS** (a mature temporal logic + explicit-state checker TLC +
a deductive prover) and **Quint** (Informal Systems' friendlier ML-flavoured *surface* over a
formal TLA-shaped core, checked by both a randomized simulator and `apalache`, an SMT/bounded
symbolic checker). Artex already has Quint's shape for free: **state is data, a transition is a
function/effect**, and the surface is a real programming language rather than set-theory. What is
missing is the temporal *property* surface and the *explorer*.

## Context

**Why a second L3 path at all.** The CHC/SMT primary path (Nanjo–Unno–Koskinen–Terauchi LICS
2018; Kobayashi et al. SAS 2019) is the right default: it is *unbounded* (proves over all
executions, all state), it reuses one solver substrate, and it keeps the "one gradient" claim
honest. But it inherits SMT's two failures for protocol/concurrency-shaped work: (1) it does not
**produce a counterexample trace** a human can read when a property is false — it returns
`sat`/a model, not an interleaving; and (2) CHC solvers diverge on the interleaving-heavy,
liveness-under-fairness properties that are exactly what TLA+ was built for. Model checking
inverts both: it is **decidable and complete on a finite state space**, and its natural output
*is* a concrete counterexample interleaving. The cost is the state explosion and the finiteness
restriction. So the two paths are complementary, not competing — the classic deductive vs.
model-checking trade, imported deliberately.

**How Artex already expresses a transition system.** No new syntax is needed for the *system*;
the language already has the pieces:

- **State = data.** A transition system's state is an ordinary Artex value (a record of the
  decidable **Core**'s **Index** domains + refined fields). This is Quint's stance verbatim.
- **A transition = a function or an Operation.** A step is `fn next(s: State) -> [State]`
  returning the set of successor states (nondeterminism = a list), *or*, more idiomatically for
  Artex, a set of **Operation**s on the **Effect row** whose **Handler** is the explorer itself.
  A nondeterministic choice is a mult-`ω` operation (`choice`, already the PPL/backtracking
  shape, ADR-0003) — the explorer's **Handler** resumes it once per branch. This is the key
  reuse: *the state-space fan-out is multi-shot resumption*, the same mechanism ADR-0045 already
  owns for PPL. Model checking is "a **Handler** that explores every resumption of every choice."
- **A spec = an initial predicate + a next-state relation + temporal properties.** We surface
  this as a `spec` block, not a new type-system feature.

This ADR must **reconcile with artex-6ok** (the L3-pillar bead tracking divergence-policy /
fairness / consistency passes). Those three passes are *shared infrastructure between both L3
paths*, not owned by either — see §Decision point 6.

## Decision

**1. A `spec` surface for transition systems (Quint-shaped, not TLA-shaped).**
A temporal spec is a first-class declaration over an ordinary Artex state type. It names the
initial states, the next-state relation, and the temporal properties — reusing effects for
nondeterminism rather than TLA's primed-variable relational syntax:

```
spec Clock {
  state = { hour: Nat where 0 <= hour && hour < 24 }

  init = { hour: 0 }

  // a step performs `choice` (mult-ω) to fan out nondeterminism; the explorer Handler
  // resumes once per alternative. Pure `next: State -> [State]` is sugar for this.
  next(s) = { hour: (s.hour + 1) % 24 }

  invariant  bounded    = |s| 0 <= s.hour && s.hour < 24        // safety   (□)
  temporal   ticks_on   = |s| always(eventually(|t| t.hour == 0))  // liveness (□◇)
  fairness   wf(next)                                            // weak fairness on next
}
```

Safety properties are **invariant** (a state predicate, an L1 refinement lifted to "holds in all
reachable states"). Liveness properties are **temporal**, built from `always`/□,
`eventually`/◇, `leads_to`/⇝ over state predicates. This is deliberately the **Quint fragment**
(action/temporal formulas over a next-state relation), not full raw LTL/CTL* — it is the fragment
an explicit-state explorer decides and TLA+ users actually write.

**2. The default checker is an explicit-state BFS/DFS explorer over the reachable state graph.**
The explorer is *a **Handler*** installed over the `spec`'s transitions:

- **State enumeration** = breadth-first (safety: shortest counterexample first) or depth-first
  (liveness: needs cycle detection). A state is *visited* when its canonical hash is already in
  the seen-set; the fan-out of a step is exactly the set of resumptions of its `choice`
  operations.
- **Safety checking** is on-the-fly: evaluate every `invariant` at each newly-generated state;
  the first violation halts the search with the BFS path to it.
- **Liveness checking** is the standard nested-DFS / SCC search for a **fair cycle** — a
  reachable cycle that satisfies the fairness constraints yet violates the □◇ goal (a "lasso":
  a stem + a repeating suffix).

**3. State-space reduction is in scope from day one, because without it the mode is a toy.**

- **State hashing / canonicalization.** Every state has a canonical byte encoding (the same
  determinism the bytecode ABI and `keys()`-ordering already guarantee, ADR-0030 /
  `ARCHITECTURE.md` §4) → a content hash → the visited-set membership test. This is the load-
  bearing reuse: Artex's canonical value encoding *is* the state fingerprint.
- **Symmetry reduction.** When a state field is graded as a *symmetric* set/index domain (permu-
  tation-invariant — e.g. a set of interchangeable processes), the explorer quotients the state
  graph by the symmetry group, collapsing symmetric states to one orbit representative. Symmetry
  is declared, not inferred (TLA+'s `Symmetry` model value discipline), and it is *itself* a
  soundness obligation: "these values are genuinely interchangeable" is an L1/Lean side-condition
  (see Open questions).
- **Partial-order reduction** on independent (commuting) transitions is a follow-up, not this
  ADR's commitment.

**4. Counterexample traces surface as first-class replayable Artex values.** A failing check
returns a **trace**: an ordered list of `(State, Operation-taken)` frames — the concrete
interleaving. Crucially this is an *ordinary Artex value* (a `[Step]`), so it is (a) printable as
a TLA+/Quint-style numbered state diff, (b) **replayable** — the trace can be fed back through
`next` deterministically to reproduce the violation, and (c) usable as a **regression fixture**
(a saved trace becomes a test). This is Quint's `--seed`/witness ergonomics made native. A safety
counterexample is a finite path; a liveness counterexample is a lasso (finite stem + labelled
cycle).

**5. Relationship to SMT: two dischargers of one temporal obligation, split by modality — the
same pattern as ADR-0039.** The L3 temporal obligation is *one* thing; how it is discharged is a
dispatch choice, exactly as universal-VC dispatch is in ADR-0039:

| Discharger | Technique | Domain | Output on failure |
|---|---|---|---|
| **CHC/SMT** (primary, ADR-0001) | `(Φμ, Φν)` fixpoints → CHC | infinite state, arithmetic-shaped | a model (no trace) |
| **Bounded model checking** (BMC) | unroll the relation to depth *k* → **one SMT query** | shallow bugs, any state type SMT can encode | a trace, up to depth *k* |
| **Explicit-state** (this ADR) | BFS/DFS over the reachable graph | finite state, interleaving-heavy | a full concrete trace / lasso |

**BMC is an SMT query, not a distinct engine.** Bounded model checking is the *bridge*: it
lowers "the property holds for all runs of length ≤ *k*" to a single VC in the ADR-0039 VC IR and
hands it to the existing SMT discharger. So BMC needs **no new backend** — it is a new *VC
generator* over the transition relation, reusing `verify.rs` / a future `verify.ax`. Explicit-
state is the only genuinely new engine, and it is the one that buys unbounded (for finite
systems) completeness + real traces. The **Grade still selects strength** (bounded-to-*k* vs.
exhaustive-finite vs. unbounded-deductive); dispatch selects the engine; the engine never leaks
into the type — the ADR-0039 discipline extended to the temporal axis.

**6. Reconciliation with artex-6ok — the three passes are shared, the explorer consumes them.**
artex-6ok's **divergence-policy / fairness / consistency** passes are *not* an alternative to
this mode; they are the semantic front-end both L3 paths depend on:

- **Fairness** (weak/strong) is a *property of the spec*, declared in the `spec` block (§1), and
  consumed identically by both paths: the CHC path encodes it as a fixpoint side-condition; the
  explicit-state path uses it as the acceptance condition of the fair-cycle search (a strong-fair
  cycle must take every continuously-enabled fair action). One fairness declaration, two readers.
- **Divergence-policy** (what a nonterminating/stuttering run *means*) fixes the explorer's
  treatment of self-loops and deadlock: stuttering-insensitivity (TLA+'s hallmark — properties
  are invariant under finite stuttering) is a divergence-policy choice, and it governs whether a
  terminal state is a deadlock (safety violation) or legitimate stutter.
- **Consistency** passes gate what may even *be* a spec: the state type must be finite (or
  finitely-abstracted) and the relation total-or-explicitly-deadlocking before the explorer runs.

So this ADR *implements a consumer* of artex-6ok, and artex-6ok's design must treat fairness and
divergence-policy as **path-agnostic** rather than baking in the CHC encoding. This ADR files the
constraint back onto artex-6ok (see Follow-ups).

**7. The explorer stays native; the spec and the check-generation can be Artex.** Per ADR-0046
("the search stays native, the check can be Artex") and ADR-0039's generation/discharge split:
the reachable-graph search — the hot, allocation-heavy visited-set + hashing — is a native
runtime helper (`ax_*`, like the Z3 call), while the `spec` *surface*, the temporal-formula AST,
the BMC VC generation, and trace pretty-printing are self-hostable Artex. Model checking joins
the roster of "logic self-hosts, substrate stays native."

## Consequences

- **Traces are the payoff.** Artex gains the one thing pure SMT verification cannot give: a
  concrete, replayable, human-readable counterexample interleaving — the reason TLA+ changed
  industrial practice. A found bug is a saved `[Step]` fixture, closing the loop into the test
  suite.
- **The nondeterminism mechanism is reused, not reinvented.** State-space fan-out *is* multi-shot
  resumption (mult-`ω` `choice`, ADR-0003/0045). The explorer is "a **Handler** that walks every
  resumption." No second nondeterminism concept enters the language.
- **Canonical encoding pays off again.** The determinism that makes the bootstrap fixpoint
  byte-exact (ADR-0030, sorted `keys()`) is exactly what makes the visited-set hash sound. One
  invariant, two uses.
- **One temporal obligation, three dischargers.** BMC-as-SMT-query means adding it costs a VC
  generator, not a backend — the ADR-0039 architecture absorbs the bounded case for free; only
  explicit-state is a new engine.
- **artex-6ok gains a second consumer and a constraint.** Its fairness/divergence-policy design
  must be path-agnostic; this is a net sharpening, but it is work filed back onto that bead.
- **Cost: state explosion is real and permanent.** Symmetry + hashing + (later) partial-order
  reduction mitigate but never remove it; the mode is honestly *finite-state* (or finitely-
  abstracted). This is the same honest-floor stance as ADR-0036 — the mode is powerful within a
  boundary, and the boundary is stated up front.
- **Scope creep risk.** A `spec` surface flirts with becoming a second language. The mitigation
  is that a spec is *ordinary Artex* (state = data, step = fn/effect) plus a thin temporal-
  property layer — not TLA+'s set theory reimplemented.

## Open questions

- **Finiteness boundary.** How does the checker treat an infinite/parametric state type — reject
  at the consistency pass, require a declared finite bound (a **Grade** capping a domain), or
  fall back to the CHC/BMC path automatically? A gradient answer ("how far up depends on the
  bound you declare") is attractive but unspecified.
- **Symmetry soundness.** Declared symmetry is an unchecked assumption unless "these index values
  are interchangeable" is discharged as an L1/Lean side-obligation. Is that obligation practical,
  or is symmetry a *trusted* reduction (like the Defect accumulator, ADR-0047)?
- **Liveness + multi-shot handler interaction.** The fair-cycle search assumes the transition
  **Handler** is re-enterable at every state; how does that compose with a spec whose steps
  perform *other* mult-`ω` effects (nested exploration)? ADR-0045's multi-shot cliff applies here.
- **Stuttering vs. the effect row.** TLA+ stuttering-insensitivity is central; expressing "a step
  that changes nothing observable" cleanly when steps are effectful (not relational) needs a
  precise divergence-policy definition — owed to artex-6ok.
- **Does BMC subsume the need for explicit-state at small depth?** If most real bugs are shallow
  (the BMC folklore), the exhaustive explorer may be justified only for liveness — where BMC
  cannot go. Worth measuring before committing to the full nested-DFS engine.
- **Refinement/simulation between specs** (TLA+'s implementation-refines-spec) — deferred; likely
  a later ADR once single-spec checking is real.

## Status note (2026-12-13, ADR-0164 step 3): what exists versus what this ADR describes

Built — a library, not a tier surface:

- `lib/std/mc.ax`: a bounded explicit-state BFS checker over ordinary Artex machines (initial
  states, `next(s) -> [state]`, named `pred(s) -> Bool` invariants). Verdicts HOLDS (exhausted),
  VIOLATED with a shortest trace, BOUND (a named state/depth/time cap; never HOLDS); an opt-in
  deadlock check; `mc_eventually` for "eventually P" over maximal paths without fairness, answered
  with a lasso (`trace` + `loop_at`) or a dead end. Native and interpreter tiers. The trace is an
  ordinary Artex list of states (§4), printable and replayable, but not a `[(State, Operation)]`:
  action labels are not recorded.
- State identity is `to_str` buckets plus structural `==`, not the canonical byte encoding and
  content hash of §3 (Artex code has no runtime type test with which to build one).
- §2's fan-out-as-multi-shot works as user code: a `gr[*] choose` effect whose handler resumes
  every branch builds `next` from straight-line code (on the interpreter tier; multi-shot is not
  AOT-native).
- The Quint oracle (ADR-0164 step 3): seven machines written in Artex and in Quint, compared by
  `scripts/ax-model-oracle.sh` (simulation, trace replay, state coverage).

Not built: the `spec` block, `always`/`eventually`/`leads_to` as syntax, fairness (weak or
strong), stuttering semantics, symmetry and partial-order reduction, BMC as an SMT query, a
native (`ax_*`) explorer (§7 — the search is Artex today), the artex-6ok shared passes, and the
grade-selected dispatch of §5. The earlier tracer bullet `compiler/selfhost/demos/mc.ax`
(artex-s7c.5) is superseded by the library and kept as a demo.
