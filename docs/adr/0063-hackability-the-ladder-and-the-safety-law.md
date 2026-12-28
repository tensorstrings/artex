---
status: proposed
---

# Hackability — the ladder and the safety law

**Status: Proposed**

> **Rung 2 is built by ADR-0244 (2026-12-27)** for macros that are templates: the check after an expansion is the
> whole front end.

## Context

Artex's identity is the **Gradient**: one mechanism sliding between opposed **Pole**s
(dynamic↔typed, interp↔AOT, unverified↔proven, exact↔inexact, CPU↔exotic). A standing
project goal is that a *user* — not only the designer — can move those sliders, and further,
can hack the language to *behave differently, be something else, or fulfil another role*.

This is **hackability**, and it must be distinguished from **extensibility**. Extensibility is
*adding* things the designer anticipated (a new library, a new instance). Hackability is
*changing* things the designer did not anticipate — up to and including the rules themselves.
Most languages conflate the two, pick one rung of hackability, and hardcode the rest.

Hackability is not one capability. It fractures into a ladder of distinct capabilities that
trade off against each other and against soundness.

### The ladder (weakest → most dangerous)

1. **Surface syntax.** Add notation, operators, literals, DSLs. Changes how you *spell*
   things; moves no core tension. Cheap and safe. (Racket reader macros, Rust `macro_rules!`,
   Lean `syntax`/`notation`.)
2. **Elaboration / desugaring.** Control how a surface construct *lowers* into the core — add a
   *meaning* and its translation. Typed, hygienic, staged macros live here. Critical property:
   extensions still bottom out in the *same fixed kernel*, so soundness holds by construction.
   This is the sweet spot most modern designs aim for.
3. **Static semantics.** Add a *new kind of static check* — a new type-system feature, a new
   flavour of refinement — that participates in inference and error reporting as a first-class
   citizen. This is where "move the slider on a core tension" actually lives, and almost nothing
   does it well. **The open frontier.**
4. **Operational semantics.** Change *how programs run* — swap eager for lazy, insert a
   scheduler, change the memory model, redefine what a call *is*. Metaobject protocols did a
   dynamic, unsafe version. Almost no statically-typed language exposes this without becoming
   unanalyzable.
5. **Metatheory.** Weaken or strengthen the *guarantees*: turn off totality for a module, add a
   new effect to the effect algebra, introduce a new substructural discipline, change the
   coherence law the kernel enforces. Deepest and most dangerous; essentially unexplored in
   production languages.

The design failure to avoid: picking one rung and hardcoding the rest. The goal is a
principled story for *each* rung, plus a way to stop higher-rung hacks from silently corrupting
lower-rung guarantees.

## Decision

Adopt one **safety law** and one **enabling architecture**, and route every rung through them.

### The safety law

> **A hack is safe exactly when it is (a) *reified* as an ordinary in-language value, (b)
> *scoped* so its effect is bounded and *visible in the types/effects*, and (c) *validated* by a
> small trusted core that the hack itself cannot modify.**

Corollaries:
- **Effects** deliver (a) and (b) for *operational* semantics: a **Handler** reinterprets the
  meaning of **Operation**s within a scope, and that reinterpretation is a value carried on the
  **Effect row** — visible, typed, local (ADR-0002/0003/0006/0045).
- The **trusted-kernel / untrusted-elaborator split** delivers (c) for *static* semantics: the
  elaborator may be arbitrarily hacked because whatever it produces is re-checked by a small
  fixed kernel. Artex already commits to this shape in **ADR-0054** (native proof tier: a small
  total `.ax` kernel re-checks certificates emitted by untrusted search) and **ADR-0046** (the
  honest floor: *search* is native/untrusted, the *check* is trusted).
- **Staging** delivers compile-time hacking under the same discipline: a stage-0 program decides
  which stage-1 program exists, kept sound by typed brackets/escapes.

### The enabling architecture

A **tiny re-checking kernel**; a **fully open, metaprogrammable elaborator** above it; **effects**
as the user-facing knob for operational semantics; **staging** as the user-facing knob for
compile-time behaviour; and **every hack above the kernel required to either produce
kernel-checkable output or carry an explicit, type-recorded admission that it is stepping outside
the guarantee.** Moving a slider on a core tension becomes *itself* an in-language, typed, scoped
act rather than a fork of the compiler — and the kernel's fixedness is what stops any one slider
from breaking the others.

### Per-rung realization in Artex

| Rung | Mechanism in Artex | Status |
|---|---|---|
| 1 surface | metaprogramming reader/`syntax` (ADR-0042/0043) | designed, unbuilt |
| 2 elaboration | typed hygienic macros → the fixed core (ADR-0042/0043 + core/sugar ADR-0007) | designed, unbuilt |
| 3 static | **certified extension**: a user rule ships a discharge obligation the kernel proves — leverages the *shared program/proof language* (unified kernel `fa6.1`/ADR-0059 + native proof tier `s7c`/ADR-0054) | **frontier** |
| 4 operational | **effect handlers** — already the disciplined, typed, scoped form of "override how this runs"; plus the compilation-tier dial (ADR-0022/0058) | partial (effects real; multi-shot cliff ADR-0045 open) |
| 5 metatheory | **quarantined `unsafe`-for-metatheory** — a loud, typed, recorded admission; the extension carries a **trust Grade** riding the verification gradient | to design |

### The distinctive Artex bet

Rungs 3 and 5 ride the **same verification Gradient** as everything else. An extension is not
merely "allowed" or "forbidden"; it carries a **trust Grade**: `proven-sound` (it shipped a
kernel-discharged obligation) at one **Pole**, and a **loud, typed, quarantined admission** at the
other (the user stepped outside the guaranteed fragment, and the type system *records* that so
the corruption cannot silently propagate). This is the `unsafe`-analog for the *metatheory*. It is
the same grade-as-honesty move Artex already uses for **Defect** (ADR-0044), capability escape
(ADR-0010), and proof strength — now applied to *the rules themselves*.

## Consequences

**Hackability is in direct tension with four earlier grails; each is *priced*, not ignored:**

- **⟂ analyzability / tooling.** If a user can redefine application, an external tool cannot know
  what a call does. Resolution: *scoped, declared* hacks — the hack is visible in the
  types/effects, so tools see "this region has custom semantics" instead of being globally
  defeated. (Slice: extension legibility.)
- **⟂ soundness.** Rungs 3–5 can invalidate guarantees. The only scalable answer is the
  trusted-kernel pattern (hacks are re-checked) or certified extension (hacks carry proofs).
  Anything that lets a user add an axiom *without* a discharge obligation lets them lie to the
  checker — hence rung 5 is quarantined, never silent.
- **⟂ character / coherence.** Maximal hackability risks the Lisp curse: every codebase a private
  dialect no one else can read. Mitigation: hacks are *legible and bounded* — an extension
  declares its rung and its change/preserve contract.
- **⟂ cost model.** Changing evaluation strategy or dispatch voids the portable cost model
  locally. Same resolution: scope it, type it, declare it (the region's **Enriching category V**
  and effect row record the change).

**Adopted:** the safety law and the enabling architecture as project doctrine; the ladder as the
vocabulary for scoping hackability work (see the epic and its rung-mapped slices).

## Open questions / frontier

- **Rung 3 is genuinely unsolved, not merely unbuilt:** letting a user add a *new static-typing
  discipline that composes with the existing ones* (inference + error reporting) soundly. Effects
  handle operational hacking; the kernel pattern handles validation; but *user-defined
  type-system features that compose* is where the theory runs out. This is the frontier worth
  staring at, and Artex's shared program/proof language (ADR-0059 + ADR-0054) is the strongest
  available lever on it.
- **Typed reflective tower / typed MOP:** a reflective layer that is *itself* statically checked,
  so hacking dispatch/elaboration does not blow a hole in soundness. Related to the
  reflexive-object seam (`artex-kig`). Nobody has this cleanly.
- **The quarantine's algebra:** exactly how a rung-5 admission propagates through the grade/effect
  system — what a caller of quarantined code inherits, and how a re-established proof can *lift* a
  region back out of quarantine.
- **Interaction with the compilation gradient:** a rung-4 handler that changes evaluation strategy
  must compose with the tier dial (ADR-0058) without semantic drift (ADR-0033).

## Pointers

- Safety-law substrates: ADR-0002/0003/0006/0045 (effects/handlers), ADR-0054 (trusted kernel /
  re-check), ADR-0046 (honest floor: search native, check trusted).
- Certified extension: ADR-0059 (unified kernel — shared program/proof language), `s7c` epic
  (native proof tier).
- Dials as hacks: ADR-0022/0058 (compilation position), ADR-0044 (exactness/Defect), ADR-0005
  (Enriching category V), ADR-0010 (capability escape).
- Syntax/elaboration/staging: ADR-0042/0043 (metaprogramming, hygiene), ADR-0007 (core/sugar).
- Reflexive seam: `artex-kig`.
