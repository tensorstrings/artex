#!/usr/bin/env bash
# File names are data, never shell or Artex code (artex-o9u.1). Drives every file-taking command
# over names that would run `touch PWNED` if one reached a shell, clang's option parser or the
# generated test runner unquoted. Run by native-smoke.sh.
set -euo pipefail
unset AX_MEMORY AX_GC AX_JIT AX_JIT_DIR AX_NATIVE_ONLY
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export TMPDIR="$tmp"

fail() { echo "hostile-names: FAIL — $*" >&2; [[ -f log ]] && cat log >&2; exit 1; }
# expect STATUS COMMAND...: exact exit status, output in ./log, and nothing executed from a name.
expect() {
  local want="$1" rc=0; shift
  "$@" >log 2>&1 || rc=$?
  [[ "$rc" == "$want" ]] || fail "exit $rc, expected $want: $*"
  if [[ -n "$(find . -name 'PWNED*')" ]]; then fail "a file name was executed: $*"; fi
}
has() { grep -Fq -- "$1" log || fail "output lacks: $1"; }

cat > native.src <<'EOF'
fn id(x: i64) -> i64 where result == x { x }
fn test_id() -> i64 { id(0) }
fn main() -> i64 { print("ran:native")  id(7) }
EOF
# A non-tail resume around I/O needs the interpreter: the embedded build and the interpreter child.
cat > dynamic.src <<'EOF'
effect Ask { ask() -> i64 }
handler H for Ask { ask() => { let r = resume(1)  r + 100 } }
fn body() -> i64 performs ask { print("start")  let a = ask()  a + 1 }
fn test_body() -> i64 { with H { body() } - 102 }
fn main() -> i64 { print("ran:dynamic")  with H { body() } - 95 }
EOF

names=(
  'plain'
  'two words'
  "it's"
  'dq"dq'
  'a$(touch PWNED)'
  'a`touch PWNED`'
  'a;touch PWNED;b'
  'a&touch PWNED&b'
  'a|touch PWNED'
  "q';touch PWNED;'"
  'q";touch PWNED;"'
  'h${system("touch PWNED")}'
  'back\slash'
  'glob*?[a]'
  '~'
  '#hash'
  '-dash'
  '-o'
  '@response'
  $'new\nline'
)
for name in "${names[@]}"; do
  f="$name.ax"
  cp native.src "./$f"
  expect 0 "$ax" check "$f"
  expect 0 "$ax" check --native "$f";     has 'compiles natively'
  expect 0 "$ax" verify --strict "$f";    has 'PROVED'
  expect 0 "$ax" test --native-only "$f"; has '1 passed, 0 failed'
  expect 7 "$ax" run --native-only "$f";  has 'ran:native'
  rm -f "./$name" "./$name.ll"
  expect 0 "$ax" build --native-only "$f"
  [[ -x "./$name" ]] || fail "build made no executable for: $name"
  expect 7 "./$name";                     has 'ran:native'
  echo 'fn main()->i64 { 0 }' > "./$f"
  expect 1 "$ax" fmt --check "$f";        has 'would reformat'
  expect 0 "$ax" fmt "$f"
  [[ "$(cat "./$f")" == 'fn main() -> i64 { 0 }' ]] || fail "fmt did not format: $name"
  rm -f "./$name" "./$name".*
done

for name in 'd$(touch PWNED) x' "d';touch PWNED;'" '-dyn'; do
  cp dynamic.src "./$name.ax"
  expect 7 "$ax" run "$name.ax";   has 'ran:dynamic';  has 'not AOT-native'
  expect 0 "$ax" test "$name.ax";  has '1 passed, 0 failed'
  expect 0 "$ax" build "$name.ax"; has 'not AOT-native'
  expect 7 "./$name";              has 'ran:dynamic'
  cp native.src "./$name.ax"
  AX_GC=1 expect 7 "$ax" run "$name.ax"      # links the collector next to the hostile stem
  expect 0 "$ax" verify --receipt "$name.json" --cert "$name.cert" "$name.ax"
  digests="$(grep -Eo '"sha256": "[0-9a-f]{64}"' "./$name.json" | wc -l)"
  [[ "$digests" -ge 2 ]] || fail "receipt lacks the input digests: $name"
done

# A name that reads as a flag is refused by name; ./ reaches the file.
cp native.src ./--flag.ax
expect 1 "$ax" run --flag.ax;  has 'is not an option of'
expect 7 "$ax" run ./--flag.ax

# Directories go through find.
for d in 'dir $(touch PWNED)' "dir';touch PWNED;'" '-delete' '(paren'; do
  mkdir "./$d"
  echo 'fn main()->i64 { 0 }' > "./$d/x.ax"
  expect 1 "$ax" fmt --check "$d";  has 'would reformat'
  expect 0 "$ax" fmt "$d"
  expect 0 "$ax" fmt --check "$d"
done
expect 1 "$ax" fmt --bogus;  has 'no such file or directory: --bogus'

# A program's own system() call stays a shell command.
echo 'fn main() -> i64 { system("echo from-$(echo shell); exit 5") }' > user.ax
expect 5 "$ax" run user.ax;  has 'from-shell'

# The solver's query file lives under $TMPDIR (a nonlinear goal reaches z3 when it is installed).
odd="$tmp/t'\$(touch PWNED) x"
mkdir "$odd"
echo 'fn sq(x: i64 where x >= 0 && x <= 9) -> i64 where result >= 0 { x * x * x } fn main() -> i64 { 0 }' > nonlinear.ax
TMPDIR="$odd" expect 0 "$ax" verify nonlinear.ax

# The JIT executes what it loads: its default cache must be a directory only this user can write.
# interp-run is the interpreter child itself; a unit that falls back from `ax run` has a function with
# no native form, which the whole-unit JIT cannot compile.
source "$root/scripts/native-host.sh"
axc="$root/compiler/target/native/axc"
[[ "$ax" == "$root/scripts/ax" ]] || axc="$(dirname "$ax")/../libexec/artex/axc"
cat > jit.ax <<'EOF'
fn hot(n: i64) -> i64 { n * 3 + 1 }
fn main() -> i64 {
    var t := 0
    for i in 0..50 { t := t + hot(i) }
    print("total:${int_to_str(t)}")
    0
}
EOF
cache="$odd/ax_jit_who"
jit() { expect 0 env -u AX_JIT_DIR AX_JIT=1 USER=who TMPDIR="$odd" "$axc" interp-run jit.ax;  has 'total:3725'; }
jit
[[ -n "$(find "$cache" -prune -type d -perm 700)" ]] || fail 'the JIT cache is not a 0700 directory'
[[ -n "$(find "$cache" -name 'ax_jit_*.so')" ]] || fail 'the JIT did not use its private cache'
if grep -Fq 'JIT off' log; then fail 'the JIT refused its own cache'; fi
chmod 777 "$cache"
jit;  has 'JIT off'
rm -rf "$cache"; mkdir -m 700 "$tmp/elsewhere"; ln -s "$tmp/elsewhere" "$cache"
jit;  has 'JIT off'
[[ -z "$(ls -A "$tmp/elsewhere")" ]] || fail 'the JIT followed a planted symlink'
rm "$cache"

echo "hostile names: ${#names[@]} names through check, verify, test, run, build and fmt; nothing executed"
