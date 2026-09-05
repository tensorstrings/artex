# bench/ — the Artex benchmark suite (epic artex-foye)

One `.ax` program per benchmark, a harness (`run.sh`), and a checked-in machine-readable
ledger (`results/ledger.tsv`). Rung 1 (artex-foye.1) is the tracer bullet: the harness +
binary-trees end-to-end across the memory-mode configs.

## Running

```bash
bench/run.sh --date YYYY-MM-DD [--only <config>] [--runs N] [benchmark ...]
# e.g. the full binary-trees matrix:
bench/run.sh --date 2026-09-05 binary_trees
```

Configs: `native-gc0` (default AOT build, collector off — allocations never reclaimed),
`native-gc1` (`AX_GC=1` at BUILD time — required for the AOT link to pull the collector in,
ADR-0119/artex-jzbq.11.1 — and at run time), `region-gc1` (the `_region.ax` source variant —
same workload, short-lived allocation inside `with Region { .. }` brackets, promoted out via
`region_result`; built/run like native-gc1 since arenas are live only GC-armed), `interp`
(`axc interp-run`, GC-armed — the tree-walk tier).

## The laws

- **Medians of 5** runs per benchmark x config, compile once. Exception: `interp` defaults
  to **1 run** — the tree-walk is ~600x native on binary-trees, so a 5-run median at a
  native-sized N is hours; the ledger's `runs` column records the truth.
- **Quiet machine.** The harness refuses to start if `pgrep -af 'axc|clang|ax-test'` finds
  anything running. One benchmark process at a time; nothing else heavy on the box.
- **Resource caps on every run**: `ulimit -v 27262976` (26GB address space) and
  `ulimit -c 0` (no cores). Sizing law: parameters are chosen in-source so `native-gc0`
  lands 5-30s wall — and stays under the cap even though gc0 never frees.
- **Single-threaded** — all numbers are single-threaded until artex-30d9 (no parallel
  runtime yet). Published comparisons must say so.
- **Skip-with-reason** for blocked canon (the difftier quarantine discipline): a benchmark
  that cannot be written yet (pidigits/bignum, regex-redux, mandelbrot bit-packing,
  Richards/DeltaBlue — see the epic) gets a named skip, never a silent hole.
- **Checksum discipline** (the harness's own difftier gate): every config's stdout is
  captured (`results/<bench>.<config>.out`, untracked) and compared byte-for-byte; a
  divergence is a RED finding — reported, named, and the ledger line still lands.
- **Coverage-sweep law** (the epic's second deliverable): every refusal, missing battery,
  or awkwardness hit while writing a benchmark is recorded on its bead — writing the canon
  IS the capability-gap sweep.

## The ledger

`results/ledger.tsv`, one line per benchmark x config:

```
benchmark  config  median_wall_s  max_rss_kb  runs  head  date
```

`head` is the git short hash the numbers were taken at; `date` is passed in via `--date`
(never sampled inside the harness); `max_rss_kb` is the max across the runs' MaxRSS
(`/usr/bin/time -v`). Append-only — history stays.

## Benchmarks

- **binary_trees.ax** — CLBG-rules-shaped binary-trees at depth 17 (in-source `max_depth`):
  stretch tree depth 18, long-lived tree depth 17, then for depths 4..17 step 2,
  `2^(17-depth+4)` short-lived trees each allocated and checksum-walked. Depth 17 because
  gc0 holds every node to exit: ~11GB RSS (depth 18 was 25.6GB — over the cap).
- **binary_trees_region.ax** — the SAME workload with every short-lived tree born inside a
  per-iteration `with Region { .. }` bracket, checksum promoted via `region_result`
  (ADR-0153, the jzbq.11.2 pattern). The memory-triangle flagship: scope-is-the-lifetime
  arenas vs tracked GC vs never-free.
