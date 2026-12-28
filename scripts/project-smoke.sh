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
echo "project smoke: new, check, run, build, test, verify and manifests passed"
