# Spike artex-7uh — boundary economics, proven with real codegen

**Result: PROVEN.** A typed `Array[f32,1024]` elementwise op compiles through the real
MLIR production pipeline to native AVX2 SIMD, and the *same* buffer is passable to/from
"untyped" dynamic code across an explicit **Cast** at O(1), zero-copy. Code lives in
`compiler/` (`artexc` crate). `cargo run` reproduces the whole thing.

## What was actually demonstrated

- **Typed region = real SIMD.** `linalg.generic` over `memref<1024xf32>` → `mlir-opt`
  lowering → LLVM IR → `opt -O3` (the loop vectorizer) → native. The **shipped binary's**
  `artex_add` disassembles to 8× `vaddps` on `ymm` (AVX2, `<8 x float>`, 4× unrolled).
- **Dynamic tier = boxed handle.** A Rust host stands in for the future bytecode VM; the
  array is a NaN-boxed-style `Dyn::Array` handle.
- **The Cast is the Boundary check.** `cast_dyn_to_typed` does a tag + length check
  (Siek–Taha consistency), then hands the typed kernel a memref descriptor that *borrows*
  the same buffer. A wrong-length Cast is rejected at the boundary, not silently.
- **Zero-copy, verified.** The typed descriptor's `aligned` pointer is bit-identical to
  the buffer pointer the dynamic side owns; the kernel writes through it and the dynamic
  tier reads the result with no copy back.

## Load-bearing insights (feed later design)

- **The type system buys cleaner codegen.** Distinct array params are provably
  non-aliasing in a typed region → emit `llvm.noalias` → the vectorized loop drops its
  runtime alias-check entirely. "Types → `noalias` → cleaner SIMD" is a concrete payoff of
  the typed pole, not just a safety story. In a real compiler the front-end emits this; in
  the spike it's asserted in the `.mlir`.
- **The Cast cost is structural O(1), not a measured number.** It's a tag+len check with no
  loop over elements; the zero-copy pointer equality is the airtight proof. (The ~200 ns
  print is dominated by `Instant` overhead — do not read it as the Cast's real cost.)
- **memref ABI for FFI.** `{llvm.emit_c_interface}` emits `_mlir_ciface_artex_add(ptr,ptr,ptr)`,
  each a pointer to `{allocated, aligned, offset, sizes[1], strides[1]}`. That struct
  (`MemRef1D`, `#[repr(C)]`) is the dynamic↔typed handoff representation — matches DynSpire's
  raw-pointer slot idea.

## Update — artex-vyi + artex-bc4 (IR is now programmatic + JIT'd in-process)

The textual-`.mlir`/`build.rs` caveat below is **resolved**. `artexc` now:
- **constructs** `func.func @artex_add` with `linalg.generic` via the `melior` builder
  (`src/lib.rs::build_kernel`) — no textual module parse (artex-vyi);
- **lowers** it in-process via `PassManager` + `parse_pass_pipeline` (same endpoint as the
  oracle: 132 `llvm.*` ops); and
- **JIT-compiles** it in-process via `ExecutionEngine` and calls it across the Cast —
  `build.rs` is deleted, nothing shells out (artex-bc4).

The JIT auto-detects host CPU features and emits **AVX-512** (`vaddps` on `zmm`,
`<16 x float>`) — wider than the AOT path's AVX2. `mlir/elementwise_add.mlir` survives only
as the oracle for `examples/inprocess.rs`. Run `cargo run` for the full build→lower→JIT→Cast.

## Honest caveats / not yet done

- `N` is static (1024) — correct for the "statically-known shape" thesis; dynamic-N is future.
- The "dynamic tier" is a Rust stand-in, not a real interpreter/VM.
- `llvm.noalias` and the static shape are hardcoded in the builder; a real front-end would
  emit them from inferred type info.

## Toolchain recipe (reproducible)

- LLVM/MLIR **22** (`llvm-22-dev libmlir-22-dev mlir-22-tools libpolly-22-dev` + link deps).
- Rust bindings: **`melior = "0.27"`** → `mlir-sys 220`. Env in `compiler/.cargo/config.toml`
  points `MLIR_SYS_220_PREFIX`/`LLVM_SYS_220_PREFIX` at `/usr/lib/llvm-22`.
- `~/.cargo/bin/llvm-config` → symlink to `/usr/lib/llvm-22/bin/llvm-config` (the `tblgen`
  build script needs plain `llvm-config` on PATH; user-writable, no sudo).
- Drop melior's `ods-dialects` feature (TableGens every dialect; brittle, unneeded).
- Pipeline: `compiler/build.sh` (to inspect asm) and `compiler/build.rs` (to link the kernel).
