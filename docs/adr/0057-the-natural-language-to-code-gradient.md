---
status: proposed
---

# The natural-language ↔ code gradient

**Status: Proposed**

Natural language is not a bolt-on assistant sitting *beside* Artex; it is another **Gradient** in
the exact sense CONTEXT.md fixes — one continuum, one mechanism, between two **Pole**s. The poles
are **prose intent** and a **checked proof**, with **formal spec** as the point in between. As a
program slides toward the formal pole, the amount of prose needed to state an obligation shrinks
toward zero (the formal artifact *is* the statement); as it slides back, any formal artifact can be
projected to prose. This is the same gradient discipline as dynamic↔typed and unverified↔proven
(ADR-0001): cheap and loose by default, full precision reached by an explicit, opt-in ascent — and,
crucially, **soundness localized at a Boundary by a Cast**, never spread across the whole axis.

## Context

Artex's whole identity is that opposed things are the *same axis reached through one mechanism*, not
separate modes (CONTEXT.md, "Core thesis"). Every other axis already has this shape:

- dynamic↔typed: a **Cast** at the **Boundary** reconciles an untyped value with a typed **Region**.
- unverified↔proven: the **Grade** carries a proof obligation; **Promotion** escalates it; the VC IR
  (ADR-0039) is the neutral obligation currency and the checker is the trust root.
- search↔check (ADR-0046): the expensive *search* stays native and **untrusted**; the small *check*
  is trusted and can be Artex.

Large language models make prose→formal transformation cheap for the first time. The naive framing
— "an AI assistant that writes specs for you" — is exactly the anti-pattern Artex rejects
elsewhere: it makes a model a new, ungoverned **trust root** whose output is believed because it
looks right. That violates the house rule that unsoundness must be *localized at a Boundary*
(CONTEXT.md, **Cast**). We instead need natural language to be a genuine **Pole** on a gradient that
already has a Boundary, a Cast, and a checker.

The insight that makes this a real axis and not marketing: the machinery is already built. ADR-0039
gives us a **prover-neutral VC IR** — an obligation expressed as Artex data, independent of who
produced it or who discharges it. ADR-0046 gives us the honest split — a *search* engine may be
untrusted so long as a small trusted *checker* re-verifies its output. A model that turns prose into
a candidate obligation is **just another untrusted searcher** in the ADR-0046 sense, and its output
is **just another VC** in the ADR-0039 sense. Natural language therefore attaches to Artex *without
adding a new trust root* — it reuses the one Artex already committed to.

## Decision

### 1. Natural language is an axis with three named points

The gradient runs between two **Pole**s, with a well-defined midpoint:

| point | artifact | who trusts it | how it is checked |
|---|---|---|---|
| **prose intent** (dynamic pole) | a doc comment / free text | nobody — it is commentary | not checkable; carries zero guarantee |
| **formal spec** (midpoint) | a refinement `{v: T \| p}` / effect row / defect bound | the type system, *if it typechecks* | ordinary `ax check` (typeck + VC generation) |
| **checked proof** (formal pole) | a discharged VC + evidence | the checker (ADR-0046) | SMT/Lean/ZK discharge (ADR-0039) |

A program occupies a *point* on this axis, per obligation, exactly as a value occupies a point on
dynamic↔typed. Most obligations sit at prose intent (a `// must stay sorted` comment) and cost
nothing. Ascending one notch turns that prose into a **formal spec** — a refinement the **Core**
(ADR-0001) can typecheck; ascending again turns the spec into a **checked proof**. Descending is
free and total: any formal artifact **projects** back to prose (a spec *has* a faithful reading;
a proof *has* an informal summary). This asymmetry — cheap descent, effortful ascent, soundness only
where you paid for it — is the signature of an Artex gradient.

### 2. The NL Boundary and its Cast

Where prose meets a checkable **Region**, there is a **Boundary**, and the coercion inserted there
is a **Cast** — but a Cast of an *obligation*, not a value. Its meaning is precise:

> **An NL Cast produces a candidate obligation (a VC, ADR-0039) that the existing verifier must
> independently discharge. The model that produced it is untrusted; the checker that discharges it
> is trusted.**

This is the honest floor of ADR-0046 applied verbatim to natural language: the model is a *search*
(prose → candidate formal statement), and the search is never believed. The trusted step is the
downstream **check** — typeck accepts the refinement, or the VC IR obligation discharges via
SMT/Lean/ZK — which runs identically whether a human or a model authored the artifact. The
provenance record of ADR-0039 (`VProv`) is extended with an `nl` origin so a reviewer can see *this
obligation was model-suggested* — provenance is surfaced, not trusted.

The direction discipline mirrors ADR-0007's Cast. **Descending** (formal → prose projection) is
free and always sound: rendering a spec as English cannot violate anything, because the spec remains
the source of truth. **Ascending** (prose → formal) is the fallible direction; it performs the
moral equivalent of a `CastFail` — if the generated obligation fails to typecheck or fails to
discharge, the ascent is *rejected*, and the program stays at the prose pole with no guarantee
gained and none lost. A failed NL Cast is a rejected suggestion, never a silently accepted claim.

Surface sketch (canonical ← sugar, in the ADR-0007 tradition):

```
//! stays sorted after insert                    // prose intent — pole, zero guarantee
@from_intent fn insert(xs, x) -> Sorted[T]        // NL Cast: model proposes the refinement below,
                                                  //   the compiler must discharge it or reject @
-> T where is_sorted(result)                      // formal spec (midpoint) — what @from_intent
                                                  //   elaborates to; now an ordinary VC
```

`@from_intent` is a **ghost-graded metaprogram** (ADR-0042): it runs at compile time, emits a
candidate refinement AST, and then *disappears* — what survives into the program is the ordinary
`where` clause, checked by the ordinary pipeline. The model's output is elaborated into existing
surface, so nothing downstream knows or cares that an NL Cast was involved. That is the test of a
real gradient point: it desugars into the mechanism already there.

### 3. One example at three points on the gradient

One obligation — *"the withdrawal never overdraws the account"* — written at each point:

**Prose intent** (dynamic pole). Commentary; the compiler ignores it; guarantee = none.
```
//! withdraw must never take the balance below zero
fn withdraw(acct: Account, amt: Nat) -> Account { … }
```

**Formal spec** (midpoint). An `@from_intent` NL Cast proposes, and the compiler accepts, a
refinement. What survives is an ordinary refinement type the **Core** typechecks; a VC is generated
per ADR-0039 but its discharge may be deferred.
```
fn withdraw(acct: Account, amt: Nat)
  -> Account where result.balance >= 0            // model-proposed, typeck-accepted
```

**Checked proof** (formal pole). The same refinement, now with the generated VC discharged — by SMT
if it lands in the decidable linear fragment (`lia`, ADR-0046), or **Promoted** to Lean if not
(ADR-0001). The **Grade** records the strength achieved; the *backend* stays out of the type
(ADR-0039 §4).
```
fn withdraw(acct: Account, amt: Nat)
  -> gr[proven] Account where result.balance >= 0 // VC discharged; evidence attached
```

Reading the table downward is *ascent* (each step is an opt-in NL Cast plus the checker's
independent verdict); reading upward is the free *projection* — the proven artifact renders back to
the original English, closing the loop.

### 4. No new trust root — reuse Promotion and the VC IR

This is the load-bearing constraint. Natural language adds **zero** to the trusted computing base:

- The candidate obligation is a value in the **VC IR** (ADR-0039), not a new logic.
- Its discharge uses the **existing discharger set** (SMT / Lean / ZK), selected by dispatch, with
  strength carried on the **Grade** — unchanged.
- Deep obligations still escalate by **Promotion** (ADR-0001) — the one-way, shared-vocabulary
  handoff — not by a Cast across a gradual dependent boundary, and *not* by trusting a model.
- The model occupies exactly the ADR-0046 "search" slot: high-value, expensive, **untrusted**. The
  Artex checker occupies the "check" slot: small, **trusted**. NL slots into the seam that already
  exists.

The provenance map that ADR-0039 already requires (Core term ↔ VC symbol ↔ backend symbol, kept in
sync or Promotion is a soundness hole) is the same map that keeps an NL-derived obligation honest:
the generated refinement must *mean the same thing* as the prose intended, and the only enforcement
is that the resulting VC discharges. There is no separate "NL trust." The model is believed exactly
as much as a random-number generator that happened to emit a candidate proof — which is to say, not
at all until the check passes.

## Consequences

- **NL is a first-class Artex axis, framed identically to the others.** It has two **Pole**s, a
  **Boundary**, a **Cast**, per-obligation **Region**s, and it rides **Promotion** and the VC IR.
  It is describable entirely in the CONTEXT.md vocabulary — the litmus test that it belongs.
- **The TCB does not grow.** Adding natural language adds no trust root (§4). This is the whole
  point and the sharpest defense against the "AI assistant" framing.
- **Bidirectionality is a real feature, not decoration.** Formal→prose projection gives every spec
  and proof a faithful English rendering for free — useful for review, docs, and onboarding — and it
  is *sound by construction* because projection cannot alter the source of truth.
- **Graceful degradation.** An obligation that stays at prose intent costs nothing and blocks
  nothing (a SciPy-port pays zero NL tax, exactly as it pays zero verification tax, ADR-0001).
  Ascent is always opt-in.
- **Metaprogramming is the implementation surface.** `@from_intent` is a ghost-graded, hygienic
  (ADR-0042/0043) macro that elaborates prose into existing surface and erases itself — so no
  runtime, and no downstream code path, is aware of the NL origin.
- **Sharper honesty than "AI writes your code."** Artex can say precisely what a model is trusted
  for: *nothing*. It is a suggester whose every suggestion must survive the same checker a human's
  would.

## Open questions

- **Where does the model actually run?** Almost certainly a native, untrusted searcher behind a
  runtime call (like Z3 / clang), never ported to `.ax` — but the interface (does the compiler shell
  out, or is elaboration a pre-pass?) is unpinned. The ADR-0046 *certificate-format* discipline
  suggests the model should emit a candidate VC / refinement AST as its "certificate," which the
  compiler then checks — pin that format.
- **Projection faithfulness.** Formal→prose is claimed sound-by-construction, but a *misleading* yet
  technically-faithful rendering is a social hazard, not a logical one. Is there a checkable notion
  of projection fidelity, or is it inherently informal?
- **Underspecification at the Boundary.** Prose is ambiguous; a model may propose a refinement that
  discharges but is *weaker* than intended (proves a true-but-useless theorem). The checker catches
  *unsound* ascents, not *inadequate* ones — how does a reviewer see the gap between intent and the
  accepted spec? (Provenance surfaces the origin; it does not measure adequacy.)
- **Determinism / reproducibility.** The self-host gate (ADR-0033) demands byte-for-byte
  reproducibility. A nondeterministic model in the compile path would break it — hence NL
  elaboration must be a *dev-time* pre-pass that freezes its output into checked-in surface, never a
  step inside the reproducible compile. Confirm this is a hard rule.
- **Interaction with the Proof tier.** When an NL Cast proposes an obligation that only Lean can
  discharge, does the model also propose *proof-tactic* text? That would be a second, deeper NL
  Boundary (prose → Lean tactic) — still untrusted, still checked by Lean — but it is a separate
  axis segment worth its own decision.
