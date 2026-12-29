#!/usr/bin/env bash
# The SQLite package and its shell (ADR-0264): their tests, then random files, queries and damaged files against Python's sqlite3.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
for d in lib/sqlite apps/sqlite; do ( cd "$root/$d" && "$root/scripts/ax" test ); done
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
AX_GC=1 "$root/scripts/ax" build -o "$t/sqlite" "$root/apps/sqlite/main.ax"
python3 "$root/scripts/sqlite-compare.py" --seed 1 --dbs 12 --queries 50 --damaged 300 --writer 1 "$t/sqlite"
