#!/usr/bin/env bash
# The VERIFY-WALK FUZZ GATE (ADR-0164 Implemented: the replay check and the fuzz gate).
#
# A differential test of the obligation WALK itself — the part of `ax verify` no engine or
# certificate checker can audit, because they only ever see the obligation the walk built. For
# each seed of the corpus (compiler/selfhost/tests/fuzz/verifywalk_seeds.txt, or the seeds given
# as arguments) the generator (compiler/selfhost/tests/fuzz/verifywalk_gen.ax) writes one batch
# of small integer functions with contracts (nested if / else if / match, `&&` `||` `!`, Bool
# `let`s, lets bound to branching values, early panics, `-> Never` calls and Failure ops, calls to
# helpers with contracts, `/` `%`, loops whose invariant names a parameter) and a run-time twin.
# Ground truth is computed by RUNNING the twin natively over a grid (every parameter in -4..4,
# under its `where`s); `ax verify --no-z3` (with AX_VERIFY_CEX=1, so each replayed refutation
# prints its input) gives the verdicts. Per function:
#
#   RED  unsound         PROVED, but some grid input returns normally with the postcondition false
#   RED  false REFUTED   REFUTED, no grid input violates it, and the counterexample the verifier
#                        replayed does not lie outside the grid
#   RED  cert rejected   a native verdict whose certificate the checker refused (INTERNAL ERROR)
#   RED  withdrawn       the report's replay check withdrew a REFUTED (INTERNAL ERROR): the walk
#                        lost information — users are protected, but it is a walk bug to fix
#   RED  crash           `ax verify` crashed / timed out, or the twin did not finish
#   note rejected loop   `ax check` refused a loop invariant (AX0022): the function is dropped and
#                        the batch regenerated; listed as suspect when the twin saw the invariant
#                        hold on every grid state (true but not inductive is a legitimate refusal)
#
# Sequential (one process at a time), each step under a memory cap and a timeout; the whole run
# stops at AXF_BUDGET seconds (default 170). Exit 1 on any RED.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${AXF_AX:-$root/scripts/ax}"
budget="${AXF_BUDGET:-170}"
keep="${AXF_KEEP:-}"
seeds=("$@")
if [[ ${#seeds[@]} -eq 0 ]]; then
  while read -r s _; do [[ -n "$s" && "${s:0:1}" != "#" ]] && seeds+=("$s"); done < "$root/compiler/selfhost/tests/fuzz/verifywalk_seeds.txt"
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/axvfuzz.XXXXXX")"
trap '[[ -z "$keep" ]] && rm -rf "$work"' EXIT

cp "$root/compiler/selfhost/tests/fuzz/verifywalk_gen.ax" "$work/gen.ax"
if ! ( ulimit -v 6000000 2>/dev/null; timeout 300 "$ax" build "$work/gen.ax" ) >"$work/gen.log" 2>&1; then
  echo "==> ax-verify-fuzz: FAIL — the generator did not build"; tail -5 "$work/gen.log"; exit 1
fi

start=$SECONDS
nfn=0; red=0; nrej=0; nsus=0; nb=0
declare -A cnt=()
red_l=""; sus_l=""
for seed in "${seeds[@]}"; do
  if (( SECONDS - start > budget )); then echo "==> ax-verify-fuzz: budget of ${budget}s reached after $nb batch(es)"; break; fi
  d="$work/s$seed"; mkdir -p "$d"
  excl=""; tries=0; vout=""
  while :; do
    rm -f "$d/b.ax" "$d/b_rt.ax"
    ( ulimit -v 2000000 2>/dev/null; cd "$d" && AXF_SEED="$seed" AXF_OUT="$d" AXF_EXCL="$excl" timeout 60 "$work/gen" ) >/dev/null 2>&1
    if [[ ! -f "$d/b.ax" ]]; then red=$((red + 1)); red_l+="  seed $seed: the generator wrote nothing"$'\n'; break; fi
    vout=$( ( ulimit -v 6000000 2>/dev/null; AX_VERIFY_CEX=1 timeout 120 "$ax" verify --no-z3 "$d/b.ax" ) 2>&1 )
    vrc=$?
    # a rejected loop invariant: drop that function, regenerate (at most 6 times)
    rej=$(printf '%s\n' "$vout" | sed -n 's/^error\[AX0022\]: type error in `\(l[0-9]*\)`.*/\1/p' | head -1)
    if [[ -n "$rej" && $tries -lt 6 ]]; then
      nrej=$((nrej + 1)); excl="${excl:+$excl,}$rej"; tries=$((tries + 1))
      echo "$rej" >> "$d/rejected"
      continue
    fi
    break
  done
  [[ -f "$d/b.ax" ]] || continue
  nb=$((nb + 1))
  if [[ "$vout" == error* ]] || [[ $vrc -gt 1 ]]; then
    red=$((red + 1)); red_l+="  seed $seed: ax verify did not report (exit $vrc): $(printf '%s' "$vout" | head -2 | tr '\n' ' ')"$'\n'
    continue
  fi
  if ! ( ulimit -v 6000000 2>/dev/null; timeout 300 "$ax" build "$d/b_rt.ax" ) >"$d/build.log" 2>&1; then
    red=$((red + 1)); red_l+="  seed $seed: the twin did not build: $(grep -m1 error "$d/build.log")"$'\n'; continue
  fi
  if ! gt=$( ( ulimit -v 2000000 2>/dev/null; timeout 60 "$d/b_rt" ) 2>&1 ); then
    red=$((red + 1)); red_l+="  seed $seed: the runtime twin failed or timed out"$'\n'; continue
  fi
  printf '%s\n' "$vout" > "$d/verify.out"; printf '%s\n' "$gt" > "$d/gt.out"
  # the twin's verdict on each rejected loop invariant
  if [[ -f "$d/rejected" ]]; then
    # Keep the producer's exit status independent of grep -q: an early match
    # can close a pipe before the twin finishes writing the rest of the grid.
    mkdir -p "$d/rj"
    if ( ulimit -v 2000000 2>/dev/null; AXF_SEED="$seed" AXF_OUT="$d/rj" AXF_EXCL="" timeout 60 "$work/gen" ) >"$d/rj/gen.log" 2>&1 &&
       ( ulimit -v 6000000 2>/dev/null; timeout 300 "$ax" build "$d/rj/b_rt.ax" ) >"$d/rj/build.log" 2>&1 &&
       ( ulimit -v 2000000 2>/dev/null; timeout 60 "$d/rj/b_rt" ) >"$d/rj/gt.out" 2>&1; then
      while read -r l; do
        if ! grep -Fxq "D $l" "$d/rj/gt.out"; then
          red=$((red + 1)); red_l+="  seed $seed $l: rejected invariant grid did not finish"$'\n'
        elif ! grep -Fxq "I $l" "$d/rj/gt.out"; then
          nsus=$((nsus + 1)); sus_l+="  seed $seed $l: invariant refused by ax check, yet true at every grid loop head (not inductive?)"$'\n'
        fi
      done < "$d/rejected"
    else
      red=$((red + 1)); red_l+="  seed $seed: rejected invariant replay failed or timed out"$'\n'
    fi
  fi
  while IFS= read -r line; do
    nm=$(printf '%s' "$line" | sed -n 's/^  refine     \([fl][0-9]*\): .*/\1/p')
    [[ -n "$nm" ]] || continue
    nfn=$((nfn + 1))
    case "$line" in
      *"— PROVED"*"modulo"*) v=MOD ;;
      *"— PROVED"*) v=P ;;
      *"— REFUTED"*) v=R ;;
      *"certificate checker rejected"*) v=CB ;;
      *"INTERNAL ERROR"*) v=IE ;;
      *"— OUTSIDE PROFILE"*) v=O ;;
      *"— UNDECIDED"*) v=U ;;
      *) v="?" ;;
    esac
    cnt[$v]=$(( ${cnt[$v]:-0} + 1 ))
    nv=$(printf '%s\n' "$gt" | grep -c "^V $nm " || true)
    done_=$(printf '%s\n' "$gt" | grep -c "^D $nm\$" || true)
    if [[ "$done_" -eq 0 ]]; then red=$((red + 1)); red_l+="  seed $seed $nm: the twin did not finish its grid"$'\n'; continue; fi
    case "$v" in
      P) if [[ "$nv" -gt 0 ]]; then red=$((red + 1)); red_l+="  seed $seed $nm: UNSOUND — PROVED, but $(printf '%s\n' "$gt" | grep -m1 "^V $nm ") (args after the name)"$'\n'; fi ;;
      R) if [[ "$nv" -eq 0 ]]; then
           cx=$(printf '%s\n' "$vout" | grep -m1 "^  cex        $nm: ")
           # a replayed counterexample outside the grid is a real refutation the grid cannot see
           if [[ "$cx" == *"replayed"* ]] && printf '%s' "$cx" | grep -Eq '= -?([5-9]|[0-9]{2,})'; then :
           else red=$((red + 1)); red_l+="  seed $seed $nm: FALSE REFUTED — no grid input violates it; ${cx:-no replay line}"$'\n'; fi
         fi ;;
      CB) red=$((red + 1)); red_l+="  seed $seed $nm: CERTIFICATE REJECTED — $(printf '%s\n' "$vout" | grep -m1 'INTERNAL ERROR  ' | cut -c1-160)"$'\n' ;;
      IE) red=$((red + 1)); red_l+="  seed $seed $nm: WITHDRAWN — the replay check caught a refutation the walk got wrong: $(printf '%s\n' "$vout" | grep -m1 "withdrawn for \`$nm\`" | cut -c1-200)"$'\n' ;;
    esac
  done <<< "$vout"
  if ! grep -q '^  refine     [fl][0-9]*: ' <<< "$vout"; then
    red=$((red + 1)); red_l+="  seed $seed: no function verdicts reported"$'\n'
  fi
done

summary="P=${cnt[P]:-0} modulo=${cnt[MOD]:-0} REFUTED=${cnt[R]:-0} UNDECIDED=${cnt[U]:-0} OUTSIDE=${cnt[O]:-0} withdrawn=${cnt[IE]:-0} cert-rejected=${cnt[CB]:-0}"
echo "==> ax-verify-fuzz: $nb batch(es), $nfn function(s) in $((SECONDS - start))s — $summary; $nrej loop invariant(s) refused ($nsus suspect)"
[[ -n "$sus_l" ]] && printf '==> suspect (listed, not red):\n%s' "$sus_l"
if [[ $red -gt 0 ]]; then
  printf '==> ax-verify-fuzz: RED %d\n%s' "$red" "$red_l"
  [[ -n "$keep" ]] && echo "==> batches kept in $work"
  exit 1
fi
echo "==> ax-verify-fuzz: 0 RED"
