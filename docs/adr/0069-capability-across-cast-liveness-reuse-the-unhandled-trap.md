---
status: accepted
---

# Capability-across-Cast liveness: reuse the `Unhandled` trap; multiplicity does not transport

When a first-class **Capability** crosses a gradual **Cast** and is later used after its
**Handler**'s prompt has died, the ADR-0010 layer-1 runtime trap that fires is
**`BoundaryError::Unhandled`** — the existing dynamic-pole trap, reused, not a new variant. The
trap enforces **E1** (frame-liveness) only; **E2** (multiplicity) *provably does not transport
across a Cast*. This ADR **amends ADR-0010**, whose prose called the trap "a sibling of
`CastFail`" — a use-site temporal trap is not a cast-site type trap, and the code already
overruled the prose.

## Context

ADR-0010 established capability-escape soundness as a grade-selected layered stack and left three
things open in its follow-up bullet, one of which was **"the runtime trap's exact
representation."** That is a paper decision hiding in the code (`artex-3u5`): make it deliberately
before `cast()` gets a capability arm and it is made by accident. Three ground-truth facts frame
the decision (all verified against the current tree, 2026-07-06):

- **The layer-1 trap is not unbuilt — it is `BoundaryError::Unhandled`** (`src/runtime.rs`, enum
  at :198, doc "ADR-0010 layer-1 trap"). It is *already reused for the sibling case*:
  `perform_directed` (:1491) surfaces instance-directed use of a Capability whose frame has
  popped as `Unhandled("capability for \`{effect}\` used after its handler returned (escape)")` —
  the payload already names the capability's effect, not a phantom unhandled op. Tested as a
  recoverable Failure, not a panic (:3171, :3228).
- **A Capability carries no provenance.** `Value::Capability { id: usize, effect: String }`
  (:62) — two fields. When the trap fires, the runtime knows the prompt `id` and the `effect`,
  but *cannot observe how the capability value reached the use site* (stored directly vs. Cast'd);
  the two are byte-identical values.
- **The two seams are distinct functions.** Seam A = `cast()` (:2085), the gradual Cast, today
  `Array[f32,N]`/`Dyn`/ZK-only — a `Type::Named` target answers `Unsupported`, so no capability
  crosses it yet. Seam B = `marshal_in()` (:463), the tier boundary — `Int`/`Bool`/`Str`/`Field`/
  `Dyn`/enum/struct, no Capability arm. They share only the `CastFail` (and `Unsupported`)
  variants, **not** one marshalling path; a Cast'd capability would extend `cast()`, already
  decoupled from the tier boundary. There is no accidental-coupling-in-`marshal_in` risk.

## Decision and rationale

**(a) The representation: reuse `BoundaryError::Unhandled`.** When a Cast'd capability is used
after its prompt dies, the trap IS `Unhandled` — the same variant, payload, classification, and
recovery as the already-shipped direct-use escape. This extends ADR-0010's one-mechanism thesis
("the resumption is the dual… reuses the same machinery") to the representation level: one
frame-liveness trap serves direct-use escape, Cast'd escape, and resumption escape. The alternatives
were gamed out on the canonical scenario (descend a capability to `Dyn`, stash it, let the `with`
pop, use it late) and rejected:

- **A new `PromptDead`/`CapabilityEscaped` variant** would promise the host a structural
  discriminant — "this capability escaped across a trust boundary" vs. "an effect was never
  handled" — that **the runtime cannot compute**. From `Value::Capability { id, effect }` the trap
  site cannot tell a Cast'd capability from a directly-stored one without adding a provenance field
  and threading it through the Cast. And the distinction is *how it got here*, not *what failed*:
  the failure (prompt dead) and the recovery (this capability is unusable) are identical either
  way. No host recovery path needs to branch on the cause — the containment guarantee for untrusted
  code is served by *catching a recoverable Failure at the Boundary at all* (untrusted code cannot
  crash the host), and audit only needs the human-readable message, which already differs. So a new
  variant buys an uncomputable discriminant for a difference recovery does not use.
- **A literal `CastFail` fired at the cast** is impossible for a liveness reason: at the cast the
  prompt is still *live*; the death happens later. "Fire at the cast" degenerates to *forbidding
  the descend* — which kills the exact use case ADR-0010 is built to enable (pass a capability into
  dynamic/untrusted code and trap it at use; ADR-0010 calls this "the decisive reason the stack
  cannot be static-only"). `CastFail`-at-the-cast survives only as a possible **static-layer**
  restriction (the scope-tag layer refusing to let a capability Cast to `Dyn` at all), which is
  layer 2's job, orthogonal to what represents the layer-1 runtime trap.

**Prose correction to ADR-0010.** Its Trap-classification bullet reads "across a Cast … a
recoverable Failure … a sibling of `CastFail`." That is loose: the trap is **`Unhandled`**, a
**use-site, temporal** trap (a perform finding a dead prompt), *not* **`CastFail`**, a **cast-site,
type/shape** trap. "Sibling of `CastFail`" should be read as "a recoverable boundary Failure *like*
`CastFail` — same trust-boundary containment role — but fired at the use site, in the `Unhandled`
family." The Cast succeeds; the trap fires later, at use.

**(b) E1 transports across the Cast; E2 does not.** The runtime trap enforces **E1**
(frame-liveness — is the prompt still installed?) and *structurally cannot* enforce **E2**
(multiplicity — has this been used more than its grade allows?). The reason is concrete, not
incidental: `Value::Capability` carries no use-count and the dynamic tier has no grade machinery,
so there is nothing to check against. Stated as loudly as the `CastFail` semantics: **a `lin`/`aff`
capability that descends to `Dyn` keeps zero use-count guarantee in the dynamic tier** — it may be
invoked any number of times while its prompt is live. This is *sound* (it never crashes; the E1
trap still fires the instant the prompt dies), but it means **linearity is a typed-region-local
property that degrades at the Boundary, not a global "exactly once."** This confirms ADR-0010's
E1/E2 split *in code* rather than prose: grades natively express E2 but not E1; the Cast erases the
static E2 witness with nothing dynamic to replace it.

**Scope line.** 3u5 records the E1/E2-degradation *fact*. The *policy* it raises — whether the
static/scope-tag layer should permit a `lin`/`aff` capability to descend across a Cast at all
(vs. forbid it, or consume-on-descend so the typed side cannot reuse it after handing it off) — is
**`artex-l5p`'s** (handler × resource/interruption soundness), not 3u5's. l5p inherits a stated
fact, not an open question.

**(c) Seam A and Seam B are separate.** Recorded as fact above: `cast()` (gradual Cast) and
`marshal_in()` (tier boundary) are distinct functions sharing only error variants; a Cast'd
capability extends `cast()`, and there is no coupling to marshal into the tier boundary.

## Consequences

- **The capability arm of `cast()` is now specified before it is built** (`artex-vd6` impl): a
  descending capability Cast produces a `Dyn`-boxed `Value::Capability`; a use after prompt death is
  `Unhandled`, caught by the host as a recoverable Failure. No new `BoundaryError` variant; no
  provenance field on `Value::Capability`.
- **l5p is sharpened.** It receives a scoped entry point: decide the *descent-permit policy* for
  graded capabilities, given E2 does not transport. It also inherits the one-mechanism framing —
  the shared resumption/capability liveness proof is over a single trap (`Unhandled`), not a family.
- **ADR-0010's "sibling of `CastFail`" prose is superseded** by the use-site/`Unhandled` framing
  here; its "runtime trap's exact representation" follow-up is resolved.
- **No code change lands with this ADR** — it is the deliberate paper decision the incumbent
  already implements for the sibling case; the Cast arm is future work (`vd6`) that now has its
  representation fixed.

## Pointers

ADR-0010 (capability escape = grade-selected layered stack; the trap this ADR names), ADR-0009
(Capability reification), ADR-0007 (`CastFail`/Schema-as-Cast), ADR-0004 (Failure vs Panic
taxonomy). `artex-3u5` (this decision), `artex-l5p` (descent-permit policy + broader soundness),
`artex-vd6` (capability-escape impl). Sources per ADR-0010: Brachthäuser et al. *Effects,
Capabilities, and Boxes* (OOPSLA 2022); de Vilhena & Pottier (POPL 2021, multiplicity as the
reasoning-preservation property).
