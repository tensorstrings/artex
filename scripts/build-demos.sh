#!/usr/bin/env bash
# Gate: every selfhost/demos/*.ax entry BUILDS as a native executable (artex-th6x).
#
# Whole-unit native emit compiles every fn of every module in the unit, so a single
# unbound cross-module call anywhere in the unit (even in dead driver code) surfaces
# as an undefined `@ax_*` at clang time. This gate keeps the shipped demo units closed
# under their calls. Build-only — demo *behavior* is covered by their `ax run` outputs.
# AX_DEMO_J sets the number of builds at once (default: one per core and per 3 GB, at most 6).
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"

if [[ -r /proc/meminfo ]]; then mem_gb=$(( $(awk '/^MemTotal:/ {print $2}' /proc/meminfo) / 1048576 ))
else mem_gb=$(( $(sysctl -n hw.memsize) / 1073741824 )); fi
jobs=$(( mem_gb / 3 )); cpus="$(getconf _NPROCESSORS_ONLN)"
if (( cpus < jobs )); then jobs="$cpus"; fi
if (( jobs > 6 )); then jobs=6; fi
if (( jobs < 1 )); then jobs=1; fi
jobs="${AX_DEMO_J:-$jobs}"
if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then echo "build-demos: AX_DEMO_J must be a positive integer" >&2; exit 2; fi

build_one() {   # a build writes only files named after its own demo
  local f="$1" stem="${1%.ax}" out rc=0
  if out=$("$root/scripts/ax" build "$f" 2>&1); then
    echo "ok   $(basename "$f")"
  else
    echo "FAIL $(basename "$f")"
    grep -E "error|undefined" <<<"$out" | head -3 | sed 's/^/     /'
    rc=1
  fi
  rm -f "$stem" "$stem.ll" "$stem.rt.ll" "$stem.gc.ll"
  return $rc
}
export root
export -f build_one
# xargs answers nonzero when a build failed or died. No `wait -n`: macOS ships Bash 3.2.
printf '%s\0' "$root"/compiler/selfhost/demos/*.ax | xargs -0 -n 1 -P "$jobs" bash -c 'build_one "$1"' _
