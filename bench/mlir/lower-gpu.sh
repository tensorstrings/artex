#!/usr/bin/env bash
# gpu.mlir -> PTX text. No CUDA toolkit: the NVIDIA driver compiles the PTX when it is loaded.
# usage: lower-gpu.sh in.mlir out.ptx
set -euo pipefail
"$MLIR_BIN/mlir-opt" "$1" --pass-pipeline='builtin.module(gpu.module(inline,symbol-dce,convert-scf-to-cf,convert-gpu-to-nvvm),convert-arith-to-llvm,convert-math-to-llvm,convert-cf-to-llvm,reconcile-unrealized-casts,canonicalize,cse)' \
 | sed -n '/^  gpu\.module /,/^  }$/p' | sed '1s/.*/module {/' > "$2.mlir"
"$MLIR_BIN/mlir-translate" --mlir-to-llvmir "$2.mlir" -o "$2.ll"
"$MLIR_BIN/opt" -O3 -mtriple=nvptx64-nvidia-cuda -mcpu=sm_86 "$2.ll" -S -o "$2.opt.ll"
"$MLIR_BIN/llc" -O3 -mtriple=nvptx64-nvidia-cuda -mcpu=sm_86 "$2.opt.ll" -o "$2"
