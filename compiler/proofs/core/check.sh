#!/usr/bin/env bash
# The proofs about the core (Fixnum.lean, Core.lean), and two tests of the model against the real compiler.
#
#   compiler/proofs/core/check.sh [programs] [seed]      default: 100 programs, seed 1
#
# 1. Lean checks both files. Only the standard axioms (propext, Classical.choice, Quot.sound) may be used.
# 2. The instruction sequences of Fixnum.lean are compared with the text `ax emit` writes.
# 3. Random checked programs: the output `eval` predicts, against eval.ax, prep.ax and native code.
#    `check.sh 400 4` found artex-j9ry, a wrong value from our own backend (fixed: ow_arrives in own.ax).
# Needs `lean` (made with 4.37.1; no Mathlib) and a built compiler (scripts/rebuild-native.sh).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd -P)"; root="$(cd "$here/../../.." && pwd -P)"; ax="$root/scripts/ax"
n="${1:-100}"; seed="${2:-1}"
d="$(mktemp -d)"; trap 'rm -rf "$d"' EXIT
cd "$here"; export LEAN_PATH="$d"

lean -o "$d/Fixnum.olean" Fixnum.lean > "$d/log"
lean -o "$d/Core.olean" Core.lean >> "$d/log"
if grep -v "depends on axioms: \[propext, Classical.choice, Quot.sound\]$" "$d/log"; then echo "RED: the lines above are not expected"; exit 1; fi
echo "proofs: $(wc -l < "$d/log") theorems checked, standard axioms only"

lean --run Test.lean ops > "$d/ops.ax"
"$ax" emit "$d/ops.ax" > "$d/ops.ll"
lean --run Test.lean seqs "$d/ops.ll"

mkdir "$d/g"; lean --run Test.lean gen "$d/g" "$seed" "$n"
# a trap prints its text and the place; the model has only the text
norm() { grep -v '^ *-->\|^ *|\|^ *[0-9]* | ' | sed -E 's/^(error: integer [a-z ]+ in `.`).*/\1/' | sed '/^ *$/d'; }
export AX_STD_DIR="$root/lib/std"
bad=0
for ((i = 0; i < n; i++)); do
  p="$d/g/p$i"
  for t in eval prep native; do
    if [ $t = native ]; then timeout 60 "$ax" run --native-only "$p.ax" > "$p.out" 2>&1 || true
    else AX_INTERP=$t timeout 60 "$root/compiler/target/native/axc" interp-run "$p.ax" > "$p.out" 2>&1 || true; fi
    if ! norm < "$p.out" | cmp -s - "$p.want"; then
      bad=$((bad + 1)); echo "DIFFERENT: program $i (seed $seed), $t"; [ $bad -le 3 ] && { cat "$p.ax"; norm < "$p.out" | diff "$p.want" - || true; }
    fi
  done
done
echo "programs: $n on 3 tiers, $bad different"
[ $bad = 0 ]
