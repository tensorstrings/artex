#!/usr/bin/env bash
# Build the `ax restricted` launcher (compiler/restricted, ADR-0176) with the native toolchain that
# scripts/rebuild-native.sh has just built. That script calls this one.
#
#   scripts/build-restricted.sh [SOURCE_DIRECTORY OUTPUT]
#
# The arguments let the tests build a launcher with one trusted path changed. The shipped launcher has
# no option or variable that does so.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd -P)"
source "$root/scripts/native-host.sh"
native="$root/compiler/target/native"
src="${1:-$root/compiler/restricted}"
dest="${2:-$native/ax-restricted}"
unset AX_GC AX_GC_LIB AX_MEMORY AX_INTERP_LIB AX_INTERP_SRC AX_JIT
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
cp "$src"/*.ax "$work/"
ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true
AX_RT_LIB="$native/rt.ll" AX_RT_CACHE=/dev/null/disabled AX_STD_DIR="$root/lib/std" \
  "$native/axc" build --native-only "$work/main.ax"
mv -f "$work/main" "$dest"
