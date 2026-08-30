<!-- opus-4.8 · 2026-08-29 · context: the C3 DESIGN SESSION (bead artex-c7a2), ADR-0143 decision 3's
     mandated fork — storable one-shot resumption, driver-scoped puxf.3 capture vs the ADR-0029 VM
     tier, probe-costed before signing. Sibling of concurrency-options.md (whose CRITIQUE FOLD +
     DECIDED bind this session); this brief is downstream of that ladder's C3/C4 rung. Produced at
     HEAD d08469b; probes in /tmp/c3-probes/ (+ three throwaway test units driven through the selfhost
     unit's `run_on_vm`/`run_program`, since the VM modules only resolve inside compiler/selfhost).
     Small compiles only; NO capped suite runs, no rebuild-native.
     HEADLINE PROBE RESULTS:
     (P-F1) a resume-in-clause generator (yield k, `yield(v) => v + resume(0)`) runs NATIVE on the
       ms driver — 16 `ax_ms_*` sites, exit 10 — the multi-shot-by-replay tier (ADR-0081), NO degrade.
     (P-F2) DECISIVE FLOOR: capture `resume` into a closure and call it OUTSIDE the region
       (`yield(v) => { let k = fn(x) => resume(x)  k }`; `let k = with Grab {..}  k(5)`) — the NATIVE
       tier REFUSES (degrades: "effect shape not AOT-native yet — running on the dynamic tier"), the
       INTERP tier RETURNS 105 by re-execution. Storable resumption already "works" on interp — as REPLAY.
     (P-F3) that stored continuation is MULTI-SHOT-BY-REPLAY and effect-UNSOUND: `k(5)+k(7)` = 212
       (both fired) and the pre-perform `print` ran 3× — the ADR-0045 wall, verbatim.
     (P-F4) replay is O(k²), measured: interp N=10/100/300 = 0.007s / 0.31s / 2.85s (3×N ⇒ ~9× time);
       native ms driver N=1000/2000/4000 = 0.010s / 0.028s / 0.097s (2×N ⇒ ~3× time). Quadratic both tiers.
     (P-VM2) THE SURPRISE: vm.ax ALREADY has replay-free storable stack-slice continuations (D3b,
       vm.ax:164-269) and they WORK — a counter bumped BEFORE the perform runs ONCE on the VM (n=1),
       THREE times on the interp replay (n=3). The VM's `cont = [fseg, sseg, pseg, base0, frame0]`
       (vm.ax:215-218) is a first-class captured stack slice; `Resume` RESTORES it, never re-walks.
       Caveat: it is a slow Artex-interpreted dispatch loop, has ZERO suite coverage today, is not
       wired to `ax run`/`ax build`, and exposes no surface syntax to park a continuation in a value.
     VERDICT PREVIEW: the "puxf.3 vs VM" fork is less a build-vs-build than a WIRE-vs-GRAFT — the cheap
     replay-free mechanism EXISTS (in the VM); puxf.3 on the re-execution driver cannot become
     replay-free without reifying an explicit stack, i.e. without re-deriving the VM's mechanism. -->

# Storable one-shot resumption — the options brief (artex-c7a2)

*A pre-sign decision brief for the C3 design session. ADR-0143 decision 3 blocked C3 (yield/generators)
and C4 (async/channels) on **replay-free, O(1), storable one-shot resumption** and mandated the route be
**assessed, not assumed**: driver-scoped `puxf.3` capture vs the full ADR-0029 VM tier, probe-costed. This
brief costs both against what the machinery does TODAY, delivers the async-lite verdict, and recommends.*

**The one-sentence finding.** Multi-shot-by-re-execution ships on both tiers (ADR-0081; P-F1) and is
*replay* — `resume` re-runs the delimited body from the top (eval.ax:1477), so a stored continuation on
the interp tier already "works" but re-walks its prefix and **re-runs its outer effects** (P-F2/P-F3),
O(k²) (P-F4); the native tier refuses the storable shape and degrades honestly (P-F2). The one thing C3/C4
need — capture a suspended stack slice, park it in a value, resume it once without re-walking — **already
exists, working, in `vm.ax`** (the D3b explicit-stack continuations, vm.ax:164-269; P-VM2), just on a slow,
unwired, untested, syntax-less tier. So the fork's real shape is: **graft that mechanism onto the shipping
re-execution driver (puxf.3), or wire the tier that already has it (the VM).**

---

## 0. On the table, the fork, what's already decided

**Decided upstream, and this brief conforms (concurrency-options.md CRITIQUE FOLD + DECIDED, ADR-0143):**
- **Multi-shot is NOT the blocker.** Multi-shot-by-re-execution ships on `runtime.c` (retired), `vm.ax`,
  `eval.ax`, and the native `ax_ms_*` driver (ADR-0081; ADR-0045's positional trail). Confirmed native,
  no degrade, at P-F1. The blocker is one-shot **storable** capture.
- **The blocker has a name: `puxf.3`** — "one-shot non-tail capture — a handler could *checkpoint*
  instead of re-walking" (ad-economics-t5.md:65), shelved at T5 with generators/this campaign
  pre-registered as its re-opener ("no evidence pulling for it… until a real DAG customer lands").
- **The critic's correction stands** (concurrency-options.md fold): puxf.3 is *driver-scoped* capture
  machinery, narrower than a bytecode-VM tier; "no cheaper route than the VM" was wrong. This brief
  **confirms puxf.3 is the cheaper *surface*** but adds the sharp qualifier §2 below: it is not cheaper
  *mechanism* — the replay-free mechanism is irreducibly an explicit-stack capture, and the VM already
  has it built.
- **Region-close capability death (ADR-0139 V3)** — a `with c = H {…}` cap dies at close and every later
  directed perform dies named `cap_dead` (eval.ax:1499 close-mark, :1530-1533 the death). This is the
  **soundness partner** of storable capture: a parked continuation that outlives its region must die the
  same way (§2, the constraint).

**The customers (ADR-0143):** C3 yield/generators; C4 async (parking on fd readiness — `sys_poll` exists
single-fd, llvm.ax:782-798, and `poll` is live via dlsym, proc.ax:106); C4 channels (blocking `recv` = a
park). The **async-lite interim** (poll loop + explicit state machines) is §5.

---

## 1. THE FLOOR — what happens today when a handler stores a resumption

### 1a. There is no surface syntax for a first-class continuation

`resume` is a magic call legal only inside a clause (eval.ax:1154-1156). There is no `k = capture()` form,
no continuation type. So "store a resumption" is spelled the only way the language allows: **capture
`resume` inside a closure and let the closure escape** — the fill-gaps rule (ADR-0139 V2) makes a
clause-born closure capture the pending continuation binding `\${kont}` (eval.ax:1238). That is the canonical
generator shape, and it is what P-F2 probes.

### 1b. The canonical generator, both tiers (probe P-F1, P-F2)

`/tmp/c3-probes/gen_basic.ax` — resume *inside* the clause (the shape that works):

```
effect Gen { gr[*] yield(v: i64) -> i64 }
handler Sum for Gen { yield(v) => v + resume(0) }        // non-tail resume ⇒ the ms driver
fn produce(i: i64, k: i64) -> i64 { if i < k { let u = yield(i)  produce(i + 1, k) } else { 0 } }
fn main() -> i64 { with Sum { produce(1, 5) } }          // 1+2+3+4 = 10
```
```
$ scripts/ax run  /tmp/c3-probes/gen_basic.ax   ; echo exit=$?      →  exit=10   (NO degrade note)
$ scripts/ax emit /tmp/c3-probes/gen_basic.ax | grep -o 'ax_ms_[a-z]*' | sort -u
    ax_ms_frame  ax_ms_frontier  ax_ms_frop  ax_ms_perform  ax_ms_resume  ax_ms_start
```
**Native, on the ms driver.** This is the shipping tier: `resume` in the clause drives the trail (replay).

`/tmp/c3-probes/store_kont.ax` — store the continuation, resume it OUTSIDE the region (the blocker):

```
handler Grab for Gen { yield(v) => { let k = fn(x) => resume(x)  k } }   // return the continuation
fn main() -> i64 {
    let k = with Grab { let a = yield(1)  a + 100 }   // k = the stored continuation
    k(5)                                              // resume it LATER, outside the region → 105
}
```
```
$ scripts/ax run /tmp/c3-probes/store_kont.ax ; echo exit=$?
    note: effect shape not AOT-native yet — running on the dynamic tier (interpreter)
    exit=105
```
**The floor, named on both tiers:**
- **Native — a die-named-or-degrade refusal.** The emitted IR still names `call i64 @ax_eff*` (an
  uncovered shape — ADR-0081's covered shapes emit *zero* `ax_eff`); the `ir_uses_runtime_effects` gate
  (llvm.ax:4986) catches it and routes to the interpreter (llvm.ax:6065). Honest degrade, not a crash — but
  **no native storable resumption exists.**
- **Interp — it "works," as REPLAY.** 105 = re-executing `let a = yield(1)  a + 100` with `a = 5`. The
  captured `\${kont}` (eval.ax:1238) plus the frame's still-live shared trail let `k(5)` call `resume_ms`,
  which **re-executes the body from the top** (eval.ax:1477: `eval(get(frame, 0), get(frame, 1), ftable)`).

### 1c. The stored continuation is multi-shot-by-replay and effect-unsound (probe P-F3)

`/tmp/c3-probes/kont_twice.ax` — an outer `print` before the perform, `k` called twice:

```
fn body() -> i64 { let p = print("[side-effect fired]")  let a = yield(1)  a + 100 }
fn main() -> i64 { let k = with Grab { body() }  let r1 = k(5)  let r2 = k(7)  r1 + r2 }
```
```
$ scripts/ax run /tmp/c3-probes/kont_twice.ax ; echo exit=$?
    note: effect shape not AOT-native yet — running on the dynamic tier (interpreter)
    [side-effect fired]
    [side-effect fired]
    [side-effect fired]
    exit=212
```
- `212 = 105 + 107`: the "one-shot" store is actually **multi-shot** — every `k(v)` re-drives the frame.
- **`[side-effect fired]` × 3**: the outer `print` re-runs on *every* replay (the initial frontier run +
  once per `k`). This is ADR-0045's "what remains" limit verbatim: *re-execution re-runs side effects…
  a body performing an outer observable effect on the replayed prefix would repeat it.* **This is exactly
  what makes yield-with-IO / async / channels unsound on the replay driver.**

### 1d. The replay cost curve is O(k²), measured (probe P-F4)

k yields ⇒ the print after position p runs (k−p+1) times ⇒ Σ = O(k²) (the fold's arithmetic). Measured:

| N (yields) | interp tier (degraded, replay) | native ms driver (replay) |
|-----------:|-------------------------------:|--------------------------:|
|         10 | 0.007 s                        | —                         |
|        100 | 0.31 s                         | 0.010 s (N=1000)          |
|        300 | **2.85 s**                     | 0.028 s (N=2000)          |
|       1000 | —                              | 0.097 s (N=4000)          |

Interp 100→300 (3×N) ⇒ 9.2× time ≈ 3²; native 1000→4000 (4×N) ⇒ ~10× time. **Quadratic on both tiers.**
The native driver is ~200× faster in absolute constant, but the *shape* is the same wall: a generator
consumed k times pays k² and re-runs every effect on the prefix.

---

## 2. ROUTE A — driver-scoped `puxf.3` capture, costed

**What it is.** Add a checkpoint/one-shot-capture mechanism to the *shipping* execution tiers — the native
`ax_ms_*` driver (the thing `ax build` emits) and its interp mirror (`perform_capture`/`resume_ms`,
eval.ax:1452-1478) — so a handler can park a continuation in a value and resume it once **without
re-walking the prefix**, keeping the compile-away fast path for everything else.

**What CHECKPOINT must capture — the hard part.** The interp driver's "continuation" is *the host call
stack* — the tree-walker recursing through `eval`. A frame today is `[body, snapshot-env, baselines,
liveness]` (eval.ax:1313); `resume` = "re-run `body` in `snapshot`" (eval.ax:1477). There is **no reified
representation of where control was** — that is precisely ADR-0045's diagnosis (*"a direct tree-walk
interpreter has no handle on its own Rust/host call stack, so it cannot capture or re-invoke that
continuation"*). So a real checkpoint must reify one of:
1. **the env frames** at the perform site (the live `let`-bindings between the `with` and the `yield`) —
   recoverable, but the tree-walk discards them into the host stack;
2. **the pending host continuation** (the "rest of `eval`") — *not* reachable without a CPS or
   explicit-stack rewrite of the interpreter's core.

Option 2 is the honest one, and **it converges on the VM**: reifying the interpreter's continuation as a
storable value *is* an explicit-stack execution model. Option 1 (snapshot the env + memoize a per-perform
effect log so replay doesn't re-fire) is buildable but is **not** replay-free — it is replay-with-an-effect-
cache: still O(k) re-walk per resume, merely no longer re-running effects. That cures P-F3's unsoundness but
not P-F4's quadratic.

**The Dyn mutable-cells problem (the soundness landmine you asked about).** A stored env aliases *live*
mutable cells (`dict`/`list` grow via `mem_realloc` **in place**, rt.ax:492/537; a captured env holds the
same handle). If the continuation is resumed after those cells mutated, the "restored" state sees the *new*
values — a stored env is not a snapshot of the heap, only of the *bindings*. **One-shot is exactly what
makes this tractable:** resume-at-most-once means the parked continuation and the live world never
*interleave* writes to the same cell across a resume boundary — the park→resume is a baton pass, not a fork.
Multi-shot over shared mutable cells (what interp does today, P-F3) is where it goes wrong. So puxf.3 must
carry a **one-shot enforcement** obligation (below), and that obligation is also its soundness argument for
Dyn.

**Which eval.ax functions change (concrete sketch).**
- `perform_capture` (eval.ax:1452) stops returning `\${mcap}` immediately; instead it mints a **checkpoint
  value** `\${kont}` holding `[frame-id, slot, captured-env, live-cell-witness]` and hands it to the clause
  as a first-class `resume` object.
- `resume_ms` (eval.ax:1469) splits: the *current* re-execute path stays for multi-shot/PPL (replay is
  correct there), and a new *one-shot restore* path installs the checkpoint's env and continues **without**
  `ts_reset_parents` + full re-eval — needs the env-frame reification (option 1) to be real.
- a **new consume-once flag** on the checkpoint: a second resume dies named (die-named-or-work).
- **~80-150 lines in eval.ax** for the interp graft (option 1, effect-cached replay). The **native driver
  graft is larger** — the `ax_ms_*` runtime (`rt.ax`) plus the emit gate (`ms_drivable`, llvm.ax) would need
  the checkpoint as an emitted value, and *replay-free* native means an explicit frame representation the
  driver can restore — i.e. the same explicit-stack investment the VM already made. ad-economics-t5.md:65's
  cost estimate stands: **"the largest engine change on the table."**

**Soundness constraints (all must be named in the ADR):**
1. **One-shot enforcement — a second resume must die named.** The checkpoint carries a consumed flag;
   re-resume answers the loud line + `\${rtdeath}` exit poison (the ADR-0128/0134 death family, as
   eval.ax:1532). Without it you have today's silent multi-shot-replay (P-F3), which is unsound for parking.
2. **Region-close interaction (ADR-0139 V3).** A checkpoint captured inside `with c = H {…}` must respect
   the frame-liveness close-mark (eval.ax:1499): resuming a continuation whose region has *closed* is the
   same defect as a post-extent directed perform (eval.ax:1530-1533) and must die the same `cap_dead`.
   Storable resumption and V3 are the **same lifetime discipline** — a parked fiber is a live capability;
   the nursery (concurrency N1, ledger 14ac2c7) already rides this. **This is a feature: V3 gives puxf.3 its
   liveness witness for free.**
3. **The native tier story — honest.** puxf.3-interp is buildable (option-1 effect-cache). puxf.3-**native**
   replay-free is the explicit-stack investment. The defensible v1 is: **native degrades honestly** (the
   P-F2 note already ships — llvm.ax:6065) for the storable shape, interp carries it, and the native
   replay-free path is a named follow-up. That is the ADR-0102 gradient the thesis sells — but say plainly
   that "native parking" is NOT in puxf.3 v1.

---

## 3. ROUTE B — the ADR-0029 VM tier, costed (the probe surprise)

### 3a. What vm.ax runs TODAY

vm.ax (483 lines) is a self-hosted explicit value+frame-stack bytecode VM (ADR-0029's center-left tier),
driven by `run_on_vm(src)` (vm.ax:483). It runs the full scalar surface + closures + letrec + **effects
with true multi-shot delimited continuations** (D3b, vm.ax:164-269). Coverage today: `vmops_tests.ax`
(values/lists/floats) and `pattern_tests.ax` (nested match) — **but the D3b effect/continuation machinery
has ZERO suite coverage** (grep: `run_on_vm` appears only in those two units, neither touches effects).

I drove it directly (throwaway units through the selfhost unit):
```
run_on_vm( nondet 2×2 collect-all )   → 12    (matches examples/nondet.ax)
run_on_vm( yield generator N=5 )      → 10    (matches P-F1)
run_on_vm( yield N=50/100/200 )       → 1225 / 4950 / 19900   (all correct)
```
The D3b machinery **works** and was, until this probe, untested and unwitnessed.

### 3b. The VM already has replay-free storable stack-slice continuations (probe P-VM2)

The decisive probe. A counter cell bumped **before** the perform; a handler that resumes twice:
```
handler C for Amb { choose() => resume(10) + resume(20) }
fn main() -> i64 { let ctr = dict()  ...  with C { let pre = insert(ctr,"n",get(ctr,"n")+1)  let a = choose()  a }  get(ctr,"n") }
```
| tier | pre-perform prefix ran | mechanism |
|------|-----------------------:|-----------|
| **VM** (`run_on_vm`)   | **1×** (n=1) | stack-slice capture — restores, never re-walks |
| interp (`run_program`) | **3×** (n=3) | re-execution replay — re-runs the prefix (= P-F3) |

**The VM captures a continuation as a first-class value** — `cont = [frames_seg, stack_seg, prompts_seg,
base0, frame0]` (vm.ax:215-218), literal slices of the explicit stacks. `vm_perform` captures the segment
above the prompt and unwinds (vm.ax:209-229); `Resume` **restores** the segments rebased (vm.ax:432-443,
`restore_frames`/`reinstall_prompts` :236-257). It runs the pre-perform prefix **once**. This is *exactly*
ADR-0029's promise ("capture a slice of *that* stack as the continuation") and *exactly* what C3/C4 need —
built, working, replay-free. (Today's `Resume` *clones* the cont fresh for multi-shot, vm.ax:170; one-shot
storable is the *cheaper* case — capture once, resume once, don't clone.)

### 3c. What the VM route actually requires (the honest gap)

The mechanism is done; the **integration** is not:
1. **The VM is a slow interpreted dispatch loop.** `vm_loop` (vm.ax:275) is Artex tree-code interpreting
   bytecode — even compiled, it is far slower than the native `ax_ms_*` driver for the *pure* cases that
   compile away today (P-F1 emits straight-line native; the VM would interpret every op). Routing effectful
   programs onto the VM is a **speed regression for the replay-safe majority** to buy correctness for the
   parking minority. (I did not isolate a clean VM-vs-native constant — the whole selfhost unit build
   dominates the wall — but the architecture guarantees per-op interpretation overhead the native driver
   doesn't pay.)
2. **No surface syntax for a stored continuation.** `Resume` is a bytecode op emitted only for `resume(v)`
   inside a clause (emit.ax's `compile_bc`); the cont lives in the clause frame (vm.ax:434), never exposed as
   an Artex value a program can stash. Parking-in-a-value needs a `compile_bc` + emit change *and* a surface
   form — the same syntax gap Route A has.
3. **Not wired as a user tier.** `ax run`/`ax build` never select the VM; only `run_on_vm(src)` (tests) and
   the meta-circular `vm_run_program` (artex.ax:72) drive it. Making it the effectful-program tier is a
   `scripts/ax` + `llvm.ax` degrade-target change (route the P-F2 `ir_uses_runtime_effects` case to the VM
   instead of the tree-walk interpreter).
4. **Zero test coverage on D3b** — a correctness liability for a mechanism about to become load-bearing.

**Honest sizing.** ADR-0029's "stack-slicing storable continuations… from scratch" is **wrong for this
repo** — the slicing is built (vm.ax:164-269). The VM route's cost is **wire + expose + cover + accept the
speed profile**, not build-the-mechanism. That is *smaller* than ADR-0029 implies and, for the *mechanism*,
**smaller than Route A's native replay-free graft** (which would have to re-derive this). The catch is the
VM's speed profile and the ~1500-line untested-effect-path liability.

---

## 4. The two routes, side by side

| | **Route A — puxf.3 (driver graft)** | **Route B — the VM tier (wire the existing mechanism)** |
|---|---|---|
| **Replay-free mechanism** | must be BUILT; on the tree-walk driver it is irreducibly an explicit-stack rewrite → converges on the VM | **already built + proven** (P-VM2, vm.ax:164-269) |
| **Interp v1 (buildable now)** | option-1 effect-cached replay: cures P-F3 unsoundness, NOT P-F4 quadratic; ~80-150 LoC eval.ax | route the degrade target to the VM: replay-free + O(k) today, ~untested |
| **Native replay-free** | the "largest engine change on the table" (ad-economics-t5.md:65) — explicit frames in `ax_ms_*`/rt.ax | the VM *is* the non-native tier; native stays compile-away for the covered shapes, VM is the honest-dynamic parking tier |
| **Speed for the replay-SAFE majority** | **unchanged** — compile-away fast path kept, capture only where needed | **regresses** — effectful programs interpret on `vm_loop` |
| **Surface syntax for a stored kont** | needed (new form) | needed (new form) — same gap |
| **One-shot enforcement** | new consumed-flag (die-named) | new consumed-flag (don't-clone + die-named) |
| **V3 region-close soundness** | reuse eval.ax:1499/1530 | reuse the same discipline (prompts carry ids, vm.ax:403) |
| **Test coverage debt** | small (new paths) | **large** — vm.ax D3b is uncovered today |
| **Doctrine fit (ADR-0068 no-Rust)** | pure Artex ✓ | pure Artex ✓ (vm.ax is Artex) |

**The fork is not build-vs-build. It is: graft-onto-the-fast-tier-and-eat-the-native-explicit-stack-cost
(A), or wire-the-slow-tier-that-already-works-and-eat-the-speed-profile (B).**

---

## 5. ASYNC-LITE — the baseline, and does it move the fork's urgency? (Q4)

**What async-lite is (ADR-0143):** run-to-completion tasks + explicit hand-written state machines + a poll
loop. A task is a *value* holding its own state; the loop `poll`s fds and re-dispatches ready tasks. **No
storable resumption** — the task IS the reified state, so there is nothing to park (definitional).

**How far it gets — probed capability, not a wall:**
- `poll` is **live via dlsym today** — `call3(dlsym(libc, "poll"), …)` already ships in `proc_wait_timeout`
  (proc.ax:106). Any libc fn enters the same way (proc_fork proc.ax:77) — so **sockets** (`socket`/`bind`/
  `listen`/`accept`) and **N-fd poll** (a `pollfd` array via `mem_alloc`) are a dlsym away, no new intrinsic.
- The single-fd `sys_poll` intrinsic (llvm.ax:782-798, brief P7: ready→1, timeout→0) covers the small-N loop
  without even dlsym.
- The **streaming `sys_read` loop** (rt.ax:1014, the LSP Content-Length reader) is the correct pipe/socket
  reader (`read_file` is fsize-gated — reads 0 from a pipe; ADR-0143 P2 pinned this).
- The doctrine's own P7/F7 (concurrency-options.md:262-279): a poll-loop scheduler over run-to-completion
  fibers — "select-loop-1995, honestly named" — **serves the LSP-shaped/echo-server case** (one loop, short
  handlers that read-process-write in one shot per ready event).

**What async-lite CANNOT do:** a task that must **suspend mid-computation** awaiting a *second* readiness
event while yielding to peers — unless you hand-CPS it into an explicit state machine (spell the suspension
point as a stored state value). For an echo server / multi-client fan-in, every handler *is* short and
run-to-completion, so **async-lite covers it** — the hand-CPS tax only bites a task with genuine internal
back-and-forth (a protocol with interleaved reads mid-parse).

**Verdict — this changes the fork's urgency, and the brief says so honestly.** For the *named near-term
customers* — an echo/LSP-shaped server, a multi-client poll loop, a supervised process pipeline (C2, already
shipped, ledger b94343a) — **async-lite + dlsym sockets + the streaming reader is sufficient, and needs
neither puxf.3 nor the VM.** Storable resumption buys **ergonomics** (write the straight-line coroutine
instead of the hand-rolled state machine) and the *general* interleaving-with-effects case (a fiber that
does I/O between yields — P-F3's unsound-on-replay shape). Those are real, but they are a **v2 ergonomics
rung, not a v1 capability gate.** The honest recommendation is therefore to **de-urgentize the fork**:
ship async-lite as the v1 concurrency-with-IO story, and treat storable resumption as the deliberate,
customer-pulled next rung — exactly the T5 shelf posture ("no evidence pulling for it until a real
customer lands"). The customer that pulls it should be a *named coroutine ergonomics pain*, not "async in
general" (which async-lite already answers).

---

## 6. Tier parity + what C4 channels need beyond C3 (Q5)

**Native tier behavior for a stored resumption — an honest degrade, today.** The storable shape emits an
uncovered `ax_eff` reference; `ir_uses_runtime_effects` (llvm.ax:4986) catches it and prints
`note: effect shape not AOT-native yet — running on the dynamic tier (interpreter)` (llvm.ax:6065; P-F2).
This is the ADR-0102 gradient working as designed — a **named degrade, never a silent-wrong or a crash**.
Whichever route wins, the defensible parity story is: **covered shapes compile away (native), the storable-
parking shape runs on the dynamic tier (interp-replay today, or the VM tomorrow), and the boundary is
loud.** "Native parking" is a follow-up under either route — do not promise it in v1 (concurrency-options.md
F5's finding, re-confirmed).

**What C4 channels need beyond C3 capture:**
- **Nothing new at the mechanism** — a blocking `recv` on an empty channel = **park the caller** = the same
  storable one-shot resumption C3's `yield` needs (concurrency-options.md F3). A channel is a capability +
  the scheduler handler; a rendezvous is two parks and a handoff. C4 rides C3's substrate unchanged.
- **Cross-process channels** need the **wire format** — already decided (ADR-0143 decision 2: length-
  prefixed binary, shipped in lib/std/wire.ax, ledger b94343a) — plus the pipe IPC over the streaming reader
  (rt.ax:1014). That is orthogonal to the resumption fork and already landed.
- The one C4-only surface gap: **N-fd `poll`** for a channel select — a real `pollfd`-array change (the fold
  corrected the "packed-i64 generalizes" claim), but dlsym-`poll` (proc.ax:106) already provides the entry.

---

## Recommendation

**Ship async-lite as v1; defer the fork's DECISION to a named customer; when it is forced, take Route B
(wire the VM's existing mechanism) for the interp/dynamic tier and keep the honest native degrade.**

Rationale, in order of weight:
1. **The near-term customers don't need it (§5).** Echo/LSP servers, multi-client loops, supervised
   pipelines — all run-to-completion — are served by async-lite + dlsym sockets + the streaming reader, none
   of which is blocked. The fork buys coroutine *ergonomics* and the fiber-with-interleaved-IO *general
   case*, which are a v2 rung. **De-urgentize — this is the T5 shelf posture, correct again.**
2. **When forced, the replay-free mechanism should not be built twice.** It exists, working, replay-free,
   in vm.ax (P-VM2). Route A's *native* replay-free path would have to re-derive an explicit-stack
   representation — the very thing the VM is. Wiring the VM (expose the cont as a value + surface syntax +
   route the P-F2 degrade target to `run_on_vm` + **cover the D3b path**) is less *new mechanism* than
   grafting replay-free capture onto the tree-walk driver.
3. **But Route A's compile-away preservation is real and must be kept.** The replay-*safe* majority (PPL,
   search, tail/one-shot generators, P-F1) must stay on the fast native `ax_ms_*` driver — do **not** route
   them to the VM. So the shipped shape is a **hybrid**: native compile-away for covered shapes (unchanged),
   the VM as the dynamic-tier *parking* target for the storable shape (replacing the tree-walk interpreter's
   unsound replay, P-F3), gated by the same `ir_uses_runtime_effects` boundary that exists today.
4. **Both routes owe the same three things regardless** — a surface form for a stored continuation, a
   one-shot consumed-flag that dies named, and the V3 region-close soundness tie-in (eval.ax:1499/1530).
   Design those once, in the ADR, tier-independently.

**First slice when the customer lands:** cover vm.ax's D3b path (retire its zero-coverage liability — the
P-VM2 probe is the seed test), then a `\${kont}`-as-value surface form driven through `run_on_vm` for the
degrade target, one-shot-enforced. Native replay-free stays a named follow-up behind the honest degrade.

---

## §-for-the-critic — what to fire at

**[source] claims (load-bearing; probe or read to confirm):**
1. **"The replay-free mechanism already exists in the VM" (P-VM2, the whole recommendation leans here).**
   Confirm vm.ax:432-443 `Resume` *restores* segments and does not re-drive the prefix, and that the n=1
   vs n=3 result isn't an artifact of `insert` aliasing (re-run with a `push`-to-list counter, or a
   longer prefix, to pin the re-run count). If the VM secretly re-walks under some shape, Route B's
   headline collapses.
2. **"puxf.3 on the tree-walk driver cannot be replay-free without an explicit stack" (§2, the fork-
   collapsing claim).** Is there a middle design — a *segmented* continuation captured by snapshotting the
   env-frame chain between `with` and `yield` without full CPS — that IS replay-free on the interp tier?
   eval.ax's frame is `[body, snapshot, baselines, liveness]` (1313); could a *cursor into a memoized
   evaluation* be the checkpoint? If yes, Route A's interp v1 is stronger (replay-free, not just
   effect-cached) and cheaper than the VM.
3. **"The native ms driver degrades honestly on the storable shape" (P-F2).** Confirm the degrade is
   `ir_uses_runtime_effects` (llvm.ax:4986) catching an `ax_eff` reference, and that NO storable shape
   silently emits a covered `ax_ms_*` that would run wrong natively (probe: does *any* closure-captured-
   `resume` shape stay native? P-F1 stayed native because resume is in-clause; find the exact boundary).
4. **"Async-lite covers the near-term customers" (§5, the de-urgentize verdict).** The strongest claim
   and the least directly probed — I did NOT build a running echo server. Fire at it: build a 2-client poll
   loop over dlsym `socket`/`accept`/`poll` + the streaming reader and confirm it echoes without any park.
   If a real handler needs mid-request suspension more often than assumed, the fork re-urgentizes.
5. **"The VM is a speed regression for the replay-safe majority" (§3c/§4).** I did NOT isolate a VM-vs-
   native constant (build time dominated). Pin it: time `run_on_vm(gen N)` against the native `gen N`
   binary at matched N, and confirm the VM's per-op overhead is the tax the recommendation assumes — if the
   VM is within ~2× of the native driver, "keep the majority on native" weakens and the VM could be the
   *whole* effect tier.
6. **"One-shot makes the Dyn mutable-cell aliasing sound" (§2).** The argument is that resume-at-most-once
   means no interleaved writes across the park boundary. Fire at it: a stored continuation whose captured
   env holds a `dict` that the *outer* code grows (`mem_realloc` moves, rt.ax:492) before the single resume
   — does the restored continuation see stale or live cells, and is that the *intended* baton-pass semantics
   or a latent bug? This is the soundness crux the ADR must rule on explicitly.
7. **"C4 needs nothing beyond C3 at the mechanism" (§6).** Confirm a blocking `recv` genuinely reduces to a
   park (no second capability the channel needs), and that the wire format (wire.ax, shipped) + N-fd poll
   (dlsym) are the ONLY C4-specific surface — i.e. that channels add no third resumption obligation.

**Probes to re-fire or extend:** P-VM2 with a push-counter and a deeper prefix (critic 1); a segmented-
env-snapshot spike on the interp driver (critic 2); the exact native storable/non-storable boundary (critic
3); a real dlsym-socket echo server (critic 4); a matched-N VM-vs-native timing (critic 5); the mutable-cell-
across-park probe (critic 6).

---

## CRITIQUE FOLD (2026-08-29, the adversarial critic — probes re-fired + hardened in /tmp/c3-critic/; THE FOLD BINDS)

**The brief survives — every load-bearing claim held, several strengthened; all anchors
clean.** The re-fires: the P-VM2 headline hardened with a two-increment prefix (VM runs
it ONCE, n=2; interp 3×, n=6 — genuinely counting prefix executions, and Resume's read
confirms no re-walk); nested handlers work (t4=23 both tiers); depth-500 capture scales
linearly; O(k²) confirmed on BOTH tiers (interp 3×N → 9.0×; native ms 2×N → 4.5×); the
convergence claim confirmed against the driver's actual recursion (resume_ms re-evals
the WHOLE region body — a "cursor" dodge would itself be an explicit stack); async-lite
PROVEN TODAY (a built multi-client echo server over dlsym sockets + REAL-fd readiness
poll, out-of-accept-order dispatch — note the shipped proc.ax:106 poll was a SLEEP; the
readiness primitive was un-exercised before this probe).

**One correction + two under-sells (Route B's sizing amendments — these bind):**
1. **Replay-free is a CONTROL property, not a data snapshot.** The captured slice
   ALIASES live mutable cells (t2: VM 3002 == interp 3002 — a twice-resumed cont sees
   accumulated mutation). The VM has NO consumed-flag: a second resume silently
   re-runs. So one-shot enforcement is the ONLY thing standing between a stored cont
   and interp-class mutable-state unsoundness — soundness, not ergonomics. Route B's
   ADR must rule on the aliasing explicitly.
2. **The VM has ZERO region-close machinery** — no cap_dead/frame_closed/consumed
   anywhere in vm.ax (the prompt does carry an id, :403, but nothing kills a
   closed-region resume). The V3 death must be BUILT for the VM tier, not "reused."
3. **The dispatch number, pinned** (the brief couldn't): the same pure 2M-iteration
   loop — native ~0.00s, VM 15.76s, interp 17.76s. The VM is ~1000–1500× slower than
   native and only ~1.13× faster than the tree-walk. This demolishes any
   VM-as-the-whole-effect-tier scenario and VINDICATES parking-only: the replay-safe
   majority stays native/compile-away; routing PARKING to the VM is a correctness win
   at ~no speed cost vs the interp it replaces.

**The recommendation stands as amended**: async-lite v1 (it runs today); the fork
stays shelved until a named coroutine-ergonomics customer; when forced, Route B —
wire vm.ax's real mechanism — with the consumed-flag + the built V3 death + the
aliasing ruling as first-class line items, and surface syntax + ax run/build wiring +
suite coverage as the rest of the honest bill.

---

## DECIDED (owner walkthrough, 2026-08-30 — ADR-0146)

**Signed as recommended, with the fold's amendments binding.** (1) Async-lite is the
v1 concurrency surface AND BUILDS NOW (the next concurrency slice): a lib/std
networking + event-loop surface hardened from the critic's proven probe. (2) The
storable-resumption fork stays SHELVED until a named coroutine-ergonomics customer
forces it — the T5 posture, re-confirmed on measurement. (3) Route B is PRE-SIGNED
for that day: wire vm.ax's replay-free mechanism as the dynamic-tier PARKING target
only (the ~1000-1500× dispatch cliff keeps the replay-safe majority native), with
the consumed-flag, the BUILT V3 region-close death, and the mutable-cell aliasing
ruling as first-class line items. Route A (tree-walk capture) is dead — it converges
on the VM's mechanism.
