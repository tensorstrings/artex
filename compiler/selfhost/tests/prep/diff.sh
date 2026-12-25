#!/usr/bin/env bash
# The prep.ax prototype against the interpreter: standard output (values, death text and position) and
# exit status must be equal for ok_* and die_*; no_* must be refused at preparation (exit 3), printing nothing else.
#   diff.sh <built prep_bench> [mode..]
set -u
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/../../../.." && pwd)"
bench="$(realpath "$1")"; shift
export AX_ALGEBRA=0 AX_STD_DIR="$root/lib/std"
cd "$here" || exit 2
bad=0; n=0
for m in "${@:-prep}"; do
  for f in *.ax; do
    n=$((n + 1))
    got="$("$bench" "$m" "$f" 2>/dev/null; echo "exit $?")"
    if [[ $f == no_* ]]; then
      [[ "$got" == *"prep: not covered"*"exit 3" ]] || { bad=$((bad + 1)); echo "NOT REFUSED $m $f: $got"; }
    else
      want="$("$root/compiler/target/native/axc" interp-run "$f" 2>/dev/null; echo "exit $?")"
      [[ "$got" == "$want" ]] || { bad=$((bad + 1)); echo "DIFF $m $f"; diff <(echo "$want") <(echo "$got"); }
    fi
  done
done
echo "$n runs, $bad bad"; [[ $bad == 0 ]]
