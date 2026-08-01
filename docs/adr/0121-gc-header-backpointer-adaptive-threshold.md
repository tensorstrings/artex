<!-- fable-5 · 2026-07-31 · context: bead artex-zyqi (the follow-up queue). Diagnosis inherited
     from artex-panx: per-allocation tracking (~7-25x) was the collector's bottleneck — no
     threshold tuning rescued it (tracking-ONLY was already minutes on the heavy unit). -->
---
status: accepted
---

# GC rung: header back-pointers, snapshot mark lookup, adaptive threshold

ADR-0067/0119's collector paid a **hash probe per allocation event**: the interposed malloc
did a registry append + open-addressing put, and every free/realloc a probe-find (+ delete
with tombstones + occasional rebuild). At ~1e9 interpreter-tier allocations this cost
~7-25x and made `AX_GC=0` the suite's batch hatch.

## Decision

1. **Header back-pointer (gc.c + rt.ax).** Each tracked cell is over-allocated by 16 bytes
   (index word + padding — the returned pointer keeps malloc's 16-byte alignment contract;
   the interposition serves the whole process, libc included). `p[-1]` holds the cell's raw
   registry index. free/realloc reach their entry in **O(1)**, validated exactly — idx in
   range AND `entry.p == p`, which garbage cannot fake since entries are unique by p — so
   the old hash-find's bypass tolerance (calloc/aligned/pre-state pointers forward
   verbatim) is kept. The untrack swap re-points the moved cell's header (`ax_hdr_set`);
   the sweep frees at `p - 16` (`ax_hdr_free`). The whole `ax_ht_*` open-addressing
   machinery in rt.ax is deleted; state fields 24/32/40 are retired in place.
2. **Mark lookup = the sorted snapshot.** The mark walk's ptr→entry queries binary-search
   the address-sorted snapshot the conservative stack scan already builds per collect
   (`ax_gc_snapb`/`ax_gc_snapfind`, gc.c). Valid exactly during mark: the walk allocates
   nothing, so the registry cannot move under it. rt.ax's explicit-roots collect builds the
   snapshot itself.
3. **Adaptive threshold.** `$AX_GC_THRESHOLD` becomes the **base/floor** (default 4MB;
   0 = auto off). After each collect the effective threshold is `max(base, 2 * live)` —
   the classic geometric factor; worst-case RSS ~3x live. The fixed-4MB tuning's rationale
   ("a smaller registry makes find/sweep cheaper", ADR-0119) died with the per-allocation
   find; collection **frequency** is all that matters now.

## Measured (loop_tests.ax — the whole compiler interpreted, the artex-panx pathological unit)

| configuration | wall | RSS |
|---|---|---|
| AX_GC=0 (hatch floor) | 3.0s | — |
| tracking only (threshold 0) | 4.9s (**~1.6x**, was minutes) | — |
| old: fixed 4MB + hash tracking | >20min | — |
| new tracking, fixed 4MB | 99s | — |
| new tracking, adaptive 2x | **38s** | 350MB |

Dynamic-tier loopdyn under default-on: 6.2s / 21MB. Validation: the self-host gate's
gen3-under-AX_GC=1 stage (a full self-emit under the collector), the AX_GC_SMOKE
forced-collection link, and the full suite — all green; fixpoint byte-for-byte.

## Consequences

- The suite's `AX_GC=0` unit-sweep hatch STAYS — now a ~12x batch-throughput choice on the
  worst unit (38s vs 3s), no longer a machine-size hazard; collector coverage continues to
  ride loopdyn + smoke + the gate stage. Revisit only if collect-time cost (registry
  heapsort + deep-stack scans + sweep frees against a large interpreted live set) is cut.
- The bead's companion fix (split loop_tests off the interpreter) was already achieved by
  the earlier loopflat split + ADR-0120's φ-scalarization: the former ~96GB unit is 3s
  GC-off. No further split.
- Non-GC links resolve the new floor symbols via runtime.c's `#ifndef AX_GC_REGISTRY`
  stubs; the seed stage links exactly as before.
