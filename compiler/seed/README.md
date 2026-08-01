# Bootstrap seeds — `axc.ll.gz` + `rt.ll.gz`

Two gzipped **LLVM IR** seeds let `axc` be built **without the Rust host** — the role `rustc`'s
prebuilt beta compiler plays:

- **`axc.ll.gz`** — the Artex compiler's own IR (from `ax emit-self` over `selfhost/*.ax`).
- **`rt.ll.gz`** — the Artex **value model** as a C-ABI library (from `ax emit-lib selfhost/rt.ax`,
  artex-9j2.5). Since the value model now lives in Artex (`rt.ax`), not C, a built binary links
  `rt.ll` + the floor-only `selfhost/runtime_min.c` (which is `runtime.c` with the C value model
  compiled out). `runtime.c` itself is kept as the differential-test oracle.

`scripts/rebuild-native.sh` uses only **clang + these seeds + the current `selfhost/*.ax` source**
to rebuild `axc`:

```
clang seed.ll + rt.ll + runtime_min.c -> axc_seed
  ->(emit compiler + re-emit rt.ax)->  gen1 -> gen2 -> axc     [no Rust, no cargo]
```

The seeds may be **stale** — they only have to *run* `axc_seed`, which then re-emits both the
compiler and `rt.ll` from the current source. The chain re-anchors on a byte-for-byte fixpoint
(`gen2 == gen3`, ADR-0033 / `docs/bootstrap-restaging.md`), so the current source's codegen — not
the seed's — defines the final `axc`.

## Refreshing the seeds — Rust-free (ADR-0064 b2)

Refresh occasionally (e.g. after a codegen change, or if a seed can no longer parse new
syntax). The blessed procedure uses **the chain itself** — gen2 is the current-source
compiler's own IR, verified byte-identical to the host's `emit-self` when the flag-day
landed, so the Rust host is out of the seed-maintenance loop:

```sh
scripts/rebuild-native.sh
gzip -c compiler/target/native/gen2.ll > compiler/seed/axc.ll.gz
gzip -c compiler/target/native/rt.ll   > compiler/seed/rt.ll.gz
```

(`ax emit-self` still exists on the host as the independent cross-check while the host
remains the CI oracle — Rung 1 of ADR-0064.)
