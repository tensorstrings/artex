#!/usr/bin/env bash
# seed-check.sh BASE: when compiler/seed differs from the commit BASE, it must be what this source compiles itself to
# (ADR-0250). So nobody can slip in a seed that is another program. Run it after rebuild-native.sh, on Linux.
set -euo pipefail
cd "$(dirname "$0")/.."
base="${1:?usage: scripts/seed-check.sh BASE}"
git rev-parse -q --verify "$base^{commit}" >/dev/null || { echo "seed-check: no commit $base" >&2; exit 2; }
if git diff --quiet "$base" -- compiler/seed/axc.ll.gz compiler/seed/rt.ll.gz; then echo "seed: unchanged"; exit 0; fi
for p in axc:gen2 rt:rt; do
  gzip -dc "compiler/seed/${p%:*}.ll.gz" | cmp - "compiler/target/native/${p#*:}.ll" || {
    echo "seed-check: compiler/seed/${p%:*}.ll.gz is new and not what this source compiles to." >&2
    echo "Take the old seed back (git checkout $base -- compiler/seed), or refresh it at this commit: compiler/seed/README.md" >&2
    exit 1; }
done
echo "seed: new, and the same as this source compiled by itself"
