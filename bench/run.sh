#!/usr/bin/env bash
# bench/run.sh — the cross-language benchmark harness (bench/README.md has the rules).
#
#   bench/run.sh                 full suite: build everything, N timed runs per (workload x config)
#   bench/run.sh --quick         smoke check: smallest sizes, one run each (~a few minutes, mostly builds)
#   bench/run.sh --runs 3        timed runs per cell for the fast configs (default 5; slow configs: 3)
#   bench/run.sh --workloads fib,ledger --configs c-O2,ax-typed
#   bench/run.sh --date 2026-12-13   the date stamped on the results file (default: today)
#   bench/run.sh --append ...        add rows to an existing results file (split a long run)
#
# Per cell it records best and median wall time, median user+sys CPU, peak RSS (/usr/bin/time),
# binary size and build time into bench/results/<date>-<commit>.tsv and renders
# bench/results/<date>-<commit>.md (one table per workload + the ratio summary) via render.py.
# Every run is wrapped in a memory cap (ulimit -v) and a timeout; a timeout, a cap hit, a crash or
# a wrong answer is recorded as such (status column), never as a number.
#
# The reference programs (bench/*/ref/) are comparison material in other languages, not part
# of the Artex toolchain; nothing in the build or test paths reads them.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
bench="$root/bench"
target="$bench/target"
results="$bench/results"
axc="$root/compiler/target/native/axc"
ax="$root/scripts/ax"

quick=0
runs_fast=5
runs_slow=3
date_in="$(date +%F)"
only_w=""
only_c=""
render=1
append=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --quick) quick=1; shift ;;
    --runs) runs_fast="$2"; runs_slow="$2"; shift 2 ;;
    --date) date_in="$2"; shift 2 ;;
    --workloads) only_w="$2"; shift 2 ;;
    --configs) only_c="$2"; shift 2 ;;
    --no-render) render=0; shift ;;
    --append) append=1; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "bench/run.sh: unknown argument $1" >&2; exit 2 ;;
  esac
done
[[ $quick -eq 1 ]] && { runs_fast=1; runs_slow=1; }
[[ -x "$axc" ]] || { echo "bench/run.sh: axc is not built; run scripts/rebuild-native.sh" >&2; exit 2; }

# ── limits ─────────────────────────────────────────────────────────────────────────────────
cap_kb=6000000          # ulimit -v for every native/Python run (6 GB address space)
cap_js_kb=12000000      # V8/JSC reserve large virtual ranges up front; node also gets a heap cap
timeout_s=60            # per run
build_timeout_s=300
[[ $quick -eq 1 ]] && timeout_s=30

# ── the workloads: name | full | slow (Python) | interp (interpreter + JIT) | quick ──────────
# The interpreter tier is ~1000x slower than Python on loop-heavy code, so it gets its own,
# much smaller size class; every size class is labelled in the results.
# A size is the argument list; @J<n> stands for the generated journal of n transactions.
workloads=(
  "ledger|@J35000|@J35000|@J20|@J1000"
  "intloop|100000000|3000000|30000|100000"
  "fib|38|32|23|20"
  "floatloop|100000000|10000000|30000|100000"
  "strscan|10 @J35000|3 @J35000|1 @J80|1 @J1000"
  "strbuild|10000000|3000000|3000|10000"
  "list_sum|20000000|5000000|20000|10000"
  "dict_str|2000000|1000000|10000|10000"
  "binary_trees|15|13|8|8"
  "enum_interp|2000000|300000|10000|10000"
  "closures|100000|3000|10|20"
  "effect_resume|100000000|5000000|50000|10000"
  "effect_abort|10000000|2000000|30000|10000"
)

# ── the configurations: name | size class | kind ─────────────────────────────────────────────
configs=(
  "c-O2|full|ref"  "c-O0|full|ref"  "rust-O|full|ref"  "rust-debug|full|ref"
  "node|full|ref"  "bun|full|ref"  "python|slow|ref"
  "ax-typed|full|ax"  "ax-typed-gc|full|ax"  "ax-dyn|full|ax"  "ax-dyn-gc|full|ax"
  "ax-region-gc|full|ax"  "ax-own|full|ax"  "ax-own-gc|full|ax"
  "ax-interp|interp|ax"  "ax-interp-gc|interp|ax"  "ax-jit|interp|ax"
)

want() { # $1 = item, $2 = comma list (empty = all)
  [[ -z "$2" ]] && return 0
  [[ ",$2," == *",$1,"* ]]
}

commit="$(git -C "$root" rev-parse --short HEAD)"
mkdir -p "$target" "$results"
tsv="$results/${date_in}-${commit}.tsv"
[[ $quick -eq 1 ]] && tsv="$target/quick-${commit}.tsv"
[[ $append -eq 1 && -s "$tsv" ]] || printf 'date\tcommit\tworkload\tconfig\tsize_class\targs\truns\tstatus\tbest_wall_s\tmedian_wall_s\tmedian_cpu_s\tmax_rss_kb\tbin_bytes\tbuild_s\tnote\n' > "$tsv"

ax_env=(AX_RT_SRC="$root/compiler/selfhost/rt.ax" AX_GC_SRC="$root/compiler/selfhost/gc.ax"
        AX_INTERP_SRC="$root/compiler/selfhost/artex.ax" AX_STD_DIR="$root/lib/std")

now() { date +%s.%N; }
elapsed() { awk -v a="$1" -v b="$2" 'BEGIN { printf "%.2f", b - a }'; }
log() { echo "[bench] $*" >&2; }

load_start="$(cut -d' ' -f1-3 /proc/loadavg)"
[[ $append -eq 1 && -s "$target/env.txt" ]] && echo "# load at start of an appended part: $load_start" >> "$target/env.txt" || {
  echo "# machine: $(lscpu | awk -F: '/Model name/ { gsub(/^ +/, "", $2); print $2 }'), $(nproc) threads"
  echo "# load at start: $load_start"
  echo "# clang: $(clang --version | head -1)"
  echo "# rustc: $(rustc --version)"
  echo "# python: $(python3 --version 2>&1)  node: $(node --version)  bun: $(bun --version)"
} > "$target/env.txt"

# ── journals (the seeded generator in apps/ledger, same bytes for every language) ────────────
gen_dir="$target/journals"
mkdir -p "$gen_dir"
ledger_gen_bin="$target/ledger/gen/main"
journal() { # $1 = n -> path (generated on first use)
  local n="$1" f="$gen_dir/journal-$1.txt"
  if [[ ! -s "$f" ]]; then
    if [[ ! -x "$ledger_gen_bin" ]]; then
      mkdir -p "$target/ledger/gen"
      cp "$root"/apps/ledger/*.ax "$root/apps/ledger/artex.pkg" "$target/ledger/gen/"
      ( cd "$target/ledger/gen" && ulimit -v $cap_kb && timeout $build_timeout_s "$ax" build main.ax ) \
        > "$target/ledger/gen/build.log" 2>&1 || { log "cannot build the journal generator"; exit 1; }
    fi
    ( ulimit -v $cap_kb; timeout 120 "$ledger_gen_bin" gen "$n" 7 ) > "$f" || { log "journal $n failed"; exit 1; }
  fi
  echo "$f"
}
expand_args() { # replace @J<n> by the journal path
  local out=() a
  for a in $1; do
    if [[ "$a" == @J* ]]; then out+=("$(journal "${a#@J}")"); else out+=("$a"); fi
  done
  echo "${out[*]}"
}

# ── builds ───────────────────────────────────────────────────────────────────────────────────
# build_cell <workload> <config> -> sets B_CMD (array as string), B_BIN, B_BUILD_S, B_STATUS, B_NOTE
build_cell() {
  local w="$1" c="$2" dir="$target/$w/$c" src="$bench/$w" t0 t1 log_f
  mkdir -p "$dir"
  log_f="$dir/build.log"
  B_BIN=""; B_BUILD_S=""; B_STATUS="ok"; B_NOTE=""; B_RUN=()
  case "$c" in
    c-O2|c-O0)
      [[ -f "$src/ref/main.c" ]] || { B_STATUS="n/a"; B_NOTE="no C reference"; return; }
      local opt="-O2"; [[ "$c" == "c-O0" ]] && opt="-O0"
      t0=$(now)
      clang $opt -o "$dir/main" "$src/ref/main.c" -lm > "$log_f" 2>&1 || { B_STATUS="BUILD-FAIL"; B_NOTE="see $log_f"; return; }
      t1=$(now); B_BUILD_S=$(elapsed "$t0" "$t1"); B_BIN="$dir/main"; B_RUN=("$dir/main") ;;
    rust-O|rust-debug)
      [[ -f "$src/ref/main.rs" ]] || { B_STATUS="n/a"; B_NOTE="no Rust reference"; return; }
      local opt=(-C opt-level=3); [[ "$c" == "rust-debug" ]] && opt=(-C opt-level=0 -C debug-assertions=on)
      t0=$(now)
      rustc --edition 2021 "${opt[@]}" -o "$dir/main" "$src/ref/main.rs" > "$log_f" 2>&1 || { B_STATUS="BUILD-FAIL"; B_NOTE="see $log_f"; return; }
      t1=$(now); B_BUILD_S=$(elapsed "$t0" "$t1"); B_BIN="$dir/main"; B_RUN=("$dir/main") ;;
    python)
      [[ -f "$src/ref/main.py" ]] || { B_STATUS="n/a"; B_NOTE="no Python reference"; return; }
      B_RUN=(python3 -I "$src/ref/main.py") ;;
    node)
      [[ -f "$src/ref/main.js" ]] || { B_STATUS="n/a"; B_NOTE="no JS reference"; return; }
      B_RUN=(node --max-old-space-size=4096 "$src/ref/main.js") ;;
    bun)
      [[ -f "$src/ref/main.js" ]] || { B_STATUS="n/a"; B_NOTE="no JS reference"; return; }
      B_RUN=(bun "$src/ref/main.js") ;;
    ax-typed|ax-typed-gc|ax-dyn|ax-dyn-gc|ax-region-gc|ax-own|ax-own-gc)
      local file="typed.ax" gc=0 be=llvm      # ax-own: the default backend, which does not optimize
      [[ "$c" == ax-own* ]] && be=own
      case "$c" in ax-dyn*) file="dyn.ax" ;; ax-region-gc) file="region.ax" ;; esac
      [[ "$c" == *-gc ]] && gc=1
      if [[ "$w" == "ledger" ]]; then
        [[ "$c" == ax-typed* || "$c" == ax-own* ]] || { B_STATUS="n/a"; B_NOTE="no Dyn variant of the ledger app"; return; }
        cp "$root"/apps/ledger/*.ax "$root/apps/ledger/artex.pkg" "$dir/"
        [[ -f "$dir/main.ax" ]] || return
      else
        [[ -f "$src/$file" ]] || { B_STATUS="n/a"; B_NOTE="no $file"; return; }
        cp "$src/$file" "$dir/main.ax"
      fi
      t0=$(now)
      ( cd "$dir" && ulimit -v $cap_kb && env AX_GC=$gc timeout $build_timeout_s "$ax" build --backend=$be main.ax ) > "$log_f" 2>&1
      t1=$(now)
      [[ -x "$dir/main" ]] || { B_STATUS="BUILD-FAIL"; B_NOTE="$(grep -m1 -i 'error' "$log_f" | cut -c1-160)"; return; }
      B_BUILD_S=$(elapsed "$t0" "$t1"); B_BIN="$dir/main"; B_RUN=("$dir/main")
      if grep -q "not AOT-native" "$log_f"; then B_NOTE="build fell back to the embedded interpreter"; fi
      [[ "$w" == "ledger" ]] && B_RUN=("$dir/main" balance) ;;
    ax-interp|ax-interp-gc|ax-jit)
      if [[ "$w" == "ledger" ]]; then
        # argv is the program's arguments on both tiers since ADR-0170; no shift needed.
        cp "$root"/apps/ledger/*.ax "$root/apps/ledger/artex.pkg" "$dir/"
        B_RUN=("$axc" interp-run "$dir/main.ax" balance)
      else
        cp "$src/typed.ax" "$dir/main.ax"
        B_RUN=("$axc" interp-run "$dir/main.ax")
      fi ;;
    *) B_STATUS="n/a"; B_NOTE="unknown config" ;;
  esac
}

# ── one timed run: prints "wall cpu rss rc" ──────────────────────────────────────────────────
run_once() { # $1 config, $2 out file, $3 err file, rest = argv
  local c="$1" out="$2" err="$3"; shift 3
  local tf; tf="$(mktemp "$target/time.XXXXXX")"
  local cap=$cap_kb
  [[ "$c" == node || "$c" == bun ]] && cap=$cap_js_kb
  local envs=()
  case "$c" in
    ax-typed-gc|ax-dyn-gc|ax-region-gc|ax-own-gc) envs=(AX_GC=1) ;;
    ax-interp) envs=("${ax_env[@]}") ;;
    ax-interp-gc) envs=("${ax_env[@]}" AX_GC=1) ;;
    ax-jit) envs=("${ax_env[@]}" AX_GC=1 AX_JIT=1 AX_JIT_DIR="$target/jitcache") ;;
  esac
  /usr/bin/time -o "$tf" -f '%e %U %S %M %x' \
    env "${envs[@]}" bash -c 'ulimit -v '"$cap"'; ulimit -c 0; ulimit -s unlimited 2>/dev/null; exec timeout '"$timeout_s"' "$@"' _ "$@" \
    > "$out" 2> "$err"
  awk '{ printf "%s %.3f %s %s\n", $1, $2 + $3, $4, $5 }' "$tf" | tail -1
  rm -f "$tf"
}

median() { sort -g | awk '{ a[NR] = $1 } END { if (NR % 2) print a[(NR + 1) / 2]; else printf "%.3f\n", (a[NR / 2] + a[NR / 2 + 1]) / 2 }'; }

# expected answer for (workload, size class): the C -O2 reference's stdout (Rust if C is absent)
expected_for() { # $1 workload $2 class $3 args -> path
  local w="$1" cls="$2" args="$3" f="$target/$1/expected.$2"
  if [[ ! -s "$f" ]]; then
    local refbin=""
    [[ -x "$target/$w/c-O2/main" ]] && refbin="$target/$w/c-O2/main"
    [[ -z "$refbin" && -x "$target/$w/rust-O/main" ]] && refbin="$target/$w/rust-O/main"
    if [[ -z "$refbin" ]]; then
      build_cell "$w" c-O2
      [[ -x "$target/$w/c-O2/main" ]] && refbin="$target/$w/c-O2/main"
    fi
    [[ -n "$refbin" ]] && ( ulimit -v $cap_kb; timeout 120 "$refbin" $args ) > "$f" 2>/dev/null
  fi
  echo "$f"
}

status_of() { # rc, err file, out file, expected file -> status
  local rc="$1" err="$2" out="$3" exp="$4"
  if [[ "$rc" == 124 ]]; then echo "TIMEOUT"; return; fi
  if [[ "$rc" != 0 ]]; then
    if grep -qiE 'out of memory|cannot allocate|memory allocation|std::bad_alloc|OOM' "$err" "$out"; then echo "CAP"; else echo "CRASH(rc=$rc)"; fi
    return
  fi
  if [[ ! -s "$exp" ]]; then echo "UNCHECKED"; return; fi
  if cmp -s "$out" "$exp"; then echo "ok"; else echo "WRONG"; fi
}

classes_for_size() { # workload spec, class -> args
  local spec="$1" cls="$2"
  IFS='|' read -r _n full slow interp qk <<< "$spec"
  if [[ $quick -eq 1 ]]; then [[ "$cls" == interp ]] && echo "$interp" || echo "$qk"; return; fi
  case "$cls" in full) echo "$full" ;; slow) echo "$slow" ;; interp) echo "$interp" ;; esac
}

total_t0=$(now)
for spec in "${workloads[@]}"; do
  IFS='|' read -r w _ _ _ _ <<< "$spec"
  want "$w" "$only_w" || continue
  [[ -d "$bench/$w" ]] || continue
  rm -f "$target/$w"/expected.*
  log "== $w"
  echo "# load before $w: $(cut -d' ' -f1-3 /proc/loadavg)" >> "$target/env.txt"
  for cspec in "${configs[@]}"; do
    IFS='|' read -r c cls kind <<< "$cspec"
    want "$c" "$only_c" || continue
    [[ "$c" == ax-region-gc && ! -f "$bench/$w/region.ax" ]] && continue
    build_cell "$w" "$c"
    sclass="$cls"; [[ $quick -eq 1 && "$cls" != interp ]] && sclass="quick"
    args_spec="$(classes_for_size "$spec" "$cls")"
    if [[ "$B_STATUS" != ok ]]; then
      printf '%s\t%s\t%s\t%s\t%s\t%s\t0\t%s\t\t\t\t\t\t\t%s\n' "$date_in" "$commit" "$w" "$c" "$sclass" "$args_spec" "$B_STATUS" "$B_NOTE" >> "$tsv"
      log "   $c: $B_STATUS $B_NOTE"
      continue
    fi
    args="$(expand_args "$args_spec")"
    exp="$(expected_for "$w" "$sclass" "$args")"
    runs=$runs_fast; [[ "$cls" != full ]] && runs=$runs_slow
    bin_bytes=""; [[ -n "$B_BIN" ]] && bin_bytes="$(stat -c %s "$B_BIN")"
    build_s="$B_BUILD_S"
    note="$B_NOTE"
    out="$target/$w/$c/stdout"; err="$target/$w/$c/stderr"
    if [[ "$c" == ax-jit ]]; then
      # cold run: fills the JIT cache (its wall time is reported as the build time)
      rm -rf "$target/jitcache"; mkdir -p "$target/jitcache"
      read -r wall cpu rss rc <<< "$(run_once "$c" "$out" "$err" "${B_RUN[@]}" $args)"
      build_s="$wall"
      [[ -n "$(ls "$target/jitcache" 2>/dev/null)" ]] || note="${note:+$note; }JIT compiled nothing (cache empty)"
    fi
    walls=(); cpus=(); rss_max=0; status="ok"
    for ((r = 1; r <= runs; r++)); do
      read -r wall cpu rss rc <<< "$(run_once "$c" "$out" "$err" "${B_RUN[@]}" $args)"
      st="$(status_of "$rc" "$err" "$out" "$exp")"
      if [[ "$st" != ok ]]; then status="$st"; [[ "$st" == WRONG ]] && cp "$out" "$target/$w/$c/wrong.out"; break; fi
      walls+=("$wall"); cpus+=("$cpu"); (( rss > rss_max )) && rss_max=$rss
    done
    if [[ "$status" == ok ]]; then
      best="$(printf '%s\n' "${walls[@]}" | sort -g | head -1)"
      med="$(printf '%s\n' "${walls[@]}" | median)"
      cmed="$(printf '%s\n' "${cpus[@]}" | median)"
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$date_in" "$commit" "$w" "$c" "$sclass" "$args_spec" "$runs" ok "$best" "$med" "$cmed" "$rss_max" "$bin_bytes" "$build_s" "$note" >> "$tsv"
      log "   $c [$sclass]: best ${best}s median ${med}s rss ${rss_max}kB"
    else
      note="${note:+$note; }$(tail -c 300 "$err" | tr '\n\t' '  ' | cut -c1-200)"
      [[ "$status" == WRONG ]] && note="${note:+$note; }got: $(head -c 100 "$out" | tr '\n\t' '  ') expected: $(head -c 100 "$exp" | tr '\n\t' '  ')"
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t\t\t\t\t%s\t%s\t%s\n' "$date_in" "$commit" "$w" "$c" "$sclass" "$args_spec" "$runs" "$status" "$bin_bytes" "$build_s" "$note" >> "$tsv"
      log "   $c [$sclass]: $status"
    fi
  done
done
total_t1=$(now)
load_end="$(cut -d' ' -f1-3 /proc/loadavg)"
{
  echo "# load at end: $load_end"
  echo "# suite wall time: $(elapsed "$total_t0" "$total_t1") s"
} >> "$target/env.txt"
log "results: $tsv ($(elapsed "$total_t0" "$total_t1") s)"
if [[ $render -eq 1 ]]; then
  python3 -I "$bench/render.py" "$tsv" "$target/env.txt" > "${tsv%.tsv}.md" && log "rendered: ${tsv%.tsv}.md"
fi
