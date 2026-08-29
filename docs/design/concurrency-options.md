<!-- opus-4.8 · 2026-08-28 · context: the CONCURRENCY CAMPAIGN (epic artex-30d9) — the owner's
     "loudest silence": one fibers example, no doctrine, for a thesis that already claims device
     placement and cost quantales. The thesis-consistent hypothesis RESEARCHED here (not assumed):
     concurrency as EFFECTS — spawn/join/channel as ops, the scheduler as a handler, structured
     concurrency as regions (the ADR-0139 V3 region-close cap-invalidation is the dynamic-extent
     discipline it rides). Produced at HEAD 3b63ea3+ (evidence campaign's E2 running concurrently —
     no rebuild/ax-test), probes in /tmp/conc-probes/ run via `scripts/ax <check|run>` under
     `( ulimit -v 16777216; timeout … )`. HEADLINE PROBE RESULTS: (P1) fibers.ax native = 42 — the
     Eager (deterministic-eager, run-to-completion) scheduler works; both clauses are tail-resumptive
     so it COMPILES AWAY (fibers.ax:24-27). (P2) nondet.ax native = 12 — the native multi-shot ms
     driver runs. (P3) a two-yield generator (`yield(10); yield(20)`, handler `v + resume(0)`) native
     = 30 — a producer/consumer YIELD shape works on the ms trail TODAY, single region. (P4) DECISIVE:
     the same shape with a `print` per step DEGRADES to the interp tier ("effect shape not AOT-native
     yet") AND re-runs the prefix — "A" printed 3×, "B" 2× — the ADR-0045 re-execution/replay wall,
     unsound for any fiber that does IO. (P5) the allocator is glibc `@malloc` (llvm.ax:473); the AOT
     no-free heap never frees value cells (mem_free is scratch-only, rt.ax:614/837) → thread-safe by
     accident; the GC (interp default) is a SINGLE global GcState + single-thread conservative stack
     scan (gc.ax:1-20, pthread_attr_getstack) → categorically not thread-safe. No thread/atomic/epoll
     surface exists (is_mem_intrinsic, llvm.ax:436-448); the only pthread_* declares are the GC's own
     stack-bounds query (llvm.ax:4342-4346).
     EXTENSION (owner widening, recorded on artex-30d9 — the full spectrum: async, multithreading,
     multiprocessing, data-parallelism, the checked-parallelizability angle, actors, distributed):
     F7-F10 added, ladder rebuilt. NEW PROBE HEADLINES: (P6) MULTIPROCESSING WORKS TODAY — a parent
     `system("child & child & wait")` + read_file of both outputs runs native, exit 21 (parent.ax);
     REAL PARALLELISM MEASURED: two spin children serial 0.232s vs parallel 0.116s at 197% CPU — a
     clean 2× on two cores through the shell seam, zero new machinery (pserial/ppar). (P7) sys_poll
     IS user-program-callable (pollprobe: ready-on-EOF→1, empty-pipe-timeout→0 — exactly the
     llvm.ax:782-793 contract); single-fd only. (P8) the serialization surface is BARE — no wire
     format; the smt.ax precedent (smt.ax:87-89) writes a text file, shells out, string-parses the
     reply; the only render plumbing is int_to_str/concat/print. -->

# The Concurrency Campaign — the options brief (artex-30d9)

*A pre-ADR doctrine brief. Sibling of `evidence-campaign-options.md`; input to the probe critic and
the owner's fork walkthrough. The charter (widened 2026-08-28 to the FULL spectrum — async,
multithreading, multiprocessing, data-parallelism, actors, distributed) — say what concurrency MEANS
in Artex, name each rung honestly against what the machinery does TODAY, and name what the native
floor needs for real parallelism. The thesis-consistent hypothesis (researched, not assumed):
concurrency is EFFECTS — `spawn`/`join`/`yield`/`channel` are Operations, the scheduler is a
Handler, structured concurrency is a region. NOT: a new `async` color, a `Future` type, preemption,
real threads, or async IO in v1.*

**Motivation, one sentence.** The doctrine is already WRITTEN (ADR-0060, *proposed*: scheduler =
handler, nursery = handler frame, cancellation = Interruption, no `async` color) and is *blocked on
multi-shot reification* — but the probes show the real v1 boundary is narrower and sharper than
"multi-shot": run-to-completion fibers and pure generators work on the machinery TODAY (P1/P2/P3),
while the moment a fiber performs an observable effect the re-execution trail **re-runs it** and the
program falls to the interp tier (P4) — so the true blocker is not multi-shot (that exists) but
**replay-free, storable, O(1)-resume continuation capture**, which does not.

---

## 0. On the table, already decided, deferred

**On the table:** F1 the concurrency/parallelism doctrine split + the honest v1 rung; F2 structured
concurrency as regions (nursery = region-close); F3 channels/communication; F4 the threading floor
(assess only); F5 the tier story (native compile-away vs the replay driver vs honest-interp); F6 the
explicit non-goals; F7 async / IO-driven concurrency; F8 multiprocessing (the v1 PARALLELISM
candidate); F9 parallelizability as a checked property (the Artex-unique angle); F10 actors +
distributed (assess/horizon).

**Already decided, and this brief conforms to it:**
- **ADR-0060 is the doctrine** (proposed): concurrency is a built-in `Fiber` effect, the scheduler is
  its handler, `nursery` is a handler frame whose exit is the join point, `Handle[H,s]` is scope-
  tagged, cancellation is Interruption (ADR-0004) reusing Escape soundness (ADR-0010). This brief does
  not re-litigate the doctrine; it **reality-checks the v1 rung** and **sequences the floor**.
- **The tail-resumptive compile-away** (ADR-0006): a handler whose clauses are all tail `resume`
  lowers to evidence-passing with no runtime monad. fibers.ax's `Eager` is exactly this (fibers.ax:
  24-27) — proven native (P1).
- **The multi-shot machinery SHIPS on both tiers** (ADR-0045/0132): the positional decision-trail
  replay (eval.ax:1287-1420 interp; the native `$ms` driver, llvm.ax:2295-2319/1677-1718). It is a
  **re-execution** model — `resume(v)` records `v` and re-runs the delimited body from the top
  (eval.ax:1151-1156). Sound for pure/idempotent bodies (PPL/search); **re-runs observable effects**
  (P4, ADR-0045's own named limit).
- **Region-close cap-invalidation** (ADR-0139 V3): a capability minted by `with c = H {…}` is marked
  dead at region close and every later use dies named (`cap_dead`; eval_withcap + frame_closed,
  eval.ax:1487-1530, :1314). This IS the runtime witness for a scope-tagged fiber handle.

**Deferred, explicitly (the "v1 does NOT do" list — F6):** preemption (compiler-inserted safe-points);
real OS threads / parallelism (the floor, F4 — assessed not built); atomics + a shared-memory model;
async IO (no epoll/kqueue surface — the only OS I/O is blocking `sys_read` + a one-fd `sys_poll`,
is_mem_intrinsic llvm.ax:436-448); `select`/`race` combinators; work-stealing schedulers.

---

## F1 — the doctrine split: concurrency vs parallelism, and the honest v1 rung

**The OCaml 5 lesson, in Artex vocabulary.** OCaml split its story: **effects/fibers give
CONCURRENCY** (interleaving on one core, one-shot continuations) and **domains give PARALLELISM**
(multi-core, a separate mechanism with its own memory model). The composition lesson is that these are
*two axes*, not one — and Artex's own ADR-0060 already agrees ("parallelism is a later Handler"). The
probes confirm the axes are physically separated here too: concurrency rides the existing handler
machinery (P1-P3); parallelism needs the native floor (F4) that does not exist.

**But the concurrency axis is itself split by the probes**, and this is the finding the doctrine did
not have. Three tiers of "cooperative", not one:

1. **Run-to-completion** (Eager, P1): `spawn` runs the task at the spawn site, the handle *is* the
   result, `join` unwraps. Tail-resumptive → compiles away. **Works today, native.**
2. **Pure generators / nondeterminism** (P2/P3): `yield`/`choose` as a `gr[*]` multi-shot op; `resume`
   drives the body forward via re-execution. **Works today** — but only because the body is pure.
3. **Interleaving-with-effects** (P4): a fiber that `yield`s *and* does IO. The re-execution trail
   **re-runs the IO** ("A" ×3), and the program **falls to the interp tier**. This is not a bug to
   patch — it is the model. Re-execution cannot express "park fiber A mid-IO, run fiber B, come back"
   without repeating A's effects, because the trail's continuation is the *whole delimited body*, not
   a suspended stack slice.

**So the real blocker is named wrong in ADR-0060.** ADR-0060 says v1 is blocked on "multi-shot
reification (artex-zm9.1)". Multi-shot reification *shipped* (P2). What a real interleaving scheduler
needs is the OTHER half ADR-0045 flagged as remaining: **replay-free, O(1), storable one-shot
resumption** — a suspended stack slice you park and resume once, without re-running the prefix. That
is the VM's explicit-stack capture (ADR-0029) or segmented/one-shot delimited continuations, and it is
*not* the re-execution trail.

**Recommendation — the sequencing (see the full-spectrum ladder):**
- **v1 = run-to-completion structured concurrency as a library** (C1) — `nursery`/`spawn`/`join` over
  the Eager compile-away (P1) + the region-close discipline (F2). No `yield`, no interleaving. This is
  genuinely buildable today and delivers the doctrine's *shape* (no color, row-carried, nursery-
  scoped) even without suspension. Ship it; it is honest and it teaches the model.
- **v1.5 = process parallelism** (C2, F8) — the widened charter's surprise: real multi-core through
  the process seam works TODAY (P6) and dodges every F4 wall. Before cooperative interleaving, not
  after.
- **v2 = cooperative interleaving + async** (C3/C4) — `yield` + a round-robin scheduler + the event
  loop — gated on replay-free storable resumption (the ADR-0045 remainder / ADR-0029 VM), NOT on
  multi-shot. Name this blocker precisely so the campaign does not "wait for multi-shot" that already
  landed.
- **v3 = shared-memory thread parallelism** (C6) through the extern seam (F4), with the memory-model
  homework named, interacting with epic artex-jzbq (the memory wall). Assessed here, not built.

## F2 — structured concurrency as regions: the nursery is a region-close

**The discipline already exists.** ADR-0139 V3 makes a `with c = H {…}` capability *invalid after its
region closes*: the frame carries a liveness flag, close marks it, and every capture sees the death
through the shared frame handle (eval.ax:1487-1530). A **fiber handle is exactly such a capability**,
and a **nursery is exactly such a region** — "a handle outlives its nursery" becomes the *same*
`cap_dead` death V3 already ships, at *zero new mechanism*. This is the strongest structural result in
the brief: the scope-tag soundness ADR-0060 §2/§4 promises is not future work — the runtime witness is
in the tree.

**The two halves of a nursery, split by the v1 line:**
- **The invalidation half** — a handle is dead past its scope — is V3, done (eval.ax:1314/1530).
- **The join half** — the region cannot *pop* with live children — is trivial for run-to-completion
  (children are already done at close, P1) and needs the scheduler for interleaving (v2): close must
  drive every parked child to completion before it returns.

**The failure story = the existing abort discipline.** A child's `Failure` is a mult-0 abort
(`$abort` unwinding to the installing frame, eval.ax throughout; ADR-0045 mult-0). ADR-0060 §3's
"a failing child interrupts its siblings then re-raises at the nursery boundary" maps onto: the abort
unwinds to the nursery frame; sibling teardown is the Interruption pathway (unbuilt — the v2/v3
finalizer-clause work). v1's run-to-completion nursery gets the *re-raise* for free and defers
*sibling interruption* (no live siblings to interrupt).

**Recommendation:** pin the nursery to the region-close machinery explicitly — `with Nursery {…}` is a
`with c = …` whose `c` is the nursery capability, its children scope-tagged to `c`'s frame. v1
acceptance: a spawned handle used after the nursery closes dies `cap_dead` (V3), and a child Failure
re-raises at the nursery boundary (mult-0 abort).

## F3 — channels / communication

**Two shapes, both handler-mediated (no new core construct):**
- **(a) a channel capability with a caller-owned buffer cell** — `chan()` mints a capability holding a
  ring-buffer cell (the ADR-0135 buffer-floor precedent: caller-owned `mem_alloc` cells, mutated in
  place); `send`/`recv` are ops on it. A non-blocking bounded buffer is expressible on the eager tier
  *if the schedule never needs recv to park*.
- **(b) CSP rendezvous through the scheduler** — `recv` on an empty channel *suspends* the caller and
  the scheduler runs a sender; a rendezvous is two parks and a handoff.

**The probe verdict (P3/P4):** shape (a) with a *statically satisfiable* schedule (every `recv` has a
value waiting) is a generator, and generators work today (P3, single region). But (b) — and (a) the
moment a `recv` must **block** — needs the caller to *park*, i.e. storable resumption (v2). The two-
fiber ping-pong the charter asked about is (b): I probed the generator half (P3 = 30, works) and the
IO/blocking half (P4 = degrades + replays). **A real ping-pong of two fibers that each do work between
sends is not expressible on the re-execution trail** — same wall as F1 tier 3.

**Recommendation:** channels are a v2 library on the same storable-resumption substrate as `yield`;
they add no new blocker. In v1, ship only the non-blocking bounded buffer (shape a, statically
non-parking) if a customer needs it — otherwise defer channels wholesale to v2. Do NOT design a
bespoke channel runtime; a channel is a capability + the scheduler handler.

## F4 — the parallelism floor (assess, don't build)

pthreads would enter through the **L8 dlsym extern seam** the same way `cblas_sgemm` does today
(`call_sgemm` via `sys_dlopen`/`sys_dlsym`, is_mem_intrinsic llvm.ax:441; the FP-callN template).
`pthread_create`/`pthread_join` are one `dlsym` each. The declares even exist already (llvm.ax:4342-
4346 — but only for the GC's stack-bounds query, not exposed to programs). So the *entry* is cheap.
The **walls**, named with file:line:

1. **Allocation is thread-safe by ACCIDENT — and the charter's hypothesis is half-right.** It is *not*
   a single global bump cursor; `mem_alloc` lowers to glibc `@malloc` (llvm.ax:470-475), which is
   itself thread-safe. And the no-free discipline means value cells are **never freed** (mem_free is
   scratch-only: sort temporaries, syscall cstrings — rt.ax:614/837/928, never an Artex cell) → **no
   use-after-free race is possible on value cells.** So AOT (AX_GC=0) allocation across threads is
   genuinely safe. This is the one wall that ISN'T a wall.
2. **The GC (interp default, ADR-0119) is categorically not thread-safe.** A single global GcState
   (`@g_gcs`), an unguarded `gc_in` reentrancy flag, and a **single-thread conservative stack scan** —
   `pthread_attr_getstack` on the main thread's bounds + `_setjmp` register spill + `llvm.frameaddress`
   (gc.ax:1-20). A second thread's live roots live on a stack the collector cannot see → premature
   free. Threading the interp tier requires either per-thread GcState + stop-the-world, or forcing
   AX_GC=0 (which reintroduces the interp's unbounded leak, ADR-0119). **This is where epic artex-jzbq
   and this campaign collide: the memory wall's arena/GC decision is a precondition for parallelism —
   name the interaction, do not solve it here.**
3. **Shared mutable cells have no synchronization and cells MOVE.** `list`/`dict` grow via
   `mem_realloc` *in place* (rt.ax:492/537) — the buffer is reallocated and may move; a shared handle
   read concurrently with a grow is a classic race on a moving object. `store64`/`load64` are plain,
   unordered. Any shared-heap parallelism needs either immutability-at-the-boundary (send-by-move, the
   Rust/Pony discipline) or a real memory model + atomics — neither exists.
4. **The ms trail is per-FRAME, not per-thread.** Each `with` frame owns a shared mutable trail map
   ("$ts:<id>", ts_new, eval.ax:1379) threaded through the env by handle. Two threads sharing a
   region's trail race on the cursor; but more fundamentally the trail is a *replay* structure, not a
   *scheduling* structure, so it does not transfer to a parallel scheduler at all.

**Recommendation:** v3, and only after artex-jzbq settles the heap. The doctrine (ADR-0060 §6) is
right that a parallel scheduler is "the same program under a different Handler" — but the Handler needs
a thread-safe heap under it. Assess-only for this campaign; produce the wall list (this section) as the
input to the jzbq interaction, not a v1 deliverable.

## F5 — the tier story: which driver does a scheduler need?

**`yield` is by nature non-tail.** A cooperative scheduler's `yield` clause does not `resume` in tail
position — it parks the fiber and runs another, resuming later. So the Eager compile-away (all-tail,
P1) covers *only* run-to-completion. Anything that suspends needs the non-tail path, and the non-tail
path today is the **re-execution trail** — which the probes prove **re-runs effects and degrades to
interp** (P4). So:

- **v1 run-to-completion is NATIVE** (Eager compiles away, P1) — a genuine native concurrency rung.
- **v2 interleaving is either honest-dynamic-tier OR needs new native machinery.** On today's machinery
  a yielding-with-effects scheduler runs on the interp tier by construction (P4's degrade message is
  the system telling the truth). A *native* v2 needs the replay-free storable resumption (ADR-0029 VM
  stack-slice) — the same thing F1 named. **A trampoline does not rescue this**: spelling the scheduler
  as an all-tail trampoline over an explicit fiber queue would make it compile away, but only if each
  fiber's *continuation* is a storable value to enqueue — which is exactly what's missing. The
  trampoline needs the reified continuation; it doesn't manufacture it.

**Recommendation:** state plainly that v1 concurrency is native (run-to-completion) and v2 concurrency
is **honest-dynamic-tier until the VM continuation capture lands** — do not promise a native
interleaving scheduler on the re-execution trail. The interp tier running v2 by construction (P4) is a
feature, not a failure: it is the gradient the thesis sells.

## F6 — what v1 does NOT do (named)

Preemption (needs compiler-inserted safe-points at back-edges/allocs — ADR-0060 open question);
real OS threads and multi-core parallelism (F4, gated on artex-jzbq); atomics and a shared-memory
model; async IO (**no epoll/kqueue** — only blocking `sys_read` + single-fd `sys_poll`, llvm.ax:436-
448); `select`/`race`/timeout combinators; work-stealing; `mask`/uninterruptible regions (ADR-0060 §3,
needs the Interruption pathway which is unbuilt).

## F7 — ASYNC: IO-driven concurrency (the event loop as a handler)

**The doctrine extension is one sentence:** async is the F1 model with a scheduler handler that
consults *fd readiness* instead of a round-robin queue — `io_read(fd)` is an op whose handler parks
the performing fiber until `poll` says ready, then resumes it. No `async` color, no `Future` — the
row carries the obligation, exactly as ADR-0060 dissolves it. Koka's async and OCaml's eio are this
shape; nothing about IO changes the handler thesis.

**The honest dependency, stated flatly: parking a fiber IS storable resumption.** "Park until fd
ready" and "park until rescheduled" are the same operation with a different wake predicate. Async
therefore rides the **identical blocker as v2 `yield`** (F1/F5 — the ADR-0045 replay wall, P4) and
**lands WITH v2, not before**. Any brief that sequences "async first" is selling the one thing the
machinery can't do.

**The surface audit:**
- `sys_poll(fd, timeout_ms)` exists, is **user-program-callable** (probed, P7: pollprobe — 1 on
  ready/EOF, 0 on timeout, matching the contract at llvm.ax:782-793), and is **single-fd** — one
  pollfd packed into one i64 word (llvm.ax:786-798); the LSP debounce loop is its only consumer
  (lsp.ax:540). An N-fd `sys_poll` is a small intrinsic widening (the pollfd array generalizes), not
  a new seam.
- epoll/io_uring do **not** exist and are an **extern-seam question** (the L8 FP-callN/dlsym
  template, llvm.ax:441 precedent) — mechanical entry, but pointless before storable resumption
  exists: an epoll loop with nothing to park is just blocking IO with extra steps.
- All IO today is blocking: `sys_read`/`sys_fwrite`/`sys_open_*` (is_mem_intrinsic, llvm.ax:443-445).

**What async-lite IS buildable at v1 (assess):** a poll-loop scheduler over **run-to-completion**
fibers — the handler keeps a list of (fd, task) pairs, `sys_poll`s each in turn (single-fd is enough
for a small N), and runs a ready task *to completion* (Eager tier, compiles away). No parking, so no
blocker — but also no mid-task suspension: a task that reads twice blocks between reads. This is
select-loop-1995, honestly named; it serves the "LSP-shaped server" use case (one loop, short
handlers) and nothing else. Recommend: mention in the ADR as a pattern, do not build library surface
for it.

**Recommendation:** async is **C2's twin** — same rung, same blocker, one extra ingredient (the
readiness predicate = N-fd `sys_poll` or epoll-via-dlsym). Fold it into C2's acceptance rather than
giving it its own rung.

## F8 — MULTIPROCESSING: the v1 PARALLELISM candidate (assessed, and it works)

**The insight, verified.** The no-free single-threaded runtime is *ideal* for process isolation:
each process owns its whole heap (no shared cells, so F4 walls #2-#4 — the GC, the moving realloc
cells, the per-frame trail — **never cross a process boundary**); the categorically-unsafe GC stays
single-threaded per process by construction; and the no-free discipline's cost (unbounded growth) is
*bounded by the child's lifetime* — a short-lived worker process is exactly the "bounded-lifetime
batch" ADR-0119 says the no-free heap is right for. Multiprocessing is not a workaround here; it is
the parallelism model this runtime was accidentally built for.

**Probed — it works TODAY (P6).** The smt.ax precedent (write request file → `system("z3 …")` →
string-parse the reply, smt.ax:87-89) generalizes: a native parent ran
`system("./child & ./child & wait")` and `read_file`'d both outputs — exit 21, correct. And the
speedup is REAL: two spin children, serial 0.232s vs parallel 0.116s at **197% CPU** — a clean 2×
on two cores through the shell seam with **zero new machinery** (probes parent.ax / pserial / ppar).

**What exists / what's needed:**
- *Exists:* `sys_system` (spawn via `/bin/sh` — rt.ax:933), the fd surface (`sys_open_r/w`,
  `sys_read`, `sys_fwrite`, `sys_poll` — enough for file-based IPC and, with `sys_open` on a fifo,
  named pipes), and the smt.ax subprocess-discharge precedent as the proven shape.
- *Needed, mechanical:* `fork`/`posix_spawn` + `pipe2` + `waitpid` via the L8 dlsym seam (each one
  declare + one FP-call — same entry as `call_sgemm`, llvm.ax:441) to replace the shell string with
  real process handles and anonymous pipes. `system`'s shell indirection is fine for the probe and
  wrong for the library (quoting, no pid, no kill).
- *Needed, a REAL GAP — the wire format.* Nothing serializes (P8): the only value→bytes plumbing is
  `int_to_str`/`concat`/`print`, and nothing parses back but hand-rolled string scans (the smt.ax
  verdict scan; the compiler's own parser). A channel between processes needs a wire format for at
  least ints/strings/lists — name it as the one new design surface F8 requires. (Candidates: a
  length-prefixed binary of the tagged value model — cheap because the layout is already fixed; or
  s-expr text riding the existing string plumbing. Decide at the ADR, not here.)
- *The supervisor story maps onto F2 exactly:* a process nursery is a region whose capability holds
  the child pids; **region close = waitpid every child (the join half) + kill on abort (the
  interruption half)**; a pid handle used after its nursery closes dies `cap_dead` (the V3
  machinery, eval.ax:1487-1530, unchanged — the handle is just a pid instead of a frame id). Child
  Failure = nonzero exit status re-raised at the nursery boundary. Unlike the fiber case, the JOIN
  half needs no scheduler — `waitpid` IS the park, done by the OS.
- *The tier story is trivially clean:* both tiers already shell out (the interp runs `system` today);
  no driver interaction — a child process has no shared trail (F4 wall #4 dissolves).

**Recommendation: promote multiprocessing to the v1.5 PARALLELISM rung** — after C1 (it wants the
nursery discipline to hang pids on), before C2 (it needs none of C2's blocker). Everything is
mechanical except the wire format, which is the one honest design task. This reorders the campaign's
parallelism story: process-parallelism lands *years* of rungs before thread-parallelism (C6), and
the F4/jzbq heap homework stops gating "Artex can use two cores."

## F9 — parallelizability as a CHECKED property (the Artex-unique angle)

**The claim to assess:** the effect system can *prove* a kernel safe to fan out. The ingredients all
exist: (i) an **empty effect row** — the checker already knows a fn performs nothing; (ii)
**birth-locality** (ADR-0135 V5) — the fresh-store analysis `fr_fresh`/`fr_born_args`
(llvm.ax:2288-2353) already computes, per-fn, whether every store lands in a cell *born inside the
region* (`mem_alloc`/`list`/`dict` births, fr_birth_builtin llvm.ax:2319, freshness threaded through
lets/calls); (iii) the pack discipline's fresh-buffer kernels (ADR-0136). A fn with an empty row
whose only stores are born-local is **pure-by-construction — and the compiler already computes both
halves** (the row at check, freshness at emit; today freshness only gates ms-driver replay safety).

**What a `par_map` contract would say:** `par_map(f, xs)` requires (checked) f's row empty + f
fresh-store-pure; the runtime then fans out over *whichever substrate is installed* — and because
the check is substrate-independent, the SAME certificate licenses all three executors: processes
(F8 — serialize the slice, the v1.5 executor), threads (C6 — safe precisely because f provably
touches no shared cell, sidestepping F4 wall #3 *for the kernel's own stores*; the input array is
read-shared, which plain loads tolerate on the never-freed heap), or the q54/MLIR device lane (the
epic's placement thesis — a device kernel is the limiting case of "no shared mutable state").
Determinism falls out free: a pure kernel's fan-out is order-independent, so `par_map` under a
deterministic handler replays exactly (ADR-0060 §6's story, now with a proof obligation).

**Is this actually unique?** Assessed honestly: Rust proves *data-race freedom* via ownership — a
different claim (races are impossible; scheduling is still manual, and `rayon` still asks you to
pick `par_iter`). Haskell's purity licenses `par` sparks but purity is global, not gradual, and
effects hide in IO. Koka/OCaml have the rows but neither ships a "row-empty + heap-local ⇒
auto-fan-out" checker. The Artex claim — **effect-visible purity, checked gradually, licensing
automatic fan-out across substrates chosen by a handler** — appears to be genuinely unclaimed
territory, and it is the epic's cost-quantale/placement thesis made concrete.

**What is assess vs buildable:** the *checker* is buildable NOW at the emit tier (fr_fresh exists;
lifting it to a named surface check — "this fn is par-safe" — is exposure, not new analysis; note
honestly that fr_fresh is per-fn conservative, llvm.ax:2307: pointer params stay rejected, so v1
certifies fresh-allocating kernels, not in-place ones). The *executors* are the other rungs (F8
processes at v1.5; threads/devices later). Recommend: **C5 = the `par_safe` check + `par_map` over
the F8 process executor** — the unique story shipped on the cheap substrate, executors upgraded
later without touching the contract.

## F10 — actors + distributed (assess-only)

An **actor is a library, not a mechanism**: a process (F8) or fiber (C2) owning a mailbox channel
(F3), its behavior a handler over a `Mailbox` effect (`recv_msg() -> Msg`; send is a channel op on
the actor's capability); supervision trees are nurseries nested (F2/F8 — a supervisor region whose
close kills/restarts children is the Erlang shape on the V3 discipline). Everything is composition
of rungs already on the ladder; the one Erlang ingredient with no Artex story yet is *selective
receive* (defer). **Distributed** — actors across machines — is the named horizon: it inherits F8's
wire-format gap at full severity (versioning, closures-on-the-wire: refuse) and adds
failure-detection; out of scope beyond the name.

---

## Proposed ladder — the full spectrum, each rung's blocker named

1. **C1 — run-to-completion structured concurrency (v1, native). Blocker: none.**
   `nursery`/`spawn`/`join` over the Eager compile-away (fibers.ax:24-27) + region-close
   scope-tagging (ADR-0139 V3, eval.ax:1487-1530). No yield. Pin: a handle used after its nursery
   closes dies `cap_dead`; a child Failure re-raises at the boundary (mult-0 abort). **Promote
   ADR-0060 with the corrected blocker language.**
2. **C2 — multiprocessing = the v1.5 PARALLELISM rung (F8). Blocker: the wire format (the one
   design task); the rest is dlsym-mechanical.** posix_spawn/pipe/waitpid via the L8 seam; process
   nursery = region close ⇒ waitpid/kill on the V3 machinery; proven 2× today (P6). Pin: a
   two-worker fan-out beats serial on wall-clock through real pipes (not shell strings), and a pid
   handle past its nursery dies `cap_dead`.
3. **C3 — cooperative `yield` + ASYNC, one rung (v2; F1+F7). Blocker: replay-free storable one-shot
   resumption (the ADR-0045 remainder / ADR-0029 VM stack-slice) — NOT multi-shot (shipped).**
   Round-robin scheduler + the event-loop handler (readiness via N-fd sys_poll or epoll-by-dlsym).
   Interp-tier until native capture lands (F5). Pin: the P4 two-fiber IO ping-pong interleaves
   without re-running effects.
4. **C4 — channels (v2, C3's substrate; F3). Blocker: same as C3 (blocking recv = park).**
   Channel capability + caller-owned buffer (ADR-0135 floor); cross-process channels = C2's pipes +
   the wire format.
5. **C5 — `par_safe` + `par_map` (F9, the unique story). Blocker: none new — exposure of fr_fresh
   (llvm.ax:2288-2353) + the empty-row check, executing on C2's process substrate.** Pin: a
   fresh-allocating kernel par_maps across processes with a checked certificate; an impure kernel
   REFUSES named. Executors upgrade later (threads C6, the q54 device lane) without contract change.
6. **C6 — shared-memory threads (v3, assess-only here; F4). Blocker: the jzbq heap decision (GC
   thread-safety / arena story) + atomics + a memory model.** pthreads enter by dlsym when the heap
   is ready; the F4 wall list is this campaign's deliverable to jzbq.
7. **C7 — actors (library over C2/C3/C4; F10). Blocker: its ingredient rungs.** Distributed stays a
   named horizon.
8. **File, don't build:** preemption/safe-points; select/race/timeouts; work-stealing; `mask`;
   epoll/io_uring before C3; selective receive; closures-on-the-wire (refuse at the boundary).

## §-for-the-critic — what to fire at

**[source] claims (load-bearing, probe or read to confirm):**
1. **The v1 blocker is storable-resumption, not multi-shot** — the claim rests on P4 (yieldio re-runs
   "A" ×3 and degrades). Confirm: is there ANY spelling of a two-fiber interleave-with-effects that
   the re-execution trail handles soundly? Re-probe a scheduler that parks via an explicit fiber queue
   (does the trail's per-frame cursor let two `with` regions alternate, or does each region's replay
   restart the other?). If even one sound interleave exists, C2's gating weakens.
2. **The nursery = region-close mapping is exact** — confirm `Handle[H,s]` scope-tagging is literally
   the eval_withcap frame-liveness (eval.ax:1530 `cap_dead`), not an analogy. Does a fiber handle
   *stored in a struct/list* that outlives the nursery still trip `cap_dead`, or does the capture
   defeat it (the ADR-0139 V3 "capture wins" note, eval.ax:1310)? If capture defeats it, F2's headline
   result is softer than stated.
3. **Allocation is thread-safe-by-accident** — confirm glibc `@malloc` (llvm.ax:473) is the *only*
   allocation path (no interposer under AX_GC=0) and that NO value cell is ever `mem_free`'d (the grep
   shows scratch-only; confirm ax_ctor/ax_str/list/dict cells are never freed). If the GC interposer is
   linked even at AX_GC=0 anywhere, wall #1 becomes a wall.
4. **The re-execution trail re-runs OUTER effects on replay** — P4 shows the *body's* IO repeats.
   Confirm this is the ADR-0045 §"what remains" limit verbatim, and that the native ms driver
   (llvm.ax:2295-2319) has the same property (P4 degraded before reaching it — probe a pure-body
   multi-perform native to pin that the native driver itself is replay, not that only the interp is).
5. **No async IO surface beyond sys_poll** — sys_poll IS user-callable single-fd (P7, llvm.ax:
   782-798); confirm there is no epoll/io_uring/kqueue intrinsic anywhere, and that widening sys_poll
   to N fds is really the small change claimed (the packed-i64 pollfd trick generalizes to an array?).
6. **Async = yield (F7's flat claim)** — "parking on fd readiness needs the same storable resumption
   as parking on a queue." Fire at the async-lite escape hatch: can a poll-loop over run-to-completion
   tasks + CPS-by-hand (the task stores its OWN explicit state machine) serve real servers without the
   blocker? If yes, async-lite deserves library surface, not just an ADR mention.
7. **The F8 multiproc rung is as cheap as claimed** — P6 proved the shell shape; the claim is that
   posix_spawn/pipe2/waitpid enter by dlsym exactly like call_sgemm (llvm.ax:441). Confirm the L8
   FP-callN template handles their signatures (posix_spawn is 6 args with out-params — does the
   template do pointer out-args?); probe a fifo (`mkfifo` + sys_open_r/w) for a no-new-intrinsic pipe
   today. And the wire-format gap: confirm NOTHING else serializes (no hidden render surface in
   fmt.ax/doc paths that could be borrowed).
8. **fr_fresh certifies par-safety (F9)** — the claim leans on the V5 fresh-store analysis
   (llvm.ax:2288-2353) computing "all stores born-local." Confirm the analysis' conservatism is the
   RIGHT direction for a safety certificate (rejects sound programs, never accepts unsound — the
   pointer-param rejection, llvm.ax:2307) and that the empty-row check composes with it at a place a
   surface check could live. Fire at the read-shared claim: concurrent plain loads on the never-freed
   heap are safe ONLY if no one grows the shared list mid-map (mem_realloc moves, rt.ax:492) — does
   the certificate need "inputs un-grown for the map's extent" as a third leg?
9. **The V3 machinery carries pid handles (F8's nursery claim)** — cap_dead rides frame liveness for
   HANDLER capabilities (eval.ax:1487-1530); a process nursery capability is a new *kind* of cap.
   Confirm the mechanism is agnostic to what the cap holds, or name the delta.

**Probes to re-fire or extend:** P4's replay count (A×3, B×2) wants the exact re-execution arithmetic
pinned (why 3 and 2 — is it O(yields²)?); a native pure-body two-perform to separate "interp replays"
from "the driver replays"; a fiber-handle-stored-in-a-list escape probe for critic point 2; a fifo
IPC probe (critic 7); a 4-child speedup probe to confirm P6 scales past 2 cores.

---

## CRITIQUE FOLD (2026-08-29, the adversarial critic — probes re-fired in /tmp/conc-critic/; THE FOLD BINDS)

Every §-for-the-critic claim was re-fired from source. Verdicts: claims 1/4/5 CONFIRMED
(claim 1 strengthened — see below), claim 2 confirmed WITH the brief's citation inverted,
claim 3 substance-confirmed with one inaccuracy, claims 7/8/9 partially — the deltas are
the fold. ADR-0060's stale-blocker characterization verified accurate.

**The load-bearing correction (anchor inversion, F2/critic-2).** The brief cited "the
ADR-0139 V3 'capture wins' note, eval.ax:1310" as a risk to the nursery headline. The
comment says the OPPOSITE: the frame LIST is a shared mutable handle, so eval_withcap's
close-mark is visible THROUGH every capture — it is KEY-REMOVAL (the abandoned design)
that capture defeats. Re-fired (laund.ax): a cap stored in a list in-region and used
after close dies at the directed perform. **Capture cannot defeat region-close death —
F2's headline is STRONGER than the brief claimed.** Two caveats: the death fires only at
directed-perform sites, and the laundered witness runs on the interp tier (degrades) —
a dynamic-tier witness, not native.

**Claim 1 strengthened — the native ms driver IS replay.** Pure twins run native with no
degrade (amb3 = 606, two-perform enumeration re-running the body per branch); P4's
degrade is caused by IO-in-a-replayed-body, not by multi-shot. Multi-shot-by-re-execution
ships on BOTH tiers; the missing thing is one-shot STORABLE capture. Replay arithmetic
pinned: for k yields the print after position p runs (k−p+1) times — O(k²) aggregate.
C2/C3 gating holds.

**The blocker has a name: `puxf.3`** (one-shot non-tail capture — "a handler could
checkpoint instead of re-walking," ad-economics-t5.md:65), shelved at T5 with THIS
campaign named as its re-opener ("generators … their campaigns re-open it"). The brief's
"ADR-0029 VM stack-slice" conflates the expensive end with the cheap one: puxf.3 is
DRIVER-scoped capture machinery, narrower than a bytecode-VM tier. **The walkthrough
carries a new fork: driver-scoped one-shot capture (puxf.3) vs the full VM tier.**

**C2 blocker retitled: wire format + the posix_spawn/waitpid/kill seam.** The P6 failure
matrix (all re-fired, 32-core machine): fan-out is real and linear (par-4 = 0.11s at
394%, par-8 at 787% — the shell seam does not serialize) but supervision is ABSENT:
- `bash &… & wait` returns 0 always — child failure/crash invisible; even FOREGROUND,
  Artex's `(status>>8)&255` maps SIGSEGV→0 (the signal lives in the low 7 bits):
  **crashes are indistinguishable from clean exit 0**.
- A hanging child **wedges the parent forever** — no pid, no kill, no timeout
  in-language; the only bound is an external `timeout` wrapper. A liveness hole, not a
  convenience gap.
- P6's own `len>0` predicate reports SUCCESS for a print-then-crash child (13 partial
  bytes → "21"); print flushes eagerly, so partial output survives crashes. **P6
  measured throughput, not supervision** — "multiproc works today" is true for
  fire-and-forget only.
- Exit codes are 8-bit (1121 → 97): main's-return-as-data-channel is lossy past 255.
- **`read_file` is fsize-gated (rt.ax:943) — reads 0 bytes from a fifo/pipe.** Pipe IPC
  must use the streaming `sys_read` loop (the LSP Content-Length reader, rt.ax:1014).
  File-based IPC is fine.

**The wire-format fork, sketched (for the walkthrough):** (1) ad-hoc text via the render
surface — probe-grade, REJECT as the design (no types/nesting, lossy floats); (2)
**length-prefixed binary over the streaming reader** — `[u32 len][tag][payload…]` via
sys_fwrite, the tagged layout is fixed, recursive encode/decode for lists/dicts + a
float-width decision; the honest v1; (3) the L8-extern C serializer route
(msgpack/cbor via dlopen) — over-built for v1, right for the distributed horizon (F10).
Recommendation: option 2.

**C5 corrected: three legs, not two.** fr_fresh computes store-locality (emit tier,
fresh-allocating kernels only — in-place scatter refuses); the empty row computes the
effect leg (check tier); but NOTHING supplies **input read-stability** — fr_pure_mem
allows plain loads unconditionally on a within-one-replay argument, and across parallel
fibers a shared input races iff grown mid-map (`mem_realloc` MOVES, rt.ax:492). The
certificate needs "inputs un-grown/un-mutated for the map's extent" as a designed third
leg, plus the surface composition point (which doesn't exist). "The compiler already
computes both halves" → "expose two existing analyses + design a third."

**F8's pid-nursery delta named.** The `$cap` carries `[handler-name, frame-id]`
(eval.ax:1489) and liveness fires only at directed-perform sites — a bare pid i64
participates in nothing. The frame-liveness MECHANISM is agnostic to what the frame
represents (the discipline maps), but "just a pid instead of a frame id, machinery
unchanged" is false: pids must be held by a real Nursery handler capability with pid ops
as directed performs, or a new value-kind + use-site checks. A small rung, not zero.

**Smaller anchor fixes:** allocation is malloc **+ calloc** (llvm.ax:4194/4257,
cell():3754 — both libc-threadsafe; wall #1's conclusion unchanged); no value cell is
ever freed (all mem_free sites are sort scratch/cstrings — confirmed); the N-fd
sys_poll widening is NOT the packed-i64 trick generalizing — it's a real pollfd-array
malloc + revents loop (still mechanical, different code shape); fr_fresh spans
2310–2360 (2288 is the comment block).

**Per-fork net:** C1 buildable today and STRONGER than written (the inversion). C2's 2×–8×
real; blocker = wire format + the waitpid seam (supervision is a correctness gap, not
polish). C3/C4's blocker is puxf.3 with the driver-vs-VM fork. C5 = expose-two +
design-a-third. C6 assess-only verdict and jzbq gating confirmed.

---

## DECIDED (owner walkthrough, 2026-08-29 — ADR-0143)

- **Entry: C1 + C2 PARALLEL LANES** (owner fork). The nursery and the supervised-multiproc
  seam touch different surfaces (eval/typeck vs rt/dlsym); two lanes, two gates.
- **Wire format: LENGTH-PREFIXED BINARY** (owner asked "fastest pure Artex?" — this is
  it: the C route is doctrine-disqualified (ADR-0068), text pays O(n²) churn + lossy
  floats + hand-scan decode; the tagged layout streams near-verbatim over
  sys_fwrite/the streaming reader). `[u32 len][tag][payload…]`; recursive encode/decode
  for lists/dicts; float width decided at the C2 slice.
- **The storable-resumption route: ASSESS BOTH** — driver-scoped puxf.3 capture vs the
  full ADR-0029 VM tier is the CENTRAL FORK of the C3 design session, probe-costed
  before signing.
- **Supervision: IN C2 v1** (recommended, signed). posix_spawn/waitpid/kill by dlsym
  (the call_sgemm template) + the wire format. C2 v1 is supervised or it isn't real —
  the shell seam's crash→0 / hang→wedge holes do not ship as the story.
