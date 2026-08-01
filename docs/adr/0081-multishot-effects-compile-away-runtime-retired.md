# ADR-0081: Multi-shot effects compile away — the C effect runtime is retired

- Status: Accepted
- Date: 2026-07-10
- Tags: effects, codegen, substrate-endgame, ADR-0045, ADR-0068, ADR-0077, ADR-0079, ADR-0080
- Beads: artex-pck4.4 (puxf.5.3), artex-pck4.5 (puxf.5.4 — multi-op/captured/cross-fn), artex-pck4 (puxf.5), artex-puxf (epic)

## Context

The final increment of the evidence-passing effect port (ADR-0077) and the last algorithmic C in the
floor. ADR-0079/0080 made one-shot and abort effects compile away; multi-shot (`gr[*]`) remained on
the C `setjmp`/`longjmp` replay engine, which ADR-0045 flagged as "the single largest remaining piece
of the effect keystone." This ADR records how multi-shot compiles away — and thus how the C effect
runtime is deleted from the shipped binary.

The reframe that made it tractable: multi-shot already *works* (ADR-0045's positional decision-trail
replay), on three engines — `runtime.c` (native), `vm.ax`, `eval.ax`. The task was to move the native
path off C, and ADR-0080 had shown the frontier/abort control transfer is an intra-function branch,
not a stack unwind — so no `longjmp`/`sjlj` is needed.

## Decision

**Multi-shot lowers to an Artex replay driver (`rt.ax` `ax_ms_*`), with the resumption reified as a
`(body fn-pointer, trace)` pair.** The driver mirrors `eval.ax`'s trail protocol:

- A **frame** cell holds the mutable per-region state: body/clause fn-pointers, the trace (a value-
  model List of the decided prefix), a replay cursor, and a frontier flag.
- `with H { body }` (single op, no captures, lexical body) emits the body as a **re-runnable fn**
  `@ax_msbody($ms)` and the clause as `@ax_msclause($ms, binders..)`, builds a frame over the two
  fn-pointers, and drives it with `ax_ms_start`. Directed (`with c = H`) binds the capability `c` to
  the frame via a `let c = $ms` prologue; `c.op()` performs against it. Driver mode is detected
  locally by `has(scope, "$ms")` — the reserved frame param — so a nested-fn perform can't misfire.
- A multi-shot `perform` calls `ax_ms_perform(frame)`: cursor < trail length ⇒ **replay** the decided
  value (advance the cursor); cursor == length ⇒ raise the **frontier**. `resume(v)` (in the clause)
  is `ax_ms_resume(frame, v)` — extend the trail and re-drive.
- **The frontier needs no `br`.** At an undecided slot `ax_ms_perform` returns a placeholder and the
  body runs on; the driver discards a frontier run's return value and runs the clause. This is
  ADR-0045's re-execution model — sound for the pure/idempotent bodies effects target.

**New systems-layer primitive:** `call3(fptr, a0, a1, a2)` — an indirect call to a compiled Artex
fn-pointer (always 3 args; the callee reads its own arity), replacing the C `eff_call` switch. The one
primitive an Artex driver needs to re-invoke body/clause pointers.

**The C engine is retired.** `runtime.c` layer 3 (`EffPrompt`, `g_eff`, `eff_run`, all `ax_eff_*`) is
guarded under `AX_EFF_PORTED` and compiled out of the shipped binary (`runtime_min.c` defines it),
kept as the retired reference for the fallback lowerings.

## Consequences

- **Every effect shape the lowering covers now compiles away** — one-shot (direct call), abort
  (early-exit branch), ambient and directed multi-shot (the driver). No effect program emits
  `call @ax_eff*`; the shipped `axc` has **zero `ax_eff_*` symbols** (nm-verified). Proven by
  `self_hosted_ms_replay_driver_puxf53a` (driver standalone: 5, 22), `..._ambient_multishot_..._puxf53b`
  and the `run_native` table (5, 14, 22, 30, directed 5) — all native, zero `ax_eff`.
- **The last algorithmic C is gone.** The C floor is down to non-algorithmic residue: the entry shim
  (`main`/argv), `strtod`, GC interposition, and libc externs (linking, not source — ADR-0068). The
  substrate endgame's effect obligation is discharged.
- **Fixpoint-safe by construction** — the self-hosted compiler is effect-free, so no effect lowering
  fires during bootstrap; byte-for-byte fixpoint holds at every step.
- **Driver coverage grown (puxf.5.4a/b/c).** The driver now covers multi-op handlers (a frontier
  op-index + a dispatcher fn, 5.4b), captured enclosing locals (frame slots @40.. + a body load
  prologue, 5.4a), **and cross-function performs** (5.4c, below). A `perform` in a helper fn called by
  the body is made native by **evidence-passing** (ADR-0006): the helper is re-emitted as a variant
  `@ax_<f>$ms$K(params.., $ms)` taking the frame as an extra trailing param, and each call site inside
  a driver body passes the current frame; the variant's performs then route through `ll_perform_ms`
  exactly as a lexical one. A top-level fn that performs a multi-shot op has **no standalone form** (an
  ambient perform with no handler is an unhandled effect, not a runtime call) — its normal emission is
  skipped; it exists only as a threaded variant, forged on demand at its driver call site. The gate
  (`ms_drivable`) widens `try_lexical_ok` to admit a call to a user fn whose own body is drivable, with
  a `seen`-set for recursion; try/abort keeps the stricter `try_lexical_ok` (its compile-away `br` can't
  cross a fn boundary). Proven by `..._ambient_multishot_..._puxf53b` (cross-fn `helper(100)` under
  `pick() => resume(1)+resume(2)` → 205, threaded variant present, zero `ax_eff`) — native through clang.
- **Cross-function performs — both multiplicities now native.** Multi-shot cross-fn threads the frame
  (above); one-shot cross-fn specializes the helper to a clause-resolved variant (ADR-0079, puxf.5.4c-
  oneshot). A top-level fn that performs any effect op has no standalone form and is skipped from normal
  emission (`ll_funcs`, guarded by `prog_has_effects` so effect-free input never scans → fixpoint held).
- **The driver covers any resumptive handler, not just multi-shot.** The gate (`ll_ms_ok`) now admits a
  handler whose ops are all *resumptive* (`ll_all_resumptive` — not an abort op), so a **non-tail-
  resumptive one-shot** (`ask() => resume(7) + 1`) — which fits neither the tail-resume compile-away nor
  the old all-multi-shot gate — routes to the driver (a one-shot is a driver that resumes once; the
  tail-resume fast path is skimmed first). In a driver body, `ll_perform` routes *any* driven op (keyed
  by `@msop:`, one-shot or multi-shot) to the frame's trail, and cross-fn threading keys on the same
  `@msop:` (`fn_performs_driven`). Proven by `..._puxf53b` (`ask()=>resume(7)+1` over `let k=ask() k*2`
  → 15, cross-fn → 15, drives `ax_ms`, zero `ax_eff`).
- **Captures are unbounded (puxf.5.4c).** The frame's three inline cap slots became a **caps-array
  pointer** (`frame@40` → an `[ncap × i64]` alloca on the enclosing fn's stack, alive for the whole
  `ax_ms_start` call); the body reads cap `i` via `load64(load64($ms, 40), i*8)` in its load prologue.
  `ax_ms_frame` drops from 6 args to `(bodyp, clausep, capsp, nc)`; the `< 4` gate is gone. Proven by
  `..._puxf53b` (4 captures → 50) and native `axc` (6 captures → 72), zero `ax_eff`.
- **Effects through a lambda (puxf.5.4c).** A closure whose body performs a driven op now **captures the
  frame** (`$ms`) into its env (`ll_lam` adds `$ms` to the free vars when `ae_perf(body, "@msop:")`), so
  the closure fn reads it via `ax_closure_cap` and its performs consult the same trail (`ll_perform_ms`).
  Passing the closure to a higher-order fn "just works" — the frame rides *inside* the closure, not
  through the call, so the HOF needs no threading. The driver gate (`ms_drivable`) admits lambdas and
  closure/param calls by tracking a `bound` set of locals. Proven by `..._puxf53b`: `let g = fn()=>pick()
   let x=g() x*x` → 5; `apply(fn()=>pick())` → 203; both zero `ax_eff`, emit an `@ax_lam` closure that
  captures `$ms`. (Landmine fixed: `push`/`cat` mutate lists in place, so `bound` must be copied before
  seeding from the ftable's params — else a body's locals corrupt the fn's real arity → segfault.)
- **Data shapes in an effect body (puxf.5.4c widening).** `ms_drivable`/`ae_perf` now walk `ACtor`
  (constructors), `AMatch` (a `match` — each arm's guard + body checked with the pattern's bound vars
  added to `bound` via `pat_bound`), and `AField` (field access). Performs inside them route through
  `$ms`-in-scope exactly as anywhere else. Proven by `..._puxf53b`: `match pick() { 1 => 100  x => x*x }`
  → 104; `match B(pick()) { B(x) => x*x }` (ctor + payload pattern) → 5; both zero `ax_eff`, drive `ax_ms`.
- **Honest limitation — "not yet native."** The structural effect shapes (resume, abort, capture,
  cross-fn, lambda) and data shapes (ctor/match/field) all compile away. What still routes to the fallback
  lowerings (naming the retired `ax_eff_*` symbols, link-only in a non-ported build) is a **nested effect
  region** inside a driver body (`AWith`/`ATry`/`AWithCap` — kept conservative because the inner region's
  own frame vs the outer's has real semantic subtleties, not a mechanical walk) and directed multi-shot
  shapes the gate rejects. These are what remain before the fallback lowerings + the guarded `runtime.c`
  engine can be deleted outright. **(Update: the plain-multi-shot nested `with` case — `AWith` — is now
  native, ADR-0082; per-op frame evidence + a parent-cursor reset. Directed/abort nesting and same-op
  nesting remain the residue.)**
- **Re-execution cost** (ADR-0045's noted limit): replay re-runs side effects; sound for the
  PPL/search shape (all current tests), the eventual O(1) fix is segmented/VM-stack capture (ADR-0029),
  out of scope.

## Alternatives considered

- **`llvm.eh.sjlj` bridge (ADR-0077 option a).** Rejected as ADR-0077 directed — throwaway, EH-coupled,
  wasm-hostile. The re-execution + intra-function-branch model needs no EH.
- **A frontier `br` out of the body (like abort).** Unnecessary: letting the body run on with a
  placeholder and discarding the frontier run's value is simpler and equally correct for the
  re-execution model, and avoids custom fn emission (the body is a plain `ll_func`).
- **Raw-delete the C engine.** Rejected for the guard, consistent with the value-model/IO/GC
  retirements: keep the reference in `runtime.c`, compile it out of `runtime_min.c`.
