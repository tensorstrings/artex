#!/usr/bin/env bash
# The MODEL ORACLE GATE (ADR-0164 step 3): the native model checker (lib/std/mc.ax) is judged
# against Quint.
#
# The corpus is compiler/selfhost/tests/model/: each machine is written twice, `X.ax` (Artex,
# checked natively; its main() prints `mc_emit` lines) and `X.qnt` (a hand-written Quint module
# `X` with the same state variables, actions and invariants). For every property the native
# checker reports, this script asks Quint's simulator (the offline `quint run`, typescript
# backend; `quint verify` needs Apalache and is not used) and, for every native VIOLATED, REPLAYS
# the native counterexample against the Quint model: the first state must be a Quint initial
# state, each step must be a Quint transition (observed by sampling the one-step successors of
# the previous state), and the last state must break the Quint invariant.
#
#   RED (exit 1)   native HOLDS but Quint's simulation finds a violation; or the native trace does
#                  not replay in the Quint model (a step Quint cannot take, a non-initial first
#                  state, or a last state Quint does not call a violation) — the checker, the
#                  Artex machine or its Quint twin is wrong.
#   agree          native HOLDS and Quint's simulation finds no violation (simulation can only
#                  fail to contradict an exhaustive HOLDS); or native VIOLATED and the trace
#                  replays (Quint confirms a concrete counterexample, whether or not its own
#                  random simulation also hit one).
#   suspect        native VIOLATED, the replay passes, but Quint's simulation found none within
#                  its samples (listed; the replay is the stronger evidence — not red).
#   worklist       native BOUND (not exhausted) and Quint finds a violation — the native search
#                  should go deeper.
#   native-only    a property with no Quint twin (liveness: Quint's simulator checks state
#                  invariants only).
#
# The native deadlock check is compared with the Quint invariant `deadlock_free` (the
# disjunction of the action guards, written by hand in each twin).
#
# Skips LOUDLY with exit 0 when quint is not found. Sequential: one process at a time, native runs
# under a 6 GB cap and a timeout, quint runs under a timeout and a 4 GB node heap. Never lets
# quint pick its default (rust) backend — that one downloads an evaluator on first use.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
quint="${AX_QUINT:-}"
if [[ -z "$quint" ]]; then
  if command -v quint >/dev/null 2>&1; then quint="$(command -v quint)"
  elif [[ -x "$HOME/.local/bin/quint" ]]; then quint="$HOME/.local/bin/quint"
  fi
fi
if [[ -z "$quint" ]]; then
  echo "==> ax-model-oracle: SKIPPED — quint is not installed (the model oracle gate needs it)"
  exit 0
fi
ax="${AX_ORACLE_AX:-$root/scripts/ax}"
samples="${AX_MODEL_SAMPLES:-2000}"
export NODE_OPTIONS="${NODE_OPTIONS:---max-old-space-size=4096}"
work="$(mktemp -d "${TMPDIR:-/tmp}/ax-model-oracle.XXXXXX")"
trap 'rm -rf "$work"' EXIT

files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
  shopt -s nullglob
  files=("$root"/compiler/selfhost/tests/model/*.ax)
fi
if [[ ${#files[@]} -eq 0 ]]; then
  echo "==> ax-model-oracle: no corpus files"
  exit 1
fi

qrun() { timeout 300 "$quint" run --backend typescript --seed 0x2a "$@" 2>&1; }

# cover.py DIR: every state of every ITF trace in DIR must be a line of DIR/native.txt, both read
# as `name=value;..` with values normalized the way the Artex twins render them (ints bare,
# bools true/false, strings double-quoted, lists `[a, b]`).
cat > "$work/cover.py" <<'PY'
import glob, json, os, sys
d = sys.argv[1]
def norm(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, int): return str(v)
    if isinstance(v, str): return '"' + v + '"'
    if isinstance(v, dict) and "#bigint" in v: return str(int(v["#bigint"]))
    if isinstance(v, list): return "[" + ", ".join(norm(x) for x in v) + "]"
    raise SystemExit("unsupported ITF value " + json.dumps(v))
def parse(line):
    out = {}
    for kv in line.strip().split(";"):
        k, _, v = kv.partition("=")
        out[k] = v
    return tuple(sorted(out.items()))
native = {parse(l) for l in open(os.path.join(d, "native.txt")) if l.strip()}
seen = set(); ntr = 0
for f in sorted(glob.glob(os.path.join(d, "t_*.itf.json"))):
    ntr += 1
    for st in json.load(open(f))["states"]:
        seen.add(tuple(sorted((k, norm(v)) for k, v in st.items() if k != "#meta")))
missing = seen - native
if missing:
    print("Quint reaches %d state(s) the exhausted native search never generated, e.g. %s" % (len(missing), ";".join("%s=%s" % kv for kv in sorted(missing)[0])))
    sys.exit(1)
if len(seen) == len(native):
    print("Quint's simulation (%d traces) reached exactly the %d native states (the sets are equal)" % (ntr, len(native)))
else:
    print("all %d distinct state(s) Quint's simulation reached (%d traces) are among the %d native states" % (len(seen), ntr, len(native)))
PY

red=0; failed=0; agree=0; suspect=0; work_n=0; nonly=0; total=0; replayed=0
lines=""
for f in "${files[@]}"; do
  rel="${f#"$root"/}"
  stem="$(basename "$f" .ax)"
  qnt="${f%.ax}.qnt"
  if [[ ! -f "$qnt" ]]; then
    echo "==> FAIL: $rel has no Quint twin ${qnt#"$root"/}"
    failed=$((failed + 1)); continue
  fi
  # build in the scratch dir (`ax run` leaves the exe and .ll next to its source); a corpus
  # machine imports only std modules, which resolve from anywhere.
  mkdir -p "$work/bin"; cp "$f" "$work/bin/$stem.ax"
  out=$( ( ulimit -v 6000000 2>/dev/null; timeout 120 "$ax" run "$work/bin/$stem.ax" ) 2>&1 )
  rc=$?
  if [[ $rc -ne 0 ]] || ! grep -q $'^mc\t' <<<"$out"; then
    echo "==> FAIL: ax run $rel exited $rc"
    echo "$out" | tail -5
    failed=$((failed + 1)); continue
  fi
  if ! qtc=$(timeout 300 "$quint" typecheck "$qnt" 2>&1); then
    echo "==> FAIL: quint typecheck ${qnt#"$root"/}"
    echo "$qtc" | tail -5
    failed=$((failed + 1)); continue
  fi
  # COVERAGE: when the native search exhausted the state space (a `graph` line with an empty
  # bound), every state Quint's simulation reaches must be one of the native states — a state
  # Quint reaches that the native search never generated means the native search under-explored
  # (a false HOLDS waiting to happen) or the twins differ. RED either way.
  gline=$(grep $'^graph\t' <<<"$out" | head -1)
  gbound=$(cut -f3 <<<"$gline")
  if [[ -n "$gline" && -z "$gbound" ]] && command -v python3 >/dev/null 2>&1; then
    gdepth=$(awk -F'\t' '$1 == "mc" { print $5; exit }' <<<"$out")
    csteps=$(( gdepth * 2 > 20 ? gdepth * 2 : 20 ))
    cdir="$work/itf_$stem"; mkdir -p "$cdir"
    grep $'^state\t' <<<"$out" | cut -f2 > "$cdir/native.txt"
    cov=$(qrun --main "$stem" --no-invariant --max-samples 300 --n-traces 300 --max-steps "$csteps" --verbosity 0 --out-itf "$cdir/t_{seq}.itf.json" "$qnt")
    if [[ $? -ne 0 ]]; then
      echo "==> FAIL: quint coverage run $stem"; echo "$cov" | tail -5
      failed=$((failed + 1)); continue
    fi
    covr=$(python3 -I "$work/cover.py" "$cdir")
    if [[ $? -ne 0 ]]; then
      red=$((red + 1)); lines+="  RED        $stem: coverage — $covr"$'\n'
    else
      agree=$((agree + 1)); total=$((total + 1)); lines+="  agree      $stem: coverage — $covr"$'\n'
    fi
  fi
  while IFS=$'\t' read -r tag prop verdict nstates depth loop_at reason; do
    [[ "$tag" == "mc" ]] || continue
    total=$((total + 1))
    key="$stem: $prop"
    qinv="$prop"; [[ "$prop" == "deadlock" ]] && qinv="deadlock_free"
    if ! grep -Eq "^[[:space:]]*val[[:space:]]+${qinv}[[:space:]]*=" "$qnt"; then
      nonly=$((nonly + 1)); lines+="  native-only $key — native $verdict; no Quint invariant \`$qinv\` (liveness: not checkable by the simulator)"$'\n'
      continue
    fi
    steps=$(( depth * 2 > 20 ? depth * 2 : 20 ))
    sim=$(qrun --main "$stem" --invariant "$qinv" --max-samples "$samples" --max-steps "$steps" --verbosity 2 "$qnt")
    src=$?
    if [[ $src -eq 0 ]]; then qv="none"
    elif grep -q "\[violation\]" <<<"$sim"; then qv="violation"
    else
      echo "==> FAIL: quint run $stem --invariant $qinv"; echo "$sim" | tail -5
      failed=$((failed + 1)); continue
    fi
    if [[ "$verdict" == "HOLDS" ]]; then
      if [[ "$qv" == "violation" ]]; then
        red=$((red + 1)); lines+="  RED        $key — native HOLDS ($nstates states, exhausted), Quint's simulation finds a violation"$'\n'
        lines+="$(grep -A40 'An example execution' <<<"$sim" | sed 's/^/             /')"$'\n'
      else
        agree=$((agree + 1)); lines+="  agree      $key — native HOLDS ($nstates states, exhausted); Quint: no violation in $samples runs of <= $steps steps"$'\n'
      fi
    elif [[ "$verdict" == "BOUND" ]]; then
      if [[ "$qv" == "violation" ]]; then
        work_n=$((work_n + 1)); lines+="  worklist   $key — native BOUND ($reason), Quint finds a violation"$'\n'
      else
        agree=$((agree + 1)); lines+="  agree      $key — native BOUND ($reason, never a proof); Quint: no violation"$'\n'
      fi
    else
      # VIOLATED: replay the native trace in a copy of the Quint module.
      mapfile -t tr < <(awk -F'\t' -v p="$prop" '$1 == "trace" && $2 == p { print $4 }' <<<"$out")
      n=${#tr[@]}
      rq="$work/$stem.qnt"
      last=$(grep -n '^}' "$qnt" | tail -1 | cut -d: -f1)
      head -n $((last - 1)) "$qnt" > "$rq"
      {
        echo "  var mc_k: int"
        echo "  action mc_init = all { init, mc_k' = 0 }"
        echo "  action mc_step = all { step, mc_k' = mc_k + 1 }"
        for ((i = 0; i < n; i++)); do
          asg=""; eqs=""
          IFS=';' read -ra kv <<<"${tr[$i]}"
          for p in "${kv[@]}"; do
            v="${p%%=*}"; val="${p#*=}"
            asg+="$v' = $val, "; eqs+="$v == $val, "
          done
          echo "  action mc_at_$i = all { ${asg}mc_k' = 0 }"
          echo "  val mc_is_$i = and { ${eqs%, } }"
          echo "  val mc_go_$i = mc_k == 1 and mc_is_$i"
        done
        echo "}"
      } >> "$rq"
      why=""
      r0=$(qrun --main "$stem" --init mc_init --step mc_step --max-steps 0 --max-samples 200 --no-invariant --observation mc_is_0 --verbosity 1 "$rq") || why="state 0 is not a Quint initial state"
      if [[ -z "$why" ]]; then
        for ((i = 0; i + 1 < n; i++)); do
          rs=$(qrun --main "$stem" --init "mc_at_$i" --step mc_step --max-steps 1 --max-samples 200 --no-invariant --observation "mc_go_$((i + 1))" --verbosity 1 "$rq") || { why="step $i -> $((i + 1)) is not a Quint transition (not observed in 200 samples)"; break; }
        done
      fi
      if [[ -z "$why" ]]; then
        rl=$(qrun --main "$stem" --init "mc_at_$((n - 1))" --step mc_step --max-steps 0 --max-samples 1 --invariant "$qinv" --verbosity 1 "$rq")
        if [[ $? -eq 0 ]]; then why="the last state satisfies Quint's \`$qinv\`"; fi
      fi
      if [[ -n "$why" ]]; then
        red=$((red + 1)); lines+="  RED        $key — native VIOLATED at depth $((n - 1)), the trace does not replay in Quint: $why"$'\n'
      else
        replayed=$((replayed + 1))
        if [[ "$qv" == "violation" ]]; then
          agree=$((agree + 1)); lines+="  agree      $key — native VIOLATED at depth $((n - 1)); trace replays in Quint; Quint's simulation also finds a violation"$'\n'
        else
          suspect=$((suspect + 1)); lines+="  suspect    $key — native VIOLATED at depth $((n - 1)); trace replays in Quint, but Quint's simulation missed it in $samples runs"$'\n'
        fi
      fi
    fi
  done <<<"$out"
done

printf '%s' "$lines"
echo "==> ax-model-oracle: ${#files[@]} machine(s), $total propert(ies): $agree agree, $red RED, $suspect suspect, $work_n worklist, $nonly native-only; $replayed native counterexample(s) replayed in Quint"
if [[ $red -gt 0 ]]; then echo "==> FAIL: ax-model-oracle — the native checker and Quint disagree on $red propert(ies)"; fi
if [[ $failed -gt 0 ]]; then echo "==> FAIL: ax-model-oracle — $failed machine/propert(ies) could not be run"; fi
if [[ $red -gt 0 || $failed -gt 0 ]]; then exit 1; fi
exit 0
