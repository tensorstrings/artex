---
status: accepted
---

# Handler × resource soundness: resource-safety is the multiplicity grade, extended to resumption capture

The soundness of handlers interacting with resources — under dropped, once, or multiply-resumed
continuations, and under interruption — is **not a new subsystem**. It is Artex's existing
**usage/multiplicity grade** (ADR-0002), applied to one more product: a resource captured across a
resumption boundary. The load-bearing rule is a single **grade-compatibility law** — *a resource's
usage grade must permit the multiplicity of every continuation that captures or is exposed to it* —
which is de Vilhena & Pottier's "multiplicity is the property that decides whether modular reasoning
survives," expressed in Artex's graded substrate. This is the **handler-side view of the same
`Grade ↔ Move` discipline** `artex-0hz` formalizes on the value side; they are one discipline, two
views.

## Context

`artex-l5p` (effects-spec open item (3)) is design-only: no resource / finalizer / linear-value
machinery exists in the language yet (verified 2026-07-06). It is a soundness ADR laid down before
the feature, like ADR-0069 fixed the escape-trap representation before `cast()` has a capability arm.
The ground is already prepared:

- **ADR-0002** made continuation multiplicity a **Grade** on the usage semiring: `0` (drop / never
  resume) / `1` (once — the affine default) / `ω` (multi-shot, opt-in, boxed).
- **`artex-0hz`** pins the `Grade ↔ Move` correspondence on values: `lin` = a no-abilities resource
  (no copy, **no drop** → used exactly once, explicitly consumed), `aff` = **has drop**,
  unrestricted/`many` = **has copy**; and the argument that the multiplicity-grade discipline
  enforces Move's resource safety.
- **ADR-0045** committed the re-execution model for multi-shot: a resumption re-runs the delimited
  body, so **prefix side effects repeat** ("sound for pure/search bodies only") — a documentation
  caveat this ADR promotes to a *typed* guarantee.
- **ADR-0069** resolved the escaping-capability dual: use-after-prompt-death is the `Unhandled`
  runtime trap (E1, frame-liveness), and across a Cast only E1 transports — E2 (multiplicity) does
  not.

## Decision and rationale

### 1. The grade-compatibility law (the thesis)

A resource carries a **usage grade** (`lin`/`aff`/`many`, i.e. the `Grade ↔ Move` ability set of
`0hz`); a continuation carries a **multiplicity grade** (`0`/`1`/`ω`, ADR-0002). They live in the
**same semiring**. The law: **a resource held across a continuation boundary of multiplicity `m`
must have a usage grade whose ability set covers `m`.** Concretely — the same table read two ways:

| continuation | requires the ability… | so the resource grade must be… |
|---|---|---|
| `ω` (multi-shot) | **copy** (the prefix re-runs → the resource is re-used per replay) | `many` — `lin`/`aff` **rejected** |
| `0` (droppable — a handler that may `resume-0`) | **drop** (the region may abort before consuming it) | `aff` or `many` — `lin` **rejected** |
| `1` (always resumes exactly once) | neither | **any**, including `lin` |

This is **not a new checker** — it is the grade algebra (ADR-0002/0005) applied to the
resource×resumption product. It reuses one semiring and keeps one soundness story, matching how
ADR-0069 reused the one trap.

### 2. The hazard matrix collapses under the law

- **Multi-shot resume × resource in the replayed prefix.** `with H { let f = open() … flip() … }`
  where `flip` resumes twice re-runs `open()` per replay (ADR-0045). Under the law this is
  `lin/aff × ω` = a **static grade violation**. ADR-0045's "pure bodies only" caveat becomes a
  *typed* guarantee: only a `many` (copyable, idempotent/shareable) resource may sit in a multi-shot
  region's replayed prefix.
- **Dropped continuation (`resume-0`) × resource.** A region that acquires a resource then aborts
  strands it. Split by grade: an **`aff`** resource *has* a drop → its finalizer runs on abort (see
  §4); a **`lin`** resource has *no* drop → holding it across a **droppable** perform (an op whose
  handler can `resume-0`) is a **static error** (it would leak), *unless* the perform is mult-`≥1`
  (always resumes). This is exactly de Vilhena & Pottier "soundly handling linearity" — the same law
  as the multi-shot case, on the *drop* axis instead of the *replay* axis.
- **Escaping capability × resource.** Covered by ADR-0069: a capability that outlives the handler
  owning a resource traps as `Unhandled` (E1) *before* it can touch the released resource; the
  resource was finalized on handler exit (§4). No new mechanism.
- **Interruption.** Cancellation delivered at a checkpoint (ADR-0060) is **externally-triggered
  drop** — the *same* finalizer machinery as `resume-0` (§4). Impl is `zm9.4`'s.

### 3. Descent across a Cast: permit, but weaken the grade explicitly

`artex-3u5` punted here: may a `lin`/`aff` capability (and, through it, a resource) descend across a
gradual Cast, given E2 does not transport (ADR-0069)? **Permit the descent, but the multiplicity
weakening must be explicit.** A *bare* descent of a `lin`/`aff` capability to `Dyn` is a **static
error**; the surrender of the grade must be written (`… as many Cap`, then descend), so linearity is
never lost *silently* — unlike E1, which degrades to a *trap* across the Cast, E2 degrades to a
silent *nothing*, and a silently-downgradable `lin` is a lie. This reconciles the two half-right
instincts: descent stays permitted and symmetric with how types descend freely (the gradual
instinct), while `lin` stays honest (the linear-types instinct). The load-bearing consequence:
**resource safety across a Cast rides E1 (frame-liveness, which transports as the `Unhandled` trap)
+ finalizers + handler idempotence — never E2.** A resource-guarding capability that a Cast might
carry must therefore scope its resource to the *prompt* (finalize on handler exit / abort /
interrupt) and make its handler idempotent, never lean on the multiplicity grade for safety. A
double-use *while the prompt is live* in dynamic code is then a *contract* violation the idempotent
handler absorbs (a recoverable Failure), not memory-unsoundness — the correct gradual boundary.

### 4. The finalizer invariant, and where l5p stops

**Invariant (l5p states this):** a region that acquires an `aff`/`many` resource and then either
**drops** its continuation (`resume-0`/abort) or is **interrupted** must run that resource's
finalizer **exactly once, in reverse acquisition order**, before control leaves the region.
Interruption and drop are **one mechanism** (interruption = externally-triggered drop). `lin`
resources never reach this path — the grade discipline (§2) forbids holding one across a droppable
perform, so it is consumed on every surviving path by construction.

**Scope boundary.** l5p commits the *law* and the *invariant* only. It **defers**:

- the **delivery / unwinding mechanism** (which frame receives an interrupt, how the stack unwinds
  running finalizers) → **`artex-zm9.4`** (Interruption unwinding), which now has a soundness spec to
  build to instead of an open question;
- the **surface construct** that registers a finalizer (`ensure`/`defer`/`acquireRelease`/`Scope`,
  or a `Drop`-style automatic finalization) → a future bead **gated on `artex-0hz`**, because a
  finalizer *is* the `aff` **drop** ability — it cannot be soundly designed until the `Grade ↔ Move`
  value discipline that defines drop is formalized. Pinning it here would front-run `0hz`.

## Consequences

- **One discipline, two views, cross-linked.** l5p (this ADR, the handler/resumption side) and
  `artex-0hz` (the value/Move side) are the same grade discipline. 0hz's ability table *is* the
  right column of §1's law. Resolving one sharpens the other; they should be read together.
- **`zm9.4` is unblocked** with a stated invariant (finalizers run reverse-order-once on drop and
  interrupt, one mechanism).
- **The surface-construct bead is gated on `0hz`**, not merely "future" — a principled deferral.
- **ADR-0045's "pure bodies only" caveat is now a typed guarantee** (§2, the `× ω` case).
- **No code lands with this ADR.** It is a forward-looking soundness law; the resource/finalizer
  machinery is future work whose representation and grade-discipline are now fixed.
- **Open:** the mechanized soundness proof (the shared resumption/capability/resource argument over
  one grade law); the exact usage-semiring values and their composition (shared open item with
  ADR-0004); whether MET (ADR-0010 layer 3) is needed for the ergonomic ceiling once the surface
  construct lands.

## Pointers

ADR-0002 (multiplicity as a grade — the semiring this law reuses), ADR-0045 (re-execution model; the
`× ω` caveat this types), ADR-0069 (escape trap; E1 transports, E2 doesn't; the descent policy's
foundation), ADR-0010 (escape-soundness stack; layer 3 / MET as the ceiling), ADR-0009 (Capability
reification — the escaping dual), ADR-0060 (structured concurrency; interruption delivery),
ADR-0004 (Failure/Panic/Interruption taxonomy; the open semiring-values item). Beads: `artex-l5p`
(this decision), `artex-0hz` (the value-side `Grade ↔ Move` partner), `artex-zm9.4` (interruption
unwinding — inherits the finalizer invariant), `artex-vd6` (capability-escape impl), the future
finalizer-surface bead (gated on `0hz`). Sources: de Vilhena & Pottier, *Soundly Handling
Linearity* (POPL 2021); Affect (Iris, POPL 2025); Tang et al., *Modal Effect Types* (OOPSLA 2025).
