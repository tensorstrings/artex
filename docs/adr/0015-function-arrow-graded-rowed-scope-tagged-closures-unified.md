---
status: accepted
---

# The function arrow is graded, effect-rowed, and scope-tagged; closures unify with capabilities & resumptions

Artex is **functional** (not object-oriented). Its function arrow is a single construct
whose **Grade** (call-multiplicity), **Effect row**, and **scope-tag** place it anywhere
on the gradient. A **Function reference** (names a top-level `fn`, captures nothing) is
always first-class and free. A **Closure** (captures locals) is the third face — with the
**Capability** and the **Resumption** — of one *reified, graded, scope-tagged* behavior:
**second-class & compiled-away by default, first-class only by boxing**, with escape
governed by the *same* grade-selected layered stack already committed in ADR-0010.
Functions are **uncurried** (multi-argument); currying is deferred.

## Context

Self-hosting (`artex-bj6`) forced the question the surface had dodged: Artex's *real*
function model. The Rust front end has only top-level `fn` items — no lambdas, no
first-class function values — so growing the self-hosted language (`artex-j9n`) toward
real Artex made "does Artex get closures, and how?" unavoidable. Two prior decisions
constrain the answer hard: ADR-0002 (multiplicity is a **Grade**; one-shot default,
multi-shot opt-in/paid-for) and ADR-0009/0010 (a **Capability** is a reified behavior;
its **Escape soundness** is a grade-selected layered stack — static scope-tag in the
typed region, a runtime trap at the **Cast** **Boundary** — and "the resumption is the
dual, one mechanism governs both"). A naive "add lambdas" would either duplicate that
escape machinery or break the compile-away the effect lowering (ADR-0006) depends on.

A survey of Rust / OCaml / Lisp / Haskell showed the function model is not one switch but
several **independent axes**, each language picking a point: capture (none / lexical),
call-count (`FnOnce`/`Fn`; Linear Haskell `%1->`), escape/class (Effekt second-class
"blocks" vs OCaml/Lisp always-boxed-GC'd; Haskell `ST s`'s `forall s` region; Rust
lifetimes / `Box<dyn Fn>`), effects-on-the-arrow (Haskell `IO`; Koka/Effekt rows), and
currying (OCaml/Haskell yes; Rust no). Crucially, **every one of those axes is something
Artex already has machinery for** — they are projections of one graded, effect-rowed,
scope-tagged arrow, not rival designs to choose between.

## Decision and rationale

- **Functional, not OO.** Nothing in ADRs 0001–0014 points at classes; "objects" in
  Artex means **object-*capabilities*** (security), and a **Handler** already supplies
  OO's dynamic-dispatch / dependency-injection role (ADR-0009). Adding classes would
  fight the effect system for the same ground.
- **Split "first-class functions" into two terms.** A **Function reference** captures
  nothing, never escapes, lowers to a code pointer — always first-class, zero machinery.
  A **Closure** captures locals and *can* escape. Only the second costs anything; keeping
  them distinct is what makes "should Artex have closures?" tractable.
- **The arrow carries a Grade, an Effect row, and a scope-tag** — reuse, not new
  mechanism. Call-multiplicity is the *same* semiring as **Continuation multiplicity**
  (so `FnOnce`/`Fn` and Linear Haskell's `%1->` fall out as `lin`/`ω` arrows); effects
  ride the existing **Effect row** (ADR-0008); lifetime/region is the **scope-tag**
  `Cap[H, s]` of ADR-0010 (Haskell `ST s`'s `forall s` and Rust lifetimes are the same
  device).
- **A Closure is the third face of the reified-behavior family.** ADR-0010 already says
  the Capability and the Resumption are duals under one escape mechanism; the Closure
  joins them. **Second-class & compiled-away by default** (Effekt "blocks" — preserving
  the ADR-0002/0006 compile-away guarantee), **first-class only by `box`** (the *same*
  box/unbox of ADR-0010), escape via the grade-selected stack (static scope-tag in the
  typed region; box + runtime prompt-liveness trap across a **Cast** at the dynamic
  **Pole** — which is exactly OCaml/Lisp's always-boxed-GC'd behavior). So the closure
  *slides along the gradient*: a scoped compile-away block at the typed pole, a boxed
  GC'd value with a runtime trap at the dynamic pole.
- **Uncurried, multi-argument; currying deferred.** Currying attaches the **Effect row**
  to the innermost arrow, so effects would fire only on full application — opaque, and
  Koka/Effekt stay uncurried for exactly this reason. Partial application *is* closure
  creation, so currying-by-default fights the compile-away default. It is pure,
  separable sugar over the closure machinery and can be added later without reopening
  this ADR.
- **What is deliberately *not* borrowed:** Lisp's unrestricted multi-shot/`call/cc` as
  default (ADR-0002 made multi-shot the paid-for opt-in) and OCaml/Lisp's *mandatory*
  boxing (Artex keeps the compile-away default).

## Consequences / open

- **Build order (forced, like ADR-0010's).** *Now:* **top-level recursive named
  functions + calls** — the capture-free baseline that needs zero closure machinery — in
  the self-hosted language (`lang.ax`) and the Rust front end as it grows. *Later:*
  Function references (capture-free function values), then boxed Closures riding the
  ADR-0010 scope-tag/box/trap stack. Closures cannot precede the layer-2 box they reuse.
- The self-hosted `tc.ax` gains a `Call` rule now; full definition-level checking
  (arity/existence across all defs) wants map iteration (`keys`) — filed as follow-up.
- A function value's type is `(T1, .., Tn) -G-> R <Row>`: arguments, a multiplicity
  **Grade** `G` on the arrow, a result, and an **Effect row**. Exact surface syntax for
  the grade and the closure literal rides ADR-0007's sigil budget — to be specced when
  closures are built, not now.
- Currying / partial application remain an open ergonomics question, gated on closures.
- This makes ADR-0010's "one mechanism governs both" literally "one mechanism governs
  three" (closure, capability, resumption) — the unification to preserve in later specs.
