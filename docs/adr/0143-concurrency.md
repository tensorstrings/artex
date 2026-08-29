<!-- fable-5 · 2026-08-29 · context: priority 4 of the owner's five-weakness horizon,
     owner-widened to the FULL spectrum (async/multithread/multiproc/SIMD/actors —
     epic artex-30d9). Produced by the options brief docs/design/concurrency-options.md
     (F1–F10, the C1–C7 ladder; supersedes proposed ADR-0060's stale multi-shot blocker
     language) and one adversarial probe critic (2026-08-29, probes re-fired in
     /tmp/conc-critic; the fold binds): the brief's eval.ax:1310 cite INVERTED — V3's
     close-mark is visible THROUGH every capture (capture defeats only the abandoned
     key-removal design), so the nursery is STRONGER than briefed; the native ms driver
     proven to be replay itself (amb3 native, no degrade) so the blocker is one-shot
     STORABLE capture — which has a name, puxf.3, shelved at T5 with this campaign
     pre-registered as its re-opener; the shell seam proven supervision-blind
     (crash→exit 0, hang→parent wedges, & wait→always 0, exit codes 8-bit,
     read_file fsize-gated so pipes read 0 bytes); fr_fresh+empty-row missing the
     input-read-stability third leg. All four forks owner-signed 2026-08-29.
     Design ACCEPTED. -->
---
status: accepted
date: 2026-08-29
bead: artex-30d9 (epic); the lane beads filed on acceptance; puxf.3 (the C3 fork's
  subject); artex-jzbq (gates C6)
---

# ADR-0143 — The concurrency story: nursery fibers, supervised multiprocessing, and the puxf.3 fork

## Context

The language has one fibers example and no concurrency doctrine. The probes established:
Eager fiber scheduling compiles away today; ADR-0139 V3's region-close capability death
is exactly a nursery discipline (and capture cannot defeat it); multiproc fan-out via the
shell seam is real and linear (2×–8× measured) but supervision-blind; both tiers'
effect drivers are RE-EXECUTION engines, so effectful parking (yield/async/channels)
is blocked on one-shot storable resumption — the shelved `puxf.3`, not multi-shot and
not necessarily the ADR-0029 VM. Parallelizability-as-a-checked-property (the
Artex-unique claim) needs fr_fresh + the empty row + a third read-stability leg.

## Decision (the four signed forks)

1. **C1 + C2 PARALLEL LANES** (owner). They touch disjoint surfaces (eval/typeck vs
   rt/dlsym); two lanes, two gates; the later rungs inherit both.
   - **C1 — the nursery (structured fibers, run-to-completion).** `Nursery` as a
     handler; fiber handles are capabilities riding the V3 frame-liveness machinery
     (the shared-cell close-mark — escape-proof by construction); join-all at region
     close; Eager compiles away on the native tier. Named caveats carried as pins:
     the death fires at directed-perform sites; the laundered witness is interp-tier
     today (a native-tier death probe is a slice pin, not assumed).
   - **C2 — supervised multiprocessing (the v1 parallelism rung).** The seam is
     **posix_spawn/waitpid/kill by dlsym** (the call_sgemm/L8 template) — the shell
     seam's crash→0 / hang→wedge / 8-bit-exit holes do not ship as the story
     (owner-signed: **supervision is in v1**). IPC over pipes/fifos uses the
     STREAMING reader (rt.ax:1014 precedent; `read_file` is fsize-gated and reads 0
     from a pipe).
2. **The wire format: LENGTH-PREFIXED BINARY** — `[u32 len][tag][payload…]` over
   `sys_fwrite`/the streaming reader; recursive encode/decode for lists/dicts; float
   width decided at the slice. Owner's criterion was "fastest pure Artex": the C
   serializer route is doctrine-disqualified (ADR-0068), ad-hoc text pays O(n²) churn +
   lossy floats + hand-scan decode; the tagged value model's fixed layout streams
   near-verbatim. The L8-extern serializer stays the distributed-horizon tool (F10).
3. **C3/C4 (yield, async, channels) are BLOCKED on one-shot storable resumption, and
   the route is ASSESSED, not assumed**: the C3 design session carries
   **driver-scoped puxf.3 capture vs the full ADR-0029 VM tier** as its central fork,
   probe-costed before signing. T5's shelf decision pre-registered this campaign as
   puxf.3's re-opener; the brief's "no cheaper route than the VM" is corrected —
   puxf.3 IS the cheaper route, still unbuilt. Async-lite (poll-loop over
   run-to-completion tasks + explicit state machines) is the interim spelling.
4. **C5 — par_map's certificate — is "expose two, design a third"**: fr_fresh
   (store-locality, emit tier, fresh-allocating kernels only) + the empty effect row
   (check tier) + a NEW input-read-stability leg ("inputs un-grown/un-mutated for the
   map's extent" — `mem_realloc` moves), composed at a surface `par_safe` point that
   does not exist yet. Rides C2's process substrate. C6 (shared-memory threads) stays
   assess-only, gated on artex-jzbq's heap decisions. C7 (actors) is a library over
   C2/C3/C4. Preemption, select/race, work-stealing, epoll/io_uring-before-C3,
   closures-on-the-wire: filed, not built.

## The ladder (each slice gated; stop-per-slice; Opus gate-holders; lanes rebase before their gates)

- **N1 (C1 lane)**: the Nursery handler + fiber-handle caps on frame liveness +
  join-at-close; pins: the P1 compile-away IR shape holds; the laundered-handle death
  fires (interp tier); a native directed-perform death probe (or a named honest
  degrade).
- **P1 (C2 lane)**: the dlsym seam (posix_spawn/waitpid/kill) + the supervision
  contract; pins: a crashing child is REPORTED crashed (not exit 0); a hanging child
  is killable by timeout in-language; the 4×/8× fan-out reproduces on the new seam.
- **P2 (C2 lane)**: the wire format + pipe IPC via the streaming reader; pins:
  round-trip of nested list/dict/str/int/float values; a >255 payload survives (the
  8-bit exit channel retired); a P6-shaped pipeline runs supervised end-to-end.
- **C3 design session** (after the lanes land): the puxf.3-vs-VM fork, probe-costed.
- **Acceptance**: a supervised par_map-shaped fan-out over processes with correct
  results and a reported child failure; the nursery example in-tree replacing the
  lone fibers demo.

## Consequences

- ADR-0060 is SUPERSEDED by this ADR where they conflict (its multi-shot blocker
  framing was stale; multi-shot-by-re-execution ships on both tiers today).
- The V3 capability machinery gains its second customer (fiber handles) — the
  discipline maps; the pid-plumbing delta is real and named (a bare pid participates
  in nothing; pids live inside Nursery-handler caps with pid ops as directed performs).
- puxf.3 comes off the shelf exactly as T5 said it would — by a customer, with a fork.
- NOT done here: C6 threads (jzbq gates it); distributed; selective receive; the
  epoll/io_uring surface (N-fd sys_poll widening is a real pollfd-array change, noted
  for the C4 slice).

## Execution ledger

- N1 (C1 nursery): 14ac2c7 — the Nursery shipped as a capability handler over the V3
  machinery with ZERO compiler changes (with n = Crib { n.spawn(f); n.wait(h) };
  directed performs on the nursery cap). All three pins: compile-away IR held (zero
  ms-driver call sites, native 42); the laundered-handle escape dies named at the
  directed perform (interp tier, exit 1, the region-CLOSED message — now a permanent
  suite regression pin); the native tier degrades HONESTLY (pinned as degrade, not
  death). One machinery-resolved delta recorded: ONE cap per region, not per-fiber
  handles — under run-to-completion the handle IS the result; the escape-death story
  rides the nursery cap. Found + filed artex-xsl7 (P2): the embedded-interp BUILD
  prints the death but exits 0 while ax run exits 1 — a silent-wrong exit-code gap.
  nursery.ax replaces fibers.ax as the doctrine example.
- P1 (C2 seam): b94343a — supervised multiprocessing in PURE Artex over the dlsym
  seam (call3; no new native floor, no compiler change). Decision recorded: FORK, not
  posix_spawn (pointer out-params defeat the call3 template; fork is 0-args→pid and
  composes with the per-process-heap model; exec deferred, no pin needs it). Pins: a
  SIGSEGV child reports SIGNALED 11 distinguishable from clean exit (the shell seam's
  crash→0 hole retired); a hung ~100s child SIGKILL'd by an in-language 500ms
  proc_wait_timeout, parent survives at 0.89s; the fan-out reproduces on the seam
  (~3.95×/~7.9× at 4/8 workers). lib/std/proc.ax.
- P2 (C2 wire): b94343a — length-prefixed binary wire format (lib/std/wire.ax):
  [u32 len][tag][payload…], tags int/float/str/list/dict, dict keys sorted, floats as
  RAW f64 BITS (lossless — the scalar model's floats are boxed f64; decision
  recorded); decode via the STREAMING read loop (read_file is fsize-gated — pinned).
  Pins: nested round-trip byte-exact incl. float-over-pipe; 400-byte payload + 24-bit
  int survive (the 8-bit exit channel retired); the P6-shaped pipeline runs SUPERVISED
  end-to-end (crashed worker reported, good results delivered). Permanent unit:
  compiler/selfhost/tests/proc_tests.ax (4 pins, fast, auto-wired by the suite glob).
- C3 design session: —
- Acceptance: —
