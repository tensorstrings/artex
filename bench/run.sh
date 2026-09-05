#!/usr/bin/env bash
# bench/run.sh — the benchmark harness (artex-foye.1, the tracer bullet).
#
# Per benchmark x config: compile ONCE, run N times under /usr/bin/time -v, append one
# machine-readable line to bench/results/ledger.tsv:
#   benchmark  config  median_wall_s  max_rss_kb  runs  head  date
# (median wall of the N runs; max_rss_kb = the max of the runs' MaxRSS; head = git HEAD
# short hash; date = passed in via --date, the run's ledger date).
#
# THE LAWS (bench/README.md): medians of 5 (interp overrides to 1 — see the manifest note),
# quiet machine (refuse if axc/clang/ax-test are running), one benchmark process at a time,
# 26GB address-space cap + no core dumps on every run, single-threaded until artex-30d9.
# CHECKSUM DISCIPLINE: every config's stdout is captured and compared — configs must agree
# byte-for-byte (the harness's own difftier gate); a divergence is reported RED and the
# ledger line still lands, divergence named on stderr.
#
# Usage:
#   bench/run.sh --date YYYY-MM-DD [--only <config>] [--runs N] [benchmark ...]
# Configs: native-gc0 | native-gc1 | region-gc1 | interp
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
bench="$root/bench"
axc="$root/compiler/target/native/axc"
results="$bench/results"
target="$bench/target"
ledger="$results/ledger.tsv"

date_in=""
only=""
runs_override=""
benches=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --date) date_in="$2"; shift 2 ;;
    --only) only="$2"; shift 2 ;;
    --runs) runs_override="$2"; shift 2 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) benches+=("$1"); shift ;;
  esac
done
[[ -n "$date_in" ]] || { echo "bench/run.sh: --date YYYY-MM-DD is required (the ledger date is passed in, not sampled)" >&2; exit 2; }
[[ -x "$axc" ]] || { echo "bench/run.sh: axc not built — run scripts/rebuild-native.sh" >&2; exit 2; }
[[ ${#benches[@]} -gt 0 ]] || benches=(binary_trees)

# ── the quiet-machine law: refuse to measure on a busy box ────────────────────────────────
if busy="$(pgrep -af 'axc|clang|ax-test')"; then
  echo "bench/run.sh: REFUSING — the machine is not quiet (compiler processes live):" >&2
  echo "$busy" >&2
  exit 3
fi

head_hash="$(git -C "$root" rev-parse --short HEAD)"
mkdir -p "$results" "$target"
[[ -f "$ledger" ]] || printf 'benchmark\tconfig\tmedian_wall_s\tmax_rss_kb\truns\thead\tdate\n' > "$ledger"

# interp-run env: scripts/ax does NOT route `interp-run` (foye.1 finding) — replicate its
# env contract here. AX_GC=1 is REQUIRED: unarmed, the tree-walk holds every dead cell
# (33GB at depth 12 on binary-trees); armed it collects (60MB). The interp_child path in
# llvm.ax runs GC-armed for the same reason (ADR-0119).
interp_env=(AX_GC=1
  AX_RT_SRC="$root/compiler/selfhost/rt.ax" AX_GC_SRC="$root/compiler/selfhost/gc.ax"
  AX_INTERP_SRC="$root/compiler/selfhost/artex.ax" AX_STD_DIR="$root/lib/std")

# manifest: source file + build env + run env + default runs, per config.
#   native-gc0  binary_trees.ax          plain build           runs=5
#   native-gc1  binary_trees.ax          AX_GC=1 build+run     runs=5
#   region-gc1  binary_trees_region.ax   AX_GC=1 build+run     runs=5  (with-Region brackets live)
#   interp      binary_trees.ax          axc interp-run        runs=1  (~600x native at the
#               native-sized N — a 5-run median is hours; runs recorded honestly in the ledger)
cfg_src()  { case "$1" in region-gc1) echo "${2}_region.ax" ;; *) echo "${2}.ax" ;; esac }
cfg_runs() { case "$1" in interp) echo 1 ;; *) echo 5 ;; esac }

wall_of() { # parse "Elapsed (wall clock) time" (h:mm:ss or m:ss.ss) -> seconds
  awk -F': ' '/Elapsed \(wall clock\)/ {
    n = split($NF, p, ":");
    s = 0; for (i = 1; i <= n; i++) s = s * 60 + p[i];
    printf "%.2f\n", s }' "$1"
}
rss_of() { awk '/Maximum resident set size/ { print $NF }' "$1"; }

median() { # newline-separated numbers on stdin
  sort -n | awk '{ a[NR] = $1 } END {
    if (NR % 2) print a[(NR + 1) / 2];
    else printf "%.2f\n", (a[NR / 2] + a[NR / 2 + 1]) / 2 }'
}

run_one() { # $1 bench name, $2 config
  local name="$1" cfg="$2"
  local src="$bench/$(cfg_src "$cfg" "$name")"
  local runs="${runs_override:-$(cfg_runs "$cfg")}"
  [[ -f "$src" ]] || { echo "bench/run.sh: no source $src — skip ($name x $cfg)" >&2; return 0; }

  local exe="" walls=() rsss=()
  if [[ "$cfg" != "interp" ]]; then
    # compile ONCE, per-config binary under bench/target/ (gc0/gc1 link differently)
    local stem="$target/$name.$cfg"
    cp "$src" "$stem.ax"
    case "$cfg" in
      native-gc0) "$root/scripts/ax" build "$stem.ax" >/dev/null 2>"$target/$name.$cfg.buildlog" ;;
      native-gc1|region-gc1) AX_GC=1 "$root/scripts/ax" build "$stem.ax" >/dev/null 2>"$target/$name.$cfg.buildlog" ;;
    esac
    exe="$stem"
    [[ -x "$exe" ]] || { echo "bench/run.sh: build FAILED for $name x $cfg (see $target/$name.$cfg.buildlog)" >&2; return 1; }
  fi

  local out="$results/$name.$cfg.out" tv r
  for ((r = 1; r <= runs; r++)); do
    tv="$(mktemp)"
    case "$cfg" in
      native-gc0)
        ( ulimit -v 27262976; ulimit -c 0; exec /usr/bin/time -v -o "$tv" "$exe" ) > "$out.run" ;;
      native-gc1|region-gc1)
        ( ulimit -v 27262976; ulimit -c 0; export AX_GC=1; exec /usr/bin/time -v -o "$tv" "$exe" ) > "$out.run" ;;
      interp)
        ( ulimit -v 27262976; ulimit -c 0; ulimit -s unlimited 2>/dev/null || true
          export "${interp_env[@]}"; exec /usr/bin/time -v -o "$tv" "$axc" interp-run "$src" ) > "$out.run" ;;
      *) echo "bench/run.sh: unknown config $cfg" >&2; rm -f "$tv"; return 1 ;;
    esac
    walls+=("$(wall_of "$tv")"); rsss+=("$(rss_of "$tv")"); rm -f "$tv"
    mv "$out.run" "$out"   # keep the last run's stdout as the config's checksum record
    echo "  $name x $cfg run $r/$runs: wall ${walls[-1]}s rss ${rsss[-1]}kB" >&2
  done

  local med maxrss
  med="$(printf '%s\n' "${walls[@]}" | median)"
  maxrss="$(printf '%s\n' "${rsss[@]}" | sort -n | tail -1)"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$cfg" "$med" "$maxrss" "$runs" "$head_hash" "$date_in" >> "$ledger"
  echo "$name x $cfg: median ${med}s, max RSS ${maxrss}kB (${runs} runs) -> ledger" >&2
}

# ── checksum discipline: all configs of a benchmark must print identical stdout ───────────
checksums() {
  local name="$1" ref="" refcfg="" bad=0 f cfg
  for f in "$results/$name".*.out; do
    [[ -e "$f" ]] || continue
    cfg="${f##*/"$name".}"; cfg="${cfg%.out}"
    if [[ -z "$ref" ]]; then ref="$f"; refcfg="$cfg"; continue; fi
    if ! cmp -s "$ref" "$f"; then
      echo "bench/run.sh: RED — $name stdout DIVERGES between $refcfg and $cfg (diff follows)" >&2
      diff "$ref" "$f" >&2 || true
      bad=1
    fi
  done
  [[ $bad -eq 0 ]] && echo "$name: stdout agrees across all measured configs" >&2
  return $bad
}

status=0
for name in "${benches[@]}"; do
  if [[ -n "$only" ]]; then
    run_one "$name" "$only" || status=1
  else
    for cfg in native-gc0 native-gc1 region-gc1 interp; do
      run_one "$name" "$cfg" || status=1
    done
  fi
  checksums "$name" || status=1
done
exit $status
