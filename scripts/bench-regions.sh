#!/usr/bin/env bash
# Compare identical native executables except for the allocator. Time execution
# separately from compilation; check every result before reporting a median.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
unset AX_GC AX_MEMORY AX_GC_STATS AX_GC_THRESHOLD
cat > work.ax <<'EOF'
fn batch(n: i64) -> i64 {
    with Region {
        var sum := 0
        for i in 0..n {
            let row = [i, i + 1, i + 2]
            sum := sum + get(row, 1)
        }
        sum
    }
}
fn main() -> i64 {
    var total := 0
    for j in 0..400 { total := total + batch(1000) }
    print(total)
    0
}
EOF
for mode in default collected manual; do
  cp work.ax "$mode.ax"
  if [[ "$mode" != default ]]; then export AX_MEMORY="$mode"; fi
  "$root/scripts/ax" build --native-only "$mode.ax"
done
unset AX_MEMORY
python3 - <<'PY'
import os, pathlib, statistics, subprocess, sys, time
samples = {name: [] for name in ('default', 'collected', 'manual')}
linux = sys.platform.startswith('linux')
for i in range(6):
    for mode in (samples if i % 2 == 0 else reversed(list(samples))):
        # On Linux, wait4 on a direct child can include Python's pre-exec RSS.
        cmd = ['/usr/bin/time', '-f', '%M', '-o', 'rss', './' + mode] if linux else ['./' + mode]
        start = time.perf_counter()
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE)
        _, status, usage = os.wait4(proc.pid, 0)
        elapsed = time.perf_counter() - start
        proc.returncode = os.waitstatus_to_exitcode(status)
        if proc.returncode or proc.stdout.read().strip() != b'200200000':
            raise SystemExit(mode + ': bad exit or checksum')
        if i:
            rss = int(pathlib.Path('rss').read_text()) if linux else usage.ru_maxrss
            samples[mode].append((elapsed * 1000, rss))
for mode, rows in samples.items():
    ms, rss = map(statistics.median, zip(*rows))
    mib = rss / (1048576 if sys.platform == 'darwin' else 1024)
    print(f'{mode:10} {ms:8.2f} ms   {mib:7.2f} MiB peak RSS (median of 5)')
PY
