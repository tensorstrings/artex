---
name: artex-machines
description: Model a stateful or concurrent protocol as a state machine in Artex and check it exhaustively with the std::mc library — safety invariants, deadlock, "eventually" questions — and read HOLDS / VIOLATED / BOUND correctly. Use when a task asks to model-check a protocol, find an interleaving bug, or check an invariant over all reachable states.
---

# Model checking with `std::mc`

`std::mc` is a library (no special syntax): you describe a machine as ordinary Artex values and
functions, and `mc_check` explores every reachable state breadth-first. Written against commit
`e65c34a` (2026-12-19); the example below was run there on both tiers.

## What a machine is

1. **Initial states**: a list, e.g. `[start]`.
2. **`next(s) -> Dyn`**: the list of states one step can lead to. Nondeterminism (which process
   moves, which message arrives) is several entries. An empty list means no step is possible.
   `next` must be total: it is also called on states that break an invariant.
3. **Invariants**: a list of `[name, pred]` pairs, `pred(s) -> Bool`.

States are ordinary values compared structurally: structs (best), tuples, lists, integers,
strings. Two equal states are one state however they were built. Do not put closures, floats that
may be NaN, or dicts in a state.

## The API

```artex
use std::mc::{McOpts, mc_opts, mc_check, mc_eventually, mc_report}
```

| Call | Returns |
|---|---|
| `mc_opts()` | default caps: 100000 states, depth 1000, 60 s, no deadlock check |
| `McOpts(max_states: n, max_depth: d, max_ms: t, deadlock: b)` | your caps; `max_ms: 0` = no time cap (use 0 on the interpreter) |
| `mc_check(inits, next, invariants, opts)` | a list of `McResult`, one per invariant (plus `deadlock` when asked) |
| `mc_eventually(inits, next, name, p, opts)` | one `McResult`: does every run reach a state where `p` holds? |
| `mc_report(results)` | prints each result and its trace; returns the number of violations |

`McResult` fields: `property`, `verdict` (`"HOLDS"`, `"VIOLATED"`, `"BOUND"`), `states`, `depth`,
`trace` (list of states), `loop_at` (for a lasso), `reason` (the cap, for BOUND).

## Reading the verdicts

| Verdict | Means | Does not mean |
|---|---|---|
| `HOLDS p (N states, depth D, exhausted)` | every state reachable from your initial states through your `next` was generated and satisfied `p` | that your real code is correct: it is a fact about the machine you wrote and the instance you chose (2 processes, capacity 2, 4 items) |
| `VIOLATED p at depth D` + trace | a reachable state breaks `p`; the trace is a shortest path to it | that the real system has the bug, unless `next` models it faithfully |
| `VIOLATED p: lasso …, loops back to step k` | (for `mc_eventually`) some run avoids `p` forever | that a fair scheduler would let it happen: there is no fairness |
| `BOUND p: <cap> hit … not exhausted, not a proof` | a cap stopped the search | anything: never report BOUND as HOLDS |

`mc_report`'s return value is the number of violations; returning it from `main` makes the exit
status non-zero when something is violated.

## A worked example: a bounded buffer

```artex
use std::mc::{McOpts, mc_check, mc_eventually, mc_report}

struct Buf {
    count: i64,
    produced: i64,
}

fn cap() -> i64 {
    2
}

// one step of either process; `careful` selects the correct producer
fn steps(s: Buf, careful: Bool) -> Dyn {
    let out = list()
    // producer: add an item (the careful one only if there is room); stops after 4 items
    if s.produced < 4 && (s.count < cap() || !careful) {
        push(out, Buf(count: s.count + 1, produced: s.produced + 1))
    }
    // consumer: take an item if there is one
    if s.count > 0 {
        push(out, Buf(count: s.count - 1, produced: s.produced))
    }
    out
}

fn next_ok(s: Buf) -> Dyn {
    steps(s, true)
}

fn next_bad(s: Buf) -> Dyn {
    steps(s, false)
}

fn in_bounds(s: Buf) -> Bool {
    0 <= s.count && s.count <= cap()
}

fn drained(s: Buf) -> Bool {
    s.produced == 4 && s.count == 0
}

fn main() -> i64 {
    let opts = McOpts(max_states: 10000, max_depth: 100, max_ms: 0, deadlock: false)
    let start = Buf(count: 0, produced: 0)
    let good = mc_check([start], next_ok, [["in_bounds", in_bounds]], opts)
    let live = mc_eventually([start], next_ok, "drained", drained, opts)
    let bad = mc_check([start], next_bad, [["in_bounds", in_bounds]], opts)
    let v = mc_report(push(good, live))
    mc_report(bad) + v
}
```

`scripts/ax run` and `axc interp-run` both print (exit status 1, one violation):

```
HOLDS in_bounds (12 states, depth 8, exhausted)
HOLDS drained (12 states, depth 8, exhausted)
VIOLATED in_bounds at depth 3 (15 states explored)
  0: Buf(0, 0)
  1: Buf(1, 1)
  2: Buf(2, 2)
  3: Buf(3, 3)
```

Read the trace as an interleaving: the careless producer adds three items before the consumer
moves. The careful machine holds its invariant over all 12 reachable states, and every run ends
drained (no fairness was needed: every step makes progress).

## How to model

- One struct per global state: program counters per process, shared variables, message queues
  as lists. Keep domains small and finite; bound counters (`produced < 4`) so the search can
  finish.
- `next` = the union of every enabled action of every process: an `if` per action, each pushing
  one successor onto a fresh `list()`.
- Write the broken variant too (drop a guard, split an atomic step in two) and check that the
  checker finds it: a property that cannot fail checks nothing.
- Ask for `deadlock: true` when a state with no successor is a bug (it is not for a machine that
  is meant to stop).
- A machine with an unbounded counter never exhausts: you get BOUND. Bound it, or abstract it.

A second worked example (a level crossing, with deadlock and "eventually" checks and a broken
signal) is `docs/skills/examples/04-level-crossing`.

## Limits

- Safety (invariants), deadlock, and fairness-free "eventually". No temporal formulas, no
  fairness, no `spec` syntax yet.
- Speed: about 200,000 states a second natively for small struct states; the interpreter is about
  200 times slower. A native build never frees memory: for big searches build with `AX_GC=1`.
- A Bool field prints as `0`/`1` in traces (states are held as `Dyn`).
- `choose`-style successor functions (a multi-shot effect that enumerates choices) work but run on
  the interpreter only.
- Quint is used as an outside judge of the checker in the repository's test gate
  (`scripts/ax-model-oracle.sh`); it does not check your machine.

## Report template

> `scripts/ax run m.ax`: `HOLDS in_bounds (12 states, depth 8, exhausted)` for the careful
> producer; `VIOLATED in_bounds at depth 3` for the careless one (trace quoted). This covers the
> modelled instance (capacity 2, 4 items, one producer, one consumer), not other sizes and not the
> implementation.
