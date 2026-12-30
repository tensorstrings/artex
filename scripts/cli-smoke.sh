#!/usr/bin/env bash
# The command line outside a project (ADR-0247): `ax f.ax`, `-c`, `-`, `-o`, `--release`, `--version` and help.
set -euo pipefail
unset AX_MEMORY AX_GC AX_NATIVE_ONLY AX_BACKEND
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/tmp" "$tmp/it's here"
export TMPDIR="$tmp/tmp"
cd "$tmp/it's here"
die() { echo "cli smoke: $*" >&2; exit 1; }
# is WANT-STATUS WANT-TEXT ARGS...: exactly this output (both streams) and this exit status
is() {
  local want="$1" text="$2" got rc=0
  shift 2
  got="$("$ax" "$@" 2>&1)" || rc=$?
  [[ "$rc" == "$want" && "$got" == "$text" ]] || die "ax $*: exit $rc, output: $got"
}
# has WANT-STATUS TEXT ARGS...: the output contains it
has() {
  local want="$1" text="$2" got rc=0
  shift 2
  got="$("$ax" "$@" 2>&1)" || rc=$?
  [[ "$rc" == "$want" && "$got" == *"$text"* ]] || die "ax $*: exit $rc, no \"$text\" in: $got"
}
# the files here, and nothing left in the directory for temporary files
left() { [[ "$(ls | tr '\n' ' ')" == "$1 " ]] || die "files: $(ls)"; [[ -z "$(ls -A "$TMPDIR")" ]] || die "temporary files left: $(ls "$TMPDIR")"; }

cat >args.ax <<'A'
#!/usr/bin/env ax
use helper::{twice}
fn main() -> i64 {
    var i := 1
    while i < 5 { print("${i}=[${argv(i)}]") i := i + 1 }
    twice(3)
}
A
echo 'pub fn twice(n: i64) -> i64 { n * 2 }' >helper.ax
want=$'1=[a b]\n2=[]\n3=[--release]\n4=[$x \'"]'
given=('a b' '' --release "\$x '\"")

# a program at once: its arguments, its exit status, no files
is 6 "$want" args.ax "${given[@]}"
is 6 "$want" ./args.ax "${given[@]}"
is 6 $'1=[--]\n2=[-o]\n3=[x]\n4=[]' args.ax -- -o x
left 'args.ax helper.ax'
cp args.ax script; chmod +x script
has 1 'no such file' ./nothing.ax
has 1 'error' ./
rm script
# the runner's line keeps its place in positions and in the formatter
printf '#!/usr/bin/env ax\nfn main() -> i64 { nope }\n' >bad.ax
has 1 'bad.ax:2:20' bad.ax
printf '#!/usr/bin/env   ax\nfn main()->i64{\n0\n}\n' >f.ax
"$ax" fmt f.ax
[[ "$(head -n 1 f.ax)" == '#!/usr/bin/env   ax' ]] || die 'fmt changed the first line'
"$ax" fmt --check f.ax; "$ax" fmt --verify f.ax >/dev/null
is 0 ok check f.ax
rm bad.ax f.ax

# a piece of code
is 0 'hi 3' -c 'print("hi ${1 + 2}")'
is 0 $'6\n1 [a b]' -c 'use helper::{twice} print(twice(3)) print("1 [${argv(1)}]")' 'a b'
is 0 '[4, 2]' -c $'use helper::{twice}\nuse std::list::{reverse}\nlet xs = [2, twice(2)]\nprint(reverse(xs))  // done'
is 7 whole -c 'fn main() -> i64 { print("whole") 7 }'
has 1 '<command>.ax:2:' -c $'let a = 1\nprint(nope)'
has 1 usage -c
left 'args.ax helper.ax'
[[ "$(printf 'use helper::{twice}\nprint(twice(4))' | "$ax" -)" == 8 ]] || die 'ax -'
[[ "$(printf 'print(argv(1))' | "$ax" - x)" == x ]] || die 'ax - with an argument'
[[ "$(printf 'print(5)' | "$ax")" == 5 ]] || die 'a program from a pipe'
"$ax" </dev/null || die 'an empty program'
[[ "$(echo typed | "$ax" -c 'print("got ${read_line()}")')" == 'got typed' ]] || die 'standard input of a piece of code'
left 'args.ax helper.ax'

# -o: the program goes there, nothing else does, and what was there and is not the program stays
echo mine >out.ll
is 0 'ax: built out' build -o out args.ax
[[ "$(cat out.ll)" == mine ]] || die '-o changed out.ll'
left 'args.ax helper.ax out out.ll'
rc=0; ./out >/dev/null || rc=$?; [[ $rc == 6 ]] || die 'the built program'
is 0 'ax: built out' build args.ax -o out
is 6 "$want" run -o ./out args.ax "${given[@]}"
is 6 $'1=[-o]\n2=[x]\n3=[-O]\n4=[]' run -o out args.ax -o x -O
rm out out.ll
mkdir d
has 1 'that is a directory' build -o d args.ax
has 1 'there is no such directory' build -o no/out args.ax
has 1 'needs an output path' build args.ax -o helper.ax
has 1 'needs an output path' build args.ax -o
has 1 'needs an output path' build -o --release args.ax
has 1 'not an option of `test`' test -o out args.ax
has 1 'not an option of `check`' check -O args.ax
has 1 'not an option of `build`' build -O3 args.ax
rmdir d
printf 'fn main() -> i64 { nope }\n' >bad.ax
has 1 error build -o out bad.ax
rm bad.ax
left 'args.ax helper.ax'
if [[ "$("$ax" build --backend=llvm -o out args.ax 2>&1)" == 'ax: built out' ]]; then
  for o in --release -O -O2; do is 6 "$want" run $o -o out args.ax "${given[@]}"; done
  is 0 'ax: built out' build -O args.ax -o out
  cp out fast; "$ax" build -o out --release --backend=own args.ax >/dev/null
  if cmp -s out fast; then die '--backend=own does not win over --release'; fi
  rm out fast
else rm -f out; has 1 'opt and llc' build --release -o out args.ax; fi
left 'args.ax helper.ax'

# a program that needs the interpreter (its block runs twice, with a kept function in it): the same in every form, its arguments too
cat >late.ax <<'A'
effect Ask { gr[2] ask() -> i64 }
handler H(n: i64) for Ask { ask() => { let first = resume(n)  resume(first - 1) } }
struct Cb { f: (i64) -> i64 }
fn main() -> i64 {
    let cb = Cb(fn(x) => x + ask())
    print(with H(5) { (cb.f)(1) })
    print(argv(1))
    3
}
A
[[ "$("$ax" check --native late.ax 2>&1)" == 'not native: '* ]] || die 'late.ax compiles natively now; these tests need a program that does not'
has 3 $'6\nx y' late.ax 'x y'
has 3 $'6\nx y' -c "$(cat late.ax)" 'x y'
[[ "$("$ax" - z <late.ax)" == *$'6\nz' ]] || die 'the interpreter from standard input'
has 0 'ax: built out' build -o out late.ax
[[ "$(./out q)" == *$'6\nq' ]] || die 'the built interpreter program'
# errors, warnings and notes on standard error; on standard output what the command was asked for
[[ "$("$ax" run late.ax q 2>note)" == $'6\nq' ]] || die 'the note of `ax run` is in the output of the program'
grep -q '^note: not AOT-native' note || die 'no note'
echo 'fn main() -> i64 { "a" + nothing }' >bad.ax
for c in check run build emit verify; do
  if got="$("$ax" "$c" bad.ax 2>note)"; then die "$c accepted bad.ax"; fi
  [[ -z "$got" ]] && grep -q '^error\[AX' note || die "the error of $c: output: $got"
done
if got="$("$ax" check --json bad.ax 2>note)"; then die '--json accepted bad.ax'; fi
[[ "$got" == '{"code":'* && ! -s note ]] || die "the errors of --json: $got"
[[ "$("$ax" check args.ax 2>/dev/null)" == ok ]] || die 'ok is not on standard output'
# a program that dies: its output on standard output, the error on standard error, compiled and interpreted
printf 'fn main() -> i64 {\n    print("one")\n    get([1], 5)\n}\n' >dies.ax
{ sed -n 1,3p late.ax; printf 'fn main() -> i64 {\n    let cb = Cb(fn(x) => x + ask())\n    with H(5) { (cb.f)(1) }\n    print("one")\n    get([1], 5)\n}\n'; } >late2.ax
for f in dies late2; do
  got="$("$ax" run $f.ax 2>note)" && die "$f.ax did not die"
  [[ "$got" == one ]] && grep -q '^error: index 5 out of bounds' note || die "$f.ax: output: $got; errors: $(cat note)"
done
grep -q '^note: not AOT-native' note || die 'late2.ax compiles natively'
rm late.ax out bad.ax note dies.ax late2.ax dies dies.ll
left 'args.ax helper.ax'

# the linter (ADR-0253): the report is on standard output, and only an error or --deny-warnings makes the status 1
printf 'fn main() -> i64 {\n    let a = 1 + 2\n    0\n}\n' >lint.ax
[[ "$("$ax" lint lint.ax 2>/dev/null)" == 'warning[unread]: '*'lint: 0 errors, 1 warning' ]] || die 'ax lint'
if "$ax" lint --deny-warnings lint.ax >/dev/null; then die 'ax lint --deny-warnings'; fi
rm lint.ax
left 'args.ax helper.ax'

# help and version
has 0 'ax -c' help
has 0 'ax -c' --help
[[ "$("$ax" build --help)" == '    ax build '* && "$("$ax" help build)" == "$("$ax" build -h)" ]] || die 'help for build'
if "$ax" build --help | grep -E '^    ax +(run|check)' >/dev/null; then die 'help for build shows other commands'; fi
for c in new check lint build run test emit doc explain fmt lsp verify spec repl expand algebra restricted; do
  [[ -n "$("$ax" help $c)" ]] || die "no help for $c"
done
has 2 'no help for' help nonsense
has 2 'unknown command' nonsense
[[ "$("$ax" --version)" == 'ax '* && "$("$ax" -V)" == "$("$ax" --version)" ]] || die version
echo 'cli smoke: OK'
