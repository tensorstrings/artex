---
status: proposed
---

# The unified kernel calculus: grade, effects, and dependency as projections of one graded construct

> **Status: Proposed — research/design direction, not a settled decision.** This ADR is a
> north-star sketch. It deliberately *revisits* ADR-0001's split between the decidable **Core**
> and the external **Proof tier**, and asks whether **usage/multiplicity**, the **Effect row**,
> and **dependency** (values-in-types) are three projections of a single graded construct. It
> commits to a shape and to a *soundness discipline*, not to an implementation timeline. Nothing
> here overrides ADR-0001 as the current accepted architecture; it charts where that architecture
> could converge.

Artex already routes an unusual amount through one channel. **Continuation multiplicity** is a
**Grade** (ADR-0002/0008). Resource **usage** is a Grade. **Verification strength** is proposed to
ride the Grade (ADR-0001's confirmed novelty). Numeric **exactness** is a **Defect** grade
(ADR-0044). **Enriching category V** rides the **Effect row** as a static-identity **Capability**
(ADR-0005). The **Effect row** already fuses errors, requirements, and effects into one row
(ADR-0003). The recurring move is *grade-as-selector*: one quantitative annotation, read at
different sites, dials different concerns.

This ADR takes that observation to its conclusion and asks the sharpest form of the question the
vision names: **is there one core construct of which grade, effects, and dependency are facets?**
The proposal is yes — a **graded dependent function/row** over a *product structure* whose factors
are (i) a **usage/multiplicity semiring**, (ii) an **effect-row monoid**, and (iii) a **dependency
axis** (values occurring in types), with a fourth reserved factor for (iv) **cost/Defect**. The
construct is one binder; the "type system features" are projections that read different factors.

## The tension this reverses (stated honestly)

ADR-0001 exiled full dependency to an *external* Lean **Proof tier** on purpose, citing two proven
results:

- **Fire Triangle of Graduality** (Lennon-Bertrand et al., TOPLAS 2022): no theory has graduality
  ∧ normalization ∧ conservativity together. A kernel that is *both* gradual and dependent must
  give one up.
- **Wildcard trivialization** (GRIP, Maillard et al., ICFP 2022): a gradual *dependent* theory is
  unsound as a proof assistant — `?`/error terms inhabit every type and prove anything — unless
  it is **stratified** into an impure gradual sort and a pure non-gradual sort.

A third, quieter tension motivated the split just as much:

- **Full inference ⟂ dependency decidability.** Bidirectional/HM-style inference and full
  dependent typechecking pull against each other; unrestricted values-in-types make checking
  undecidable, which is fatal for a language whose *default* is a fast, gradual, inference-driven
  Core.

The intellectually honest position is: **a unified core does not get to ignore these.** It has to
either *dissolve* them (show they don't arise in the unified construct) or *expose them as dials*
(show they are choices the grade selects, paid for locally, not global properties of the kernel).
The rest of this ADR classifies each tension as dissolved or dialed, and pins the one mechanism
that makes the dialing sound.

## The one construct

A single binder, a **graded dependent Π/row**:

```
(x :[g] A) -> B[x]        with   g ∈  Q  =  U  ×  R  ×  Φ  ×  D
```

- `x :[g] A` binds `x` at grade `g`. `B[x]` may mention `x` — that is the **dependency** axis.
- `g` is drawn from a **product quantale/semiring `Q`** with four factors:
  - **`U` — usage/multiplicity** (`0 / 0..1 / 1 / ω`): QTT-style resource use *and* continuation
    multiplicity (ADR-0002/0008 already say these are one semiring). `0` is the erased/ghost point.
  - **`R` — the effect-row factor**: the label-multiset monoid of the unified **Effect row**
    (ADR-0003/0008). An arrow's latent effects live here; unification is the monoid's.
  - **`Φ` — the dependency/phase factor**: *at what phase does `x` exist in `B`* — `spec` (present
    only at type-checking/erasable) vs `run` (present at runtime). This is the load-bearing new
    factor; §Soundness explains why.
  - **`D` — cost/Defect** (reserved): the `L × [0,∞]` strength×ε quantale (ADR-0005/0044). Carries
    Defect bounds and V-cost. Reserved rather than fully specified here.

The claim is not that these four are *the same number* — it is that they are **factors of one
grade on one binder**, composing by one product multiplication, unified by one row-and-grade
algebra, and read by projections:

| projection | reads | recovers |
|---|---|---|
| **usage / linearity** | `U` | QTT (Atkey 2018, McBride 2016): `0/1/ω` context arithmetic |
| **continuation multiplicity** | `U` on a resumption binder | ADR-0002/0008 exactly |
| **effect discipline** | `R` | ADR-0003 unified row; error surface = `R` filtered to `U=0` |
| **dependency** | `Φ = spec/run`, `x` free in `B` | the values-in-types the Core forbade |
| **cost / exactness** | `D` | ADR-0044 Defect grade, ADR-0005 V-cost |
| **verification strength** | derived from `Φ=spec` + a `D`/refinement obligation | ADR-0001's proposed grade-carries-proof |

**Grade-as-selector, made literal.** The pervasive Artex pattern — "the grade selects the
enforcement point" (static scope-tag vs runtime trap, ADR-0010; evidence- vs capability-passing,
ADR-0006; V resolution, ADR-0005) — becomes *one* fact about *one* grade on *one* binder. That is
the unification's actual payload: not new expressive power, but the collapse of five parallel
grade-shaped mechanisms into projections of the same construct.

## What is DISSOLVED

- **"Effects and linearity are separate systems."** Already false in Artex; the unified construct
  makes it structural. A resumption's `U` and a value's `U` are the same factor; the effect row is
  the `R` factor of the same grade. QTT + graded modal effects (Gaboardi et al.'s combined graded
  systems; Orchard/Petricek graded monads) *already* live in one semiring in the literature — Artex
  merely uses its existing one.

- **"Dependency needs its own type theory."** The lightweight dependency the **Core** already
  allows — **Index**es (ADR-0001) — is exactly the `Φ=spec`, decidable-domain fragment of this
  binder. `Tensor[f32, [N,3]]` is `(N :[spec] Nat) -> …`. So the Core is *not being replaced*; it
  is being *re-described as a fragment* of the unified construct where `Φ=spec` and `A` ranges over
  decidable domains. The construct subsumes the Core rather than competing with it.

- **"V and effects are two mechanisms."** ADR-0005 already resolved V onto the row; here it is the
  `R × D` corner of one grade. No separate machinery survives.

## What is EXPOSED AS A DIAL (not dissolved — dialed, and paid for locally)

- **Graduality vs normalization (the Fire Triangle).** *Not* dissolved — you cannot repeal a
  theorem. It is **dialed by the `Φ` factor**. The `?`/gradual-unknown lives only in the `run`
  phase; the `spec` phase is a **pure, non-gradual dependent fragment**. The Fire Triangle applies
  to a theory that is gradual *and* dependent *at the same phase*; by construction Artex never has
  one. Graduality is a property of `run`; normalization/conservativity is a property of `spec`.
  The "sacrifice" the triangle forces is made *per region*, selected by the grade, not imposed on
  the whole kernel.

- **Wildcard trivialization (GRIP).** *Not* dissolved — it is **exactly why `Φ` exists.** GRIP's
  own remedy is stratification into an impure gradual sort and a pure non-gradual sort. `Φ =
  spec/run` **is that stratification, internalized as a grade factor** rather than as two separate
  languages. An `error`/`?` term is a `run`-phase inhabitant; it is *ill-graded* in a `spec`
  position, so it cannot appear in a type used as a proof. The proof fragment is the `Φ=spec`,
  `run`-free slice — precisely GRIP's pure sort, now reachable without leaving the calculus.

- **Inference ⟂ dependency decidability.** *Dialed by `A`'s domain within `Φ=spec`.* When the
  dependent binder ranges over the Core's **decidable Index domains** + refinements, checking stays
  decidable and inference-friendly (bidirectional, ADR-0005's discipline) — this is today's Core.
  When it ranges over the *full* dependent fragment, checking is dependent typechecking (type-driven,
  not HM-inferred) and may require **explicit terms / promoted obligations**. The grade tells you
  which regime you are in and therefore what you must supply. Decidability is a *local property of a
  region's grade*, not a global property of the kernel.

The pattern is deliberate and matches the vision's framing: **the impossibility results are
converted from walls into dials.** Each is real; each is confined to a factor; each is paid for
where it is used.

## Soundness: the phase factor is the whole argument

The unified core is sound as a proof substrate **iff** the erasure/phase discipline holds:

1. **`spec` is erasable and `run` cannot flow into it.** `Φ` is a coeffect-style phase: a `spec`
   binder may be used to form types (`B[x]`) but is **erased before runtime** (the `U=0`/ghost
   point of usage composed with `Φ=spec` gives Artex's existing **ghost** grade — ADR-0008's
   `ghost≡gr[0]`, already the "static-erased authority" of ADR-0009/0010). Crucially, **there is no
   grade coercion `run → spec`.** A gradual/`?` value cannot be **Promoted** into a type position.
   This is a one-directional phase separation, and it is the internalized GRIP stratification.

2. **The proof fragment is a definable, checkable sublanguage.** "Is this term a legitimate proof?"
   = "is it well-typed in the `Φ=spec`, `run`-free, `?`-free slice?" That is a *decidable predicate
   on grades* — a kernel can enforce it without running gradual machinery. This is the same
   **search vs check** cut as ADR-0046: the gradual/inference/solver work is the (untrusted) search;
   the phase-and-grade check is the small trusted kernel.

3. **Graduality lemmas stay where they are proven.** The gradual guarantee (Lehmann–Tanter; Vazou
   et al.'s soundness-redesigned lift, ADR-0001) governs the `run` phase and is untouched — it never
   has to hold across a dependent boundary, because dependency lives at `spec`.

If (1) fails — if any construct lets a `run`/`?` term appear in a `spec` type — the core is
*unsound as a proof assistant* and collapses to GRIP's wildcard trivialization. So the phase
factor is **not a feature; it is the soundness obligation**, and the single most important thing to
get right and to machine-check. It is the exact analogue of ADR-0044's exactness discipline
(`inexact → exact` is unavailable without an explicit Schema): **`run → spec` is unavailable
without a Promotion**, and Promotion is a proof, not a Cast.

## Relationship to ADR-0001 and the native-proof-tier direction

This ADR does **not** immediately fold the external tier in. It proposes a **convergence path**,
coordinated with the "the search stays native, the check can be Artex" direction (ADR-0046) and the
prover-neutral VC IR (ADR-0039):

- **Near term — ADR-0001 stands unchanged.** The decidable Core is re-described as the
  `Φ=spec`-over-decidable-domains fragment of the unified construct, but its behavior, its
  graduality, and its SMT discharge are exactly ADR-0001. External Lean remains the **bottom** for
  deep obligations, reached by **Promotion**. Nothing regresses.

- **Middle term — the `Φ=spec` fragment grows a self-hosted checker.** By the ADR-0046 cut, the
  *check* of a promoted proof is small and can be Artex. As the `spec` fragment's checker matures
  (an LCF-style kernel over the VC IR / a Lean-export certificate — ADR-0039/0046), obligations that
  once *had* to leave for Lean can be **checked in-language against a native-found proof**. The
  external tier becomes an untrusted *oracle* rather than a trusted *tier*.

- **Long term — the tier folds in as a fragment, not a bottom.** If the `Φ=spec` fragment reaches
  full dependent expressiveness *with a trusted kernel*, "the Proof tier" ceases to be an external
  layer and becomes the maximal-`Φ`, maximal-`D` corner of the one construct — dependency as the
  last projection to come home. **Whether this is worth building a trustworthy dependent kernel for
  is the open, expensive question ADR-0001 declined; this ADR does not pretend it is free.** Lean
  may permanently remain the pragmatic bottom for the genuinely hard *search*; that is consistent
  with everything here (search stays native).

So the migration relationship is: **ADR-0001's split is preserved as a fragment boundary, and the
external tier is a bottom that *may* fold into a projection as the trusted-check surface grows** —
never by weakening the phase discipline that keeps the core sound.

## Consequences

- **One algebra to specify, four factors to compose.** The product `Q = U × R × Φ × D` must be
  given as a genuine (product) quantale/semiring with a coherent multiplication for context
  arithmetic. ADR-0001 already flagged the risk of *one quantale serving two roles*; this ADR
  multiplies that risk by two more factors — **the composition laws are the make-or-break, and must
  be verified before betting the core on them.** This is the primary research obligation.

- **The phase check is the new TCB frontier.** Soundness reduces to the `run ↛ spec` no-coercion
  law and the erasability of `Φ=spec`. That check is small and self-hostable (ADR-0046); it is also
  the single point of failure. Prioritize a machine-checked statement of it.

- **Novelty position.** QTT (Atkey), graded modal types (Orchard/Petricek/Gaboardi), and graded
  effects each exist; combining *usage + effects + dependency* is a recognized active frontier
  (e.g. GRTT / graded dependent work). Artex's specific bet — folding the **phase/stratification as
  a grade factor** so the GRIP remedy becomes a projection, and reusing the *same* row+grade algebra
  that already carries multiplicity, V, and Defect — is, to the confirmed extent of ADR-0001's
  novelty check, unclaimed. Re-run the prior-art check before publishing the claim.

- **This may not be buildable, and that is an acceptable outcome.** The honest floor: if the product
  algebra has no coherent multiplication, or the phase discipline cannot be kept sound under
  inference and gradual Casts simultaneously, the fallback is *exactly today's architecture* —
  ADR-0001's decidable Core + external tier, with the grade factors kept as the *parallel*
  mechanisms they are now. The unification is a hypothesis about elegance, not a dependency of the
  language shipping.

## Open questions

- Does `Q = U × R × Φ × D` admit a single associative multiplication that simultaneously gives QTT
  context arithmetic, effect-row unification, phase erasure, and Defect accumulation? (The core
  algebraic risk.)
- Can bidirectional inference (ADR-0005) coexist with the `Φ=spec` dependent fragment without an
  annotation explosion — i.e. is the "dial" ergonomic, or does full dependency drag its cost into
  the everyday Core?
- Is the `run ↛ spec` no-coercion law expressible and machine-checkable in the self-hosted
  `Φ=spec` checker itself (self-verification, ADR-0037), closing the loop?
- Does folding Lean in ever pay for itself, or is the external bottom permanent? (Deliberately left
  to a future ADR; coordinate with the native-proof-tier direction.)

See ADR-0001 (the split this revisits), ADR-0002/0008 (multiplicity-as-grade), ADR-0003 (unified
row), ADR-0005 (V on the row), ADR-0039/0046 (VC IR; search-vs-check), ADR-0044 (Defect grade),
`CONTEXT.md` (Grade, Quantale, Defect, Index, Core, Proof tier, Promotion, Effect row).
