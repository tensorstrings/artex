#!/usr/bin/env bash
# Gate: run every Artex-native test unit (selfhost/tests/*_tests.ax) via `axc test` (artex-m24g,
# ADR-0097). FULL ARTEX — the self-host suite driven by the native compiler, no Rust/cargo/eval_fn.
# Each unit's `test_*` fns run through the interpreter; a failed check makes `axc test` exit nonzero.
# `prelude.ax` is the shared support module (chk/chk_i/…), not a runnable unit — the *_tests.ax glob
# excludes it.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/scripts/native-host.sh" || exit 2
default_jobs=8
if [[ "$AX_HOST" == darwin-arm64 ]]; then
  # Both this gate and ax-verify-fuzz require associative arrays. Re-exec before
  # launching any jobs: Apple's Bash 3.2 also lacks wait -n, defeating the cap.
  if (( BASH_VERSINFO[0] < 5 )); then
    for candidate in "$(type -P bash)" /opt/homebrew/bin/bash /opt/homebrew/opt/bash/bin/bash; do
      if [[ -x "$candidate" ]] && "$candidate" -c '(( BASH_VERSINFO[0] >= 5 ))'; then
        exec "$candidate" "$root/scripts/ax-test.sh" "$@"
      fi
    done
    echo "ax-test: macOS requires Bash 5+ (brew install bash)" >&2
    exit 2
  fi
  export PATH="$(dirname "$BASH"):$PATH"
  # Exercise the native CBLAS bridge with the platform library.
  export AX_BLAS_LIB="${AX_BLAS_LIB:-/System/Library/Frameworks/Accelerate.framework/Accelerate}"
  default_jobs=1
  ulimit -Ss "$(ulimit -Hs)" || exit 2
fi
# One job per 3 GB on a small machine: a unit's largest process peaks below 2 GB (artex-9dz), but
# eight at once shut down GitHub's 16 GB runner (artex-au7).
if [[ "$AX_HOST" == darwin-arm64 ]]; then mem_gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
else mem_gb=$(( $(awk '/^MemTotal:/ {print $2}' /proc/meminfo) / 1048576 )); fi
if (( mem_gb < 64 )); then
  cap=$(( mem_gb / 3 )); cpus="$(getconf _NPROCESSORS_ONLN)"
  if (( cpus < cap )); then cap="$cpus"; fi
  if (( cap < 1 )); then cap=1; fi
  if (( cap < default_jobs )); then default_jobs="$cap"; fi
fi
J="${AX_TEST_J:-$default_jobs}"
if [[ ! "$J" =~ ^[1-9][0-9]*$ ]]; then
  echo "ax-test: AX_TEST_J must be a positive integer" >&2
  exit 2
fi
echo "ax-test: $J job(s), ${mem_gb} GB of memory"
axcbin="$root/compiler/target/native/axc"
if [[ ! -x "$axcbin" ]]; then
  echo "ax-test: missing native compiler; run scripts/rebuild-native.sh first" >&2
  exit 2
fi
# the fmt guarantee sweep below uses repo-root-relative paths (ADR-0114) — run from the root.
cd "$root" || exit 2
work="$(mktemp -d)" || exit 2
trap 'rm -rf "$work"' EXIT
# LSP tests invoke timeout through system(), so a shell alias isn't sufficient.
if ! type -P timeout >/dev/null; then
  gtimeout="$(type -P gtimeout || true)"
  if [[ "$AX_HOST" == darwin-arm64 && -z "$gtimeout" ]]; then
    gtimeout=/opt/homebrew/bin/gtimeout
  fi
  if [[ ! -x "$gtimeout" ]]; then
    echo "ax-test: timeout or gtimeout required (on macOS: brew install coreutils)" >&2
    exit 2
  fi
  mkdir "$work/bin" && ln -s "$gtimeout" "$work/bin/timeout" || exit 2
  export PATH="$work/bin:$PATH"
fi
if [[ "$AX_HOST" == darwin-arm64 ]]; then
  echo "ax-test: Darwin lacks ulimit -v; running up to $J job(s) without a virtual memory cap" >&2
fi
cap_vmem() {
  if [[ "$AX_HOST" != darwin-arm64 ]]; then ulimit -v "$1" 2>/dev/null; fi
}
fail=0

shopt -s nullglob
units=("$root"/compiler/selfhost/tests/*_tests.ax)
if [[ ${#units[@]} -eq 0 ]]; then
  echo "ax-test: no test units found (compiler/selfhost/tests/*_tests.ax)"
  exit 1
fi

# The unit sweep runs under the AX_GC=0 batch hatch (ADR-0119): several units interpret
# wholesale (their error-pin tests fail the lenient front end), and the collector's
# per-allocation tracking cost on those batch loads is not worth paying per gate run
# (artex-zyqi is the tracking-cost cut). The former ~96GB time bomb (loop_tests' 1M
# flatness tests interpreting) was defused by splitting them into loopflat_tests.ax,
# which passes the native front end and runs the tier the claim is about. The default-on
# collector is still exercised every gate run: the loopdyn dynamic-tier smoke below, the
# AX_GC_SMOKE section, and rebuild-native.sh's gen3-under-AX_GC=1 fixpoint stage.
# ── ADR-0144 G2 (artex-cws5): the unit sweep runs in PARALLEL, memory- and race-aware. ──
# The native `axc test` path is per-unit isolated already: it writes <unit>__ntest.{ax,ll}
# + the exe NEXT TO the (unique) unit source (llvm.ax::axc_test), and only reads the runtime pieces
# built beside axc (rt_built) — so pure units parallelize freely, never a corrupt link. The HAZARD is shared
# FIXED-NAME /tmp state: ONLY a unit that reaches write_file/system (or the jit /tmp cache) can
# create it, and those names are HARDCODED in the test files (they do NOT honor TMPDIR: the
# diag/overlay/lsp fixtures; the compiler's own scratch is private, listops.ax priv_dir), so such units run in a SERIAL
# CLASS after the parallel batch. (native_run in dynarith/polydata is only a test-NAME suffix, not
# a builtin call; smt/eps/verifybare only pin strings — no z3/gappa subprocess — so all three are
# pure.) Post-L1 the biggest unit peaks ~7.8GB (ad_tests); at AX_TEST_J=8 worst-case concurrent RSS
# ~62GB « the 122GB machine, each job under the standing 26GB per-process vmem cap. Override AX_TEST_J.
resdir="$work/results"
mkdir "$resdir" || exit 2
# the serial class — every unit that writes shared /tmp state (write_file/system) or drives the jit
# /tmp cache; their fixed /tmp names race under concurrency (readn_poll_tests is fifo-timing-sensitive). NAMED so the set
# is auditable — everything else is pure and parallelizes.
serial_set=" diag_tests overlay_tests lsp_tests lspdiag_tests readn_poll_tests libunit_tests jit_tests jit_tier_tests std_io_tests "

# ── test bundles (artex-j5k3) ── the units that import the compiler share one program per group, so the
# suite compiles the compiler twice and not seventy times. The per-unit logs and codes are as before. A
# bundle that does not build is a failure, and its units then run alone.
declare -A bundle_of=() bundle_units=()
bundle_names=()
while IFS=$'\t' read -r -a row; do
  bundle_names+=("${row[0]}"); bundle_units["${row[0]}"]="${row[*]:1}"
  for b in "${row[@]:1}"; do bundle_of["$b"]="${row[0]}"; done
done < <(python3 "$root/scripts/ax-test-bundle.py" plan || echo "plan-failed")
if [[ ${#bundle_names[@]} -eq 0 || "${bundle_names[-1]}" == plan-failed ]]; then
  echo "==> FAIL: scripts/ax-test-bundle.py plan"; exit 1
fi
trap 'rm -rf "$work"; rm -f "$root"/compiler/selfhost/tests/bundle_*__ntest*' EXIT
run_bundle() {
  local g="$1" t b us
  read -r -a us <<< "${bundle_units[$g]}"
  t="$(mktemp -d "$work/bundle.XXXXXX")" || return 2
  ( cap_vmem 27262976; export TMPDIR="$t" AX_JIT_DIR="$t" AX_GC=0
    python3 "$root/scripts/ax-test-bundle.py" native "$resdir" "$g" "${us[@]}" ) > "$resdir/bundle.$g.log" 2>&1
  echo $? > "$resdir/bundle.$g.rc"
  rm -rf "$t"
}

# run ONE unit: isolate its TMPDIR/AX_JIT_DIR, cap vmem, buffer ALL output to a per-unit log, and
# record the exit code. LOUD contract preserved: the "==> ax test <u>" header is written BEFORE the
# run (so a SILENT vmem-kill/segfault is still attributed), and a nonzero exit writes the named FAIL
# line — the buffered log is replayed intact below (artex-1fn5's silent-fail lesson).
run_unit() {
  local f="$1" base t
  base="$(basename "$f")"
  t="$(mktemp -d "$work/unit.XXXXXX")" || return 2
  {
    echo "==> ax test $base"
    ( cap_vmem 27262976; export TMPDIR="$t" AX_JIT_DIR="$t" AX_GC=0; "$root/scripts/ax" test "$f" )
    local rc=$?
    if [[ $rc -ne 0 ]]; then
      echo "==> FAIL: ax test $base exited nonzero (possibly with no output — memory-kill or compile crash; see artex-1fn5)"
    fi
    echo "$rc" > "$resdir/$base.rc"
  } > "$resdir/$base.log" 2>&1
  rm -rf "$t"
}

parallel_units=(); serial_units=()
for f in "${units[@]}"; do
  b="$(basename "$f" .ax)"
  if [[ ${bundle_of[$b]+x} ]]; then :
  elif [[ "$serial_set" == *" ${b} "* ]]; then serial_units+=("$f"); else parallel_units+=("$f"); fi
done

# the interpreter's half of a bundled unit (the difftier gate below compares the two): a few units at a time,
# beside the native half, since a bundle never falls back to the interpreter. Group `second` waits for the
# native half: its units write files with fixed names.
dt_quar="$root/compiler/selfhost/tests/difftier_quarantine.txt"
declare -A dt_qref=() dt_qwhy=() dt_qseen=()
if [[ -f "$dt_quar" ]]; then
  while IFS=$'\t' read -r qu qb qw; do
    [[ -z "$qu" || "${qu:0:1}" == "#" ]] && continue
    dt_qref["$qu"]="$qb"; dt_qwhy["$qu"]="$qw"
  done < "$dt_quar"
fi
dt_shard() {   # <name> <unit>..
  local name="$1" t; shift
  t="$(mktemp -d "$work/interp.XXXXXX")" || return 2
  { ( ulimit -Ss "$(ulimit -Hs)" 2>/dev/null; cap_vmem 27262976
      export TMPDIR="$t" AX_JIT_DIR="$t" AX_GC=1 AX_STD_DIR="$root/lib/std" AX_RT_CACHE="$root/compiler/target/native"
      python3 "$root/scripts/ax-test-bundle.py" interp "$resdir" "$name" "$@" ); } > "$resdir/shard.$name.log" 2>&1
  rm -rf "$t"
}
dt_skips() { [[ "${AX_DIFFTIER_FULL:-0}" != 1 && "${dt_qwhy[$1]:-}" == interp-timeout* ]]; }
pool() {   # run a command beside the others, at most $J at once
  "$@" &
  running=$((running + 1))
  if [[ $running -ge $J ]]; then wait -n; running=$((running - 1)); fi
}
start_shards() {   # <group>
  local g="$1" b n i us=()
  for b in ${bundle_units[$g]}; do if ! dt_skips "$b"; then us+=("$b"); fi; done
  n=$(( (${#us[@]} + 3) / 4 ))
  for ((i = 0; i < n; i++)); do
    local part=() k
    for ((k = i; k < ${#us[@]}; k += n)); do part+=("${us[$k]}"); done
    pool dt_shard "${g}_$i" "${part[@]}"
  done
}

unit_part() (
fail=0
# the parallel batch — a `wait -n` counting semaphore caps concurrency at $J (AX_TEST_J=1 => fully
# serial through the SAME isolated path, the correctness reference).
running=0
for g in "${bundle_names[@]}"; do pool run_bundle "$g"; done
for g in "${bundle_names[@]}"; do if [[ "$g" != second ]]; then start_shards "$g"; fi; done
for f in "${parallel_units[@]}"; do pool run_unit "$f"; done
wait
# the serial class — one at a time, AFTER the pool has drained (no concurrency with anything).
for f in "${serial_units[@]}"; do run_unit "$f"; done
for g in "${bundle_names[@]}"; do
  cat "$resdir/bundle.$g.log"
  rc="$(cat "$resdir/bundle.$g.rc" 2>/dev/null || echo 3)"
  if [[ "$rc" -ne 0 ]]; then fail=1; fi
  if [[ "$rc" -ne 0 && "$rc" -ne 1 ]]; then
    for b in ${bundle_units[$g]}; do run_unit "$root/compiler/selfhost/tests/$b.ax"; unset "bundle_of[$b]"; done
  fi
done

# replay every unit's buffered output IN ORDER (deterministic + diffable) and aggregate the verdict.
for f in "${units[@]}"; do
  base="$(basename "$f")"
  cat "$resdir/$base.log"
  rc="$(cat "$resdir/$base.rc" 2>/dev/null || echo 1)"
  if [[ "$rc" -ne 0 ]]; then fail=1; fi
done

# ── the DIFFERENTIAL TWO-TIER gate (artex-bxnr.1; ADR-0152) ──────────────────────────────────
# The gradient thesis enforced structurally: every checked test unit must answer IDENTICALLY on
# both tiers, or the suite is red. REUSE, don't re-run: the pool above already buffered each
# unit's NATIVE output ($base.log) + exit code ($base.rc); this arm runs the INTERP tier fresh
# (`axc interp-test`, the same pure parse+eval entry the demotion fallback uses, under the
# ADR-0119 GC-armed env) and diffs the pair. Diffability is BY DESIGN (ADR-0152): PASS/FAIL
# lines + the `N passed, M failed` summary are format-identical across tiers and both iterate
# the shared ftable order. Normalization strips the pool's `==>` banners, `note:` tier-demotion
# lines, and clang `warning:` leakage; the remainder compares BYTE-WISE plus the exit-code pair.
# A unit whose pool log carries a demotion `note:` already ran interp on the native side —
# no diff signal, counted covered-by-construction. Known divergences live in the QUARANTINE
# RATCHET (tests/difftier_quarantine.txt, `unit<TAB>bead-ref<TAB>reason`): quarantined ALWAYS
# means beaded, never silent, and the ratchet runs BOTH ways — a non-quarantined divergence is
# RED, and a quarantined unit that comes back clean (or loses its diff signal) is RED until its
# line is removed; the list can only burn down. A per-unit interp timeout (300s) IS a divergence
# (no silent skip; quarantine reason `interp-timeout`). Permanent in CI, like the fuzz gates.
# THE SCOPE KNOB (ADR-0152 §1 — the arm may take a knob but may not become opt-in): quarantine
# entries whose reason field STARTS WITH `interp-timeout` are SKIPPED by default — each such
# interp run would burn the full 300s cap re-proving a divergence already known and beaded
# (~25 wall-minutes of the arm at the census). They are counted and reported as
# quarantined-skipped and marked seen, so the stale-entry red does not fire for them.
# Consequence: the clean-return ratchet for timeout-family entries fires only under
# AX_DIFFTIER_FULL=1 (the opt-UP pass that runs EVERY quarantined unit) or when the line is
# removed. Every non-timeout entry, and the whole red/clean machinery, runs unconditionally.
dt_norm() { grep -v -e '^==>' -e '^note: ' -e '^warning:' -e ' warning generated\.$' -e ' warnings generated\.$' "$1" || true; }
dt_interp() {   # one unit's interp-tier run: isolated TMPDIR, capped, timed, buffered
  local f="$1" base t t0 rc
  base="$(basename "$f")"
  t="$(mktemp -d "$work/interp.XXXXXX")" || return 2
  t0="$(date +%s)"
  # the brace redirect swallows the SHELL's job-kill notice ("Segmentation fault ...") — the
  # child's own output + rc are captured intact; a signal death is still visible as irc 139.
  { ( ulimit -Ss "$(ulimit -Hs)" 2>/dev/null; cap_vmem 27262976
      export TMPDIR="$t" AX_JIT_DIR="$t" AX_GC=1 AX_STD_DIR="$root/lib/std" AX_RT_CACHE="$root/compiler/target/native"
      timeout 300 "$axcbin" interp-test "$f" ) > "$resdir/$base.ilog" 2>&1
    rc=$?; } 2>/dev/null
  echo "$rc" > "$resdir/$base.irc"
  echo "$(( $(date +%s) - t0 ))" > "$resdir/$base.isec"
  rm -rf "$t"
}
dt_start="$(date +%s)"
dt_diff_par=(); dt_diff_ser=(); dt_covered=(); dt_skipped=(); dt_all=()
for f in "${units[@]}"; do
  base="$(basename "$f")"; b="${base%.ax}"
  if grep -q '^note: ' "$resdir/$base.log" 2>/dev/null; then dt_covered+=("$b")
  elif dt_skips "$b"; then
    dt_skipped+=("$b"); dt_qseen["$b"]=1   # the scope knob: known-timeout family, beaded — skip
  else
    dt_all+=("$f")
    if [[ ${bundle_of[$b]+x} ]]; then :          # start_shards ran it
    elif [[ "$serial_set" == *" ${b} "* ]]; then dt_diff_ser+=("$f")
    else dt_diff_par+=("$f"); fi
  fi
done
running=0
if [[ -n "${bundle_units[second]:-}" ]]; then start_shards second; fi
for f in "${dt_diff_par[@]}"; do
  pool dt_interp "$f"
done
wait
for f in "${dt_diff_ser[@]}"; do dt_interp "$f"; done
dt_clean=0; dt_qdiv=0; dt_red=0; dt_qflaky=0; dt_maxsec=0
for f in "${dt_all[@]}"; do
  base="$(basename "$f")"; stem="${base%.ax}"
  if [[ ! -s "$resdir/$base.irc" || ! -f "$resdir/$base.ilog" ]]; then
    echo "==> FAIL: difftier — missing interpreter result for $stem"
    dt_red=$((dt_red + 1)); fail=1
    continue
  fi
  nrc="$(cat "$resdir/$base.rc" 2>/dev/null || echo 1)"
  irc="$(cat "$resdir/$base.irc" 2>/dev/null || echo 1)"
  isec="$(cat "$resdir/$base.isec" 2>/dev/null || echo 0)"
  if [[ "$isec" -gt "$dt_maxsec" ]]; then dt_maxsec="$isec"; fi
  # the FLAKY class (ADR-0152 knob 2): a quarantine reason starting `flaky:` means the unit's
  # divergence is NONDETERMINISTIC (e.g. the ezm0-family GC/loader interaction) — the diff runs
  # and is reported, but NEITHER outcome is red (a clean pass would flap CI 4-in-5). Burns down
  # ONLY by line removal, when the named root bead closes. Flaky ALWAYS carries a bead ref.
  if [[ "${dt_qwhy[$stem]:-}" == flaky:* ]]; then
    dt_qseen["$stem"]=1
    if [[ "$nrc" == "$irc" ]] && diff -q <(dt_norm "$resdir/$base.log") <(dt_norm "$resdir/$base.ilog") >/dev/null 2>&1; then
      echo "    difftier quarantined-flaky (clean this run): $stem — ${dt_qref[$stem]}: ${dt_qwhy[$stem]}"
    else
      echo "    difftier quarantined-flaky (divergent this run): $stem — ${dt_qref[$stem]}: ${dt_qwhy[$stem]} (native rc=$nrc, interp rc=$irc)"
    fi
    dt_qflaky=$((dt_qflaky + 1))
    continue
  fi
  if [[ "$nrc" == "$irc" ]] && diff -q <(dt_norm "$resdir/$base.log") <(dt_norm "$resdir/$base.ilog") >/dev/null 2>&1; then
    # Only the BLAS call is quarantined. When both tiers explicitly skipped
    # that optional call, their agreement says nothing about call_sgemm.
    if [[ "$stem" == std_mat_tests && "${dt_qref[$stem]:-}" == artex-bxnr.8 && "$nrc" == 0 ]] &&
       grep -q '^  skip: libopenblas.so.0 absent' "$resdir/$base.log"; then
      dt_qseen["$stem"]=1
      dt_clean=$((dt_clean + 1))
      echo "    difftier: std_mat_tests agreed; optional BLAS unavailable (artex-bxnr.8)"
    elif [[ ${dt_qref[$stem]+x} ]]; then
      dt_qseen["$stem"]=1
      echo "==> FAIL: difftier — $stem is quarantined (${dt_qref[$stem]}) but came back CLEAN: remove $stem from difftier_quarantine.txt (the ratchet only burns down)"
      dt_red=$((dt_red + 1)); fail=1
    else dt_clean=$((dt_clean + 1)); fi
  else
    if [[ ${dt_qref[$stem]+x} ]]; then
      dt_qseen["$stem"]=1
      echo "    difftier quarantined-divergent: $stem — ${dt_qref[$stem]}: ${dt_qwhy[$stem]} (native rc=$nrc, interp rc=$irc)"
      dt_qdiv=$((dt_qdiv + 1))
    else
      echo "==> FAIL: difftier — $stem DIVERGES across tiers (native rc=$nrc, interp rc=$irc) and is NOT quarantined (ADR-0152: quarantine it WITH a bead ref, or fix it):"
      diff <(dt_norm "$resdir/$base.log") <(dt_norm "$resdir/$base.ilog") 2>/dev/null | head -8 | sed 's/^/            /'
      dt_red=$((dt_red + 1)); fail=1
    fi
  fi
done
for qu in "${!dt_qref[@]}"; do
  if [[ ! ${dt_qseen[$qu]+x} ]]; then
    echo "==> FAIL: difftier — quarantine entry '$qu' has no diff signal (covered-by-construction or not a unit): remove it from difftier_quarantine.txt"
    dt_red=$((dt_red + 1)); fail=1
  fi
done
if [[ ${#dt_skipped[@]} -gt 0 ]]; then
  echo "    difftier quarantined-skipped (timeout family — AX_DIFFTIER_FULL=1 re-checks): ${dt_skipped[*]}"
fi
dt_n=${#dt_all[@]}
echo "==> ADR-0152 difftier gate: $dt_n units diffed — $dt_clean clean, ${#dt_covered[@]} covered-by-construction, $dt_qdiv quarantined-divergent, $dt_qflaky quarantined-flaky, ${#dt_skipped[@]} quarantined-skipped, $dt_red red; interp max ${dt_maxsec}s, arm $(( $(date +%s) - dt_start ))s"

rm -rf "$resdir"
echo "    (test units: $((SECONDS - part_start)) s)"
exit $fail
)

# ── the stages after the unit sweep (artex-j5k3) ─────────────────────────────────────────────
# `sweep fn item..` runs `fn item` for many small items, at most $J at once, and replays the output in
# order. `stage name` runs the function `st_name` beside other stages, at most half of $J at once, since
# some stages start jobs of their own; `stages_end` replays them in order. Each runs in a subshell with
# `fail=0`; a stage or an item that ends without a verdict is a failure.
sweep() {
  local fn="$1" d n=0 i running=0 item; shift
  d="$(mktemp -d "$work/sweep.XXXXXX")" || exit 2
  for item in "$@"; do
    n=$((n + 1))
    { ( fail=0; "$fn" "$item"; exit $fail ) > "$d/$n.log" 2>&1 && : > "$d/$n.ok"; } &
    running=$((running + 1))
    if [[ $running -ge $J ]]; then wait -n; running=$((running - 1)); fi
  done
  wait
  for ((i = 1; i <= n; i++)); do
    cat "$d/$i.log"
    if [[ ! -e "$d/$i.ok" ]]; then fail=1; sweep_bad=$((sweep_bad + 1)); fi
  done
  rm -rf "$d"
}
sweep_bad=0
stage_dir="$work/stages"; mkdir "$stage_dir" || exit 2
stage_names=(); stage_running=0; stage_max=$(( J / 2 > 0 ? J / 2 : 1 ))
stage() {
  local name="$1"
  stage_names+=("$name")
  if [[ $stage_running -ge $stage_max ]]; then wait -n; stage_running=$((stage_running - 1)); fi
  { ( fail=0; t0=$SECONDS; "st_$name"; echo "    ($name: $((SECONDS - t0)) s)"; exit $fail ) > "$stage_dir/$name.log" 2>&1 \
      && : > "$stage_dir/$name.ok"; } &
  stage_running=$((stage_running + 1))
}
stages_end() {
  local name
  wait
  for name in "${stage_names[@]}"; do
    cat "$stage_dir/$name.log"
    if [[ ! -e "$stage_dir/$name.ok" ]]; then echo "==> FAIL: stage $name"; fail=1; fi
  done
}

rest_part() (
fail=0
# Dynamic-tier collector smoke (ADR-0119): the interpreter tier collects BY DEFAULT now — run
# the known-leak unit (artex-8uye: 2.4GB RSS uncollected, ~30MB collected) under the default
# env, so the GC-armed interp child (`axc interp-test`, AX_GC=1) is exercised end to end and
# its results must be identical to the sweep's AX_GC=0 run above.
st_gc_smoke() {
echo "==> ax test loopdyn_tests.ax under the default-on collector (dynamic-tier smoke, ADR-0119)"
# a copy, since `ax test` writes files beside the unit and the unit part runs the same one
cp "$root/compiler/selfhost/tests/loopdyn_tests.ax" "$root/compiler/selfhost/tests/bundle_gc_smoke__ntest.ax"
if "$root/scripts/ax" test "$root/compiler/selfhost/tests/bundle_gc_smoke__ntest.ax" >/dev/null 2>&1; then
  echo "==> dynamic-tier GC smoke: collected interpreter run OK"
else
  echo "==> FAIL: loopdyn_tests under the default-on collector (ADR-0119 regression)"
  fail=1
fi
}

# The JIT inside an interpreted compiler: compiled code answers with an address there, which must not be
# taken for a value.
st_jit_on_eval() {
if AX_INTERP=eval AX_GC=1 AX_STD_DIR="$root/lib/std" AX_RT_CACHE="$root/compiler/target/native" \
    "$axcbin" interp-test "$root/compiler/selfhost/tests/jit_tier_tests.ax" >/dev/null 2>&1; then
  echo "==> jit_tier_tests on the reference evaluator OK"
else
  echo "==> FAIL: jit_tier_tests on the reference evaluator (AX_INTERP=eval axc interp-test)"
  fail=1
fi
}

# Examples sweep (ADR-0099 step 4): every shipped example must pass the NATIVE front end
# (`ax check` — parse + typecheck + grade-check). This replaces the retired Rust-host oracle
# harness (tests/ax_examples.rs); host-dialect files live in examples/history/, not here.
check_example() {
  local out
  if out="$(timeout 120 "$root/scripts/ax" check "$1" 2>&1)"; then :; else
    echo "==> FAIL: ax check $(basename "$1")"
    head -2 <<<"$out"
    fail=1
  fi
}
sweep check_example "$root"/compiler/examples/*.ax
echo "==> ax check examples: swept $(ls "$root"/compiler/examples/*.ax | wc -l) files"

# Tour sweep (artex-y0yw.13): every tour chapter is a RUNNABLE program whose main returns 0
# on success — `ax run` end to end, so the docs cannot rot. One file per process under the
# fmt sweep's vmem cap + timeout (the compile itself is the memory hog). Chapter 08 is the
# multi-file module chapter: its entry point is 08_modules/main.ax (shapes.ax is its library).
run_chapter() {
  local out rc
  out="$( cap_vmem 4194304; timeout 120 "$root/scripts/ax" run "$1" 2>&1 )"; rc=$?
  if [[ $rc -ne 0 ]]; then
    echo "==> FAIL: ax run ${1#"$root"/} (tour chapter exited $rc)"
    grep -v -i warning <<<"$out" | head -3
    fail=1
  fi
}
tour=("$root"/docs/tour/*.ax "$root"/docs/tour/08_modules/main.ax)
sweep run_chapter "${tour[@]}"
echo "==> ax run tour: swept ${#tour[@]} chapters"

# Examples RUN-sweep (artex-eqc5): `ax check` alone let a segfaulting example ship — nondet.ax's
# `+` on lists crashed natively and the suite never noticed. Every example with a `fn main` now
# RUNS natively, one file per process under the tour sweep's vmem cap + timeout, and its exit
# status is PINNED — a crash (segfault = 139, timeout = 124) or a changed result fails the gate.
# Update a pin only when an example's documented result deliberately changes. The no-main
# examples (elementwise / from_intent / refined) are library shapes; the check sweep above still
# covers them. `ax run` drops the exe + .ll next to the source (gitignored, like the tour's).
declare -A example_exit=(
  [autodiff_tensor]=0 [be_something_else]=163 [capability]=14 [closures]=17 [collections]=5 [control]=121
  [defect_grade]=4 [dependent_index]=40 [echo_server]=0 [effect_rows]=15 [effects]=13 [elaboration]=12
  [nursery]=42 [fold]=6 [graph_capture]=0 [io]=8 [linalg]=171 [nat_dims]=30 [native_scalar]=181 [nondet]=12 [notation]=92
  [ocap]=14 [option]=42 [quantum]=0 [scalar]=42 [slicing]=43 [string]=0 [tree]=6 [unified_laws]=0
)
run_example() {
  local name got
  name="$(basename "$1" .ax)"
  ( cap_vmem 4194304; timeout 120 "$root/scripts/ax" run "$1" >/dev/null 2>&1 )
  got=$?
  if [[ "$got" -ne "${example_exit[$name]}" ]]; then
    echo "==> FAIL: ax run compiler/examples/$name.ax (exit $got, pinned ${example_exit[$name]})"
    fail=1
  fi
}
pinned=()
for f in "$root"/compiler/examples/*.ax; do
  if [[ ${example_exit[$(basename "$f" .ax)]+x} ]]; then pinned+=("$f"); fi
done
sweep run_example "${pinned[@]}"
echo "==> ax run examples: swept ${#pinned[@]} pinned examples"

# Modules corpus pins (ADR-0122, artex-cr8r): case (c) — qualified coexistence — RUNS to 42
# through the native driver (the collision-only rewrite at unit assembly), and case (b) stays
# refused with the visibility reason (AX0007), proving the rewrite cannot bypass `pub`.
( cap_vmem 4194304; timeout 120 "$root/scripts/ax" run "$root/compiler/examples/modules/resolution_use.ax" >/dev/null 2>&1 )
if [[ $? -ne 42 ]]; then
  echo "==> FAIL: ax run compiler/examples/modules/resolution_use.ax (expected 42 — ADR-0122 coexistence)"
  fail=1
fi
priv_out=$( cap_vmem 4194304; timeout 120 "$root/scripts/ax" check "$root/compiler/examples/modules/private_access_use.ax" 2>&1 )
if [[ $? -eq 1 ]] && grep -q 'error\[AX0007\]' <<<"$priv_out"; then :; else
  echo "==> FAIL: ax check compiler/examples/modules/private_access_use.ax (expected AX0007 refusal)"
  fail=1
fi
echo "==> modules corpus: coexistence + visibility pins OK-checked"

# A replaying `with` inside a loop of a million iterations stays off the stack (artex-8b2y).
rl_tmp="$(mktemp -d "$work/replayloop.XXXXXX")" || exit 2
cp "$root/compiler/selfhost/tests/replayloop_probe.ax" "$rl_tmp/loop.ax"
if ( cap_vmem 8388608; timeout 120 "$root/scripts/ax" build "$rl_tmp/loop.ax" ) >/dev/null 2>&1 &&
   [[ "$( ulimit -Ss 8192; cap_vmem 8388608; timeout 120 "$rl_tmp/loop" 2>/dev/null )" == 999985 ]]; then
  echo "==> artex-8b2y: a replaying with in a 1M loop runs on an 8 MB stack"
else
  echo "==> FAIL: a replaying with in a loop overflows an 8 MB stack or gives a wrong value (artex-8b2y)"
  fail=1
fi
rm -rf "$rl_tmp"

# `ax run` gives the program the caller's stack limit, not the unlimited one of the compiler: an endless
# recursion ends with the message (artex-kzv3). `ax emit` names a syntax error and writes no IR.
es_tmp="$(mktemp -d "$work/endstack.XXXXXX")" || exit 2
printf 'fn f(n: i64) -> i64 { 1 + f(n + 1) }\nfn main() -> i64 { print(f(0))  0 }\n' > "$es_tmp/deep.ax"
printf 'fn main() -> i64 {\n    let i = 0\n    i = 1\n    0\n}\n' > "$es_tmp/syn.ax"
es_out=$( ulimit -Ss 8192; cap_vmem 8388608; timeout 120 "$root/scripts/ax" run "$es_tmp/deep.ax" 2>&1 ); es_rc=$?
es_syn=$( cap_vmem 8388608; timeout 120 "$root/scripts/ax" emit "$es_tmp/syn.ax" 2>&1 ); es_src=$?
if [[ $es_rc -eq 1 && "$es_out" == "error: the stack is full: the calls are nested too deeply" && $es_src -eq 1 && "$es_syn" == "error[AX0002]"* ]]; then
  echo "==> artex-kzv3: ax run keeps the caller's stack limit; ax emit refuses a syntax error"
else
  echo "==> FAIL: ax run without a stack limit ($es_rc), or ax emit of a syntax error ($es_src)"
  fail=1
fi
rm -rf "$es_tmp"

# `get` on a Str and a slice of a Dict end the program, with one text, position and exit code on every
# tier (ADR-0128, artex-p2eh.8). They used to print an error and go on with 0.
sl_tmp="$(mktemp -d)"; sl_fail=0
printf '%s\n' 'fn g(c: Dyn) -> Dyn { get(c, 0) }' 'fn main() -> i64 { print(g("abc"))  print("went on")  0 }' > "$sl_tmp/str.ax"
printf '%s\n' 'fn g(c: Dyn) -> Dyn { c[0:1] }' 'fn main() -> i64 { print(g(dict()))  print("went on")  0 }' > "$sl_tmp/dict.ax"
for sl in "str:get on Str: no index semantics" 'dict:expects `Str or List`, but the Dyn value is a Dict'; do
  for sl_t in native eval prep; do
    case $sl_t in
      native) sl_out=$( cd "$sl_tmp" && cap_vmem 8388608 && timeout 120 "$root/scripts/ax" run "${sl%%:*}.ax" 2>&1 ); sl_rc=$? ;;
      *) sl_out=$( cd "$sl_tmp" && cap_vmem 8388608 && AX_INTERP=$sl_t timeout 120 "$axcbin" interp-run "${sl%%:*}.ax" 2>&1 ); sl_rc=$? ;;
    esac
    if [[ $sl_rc != 1 || "$sl_out" != *"${sl#*:}"* || "$sl_out" != *".ax:1:23"* || "$sl_out" == *"went on"* ]]; then
      echo "==> FAIL: ${sl%%:*} on $sl_t must die named and positioned (ADR-0128; rc=$sl_rc): $sl_out"; fail=1; sl_fail=1
    fi
  done
done
rm -rf "$sl_tmp"
if [[ $sl_fail == 0 ]]; then echo "==> ADR-0128: get on a Str and a slice of a Dict die named on every tier"; fi

# The interpreter-tier runtime perform-death EXITS NONZERO (ADR-0134 M1, artex-1x3e): `x.norm(1)` on a Dyn that is no
# capability of an effect with `norm` is not visible to the check. It prints the loud death, and the PROCESS must fail.
# Without such an effect the call cannot work, and the check refuses it (ADR-0245).
px_tmp="$(mktemp -d "$work/perform.XXXXXX")" || exit 2
printf 'effect E { norm(k: i64) -> i64 }\nfn use_it(x: Dyn) -> i64 { x.norm(1) }\nfn main() -> i64 { use_it(7) }\n' > "$px_tmp/pdeath.ax"
printf 'fn use_it(x: Dyn) -> i64 { x.norm(1) }\nfn main() -> i64 { use_it(7) }\n' > "$px_tmp/pcheck.ax"
px_out=$( cap_vmem 8388608; timeout 300 "$axcbin" interp-run "$px_tmp/pdeath.ax" 2>&1 )
px_rc=$?
pc_out=$( cap_vmem 8388608; timeout 300 "$root/scripts/ax" check "$px_tmp/pcheck.ax" 2>&1 )
pc_rc=$?
rm -rf "$px_tmp"
if [[ $px_rc -eq 0 ]] || ! grep -q 'error: interpreter: directed perform' <<<"$px_out"; then
  echo "==> FAIL: the interp perform-death must print the loud error AND exit nonzero (artex-1x3e; got rc=$px_rc)"
  fail=1
fi
if [[ $pc_rc -eq 0 ]] || ! grep -q 'no method `norm` on a value of unknown type' <<<"$pc_out"; then
  echo "==> FAIL: a method that no type and no effect has must be refused (ADR-0245; got rc=$pc_rc)"
  fail=1
fi
echo "==> ADR-0134 M1: the interp perform-death exits nonzero (artex-1x3e)"

# The NURSERY laundered-handle death is LOUD (ADR-0143 N1, artex-z0ym): a nursery capability
# stashed in a list INSIDE its `with n = Crib { .. }` region and used AFTER the region closes
# must die named at the directed perform — the V3 frame-liveness discipline's second customer
# (the shared frame cell carries the region-close mark THROUGH capture; eval.ax:1308-1311).
# This is the escape pin behind examples/nursery.ax's doctrine; it runs on the dynamic tier
# (a post-close directed perform is not AOT-native) and, like ADR-0134 M1, must EXIT NONZERO.
nz_tmp="$(mktemp -d "$work/nursery.XXXXXX")" || exit 2
printf 'effect Nursery { spawn(f: Dyn) -> i64  wait(h: i64) -> i64 }\nhandler Crib for Nursery { spawn(f) => resume(f())  wait(h) => resume(h) }\nfn work() -> i64 { 40 }\nfn main() -> i64 {\n  let box = list()\n  let u = with n = Crib { push(box, n)  n.spawn(fn() => work()) }\n  let leaked = get(box, 0)\n  leaked.spawn(fn() => work())\n}\n' > "$nz_tmp/nursery_escape.ax"
nz_out=$( cap_vmem 8388608; timeout 300 "$root/scripts/ax" run "$nz_tmp/nursery_escape.ax" 2>&1 )
nz_rc=$?
rm -rf "$nz_tmp"
if [[ $nz_rc -eq 0 ]] || ! grep -q 'directed perform `.spawn(..)` on a capability of handler `Crib` after its region closed' <<<"$nz_out"; then
  echo "==> FAIL: the nursery laundered-handle death must name the closed region AND exit nonzero (artex-z0ym; got rc=$nz_rc)"
  fail=1
fi
echo "==> ADR-0143 N1: the nursery laundered-handle death is loud and exits nonzero (artex-z0ym)"

# A NONEXISTENT source file is a NAMED driver-entry refusal (artex-v6g3): `error: no such
# file: <path>`, exit 1, BEFORE lex/check — for every file-taking subcommand. Pre-fix,
# read_file's ""-for-absent let the empty unit reach the pipeline and `run`/`build` died
# with the unrelated artex-17n0 "main has no native form" message (it once cost a confused
# regression sweep when /tmp probes were wiped). Pin `run` and `check`; the gate is shared
# by all file-taking subcommands (llvm.ax::axc_src_arg).
nf_path="$work/ax_no_such_file.ax"
nf_out=$( timeout 60 "$root/scripts/ax" run "$nf_path" 2>&1 )
nf_rc=$?
if [[ $nf_rc -ne 1 ]] || ! grep -q "error: no such file: $nf_path" <<<"$nf_out"; then
  echo "==> FAIL: ax run on a missing file must name it and exit 1 (artex-v6g3; got rc=$nf_rc)"
  fail=1
fi
nf_out=$( timeout 60 "$root/scripts/ax" check "$nf_path" 2>&1 )
nf_rc=$?
if [[ $nf_rc -ne 1 ]] || ! grep -q "error: no such file: $nf_path" <<<"$nf_out"; then
  echo "==> FAIL: ax check on a missing file must name it and exit 1 (artex-v6g3; got rc=$nf_rc)"
  fail=1
fi
echo "==> artex-v6g3: the missing-file refusal is named and exits 1 (run + check)"

# An EMPTY src argument to a file-taking subcommand is a USAGE error, exit 1 (artex-kkz8). Pre-fix,
# `ax check` with NO file skipped the v6g3 existence gate (argv(2) empty, by design) and axc_check("")
# happily checked the empty unit — printing `ok`, exit 0. A typo'd shell variable ($SRC unset) thus
# yielded a GREEN check. Sweep the whole file-taking set (llvm.ax::axc_takes_file): each must print a
# usage line and exit 1 when handed no file.
# the wrapper-exposed file-taking set (scripts/ax routes these; emit-lib/emit-gc/emit-applib are
# axc-internal and rejected by the wrapper before axc sees them — axc_takes_file still covers them
# for the direct-axc callers).
kkz8_fail=0
for sub in check build run emit verify test doc spec; do
  eo=$( timeout 60 "$root/scripts/ax" "$sub" 2>&1 )
  erc=$?
  if [[ $erc -ne 1 ]] || ! grep -q "usage: axc $sub" <<<"$eo"; then
    echo "==> FAIL: ax $sub with NO file must print usage and exit 1 (artex-kkz8; got rc=$erc)"
    fail=1
    kkz8_fail=1
  fi
done
if [[ $kkz8_fail -eq 0 ]]; then
  echo "==> artex-kkz8: empty-src for a file-taking subcommand is a named usage refusal, exit 1 (full sweep)"
fi

# A DIRECTORY passed where a file is expected dies NAMED too (artex-kkz8 fold-in): open(2) succeeds on
# a dir, but read(2) answers EISDIR, so the empty source used to sail on and die downstream with the
# unrelated artex-17n0 refusal. file_probe's read-a-byte check catches it.
dir_out=$( timeout 60 "$root/scripts/ax" run "$root" 2>&1 )
dir_rc=$?
if [[ $dir_rc -ne 1 ]] || ! grep -q "error: not a readable file" <<<"$dir_out"; then
  echo "==> FAIL: ax run on a directory must name it and exit 1 (artex-kkz8; got rc=$dir_rc)"
  fail=1
else
  echo "==> artex-kkz8: a directory-for-a-file dies named (not-a-readable-file), exit 1"
fi

# A real file is UNAFFECTED by the hardened gate: effects.ax checks ok, and its `main` runs to 13.
if timeout 120 "$root/scripts/ax" check "$root/compiler/examples/effects.ax" >/dev/null 2>&1; then
  echo "==> artex-kkz8: a real file still checks clean (effects.ax)"
else
  echo "==> FAIL: ax check on a real file (effects.ax) regressed under the kkz8 gate"
  fail=1
fi

# `ax explain AXnnnn` (artex-a27q, ADR-0149 W2): a one-paragraph explanation of an error class, from
# the in-binary registry (llvm.ax::explain_text; ADR-0115's dg_code table). Pins the kkz8-style CLI
# surface: a couple of codes print a non-empty paragraph (exit 0), the bare-number form resolves, the
# unknown code is a NAMED refusal (exit 1), and no arg prints usage + the code list (exit 1). The text
# CONTENT is pinned in diag_tests.ax; this pins the driver wiring + exit codes.
xp_fail=0
xp_out=$( timeout 60 "$root/scripts/ax" explain AX0010 2>&1 ); xp_rc=$?
if [[ $xp_rc -ne 0 ]] || ! grep -q "performs" <<<"$xp_out"; then
  echo "==> FAIL: ax explain AX0010 must print its paragraph and exit 0 (artex-a27q; got rc=$xp_rc)"; fail=1; xp_fail=1
fi
xp_out=$( timeout 60 "$root/scripts/ax" explain AX0002 2>&1 ); xp_rc=$?
if [[ $xp_rc -ne 0 ]] || [[ -z "$xp_out" ]]; then
  echo "==> FAIL: ax explain AX0002 must print a non-empty paragraph and exit 0 (artex-a27q; got rc=$xp_rc)"; fail=1; xp_fail=1
fi
xp_out=$( timeout 60 "$root/scripts/ax" explain 10 2>&1 ); xp_rc=$?
if [[ $xp_rc -ne 0 ]] || ! grep -q "^AX0010:" <<<"$xp_out"; then
  echo "==> FAIL: ax explain 10 must resolve to AX0010 and exit 0 (artex-a27q; got rc=$xp_rc)"; fail=1; xp_fail=1
fi
xp_out=$( timeout 60 "$root/scripts/ax" explain AX9999 2>&1 ); xp_rc=$?
if [[ $xp_rc -ne 1 ]] || ! grep -q "unknown error code" <<<"$xp_out"; then
  echo "==> FAIL: ax explain AX9999 must name the refusal and exit 1 (artex-a27q; got rc=$xp_rc)"; fail=1; xp_fail=1
fi
xp_out=$( timeout 60 "$root/scripts/ax" explain 2>&1 ); xp_rc=$?
if [[ $xp_rc -ne 1 ]] || ! grep -q "usage: axc explain" <<<"$xp_out"; then
  echo "==> FAIL: ax explain with no arg must print usage + code list and exit 1 (artex-a27q; got rc=$xp_rc)"; fail=1; xp_fail=1
fi
if [[ $xp_fail -eq 0 ]]; then
  echo "==> artex-a27q: ax explain prints per-code paragraphs, resolves bare numbers, refuses unknowns, usages on no-arg"
fi

# fmt guarantee sweep (ADR-0114): idempotence + lex equality over the whole .ax corpus, ONE
# FILE PER PROCESS — the default runtime never frees (artex-8uye), so an in-process corpus
# sweep blows memory; per-file subprocesses under a vmem cap + timeout keep any regression
# from eating the machine. `axc fmt --verify` prints the violation and exits nonzero.
fmt_one() {
  if ( cap_vmem 4194304; timeout 120 "$root/scripts/ax" fmt --verify "$1" ); then :; else
    echo "==> FAIL: ax fmt --verify ${1#"$root"/}"
    fail=1
  fi
}
# the scratch file of a test run (<unit>__ntest.ax) is not part of the corpus, and may vanish.
fmt_files=()
for f in "$root"/compiler/selfhost/*.ax "$root"/compiler/selfhost/tests/*.ax \
         "$root"/compiler/selfhost/demos/*.ax "$root"/compiler/examples/*.ax \
         "$root"/compiler/examples/modules/*.ax "$root"/compiler/examples/packages/*/*.ax "$root"/lib/std/*.ax \
         "$root"/docs/tour/*.ax "$root"/docs/tour/08_modules/*.ax; do
  if [[ "$f" != *__ntest.ax ]]; then fmt_files+=("$f"); fi
done
sweep fmt_one "${fmt_files[@]}"
echo "==> ax fmt --verify: swept ${#fmt_files[@]} files"

# The ORACLE GATE (ADR-0162 §3): every obligation of the corpus (compiler/selfhost/tests/oracle/)
# decided by the native solver AND by z3, independently; PROVED against REFUTED in either
# direction is red. The z3-decides-native-does-not worklist is printed, not red. Sequential
# inside; skips loudly (exit 0) where z3 is not installed.
st_oracle() {
if "$root/scripts/ax-oracle.sh"; then :; else
  echo "==> FAIL: the oracle gate (scripts/ax-oracle.sh) — an engine disagreement or a failed run"
  fail=1
fi
}
# no sweep may run from here to `stages_end`: both count the children of this shell.
stage gc_smoke
stage jit_on_eval
stage oracle

# ADR-0164 step 1: the Lean gate. Each obligation is exported as a Lean 4 theorem and each native
# certificate is replayed in Lean. Native PROVED that Lean finds false, or a certificate Lean
# rejects, is red. Skips loudly (exit 0) where no Lean toolchain is installed; never downloads one.
st_lean_oracle() {
if "$root/scripts/ax-lean-oracle.sh"; then :; else
  echo "==> FAIL: the Lean oracle gate (scripts/ax-lean-oracle.sh) — a disagreement, a rejected certificate, or a failed run"
  fail=1
fi
}
stage lean_oracle

# ADR-0213: AX_MLIR=cpu is refused by name without its tools or for an unknown value. The fast f32 loops
# agree with both interpreters and with the old native path; with the tools (MLIR 21, AX_MLIR_BIN) the MLIR
# matmul does too. An error planted in the loops must be noticed.
st_arrays() {
mx_src="$work/mlir_refusal.ax"; printf 'fn main() -> i64 { 0 }\n' > "$mx_src" || exit 2
mx_try() { AX_MLIR="$1" AX_MLIR_BIN=/nonexistent "$root/scripts/ax" "$2" "$mx_src" 2>&1; echo "rc=$?"; }
if [[ "$(mx_try cpu run)" == *"needs mlir-opt of LLVM 21"*rc=1 && "$(mx_try gpu build)" == *"AX_MLIR=gpu is not implemented"*rc=1 \
   && "$(mx_try tpu test)" == *"unknown AX_MLIR=tpu"*rc=1 && "$(mx_try "" run)" == rc=0 ]]; then
  echo "==> ADR-0213: AX_MLIR without its tools is refused by name"
else echo "==> FAIL: ADR-0213 — AX_MLIR without its tools was not refused by name"; fail=1; fi
python3 "$root/scripts/ax-array-fuzz.py" 1 24 "$J" || { echo "==> FAIL: ADR-0213 — compiled f32 array code disagrees with another tier"; fail=1; }
if AX_MLIR_BIN=/nonexistent python3 "$root/scripts/ax-array-fuzz.py" 1 6 "$J" --plant swap > "$work/plant.txt"; then
  echo "==> FAIL: ADR-0213 — a planted error in the f32 loops was not noticed"; fail=1
else echo "==> ADR-0213: a planted error in the f32 loops is noticed ($(tail -1 "$work/plant.txt"))"; fi
}
stage arrays

# ADR-0164: the verify-walk fuzz gate (ground truth by running; a wrong verdict is red)
# The VERIFY-WALK FUZZ GATE: generated integer programs (nested if/match, `&&`/`||`/`!`, early
# panics, `-> Never` calls, contracts, loops with invariants) are run natively over a grid as
# ground truth and compared with `ax verify --no-z3`: PROVED with a violating grid input, a
# REFUTED no grid input breaks, a refutation the replay check withdrew, or a rejected certificate
# is red. Seeds: compiler/selfhost/tests/fuzz/verifywalk_seeds.txt (18 batches, ~360 functions,
# ~20 s, sequential, capped at 170 s). Needs nothing outside the repository.
st_verify_fuzz() {
if "$root/scripts/ax-verify-fuzz.sh"; then :; else
  echo "==> FAIL: the verify-walk fuzz gate (scripts/ax-verify-fuzz.sh) — a wrong verdict, a withdrawn refutation or a failed run"
  fail=1
fi
}
stage verify_fuzz

# ADR-0164 step 3: the MODEL ORACLE GATE
# The native model checker (lib/std/mc.ax) against Quint's simulator over the twin corpus in
# compiler/selfhost/tests/model/ (X.ax + X.qnt): native HOLDS that Quint violates, a native
# counterexample that does not replay in Quint, or a Quint-reached state the exhausted native
# search never generated, is red. ~40 s sequential; skips loudly (exit 0) where quint is absent;
# never lets quint download its rust evaluator (typescript backend only).
st_model_oracle() {
if "$root/scripts/ax-model-oracle.sh"; then :; else
  echo "==> FAIL: the model oracle gate (scripts/ax-model-oracle.sh) — a disagreement or a failed run"
  fail=1
fi
}
stage model_oracle

# ── the two evaluators (ADR-0198) ─────────────────────────────────────────────────────────────
# prep.ax must answer as eval.ax does, deaths and their positions included, and refuse by name.
st_prep() {
if bash "$root/compiler/selfhost/tests/prep/diff.sh" "$axcbin" > "$work/prep.log" 2>&1; then
  echo "==> prepared evaluator (ADR-0198): $(tail -1 "$work/prep.log")"
else
  echo "==> FAIL: the prepared evaluator disagrees with eval.ax (compiler/selfhost/tests/prep/diff.sh)"
  tail -40 "$work/prep.log"; fail=1
fi
}
stage prep

stages_end

# AX_GC smoke (artex-8uye): the AOT OPT-IN link (`AX_GC=1 ax build` of a native-shape program,
# the path ADR-0119's tier split keeps opt-in) must keep BUILDING and keep programs CORRECT —
# the original bug (gc.c vs runtime_min.c duplicate symbols) lived for months because nothing
# linked gc.c into an AOT binary. The dynamic tier collects by default now (ADR-0119), so the
# rest of this suite exercises the collector constantly; this section covers the opt-in AOT
# link specifically. Env-guarded; CI sets AX_GC_SMOKE=1. A tiny threshold forces real
# collections mid-run, so the mark/sweep path is exercised, not just the link.
if [[ "${AX_GC_SMOKE:-0}" == "1" ]]; then
  echo "==> AX_GC=1 smoke (opt-in collector, ADR-0067 / artex-8uye)"
  gctmp="$(mktemp -d "$work/gc.XXXXXX")" || exit 2
  cat > "$gctmp/gcsmoke.ax" <<'EOF'
// allocate-per-iteration under a forced-collection threshold: result must stay correct.
fn work(i: i64) -> i64 {
    let xs = list()
    push(xs, i)
    push(xs, concat("row-", int_to_str(i)))
    len(get(xs, 1)) - len(get(xs, 1)) + get(xs, 0)
}
fn main() -> i64 {
    var acc := 0
    for i in 0..20000 { acc := acc + work(i) }
    if acc == 199990000 { 0 } else { 1 }
}
EOF
  if AX_GC=1 timeout 300 "$root/scripts/ax" build "$gctmp/gcsmoke.ax" >/dev/null 2>&1 \
     && AX_GC_THRESHOLD=1048576 timeout 120 "$gctmp/gcsmoke"; then
    echo "==> AX_GC smoke: build + forced-collection run OK"
  else
    echo "==> FAIL: AX_GC=1 smoke (link or collection regression — see artex-8uye)"
    fail=1
  fi
  rm -rf "$gctmp"
fi

# ── the no-segfault FUZZ GATE (artex-7r03; ADR-0149 W0) ──────────────────────────────────────
# The recursive-descent front end used to exit 139 (SIGSEGV, ZERO output) on ~a dozen everyday
# malformed shapes — an unguarded token-array over-read fed fixnum 0 to a string op (parse.ax).
# The invariant this pins forever: NO input segfaults the front end — every program `ax check`s to
# a signal-free exit (rc 0 = ok, rc 1 = a positioned named parse error), NEVER a signal (139/134)
# or a hang (124). Two corpora under compiler/selfhost/tests/fuzz/: the hand-written crash SHAPES,
# and systematic TRUNCATIONS of valid programs at every token boundary (a prefix of a valid program
# is exactly the "ran off the end mid-construct" case). Checks are sub-10ms; the whole gate is a
# few seconds. A crash prints the offending source LOUD (the artex-1fn5 silent-fail lesson).
fuzz_dir="$root/compiler/selfhost/tests/fuzz"
fuzz_in=()
fuzz_check() {   # $1 = source text; asserts a signal-free `ax check` exit
  local src="$1" ft rc
  ft="$work/check.$BASHPID.ax"
  printf '%s\n' "$src" > "$ft" || exit 2
  ( cap_vmem 4194304; timeout 30 "$root/scripts/ax" check "$ft" >/dev/null 2>&1 )
  rc=$?
  rm -f "$ft"
  if [[ $rc -ne 0 && $rc -ne 1 ]]; then
    echo "==> FAIL: fuzz gate — the front end did NOT survive (rc=$rc, expected 0 or 1):"
    printf '            %s\n' "$src"
    fail=1
  fi
}
if [[ -f "$fuzz_dir/crash_shapes.txt" ]]; then
  while IFS= read -r line; do
    [[ -z "$line" || "${line:0:1}" == "#" ]] && continue
    fuzz_in+=("$line")
  done < "$fuzz_dir/crash_shapes.txt"
fi
if [[ -f "$fuzz_dir/truncate_seeds.txt" ]]; then
  while IFS= read -r prog; do
    [[ -z "$prog" || "${prog:0:1}" == "#" ]] && continue
    read -ra ftoks <<< "$prog"
    for ((k=1; k<=${#ftoks[@]}; k++)); do fuzz_in+=("${ftoks[*]:0:k}"); done
  done < "$fuzz_dir/truncate_seeds.txt"
fi
sweep_bad=0
sweep fuzz_check "${fuzz_in[@]}"
fuzz_n=${#fuzz_in[@]}; fuzz_bad=$sweep_bad
if [[ $fuzz_n -eq 0 ]]; then
  echo "==> FAIL: fuzz gate ran no inputs"
  fail=1
elif [[ $fuzz_bad -eq 0 ]]; then
  echo "==> artex-7r03 fuzz gate: $fuzz_n malformed inputs, ZERO front-end crashes (no-segfault invariant holds)"
else
  echo "==> FAIL: artex-7r03 fuzz gate — $fuzz_bad of $fuzz_n inputs crashed the front end"
fi

# ── the interp-run arm (artex-msvc.12) ────────────────────────────────────────────────────────
# The gate above exercises the CHECK path; interp-run is a SEPARATE entry that walked straight into
# eval with no front end, so a malformed top-level decl (`use zzz/nope::{qq}`) stopped parse_defs
# short, dropped `main`, and null-dereferenced get(get(ft,"main"),1) → SIGSEGV (exit 139) with ZERO
# output — invisible to the check-path fuzz gate. This arm runs a CURATED SUBSET of malformed
# top-level shapes (use variants, truncated + clean-parse/no-main decls) through `axc interp-run`
# and accepts only normal success or a named refusal (rc 0 or 1). A DELIBERATE SUBSET, not the full
# crash corpus: the valid-parsing shapes there EXECUTE (slow, and the check gate already covers the
# parse surface), so the arm stays a fraction of a second. Output is DISCARDED (the flood law:
# malformed-program interp output must NEVER attach to a terminal); each shape is timeout+ulimit
# bounded. interp-run is an internal axc subcommand (scripts/ax has no route) — the native binary
# is called directly, with AX_STD_DIR so a std import resolves rather than trip the honesty floor.
iz_shapes=(
  'use zzz/nope::{qq}'          # the msvc.12 minimal repro — a stranded '/'
  'use a/b'
  'use foo::'
  'use foo::{a,'
  'use'
  'pub'                         # clean-parse / no-main backstop shapes
  'type Id'
  'type Id = i64'
  'type X = X'
  'type F = (i64) ->'
  'fn f() -> Id { let x: Id = 0  x }'
  'fn main() -> i64 {'          # truncated bodies
  'fn'
  'enum'
  'struct Foo'
  'fn main() -> i64 { 0 } trailing junk'
  '@#$%^'
)
iz_n=0; iz_bad=0
fuzz_interp() {   # $1 = source text; asserts a signal-free `axc interp-run` exit
  local src="$1" ft rc
  ft="$work/interp.ax"
  printf '%s\n' "$src" > "$ft" || exit 2
  ( cap_vmem 4194304; timeout 10 env AX_STD_DIR="$root/lib/std" "$axcbin" interp-run "$ft" >/dev/null 2>&1 )
  rc=$?
  rm -f "$ft"
  iz_n=$((iz_n + 1))
  if [[ $rc -ne 0 && $rc -ne 1 ]]; then
    echo "==> FAIL: interp-run fuzz arm — unexpected exit (rc=$rc, expected 0 or 1):"
    printf '            %s\n' "$src"
    iz_bad=$((iz_bad + 1)); fail=1
  fi
}
for sh in "${iz_shapes[@]}"; do fuzz_interp "$sh"; done
if [[ $iz_n -eq 0 ]]; then
  echo "==> FAIL: interp-run fuzz arm ran no inputs"
  fail=1
elif [[ $iz_bad -eq 0 ]]; then
  echo "==> artex-msvc.12 interp-run arm: $iz_n malformed inputs, ZERO interpreter crashes (no-segfault invariant holds)"
else
  echo "==> FAIL: artex-msvc.12 interp-run arm — $iz_bad of $iz_n inputs had unexpected exits"
fi
# wording pins: the minimal crash repro NAMES its parse error (exit 1, not 139), and the honesty
# floor (artex-msvc.13) refuses an unresolvable import up front rather than spamming unknown-fn.
if [[ -x "$axcbin" ]]; then
  mp_tmp="$work/malformed.ax"; printf 'use zzz/nope::{qq}\nfn main() -> i64 { 0 }\n' > "$mp_tmp" || exit 2
  mp_out=$( cap_vmem 4194304; timeout 10 env AX_STD_DIR="$root/lib/std" "$axcbin" interp-run "$mp_tmp" 2>&1 ); mp_rc=$?
  rm -f "$mp_tmp"
  if [[ $mp_rc -eq 1 && "$mp_out" == *"unexpected token '/'"* ]]; then
    echo "==> artex-msvc.12 repro pin: interp-run NAMES the malformed use (exit 1, not 139)"
  else
    echo "==> FAIL: artex-msvc.12 repro pin — rc=$mp_rc out: $mp_out"; fail=1
  fi
  fl_tmp="$work/floor.ax"; printf 'use std::option::{is_some}\nfn main() -> i64 { 0 }\n' > "$fl_tmp" || exit 2
  fl_out=$( cap_vmem 4194304; timeout 10 env -u AX_STD_DIR "$axcbin" interp-run "$fl_tmp" 2>&1 ); fl_rc=$?
  rm -f "$fl_tmp"
  if [[ $fl_rc -eq 1 && "$fl_out" == *"cannot resolve the import"* ]]; then
    echo "==> artex-msvc.13 floor pin: interp-run refuses an unresolvable import up front (exit 1)"
  else
    echo "==> FAIL: artex-msvc.13 floor pin — rc=$fl_rc out: $fl_out"; fail=1
  fi
fi

echo "    (everything after the test units: $((SECONDS - part_start)) s)"
exit $fail
)

# ── the two halves (artex-j5k3) ── side by side on a machine with room for both, else one after the other.
# The output is that of one after the other.
part_start=$SECONDS
if (( mem_gb >= 64 && J > 1 && $(getconf _NPROCESSORS_ONLN) >= 2 * J )); then
  rest_part > "$work/rest.log" 2>&1 & rest_pid=$!
  unit_part || fail=1
  wait "$rest_pid" || fail=1
  cat "$work/rest.log"
else
  unit_part || fail=1
  part_start=$SECONDS
  rest_part || fail=1
fi

# ── restricted execution (ADR-0176): containment, limits, disclosure and refusals ─────────────
# A host without the sandbox tools FAILS here: a skipped containment test reads as a contained one.
# AX_RESTRICTED_TEST=0 is the explicit way to leave it out, and it says so.
if [[ "${AX_RESTRICTED_TEST:-1}" == "0" ]]; then
  echo "==> NOT RUN: restricted execution tests (AX_RESTRICTED_TEST=0); containment is unchecked on this host"
elif "$root/scripts/ax-restricted-test.sh" > "$work/restricted.log" 2>&1; then
  echo "==> restricted execution (ADR-0176): $(tail -1 "$work/restricted.log")"
else
  echo "==> FAIL: restricted execution (scripts/ax-restricted-test.sh)"
  grep -v '^PASS ' "$work/restricted.log" | tail -60
  fail=1
fi

if [[ $fail -eq 0 ]]; then echo "==> OK: all Artex test units passed"; else echo "==> FAIL: an Artex test unit failed"; fi
exit $fail
