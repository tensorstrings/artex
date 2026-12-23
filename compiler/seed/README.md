# Bootstrap seeds — `axc.ll.gz` + `rt.ll.gz`

Two gzipped **LLVM IR** seeds let `axc` be built with **clang alone** — the role `rustc`'s
prebuilt beta compiler plays. (There is no Rust host anymore — it was deleted once the
self-hosted chain closed, ADR-0068/0099; these seeds are the only bootstrap anchor.)

- **`axc.ll.gz`** — the Artex compiler's own IR (from `axc emit` over `selfhost/*.ax`).
- **`rt.ll.gz`** — the Artex **runtime** as a C-ABI library (from `axc emit-lib selfhost/rt.ax`,
  artex-9j2.5): the value model + the weak non-GC floor (ADR-0124). The whole runtime lives in
  Artex now — a built binary links only emitted IR (`rt.ll`, plus `gc.ll` from `selfhost/gc.ax`
  for a GC link; the collector needs no seed — the chain re-emits it at stage C2b).

`scripts/rebuild-native.sh` uses only **clang + these seeds + the current `selfhost/*.ax` source**
to rebuild `axc`:

```
clang seed.ll + rt.ll -> axc_seed
  ->(emit compiler + re-emit rt.ax + gc.ax)->  gen1 -> gen2 -> axc     [no Rust, no cargo, no C]
```

The seeds may be **stale** — they only have to *run* `axc_seed`, which then re-emits both the
compiler and `rt.ll` from the current source. The chain re-anchors on a byte-for-byte fixpoint
(`gen2 == gen3`, ADR-0033 / `docs/bootstrap-restaging.md`), so the current source's codegen — not
the seed's — defines the final `axc`.

## Refreshing the seeds — Rust-free (ADR-0064 b2)

Refresh after any change to `selfhost/*.ax` or codegen (the re-bless rule in CLAUDE.md).
The blessed procedure uses **the chain itself** — gen2 is the current-source compiler's own
IR (it was verified byte-identical to the old Rust host's `emit-self` when the flag-day
landed; the host has since been deleted):

```sh
scripts/rebuild-native.sh --refresh-seed
scripts/rebuild-native.sh
```

The refresh writes the Linux x86-64 variant on both hosts. The seed only reads
sources and writes IR to standard output. Darwin builds re-emit the runtime and
collector with the native ABI before linking the final compiler. The second build
checks that the refreshed pair converges again (`gen2 == gen3`, byte-for-byte).
Linux CI also compares both decompressed seeds with the newly emitted
`gen2.ll` and `rt.ll`. This catches stale seeds and accidental Darwin ABI
changes even when the compiler still converges.
