#!/usr/bin/env bash
# Macros end to end (ADR-0244): one program of two modules must print the same natively, on both
# interpreters and as the text that `ax expand` prints; that text is formatted; an error names the call
# and the macro.
# It works in a new directory `macro-smoke` where it is called; native-smoke.sh calls it in its own.
#   scripts/macro-smoke.sh [path to ax]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
mkdir macro-smoke
cd macro-smoke
cat >lib.ax <<'AX'
struct Pt { x: i64, y: i64 }
pub effect Ask { ask(n: i64) -> i64 }
fn helper(n: i64) -> i64 { n * 10 }
pub fn mk(a: i64, b: i64) -> Pt { Pt(a, b) }
/// ten times `x`
pub macro ten(x) = helper(x)
pub macro unless(c, body) = if !c { body } else { 0 }
pub macro sum(p) = { let Pt(x, y) = p  x + y }
pub macro asks(x) = x + ask(x)
pub macro swap(a, b) = { let t = a  a := b  b := t }
pub macro need(c, v) = if !c { return v } else { 0 }
pub macro wrong(x) = x + "a"
AX
cat >main.ax <<'AX'
use lib
use lib::{asks, mk, need, sum, swap, ten, unless}
handler Twice for lib::Ask { ask(n) => resume(n * 2) }
macro show(x) = "<${x}|${ten(len(x))}>"
macro odd(xs) = [x for x in xs if x % 2 == 1]
fn f(helper: i64) -> i64 { ten(helper) + helper + lib::ten(2) }
fn helper(z: i64) -> i64 { z }
pure fn upto(n: i64) -> i64 { var s := 0  for i in 0..n + 1 { s := s + i }  s }
macro half(x) = x / 2
let TOTAL = half(upto(8))
let LABEL = "t${upto(3)}"
fn small(n: i64) -> i64 { need(n > 3, n)  100 }
fn main() -> i64 {
    let x = 7
    print(f(4))
    print(helper(9))
    unless(x == 3, print("ok ${x}"))
    print(sum(mk(x, 1)))
    print(with Twice { asks(x) })
    var t := 1
    var u := 2
    swap(t, u)
    print([t, u])
    print([small(1), small(5)])
    print(show("q${x}"))
    print(odd([1, 2, 3]))
    print(match 18 { TOTAL => LABEL, _ => "no" })
    0
}
AX
cat >want.txt <<'TXT'
64
9
ok 7
8
21
[2, 1]
[1, 100]
<q7|20>
[1, 3]
t6
TXT
"$ax" check main.ax
"$ax" run main.ax >native.txt
diff want.txt native.txt
axc="$(dirname "$ax")/../libexec/artex/axc"
[[ -x "$axc" ]] || axc="$root/compiler/target/native/axc"
for tier in prep eval; do
  AX_INTERP=$tier AX_GC=1 AX_STD_DIR="$root/lib/std" "$axc" interp-run main.ax >$tier.txt
  diff want.txt $tier.txt
done
mkdir plain
"$ax" expand main.ax >plain/main.ax
grep -Fq 'let TOTAL = 18' plain/main.ax
if grep -Eq 'macro|(swap|unless|ten)\(' plain/main.ax; then echo "macro-smoke: a macro is left in the expanded text" >&2; exit 1; fi
cat >one.ax <<'AX'
macro inc(x) = x + 1
fn main() -> i64 {
    print(inc(2) * inc(inc(1)))
    0
}
AX
"$ax" expand one.ax >plain/one.ax
"$ax" fmt --check plain/one.ax
[[ "$("$ax" run plain/one.ax)" == 9 ]]
# with typed raw memory (ADR-0241): `extern` starts a declaration too, and a macro may write through a pointer
cat >raw.ax <<'AX'
macro bump(p, i) = { let k = i  p[k] := p[k] + 1 }
extern struct Pt { x: i64, y: i64 }
fn main() -> i64 {
    let p = alloc[i64](2)
    p[0] := 0
    p[1] := 4
    let k = 1
    bump(p, k)
    print([p[0], p[k], sizeof[Pt]])
    free(p)
    0
}
AX
[[ "$("$ax" run raw.ax)" == "[0, 5, 16]" ]]
cat >bad.ax <<'AX'
use lib
use lib::{wrong}
fn main() -> i64 {
    print(wrong(1))
    0
}
AX
if "$ax" check bad.ax >bad.txt 2>&1; then exit 1; fi
grep -Fq 'bad.ax:4:17' bad.txt
grep -Fq 'note: this is an argument of the macro `wrong`, lib.ax:12:11' bad.txt
echo "macro smoke: native, both interpreters, the expanded text and error places passed"
