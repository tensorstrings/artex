---
status: proposed
---

# Extensible static semantics — user-defined type features that participate in inference (rung 3)

**Status: Proposed** — realizes rung 3 of ADR-0063 (hackability). Research program, not a tracer bullet.

> **First spike landed (artex-4xc.4).** A units-of-measure constraint domain
> (`compiler/selfhost/units.ax` + `units_demo.ax`) demonstrates the four-fold end-to-end: it
> **infers** (velocity `[1,-1]` is derived from distance/time, units flow through `let`s — not a
> post-hoc pass over annotated types), **surfaces errors** (`metres + seconds` is a first-class
> dimension mismatch carrying both units), is **sound** (the domain ships a `[vc, pf]` obligation
> the proofck kernel discharges — `proven` vs `quarantined` on a tampered proof), and **declares
> decidability** (unit unification over ℤ²), reported by a legibility footprint. Still open (the
> general result): >2 base dims, Nelson–Oppen cooperation with the *core* solver (the spike runs
> alongside it), the four-way composition (domain × gradual × graded × effects), and a soundness
> obligation that is the domain's actual lemma rather than an illustrative kernel-checked VC.

## Context

Rung 3 of the hackability ladder (ADR-0063) is the one almost nothing does well: let a *user*
add a **new static-typing discipline** — a new check, refinement kind, or type-system feature —
that **participates in inference and error reporting as a first-class citizen**, soundly. This
is where "move the slider on a core tension" actually lives.

We explicitly reject the scoped dodge (a user pass that only generates obligations *over
already-inferred types*). That is safe but it is not rung 3 — it does not compose with inference.
This ADR commits to the real frontier.

## Decision

### The architecture: extensible constraint-based inference + open elaborator
Inference is framed as **constraint generation + solving over a pluggable constraint domain**
(the shape GHC's `OutsideIn(X)` uses: type inference parameterized over an extensible constraint
solver `X`), combined with the **open-elaborator-to-kernel-terms** pattern (Lean 4: user
elaboration participates in inference, sound because its output is re-checked by a fixed kernel).

A user registers a **constraint domain** as an ordinary `.ax` extension providing:
1. **generation rules** — how the feature's constructs emit constraints during inference;
2. **a solver** — how those constraints are discharged / propagated / simplified, cooperating
   with the core solver (Nelson–Oppen-style cooperation across domains);
3. **error surfacing** — how unsatisfiable constraints render as diagnostics (counterexamples,
   like the SMT path today);
4. **a soundness obligation** — a proof, discharged by the trusted kernel (ADR-0054), that the
   domain's rules preserve type soundness.

Because a domain plugs into the *core* constraint framework, it genuinely composes with
inference and errors — not a post-hoc pass. Because everything ultimately elaborates to core
terms the kernel re-checks, soundness is preserved by the safety law of ADR-0063 (reify / scope
/ re-check).

### The distinctive Artex bet: soundness *and decidability* are trust-graded
Two obligations ride the verification **Gradient** as **Grade**s on the registered domain:
- **Soundness grade:** a domain that ships a kernel-discharged soundness proof is `proven`; one
  that does not is `quarantined` (ADR-0066 / rung 5) — it still runs, but its verdicts are
  marked untrusted and the quarantine propagates.
- **Decidability grade:** a domain must **declare** whether it preserves decidable inference. A
  domain that cannot (its solver may loop / inference becomes undecidable) is `quarantined` for
  decidability — the type system records that this region can defeat the LSP/optimizer, rather
  than silently doing so.

This turns the two things that make rung 3 dangerous — unsoundness and undecidability — into
*declared, propagated, liftable* properties instead of global catastrophes.

### Scope of the first target
The research program lands on one genuinely inference-integrated user feature end-to-end —
candidate: **units-of-measure** or **typestate/protocol** as a registered constraint domain —
proving it (a) participates in inference (units inferred, not just checked), (b) surfaces good
errors, (c) is sound (kernel-discharged), (d) preserves decidability. Then generalize the
registration interface.

## Consequences

- Users add domain-specific *type systems* (units, typestate, information-flow, dimensional
  shape) as `.ax` extensions that infer and report like built-ins — the strongest form of
  "be something else."
- **Depends on** the compiler-as-framework hook (hackability X-kernel slice, `artex-4xc.7`) and
  the native proof kernel (ADR-0054 / `proofck.ax`, first cut landed as `s7c.2`).
- **Prices the tensions honestly:** analyzability is preserved because a domain declares its
  decidability grade; soundness because it carries a proof or is quarantined; character/coherence
  because a registered domain is a legible, declared artifact (X-legibility slice).

## Open questions / genuine frontier

- **The uncharted combination:** extensible constraint solving × **gradual** typing (Cast /
  Siek–Taha consistency) × **graded** types (the quantale) × the **effect row**. Each pairwise
  interaction is hard; the four-way composition — where a user constraint domain must interact
  soundly with consistency-at-Casts and with grade/effect constraints — is genuinely open. This
  ADR sets the architecture and the first target; it does not claim the general result.
- **Cooperation semantics** between the core solver and a user domain (completeness of the
  combined procedure; ordering; termination of cooperation).
- **What "participates in error reporting" guarantees** — blame/counterexample quality when a
  failure straddles core and user domains.
- **Lifting** a decidability/soundness quarantine once a domain is later proven.

## Pointers
ADR-0063 (hackability ladder + safety law), ADR-0066 (quarantine / rung 5), ADR-0054 (trusted
kernel), ADR-0039 (VC IR), ADR-0059 (unified kernel — shared program/proof language), ADR-0001
(decidable Core). Prior art: `OutsideIn(X)` (extensible inference), Lean 4 (open elaborator).
