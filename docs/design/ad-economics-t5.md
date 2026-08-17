# AD economics — the T5 decision brief (epic `artex-v9ch`, puxf.3's narrowed question)

*ADR-0132 T5's deliverable: MEASURED evidence for one owner decision — does
Pearlmutter–Siskind duplication on DAG shapes justify `artex-puxf.3` (one-shot non-tail
capture) or a tape mechanism, or does the fold spec already cover the DAG case? Sibling of
`autodiff-options.md` (whose §7 F-3 measured the replay cost curve this brief extends).
Every number below was measured at HEAD `980eb3f` on the landed T2 implementations
(`Backprop` closure-carrier / `FoldRev` cons-list fold); the workloads and deterministic
odometer pins live in `compiler/examples/autodiff_econ.ax` and
`tests/ad3dyn_tests.ax::test_t5_*`. Odometer counts are the primary metric (deterministic,
tier-invariant, pinned); wall clocks are secondary, report-only, single-machine.*

## The two workloads

**(a) Deep chain** — f(x) = xⁿ at 1 as n−1 sequential muls (the T2 shape scaled): no
sharing, the tree/chain case. **(b) Fan-out tower** — s′ = s·s + s, each layer reusing the
previous THREE times, depth d: the DAG case where a shared subterm's backward work
compounds. Both implementations agree on every gradient (pinned); the economics differ.

## The measured tables

**Chain (g = n, both implementations correct at every n):**

| n   | backprop leaf-pulls | fold clause-folds | fold cons-len |
|-----|--------------------:|------------------:|--------------:|
| 16  | 16                  | 15                | 31            |
| 64  | 64                  | 63                | 127           |
| 256 | 256                 | 255               | 511           |

Both LINEAR in ops. But the carriers ride different engines: all-tail backprop **compiles
away** (native, zero replay — chain n = 4096 runs in **0.002 s** as an AOT binary), while
the fold pays the trail-replay quadratic in body re-entries *on top of* its linear folds,
and its loop-shaped bodies are not drivable, so it runs on the dynamic tier: chain
n = 256 costs **24.5 s** (the §7 F-3 quadratic, worsened by the cons-list's O(len) scans
inside the replay — cubic-class in practice on this carrier).

**Tower (g = Π(2sᵢ+1): 15 / 16575 / 390865608495375 — both implementations correct):**

| d | backprop leaf-pulls | fold clause-folds | fold cons-len |
|---|--------------------:|------------------:|--------------:|
| 2 | 9                   | 4                 | 9             |
| 4 | 81                  | 8                 | 17            |
| 6 | 729                 | 12                | 25            |

Backprop = **3^d exactly** (the P–S duplication, confirmed to the digit); fold = **2d**
(the cons-list sums adjoints before each fold — sharing costs nothing). The wall-clock
crossover, measured on a value-safe 2-uses-per-layer tower (g = 2^d): at d = 20 native
backprop does 1M pulls in 0.35 s; at **d = 24 native backprop needs 5.5 s (16.7 M pulls)
while the fold — on the interpreter — answers in 0.85 s with 48 folds.** The interpreted
fold beats native backprop on deep fan-out; native backprop beats the fold by four orders
of magnitude on chains.

## Growth analysis, one paragraph

The duplication is real, exactly exponential in fan-out depth, and bites even at native
speed by depth ~24 — but it is *shape-selective*: chains/trees (the T1-T4 pin corpus,
scalar math, expression-graph workloads) never trigger it, and the fold already covers the
DAG case with linear folds TODAY, at interpreter speed for loop-shaped bodies and native
driver speed for straight-line drivable bodies (the T0/sd0l result; §7 F-3 measured the
driver's ~60× cheaper constant). Neither implementation is dominant; they are complements
with a clean shape rule: **fan-out ⇒ fold, chain ⇒ backprop.**

## The options

1. **`puxf.3` one-shot non-tail capture** — a new continuation-capture mechanism so a
   backprop-class handler could checkpoint instead of re-walking. Costs: the largest
   engine change on the table (new capture machinery in the driver, new grade story),
   speculative until a workload demands it. Evidence FOR: none yet — no landed workload
   needs the capture semantics specifically; the duplication it would cure is already
   cured by the fold.
2. **A tape-memoized backprop variant** — same all-tail handler discipline, BDual carriers
   memoized per node (a caller-owned cell mapping node → pulled adjoint; the quantum cell
   pattern, no engine change). Costs: one new handler + helpers in std/ad (a T-slice, not
   an engine slice); turns 3^d into O(nodes) while keeping the native compile-away.
   Evidence FOR: the d = 24 native 5.5 s cell — IF a real DAG workload lands on the
   backprop path.
3. **Fold-covers-it, no new machinery** — the shape rule as documentation: DAG workloads
   ride the fold (linear folds, pinned equal to backprop), chains ride backprop (native).
   Costs: zero code; the fold's replay quadratic and dynamic-tier lowering for loop bodies
   stay the price on big-n DAGs (24.5 s-class at n = 256-with-loops today).

## Recommendation

**Option 3 now, option 2 as the named follow-up when a real DAG customer lands, puxf.3
stays shelved.** The measured tables show no current workload that option 3 fails: the
duplication is exponential but only on fan-out, where the fold is linear and pinned-equal;
the fold's own weakness (quadratic replay, dynamic tier on loops) only hurts at
chain-shaped scale, where backprop is native and four orders faster. A tape-memoized
backprop (option 2) is the cheap insurance — handler-level, no engine change — and its
trigger condition is observable (a workload that is BOTH deep-fan-out AND
backprop-bound). `puxf.3`'s capture machinery has no evidence pulling for it in any
measured cell; T6's tensor lane (artex-tizg/vrdb) is likelier to change the economics than
scalar capture is.

---

## DECIDED (2026-08-17, owner walkthrough)

**Option 3 ships now**: the shape rule (fan-out ⇒ fold, chain ⇒ backprop) documented as
the discipline; the tables above are the record. **Option 2 (the tape-memoized backprop
variant) is the named follow-up** — filed as a bead with its trigger stated: the first
DAG-bound customer, or T6's tensor-granularity verdict, whichever arrives first (T2-scale,
library-tier, replay-safe by construction: all-tail = no driver = no replay). **puxf.3
stays shelved** with the finding recorded: no measured cell pulls for capture; its
remaining customers are the simultaneously-deep+shared+loop-shaped workload (none exists)
and non-AD non-tail handlers (quantum S6, generators — their campaigns re-open it if
they need it).
