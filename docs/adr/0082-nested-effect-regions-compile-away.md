# ADR-0082: Nested effect regions compile away — per-op frame evidence + parent-cursor reset

- Status: Accepted; the parent-cursor reset is replaced by ADR-0193 (2026-12-25)
- Date: 2026-07-11
- Tags: effects, codegen, substrate-endgame, ADR-0006, ADR-0045, ADR-0068, ADR-0079, ADR-0080, ADR-0081
- Beads: artex-pck4.5 (puxf.5.4 — nested regions, puxf.5.4d), artex-puxf (epic)

## Context

ADR-0081 made every *structural* multi-shot shape compile away (resume, capture, cross-fn, lambda,
data shapes) but left one honest gap: a **nested effect region** — a `with`/`try` inside another
handler's driver body — stayed conservative and fell to the retired `ax_eff_*` fallback lowerings.
`with A { with B { a() + b() } }` was the smallest program the native tier still couldn't take.

Why it was not a mechanical walk (ADR-0081's "not yet native" note called this out) — three coupled
problems, all rooted in the single ambient frame the driver bound as `$ms`:

1. **`$ms` shadowing.** Emitting B's body binds `$ms = frameB`. A `perform a()` inside B's body would
   load `$ms` and hit **frameB**, not A's frame.
2. **`@msop` collision.** `ms_set_ops` marks `@msop:<op>` per driver; with A and B both live, both
   `@msop:a` and `@msop:b` are set, so `ll_perform`'s driven-op branch fires for `a()` inside B's body
   — but routed it to the lexically-nearest `$ms` (frameB). The op→frame decision was missing.
3. **Nested re-execution.** B's driver re-runs B's body per resume; each re-run re-performs `a()`
   against A's frame. A's cursor advances once per perform, but with the inner replay the *same* outer
   perform site is executed K times per outer-body run — so after the first replay the cursor exceeds
   A's trail and A **re-raises its frontier**, corrupting A's decision. The two trails have to stay
   independent under the multiplicative replay.

## Decision

**Route effect evidence per HANDLED OP, and reset outer cursors each inner replay.** Both mechanisms
live entirely in `llvm.ax` — no frame-layout change, no `rt.ax` change, so the driver runtime and the
byte-for-byte fixpoint are untouched.

- **Per-op frame binding (`$msf$<op>`).** When emitting a driver body, `ms_wrap_opframes` binds
  `$msf$<op> = $ms` for each op *this* handler installs. `ll_perform_ms` loads the frame via
  `ll_ms_frame_load_op(op)`, which resolves `$msf$<op>` with `$ms` as the single-handler fallback.
  So `a()` → A's frame, `b()` → B's frame regardless of lexical nesting. This is ADR-0006
  evidence-passing generalized from "one ambient frame" to "one frame per handled op."
- **Outer frames ride as captures.** An inner driver body captures the enclosing handler's `$msf$<op>`
  bindings (they are ordinary enclosing locals holding a frame pointer) through the existing caps-array
  machinery. `$ms` itself is **excluded** from the capture set (`ms_caps_of`) — each body keeps its own
  frame param; capturing the outer `$ms` is exactly what caused the shadowing.
- **Parent-cursor reset.** At build time `ms_bind_baselines` snapshots each captured outer frame's
  cursor (`@24`) into a `$msf$<op>$b` local, which also rides into the inner frame. The inner body's
  prologue (`ms_reset_parents`) then does `store64($msf$<op>, 24, $msf$<op>$b)` on **every** invocation
  (the body fn is re-called each replay), restoring the outer cursor to its build-time baseline. So the
  outer op replays its decided value consistently on every inner replay instead of advancing past its
  trail and re-raising. Cursor@24 is raw and `load64`/`store64` are both raw, so the snapshot
  round-trips exactly.
- **The gate opens for `AWith` and `AWithCap`.** `ms_drivable` admits a nested `with` / `with c = H`
  iff the inner region is itself driver-lowerable — `ms_nested_ok` mirrors `ll_ms_ok` (all ops
  resumptive + drivable body). If the inner region would not drive, the outer stays conservative and
  falls to the runtime, unchanged.
- **Directed nesting works the same way.** A directed `c.op()` performs against the capability's frame
  value (`ll_perform_directed`), not the `$msf$<op>` binding — but the capability and the reset anchor
  are the *same* frame cell, so nesting composes. This required generalizing `ll_perform_directed` to
  route *any* driven op (`@msop:` — one-shot or multi-shot) to `ax_ms_perform_op(frame, opid)`, matching
  the ambient `ll_perform`; it previously routed only `gr[*]` multi-shot ops and sent a non-multi-shot
  directed op (e.g. a non-tail one-shot) to the `ax_eff_perform_directed` runtime.

## Consequences

- **Nested driver-driver regions compile away.** `with A { with B { a() + b() } }` with two drivers
  emits two independent frames and **zero `ax_eff`**. Proven by `self_hosted_nested_handlers_..._puxf54d`:
  two single-resume handlers (aa outer, bb inner) → 7; a **multi-shot outer** (`pick() => resume(1) +
  resume(2)`) around a driver inner (`ask() => resume(10)`) → 23 — the outer op is performed *inside* the
  inner body yet decided by the outer frame, so this exercises the cross-frame cursor reset directly.
  Both native through clang, zero `ax_eff`, drive `ax_ms`.
- **Fixpoint-safe by construction.** The self-hosted compiler is effect-free, so no effect lowering
  fires during bootstrap; the fixpoint holds byte-for-byte from a freshly-blessed seed and the shipped
  `axc` still has zero `ax_eff_*` symbols (nm-verified).
- **Directed nesting compiles away too** (`AWithCap`, ambient/directed mixes). Proven by
  `..._puxf54d`: `with c = Ha { with d = Hb { c.aa() + d.bb() } }` → 7, and ambient-outer/directed-inner
  → 7, both zero `ax_eff`.
- **A `try`/abort region inside a driver body compiles away** (`ATry` in `ms_drivable` = both bodies
  drivable). The `try` lowers independently (a lexical abort `br` or the abort cell), while a driven op
  in the try body routes to its frame via `$msf$<op>`; the abort `br` and the frontier-return coexist in
  the one function. Proven by `..._puxf54d`: `with Ha { try { let x = aa()  raise(x) } handle Fail(e) =>
  e * 10 }` → 30 (aa driven by the outer, raise aborts the inner try), zero `ax_eff`.
- **What remains before the fallback lowerings + guarded `runtime.c` engine can be deleted outright:**
  a **`with` inside a `try`** body (the abort cell wrapping a driver — `ms_drivable(AWith)` already routes
  it to `ll_try_abort_xfn`, but it is untested and the `$ab`/`$ms` interaction is unverified). Same-op
  nesting (an inner handler shadowing the *same* op the outer handles) is punted — the `$msf$<op>`
  binding would collide; it needs a save/restore of the outer op's frame like the one-shot `@osh` install
  does. Cross-fn perform *inside* a nested region (a helper called in B's body that performs A's op)
  threads `ll_call_threaded`'s `$ms`, not the per-op frame, so it is a further rung. These are narrower
  cousins, not new structural cliffs.

## Alternatives considered

- **Reset parent cursors from the runtime driver (`ax_ms_run`).** Would have required a frame-layout
  extension (a parent-frame list + baselines) and an `rt.ax` change — re-blessing `rt.ll.gz` and risking
  the fixpoint. Rejected in favor of a body-prologue reset that captures the baseline as an ordinary
  cap: same effect, entirely in `llvm.ax`, no runtime surface touched.
- **A single ambient `$ms` with a save/restore around the inner region.** Rejected: the outer performs
  happen *during* the inner drive at varying cursor positions, so a save/restore around the whole inner
  region can't keep the per-replay consistency the reset gives.
- **Snapshot the outer cursor as always-zero.** Correct only when no outer op is performed before the
  inner region; snapshotting the live cursor via `load64` is general (handles `with A { a(); with B {..} }`)
  at the cost of one load per parent frame.
