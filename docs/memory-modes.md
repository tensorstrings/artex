# Memory modes: the runtime knobs

The user-facing surface of the memory doctrine (ADR-0153; provenance rules in ADR-0119).
This note documents the environment knobs and their measured trade-offs; it will fold into
the reference manual when that lands (msvc W5).

## The two tiers

- **`AX_GC=0` (default)** — the no-free tracked heap. Fastest wall, peak grows with the
  program's total churn. The gate tier: CI and the self-host fixpoint run here.
- **`AX_GC=1`** — the collector (adaptive threshold, conservative mark over machine stack +
  region arenas, ADR-0124/0153 row 16). Opt-in low-memory mode: peak sits at the live-set
  floor. Set at **build time** for AOT binaries (`gc_link_arg` links the collector into the
  emitted executable).

## `AX_GC_THRESHOLD` — the collection dial

Sets the **base** of the adaptive threshold: a collection triggers when allocation since the
last collect exceeds `max(base, 2 × live-set)` (artex-zyqi). Default base 4MB. Raising the
base trades peak for wall — measured on the ad_tests self-compile (the compiler-sized canary),
at the jzbq.11 program start (2026-09-04, HEAD d560be0):

| base | wall | peak |
|---|---|---|
| 4MB (default) | 144.7s | 0.52GB |
| 100MB | 123.1s | 0.66GB |
| 250MB | 95.9s | 1.40GB |
| 500MB | 81.5s | 2.57GB |
| 2GB | 61.1s | 9.46GB |
| 30GB (never collects) | 28.0s | 20.56GB |

The peak tax is steep (~4.5× base): tracked churn pays accrual memory *and* mark walks at
every dial point. Prefer the default base; the jzbq.11 program (per-iteration compile-phase
arenas, churn kills, the radix snapshot — ledger on bead artex-jzbq.11) cut the default-base
wall to **55.5s at 0.57GB** on the same canary, so the dial is rarely worth its peak cost.

## `AX_GC_STATS=1` — the collector's instrument

One line per collection to stderr (default-silent, byte-verified):

```
GCSTATS n=<count> reg_pre=<len> reg_post=<len> ns=<wall> rs=<reset> sn=<snapshot> mk=<mark> rg=<region-roots> sw=<sweep>
```

`reg_pre`/`reg_post` are registry lengths before/after the sweep; the five phase fields are
per-collect nanoseconds. Pairs with `AX_PHASE_MEM=1` (per-phase maxrss ladder) for
attribution. Both are measurement channels, not stable interfaces.

## `AX_GC_STRESS=N` — find a lost value

Collects every `N` allocated bytes (`1` = at every allocation), poisons what it frees and never
recycles it, so a reference the collector or a region lost fails at its first use (ADR-0192). At a
region's exit it also names, on stderr, each outer container that still refers into the region. Needs
`AX_GC=1`. Use `1` for small programs and about `1048576` for the compiler. Nothing is ever
returned to the allocator, so memory is that of `AX_GC=0`: a long interpreted unit reached 50 GB. Set
`ulimit -v` first.
