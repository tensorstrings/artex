#!/usr/bin/env bash
# The full gate before a push (Linux): rebuild with the fixpoint, the test suite with our own backend and with LLVM as
# the backend, every fuzzer, smoke, demos, grammar corpus, Lean proofs, containment tests (artex-j5k3).
#
#   scripts/full-gate.sh [log directory]      default: ~/.cache/artex-gate/logs
#
# Both suite rounds run at once: each test unit writes
# scratch files beside its source, some use fixed names in /tmp and one a fixed port, so the second round has a copy of the
# tree, a private /tmp and a network of its own. The containment tests have time limits and run at the end, with nothing else beside the two rounds of them.
# AX_GATE_J: jobs of each suite (default: a third of the cores, at most 12). AX_GATE_MEM: memory limit of the
# whole run (default 56G, at most half of the machine); without a systemd user session it runs without one.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
for tool in bwrap lean python3; do command -v $tool >/dev/null || { echo "full-gate: $tool not found" >&2; exit 2; }; done
half=$(( $(awk '/^MemTotal:/ {print $2}' /proc/meminfo) / 2097152 ))
mem="${AX_GATE_MEM:-$(( half < 56 ? half : 56 ))G}"
if [[ -z "${AX_GATE_INNER:-}" ]] && systemd-run --user --scope -q true 2>/dev/null; then
  AX_GATE_INNER=1 exec systemd-run --user --scope -q -p MemoryMax="$mem" -p MemorySwapMax=0 "$PWD/scripts/full-gate.sh" "$@"
fi
cache="${XDG_CACHE_HOME:-$HOME/.cache}/artex-gate"; L="${1:-$cache/logs}"
mkdir -p "$cache" "$L" && L="$(cd "$L" && pwd)" && touch "$L/.start" || exit 2
find "$L" -maxdepth 1 \( -name '*.log' -o -name '*.sec' \) -delete
cores="$(getconf _NPROCESSORS_ONLN)"; J=$(( cores / 3 > 12 ? 12 : cores / 3 > 0 ? cores / 3 : 1 )); J="${AX_GATE_J:-$J}"
F=$(( J * 2 / 3 > 0 ? J * 2 / 3 : 1 ))   # jobs of the three longest fuzz runs
if [[ -z "${AX_MLIR_BIN:-}" && -d "$HOME/.cache/artex-mlir/bin" ]]; then export AX_MLIR_BIN="$HOME/.cache/artex-mlir/bin"; fi
ulimit -s unlimited 2>/dev/null; t0=$SECONDS; bad=""
at() { echo "$1: $((SECONDS - t0)) s"; }
scripts/rebuild-native.sh > "$L"/rebuild.log 2>&1 || { echo rebuild FAILED; tail -20 "$L"/rebuild.log; exit 1; }
scripts/seed-check.sh "$(git merge-base HEAD "${AX_GATE_BASE:-origin/main}" 2>/dev/null)" || exit 1    # AX_GATE_BASE: the branch this one stands on
at "built after"
C=$(mktemp -d "$cache/copy.XXXXXX"); trap 'rm -rf "$C"' EXIT
mkdir "$C/tree" "$C/tmp"; tar --exclude=.git --exclude='*__ntest*' -cf - . | tar -C "$C/tree" -xf - || exit 1
# some checks ask git for the tracked files: the copy gets an index of its own with the same list
git ls-files -z > "$C/list"; ( cd "$C/tree" && git init -q && git add -f --pathspec-from-file="$C/list" --pathspec-file-nul ) > "$L/copy.log" 2>&1 || { echo copy FAILED; tail -5 "$L/copy.log"; exit 1; }
cmp "$C/list" <(git -C "$C/tree" ls-files -z) || exit 1
# The second round uses the axc of our own backend, which is what a build without LLVM gives; the first the optimized one
# (ADR-0232).
n="$C/tree/compiler/target/native"
if [[ -x "$n/axc_own" ]]; then cp "$n/axc_own" "$n/axc.new" && mv "$n/axc.new" "$n/axc" || exit 1; echo "both compilers: the copy uses axc_own"; else echo "one compiler: LLVM made none"; fi
# ... and the runtime of our own backend, which is under every program where LLVM is not installed (ADR-0238)
rm -f "$n/llvm.exe" "$n/llvmgc.exe"
own() { bwrap --dev-bind / / --unshare-net --bind "$C/tmp" /tmp --chdir "$C/tree" "$@"; }
r() { n=$1; shift; local s=$SECONDS; "$@" > "$L"/$n.log 2>&1; echo "rc $?" >> "$L"/$n.log; echo "$((SECONDS - s))" > "$L"/$n.sec; }
export AX_RESTRICTED_TEST=0   # runs below, alone: it has time limits
r suite env AX_TEST_J="$J" scripts/ax-test.sh &
r llvmsuite own env AX_BACKEND=llvm AX_TEST_J="$J" scripts/ax-test.sh &
( r loops python3 scripts/ax-algebra-fuzz.py 7000 400 "$F" loops; r table python3 scripts/ax-algebra-fuzz.py 7000 100 4 table
  r fuse python3 scripts/ax-algebra-fuzz.py 7000 100 4 fuse; r join python3 scripts/ax-algebra-fuzz.py 7000 200 4 join
  r tier scripts/ax-tier-fuzz.sh; r split python3 scripts/ax-split-fuzz.py 1 100 4; r replay python3 scripts/ax-replay-fuzz.py 1 100 4; r fnval python3 scripts/ax-fnval-fuzz.py 1 100 4; r kept python3 scripts/ax-kept-fuzz.py 1 100 4; r bitproof python3 scripts/ax-bits-fuzz.py 1 100 4; r words python3 scripts/ax-word-fuzz.py 1 100 4
  r loopexit python3 scripts/ax-loopexit-fuzz.py 1 200 4; r mix python3 scripts/ax-mix-fuzz.py 1 90 4; r generic python3 scripts/ax-generic-fuzz.py 1 80 4 ) &
r smoke scripts/native-smoke.sh &
r lint scripts/lint-own.sh &      # only findings that are not in a lint.baseline fail (ADR-0253)
r packages scripts/packages-smoke.sh &
r sqlite scripts/sqlite-check.sh &
( r http python3 scripts/ax-http-fuzz.py 1 20000; r llvmhttp own python3 scripts/ax-http-fuzz.py 2 20000 --llvm ) &
( r dns python3 scripts/ax-dns-fuzz.py 1 20000; r llvmdns own python3 scripts/ax-dns-fuzz.py 2 20000 --llvm ) &
r llvmsmoke own env AX_BACKEND=llvm scripts/native-smoke.sh &
( r demos scripts/build-demos.sh; r corpus editors/tree-sitter-artex/corpus-check.sh
  for f in compiler/proofs/*.lean compiler/proofs/selfproof/*.lean; do r lean-$(basename $f .lean) lean $f; done ) &
( r coremodel compiler/proofs/core/check.sh 400 4 ) &
for part in forms refuse divide self jit; do r owntest-$part own python3 scripts/ax-own-test.py -j 6 --part $part & done
r owntest-planted own python3 scripts/ax-own-test.py -j 6 --part planted --no-gc &    # the comparison without the collector, then the planted errors
r owntest-agree-gc own python3 scripts/ax-own-test.py -j 6 --part agree --gc-only &
( r arrays own python3 scripts/ax-array-fuzz.py; r llvmarrays own env AX_BACKEND=llvm python3 scripts/ax-array-fuzz.py ) &
( r llvmloops own env AX_BACKEND=llvm python3 scripts/ax-algebra-fuzz.py 9100 200 "$F" loops; r llvmjoin own env AX_BACKEND=llvm python3 scripts/ax-algebra-fuzz.py 9100 200 4 join ) &
wait
at "parallel part after"
r restricted scripts/ax-restricted-test.sh &
r llvmrestricted env -C "$C/tree" AX_BACKEND=llvm scripts/ax-restricted-test.sh &   # no bwrap: a sandbox does not start inside one
wait
at "all after"
# every step that wrote a log is judged, also one that this list forgets; the list is for a step that never started
steps=(lint packages sqlite http llvmhttp dns llvmdns suite llvmsuite loops table fuse join tier split replay fnval kept bitproof loopexit mix smoke llvmsmoke demos corpus coremodel $(cd compiler/proofs; ls *.lean selfproof/*.lean | sed 's,.*/,,; s/^/lean-/; s/\.lean$//') owntest-{forms,refuse,divide,self,jit,planted,agree-gc} arrays llvmarrays llvmloops llvmjoin restricted llvmrestricted)
for f in "$L"/*.log; do n=$(basename "$f" .log); if [[ $n != copy && $n != rebuild && "$f" -nt "$L/.start" && " ${steps[*]} " != *" $n "* ]]; then steps+=("$n"); fi; done
for n in "${steps[@]}"; do
  if [ "$L/$n.log" -nt "$L/.start" ] && [ "$(tail -n1 "$L"/$n.log 2>/dev/null)" = "rc 0" ]; then echo "$n: ok $(cat "$L"/$n.sec) s | $(tail -n2 "$L"/$n.log | head -1 | cut -c1-110)"; else echo "$n: RED $(cat "$L"/$n.sec 2>/dev/null) s | $(tail -n2 "$L"/$n.log 2>&1 | head -1 | cut -c1-110)"; bad=1; fi
done
echo "gate: $([ -n "$bad" ] && echo RED || echo green)"; [ -z "$bad" ]
