#!/usr/bin/env bash
# matmul.mlir -> LLVM IR: the file's own transform script vectorizes, then the vector dialect is lowered.
# The vectorizer drops the fast-math flag of a reduction's addition, so 'contract' is put back in the text.
# usage: lower-vector.sh in.mlir out.ll
set -euo pipefail
"$MLIR_BIN/mlir-opt" "$1" --pass-pipeline='builtin.module(transform-interpreter,canonicalize,cse,eliminate-empty-tensors,empty-tensor-to-alloc-tensor,one-shot-bufferize,canonicalize,cse,func.func(convert-linalg-to-loops,convert-vector-to-scf{full-unroll=true}),canonicalize,cse,lower-affine,convert-scf-to-cf,expand-strided-metadata,lower-affine,convert-vector-to-llvm,convert-arith-to-llvm,convert-ub-to-llvm,finalize-memref-to-llvm,convert-func-to-llvm,convert-cf-to-llvm,reconcile-unrealized-casts,symbol-dce)' \
 | sed '/transform.named_sequence/,/^  }/d' | "$MLIR_BIN/mlir-translate" --mlir-to-llvmir | sed 's/ fadd </ fadd contract </' > "$2"
