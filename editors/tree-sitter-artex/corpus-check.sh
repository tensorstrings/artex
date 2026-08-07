#!/usr/bin/env bash
# corpus-check.sh — the executable spec for tree-sitter-artex (artex-qe47).
# Every tracked .ax file in the repo must parse without ERROR or MISSING
# nodes. Exits nonzero listing each failing file. Run from anywhere.
set -u

GRAMMAR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$GRAMMAR_DIR/../.." && pwd)"

cd "$REPO_ROOT"
mapfile -t files < <(git ls-files '*.ax')
total=${#files[@]}

# `tree-sitter parse --quiet` prints a line only for files whose tree
# contains ERROR/MISSING nodes (and exits nonzero). cwd must be the grammar
# dir for the CLI to find grammar.js / src.
cd "$GRAMMAR_DIR"
npx --yes tree-sitter-cli@latest generate 2>/dev/null   # src/ is generated, not vendored
abs=()
for f in "${files[@]}"; do abs+=("$REPO_ROOT/$f"); done

# failures go to stdout; the CLI's "no parser directories" warning is stderr
# noise we drop.
out="$(npx --yes tree-sitter-cli@latest parse --quiet "${abs[@]}" 2>/dev/null)"
status=$?

if [ $status -ne 0 ] || [ -n "$out" ]; then
  echo "corpus-check: FAIL — files with ERROR/MISSING nodes:"
  echo "$out" | sed "s|$REPO_ROOT/||"
  bad=$(echo "$out" | grep -c .)
  echo "corpus-check: $((total - bad))/$total clean"
  exit 1
fi

echo "corpus-check: OK — $total/$total tracked .ax files parse clean"
