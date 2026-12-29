#!/usr/bin/env bash
# `ax lint` over our own source (ADR-0253). What each directory's `lint.baseline` stores does not count, so that only new findings fail.
#   scripts/lint-own.sh            the compiler, the standard library, apps/ledger, lib/sqlite, apps/sqlite
#   scripts/lint-own.sh --tests    the compiler's test files too: a check of the whole unit for each, about five minutes
#   scripts/lint-own.sh --update   store what there is now, for the files looked at
#   scripts/lint-own.sh --budget   nothing but the time and memory of `ax lint` against `ax check` on the compiler: at most 25 % more
set -uo pipefail
cd "$(dirname "$0")/.."
tests=0 update=0 budget=0
for a in "$@"; do
  case "$a" in
    --tests) tests=1 ;; --update) update=1 ;; --budget) budget=1 ;;
    *) echo "usage: scripts/lint-own.sh [--tests] [--update] [--budget]" >&2; exit 2 ;;
  esac
done
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

if (( budget )); then
  # the least of five runs each: seconds, and the most memory in kB
  least() {
    for _ in 1 2 3 4 5; do
      /usr/bin/time -f '%e %M' -o "$tmp/time" scripts/ax "$@" compiler/selfhost/artex.ax >/dev/null 2>&1
      tail -1 "$tmp/time"
    done | awk 'NR == 1 || $1 < t { t = $1 } NR == 1 || $2 < m { m = $2 } END { print t, m }'
  }
  read -r ct cm <<<"$(least check)"
  read -r lt lm <<<"$(least lint --no-baseline)"
  awk -v ct="$ct" -v cm="$cm" -v lt="$lt" -v lm="$lm" 'BEGIN {
    printf "check %.2f s, %d MB; lint %.2f s (%+.0f %%), %d MB (%+.0f %%)\n", ct, cm / 1024, lt, (lt / ct - 1) * 100, lm / 1024, (lm / cm - 1) * 100
    exit (ct == 0 || lt > ct * 1.25 || lm > cm * 1.25) }'
  exit
fi

rc=0
# lint DIR FILE...: each file is a unit of its own. Findings go to $tmp/out as JSON, the files that were linted to $tmp/files.
lint() {
  local dir="$1" f; shift
  : >"$tmp/out"; : >"$tmp/files"
  for f in "$@"; do
    if (( update )); then
      scripts/ax lint --json --no-baseline --unit "$f" >"$tmp/one"
      if ! grep -q '^{"files":' "$tmp/one"; then echo "lint-own: $f was not linted" >&2; rc=1; continue; fi
      grep '^{"files":' "$tmp/one" | grep -o '"[^"]*\.ax"' | tr -d '"' >"$tmp/new"
      # a module several units use counts once
      grep -vxF -f "$tmp/files" "$tmp/new" >"$tmp/fresh" || true
      sed 's/.*/"file":"&"/' "$tmp/fresh" >"$tmp/keys"
      [[ -s "$tmp/keys" ]] && grep '"rule":' "$tmp/one" | grep -F -f "$tmp/keys" >>"$tmp/out"
      cat "$tmp/fresh" >>"$tmp/files"
    else
      scripts/ax lint --deny-warnings "$f" >"$tmp/one" || { rc=1; echo "$f:"; cat "$tmp/one"; }
    fi
  done
  if (( update )); then store "$dir"; fi
}
# comments, `off` lines and the counts of files that are there and were not looked at stay
store() {
  local b="$1/lint.baseline"
  touch "$b"
  {
    grep -E '^(#|off )' "$b"
    {
      awk -v d="$1/" 'NR == FNR { seen[$0] = 1; next } /^[0-9]/ && !((d $3) in seen) && (getline line < (d $3)) >= 0' "$tmp/files" "$b"
      sed -E 's/.*"rule":"([^"]*)".*"file":"([^"]*)".*/\1 \2/' "$tmp/out" | awk -v d="$1/" '
        { n[$1 " " substr($2, length(d) + 1)]++ } END { for (k in n) print n[k], k }'
    } | LC_ALL=C sort -k3,3 -k2,2
  } >"$tmp/baseline"
  if cmp -s "$tmp/baseline" "$b"; then echo "$b: unchanged"; else cat "$tmp/baseline" >"$b"; echo "$b: updated"; fi
}

own=(compiler/selfhost/artex.ax)
if (( tests )); then own+=(compiler/selfhost/tests/*_tests.ax); fi
lint compiler/selfhost "${own[@]}"
lint lib/std lib/std/*.ax
lint apps/ledger apps/ledger/main.ax apps/ledger/tests/*_tests.ax
lint lib/sqlite lib/sqlite/lib.ax lib/sqlite/tests/*_tests.ax
lint apps/sqlite apps/sqlite/main.ax apps/sqlite/tests/*_tests.ax
if (( rc == 0 && ! update )); then echo "lint-own: no new findings"; fi
exit "$rc"
