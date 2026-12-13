#!/usr/bin/env bash
# The ORACLE GATE (ADR-0162 §3): the native solver is judged against Z3.
#
# Every obligation of every corpus program (compiler/selfhost/tests/oracle/*.ax, or the files given
# as arguments) is decided by BOTH engines independently — `ax verify --oracle` prints one line per
# VC: `oracle <obligation>#<i> <native> <z3>` with P (valid), R (invalid: a counterexample exists),
# U (undecided), and z3 `-` when it was not asked (goal outside what is sent to it). A fifth column
# (ADR-0164) says whether the native P/R's certificate passed the native checker (cert.ax):
# `checked`, or `REJECTED` — which is red too.
#
#   RED (exit 1)       PROVED against REFUTED, in either direction — one of the engines is wrong.
#   worklist           z3 decides, native does not — what the native solver should learn next.
#   native-only        native decides, z3 does not (listed for the record).
#
# Skips LOUDLY with exit 0 when z3 is not on PATH. Sequential by design: one process at a time,
# each under a memory cap and a timeout (z3 itself runs with -T:5 inside the driver).
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
if ! command -v z3 >/dev/null 2>&1; then
  echo "==> ax-oracle: SKIPPED — z3 is not on PATH (the oracle gate needs it; install z3 to run it)"
  exit 0
fi
ax="${AX_ORACLE_AX:-$root/scripts/ax}"

files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
  shopt -s nullglob
  files=("$root"/compiler/selfhost/tests/oracle/*.ax)
fi
if [[ ${#files[@]} -eq 0 ]]; then
  echo "==> ax-oracle: no corpus files"
  exit 1
fi

red=0; failed=0; agree=0; work=0; nonly=0; both_u=0; total=0; ckd=0; ckbad=0
red_l=""; work_l=""; nonly_l=""
for f in "${files[@]}"; do
  rel="${f#"$root"/}"
  out=$( ( ulimit -v 6000000 2>/dev/null; timeout 120 "$ax" verify --oracle "$f" ) 2>&1 )
  rc=$?
  if [[ $rc -ne 0 ]]; then
    echo "==> FAIL: ax verify --oracle $rel exited $rc"
    echo "$out" | tail -5
    failed=$((failed + 1)); continue
  fi
  while IFS=$'\t' read -r tag ob nat z3v ck; do
    [[ "$tag" == "oracle" ]] || continue
    [[ -n "${nat:-}" ]] || continue
    total=$((total + 1))
    key="$rel: $ob"
    if [[ "${ck:-}" == "checked" ]]; then ckd=$((ckd + 1)); fi
    if [[ "${ck:-}" == "REJECTED" ]]; then
      ckbad=$((ckbad + 1)); red=$((red + 1)); red_l+="  RED        $key — native $nat, its certificate REJECTED by the checker"$'\n'
    elif [[ ( "$nat" == "P" && "$z3v" == "R" ) || ( "$nat" == "R" && "$z3v" == "P" ) ]]; then
      red=$((red + 1)); red_l+="  RED        $key — native $nat, z3 $z3v"$'\n'
    elif [[ "$nat" == "$z3v" ]]; then
      if [[ "$nat" == "U" ]]; then both_u=$((both_u + 1)); else agree=$((agree + 1)); fi
    elif [[ "$nat" == "U" && ( "$z3v" == "P" || "$z3v" == "R" ) ]]; then
      work=$((work + 1)); work_l+="  worklist   $key — z3 $z3v, native U"$'\n'
    elif [[ ( "$nat" == "P" || "$nat" == "R" ) ]]; then
      nonly=$((nonly + 1)); nonly_l+="  native     $key — native $nat, z3 ${z3v}"$'\n'
    else
      both_u=$((both_u + 1))
    fi
  done <<<"$out"
done

printf '%s' "$red_l" "$work_l" "$nonly_l"
echo "==> ax-oracle: ${#files[@]} file(s), $total VC(s): $agree agree, $red RED, $work worklist (z3 decides, native does not), $nonly native-only, $both_u undecided by both"
echo "==> ax-oracle: certificates: $ckd native verdict(s) checked by cert.ax, $ckbad rejected"
if [[ $red -gt 0 ]]; then
  echo "==> FAIL: ax-oracle — the native solver and z3 disagree (PROVED vs REFUTED) on $red VC(s)"
fi
if [[ $failed -gt 0 ]]; then
  echo "==> FAIL: ax-oracle — ax verify --oracle failed on $failed file(s)"
fi
if [[ $red -gt 0 || $failed -gt 0 ]]; then exit 1; fi
exit 0
