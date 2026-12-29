#!/usr/bin/env bash
# The LEAN ORACLE (ADR-0164 step 1): the native solver's verdicts and certificates judged by Lean 4.
#
# For every corpus program (compiler/selfhost/tests/oracle/*.ax, or the files given as arguments)
# `ax verify --lean <dir> f.ax` writes one Lean file: per VC a theorem `ob_N` over Int (Artex `/`
# `%` as Int.tdiv / Int.tmod), tried by Lean's own `omega`; `ob_N_cex` (Lean confirms a native
# counterexample by `decide`); a `#eval` grid search (GRIDCEX when Lean's evaluator finds a
# counterexample to a native PROVED); and `ob_N_replay` — the native certificate replayed step by
# step, every step a lemma Lean proves from exactly its premises. Lean then checks each file.
#
#   RED (exit 1)    native PROVED but Lean finds a counterexample; native REFUTED but Lean proves
#                   it, or rejects the native counterexample; a certificate replay Lean rejects;
#                   a crashed run.
#   worklist        Lean's omega proves what the native solver leaves UNDECIDED.
#   lean-unproved   native PROVED, Lean's automation does not prove it (Lean is not a decision
#                   procedure for these — NOT red; listed).
#
# Skips LOUDLY with exit 0 when no Lean toolchain is installed (it never installs one: set AX_LEAN
# to a `lean` binary, else the newest ~/.elan/toolchains/*/bin/lean is used — the elan proxy is
# avoided because it may download). Sequential; each process under a memory cap and a timeout;
# the whole run capped at AX_LEAN_BUDGET seconds (default 600).
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
lean="${AX_LEAN:-}"
if [[ -z "$lean" ]]; then
  for d in $(ls -d "$HOME"/.elan/toolchains/*/ 2>/dev/null | sort -V); do
    [[ -x "$d/bin/lean" ]] && lean="$d/bin/lean"
  done
fi
if [[ -z "$lean" || ! -x "$lean" ]]; then
  echo "==> ax-lean-oracle: SKIPPED — no Lean toolchain found (set AX_LEAN, or install one with elan)"
  exit 0
fi
ax="${AX_ORACLE_AX:-$root/scripts/ax}"
budget="${AX_LEAN_BUDGET:-600}"
files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
  shopt -s nullglob
  files=("$root"/compiler/selfhost/tests/oracle/*.ax)
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/ax-lean-oracle.XXXXXX")"
trap 'rm -rf "$work"' EXIT
start=$(date +%s)
echo "==> ax-lean-oracle: $("$lean" --version | head -1)"

agree=0; red=0; work_n=0; unproved=0; both_u=0; total=0; failed=0; skipped=0; left=0
rp_ok=0; rp_skip=0; rp_red=0
red_l=""; work_l=""; unp_l=""; rps_l=""
for f in "${files[@]}"; do
  rel="${f#"$root"/}"
  if (( $(date +%s) - start > budget )); then
    echo "==> SKIP (time budget ${budget}s spent): $rel"; skipped=$((skipped + 1)); continue
  fi
  out=$( ( ulimit -v 6000000 2>/dev/null; timeout 120 "$ax" verify --lean "$work" "$f" ) 2>&1 )
  rc=$?
  stem="$(basename "$f" .ax)"
  lf="$work/$stem.lean"
  if [[ $rc -ne 0 || ! -f "$lf" ]]; then
    echo "==> FAIL: ax verify --lean $rel exited $rc"; echo "$out" | tail -5
    failed=$((failed + 1)); continue
  fi
  lo=$( ( ulimit -v 8000000 2>/dev/null; timeout 300 "$lean" -j1 "$lf" ) 2>&1 )
  lrc=$?
  if [[ $lrc -ne 0 && $lrc -ne 1 ]]; then
    echo "==> FAIL: lean exited $lrc on $rel"; echo "$lo" | tail -5
    failed=$((failed + 1)); continue
  fi
  # the theorem each error line belongs to (the last `theorem` line at or above it)
  failed_thms=$(printf '%s\n' "$lo" | grep -E "^$lf:[0-9]+:[0-9]+: error" | sed -E "s|^$lf:([0-9]+):.*|\1|" |
    while read -r ln; do awk -v L="$ln" 'NR<=L && /^theorem /{n=$2} END{print n}' "$lf"; done | sort -u)
  gridcex=$(printf '%s\n' "$lo" | grep -o 'GRIDCEX ob_[0-9]*' | awk '{print $2}' | sort -u)
  left=$((left + $(grep -c '^-- ob_[0-9]*: left out' "$lf")))   # obligations with bit operators (ADR-0260)
  isfail() { grep -qx "$1" <<<"$failed_thms"; }
  while read -r _ nm nat cert _ lab; do
    total=$((total + 1))
    key="$rel: $lab"
    case "$nat" in
      native=P)
        if isfail "$nm"; then
          if grep -qx "$nm" <<<"$gridcex"; then red=$((red + 1)); red_l+="  RED        $key — native PROVED, Lean's evaluator found a counterexample"$'\n'
          else unproved=$((unproved + 1)); unp_l+="  lean-unproved $key"$'\n'; fi
        else agree=$((agree + 1)); fi
        if grep -q "^theorem ${nm}_replay " "$lf"; then
          if isfail "${nm}_replay" || grep -q "^${nm}_l" <<<"$failed_thms"; then rp_red=$((rp_red + 1)); red_l+="  RED        $key — Lean rejects the replayed certificate"$'\n'
          else rp_ok=$((rp_ok + 1)); fi
        elif grep -q "^-- ${nm}: replay skipped" "$lf"; then
          rp_skip=$((rp_skip + 1)); rps_l+="  replay-skip $key — $(grep "^-- ${nm}: replay skipped" "$lf" | sed 's/^-- [^:]*: replay skipped:* *//')"$'\n'
        fi ;;
      native=R)
        if ! isfail "$nm"; then red=$((red + 1)); red_l+="  RED        $key — native REFUTED, Lean proves it"$'\n'
        elif grep -q "^theorem ${nm}_cex " "$lf" && isfail "${nm}_cex"; then red=$((red + 1)); red_l+="  RED        $key — Lean rejects the native counterexample"$'\n'
        else agree=$((agree + 1)); fi ;;
      *)
        if grep -q "^theorem ${nm} " "$lf" && ! isfail "$nm"; then work_n=$((work_n + 1)); work_l+="  worklist   $key — Lean proves it, native UNDECIDED"$'\n'
        else both_u=$((both_u + 1)); fi ;;
    esac
  done < <(grep -E '^-- ob_[0-9]+ native=' "$lf")
done
red=$((red + rp_red))
printf '%s' "$red_l" "$work_l" "$unp_l" "$rps_l"
echo "==> ax-lean-oracle: ${#files[@]} file(s), $total VC(s): $agree agree, $red RED, $work_n worklist (Lean proves, native undecided), $unproved Lean-could-not-prove (native PROVED), $both_u undecided by both"
echo "==> certificate replay in Lean: $rp_ok replayed and accepted, $rp_skip not replayed (node kinds listed above), $rp_red rejected"
[[ $left -gt 0 ]] && echo "==> ax-lean-oracle: $left VC(s) with bit operators left out"
[[ $skipped -gt 0 ]] && echo "==> ax-lean-oracle: $skipped file(s) skipped for the time budget"
if [[ $red -gt 0 ]]; then echo "==> FAIL: ax-lean-oracle — Lean and the native solver disagree on $red VC(s)"; fi
if [[ $failed -gt 0 ]]; then echo "==> FAIL: ax-lean-oracle — $failed run(s) failed"; fi
if [[ $red -gt 0 || $failed -gt 0 ]]; then exit 1; fi
exit 0
