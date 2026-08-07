# The AWith scaling rule — the probe writeup behind the proposed amendment

**SIGNED 2026-08-07** — the §4 rule adopted as written, after a 1-by-1 probe
walkthrough with the table re-measured live at HEAD `cfff49c` (1/2/3/7/41/2/1 —
unchanged from the values below). ADR-0127's L3b clause carries the amendment;
implementation = artex-52o6 + riders.

*Decision brief for `artex-52o6` (the final Arc-1 slice). ADR-0127's L3b clause as
ratified says: scale a with-body's usage by **m = the ⊕-join of the installed ops'
`@mc:` ceilings**. The adversarial critique probe-proved that rule unshippable in
both directions. This brief walks every probe so the amendment can be judged on the
evidence. Probes live at `/tmp/crit52o6/*.ax`; all values measured at HEAD `3c3de4b`
on the live toolchain. Two of the three decisions are already made ([1,1] gradual
pass-through for unknown handlers; reject-now-refine-later for perform-nothing
bodies); this brief carries decision 1: the m-rule itself.*

---

## 0. What is being protected, one more time

```
fn f(secret: lin Key) -> i64 {
    with Fork {                     // Fork's op can replay the region
        use_key(secret) + ask()
    }
}
```

`secret` is used once in *source*. If `Fork`'s clause resumes twice, the block —
including `use_key(secret)` — *executes* twice. The linearity contract is broken and
today's checker cannot see it. The fix: multiply the body's counted usage `u` by a
bound `m` on how many times the body can run. Everything turns on choosing `m`.

## 1. The category error in the ratified rule

A ceiling like `gr[2]` bounds **how many times one clause activation may call
`resume`**. But the quantity that scales usage is **how many times the body
executes** — and executions relate to resumes as:

> executions = 1 (the original entry) + resumes — **and it compounds**: each
> resume re-runs the body *from the top*, re-encountering every perform site
> before the suspension point, each of which spawns its own clause activation
> with its own resume budget.

The replay machinery makes "from the top" literal: only perform *decisions* are
memoized in the trail; every side effect and every use in the prefix re-runs. This
is confirmed by direct measurement (§2) and matches ADR-0081's own wording ("replay
re-runs side effects").

## 2. The probe table — prefix execution counts, measured

Each probe puts a `print` in the with-body *before* the perform and counts how many
times it fires:

| Probe | Shape | Prefix ran | Ceilings-join m claims |
|---|---|---|---|
| pC | bare op, **tail-resumptive** clause | **1** | hi ≤ 1 ✓ but see §4 |
| pB | bare op `[0,1]`, **non-tail** clause, single resume | **2** | hi ≤ 1 ✗ |
| pA | `gr[2]`, one site, double resume | **3** | hi ≤ 2 ✗ |
| pD | `gr[2]`, **two** perform sites | **7** | hi ≤ 2 ✗ |
| pF | nested `gr[2]` × `gr[2]` | **41** | hi ≤ 2 ✗ |
| pE | body performs **nothing** | 1 | (decision 3 covers this) |
| pG | `gr[*]`, tail clause | 2 (driver) | ω ✓ |

**Walking pD's 7** (one `gr[2]` op, two sites, each clause resumes twice): entry
runs the prefix (1); site A's clause resumes twice, each re-running the region up
through site A and *past it* to site B (2 more prefix runs, each of which reaches
site B); each arrival at site B spawns a clause that resumes twice… the execution
tree totals 1 + 2·(1 + 2) = **7**. **pF's 41** is the same arithmetic one nesting
level deeper. No finite join of per-clause ceilings bounds this — the compounding
is multiplicative in sites and exponential in nesting. Under trail-replay, the
honest hi is essentially binary: **1** (the driver never engages) or **ω**.

**Walking pB's 2 — the vanilla case the ratified rule misses**: a *bare* op
(ceiling `[0,1]`, the language's default) with a non-tail clause (`let v =
resume(1)  v*2`). One resume, but the resume re-runs the prefix: two executions.
The join says m = `[0,1]`, so an `aff` variable in that body scales to `[0,1]` —
**accepted** — while reality realizes it twice. The most ordinary shape in the
language stays broken under the ratified rule; the fix as ratified would close
ADR-0070's law in prose only, a second time.

## 3. The over-rejection side — the same rule kills the default gradient

pC: a bare op whose clause is tail-resumptive (`ask() => resume(7)` — the
overwhelmingly common shape) takes the compile-away fast path. The driver is never
engaged; the prefix runs **exactly once** (measured; the probe even compiled
AOT-native). But the ceilings-join sees ceiling `[0,1]` and scales every `lin`
variable's lo to 0 — "may be dropped on a path" — **rejecting `lin x` inside any
`with` over any ordinary handler**, including `with H { use(x) }`. Since bare =
`gr[0..1]` is the default, the ratified rule rejects linearity across the entire
default gradient. Not a corner: the whole road.

## 4. The amended rule

Derive m **per installed clause** of the handler — from *checked, landed data*
(`mr_of`'s `[realized-lo, realized-hi, tail-bit]`, guaranteed ≤ ceiling by the
AX0027 check; `@m:`; the shared tail classifier), skipping `$`-synthetic ops:

| Clause facts | m contribution | Why it is exact |
|---|---|---|
| not driver-reachable (no `@m:`, tail-bit = 1) | `[1,1]` | the fast path: perform = call, resume = return; the driver never exists for this op — the body runs once, regardless of what else it performs |
| driver-reachable, realized hi = 0 (pure drop) | `[0,1]` | one possibly-abandoned execution — exactly the ATry shape the algebra already handles |
| driver-reachable, realized hi ≥ 1 | `[realized-lo ≥ 1 ? 1 : 0, ω]` | executions compound (§2) — any finite hi is a lie; ω is the honest bound |

m = the ⊕-hull over the handler's clauses. Unknown handler → `[1,1]` pass-through
(decision 2, made). Perform-nothing bodies still scale (decision 3, made —
escape hatch: consume before the region, `let y = use(x)  with H { y … }`; the
diagnostic teaches it).

**What this buys, simultaneously**: pB/pA/pD/pF all correctly reject (ω where
replay is real — the under-count dies); pC correctly accepts (`lin` stays legal on
the default path — the over-rejection dies); and the escape-hatch complaint mostly
dissolves, because tail-handled bare/strict ops need no hatch at all. For a
genuinely replaying `gr[*]` op, rejection is not a composability smell — it is
ADR-0070's law doing its job: the region prefix is a copy context.

## 5. What flips, what rides, what stays open

- **Census: zero existing verdicts flip.** No selfhost, lib/std, example, demo, or
  test source combines a graded variable with a with-body; `grade_demo` (the freeze
  string) contains no `with` at all. The burden is new pins only (each probe shape,
  both directions).
- **Riders**: `AWithCap` gets the identical fix (directed performs drive the same
  replay — measured; without it, `with c = H` trivially bypasses the rule), and
  `rz_walk`'s two mirror arms (a `resume` inside a nested replayable region
  replays per re-drive).
- **Rides the slice**: artex-do34 — the critique's other discovery: `usage()` is
  blind through `$loop$` helpers (a `lin` used in a `while` checks clean and
  realizes 3× at runtime, no effects involved — probe q2). Same file, same algebra,
  same ω-scale arm `rz_walk` already got.
- **Stays open, separately**: artex-oaku (mult-0 aborts across fn boundaries not
  modeled in lo) and artex-ds4e (the hole-aware body-row accept-widening
  refinement).

*Decision needed: adopt the §4 rule (amending ADR-0127's L3b clause), or an
alternative reading of the probes.*

**DECIDED 2026-08-07: the §4 rule adopted as written (owner signature after the
probe walkthrough). See ADR-0127's amended L3b clause for the normative text.**
