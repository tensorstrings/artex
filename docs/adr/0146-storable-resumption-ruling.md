<!-- fable-5 · 2026-08-30 · context: the C3 design session mandated by ADR-0143
     decision 3 (bead artex-c7a2) — the driver-scoped-puxf.3-vs-VM fork, probe-costed.
     Produced by docs/design/storable-resumption-options.md and one adversarial critic
     (/tmp/c3-critic; the fold binds): the brief SURVIVED hardened. The findings that
     rule: vm.ax D3b ALREADY holds replay-free storable stack-slice continuations
     (P-VM2 hardened — a two-increment prefix runs 1× on the VM vs 3× under interp
     replay; Resume restores segments, never re-walks); replay-free is a CONTROL
     property (slices ALIAS live mutable cells; no consumed-flag; no region-close
     machinery in vm.ax at all); the VM dispatch cliff pinned (~1000-1500× vs native,
     ~1.13× vs the interp — parking-only is the only sane role); the tree-walk route
     provably converges on an explicit stack (= the VM's mechanism); O(k²) replay
     confirmed on both tiers; async-lite PROVEN LIVE (a multi-client echo server over
     dlsym sockets + real fd-readiness poll, built and run — the readiness primitive
     was un-exercised in the codebase before the probe). All three forks owner-signed
     2026-08-30. -->
---
status: accepted
date: 2026-08-30
bead: artex-c7a2 (the session — closes with this ADR); artex-30d9 (the epic); the
  async-lite slice bead filed on acceptance; supersedes nothing — fulfills ADR-0143
  decision 3
---

# ADR-0146 — The storable-resumption ruling: async-lite now, the VM parking route pre-signed

> **Changed by [ADR-0255](0255-waiting-is-an-effect.md) (2026-12-29):** code that waits gets a stack of its own, not the bytecode VM.

## Context

C3/C4 (yield, async, channels) were blocked on one-shot STORABLE resumption — both
tiers' effect drivers are O(k²) re-execution engines (measured). The mandated fork
was driver-scoped capture (puxf.3) vs the ADR-0029 VM tier. The session dissolved the
fork on evidence: the VM already owns the replay-free mechanism, the tree-walk route
converges on it, and the near-term customers (servers, LSP-class loops, multi-client
IO) are served TODAY by run-to-completion tasks + explicit state machines + real
readiness polling — proven by a live probe, not asserted.

## Decision (the three signed forks)

1. **Async-lite is the v1 concurrency surface, and it BUILDS NOW** (the next
   concurrency slice): a lib/std networking + event-loop surface — sockets by dlsym
   (the proc.ax seam), an N-fd readiness-poll wrapper (a real pollfd array, NOT the
   packed-i64 single-fd trick and NOT the shipped sleep-poll), the accept/dispatch
   loop pattern, riding the shipped wire format (wire.ax) and supervision (proc.ax) —
   hardened from the critic's proven echo-server probe into a real surface with a
   suite unit and a doctrine example.
2. **The storable-resumption fork stays SHELVED until a named coroutine-ergonomics
   customer forces it** — the T5 shelf posture, re-confirmed twice now by
   measurement. Yield/generator ergonomics and fiber-interleaved-IO are v2 rungs
   with a pre-signed route, not open questions.
3. **Route B is PRE-SIGNED for that day: wire vm.ax's mechanism, PARKING-ONLY.**
   The ~1000-1500× dispatch cliff confines the VM to parked continuations (the
   replay-safe majority stays native/compile-away; the interp replay stays the
   effect-shape fallback). The honest bill, first-class line items (the fold binds):
   a ONE-SHOT CONSUMED-FLAG that dies named on second resume (this is SOUNDNESS —
   captured slices alias live mutable cells, so one-shot enforcement is the only
   thing standing between a stored cont and mutable-state unsoundness); a BUILT V3
   region-close death for the VM tier (vm.ax has none — the prompt id exists, the
   death does not); an explicit aliasing ruling in the implementing ADR; plus
   surface syntax, ax run/build wiring, and suite coverage for the D3b machinery
   (zero today). Route A (tree-walk capture) is DEAD — replay-free on the
   tree-walker is equivalent to reifying an explicit stack, which the VM already is.

## Consequences

- C4 channels need nothing new at the mechanism level: a blocking recv IS a park
  (Route B when forced); cross-process channels ride wire.ax + the N-fd poll TODAY.
- The O(k²) replay engines stay honest: no silent unsoundness was found in staying
  put (the interp's outer-effect re-runs remain the ADR-0045 named wall).
- vm.ax's D3b machinery is promoted from "undocumented surprise" to "the pre-signed
  parking substrate" — it must not be refactored away without revisiting this ADR.
- NOT done here: the fork itself; epoll/io_uring (the N-fd poll wrapper is the v1
  IO multiplexer); preemption/select/work-stealing (still filed-not-built).

## Execution ledger

- Async-lite v1 (the lib/std surface): f9c7f18 — lib/std/net.ax: TCP sockets by
  dlsym/call3 (tagged fds at the Artex level, raw confined to the syscall edge),
  the REAL N×8 pollfd-array readiness poll (POLLIN + HUP/ERR/NVAL decoded), the
  explicit run-to-completion dispatch loop, named-error discipline (setup deaths
  exit 74-78; connect returns {ok,error,rc}). net_tests.ax: 3 pins incl. the
  deterministic out-of-order dispatch proof (readiness, not accept order — no timer
  race) + connect-refused-named. echo_server.ax the doctrine example (2 supervised
  clients, pinned exit 0, the 29th swept example). No compiler changes, no re-bless;
  integrated with E4a under one suite gate (green, zero FAILs).
