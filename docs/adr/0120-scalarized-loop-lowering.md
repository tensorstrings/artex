<!-- fable-5 · 2026-07-31 · context: bead artex-w4qi (epic artex-vglz follow-up queue).
     Produced by an inline diagnosis (IR reading + RSS measurement), a consumer-map sweep
     (verify/typeck/eval/llvm/emit/tests), and one adversarial design review that killed the
     original two-op no-flag break structure (break ≡ continue without a flag, given no
     `return` construct and the O(1)-interpreter-stack constraint) and surfaced the ¬cond
     soundness hole fixed here. -->
---
status: accepted
---

# Scalarized loop lowering (rung 0.5): carrier-free φ and single-state loops, and the break-loop ¬cond soundness fix

ADR-0116's lowering allocates heap **carrier lists** — `push(push(list(), e0), e1)…` read
back by `get()` — at three points: the φ-thread of an assigning `if`/`match` statement
(BOTH arms, per **iteration** when inside a loop), the break/continue protocol's
normal-completion `[state.., 0]` tail (per iteration), and the helper's exit `[s1..sm]`
(per invocation). Under the untracked native path (`-DAX_GC_DEFAULT_OFF`) nothing is freed
mid-emit: loop-form `has_elem` over a 3-element list measured **1.06GB RSS for 2M calls**
(while-form) and **1.25GB** (for+break form) vs 126MB for the self-tail-recursive kernel it
replaces — which is why `listops.ax` kernels were barred from the loop form.

## Decision

**Scalarize where a carrier provably carries one value; keep carriers elsewhere.** All at
the desugar (parse.ax `hz_*`), so every tier benefits and downstream passes still see only
pre-existing nodes.

- **Scalar φ (k==1, dead value).** An assigning statement whose assigned-var set is a
  single name AND whose statement value is dead desugars to a shadowing let over an
  if/match **expression**: each arm yields the var's new value directly (the φ identity arm
  reads the current shadow). Zero allocation. Deadness is **by construction, not
  analysis** — `hz_dead` recognizes the binder prefixes that are never read: `$stmt$`
  (expression statement), `$ld$` (loop-body tail; neither tkin yield references it), and
  the new `$pd$` (a scalar-φ arm value). A user binder (`let x = if …`) or `$pa$` (slot 0
  of an enclosing carrier) is live and keeps the carrier — the adversarial review's
  counterexamples are exactly these.
- **Scalar loop (m==1).** A loop whose state set is a single var returns the state
  **value**: `exitc = s0`, and the join binds the surface var directly from the call (no
  `$lv$`/`get()` peel). Break loops keep the flag carrier **inside** the helper (see
  below) but the break-exit extracts slot 0, so the return convention is uniformly scalar.
- **Shape markers.** Kind-0 (while) helpers record `@loopsc:` (scalar return convention)
  and `@loopbc:` (break/continue present) in the ftable, keeping the desugar and verify's
  join decoding in lockstep. `sw_join` binds the join binder **identity** to the post-loop
  fresh under `@loopsc:` (no peel) — without this, the flagship "invariant USED for the
  return refinement" regresses to an unconstrained fresh.
- **Soundness fix (found by the review, repro'd, now pinned by test):** verify assumed
  `inv ∧ ¬cond` at the join of every while — but a `break` exit leaves cond possibly true
  and inv possibly unestablished. It **proved** `n <= result` for a function returning 2
  on `f(5)`. Under `@loopbc:` both post-loop hypotheses are suppressed. Break-site
  obligations (prove inv at each break, never assume ¬cond) are the recorded future lift
  that restores post-loop knowledge for break loops.

## What stays allocating (named, not hidden)

- **k≥2 φ and m≥2 exits** keep carriers: per-iteration where a multi-var `:=` crosses arms,
  per-invocation at multi-state exits. The full lift is the join-point/CPS rewrite of the
  desugar (every arm/exit tail-calls its continuation with scalars) — deliberately NOT
  attempted here: it re-plumbs establishment/preservation/¬cond and the interpreter's
  O(1)-stack account in one move.
- **usebc normal path**: a break/continue loop's body still carries the `[state.., flag]`
  flag protocol at the AST level. A **no-flag two-op structure is unbuildable**: with no
  `return` in the grammar, the break handler's value flows into the same continuation as
  continue's (break ≡ continue), and wrapping the self-call in the break try costs tail
  position — the interpreter's O(1) stack (feasibility gate 2). **Slice 2 (landed)**
  removes its cost on the native tier only:
  - the desugar makes the body's normal completion perform an **explicit continue**
    (identity handler — same value), so every carrier flows through a perform site;
  - llvm.ax scalarizes the protocol (`ll_let_lpsc`): shape-gated on the exact hoist
    continuation `let $lr$ = try[$le$..] {..} … if get(lr,K)==1 { get(lr,0) } else
    { self(get(lr,k)..) }`, the carrier becomes K+1 stack slots — `ll_perform_abort_sc`
    stores a syntactic `push`-chain's components directly (no list) and brs to the exit;
    `get($lr$, k)` reads load slots. Any shape mismatch (m≥2's whole-carrier break exit,
    non-chain payloads) falls back to the generic allocating lowering, so it is exactly
    the m==1 kernels that become allocation-free. Tier-differential cost with identical
    semantics, precedented by ADR-0038's native-only TCE; the eval/VM tiers run the same
    AST (one extra abort per iteration's completion, collected under ADR-0119's GC).

## Measured (2M calls, 3-element list, native untracked; recursion baseline 126MB)

| shape | before | after slice 1 | after slice 2 |
|---|---|---|---|
| while-form `has_elem` (m==2) | 1.06GB | 313MB | 313MB (m≥2 exit carrier remains → artex-b35h) |
| for+break `has_elem` (m==1) | 1.25GB | 688MB | **126MB — the recursion baseline; zero list/push in the helper IR** |
| breakless m==1 loop | — | allocation-free | allocation-free |

## Consequences

- Gate: fixpoint held byte-for-byte through the change; seed re-blessed; full suite green
  (loop_tests 36, loopinv_tests 21, loopflat_tests 3 — including the new `@loopsc`/`@loopbc`
  marker pins, the 1M scalar-break flatness proof, and the ¬cond suppression repro).
- The pre-existing **inner-`var`-shadow misread** (a nested `var x` shadow feeds the φ/loop
  yields of the outer `x`) is NOT fixed or worsened here — filed separately.
- `listops.ax` kernels STAY self-tail recursion — both forms are now allocation-free for
  the m==1 shapes, so rewriting them buys nothing and risks the gate; the header's bar is
  amended from "loop-form kernels barred from hot paths" to "m≥2 loop-form kernels barred"
  (the residual, lifted by artex-b35h's join-point rewrite).
