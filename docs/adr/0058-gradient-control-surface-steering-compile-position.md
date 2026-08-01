---
status: proposed
---

# The gradient control surface: steering compile position per-program and per-Region

Artex realizes one Dynamic↔AOT gradient through **one mechanism** — interpret → bytecode/VM →
JIT → AOT (ADR-0017/0022/0029), traversed at runtime by hotness. This ADR fixes the *control
surface*: the directives and annotations by which a developer **steers where code sits on the
gradient**, at whole-program granularity (a build/run intent — "compile everything now") and at
per-**Region** granularity (a request pinned to a span of code), **without changing observable
semantics**. The default is unchanged: the adaptive JIT decides (ADR-0022). A steering request
is a *hint about compile position*, never a *change of meaning* — the fixpoint / no-semantic-drift
guarantee (ADR-0033, ADR-0018) holds by construction, and is *verified* where a force-AOT request
is honored.

## Context

The compilation gradient is a target axis of the language (CONTEXT: *Gradient / Pole / Region /
Boundary / Cast*, "the compilation gradient (target)"). Today the position a program occupies is
chosen for it:

- The **adaptive JIT** (ADR-0022) traverses the gradient *by hotness* — interpret cold, compile
  the whole scalar core once it crosses a `warmup` threshold. The knob is a build-time integer
  (`build_with_warmup(n)`); there is **no source-level surface** and the granularity is coarse
  (the whole scalar set, one global cold-call count).
- The **scalar Boundary** (ADR-0018) is where a dynamic caller crosses a **Cast** to a compiled
  callee; kernel selection is **all-or-nothing** for the scalar set, with fallback to interpreting
  on any un-lowerable form. This fallback is exactly what makes steering *safe*: an honored request
  and an unhonored one compute the same value.
- The **tiers themselves** already agree observationally — interpret / bytecode / JIT return
  identical results, cross-checked in tests (ADR-0029, ADR-0018), and the self-host **fixpoint**
  (ADR-0033) pins byte-for-byte reproduction across a full self-compile. That agreement is the
  *precondition* that lets a control surface be semantics-preserving: if the tiers can disagree,
  no directive is safe; because they cannot, every directive is safe.

Two things are missing. First, a **whole-program** intent — "I am shipping; realize the compiled
Pole now" — distinct from "run this and let it warm up". Second, a **per-Region** request — "this
hot span should be native regardless of hotness heuristics" or, dually, "keep this span at the
dynamic Pole (it is rarely run / I am debugging it)". Both must (a) fit the annotation grammar
(ADR-0007's sigil budget), (b) leave the *default* as adaptive, and (c) preserve semantics — a
steered program and an un-steered program are the same program, only differently *scheduled* onto
the tiers.

This ADR decides that surface. It deliberately does **not** decide the *self-shifting* behavior — a
running program widening its own compiled coverage in response to its own runtime — which is tracked
separately (`artex-wk0.6` / `artex-wk0.7`); this ADR only guarantees that the surface it defines
composes with such behavior later (see Open questions).

## Decision

### 1. The invariant that makes any surface legal: position ⊥ meaning

The load-bearing decision is a *rule*, not a syntax: **a control-surface annotation may only change
which tier evaluates a Region; it may never change the value, the effects performed, the failures
raised, or the order thereof.** Compile position is *orthogonal* to observable behavior. This is not
a hope — it is enforced by the existing all-or-nothing fallback (ADR-0018): if a Region *cannot* be
lowered to the requested tier, the request **degrades to a diagnostic + interpretation**, never to a
different answer. A directive is therefore always at most a performance hint and at worst a warning.

### 2. Whole-program: a build/run *intent*, not a source annotation

Whole-program steering is a property of *this build/run of the program*, not of the source text, so
it belongs on the toolchain, mirroring the existing `axr --vm` (ADR-0029) and `build_with_warmup`
(ADR-0022):

| intent | flag | position it pins |
|---|---|---|
| dynamic Pole (never compile) | `ax run --tier=interp` | interpret everything (the flexible Pole; debug/repl) |
| portable middle | `ax run --tier=vm` | bytecode VM, no MLIR (ADR-0029) |
| adaptive (**default**) | `ax run` *(no flag)* | ADR-0022 — interpret cold, compile hot |
| force full AOT now | `ax build --tier=aot` | lower the whole compilable set eagerly, before run |
| tune the adaptive knob | `ax run --warmup=N` | surfaces ADR-0022's threshold (`N=1` ⇒ lazy-AOT-on-first-use) |

`--tier=aot` is the "compile everything now" intent: it sets `warmup = 1` on the *whole* compilable
set and forces the lowering at build time rather than first crossing (ADR-0022 already compiles the
core as one module; this only moves *when*). It is a **request over the compilable subset**, not a
promise that 100 % of the program is native — forms outside the scalar/bytecode fragment (string
builtins, un-lowered constructs) still interpret (ADR-0018's fallback). The intent is honored *as
far as the fragment allows*, and the un-honorable remainder is reported (see §5).

A single source-level escape hatch is provided for the *program-default* only, because "this
program is meant to be shipped AOT" can be a property of the artifact: a top-of-file module
attribute `@tier(aot)` (Julia-style `@macro`, ADR-0007's `@name` slot) sets the same default the
flag would, and the flag overrides it. No new sigil is spent — `@tier` is one more macro.

### 3. Per-Region: a graded request on a span, spelled in the existing grammar

A **Region** is a contiguous span at one gradient point (CONTEXT). Per-Region steering is a
*request attached to that span*. It reuses ADR-0007's `@macro` slot rather than inventing a glyph —
the sigil budget is exhausted under Julia fidelity, and steering is rare enough that a keyworded
macro is the honest fit (the same reasoning ADR-0007 used to put grades on keywords, not `!`):

```
@tier(aot) {                 // request: realize this span at the compiled Pole
    for i in 0..n { acc = step(acc, i) }
}

@tier(interp) fn debug_probe(x) { ... }   // request: keep this fn at the dynamic Pole

@tier(vm) { ... }            // request: the portable middle for this span
```

Semantics of the request:

- **It is a ceiling/target, not an assertion.** `@tier(aot)` on a Region means "lower this Region
  (and its transitively-called compilable functions) to native, eagerly, regardless of hotness". If
  every form in the Region is in the compilable fragment, the request is **honored**; if not, it
  **degrades** to the next-reachable tier for the un-lowerable forms and **emits a diagnostic**
  (`region cannot be fully AOT-lowered: <form> falls back to interp`). Never silent, never wrong.
- **`@tier(interp)`/`@tier(vm)` are always honorable** — every Region can run at or left of its
  current tier, because interpretation is total (it hosts everything, ADR-0018). Only *rightward*
  (toward AOT) requests can partially fail, and they fail *safe*.
- **A Region request overrides the whole-program default within its span**; nesting takes the
  innermost request (a `@tier(interp)` island inside an `@tier(aot)` build is the debugging story).
- **The grade already means this.** `@tier` is a *scheduling* modality on a Region and can be read
  as one more grade-selected axis (CONTEXT: "grade-as-selector"): just as a **Grade** selects the
  safety layer for **Escape soundness** (ADR-0010) or the enforcement point for a **Capability**,
  `@tier` selects the *evaluation strategy* for a Region — the same pattern, applied to compile
  position. This keeps the surface conceptually of-a-piece with the rest of the annotation grammar
  rather than a bolt-on.

### 4. How a force-AOT request is honored **and verified equivalent to interpretation**

Honoring `--tier=aot` / `@tier(aot)` cannot be allowed to introduce drift. Three defenses, in order:

1. **Structural: same lowering, earlier.** Force-AOT reuses the *identical* codegen the adaptive
   path uses on the `warmup`-th crossing (ADR-0022) — it only changes *when* (build time) and *what
   subset* (the whole Region rather than whatever happened to be hot). There is no second code
   generator to disagree.
2. **Fallback: partial requests stay total.** Any form the AOT path cannot lower falls back to
   interpretation at the **Cast** Boundary (ADR-0018) — so a "force AOT" program is, in the worst
   case, a *partially* native program that computes the *same* result as the all-interpreted one.
3. **Verified, not asserted: the equivalence is checked.** The existing tier-agreement tests
   (ADR-0029/0018 cross-check interp vs vm vs jit) and the self-host **fixpoint** (ADR-0033) are
   promoted from ad-hoc tests to the **contract of the control surface**: an `@tier(aot)` Region is
   accepted only if the toolchain can exhibit that its native result equals its interpreted result
   on the checked inputs (for the self-hosted compiler, this *is* the byte-for-byte fixpoint). Where
   the equivalence rises to a proof obligation — e.g. "this force-AOT lowering is observationally
   equal to interpretation for all inputs" — it is exactly a **Verification** obligation on the
   Core, dischargeable by SMT and, if too deep, **Promotion**-escalated to the Proof tier (CONTEXT;
   ADR-0037 already discharges one L1 refinement *about the compiler itself*). The control surface
   thus rides the *verification* gradient to guarantee the *compilation* gradient is drift-free.

### 5. Interaction with the scalar Boundary / Cast (ADR-0018)

A per-Region steering request is defined *entirely in terms of where the **Boundary** falls*:

- A `@tier(aot)` Region **pushes the Boundary outward** to enclose the whole span: the dyn→compiled
  **Cast** is inserted at the Region's edge instead of per-hot-function. Values crossing in are
  marshalled by the same Cast ADR-0018 describes (`Int`/`Bool` today; a real **Schema** when the
  value model widens, ADR-0007/0018). Steering never *adds* a Boundary that wasn't already legal —
  it only *relocates* an existing one, so the Cast's `CastFail` character and its localization of
  unsoundness to the Boundary are unchanged.
- A `@tier(interp)` Region **pulls the Boundary inward**: code that would have crossed to native
  stays dynamic, so a Cast that would have been inserted at a call is simply *not* — a descending
  (typed→dyn) move, which ADR-0007 makes *free* and total. This is why leftward steering can never
  fail.
- **Nested opposite requests create an interior Boundary.** `@tier(interp) { g() }` inside an
  `@tier(aot)` Region means the outer span is native and `g` is a dynamic island; the two meet at a
  Cast at `g`'s edge — exactly the ADR-0018 seam, now placed *by the developer* rather than by
  hotness. The all-or-nothing rule applies per-Region: an AOT Region containing an un-lowerable form
  either shrinks its Boundary to exclude that form (with a diagnostic) or the whole Region degrades.
- **Marshalling cost is the honest price of steering, not a semantic change.** Forcing a rarely-hot
  Region to AOT can be *slower* (Boundary-crossing marshalling that hotness would have avoided) —
  the surface lets a developer make that trade, but it is a *performance* trade only; the Cast
  computes the same values either way (the ADR-0018 identity test pins this).

## Consequences

- **The gradient becomes steerable without becoming multi-modal.** There is still *one* mechanism
  and *one* meaning per program; the surface only reschedules a program onto tiers. "mode/level"
  is still the wrong word (CONTEXT flagged ambiguity) — `@tier` names a *position on the continuum*,
  chosen explicitly, not a discrete mode with its own semantics.
- **The default is untouched.** No annotation ⇒ ADR-0022 adaptive. Existing programs, tests, and
  the fixpoint are unaffected; `@tier` and `--tier` are purely additive.
- **Force-AOT is a subset request, honestly reported.** `--tier=aot` compiles the compilable
  fragment eagerly and *reports* what it could not lower, rather than pretending the whole program
  is native. This matches "the honest floor" posture (ADR-0036/0046): say what is and isn't compiled.
- **One new macro, zero new sigils.** `@tier(...)` spends only the existing `@name` budget
  (ADR-0007); no glyph is reallocated, `!`/`~`/`<>` stay as they are.
- **Equivalence is a first-class contract, not a hope.** Tier-agreement and the fixpoint become the
  *acceptance criterion* for a steering request, tying the compilation gradient to the verification
  gradient — the same "proof is one more thing a grade carries" posture as the rest of the language.
- **Coarseness inherited from ADR-0022 remains for now.** `@tier(aot)` on a Region lowers the whole
  reachable compilable set of that Region as one unit (no per-expression codegen yet); finer grain
  is future work and does not change the surface.

## Open questions

- **Self-shifting composition (artex-wk0.6/.7).** This ADR fixes an *explicit, developer-authored*
  surface and a *build-time* intent. The adaptive tier may later *widen its own* compiled coverage
  at runtime. Open: does a runtime self-shift respect an explicit `@tier(interp)` island (it must —
  an explicit request should pin against auto-promotion), and is there a *third* value, e.g.
  `@tier(auto)`, to explicitly *opt a Region back in* to self-shifting inside an otherwise-pinned
  build? The invariant (position ⊥ meaning) already covers self-shift for free, since it too only
  reschedules; the surface question is precedence between explicit and automatic requests.
- **Deoptimization / rightward-then-leftward.** ADR-0022 has no deopt. If a force-AOT Region proves
  too costly at runtime, is `@tier` ever a *ceiling* the runtime may sit below, or a *floor* it must
  honor? Proposed: `@tier(interp/vm)` is a *floor* (never compile past it) and `@tier(aot)` is a
  *target* the runtime may fall back from only via the total interp fallback — but this interacts
  with self-shift and is deferred.
- **Granularity of the equivalence check.** For arbitrary user code, "AOT ≡ interp for all inputs"
  is a real proof obligation, not a finite test. How much is discharged by SMT in the Core vs left
  as a differential-test contract (as today) vs **Promotion**-escalated is unresolved; ADR-0037 is
  the one existing data point.
- **Effect-performing Regions across a forced Boundary.** When the value model widens to effects
  (ADR-0045), a forced Boundary must marshal handler frames / Resumptions, not just scalars. Whether
  `@tier(aot)` is *refused* on an effectful Region (until the effect ABI crosses the Boundary) or
  degrades per §5 is left to the effect-runtime work.
