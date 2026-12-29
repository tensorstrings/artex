#!/usr/bin/env bash
# Exercise `ax new` and the project commands (ADR-0181) through the public CLI, outside the
# source tree. The parent directory's name has a space and a quote: project paths must survive it.
set -euo pipefail
unset AX_MEMORY AX_GC AX_NATIVE_ONLY AX_NO_Z3
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/it's here"
kind=debug; [[ "${AX_BACKEND:-own}" != llvm ]] || kind=release
cd "$tmp/it's here"

die() { echo "project smoke: $*" >&2; [[ ! -f "$tmp/log" ]] || cat "$tmp/log" >&2; exit 1; }
# refused STATUS TEXT ARGS...: the command must exit with STATUS and print TEXT.
refused() {
  local want="$1" text="$2" rc=0
  shift 2
  "$ax" "$@" >"$tmp/log" 2>&1 || rc=$?
  [[ "$rc" == "$want" ]] || die "ax $* exited $rc, expected $want"
  grep -Fq -- "$text" "$tmp/log" || die "ax $* did not print: $text"
}

# Outside a project, a missing file stays a usage error.
for cmd in check run build test verify; do refused 1 "usage: axc $cmd" "$cmd"; done

# Unsafe names create nothing.
for name in '' . .. ../up /abs a/b -x --halp .hidden 'a b' 'a;b' '$(touch pwned)' "a'b" 9lives; do
  refused 1 'not a usable project name' new "$name"
done
refused 1 'usage: axc new' new
refused 1 'usage: axc new' new one two
[[ -z "$(ls -A)" ]] || die 'a refused `ax new` left files behind'

# Existing content is never touched; an empty directory is accepted.
mkdir full empty
echo keep >full/keep
echo file >plain
ln -s missing dangling
refused 1 'not empty' new full
refused 1 'not a directory' new plain
refused 1 'not a directory' new dangling
[[ "$(ls -A full)" == keep && "$(cat plain)" == file && ! -e missing ]] || die '`ax new` changed existing files'
"$ax" new empty >/dev/null
[[ -s empty/artex.pkg ]]

# The generated project is formatted and works as created, at the root and below it.
"$ax" new hello
refused 1 'not empty' new hello
"$ax" fmt --check hello
mkdir -p hello/deep/er
for dir in hello hello/deep/er hello/tests; do
  (
    cd "$dir"
    "$ax" check | grep -Fx ok >/dev/null || die "check in $dir"
    [[ "$("$ax" run)" == $'hello, world\n4' ]] || die "run in $dir"
    [[ "$("$ax" run --native-only -- 'Ada  L' ignored)" == $'hello, Ada  L\n4' ]] || die "run with arguments in $dir"
    "$ax" test >"$tmp/log" || die "test in $dir"
    grep -Fq 'project hello: 1 test file(s) passed' "$tmp/log" || die "test summary in $dir"
    "$ax" verify --strict --no-z3 >"$tmp/log" || die "verify in $dir"
    grep -Fq 'PROVED [native, checked]' "$tmp/log" || die "nothing proved in $dir"
    "$ax" build
  )
  hello/target/$kind/hello Bo | grep -Fx 'hello, Bo' >/dev/null || die "built program from $dir"
  [[ "$(cd hello && ls -A . target target/$kind)" == *$'target:\n.gitignore\n'"$kind"$'\n\ntarget/'"$kind"$':\nhello' && ! -e hello/main && "$(cat hello/target/.gitignore)" == '*' ]] ||
    die "the build left other files: $(ls -AR hello)"
  rm -r hello/target
done
(cd hello/deep && "$ax" build -o here && ./here | grep -Fx 'hello, world' >/dev/null && rm here && [[ ! -e ../target ]]) || die 'build -o in a project'
if command -v opt llc >/dev/null; then
  (cd hello/deep && [[ "$("$ax" run --release -- Cy)" == $'hello, Cy\n4' && -x ../target/release/hello && ! -e ../target/debug ]]) || die 'run --release'
fi
rm -rf hello/target

cd hello
printf 'use greet::{greeting}\n%s\n' 'fn main() -> i64 {
    var i := 1
    while i < 8 { print("${int_to_str(i)}=[${argv(i)}]") i := i + 1 }
    7
}' >args.ax
want=$'1=[a b]\n2=[]\n3=[$HOME \'"`]\n4=[--native-only]\n5=[--]\n6=[*]\n7=[]'
printf 'unit\n# comment\n\n  name=hello\nentry = args.ax\n' >artex.pkg
args=('a b' '' "\$HOME '\"\`" --native-only -- '*')
status=0
got="$("$ax" run -- "${args[@]}")" || status=$?
[[ "$status" == 7 && "$got" == "$want" ]] || die "project run arguments: exit $status: $got"
# The explicit form passes the same arguments, with or without the separator.
status=0
got="$("$ax" run args.ax -- "${args[@]}")" || status=$?
[[ "$status" == 7 && "$got" == "$want" ]] || die "file run arguments: exit $status: $got"
got="$("$ax" run args.ax x y)" || true
[[ "$got" == $'1=[x]\n2=[y]\n3=[]'* ]] || die "file run arguments without --: $got"

# Options: unknown ones, empty arguments and an output path naming a source file are refused.
cp main.ax main.saved
refused 1 'not an option' check --frobnicate
refused 1 'not an option' run --bogus -- x
refused 1 'usage: axc check' check ''
refused 1 'usage: axc verify' verify --strict ''
refused 1 'needs an output path' verify --cert main.ax
refused 1 'needs an output path' verify --receipt
cmp main.ax main.saved
rm main.saved
# an option a command does not have is refused, never ignored (artex-p6p)
printf 'fn main() -> i64 { 0 }\n' > "$PWD/opt.ax"
for bad in 'check --restrict' 'build --jsno' 'run --native' 'test --strict' 'verify --restricted'; do
  if out="$("$ax" $bad opt.ax 2>&1)"; then die "$bad was accepted"; fi
  grep -F 'is not an option of' <<<"$out" >/dev/null || die "$bad: $out"
done
if out="$("$ax" check opt.ax opt.ax 2>&1)"; then die 'a second file was ignored'; fi
[[ "$("$ax" check opt.ax)" == ok ]] || die 'plain check'
"$ax" run opt.ax --restrict || die "a program's own argument was refused"
rm -f opt.ax opt opt.ll opt.rt.ll
"$ax" verify --no-z3 --receipt out.json >/dev/null
grep -Fq artex-receipt-1 out.json

# Manifests: the bare marker works with the default entry; malformed ones name the line.
echo unit >artex.pkg
"$ax" check | grep -Fx ok >/dev/null
(cd tests && "$ax" test | grep -F 'project: 1 test file(s) passed' >/dev/null) || die 'bare marker test'
manifest() { printf "$1" >artex.pkg; refused 1 "$2" check; }
manifest 'unit\nentyr = main.ax\n' 'artex.pkg line 2: unknown key `entyr`'
manifest 'unit\nmain.ax\n' 'artex.pkg line 2: expected `key = value`'
manifest 'name = a\nname = b\n' 'line 2: `name` is given twice'
manifest 'name = ../x\n' 'not a usable project name'
for entry in ../main.ax /main.ax ./main.ax -x.ax 'a b.ax' '$(touch pwned).ax' main.txt ''; do
  printf 'entry = %s\n' "$entry" >artex.pkg
  refused 1 'not a usable entry' check
done
manifest 'entry = nothere.ax\n' 'has no source at its entry nothere.ax'
[[ ! -e pwned ]] || die 'a manifest value reached the shell'

# Every test file runs, and one failure fails the project. Nested projects and hidden
# directories are left alone.
printf 'name = hello\n' >artex.pkg
mkdir -p nested/tests .cache
echo unit >nested/artex.pkg
echo 'fn test_bad() -> i64 { 1 }' >nested/tests/bad_tests.ax
cp nested/tests/bad_tests.ax .cache/bad_tests.ax
cp nested/tests/bad_tests.ax a_tests.ax
refused 1 'project hello: 1 of 2 test file(s) FAILED' test
grep -Fq '==> tests/greet_tests.ax' "$tmp/log" || die 'a failing file stopped the later ones'
(cd nested/tests && refused 1 'project: 1 of 1 test file(s) FAILED' test)
# Chosen tests (ADR-0187): a file with nothing selected is skipped, and selecting nothing at all fails.
refused 1 'project hello: 1 of 1 test file(s) FAILED' test --failed
"$ax" test --only=greeting >"$tmp/log" || die 'a test chosen by name'
grep -Fq 'project hello: 1 test file(s) passed' "$tmp/log" || die 'only the file with the chosen test counts'
refused 1 'no test in project hello is selected' test --only=nosuch
"$ax" test --list | grep -Fx test_bad >/dev/null || die 'listing a project'
refused 1 'not an option' test --onyl=x
rm a_tests.ax tests/greet_tests.ax
refused 1 'no test files' test

# A contract the code does not meet fails the project's verification.
sed 's/if a > b { a }/if a < b { a }/' greet.ax >greet.new && mv greet.new greet.ax
refused 1 'REFUTED' verify --no-z3

# ── packages (ADR-0249) ──
cd "$tmp/it's here"
cp -r "$root/compiler/examples/packages" ex
rm -rf ex/*/target
(
  cd ex/shop
  [[ "$("$ax" run)" == $'total 18.05\ntwice 36.10' ]] || die 'the example of packages'
  "$ax" check | grep -Fx ok >/dev/null || die 'check with a dependency'
  "$ax" build && target/$kind/shop | grep -Fx 'total 18.05' >/dev/null || die 'build with a dependency'
  "$ax" verify --strict --no-z3 | grep -F 'to_cents: `result == euros * 100 + cents` — PROVED' >/dev/null || die "a dependency's contract"
  "$ax" test >"$tmp/log" || die 'test with a dependency'
  if grep -Fq money_tests "$tmp/log"; then die "a dependency's tests ran"; fi
  "$ax" doc main.ax | grep -F 'fn to_cents(euros, cents)' >/dev/null || die 'doc with a dependency'
  "$ax" expand --all main.ax | grep -F 'pub fn pad_left' >/dev/null || die 'expand with a dependency'
)
(cd ex/money && "$ax" test | grep -F 'project money: 1 test file(s) passed' >/dev/null) || die 'the tests of a dependency, run there'

# pkgs PATH TEXT...: a program `app` that needs `a`, which needs `b`; each PATH is a file that gets TEXT.
pkgs() {
  rm -rf app a b
  mkdir -p app a b
  printf 'name = app\ndep a = ../a\n' >app/artex.pkg
  printf 'use a::{af}\nuse util::{help}\nfn main() -> i64 { print(af(1) + help()) 0 }\n' >app/main.ax
  printf 'pub fn help() -> i64 { 1 }\npub fn bval(x: i64) -> i64 { x }\n' >app/util.ax
  printf 'name = a\npublic = more\ndep bee = ../b\n' >a/artex.pkg
  cat >a/lib.ax <<'AX'
use bee::{bf, bt, BT}
use util::{help}
pub fn af(x: i64) -> i64 { bf(x) + help() }
pub fn abt() -> BT { bt() }
fn hid(x: i64) -> i64 { x }
pub struct Pub { x: i64 }
struct Priv { y: i64 }
pub fn mk() -> Priv { Priv(y: 5) }
fn trip(p: Pub) -> i64 { p.x * 3 }
enum Hush { Quiet, Loud }
effect Whisper { whisper(i64) -> i64 }
pub effect Say { say(i64) -> i64 }
handler Hum for Say { say(x) => resume(x) }
let SECRET = 7
macro sec(x) = x + 1
AX
  echo 'pub fn help() -> i64 { 1000 }' >a/util.ax
  echo 'pub fn q() -> i64 { 7 }' >a/more.ax
  echo 'name = b' >b/artex.pkg
  printf 'pub struct BT { v: i64 }\npub fn bf(x: i64) -> i64 { x * 2 }\npub fn bt() -> BT { BT(v: 4) }\npub fn bval(b: BT) -> i64 { b.v }\nfn help() -> i64 { 5 }\n' >b/lib.ax
  while (( $# )); do mkdir -p "$(dirname "$1")"; printf '%s\n' "$2" >"$1"; shift 2; done
}
# bad TEXT PATH TEXT...: the program is refused with TEXT; the place is in PLACE.
bad() {
  local want="$1"; shift
  pkgs "$@"
  (cd app && refused 1 "$want" check) || exit 1
  grep -Fq -- "--> $place" "$tmp/log" || die "wrong place, expected $place"
}
good() { local want="$1"; shift; pkgs "$@"; [[ "$(cd app && "$ax" run 2>&1)" == "$want" ]] || die "expected $want: $(cd app && "$ax" run 2>&1)"; }

# two `util.ax`, three `help`; a dependency with its own dependency; one package reached in three ways
good 1003
# two packages and the program have types of the same names (stage 2)
good $'5 u\n[P(1), P(u), P(9)]' b/lib.ax $'pub struct P { s: Str }\npub fn bf(x: i64) -> P { P("u") }' \
  a/lib.ax $'use bee::{bf}\npub struct P { x: i64 }\npub fn af(p: P) -> Str { "${p.x + 4} ${bf(1).s}" }\npub fn other() -> Dyn { bf(1) }' \
  app/main.ax $'use a\nstruct P { z: i64 }\nfn main() -> i64 { print(a::af(a::P(1)))  print([a::P(1), a::other(), P(9)])  0 }'
good $'8\n2' app/artex.pkg $'dep a = ../a\ndep bb = ../b\ndep b2 = ../app/../b/' \
  app/main.ax $'use a::{abt}\nuse bb::{bval, BT}\nuse b2\nfn k(b: BT) -> i64 { b.v }\nfn main() -> i64 { print(k(abt()) + bval(abt())) print("${b2::bf(1)}") 0 }'
pkgs; ln -s ../b app/link
printf 'dep a = ../a\ndep c = ./link\n' >app/artex.pkg
printf 'use a::{abt}\nuse c::{BT}\nfn k(b: BT) -> i64 { b.v }\nfn main() -> i64 { print(k(abt())) 0 }\n' >app/main.ax
[[ "$(cd app && "$ax" run)" == 4 ]] || die 'a package through a symbolic link'
good $'7\n7' app/main.ax $'use a::more\nfn main() -> i64 { print(more::q()) print(a::more::q()) 0 }'
good 5 app/artex.pkg 'dep n = ./vendor/n' app/vendor/n/artex.pkg unit app/vendor/n/lib.ax 'pub fn z() -> i64 { 5 }' \
  app/main.ax $'use n::{z}\nfn main() -> i64 { print(z()) 0 }'
good 6 b/artex.pkg $'lib = src/top.ax\npublic = src::two' b/src/two.ax $'use src::top::{bf}\npub fn u() -> i64 { bf(3) }' \
  b/src/top.ax 'pub fn bf(x: i64) -> i64 { x * 2 }' app/artex.pkg 'dep b = ../b' app/main.ax $'use b\nuse b::src::two::{u}\nfn main() -> i64 { print(u()) 0 }'

# what a package does not let out
place=main.ax
# a constant after the `..` of a range is no field (artex-9197)
good 6 app/main.ax $'let TOP = 4\nfn main() -> i64 { var n := 0  for k in 0..TOP { n := n + k }  print(n)  0 }'
use() { bad "$1" app/main.ax "$2"; }
use '`a::util` is not a public module of the package `a`' $'use a::util::{help}\nfn main() -> i64 { help() }'
use '`hid` is not pub in `a`' $'use a::{hid}\nfn main() -> i64 { hid(1) }'
use '`hid` is not pub in `a`' $'use a\nfn main() -> i64 { a::hid(1) }'
use '`hid` is not pub in `a`' $'use a\nfn main() -> i64 { print("${a::hid(1)}") 0 }'
use '`hid` is not pub in `a`' $'use a\nfn main() -> i64 { Other::hid(1) }'
use '`af` is not imported from `a`' $'use a\nfn main() -> i64 { af(1) }'
use '`af` is not imported from `a`' $'use a\nfn main() -> i64 { a::af(1) + af(1) }'
use '`af` is not imported from `a`' $'use a\nfn main() -> i64 { print("${a::af(1)} ${af(1)}") 0 }'
use '`bval` is not imported from `util`' $'use a::{abt}\nuse util\nfn main() -> i64 { util::bval(1) + bval(abt()) }'
use '`Priv` is not pub in `a`' $'use a::{mk}\nfn k(p: Priv) -> i64 { p.y }\nfn main() -> i64 { k(mk()) }'
use '`trip` is not pub in `a`' $'use a::{Pub}\nfn main() -> i64 { Pub(x: 1).trip() }'
use '`Quiet` is not pub in `a`' $'use a\nfn main() -> i64 { let x = Quiet  0 }'
use '`whisper` is not pub in `a`' $'use a\nfn main() -> i64 { whisper(1) }'
use '`Hum` is not pub in `a`' $'use a\nfn main() -> i64 { with Hum { 1 } }'
use '`SECRET` is not pub in `a`' $'use a\nfn main() -> i64 { SECRET }'
use '`sec` is not pub in `a`' $'use a\nfn main() -> i64 { sec(1) }'
# ... nor what a dependency depends on
use 'cannot find the module `bee`' $'use bee::{bf}\nfn main() -> i64 { bf(1) }'
use '`BT` belongs to the package `b`, which this package does not name' $'use a::{abt}\nfn k(b: BT) -> i64 { b.v }\nfn main() -> i64 { k(abt()) }'
use '`bval` belongs to the package `b`' $'use a::{abt}\nfn main() -> i64 { abt().bval() }'
use '`bf` belongs to the package `b`' $'use a\nfn main() -> i64 { bf(1) }'
bad '`vendor/n` is a package of its own' app/vendor/n/artex.pkg unit app/vendor/n/lib.ax 'pub fn z() -> i64 { 5 }' \
  app/main.ax $'use vendor::n::lib::{z}\nfn main() -> i64 { z() }'

# artex.pkg: a name that shadows, a source that is no package, a circle, missing files
place=artex.pkg:2
bad 'has the name of a module here, `util.ax`' app/artex.pkg $'dep a = ../a\ndep util = ../b'
bad 'has the name of a directory here' app/artex.pkg $'dep a = ../a\ndep sub = ../b' app/sub/x.ax 'fn x() -> i64 { 0 }'
bad 'no directory `../nope`' app/artex.pkg $'dep a = ../a\ndep c = ../nope'
bad 'it has no `artex.pkg`' app/artex.pkg $'dep a = ../a\ndep c = ./sub' app/sub/x.ax 'fn x() -> i64 { 0 }'
bad 'may not replace the standard library' a/std/str.ax 'pub fn trim(s: Str) -> Str { s }'
bad '`public` names `gone`' app/artex.pkg $'dep a = ../a\npublic = gone'
bad '`lib` names `gone.ax`' app/artex.pkg $'dep a = ../a\nlib = gone.ax'
bad '`app` needs `app`' app/artex.pkg $'name = app\ndep me = ./'
place=../b/artex.pkg:2
bad '`a` needs `b`, `b` needs `a`' b/artex.pkg $'name = b\ndep a = ../a'
bad '`app` needs `a`, `a` needs `b`, `b` needs `app`' b/artex.pkg $'name = b\ndep app = ../app'
# errors in a dependency have its files and lines, on every command and for the editor
bad 'error[AX0038]: unknown key `frob`' b/artex.pkg $'name = b\n  frob = 1'
place=../b/lib.ax:2:28
bad 'Int * Str' b/lib.ax $'pub struct BT { v: i64 }\npub fn bf(x: i64) -> i64 { x * "a" }\npub fn bt() -> BT { BT(v: 4) }'
(cd app && refused 1 '"file":"../b/lib.ax","line":2,"col":28' check --json main.ax) || exit 1
refused 1 "it's here/b/lib.ax\",\"line\":2,\"col\":28" check --json "$PWD/app/main.ax"
pkgs b/lib.ax $'pub struct BT { v: i64 }\npub fn bf(x: i64) -> i64 { get([1], x) }\npub fn bt() -> BT { BT(v: 4) }'
(cd app && refused 1 '--> ../b/lib.ax:2:28' run) || exit 1
# a file given by name also needs a sound artex.pkg
pkgs app/artex.pkg 'dep a = https://example.com/a 1.4.0' app/x_tests.ax 'fn test_x() -> i64 { 0 }'
(cd app && export AX_OFFLINE=1 && refused 1 'is not on this machine' check main.ax && refused 1 'the network may not be used' run && refused 1 'the network may not be used' test x_tests.ax) || exit 1

# a test may use the private names of its own package only; its dependencies are left alone by `test` and `fmt`
pkgs app/own.ax 'fn mine() -> i64 { 0 }' app/x_tests.ax $'use own\nuse a::{af}\nfn test_x() -> i64 { mine() + af(0) - 1000 }' \
  app/dep/in/artex.pkg unit app/dep/in/lib.ax 'pub fn z()->i64 { 5 }' app/dep/in/bad_tests.ax 'fn test_bad() -> i64 { 1 }'
(cd app && "$ax" test >"$tmp/log" 2>&1) || die 'a test with a dependency'
grep -Fq '1 test file(s) passed' "$tmp/log" || die "a dependency's test ran"
"$ax" fmt app && grep -Fxq 'pub fn z()->i64 { 5 }' app/dep/in/lib.ax || die 'fmt changed a dependency'
"$ax" fmt app/dep/in && grep -Fxq 'pub fn z() -> i64 { 5 }' app/dep/in/lib.ax || die 'fmt of the package itself'
printf 'use a\nfn test_x() -> i64 { a::hid(0) }\n' >app/x_tests.ax
(cd app && refused 1 '`hid` is not pub in `a`' test) || exit 1
printf 'use own\nuse a\nfn test_x() -> i64 { hid(0) }\n' >app/x_tests.ax
echo 'fn hid(x: i64) -> i64 { x }' >app/own.ax
(cd app && refused 1 '`hid` is not imported from `own`' test) || exit 1
printf 'use own::{hid}\nuse a\nfn test_x() -> i64 { hid(0) }\n' >app/x_tests.ax
(cd app && "$ax" test >/dev/null) || die 'a private name of the own package, imported'

# the program's own `std` serves its dependencies, with a warning
pkgs app/std/str.ax 'pub fn trim(s: Str) -> Str { "mine" }' a/more.ax $'use std::str::{trim}\npub fn q() -> Str { trim(" x ") }' \
  app/main.ax $'use a::more::{q}\nfn main() -> i64 { print(q()) 0 }'
(cd app && "$ax" run >"$tmp/log" 2>&1) || die "the program's own std"
grep -Fxq mine "$tmp/log" && grep -Fq 'warning[AX0038]' "$tmp/log" || die "the program's own std"
echo "project smoke: new, check, run, build, test, verify, manifests and packages passed"
