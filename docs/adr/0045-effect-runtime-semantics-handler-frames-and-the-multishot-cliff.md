---
status: accepted
---

# Effect runtime semantics: handler frames, one-shot tail resumption, and the multi-shot cliff

Algebraic effects/handlers are **interpreted** (not merely parsed) by the dynamic tier
(`crate::runtime`): a handler installs a **frame** on a stack, performing an operation finds the
nearest matching frame and runs its clause, a **mult-0** op **aborts** to the installing frame, and a
**mult-1** op **one-shot tail-resumes** via `resume`. **Multi-shot (`gr[*]`/Omega) is deliberately
unimplemented** — it is the continuation cliff a direct tree-walker can't clear (artex-effects). This
ADR records the *runtime* model (ADR-0006 covers compile-time lowering; ADR-0008 the declarations).

## Context

ADR-0008 fixed effect *declarations* (operations + per-op **Continuation multiplicity** grade);
ADR-0009/0010 the capability/escape story. The interpreter then grew a real evaluator for
`effect`/`handler`/`with`/`try…handle`/`perform` (artex-9sj) — `examples/effects.ax` runs a composed
program (a mult-1 `ask` resolved by a handler + a mult-0 `fail` caught by `try/handle`) to `13`. This
ADR documents that runtime model and, importantly, where it stops.

## Decision (the implemented model)

- **A handler frame stack.** `with H { body }` / `try { body } handle E(e) => …` push a `Frame
  { id, effect, env, clauses }` (a fresh `id`), evaluate `body`, then pop. `with h = H { body }`
  also binds the instance as a first-class **Capability** value `{ id, effect }` (ADR-0009).
- **Perform finds the nearest frame.** A bare operation call `op(args)` (the parser routes it here
  when `op` is a declared operation) searches the stack top-down for a frame whose `effect` matches
  and that has a clause for `op`; not found ⇒ an `Unhandled` error (the effect escaped its handler).
  `cap.op(args)` is **instance-directed** — it targets the specific frame `id` in the Capability.
- **Multiplicity drives control flow** (ADR-0008):
  - **mult-1** (`lin`/default): the clause runs with binders bound to the args; its value is
    substituted *at the perform site* (the body continues). `resume(e)` in a clause is one-shot
    **tail** resumption — it simply yields `e` as the operation's value. (Reader/ask/io-interception.)
  - **mult-0** (`ghost`): never resumes — the clause's value becomes the *handled block's* result via
    a frame-targeted **abort** signal that `handled` catches at the installing frame. (Failure/exception.)
- **Escape:** performing with no matching frame on the stack is the dynamic-edge case of **Escape
  soundness** (ADR-0010) — surfaced as a recoverable error, not a crash.

## The multi-shot cliff (honest limit)

**`gr[*]`/`Omega` (multi-shot) operations are rejected** ("multi-shot operation not yet
interpreted"). A multi-shot handler invokes the captured continuation *0..n times* (PPL inference,
backtracking, generators) — which requires **reifying the delimited continuation** at the perform
site. A direct tree-walk interpreter has no handle on its own Rust call stack, so it cannot capture
or re-invoke that continuation. The one-shot tail model works precisely because "resume in tail
position" needs no reified continuation — the clause's value *is* the resumption.

Clearing the cliff needs an execution-model change, not a patch:
- **CPS / a free-monad interpreter** — make the continuation explicit, so it can be stored and
  re-invoked; or
- **the bytecode VM** (ADR-0029) with an explicit value+frame stack — capture a slice of *that* stack
  as the continuation (the explicit-stack VM is the natural home for real delimited control).

This is the long-flagged "multi-shot/PPL continuation cliff" (the effects design memory). It is the
single largest remaining piece of the effect keystone.

**First step taken (`crate::cps`):** a CPS effect core reifies the continuation at a `perform` site
as a first-class `Resume` value and demonstrates real multi-shot on a focused effect core — a
collect-all nondeterminism handler invokes the captured continuation *twice per `flip`*
(`flip() + flip()` → `[0,1,1,2]`).

**Integration into the tree-walker — re-execution/replay (artex-shp, artex-zm9.1).** The full `Expr`
AST + AST-driven handler clauses now run true multi-shot in `crate::runtime` *without* a CPS rewrite,
via a **re-execution / decision-trail** strategy: a `gr[*]` perform runs its handler clause with the
installing frame reified; a `resume(v)` records `v` on the frame's **decision trail** and
**re-executes the delimited body from the top**, *replaying* the recorded prefix (each earlier
perform returns its recorded value, positionally, via a replay cursor) until it reaches the
**frontier** — the first not-yet-decided perform — where the clause runs again. When the clause
returns, the region unwinds to the installing frame with the clause's value (the same abort signal
mult-0 uses). A clause may `resume` 0..n times and combine the results:
`pick() => resume(1) + resume(2)` over `let x = pick(); x*x` yields `1*1 + 2*2 = 5`.

Because replay is *positional* (a cursor over the trail, not a single slot), **multiple perform sites
per handled region** now work — each `choose()` is an independent decision point, and the second
becomes a fresh frontier under each choice of the first. A collect-all `amb` handler
(`choose() => resume(1) + resume(2)`, `+` concatenating result lists) over two `choose`s enumerates
all 2×2 outcomes into a list (`examples/nondet.ax`, `multi_shot_collect_all_nondeterminism_gathers_a_list`,
`multi_shot_multiple_perform_sites_enumerate_all_combinations`). This was previously a clean
"not yet supported" error; the cliff is cleared for the common nondeterminism/backtracking shape.

**What remains.** (1) The self-hosted `eval.ax` mirrors the *single-slot* re-evaluation strategy, so
it still rejects multiple perform sites — porting the positional-trail strategy there is the follow-up
(the host/self-hosted mirror is exact for single-perform programs). (2) Re-execution is O(paths ×
work-per-path) and re-runs *side effects* on each replay — sound for pure/idempotent bodies (the PPL /
search shape), but a body performing an *outer* observable effect on the replayed prefix would repeat
it; a snapshot/segmented-continuation or the VM's explicit-stack capture (ADR-0029) is the eventual
home for replay-free O(1) resumption.

## Consequences

- **The keystone is real for the common cases** — exceptions (mult-0), reader/io/tail-resumptive
  effects (mult-1), ambient and first-class (capability-directed) handling — interpreted and tested
  (`runs_mult0_abort_via_try_handle`, `runs_mult1_capability_via_with`, `io_handler_intercepts_print`,
  the composed `effects.ax`).
- **The frontier is explicit:** multi-shot is gated on reified continuations (CPS or the VM).
- **Self-hosted side:** `eval.ax` does not yet interpret effects — re-home this model into the
  self-hosted interpreter once the surface is needed there (a follow-up).

See ADR-0008 (operations/multiplicity), ADR-0010 (escape soundness), ADR-0029 (the VM — a home for
real continuations), `examples/effects.ax`.
