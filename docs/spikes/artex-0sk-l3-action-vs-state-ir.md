# Spike artex-0sk — action- vs state-based commitment for the L3 behavioral IR

**Result: carry BOTH — a doubly-labelled / Kripke Transition System (KTS / L²TS).**
Per node: state-labels (atomic props over Artex variable valuations). Per edge:
action-labels (sets, for mCRL2 multi-actions). This is the *only* structure that
natively, losslessly carries both paradigms, and — decisively — the expressiveness fear
is already resolved in the literature.

## The crux (real, from artex-27k)

- **mCRL2 is ACTION-based.** LTS + first-order modal μ-calculus (Hennessy–Milner):
  `<a>φ`, `[a]φ`. All info on transitions; states are anonymous.
- **TLA+/Quint is STATE-based.** `Init ∧ □[Next]_vars ∧ L`; logic over state *sequences*;
  info is variable values. Defining commitments: **stuttering-invariance** (no `X`
  operator) and **refinement = implication**. Quint is surface syntax over the same TLA
  semantics (Apalache = symbolic SMT backend); it doesn't change the commitment.

A μ-modality has no referent in a bare Kripke structure; a state predicate has no referent
in a bare LTS. So a *pure* action or *pure* state IR loses one backend's primitive. The
obstruction is genuine.

## Why "both" projects cleanly (no blow-up)

- **→ mCRL2:** *erase* state-labels → LTS. Free, lossless on the action side.
- **→ TLA+:** the De Nicola–Vaandrager embedding — each visible `s -a-> t` becomes
  `s → ⟨a,t⟩ → t` with the fresh node labelled `{a}`; `τ` maps directly. Cost is
  **LINEAR (≤ n+m states, 2m transitions)**, *not* exponential. State-labels become TLA+
  state predicates directly (no synthesis — the IR already stored them). The feared
  blow-up is the *naïve cross-encoding* (reconstruct one paradigm from scratch); recording
  both up front and *erasing* the irrelevant half avoids it.
- **Property side also projects:** ter Beek et al.'s state/event logic **UCTL\*** is *no
  more expressive* than its pure fragments — **Bunte & Willemse (2013)** give
  truth-preserving **UCTL\*→ACTL\*** and **UCTL\*→CTL\*** maps. A property over the
  doubly-labelled IR rewrites to a pure-action (mCRL2) or pure-state (TLA+) property with
  identical truth value.

## What the IR records (exactly)

1. State-labels on nodes (TLA+ `Init`/`Next` variables as atomic props).
2. Action-label *sets* on edges (mCRL2 multi-actions, optional data params).
3. A distinguished silent action `τ`.
4. A **divergence-sensitivity flag** (branching-bisim ↔ stuttering-equivalence holds in a
   divergence-*blind* and a divergence-*sensitive* flavor — must be pinned).
5. A **fairness/liveness block kept separate** from safety structure, attached to named
   actions, so it lowers to TLA+ `WF_v`/`SF_v` over `⟨A⟩_v` and to mCRL2 fixpoint fairness
   independently.

## The single biggest remaining risk → follow-up spike

**Liveness / fairness / divergence is NOT covered by the clean safety-side
correspondence.** Three coupled hazards: (1) divergence has two correspondences — unpinned,
a liveness property can hold on one projection and fail on the other; (2) TLA+ fairness
must be over *non-stuttering* steps — naïvely lowering it over the DNV-inserted `⟨a,t⟩`
states gives the `WF(x'=x)` pathology; (3) the **`X`-free firewall** must be enforced at
the IR-logic level — the whole linear-projection argument depends on it. Also a
well-formedness obligation: not every LTS is the LTS of a *consistent* L²TS (non-`τ`
actions must change a state-label; `τ` must not). **Filed as a follow-up bead.**

## Recommendation for the user

The "both / KTS" decision is ADR-worthy (proposed **ADR-0008**) — it commits the L3 IR
shape and unblocks the multi-backend dispatcher. Author it via the grill-with-docs flow.

## Key sources

- De Nicola & Vaandrager, *Three Logics for Branching Bisimulation*, JACM 1995; *Action vs State based Logics*, LNCS 469, 1990.
- Jansen, Groote, Keiren & Wijs, *O(m log n) Stuttering Equivalence / Branching Bisimulation* — arXiv:1601.01478 (linear embedding bound; Thm 6.4).
- ter Beek, Fantechi, Gnesi & Mazzanti, *A state/event-based model-checking approach*, SCP 2011 (UCTL/UMC).
- Bunte & Willemse, *State/event vs Action or State based Logics* — arXiv:1303.7459 (UCTL\* ≤ ACTL\*/CTL\*, truth-preserving maps).
- Reniers & Willemse, *Folk Theorems on State-Based vs Event-Based Systems*, SOFSEM 2011 — arXiv:1011.0136 (consistency caveat).
- Lamport, *The Temporal Logic of Actions* (stuttering, `WF_v`/`SF_v`, no `X`); Konnov et al., *TLA+ Model Checking Made Symbolic*, OOPSLA 2019 (Apalache).
