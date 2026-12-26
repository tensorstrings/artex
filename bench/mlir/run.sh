#!/usr/bin/env bash
# Build and run the hand-written kernels of docs/research/mlir-arrays.md.
# usage: MLIR_BIN=<dir with mlir-opt, mlir-translate, opt, llc of LLVM 21> bench/mlir/run.sh [cpu|gpu]
# (set LD_LIBRARY_PATH when the tools are unpacked, not installed; docs/research/mlir-arrays.md says how)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT; cd "$here"
nat="clang -O2 -march=native -Wno-override-module"
./lower-loops.sh kernels.mlir "$out/loops.ll"; ./lower-vector.sh matmul.mlir "$out/mm.ll"
$nat -c "$out/loops.ll" -o "$out/loops.o"; $nat -c "$out/mm.ll" -o "$out/mm.o"
$nat -c kern.c -o "$out/kc.o"; clang -O2 '-DK(x)=g_##x' -c kern.c -o "$out/kg.o"
if [[ "${1:-cpu}" == cpu ]]; then
  clang -O2 bench.c "$out"/{kc,kg,loops,mm}.o -o "$out/bench" -ldl -lm; "$out/bench" 0.02 7
else
  ./lower-gpu.sh gpu.mlir "$out/gpu.ptx"
  clang -O2 gpubench.c "$out"/{kc,mm}.o -o "$out/gpubench" -ldl -lm -lpthread; "$out/gpubench" "$out/gpu.ptx"
fi
