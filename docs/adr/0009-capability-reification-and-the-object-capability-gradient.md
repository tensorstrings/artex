---
status: accepted
---

# Capability reification and the object-capability gradient

A **Capability** is a first-class handle to an installed **Handler** instance: second-class/anonymous by default (ambient, compiled away), first-class/named on opt-in. The same reified handle, under an opt-in **object-capability discipline** (no ambient authority + *sealed* = unforgeable + **Grade**d), delivers least-privilege security — and ambient-authority ↔ object-capability is *itself* a **Gradient** spanned by one mechanism.

## Context

ADR-0003 unifies effects, errors, and capabilities onto one row; ADR-0006 specializes lowering when "capabilities are second-class in scope." Neither pinned *whether or how* a capability becomes a first-class value, nor whether Artex offers object-capability (ocap) security. The question surfaced while locking effect declaration (`artex-e7x`): a user intuition that "provided vs performed" needs distinguishing turned out to point not at a row marker but at this reification axis.

## Decision and rationale

- **A Capability is a first-class handle to an installed Handler instance.** *Default — second-class & anonymous:* `with H { }` installs an ambient handler; operations resolve to the nearest enclosing instance, are evidence-passed, and compile away (ADR-0006); no value, no name. *Opt-in — first-class & named:* `with h = H(args) { }` binds the instance to a Capability value `h` that may be named, passed, stored, returned; performing is instance-directed (`h.op(args)`). This is the ADR-0002 shape — cheap second-class default, paid-for first-class opt-in — now applied to capabilities, so resumptions and capabilities share **one meta-principle: second-class by default, first-class opt-in, paid-for.**
- **Named instances fall out** of reification: multiple `State[Int]` live simultaneously, disambiguated by Capability values rather than by ambient resolution. The same mechanism is the substrate for dependency injection and handler-as-value plugins (cf. the DynSpire prior art — a runtime-loaded plugin *is* an externalized capability).
- **Object-capability discipline is an opt-in mode, not the global default.** Within it, authority flows *only* through Capability values (no ambient performing), capabilities are **sealed** (unforgeable — no public constructor; obtained by grant or by an authorized install), and they propagate explicitly. It is built from machinery already committed: sealed-by-default types (unforgeability), the effect row (tracks required authority), and **grades** for quantitative authority — `lin` = single-use/consumable, `aff` = revocable/at-most-once, `ghost` = compile-time-only permission that erases (static least-privilege, zero runtime token).
- **The grade selects the enforcement point.** A `ghost` capability is *static* ocap — checked then erased (free, but only as strong as the type system); a runtime-graded capability is a *dynamic* unforgeable token (a value is actually passed). This is the same static-prove-vs-runtime-check split as the **Cast** at a **Boundary** and the verification gradient — applied to authority.
- **Ambient-authority ↔ object-capability is itself a Gradient**, spanned by one mechanism (sealed, graded, reified capabilities): ambient convenience at the dynamic pole, least-privilege at the strict pole, dialed by sealing + grade. Security is the thesis one axis over, not a bolted-on feature — and the dynamic↔typed **Boundary** (loading an untrusted plugin) is the natural place to opt into ocap.

## Consequences / open

- Resolves the `e3w` marker question: there is **no** provided/performed marker on the row; the genuine distinction is reification, recorded here.
- **Escape soundness is the open obligation.** A first-class Capability can outlive its handler's scope (a stored handle invoked after the handler returns) — the dual of an escaping multi-shot resumption. It must be bounded by grades (`lin`/`aff`), region/modal typing, or a runtime "handler already returned" trap. Tracked with the handler-soundness work (`artex-l5p`); informed by Modal Effect Types (arXiv:2407.11816) and Effekt boxing.
- Instance-directed performing (`h.op`) adds a second performing surface alongside ambient `op`; the exact surface details ride the ADR-0007 core/sugar scheme.
- **ADR-0005's V is now precisely "a static-identity Capability"** — a reified V-structure resolved by identity — which this ADR makes literal.
