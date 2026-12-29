#!/usr/bin/env bash
# Packages from git repositories (ADR-0249, stage 3), with repositories in a temporary directory: no network.
#   scripts/packages-smoke.sh
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd -P)"; ax="$root/scripts/ax"
d="$(mktemp -d)"; trap 'rm -rf "$d"' EXIT
export XDG_CACHE_HOME="$d/cache" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
unset AX_OFFLINE AX_LOCKED
bad=0
no() { bad=$((bad + 1)); echo "FAIL: $1"; [ $# -lt 2 ] || printf '%s\n' "$2" | head -n 12 | sed 's/^/    /'; }
# has NAME TEXT PATTERN; ok NAME cmd..; refused NAME PATTERN cmd..
has() { case "$2" in *"$3"*) ;; *) no "$1: no \`$3\` in" "$2" ;; esac; }
ok() { local n="$1" o; shift; o="$("$@" 2>&1)" || no "$n: exit $?" "$o"; out="$o"; }
refused() { local n="$1" p="$2" o; shift 2; if o="$("$@" 2>&1)"; then no "$n: accepted" "$o"; else has "$n" "$o" "$p"; fi; out="$o"; }
repo() { git init -q -b main "$d/$1"; }
# release REPO VERSION: commits what is there and tags it
release() { git -C "$d/$1" add -A && git -C "$d/$1" commit -qm "$2" --allow-empty && git -C "$d/$1" tag "v$2"; }
app() { mkdir -p "$d/$1"; printf 'name = %s\nentry = main.ax\n' "$1" > "$d/$1/artex.pkg"; cd "$d/$1"; }

# json 1.0.0, 1.2.0, 1.3.0-beta.1, 2.0.0; num needs json 1.2.0
repo json
pkg() { printf 'name = json\nversion = %s\npublic = num\n' "$1" > "$d/json/artex.pkg"; printf 'pub fn number() -> i64 { %s }\n' "$2" > "$d/json/num.ax"; release json "$1"; }
pkg 1.0.0 100; echo '# json' > "$d/json/README.md"; echo secret > "$d/json/.env"; echo 'int x;' > "$d/json/x.c"
pkg 1.2.0 120; pkg 1.3.0-beta.1 130; pkg 2.0.0 200
json="file://$d/json"
repo calc
calc() { printf 'name = calc\nversion = %s\npublic = calc\ndep json = %s %s\n' "$1" "https://example.invalid/json" "$2" > "$d/calc/artex.pkg"; printf 'use json::num::{number}\npub fn twice() -> i64 { number() * 2 }\n' > "$d/calc/calc.ax"; release calc "$1"; }
calc 0.3.1 1.0.0
calcu="file://$d/calc"
main() { printf 'use json::num::{number}\nfn main() -> i64 { print(number())  0 }\n' > main.ax; }

# ── add, run, the lock file, what is in the cache
app a; main
ok "add, a version" "$ax" add "$json" 1.0.0
has "artex.pkg" "$(cat artex.pkg)" "dep json = $json 1.0.0"
has "the version asked for is a minimum; add takes it" "$(cat artex.lock)" "json 1.0.0 $json "
ok "run" "$ax" run; [ "$out" = 100 ] || no "run says $out"
ok "update" "$ax" update; has "update" "$out" "json 1.0.0 -> 1.2.0"
ok "run after update" "$ax" run; [ "$out" = 120 ] || no "run after update says $out"
ok "nothing newer" "$ax" update json; has "nothing newer" "$out" "nothing newer"
hash="$(sed -n 's/.*sha256:\([0-9a-f]*\) .*/\1/p' artex.lock)"; p="$XDG_CACHE_HOME/artex/pkg/$hash"
[ "$(cd "$p" && find . -type f | LC_ALL=C sort | tr '\n' ' ')" = "./README.md ./artex.pkg ./num.ax " ] || no "files in the package" "$(find "$p")"
[ "$(cd "$p" && LC_ALL=C sha256sum README.md artex.pkg num.ax | sha256sum | cut -c1-64)" = "$hash" ] || no "the hash is not what sha256sum says"
[ -z "$(find "$p" -type f -perm /222)" ] || no "a package file can be written"
[ -z "$(find "$XDG_CACHE_HOME" -name 'tmp.*')" ] || no "a temporary directory is left"
ok "tree" "$ax" tree; has "tree" "$out" "└── json 1.2.0"
refused "add twice" "has this package already" "$ax" add "$json"

# ── an empty cache: fetched again, the same bytes; without the network an error
cp artex.lock lock0; mv "$XDG_CACHE_HOME" "$d/cache0"
refused "offline, empty cache" "may not be used" env AX_OFFLINE=1 "$ax" run
ok "run fills the cache" env AX_LOCKED=1 "$ax" check main.ax; cmp -s artex.lock lock0 || no "artex.lock changed"
ok "offline, full cache" env AX_OFFLINE=1 "$ax" run
ok "install" "$ax" install --locked; has "install" "$out" "1 package from repositories, all here"

# ── an edit of artex.pkg; --locked refuses it
cp artex.pkg pkg0; sed -i.b 's/ 1\.0\.0$/ 2.0.0/' artex.pkg
refused "locked, an edit" "--locked" "$ax" install --locked
ok "an edit" "$ax" run; has "an edit" "$out" 200; has "an edit, the lock" "$(cat artex.lock)" "json 2.0.0"
[ "$(grep -c json artex.lock)" = 1 ] || no "the old version stays in the lock" "$(cat artex.lock)"
cp pkg0 artex.pkg; cp lock0 artex.lock

# ── versions: the newest full release; a pre-release only when named; a commit
app b; ok "add the newest" "$ax" add "$json"; has "newest" "$(cat artex.pkg)" " 2.0.0"
app b2; ok "add a pre-release" "$ax" add "$json" 1.3.0-beta.1 --as j; has "pre-release" "$(cat artex.lock)" "json 1.3.0-beta.1"
has "--as" "$(cat artex.pkg)" "dep j = "
refused "no such version" "the newest is 2.0.0" "$ax" add "$json" 7.0.0 --as k
c="$(git -C "$d/json" rev-parse v1.0.0)"
app b3; main; ok "add a commit" "$ax" add "$json" "$c"; ok "run a commit" "$ax" run; [ "$out" = 100 ] || no "commit says $out"
has "the lock of a commit" "$(cat artex.lock)" "json - $json $c sha256:"

# ── a package that needs a package; `local`; `min`; remove
app c; printf 'use calc::calc::{twice}\nfn main() -> i64 { print(twice())  0 }\n' > main.ax
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.$json.insteadOf" GIT_CONFIG_VALUE_0="https://example.invalid/json" GIT_ALLOW_FILE=1
cat > "$d/git" <<S
#!/bin/sh
# https://example.invalid stands for the repository in the temporary directory
GIT_ALLOW_PROTOCOL="\$GIT_ALLOW_PROTOCOL:file" exec $(command -v git) "\$@"
S
chmod +x "$d/git"; mkdir "$d/bin"; mv "$d/git" "$d/bin/git"; old="$PATH"; export PATH="$d/bin:$PATH"
ok "add, with one below" "$ax" add "$calcu"; has "both" "$(cat artex.lock)" "json 1.2.0 https://example.invalid/json"
ok "run, with one below" "$ax" run; has "run" "$out" 240
printf 'min https://example.invalid/json = 1.3.0\n' >> artex.pkg; refused "min, not there" "no version 1.3.0 or newer" "$ax" run
sed -i.b '/^min/d' artex.pkg
cp -r "$d/json" "$d/mine"; printf 'pub fn number() -> i64 { 7 }\n' > "$d/mine/num.ax"
printf 'dep json = https://example.invalid/json 1.0.0\nlocal json = ../mine\n' >> artex.pkg
ok "local" "$ax" run; has "local" "$out" 14; ok "tree, local" "$ax" tree; has "tree, local" "$out" "../mine/ (local)"
sed -i.b '/^local/d' artex.pkg
ok "remove" "$ax" remove calc; [ "$(cat artex.pkg | grep -c calc)" = 0 ] || no "remove left" "$(cat artex.pkg)"
ok "remove the last" "$ax" remove json; [ "$(cat artex.lock)" = "lock = 1" ] || no "lock after remove" "$(cat artex.lock)"
refused "remove what is not there" "no \`dep json\`" "$ax" remove json
export PATH="$old"

# ── a tag that moves, a repository that changes, with and without the memory of this machine
app e; main; ok "add" "$ax" add "$json" 1.2.0
git -C "$d/json" tag -f v1.2.0 v1.0.0 > /dev/null 2>&1
rm -rf "$p"; refused "a moved tag" "the tag was moved" "$ax" run
rm artex.lock; refused "a moved tag, no lock" "the tag was moved" "$ax" run
rm -rf "$XDG_CACHE_HOME"; cp ../a/artex.lock .; refused "a moved tag, a new machine" "not what \`artex.lock\` names" "$ax" run
[ -z "$(ls "$XDG_CACHE_HOME/artex/pkg")" ] || no "a refused package is in the cache"
git -C "$d/json" tag -f v1.2.0 "$(sed -n 's/^json 1.2.0 [^ ]* \([0-9a-f]*\) .*/\1/p' artex.lock)" > /dev/null
ok "the tag is back" "$ax" run

# ── two at once, and a kill in the middle
rm -rf "$XDG_CACHE_HOME" artex.lock
for i in 1 2 3 4; do "$ax" check main.ax > "$d/par$i" 2>&1 & done
for j in $(jobs -p); do wait "$j" || no "at once" "$(cat "$d"/par*)"; done
[ "$(ls "$XDG_CACHE_HOME/artex/pkg" | wc -l)" -eq 1 ] || no "packages after four at once" "$(ls "$XDG_CACHE_HOME/artex/pkg")"
[ -z "$(find "$XDG_CACHE_HOME" . -name '*tmp*')" ] || no "something temporary is left" "$(find "$XDG_CACHE_HOME" . -name '*tmp*')"
for t in 0.01 0.02 0.03 0.05 0.08; do rm -rf "$XDG_CACHE_HOME"; timeout -s KILL $t "$ax" check main.ax > /dev/null 2>&1; done
ok "after a kill" "$ax" run; [ "$out" = "$(printf 120)" ] || has "after a kill" "$out" 120

# ── what a package can do: shown, kept in the lock file, and an update that adds something is refused
repo log
log() { printf 'name = log\n%s' "$2" > "$d/log/artex.pkg"; printf 'pub fn note(s: Str) -> i64 { %s }\n' "$3" > "$d/log/lib.ax"; release log "$1"; }
log 1.0.0 '' 'print(s)  0'; app p; printf 'fn main() -> i64 { 0 }\n' > main.ax; ok "add a harmless one" "$ax" add "file://$d/log"; has "harmless" "$(cat artex.lock)" " may=-"
log 1.1.0 '' 'let c = system("true")  print(s)  0'; cp artex.lock lock0
refused "an update that can run commands" "log 1.1.0 can use commands, and the version you have cannot; nothing was changed" "$ax" update
has "help" "$out" "ax update --allow commands"; cmp -s artex.lock lock0 || no "a refused update changed artex.lock"
refused "another word does not help" "can use commands" "$ax" update --allow files; refused "no such word" "is none of" "$ax" update --allow all
ok "allowed" "$ax" update --allow commands; has "allowed" "$(cat artex.lock)" "log 1.1.0"; has "in the lock" "$(cat artex.lock)" " may=commands"
ok "tree with words" "$ax" tree; has "tree with words" "$out" ", can use commands"
sed -i.b 's/may=commands/may=-/' artex.lock; mv "$XDG_CACHE_HOME" "$d/cache1"
refused "a lock file that hides a word" "can use commands" "$ax" check main.ax; mv "$XDG_CACHE_HOME" "$d/cache2"; mv "$d/cache1" "$XDG_CACHE_HOME"
sed -i.b 's/may=-/may=commands/' artex.lock
repo base; printf 'name = base\n' > "$d/base/artex.pkg"; printf 'pub fn b() -> Str { getenv("HOME") }\n' > "$d/base/lib.ax"; release base 1.0.0
PATH="$d/bin:$PATH"; export GIT_CONFIG_KEY_0="url.file://$d/base.insteadOf" GIT_CONFIG_VALUE_0="https://example.invalid/base"
log 1.2.0 "dep base = https://example.invalid/base 1.0.0
" 'print(s)  0'
refused "an update that brings a package that can read the environment" "base 1.0.0 can use env, and it is new here" "$ax" update log
ok "allowed too" "$ax" update log --allow env; has "allowed too" "$(cat artex.lock)" " may=env"
PATH="$old"

# ── one program that names its packages itself; the project around it does not count
mkdir -p "$d/s/sub"; cd "$d/s"; printf 'name = around\nentry = main.ax\n' > artex.pkg; printf 'pub fn beside() -> i64 { 3 }\n' > sub/helper.ax
printf '#!%s/scripts/ax\n// what it does\nuse json::num::{number}\nuse helper::{beside}\nfn main() -> i64 { print("${number() + beside()} ${argv(1)}")  0 }\n' "$root" > sub/s.ax; chmod +x sub/s.ax
ok "add to a program" "$ax" add "$json" 1.2.0 --script sub/s.ax
[ "$(sed -n 2p sub/s.ax)" = "// dep json = $json 1.2.0 sha256:$hash" ] || no "the line" "$(cat sub/s.ax)"
ok "run it" sub/s.ax hi; has "run it" "$out" "123 hi"; [ ! -e artex.lock ] && [ ! -e sub/artex.lock ] || no "a lock file beside a program"
ok "check it" "$ax" check sub/s.ax; ok "from its directory, offline" env -C sub AX_OFFLINE=1 AX_LOCKED=1 "$ax" s.ax; has "offline" "$out" "123"
refused "twice" "line 2 has this package already" "$ax" add "$json" --script sub/s.ax
mv "$XDG_CACHE_HOME" "$d/cache3"; refused "offline, nothing here" "may not be used" env AX_OFFLINE=1 "$ax" sub/s.ax; ok "on a new machine" "$ax" sub/s.ax x; has "on a new machine" "$out" "123 x"
sed 's/sha256:..../sha256:0000/' sub/s.ax > sub/w.ax; refused "a wrong hash" "is not what line 2 of sub/w.ax names" "$ax" sub/w.ax
sed 's/ sha256:.*//' sub/s.ax > sub/n.ax; ok "without a hash" "$ax" sub/n.ax y; has "without a hash" "$out" "123 y"
sed 's/ 1\.2\.0 .*/ 9/' sub/s.ax > sub/v.ax; refused "a wrong line" "sub/v.ax:2:" "$ax" check sub/v.ax
ok "from standard input" env -C sub "$ax" - z < sub/n.ax; has "from standard input" "$out" "123 z"
printf 'fn test_n() -> i64 { if number() == 120 { 0 } else { 1 } }\n' | cat sub/n.ax - > sub/t.ax; ok "test it" "$ax" test sub/t.ax; has "test it" "$out" "1 passed"
printf 'dep json = %s 1.2.0 sha256:%s\n' "$json" "$hash" >> artex.pkg; printf 'fn main() -> i64 { 0 }\n' > main.ax; refused "a hash in artex.pkg" "is in \`artex.lock\`" "$ax" check main.ax
export PATH="$d/bin:$PATH" GIT_CONFIG_KEY_0="url.$json.insteadOf" GIT_CONFIG_VALUE_0="https://example.invalid/json"
calc 0.3.2 1.2.0; j=https://example.invalid/json; h100="$(cd "$d/json" && git show v1.0.0:artex.pkg > "$d/p1" && git show v1.0.0:num.ax > "$d/p2" && printf '%s  artex.pkg\n%s  num.ax\n' "$(sha256sum < "$d/p1" | cut -c1-64)" "$(sha256sum < "$d/p2" | cut -c1-64)" | sha256sum | cut -c1-64)"
printf '// dep json = %s 1.0.0 sha256:%s\n// dep calc = %s 0.3.2\nuse json::num::{number}\nfn main() -> i64 { number() }\n' "$j" "$h100" "$calcu" > two.ax
refused "a hash that another package outgrows" "holds $j at 1.0.0, and another package needs 1.2.0" "$ax" check two.ax

# ── ax x: the program of a package, with a package below it
mkdir "$d/empty"; cd "$d/empty"
printf 'use calc::{twice}\nfn main() -> i64 { print("twice ${twice()} ${argv(1)} ${argv(2)}")  5 }\n' > "$d/calc/main.ax"; calc 0.4.0 1.2.0
o="$("$ax" x "$calcu" a 'b c' 2> "$d/err")"; [ $? = 5 ] || no "x: the exit status"; has "x" "$o" "twice 240 a b c"; has "x says what it fetched" "$(cat "$d/err")" "calc 0.4.0"
ok "x, a version, offline" sh -c 'AX_OFFLINE=1 "$1" x "$2@0.4.0" q || [ $? = 5 ]' - "$ax" "$calcu"; has "x again" "$out" "twice 240 q"
refused "x, the newest, offline" "name a version" env AX_OFFLINE=1 "$ax" x "$calcu"
refused "x, a library" "is a library: it has no program \`main.ax\`" "$ax" x "$json"
[ -z "$(ls -A)" ] || no "x left something" "$(ls -A)"
[ -z "$(find "$XDG_CACHE_HOME/artex/pkg" -name artex.lock -o -name target)" ] || no "x wrote into a package"
export PATH="$old"

# ── ax publish: what is new decides the version
mkdir "$d/pub"; cd "$d/pub"; pv() { sed -i.b "s/^version.*/version = $1/" artex.pkg; rm -f artex.pkg.b; }; ci() { git add -A && git commit -qm c; }
printf 'name = pub\nversion = 1.0.0\npublic = shape\n' > artex.pkg; printf 'use std::generic::{Show}\npub struct P { x: i64 }\ninstance Show[P] { show(a) = "p" }\npub fn area(w: i64, h: i64) -> i64 { w * h }\n' > shape.ax
printf 'use shape::{area}\nfn test_area() -> i64 { if area(2, 3) == 6 { 0 } else { 1 } }\n' > shape_tests.ax
refused "publish, no repository" "no git repository" "$ax" publish
git init -q -b main .; ci; echo x > notes.txt; ok "publish the first" "$ax" publish; has "publish the first" "$out" "git push origin HEAD v1.0.0"; [ "$(git tag)" = v1.0.0 ] || no "no tag"
refused "publish twice" "is there already" "$ax" publish
printf 'pub fn corner() -> i64 { 1 }\n' >> shape.ax; pv 1.0.1; refused "not committed" "is not committed" "$ax" publish
ci; refused "too small for an addition" "1.1.0 is the smallest" "$ax" publish; has "too small" "$out" "adds          new \`shape::corner\`"
pv 1.1.0; ci; ok "publish, a dry run" "$ax" publish --dry-run; [ "$(git tag)" = v1.0.0 ] || no "a dry run tagged"; ok "publish an addition" "$ax" publish
sed -i.b 's/h: i64)/h: i64 where 0 <= h)/; s/{ w \* h }/{ let c = getenv("X")  w * h }/' shape.ax; rm shape.ax.b; pv 1.2.0; ci
refused "a parameter that asks for more" "2.0.0 is the smallest" "$ax" publish; has "why" "$out" "\`h\` must now meet \`where 0 <= h\`"; has "words" "$out" "can now use env"
ok "publish all the same" "$ax" publish --any-version; has "all the same" "$out" "because of --any-version"
sed -i.b 's/== 6/== 7/' shape_tests.ax; rm shape_tests.ax.b; pv 1.2.1; ci; refused "a test fails" "a test fails; nothing was tagged" "$ax" publish
sed -i.b 's/== 7/== 6/' shape_tests.ax; rm shape_tests.ax.b; printf 'dep j = ../json\n' >> artex.pkg; ci; refused "a directory" "nobody else has \`../json\`" "$ax" publish
sed -i.b '/^dep/d' artex.pkg; rm artex.pkg.b; echo 'data/' > .gitignore; mkdir data; printf 'pub fn k() -> i64 { 1 }\n' > data/k.ax; printf 'use data::k::{k}\npub fn kk() -> i64 { k() }\n' >> shape.ax; pv 1.3.0; ci
refused "a file that others do not get" "does not stand by itself" "$ax" publish; [ "$(git tag | wc -l)" -eq 3 ] || no "a refused publish tagged" "$(git tag)"
[ -z "$(find "$XDG_CACHE_HOME" -name 'tmp.*')" ] || no "publish left a temporary directory"
app user; printf 'use pub::shape::{area}\nfn main() -> i64 { print(area(2, 5))  0 }\n' > main.ax; ok "add what was published" "$ax" add "file://$d/pub" 1.1.0 --as pub_; sed -i.b 's/pub::/pub_::/' main.ax; ok "use what was published" "$ax" run; has "use what was published" "$out" 10

# ── what a repository must not do
repo evil; printf 'name = evil\n' > "$d/evil/artex.pkg"; printf 'pub fn f() -> i64 { 1 }\n' > "$d/evil/f.ax"; release evil 1.0.0
evil="file://$d/evil"; app f
bad_one() { release evil "$1"; refused "$2" "$3" "$ax" add "$evil" "$1"; (cd "$d/evil" && git rm -qrf . && printf 'name = evil\n' > artex.pkg); }
ln -s /etc/passwd "$d/evil/p.ax"; bad_one 1.0.1 "a symbolic link" "symbolic link"
printf 'x' > "$d/evil/F.ax"; printf 'x' > "$d/evil/f.ax"; bad_one 1.0.2 "names that differ in case" "differ only in their case"
printf 'x' > "$d/evil/a b.ax"; bad_one 1.0.3 "a blank in a name" "is not allowed"
mkdir "$d/evil/-o"; printf 'x' > "$d/evil/-o/a.ax"; bad_one 1.0.4 "a name like an option" "is not allowed"
printf 'name = evil\ndep x = ../../x\n' > "$d/evil/artex.pkg"; bad_one 1.0.5 "a directory of the author" "on the author's machine"
printf 'name = evil\ndep x = file:///x 1.0.0\n' > "$d/evil/artex.pkg"; bad_one 1.0.6 "a file URL inside" "on the author's machine"
printf 'name = evil\nversion = 3.0.0\n' > "$d/evil/artex.pkg"; bad_one 1.0.7 "another version inside" "says version 3.0.0"
rm "$d/evil/artex.pkg"; echo x > "$d/evil/x.ax"; bad_one 1.0.8 "no artex.pkg" "no Artex package"
[ "$(cat artex.pkg)" = "$(printf 'name = f\nentry = main.ax')" ] && [ ! -e artex.lock ] || no "a refused add changed something" "$(cat artex.pkg)"
for u in 'https://ada:pw@example.invalid/x' 'ext::sh -c id' '--upload-pack=id' 'https://-x/y' 'https://h/$(id)' "https://h/a'b" 'http://example.invalid/x' 'git@example.invalid:x/y'; do
  refused "the URL $u" "error:" "$ax" add "$u" 1.0.0; done
refused "no such repository" "what git said is above" "$ax" add "file://$d/none"
mkdir "$d/evil/.artex"; refused "no project" "no \`artex.pkg\`" env -C "$d" "$ax" add "$json"

[ $bad = 0 ] && echo "packages-smoke: ok" || { echo "packages-smoke: $bad failures"; exit 1; }
