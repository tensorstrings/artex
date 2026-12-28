#!/usr/bin/env bash
# File names are data, never shell or Artex code (artex-o9u.1). Drives every file-taking command
# over names that would run `touch PWNED` if one reached a shell, clang's option parser or the
# generated test runner unquoted. Run by native-smoke.sh.
set -euo pipefail
unset AX_MEMORY AX_GC AX_JIT AX_JIT_DIR AX_NATIVE_ONLY
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
source "$root/scripts/native-host.sh"
axc="$root/compiler/target/native/axc"
[[ "$ax" == "$root/scripts/ax" ]] || axc="$(dirname "$ax")/../libexec/artex/axc"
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
echo 'fn main() -> i64 { print("arg:${argv(1)}.")  0 }' > args.src
# One LSP session over the file $1, its URI percent-encoded byte by byte.
lsp() {
  local uri body
  uri="file://$(printf %s "$PWD/$1" | od -An -v -tx1 | tr -d ' \n' | sed 's/../%&/g')"
  for body in '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
    '{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"'"$uri"'","languageId":"artex","version":1,"text":"fn main() -> i64 { nope() }"}}}' \
    '{"jsonrpc":"2.0","id":2,"method":"shutdown"}' '{"jsonrpc":"2.0","method":"exit"}'; do
    printf 'Content-Length: %d\r\n\r\n%s' "${#body}" "$body"
  done | "$ax" lsp
}
# A handler that resumes twice around a store through a parameter needs the interpreter (ADR-0252): the embedded build and the interpreter child.
cat > dynamic.src <<'EOF'
effect Ask { gr[2] ask() -> i64 }
handler H for Ask { ask() => resume(1) + resume(99) }
fn put(p: i64, v: i64) -> i64 { store64(p, 0, v)  v }
fn body() -> i64 performs ask { print("start")  let p = mem_alloc(8)  let a = put(p, ask())  a + 1 }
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
  expect 0 "$ax" check --restricted "$f"
  expect 0 "$ax" emit "$f";               has '@ax_main'
  expect 0 "$ax" doc "$f";                has 'fn id(x'
  expect 0 "$ax" spec "$f"
  expect 0 lsp "$f";                      has 'nope'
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
  # The name as a program argument, a test selector and a directory in front of a used module.
  cp args.src args.ax
  expect 0 "$ax" run args.ax "$name";     has "arg:${name%%$'\n'*}"
  cp native.src sel.ax
  expect 1 "$ax" test --only="$name" sel.ax
  mkdir "./dir$name"
  echo 'pub fn seven() -> i64 { 7 }' > "./dir$name/m.ax"
  printf 'use m::{seven}\nfn main() -> i64 { seven() }\n' > "./dir$name/main.ax"
  expect 7 "$ax" run "dir$name/main.ax"
  expect 1 "$ax" new "$name;"
  rm -rf "./dir$name" "./$name" "./$name".*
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
# A newline in a directory name must not split a path in two: the second half here is victim.ax.
echo 'fn main()->i64 { 0 }' > victim.ax
mkdir -p "$tmp/tree/x"$'\n'"$tmp"
cp victim.ax "$tmp/tree/x"$'\n'"$tmp/victim.ax"
expect 0 "$ax" fmt tree
expect 1 "$ax" fmt --check victim.ax;  has 'would reformat'
# Nor may it end the comment that names a call site in the Lean export, whose `#eval` runs.
d=$'lean\n#eval 1\n'
mkdir "./$d" lean.out
echo 'pub fn pos(x: i64 where x > 0) -> i64 { x } pub fn c() -> i64 { pos(3) }' > "./$d/m.ax"
printf 'use m::{c}\nfn main() -> i64 { c() }\n' > "./$d/main.ax"
expect 0 "$ax" verify --lean lean.out "$d/main.ax"
grep -Fq 'lean\n#eval 1\n' lean.out/main.lean || fail 'the Lean export does not name the call site'
if grep -q '^#eval 1$' lean.out/main.lean; then fail 'a directory name became Lean code'; fi
# Or break the certificate file's JSON.
expect 0 "$ax" verify --cert cert.json "$d/m.ax"
grep -Fq '"file": "lean\n#eval 1\n/m.ax"' cert.json || fail 'a file name broke the certificate JSON'
expect 1 "$ax" fmt --bogus;  has 'no such file or directory: --bogus'

# A program's own system() call stays a shell command.
echo 'fn main() -> i64 { system("echo from-$(echo shell); exit 5") }' > user.ax
expect 5 "$ax" run user.ax;  has 'from-shell'

# The solver's query file lives under $TMPDIR (a nonlinear goal reaches z3 when it is installed).
odd="$tmp/t'\$(touch PWNED) x"
mkdir "$odd"
echo 'fn sq(x: i64 where x >= 0 && x <= 9) -> i64 where result >= 0 { x * x * x } fn main() -> i64 { 0 }' > nonlinear.ax
TMPDIR="$odd" expect 0 "$ax" verify nonlinear.ax

# Paths from the environment: the runtime's sources, the object cache, prebuilt runtime objects.
# rt.o counts only next to a copy of the rt.ax it was built from; without it, env.rt.ll is emitted.
cp "$root"/compiler/selfhost/{rt,gc}.ax "$(dirname "$axc")/rt.o" "$odd/"
cp native.src env.ax
expect 0 env AX_GC=1 AX_RT_SRC="$odd/rt.ax" AX_GC_SRC="$odd/gc.ax" AX_RT_CACHE="$odd" "$axc" build env.ax
[[ ! -e env.rt.ll ]] || fail 'the prebuilt runtime was not used'
[[ ! -e env.gc.ll ]] || rm env.gc.ll
"$axc" emit-gc "$odd/gc.ax" > "$odd/gc.ll"
expect 0 env AX_GC=1 AX_RT_LIB="$odd/rt.o" AX_GC_LIB="$odd/gc.ll" AX_RT_CACHE=/dev/null/disabled "$axc" build env.ax
expect 7 ./env

# The JIT executes what it loads: its default cache must be a directory only this user can write.
# interp-run is the interpreter child itself; a unit that falls back from `ax run` has a function with
# no native form, which the whole-unit JIT cannot compile.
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
if [[ "$AX_HOST" == darwin-arm64 ]]; then
[[ -n "$(find "$cache" -prune -type d -perm 700)" ]] || fail 'the JIT cache is not a 0700 directory'
[[ -n "$(find "$cache" -name 'ax_jit_*.so')" ]] || fail 'the JIT did not use its private cache'
if grep -Fq 'JIT off' log; then fail 'the JIT refused its own cache'; fi
chmod 777 "$cache"
jit;  has 'JIT off'
rm -rf "$cache"; mkdir -m 700 "$tmp/elsewhere"; ln -s "$tmp/elsewhere" "$cache"
jit;  has 'JIT off'
[[ -z "$(ls -A "$tmp/elsewhere")" ]] || fail 'the JIT followed a planted symlink'
rm "$cache"
else
  # our own backend compiles in memory
  [[ ! -e "$cache" ]] || fail 'the JIT left files'
fi

echo "hostile names: ${#names[@]} names through every command; nothing executed"
