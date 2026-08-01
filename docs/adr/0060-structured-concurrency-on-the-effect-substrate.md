---
status: proposed
---

# Structured concurrency on the effect substrate

Concurrency in Artex is **not a second language layered over the effect system** — it is
**Operation**s interpreted by a scheduler **Handler**, and structured lifetime is a `nursery`
**scope** whose `with`-block *is* the handler's dynamic extent. `spawn` and `join` are Operations;
cancellation is the **Interruption** pathway (ADR-0004) delivered as a resource-safe unwinding that
reuses the **Escape soundness** stack (ADR-0010). There is **no `async` color**: a function's
concurrency requirements live in its **Effect row** like any other capability, so concurrent and
sequential code compose through the one mechanism Artex already has — handlers — rather than through a
viral `async`/`await` type. This decision **depends on multi-shot reification** (the multi-shot cliff,
ADR-0045; tracked as `artex-zm9.1`): a fiber that suspends and is later rescheduled *is* a re-invoked
**Resumption**, and until continuations reify at the perform site there is no fiber to reschedule.

## Context

Artex already owns every primitive structured concurrency needs, but has never assembled them:

- **Handlers interpret Operations** (ADR-0003/0006/0008): the row labels a computation's required
  Operations; a Handler gives them meaning; evidence-passing lowers them away. A scheduler is exactly
  a Handler for a `Fiber` Effect.
- **Continuation multiplicity is a grade** (ADR-0002/0008): a suspended fiber is a captured
  **Resumption** the scheduler re-invokes. A cooperative fiber that yields once and resumes once is
  `mult-1`; a fiber the scheduler may run **0 times** (spawned then the scope is cancelled before it
  starts) or **many times** (checkpoint/restart, speculative re-execution) is `mult-ω`. Concurrency
  therefore rides the *same* multiplicity semiring as PPL and backtracking.
- **Interruption is reserved** (ADR-0004): the taxonomy already carves out cancellation as *neither*
  a **Failure** *nor* a **Panic** — "its own resource-safe pathway" — and explicitly defers the
  semantics "to the concurrency/handler-soundness work." This ADR is that work.
- **Escape soundness** (ADR-0010): a reified **Resumption** "is a capability-like value" and its
  escape "reuses the same scope-tag + multiplicity-grade machinery." A fiber handle is precisely such
  a value; a `nursery` scope is precisely a Handler frame with a lifetime.

Prior art, read through Artex's vocabulary:

- **Trio nurseries / structured concurrency** (Nathaniel Smith): a task's lifetime is bounded by a
  lexical scope; the scope does not exit until every child has finished or been cancelled; errors
  propagate to the parent. This is *exactly* a Handler's dynamic extent — the `with nursery { }` block
  cannot pop its frame while children are live. We adopt the nursery discipline wholesale.
- **OCaml 5 effects** (`Effect.Deep`/`Shallow`): the scheduler *is* an effect handler; `fork`/`yield`
  are Operations; the runtime captures a one-shot continuation per suspension. This validates the
  "scheduler = Handler" thesis on a production runtime — but OCaml 5's continuations are **one-shot**,
  which is why cancel-and-restart is awkward there. Artex's `mult-ω` (once ADR-0045 lands) removes that
  limit natively.
- **Koka's** named-handler / `async` via effects, and **Eff** — same shape: no `async` keyword, only a
  handler. This is the direct evidence that handlers dissolve function coloring.

The problem this must solve — the one the vision calls out — is **function coloring**: in
`async`/`await` languages a caller must itself be `async` to call an `async` callee, splitting the
world into two non-composing halves. Artex must let a fiber-using function be called from anywhere the
row is satisfied, with no viral type.

## Decision

### 1. Concurrency is a `Fiber` Effect; the scheduler is its Handler

A single built-in **Effect** declares the concurrency Operations. Sketch:

```
effect Fiber {
  spawn[a](body: () -> a) -> Handle[a]     // grade gr[*] on the body's resumption
  join[a](h: Handle[a])   -> a             // mult-1: resumes with the child's result
  yield()                 -> ()            // mult-1: cooperative reschedule point
}
```

- `spawn` reifies `body` as a suspendable child computation and returns a first-class `Handle[a]`
  (a **Capability**-shaped value — sealed, graded, scope-tagged; ADR-0009/0010).
- `join` suspends the caller (a `mult-1` Resumption) until the child completes, then resumes with its
  value or re-raises the child's **Failure** into the caller's row.
- `yield` is the cooperative checkpoint — the only place a *cooperative* scheduler regains control (a
  preemptive scheduler inserts yields at safe points; see Open questions).

A **scheduler Handler** interprets `Fiber`. Because a Handler compiles away by evidence-passing
(ADR-0006), there is **no runtime concurrency monad**: the scheduler is ordinary code installed by a
`with`. Different schedulers (single-threaded deterministic, work-stealing, test/virtual-clock) are
just different Handlers for the same Effect — the program is written once against `Fiber`.

### 2. The `nursery` scope: structured lifetime is a Handler frame

The user-facing construct is a **scope**, spelled as a handler install whose dynamic extent bounds
every fiber spawned inside it:

```
with n = Nursery {          // installs a scheduler frame `n`
  let h1 = n.spawn { work_a() }
  let h2 = n.spawn { work_b() }
  // ... n.join(h1), n.join(h2) available
}                            // <-- the frame CANNOT pop until h1 and h2 are done or interrupted
```

The nursery is the **Trio invariant expressed as a Handler frame**: the `with` block's exit is the
*join point* — the frame's pop is blocked until all children have terminated. This is the whole of
structured concurrency, and it falls out of Handler-frame semantics (ADR-0045) at zero new mechanism:
a frame already has a lifetime; the nursery just refuses to pop with live children.

A `Handle[a]` is **scope-tagged to its nursery frame** (`Handle[H, s]`, ADR-0010 layer 2). This makes
"a fiber handle outlives its nursery" a *compile-time* error in the typed region and a runtime
**Failure** at a **Cast** **Boundary** — the identical machinery that stops a **Capability** or a
**Resumption** escaping its handler. There is no new escape story for fibers; there is *the* escape
story.

### 3. Interruption: resource-safe unwinding as its own pathway

Cancellation is the **Interruption** category, kept distinct from **Failure** and **Panic**
(ADR-0004). Its semantics:

- **Where it fires.** A fiber is interrupted only at a **checkpoint** — a `yield`, a `join`, or any
  `Fiber` Operation. Between checkpoints a fiber runs to the next checkpoint (no async-signal
  re-entrancy nightmare). This is Trio's "cancellation is delivered at checkpoints" made precise as
  "Interruption is delivered at a `Fiber` perform site."
- **How it unwinds.** Interruption walks the fiber's suspended Resumption **frame stack** from the top,
  running each frame's *finalizer clause* (the effect-handler analogue of `defer`/`ensure`) so
  resources acquired inside the fiber are released in reverse order. Because a Resumption *is* the
  reified frame stack (ADR-0045), unwinding is "invoke the continuation in interrupt mode" — the same
  reified continuation, re-entered to run its cleanup and then abort. This is **not** a `mult-0`
  Failure abort: a Failure aborts *to a handler that catches it*; an Interruption unwinds *to the
  nursery boundary* and is absorbed there (a cancelled child does not surface as an error to code that
  did not join it).
- **Propagation.** If any child fails, the nursery **interrupts its siblings** (Trio semantics), waits
  for their unwinding, then re-raises the original **Failure** at the nursery's `with` boundary — so
  the *cause* is a Failure in the parent's row, while the *sibling teardown* is Interruption. The two
  pathways stay cleanly separated exactly as ADR-0004 requires.
- **Uninterruptible regions.** A fiber may mark a region `mask { ... }` (mult-1 handler) inside which
  Interruption is deferred until the region ends — needed so a resource acquire→register pair is not
  torn apart. This is the concurrency reading of a critical section, and it is a Handler, not a keyword.

### 4. Interruption × Escape soundness × multi-shot

- **Escape soundness (ADR-0010).** Interruption is the *enforcement* of the nursery frame lifetime: a
  nursery cannot pop with live children *because* it interrupts and joins them first, which is what
  makes the scope-tag `s` on `Handle[H, s]` sound — no handle can be live-and-usable past a popped
  frame. Concurrency thus **closes** an ADR-0010 obligation rather than opening a new one: the
  "escaping multi-shot resumption" ADR-0010 names as the dual of capability escape is, concretely, a
  fiber that outlives its nursery, and the nursery's cancel-then-join is why it can't.
- **Multi-shot (ADR-0002/0045).** A fiber the scheduler runs many times (speculative execution,
  checkpoint/restart, a supervised fiber restarted on failure) requires a **`mult-ω`** Resumption —
  the multi-shot case. A cooperative fiber that suspends once per `yield` and is resumed once is
  `mult-1` and lowers with **no** stack copying (evidence-passing runs it in place, ADR-0006). So the
  common case (one-shot cooperative fibers) is **cheap and fully compiled away**, and only the
  restart/speculation minority pays the multi-shot boxing cost — the exact pay-as-you-go trade of
  ADR-0002, now applied to concurrency.
- **The dependency (`artex-zm9.1`).** All of this presumes the multi-shot cliff is cleared: a
  suspended fiber *is* a reified delimited continuation captured at a `Fiber` perform site, and until
  ADR-0045's CPS/VM continuation reification lands there is literally nothing to suspend and
  reschedule. This ADR is therefore **blocked on `artex-zm9.1`** for anything beyond run-to-completion
  fibers; the design is fixed now so 0045's work can target it.

### 5. No coloring — composition through the row, not a viral type

A function that uses concurrency simply carries the `Fiber` Operations (or a row alias
`type Conc = <spawn, join, yield>`) in its **Effect row**. There is:

- **No `async` keyword and no `Future`/`Task` return-type wrapper.** A concurrent function's *type* is
  `(...) -> a with <Conc, ...>` — a row obligation, not a distinct color of function.
- **No `await`.** `join` is an ordinary Operation call; the suspension is invisible at the call site,
  handled by the scheduler Handler exactly as `ask`/`io` are.
- **Free composition.** A caller "colors up" only by having the row satisfied — either it is inside a
  `with Nursery { }` (the row is discharged) or it re-exports the `Fiber` obligation to *its* caller.
  This is the same discharge story as every other effect; concurrency gets **no special composition
  rule**, which is precisely why it composes. Sequential code calls concurrent code (open a nursery)
  and concurrent code calls sequential code (a pure function has an empty concurrency row) with no
  bridge type between them.

### 6. Determinism by default where wanted

Because the scheduler is a **Handler**, determinism is a *choice of Handler*, not a language mode:

- A **deterministic scheduler** (single-threaded, fixed-order, virtual clock) makes a concurrent
  program **reproducible** — the same inputs schedule fibers in the same order every run. This is the
  default for tests and for any region that wants replayability; it is also what lets a concurrent
  program sit at the *proven* Pole (a fixed schedule is analyzable).
- A **parallel/work-stealing scheduler** is the same program under a different `with`, trading
  determinism for throughput. Swapping schedulers is swapping a Handler install — the archetypal
  Artex gradient move (`grade-as-selector` at the scheduler boundary).

## Consequences

- **One mechanism, not two.** Concurrency reuses Effect/Operation/Handler/Resumption/Interruption/
  Escape-soundness with **zero new core constructs** — `nursery`/`spawn`/`join`/`yield`/`mask` are
  surface sugar over a built-in `Fiber` Effect and its scheduler Handlers. The soundness stories
  (ADR-0002/0010/0045) are *inherited*, not re-proved.
- **The coloring problem is dissolved, not mitigated.** There is no viral type because there is no
  type to be viral — only a row obligation that discharges like every other. This is the headline the
  vision asked for.
- **Cheap common case, paid rare case.** One-shot cooperative fibers compile away (ADR-0006);
  restart/speculation fibers pay multi-shot boxing (ADR-0002). Cancellation cost is bounded by
  checkpoint frequency.
- **Interruption completes the ADR-0004 taxonomy.** The reserved third pathway now has semantics:
  checkpoint-delivered, frame-unwinding, nursery-absorbed, distinct from Failure and Panic.
- **Escape soundness is reinforced, not extended.** Fiber handles ride the existing scope-tag stack;
  the nursery's cancel-then-join is the runtime witness that makes the static tag sound.
- **Hard dependency on `artex-zm9.1`.** Suspend/reschedule/cancel-and-restart are unavailable until
  the multi-shot cliff is cleared (ADR-0045). Run-to-completion fibers under a trivial scheduler are
  the pre-0045 floor.

## Open questions

- **Cooperative vs preemptive.** The design above is cooperative (Interruption/reschedule only at
  checkpoints). Preemption needs compiler-inserted safe-points (loop back-edges, allocation sites) —
  tractable but a codegen commitment. Start cooperative; revisit preemption once the scheduler exists.
- **Parallelism vs concurrency.** A parallel work-stealing scheduler across OS threads needs the
  systems layer (ADR-0050/0053) and a memory model for shared state; the deterministic single-thread
  scheduler needs neither. Ship the deterministic one first; parallelism is a later Handler.
- **`mult-ω` fiber cost.** Whether checkpoint/restart supervision is common enough to justify making
  some fibers `mult-ω` by default, or whether it stays an explicit opt-in. Defer until PPL and
  concurrency multi-shot usage can be measured together.
- **Interruption of a `mult-ω` handler mid-flight.** Interrupting a fiber that is *itself* a multi-shot
  handler's suspended continuation (concurrency nested inside PPL, or vice versa) needs the
  de Vilhena–Pottier linearity-soundness argument extended to the interrupt pathway (the ADR-0002/0006
  carried soundness obligation, `artex-l5p`, now also spans Interruption).
- **Timeouts and deadlines.** A `timeout` is a nursery that interrupts on a clock Operation — expressible
  today, but its interaction with `mask` (an uninterruptible region that outlives a deadline) needs a
  policy.
- **Frontmatter status.** House format uses `status: accepted`; this ADR is filed `proposed` pending
  `artex-zm9.1` and review alongside the sibling 0054–0059/0061 batch.
