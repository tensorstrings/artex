#!/usr/bin/env bash
# Gate: every selfhost/demos/*.ax entry BUILDS as a native executable (artex-th6x).
#
# Whole-unit native emit compiles every fn of every module in the unit, so a single
# unbound cross-module call anywhere in the unit (even in dead driver code) surfaces
# as an undefined `@ax_*` at clang time. This gate keeps the shipped demo units closed
# under their calls. Build-only — demo *behavior* is covered by their `ax run` outputs.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

for f in "$root"/compiler/selfhost/demos/*.ax; do
  stem="${f%.ax}"
  if out=$("$root/scripts/ax" build "$f" 2>&1); then
    echo "ok   $(basename "$f")"
  else
    echo "FAIL $(basename "$f")"
    echo "$out" | grep -E "error|undefined" | head -3 | sed 's/^/     /'
    fail=1
  fi
  rm -f "$stem" "$stem.ll" "$stem.rt.ll" "$stem.gc.ll"
done

exit $fail
