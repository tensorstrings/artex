#!/usr/bin/env bash
# kernels.mlir -> LLVM IR through plain scalar loops; clang does the vectorizing.
# usage: lower-loops.sh in.mlir out.ll   (MLIR_BIN names the unpacked tools)
set -euo pipefail
"$MLIR_BIN/mlir-opt" "$1" --pass-pipeline='builtin.module(linalg-generalize-named-ops,linalg-fuse-elementwise-ops,canonicalize,cse,eliminate-empty-tensors,empty-tensor-to-alloc-tensor,one-shot-bufferize{bufferize-function-boundaries=false},func.func(convert-linalg-to-loops),canonicalize,cse,convert-scf-to-cf,expand-strided-metadata,convert-arith-to-llvm,finalize-memref-to-llvm,convert-func-to-llvm,convert-cf-to-llvm,reconcile-unrealized-casts)' \
 | "$MLIR_BIN/mlir-translate" --mlir-to-llvmir > "$2"
