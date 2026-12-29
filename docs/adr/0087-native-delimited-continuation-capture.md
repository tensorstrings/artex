---
status: proposed
---

# Native delimited-continuation capture: the replay model's ceiling

> **Changed by [ADR-0255](0255-waiting-is-an-effect.md) (2026-12-29):** the machine stack is switched for code that waits.

**Status: Proposed** — a design pass (like ADR-0077), not a build. It fixes the *direction* for the
one effect obligation the substrate endgame left open, and names the first buildable, engine-independent
step. Filed as `artex-puxf.3`.

> **Numbering note.** The roadmap and `artex-puxf.3` informally called this work "ADR-0029" because
> ADR-0029 (the explicit-stack bytecode VM) and ADR-0045 both name *the VM* as "the natural home for
> real delimited control / replay-free O(1) resumption." That pointer is correct — the mechanism this
> ADR recommends *is* the ADR-0029 explicit stack — but ADR-0029 is already an accepted ADR about a
> different artifact, so the design of record lives here, at the next free number.

## Context

The effect substrate endgame is otherwise closed (ADRs 0080–0086; memory
`effect-gradient-and-interp-crossfn`). No Rust and no C implements effects. Every *structural* effect
shape compiles away to the Artex `ax_ms_*` replay driver in `rt.ax` (ADR-0082); any residual un-native
shape degrades to the pure-Artex interpreter — the effect **gradient** — for both `axc run` (in-process
`run_gradient`, `llvm.ax:2530`) and `axc build` (a standalone exe embedding the prebuilt interpreter,
`build_interp_at`, `llvm.ax:2787`), detected by `ir_uses_runtime_effects` (`llvm.ax:2528`) scanning the
emitted IR for `call i64 @ax_eff`.

The native driver works by **re-executing** the delimited body (ADR-0045): a `resume(v)` records `v` on
a decision trail and replays the settled-choice prefix (each earlier `perform` returns its recorded
value positionally) up to the frontier, where the clause runs again. This is O(paths × work-per-path)
and, crucially, **re-runs the body's side effects on every replay**. It is sound only for
pure/idempotent bodies — which is the whole PPL/search/backtracking shape, and is why it covers the
common case. `ms_drivable` (`llvm.ax:1505`) is the current gate on what a driver body may contain; a
runtime-builtin call inside a multi-shot body is the common *un-native* trigger, because replay can't
re-run it soundly, so it falls to the gradient.

### The replay ceiling (what re-execution fundamentally can't do)

Three shapes cannot be driven by replay and today route to the interpreter:

1. **Side-effecting multi-shot** — a multi-shot body that performs an *outer observable* effect on the
   replayed prefix repeats that effect on each replay (double IO, double mutation).
2. **First-class continuations** — a resumption stored as a value and invoked *outside* its handler,
   possibly after the handled region has returned, possibly many times. Replay has no body to re-enter:
   the continuation must be *reified*.
3. **Resumptions across an FFI boundary** — a native frame between the `perform` and the handler that
   replay cannot reconstruct.

Clearing these needs a genuinely different native mechanism: **reify the continuation** rather than
re-run the body. This ADR surveys the candidate mechanisms and picks the direction.

### Why this is optional

The gradient **already gives these shapes a correct home**: the interpreter (`eval.ax`,
`run_program`) is a pure-Artex *explicit-stack executor* that handles every ceiling shape, including
cross-fn multi-shot (ADR-0084). So the missing piece is not correctness — it is bringing that
execution onto the *compiled* path. This ADR therefore describes a **performance rung, not a
correctness gap**, and it is weeks of work for a new subsystem, not a rung on an existing one.

## The four constraints

Any native capture mechanism must survive all four, or it is not a candidate for this substrate:

- **C1 — the tagged-i64 value model** (ADR-0035/0050). Locals are tagged i64s; some are raw ints,
  some are heap-cell pointers, distinguished only by the cell's self-describing tag at offset 0.
- **C2 — the conservative-root mark-sweep GC** (ADR-0067). Roots are found by a *conservative scan of
  the machine stack* — zero codegen change, which is what keeps the fixpoint trivially safe. Any live
  root that is **not on the machine stack** (spilled into a captured continuation) is invisible to the
  scan and will be collected → use-after-free. The heap walk is precise (tags), the root set is not.
- **C3 — the wasm / no-EH floor** (ADR-0068). Textual LLVM-IR is the only hook; no machine-stack
  switching, no EH intrinsics. This constraint is what **killed the `llvm.eh.sjlj` bridge** (ADR-0077):
  the substrate cannot depend on capturing/restoring the native call stack.
- **C4 — the byte-for-byte fixpoint gate** (ADR-0033/0036). Any change to intrinsic *lowering* in
  `llvm.ax` perturbs every emitted program including the compiler; safe only if deliberate and
  re-seeded.

## The options

### (A) `llvm.coro.*` — IR-level coroutine lowering

A handled region becomes a coroutine; `perform` is `@llvm.coro.suspend` yielding the operation; the
handler resumes via `@llvm.coro.resume`. The frame is heap-allocated by the coro lowering.

- **C3 wasm:** *passes.* Coroutines are an IR-level control-flow transformation (switch-based resume
  over a heap frame), not a machine-stack trick — this is the one capture mechanism that is genuinely
  wasm-portable and fits "LLVM-IR is the hook."
- **C2 GC:** *fails as-is.* A suspended coroutine's frame is an anonymous heap blob **off the machine
  stack** holding live spilled roots (tagged-i64 cell pointers). The conservative scan never sees it →
  the roots are collected. Fixing this means registering coro frames as additional root ranges — but
  the frame layout is opaque (LLVM-chosen), so the scan over it can't be precise, and registration is a
  codegen/runtime coupling that erodes C2's "zero codegen change" property.
- **The killer:** coro is **fundamentally one-shot.** `@llvm.coro.resume` mutates the frame in place;
  multi-shot requires *cloning* the frame, which LLVM does not provide and which is unsound in general
  (interior pointers into the frame alias the original). So coro clears only shape (2)-if-invoked-once
  and the abort/tail-resume case — which evidence-passing and the replay driver **already handle.** It
  does not clear the multi-shot ceiling that is the entire point.

**Verdict: a possible *accelerator* for the one-shot sub-case, not the ceiling-clearer.** Keep in
reserve; do not build the subsystem on it.

### (B) Explicit-stack capture (copy-segment)

Run effectful regions on an **explicit heap-allocated value+frame stack** (the ADR-0029 model).
Capturing a continuation = copying a *segment* of that explicit stack; multi-shot = re-pushing a fresh
copy of the segment per resumption; a first-class continuation is that segment reified as a value.

- **C1 value model:** *native fit.* The explicit stack holds tagged Values directly (the bytecode VM
  already operates on `Value`, not the JIT's raw-i64 handle ABI — see ADR-0029 §Consequences). No
  type-inference gymnastics.
- **C2 GC:** *precise and sound.* The captured segment is a structured heap object of tagged cells, so
  it is a *precise* root source — register the live explicit stacks (active + captured) as roots and
  the tag-directed walk handles the rest. Copy-for-multi-shot duplicates roots, which mark-sweep
  handles trivially (both copies scanned; neither freed while reachable). No conservative-blob problem.
- **C3 wasm:** *passes.* Pure data-structure manipulation — no machine-stack switching, no EH. Segment
  copy is `memcpy` over heap.
- **The decisive property:** this is the **same mechanism the Rust bytecode VM already proves**
  (ADR-0029 / memory `effect-system-built-vs-strategy-at-zero`: `src/bytecode.rs` has full multi-shot
  delimited control — Install/Leave/Perform/PerformDirected/Resume over a reified continuation
  `prompts_seg` with deep-handler reinstall, 28/28 tests incl. `multishot_counts_all_2n_paths`) **and
  the interpreter already realizes in pure Artex** (`eval.ax`, ADR-0084). The semantic oracle exists
  twice over. The "engine" is the effort to bring that explicit-stack execution onto the *compiled*
  path — i.e. to climb the gradient for the effect-execution tier, exactly the ADR-0029 story.

**Verdict: the coherent endgame.** Continuous with the interpreter (which already runs it) and the
VM oracle (which already proves it). This is the direction.

### (C) Real machine-stack-segment capture (Koka / libmprompt style)

A native primitive that captures a delimited slice of the *actual machine stack* and restores it;
one-shot in place, `memcpy` the segment for multi-shot. Production-proven (Koka).

- **C3 wasm:** *fails — fatally.* Capturing/switching the machine stack needs platform assembly
  (`makecontext`/`sigaltstack`-class) or the wasm stack-switching proposal, neither portable to the
  substrate's floor. This is precisely the `setjmp`/`longjmp` / `llvm.eh.sjlj` capability that ADR-0068
  ruled out and ADR-0077 retired. **It is the sjlj bridge reborn under a new name.**
- **C2 GC:** captured segments hold live roots off the active stack → the conservative scan must be
  taught to also scan every captured segment (registered root ranges), same coupling as (A) but over
  raw stack memory.

**Verdict: reject, for the same reason sjlj died** (ADR-0068/0077). Most powerful, wrong substrate.

## Decision

1. **Reject (C).** Machine-stack capture is out of bounds for the substrate endgame — it is the
   retired sjlj mechanism, incompatible with the wasm/no-EH floor (C3, ADR-0068/0077).

2. **The true-capture engine is (B): explicit-stack capture.** It is the only mechanism that satisfies
   all four constraints, it is native to the tagged-value model, and it is *continuous with what
   already runs* — the interpreter is option (B) at the interpreted tier, and the Rust bytecode VM is
   its proven semantic oracle. The subsystem is "compile the explicit-stack effect execution," a
   performance rung on the ADR-0029 gradient, **not** a new control-flow primitive.

3. **(A) `llvm.coro.*` is held in reserve** as an optional accelerator for the one-shot / single-invoke
   fragment *if and when* profiling shows the interpreter tier is too slow for it — never as the
   multi-shot ceiling-clearer, and only after the C2 root-registration cost is paid down.

4. **Build the trigger first — it is engine-independent.** Before any engine, add a
   **purity/idempotence analysis**: `ms_drivable`-shaped (`llvm.ax:1505`), extended with an
   effect/purity read, classifying each multi-shot body as **replay-safe** (pure/idempotent →
   the native `ax_ms_*` driver) or **needs-true-capture** (side-effecting / escaping / FFI-crossing).
   Until the (B) engine exists, "needs-true-capture" routes to the **gradient** (the interpreter,
   which already handles it), so the analysis can land *now* and only changes *which tier runs the
   shape*. It replaces today's coarse "any runtime-builtin ⇒ un-native" gate with a principled
   purity boundary — keeping more provably-pure shapes on the fast native driver, and correctly
   diverting side-effecting multi-shot that must never be replayed.

5. **Oracles: a native/VM/interpreter tri-diff.** The native `ax_ms_*` driver and the interpreter are
   cross-checkable against the (B) engine's answers, the pattern
   `self_hosted_ms_replay_driver_puxf53a` already uses. Any engine result must agree with the
   interpreter on every ceiling program before it can carry that shape.

This is a *direction* ADR (status: proposed), like ADR-0077. It does not build the engine. It commits
the substrate to explicit-stack capture over machine-stack capture, and it authorizes the
purity-analysis trigger as the first, independently-valuable increment.

## Consequences

- **The correctness obligation is already discharged; only the perf rung is open.** Framing ADR-0029's
  successor as "make the interpreter's effect execution *compiled*" (not "invent native continuations")
  is what makes this optional and unhurried — the gradient is the honest floor meanwhile.
- **The purity analysis is the near-term deliverable** and is worth landing on its own: it sharpens the
  native/gradient boundary from syntactic (`any builtin`) to semantic (`observably effectful`), which
  both widens the native driver's reach and closes the soundness gap where a side-effecting multi-shot
  body could otherwise be mistaken for replay-safe.
- **`llvm.eh.sjlj` and machine-stack capture are now explicitly closed** for effects — this ADR is the
  place that ruling lives for the endgame, superseding ADR-0068's exit-path table row (which listed
  "likely `@llvm.eh.sjlj` or explicit-CPS" as open) and completing ADR-0077's "gate multi-shot on
  reified resumptions" with the concrete mechanism (explicit-stack, not stack-switch).
- **C2 (the GC) gains a requirement** whichever engine lands: captured explicit stacks are a precise
  root source and must be registered with `ax_gc_collect` (ADR-0067 Rung B). This is tractable
  precisely because the segments are tagged-cell structures, unlike (A)'s opaque frames or (C)'s raw
  stack memory.
- **The fixpoint (C4) is undisturbed until the engine changes lowering.** The purity analysis only
  *reclassifies* which tier runs a shape (native driver ↔ gradient); it does not change intrinsic
  lowering, so it needs no re-seed. The engine itself will, and must be re-blessed deliberately.

Cross-references: ADR-0029 (the explicit-stack VM — the mechanism and oracle this ADR adopts),
ADR-0045 (the replay model and its ceiling), ADR-0006 (evidence-passing — the one-shot/tail fragment
that compiles away and never needs capture), ADR-0067 (the GC and its conservative-root constraint),
ADR-0068 (no Rust / no C / no-EH — why (C) is rejected), ADR-0077 (retiring the sjlj bridge — the
prior ruling this completes), ADRs 0080–0086 (the shipped effect endgame), memories
`effect-gradient-and-interp-crossfn`, `effect-system-built-vs-strategy-at-zero`.
