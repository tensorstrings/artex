---
status: proposed
---

# Quarantined metatheory hacking — a loud, typed, recorded admission (rung 5)

**Status: Proposed** — realizes rung 5 of ADR-0063 (hackability).

> **Demonstrator landed (artex-4xc.6).** The propagation algebra — flagged below as "the crux to
> prototype" — is realized in `compiler/selfhost/admit.ax` (+ `admit_demo.ax`): admissions are
> **per-property** sets (`totality`, `soundness`, …), **propagate** up the call graph
> (`effective` = own ∪ ⋃callees − discharged, with a cycle guard) so a `totality`-pure caller
> **statically refuses** to depend on an admitting region (`membrane_ok`), and are **liftable** —
> `lift` re-establishes a property once the proofck kernel discharges the obligation (a valid proof
> lifts `app` out of quarantine; a tampered one leaves it `assumed`), with a whole-program
> `audit_count` trust-debt ledger. Per-property precision is exact: `calc` (inherits `soundness`
> from an unproven rung-3 domain) does *not* trip a `totality` membrane. Still design-work: the
> `admit(...)` surface syntax + grade-quantale `Φ`-axis integration (this models the algebra as data,
> not yet a parsed grade), per-call vs per-module granularity, and the optional `Admit` row operation
> for scoped discharge.

## Context

Rung 5 is the deepest and most dangerous form of hackability: weaken or strengthen the
*guarantees* themselves — turn off totality for a module, admit an axiom, add a new effect to
the effect algebra, introduce a new substructural discipline, or change a coherence law the
kernel enforces. Forbidding it makes the language rigid; allowing it *silently* lets a user lie
to the type checker. The safety law of ADR-0063 demands the third path: **not forbidden, but a
loud, typed, quarantined act the type system records, so corruption cannot silently propagate.**

## Decision

### Quarantine is a trust factor on the grade
Stepping outside a guaranteed fragment marks the region with a **trust/soundness factor** on the
**Grade** (consistent with the product quantale of ADR-0059, `Q = U × R × Φ × D` — this is the
`Φ`/trust axis). It appears in the signature (**visible**), and it is the same grade-as-honesty
move Artex already uses for **Defect** (ADR-0044) and capability escape (ADR-0010).

### Per-property, not one boolean
Quarantine is **indexed by which guarantee was surrendered** — `admit(totality)`,
`admit(soundness)`, `admit(decidability)`, `admit(coherence:<law>)`, etc. A region that gives up
totality but keeps memory-safety is quarantined *only* for totality. This precision is what keeps
the mechanism from being uselessly viral.

### Propagation and the membrane
A caller of quarantined code **inherits** that region's admissions (per property) unless it
**re-establishes** the guarantee by discharging the admitted obligation. Consequently a
verified-pure core can **statically refuse to depend on** code carrying a given admission — a
real soundness membrane, not a lint.

### Liftable (the gradual climb, applied to the rules)
A quarantined region can be **lifted** back to `proven` for a property once a later proof
discharges the admitted obligation — the same gradual-verification climb Artex uses for value
refinements, now applied to the metatheory. This gives a migration path: admit now, prove later.

### Naming
The surface marker is **`admit`** (e.g. `admit(totality) { … }`), with `assumed` as the grade
adjective. We avoid `unsafe` — it carries Rust's *memory*-specific baggage, and Artex already
prefers precise renames (Defect→Panic, ADR-0004). `admit` reads as "admitted without proof,"
matching `proofck.ax`'s existing `PfAxiom` leaves.

### Reuses the existing axiom ledger
`admit` at the type level is the reflection of `proofck.ax`'s **`PfAxiom`** term-level honesty
valve (ADR-0054): an admitted obligation is an auditable ledger entry, now surfaced in the type
so it propagates and can be excluded.

## Consequences

- **Concretely delivers "totality by choice"** (a named grail): a module opts out of totality via
  `admit(totality)`, and callers see it.
- **Unifies the dangerous rungs:** an unproven rung-3 domain (ADR-0065) is `admit(soundness)`
  and/or `admit(decidability)`; a law-changing rung-4 handler is `admit(coherence:<law>)`.
- **Nothing is forbidden; everything dangerous is labeled and propagated** — the honest design
  the safety law requires.

## Open questions

- **The propagation algebra** is the key design work: exactly what a caller inherits per
  property, granularity (per-call? per-module?), and how re-establishment lifts it. Too coarse →
  viral and ignored; too fine → unenforceable. This is the crux to prototype.
- **Interaction with effects/capabilities:** is `admit` best modeled purely as a grade factor, or
  partly as an `Admit` operation on the effect row (so handlers can *discharge* an admission in
  scope)? Leaning grade-factor for propagation + an optional row operation for scoped discharge.
- **Tooling:** the LSP must make "this region is `assumed` for X, inherited from Y" legible
  (ties to the X-legibility slice).
- **Auditing:** a whole-program report of every live admission (the ledger), so trust debt is
  measurable.

## Pointers
ADR-0063 (ladder + safety law), ADR-0065 (rung 3 — unproven domains quarantine here), ADR-0059
(grade quantale — the trust factor), ADR-0044 (Defect grade), ADR-0010 (capability escape),
ADR-0054 / `proofck.ax` (`PfAxiom` ledger), ADR-0004 (Panic rename precedent).
