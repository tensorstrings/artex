#!/usr/bin/env bash
# corpus-check.sh — the executable spec for tree-sitter-artex (artex-qe47).
# Every tracked .ax file in the repo must parse without ERROR or MISSING nodes, except the
# deliberately invalid ones in corpus-exclude.txt, which must NOT parse. Exits nonzero listing
# each offending file. Run from anywhere. Works with the bash 3.2 that macOS ships.
#
# When axc is built (or $AXC names one), each exclusion is also checked against the real parser.
set -u

GRAMMAR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$GRAMMAR_DIR/../.." && pwd)"
EXCLUDE="$GRAMMAR_DIR/corpus-exclude.txt"
# shellcheck source=cli.sh
. "$GRAMMAR_DIR/cli.sh"

die() { echo "corpus-check: FAIL — $1" >&2; exit 1; }

tmp="$(mktemp -d)" || die "cannot create a temporary directory"
trap 'rm -rf "$tmp"' EXIT
# The CLI caches the compiled parser by grammar NAME, so a shared cache could answer with another
# checkout's parser (and would touch the user's own). Build into a private one.
export XDG_CACHE_HOME="$tmp/cache"

git -C "$REPO_ROOT" ls-files '*.ax' | LC_ALL=C sort > "$tmp/tracked"
total=$(grep -c . "$tmp/tracked")
[ "$total" -gt 0 ] || die "git lists no tracked .ax files"
sed "s|^|$REPO_ROOT/|" "$tmp/tracked" > "$tmp/paths"

# cwd must be the grammar dir for the CLI to find grammar.js / src.
cd "$GRAMMAR_DIR" || exit 1
if ! ts generate > "$tmp/generate.log" 2>&1; then     # all of src/ but scanner.c is generated
  cat "$tmp/generate.log" >&2
  die "\`tree-sitter generate\` failed (output above)"
fi

# `parse --quiet` prints a line only for files whose tree contains ERROR/MISSING nodes, and then
# exits nonzero. A nonzero exit with no such line is the CLI itself failing.
ts parse --quiet --paths "$tmp/paths" > "$tmp/out" 2> "$tmp/parse.log"
status=$?
if [ $status -ne 0 ] && [ ! -s "$tmp/out" ]; then
  cat "$tmp/parse.log" >&2
  die "\`tree-sitter parse\` failed (output above)"
fi
sed "s|^$REPO_ROOT/||" "$tmp/out" > "$tmp/report"
# a report line is the path, padded with spaces, then a tab and the timing
sed -e 's/	.*//' -e 's/ *$//' "$tmp/report" | LC_ALL=C sort > "$tmp/bad"

grep -v -e '^#' -e '^[[:space:]]*$' "$EXCLUDE" > "$tmp/entries"
awk '{ print $1 }' "$tmp/entries" | LC_ALL=C sort > "$tmp/excluded"
fail=0

# failures that are not excluded
LC_ALL=C comm -23 "$tmp/bad" "$tmp/excluded" > "$tmp/unexpected"
if [ -s "$tmp/unexpected" ]; then
  echo "corpus-check: FAIL — files with ERROR/MISSING nodes:"
  grep -F -f "$tmp/unexpected" "$tmp/report"
  fail=1
fi

# exclusions that no longer earn their place
LC_ALL=C comm -13 "$tmp/bad" "$tmp/excluded" > "$tmp/stale"
if [ -s "$tmp/stale" ]; then
  echo "corpus-check: FAIL — stale corpus-exclude.txt entries (the file parses, is untracked, or is listed twice):"
  sed 's/^/  /' "$tmp/stale"
  fail=1
fi

while read -r path code reason; do
  [ -n "$reason" ] || { echo "corpus-check: FAIL — $path needs an error code and a reason in corpus-exclude.txt"; fail=1; }
done < "$tmp/entries"

axc="${AXC:-$REPO_ROOT/compiler/target/native/axc}"
if [ -x "$axc" ]; then
  while read -r path code reason; do
    verdict="$(AX_STD_DIR="$REPO_ROOT/lib/std" "$axc" check --json "$REPO_ROOT/$path" < /dev/null 2>&1)"
    case "$verdict" in
      *"\"code\":\"$code\""*) ;;
      *) echo "corpus-check: FAIL — axc does not refuse $path with $code; it says: ${verdict:-(nothing: it checks)}"; fail=1 ;;
    esac
  done < "$tmp/entries"
  real="axc refuses each"
else
  real="axc is not built, so not compared with the real parser"
fi

[ $fail -eq 0 ] || exit 1
excluded=$(grep -c . "$tmp/excluded")
echo "corpus-check: OK — $((total - excluded))/$total tracked .ax files parse clean; $excluded deliberately invalid files do not ($real)"
