#!/usr/bin/env bash
# The prepared evaluator (prep.ax) against the reference (eval.ax): standard output, standard error and
# exit status must be equal for ok_* and die_*, and for the tests of tst_*; no_* must be refused at
# preparation with a position, and
# still run on the reference when no evaluator is forced.
# These run with the algebra passes off. alg_* run with them on, must be programs a pass rewrites
# (list fusion, memo tables), and must agree like ok_*: a refusal is a difference.
# gc_* keep values only in raw memory: the prepared evaluator runs them collecting often, against the reference
# without a collector (it can lose such a value: its own values hold an address in a heap cell).
# repl_*.in are REPL sessions: the default must print what the reference prints, and so must the prepared
# evaluator alone for repl_ok.in, where it refuses no line.
# ok_raw*, ok_buf* and die_born* run once more without a collector.
#   diff.sh [axc]          default: compiler/target/native/axc
set -u
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 2
root="$(cd ../../../.. && pwd)"
axc="$(realpath "${1:-$root/compiler/target/native/axc}")"
export AX_ALGEBRA=0 AX_GC=1 AX_STD_DIR="$root/lib/std"
run() { local sub=interp-run; [[ "$2" != tst_* ]] || sub=interp-test; AX_INTERP="$1" "$axc" $sub "$2" 2>&1; echo "exit $?"; }
bad=0; n=0
for f in *.ax; do
  n=$((n + 1))
  AX_ALGEBRA=0
  if [[ $f == alg_* ]]; then
    AX_ALGEBRA=1
    "$axc" algebra "$f" | grep -qE 'one loop, no list|table' || { bad=$((bad + 1)); echo "NOT REWRITTEN $f"; }
  fi
  if [[ $f == gc_* ]]; then want="$(AX_GC=0 run eval "$f")"; got="$(AX_GC_STRESS=200000 run prep "$f")"
  else want="$(run eval "$f")"; got="$(run prep "$f")"; fi
  if [[ $f == ok_raw* || $f == ok_buf* || $f == die_born* ]]; then
    [[ "$(AX_GC=0 run prep "$f")" == "$got" ]] || { bad=$((bad + 1)); echo "DIFF without a collector $f"; }
  fi
  if [[ $f == no_* ]]; then
    [[ "$got" == "error: prep: not covered"*"--> $f:"*"exit 3" ]] || { bad=$((bad + 1)); echo "NOT REFUSED $f: $got"; }
    got="$(run "" "$f")"
  fi
  [[ "$want" != *"error[AX"* ]] || { bad=$((bad + 1)); echo "NOT A PROGRAM $f: $want"; }
  [[ "$got" == "$want" ]] || { bad=$((bad + 1)); echo "DIFF $f"; diff <(echo "$want") <(echo "$got"); }
done
repl() { AX_INTERP="$1" "$axc" repl < "$2" 2>&1; echo "exit $?"; }
for f in repl_*.in; do
  n=$((n + 1)); want="$(repl eval "$f")"
  [[ "$(repl "" "$f")" == "$want" ]] || { bad=$((bad + 1)); echo "DIFF $f"; }
  [[ $f != repl_ok.in ]] || diff <(echo "$want") <(repl prep "$f") || { bad=$((bad + 1)); echo "DIFF prep $f"; }
done
echo "prep: $n programs, $bad bad"; [[ $bad == 0 ]]
