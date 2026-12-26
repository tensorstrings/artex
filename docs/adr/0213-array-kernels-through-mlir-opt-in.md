# ADR-0213: Array kernels through MLIR, opt-in

- Status: Proposed (a working prototype; the owner has not ruled)
- Date: 2026-12-25
- Tags: codegen, arrays, MLIR, ADR-0051, ADR-0068, ADR-0136, ADR-0154
- Beads: artex-q54, children artex-q54.1 to .5
- Measurements: `docs/research/mlir-arrays.md`

## Context

ADR-0068 allows MLIR "where a dialect fits better". The Rust tier that used it is gone, and the
self-hosted compiler writes LLVM IR text only. By hand-written kernels we measured what MLIR gives:

- On plain loops, nothing over clang: the same speed. What makes Artex slow there is its own code, which
  boxes every element.
- On the exact matrix product, about twice the speed of the best simple C loop, on one thread, from a
  short schedule (blocks of 12 x 16, a packed copy of the right matrix).
- It fuses a chain of elementwise operations into one loop. Unfused, the chain costs 3 to 30 times more.
- On the GPU, results equal bit for bit, but no gain for Artex as it is: copying costs more than an
  elementwise kernel saves, and the exact f64 product is no faster than 8 CPU threads.

## Decision (proposed)

1. **`AX_MLIR=cpu`** for `ax build`, `ax run` and `ax test`. Off by default; then nothing changes. The
   compiler stays Artex: `compiler/selfhost/mlir.ax` writes MLIR text and runs `mlir-opt`,
   `mlir-translate` and clang as programs.
2. **Two shapes only**: one expression of `+ - * /` over f32 array variables, and std's `matmul`,
   recognized by its definition and not by its name.
3. **An explicit request is never ignored.** Missing tools, a version other than LLVM 21, an unknown
   value, `AX_MLIR=gpu` and `AX_MEMORY=manual-debug` are each refused by name before anything is built.
4. **Same answers.** Every operation rounds as before, sums keep their order, and the only fused
   multiply-adds are those whose product is exact in f64. Only the bits inside a NaN are not promised.
5. **Same deaths.** A kernel runs only when every array argument is a raw buffer. Otherwise the original
   expression runs, with its checks.
6. **GPU: not in the compiler yet.** It needs arrays that stay on the card, or permission to sum in f32
   (artex-q54.3).

## Consequences

- MLIR 21 becomes an optional tool beside clang. Pass names change between releases, so each new LLVM
  needs the pass list in `mlir.ax` checked again.
- Kernels are compiled for the building machine (`$AX_MLIR_CPU` names another), so such a binary may not
  run on an older CPU.
- A program that falls back to the interpreter does not use the kernels.
- If std's `matmul` changes, its kernel goes unused until the text in `mlir.ax` is updated. The
  agreement test fails in that case, but only on a machine with the tools.

## Alternatives

- **Clean loops in plain LLVM IR.** Better value for elementwise code and sums, with no new tool. It
  should come first (artex-q54.1), and it leaves MLIR the matrix product and fusion.
- **OpenBLAS** (`matmul_blas`) is 2.5 times faster than the kernel on one thread, but sums in f32 and in
  another order, so its results differ.
- **Vulkan/SPIR-V** instead of PTX: works on other vendors' cards, but needs far more host code, and the
  gain is limited by the same copies. Not tried.
