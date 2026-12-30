#!/usr/bin/env bash
# Exercise the installed host ABI through the public CLI, outside the source tree.
set -euo pipefail
unset AX_MEMORY AX_GC
root="$(cd "$(dirname "$0")/.." && pwd)"
ax="${1:-$root/scripts/ax}"
[[ "$ax" == /* ]] || ax="$PWD/$ax"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

cat > proof.ax <<'EOF'
fn identity(x: i64) -> i64 where result == x { x }
fn main() -> i64 { identity(0) }
EOF
"$ax" check proof.ax
"$ax" verify --no-z3 --strict --receipt receipt.json proof.ax
grep -q '"certificate": "checked"' receipt.json
grep -Eq '"binary_sha256": "[0-9a-f]{64}"' receipt.json
"$ax" run --native-only proof.ax

# An unknown nested type must stop verification before any proof is reported.
echo 'fn f(x: List[Strng]) { x } fn main() -> i64 { 0 }' > typo.ax
status=0
"$ax" verify --no-z3 typo.ax >typo.log 2>&1 || status=$?
[[ "$status" == 1 ]]
grep -Fq 'error[AX0005]' typo.log
grep -Fq 'typo.ax:1:14' typo.log

cat > escape.ax <<'EOF'
fn stash(o: Dyn, x: Dyn) -> i64 { push(o, x)  0 }
fn main() -> i64 {
    let outer = list()
    with Region { stash(outer, [11, 22, 33]) }
}
EOF
cat > internal.ax <<'EOF'
fn alias(o: Dyn) -> Dyn { o }
fn fresh() -> Dyn { list(1) }
fn stash(o: Dyn) -> i64 { push(alias(o), fresh())  0 }
fn main() -> i64 { let outer = list()  with Region { stash(outer) } }
EOF
cat > guarded.ax <<'EOF'
fn stash(o: Dyn, on: Bool) -> i64 { if on { push(o, list(1))  0 } else { 0 } }
fn main() -> i64 {
    let outer = list()
    with Region { stash(outer, false)  stash(outer, true) }
}
EOF
sed 's/stash(outer, true)/stash(outer, false)/' guarded.ax >disabled.ax
for gc in 0 1; do
  AX_GC="$gc" "$ax" check disabled.ax
  for probe in escape.ax internal.ax guarded.ax; do
    status=0
    AX_GC="$gc" "$ax" check "$probe" >escape.log 2>&1 || status=$?
    [[ "$status" == 1 ]]
    grep -Fq 'error[AX0032]' escape.log
    grep -Fq 'through helper `stash`' escape.log
  done
done

# Exercise solver keys in the bootstrapped binary too. At x=1 these two
# differently grouped factors have opposite signs.
cat > product.ax <<'EOF'
fn product(x: i64) -> i64 where result >= 0 { ((x - 1) - 1) * (x - (1 - 1)) }
fn main() -> i64 { 0 }
EOF
status=0
"$ax" verify --no-z3 --strict product.ax >product.log 2>&1 || status=$?
[[ "$status" == 1 ]]
grep -Fq 'REFUTED [native, checked]' product.log

# Check both creation and truncation, including a rewrite shorter than the original.
cat > host.ax <<'EOF'
fn test_file() -> i64 {
    write_file("value", "original")
    write_file("value", "new")
    if read_file("value") == "new" { 0 } else { 1 }
}
fn main() -> i64 { 0 }
EOF
"$ax" test --native-only host.ax
[[ "$(cat value)" == new ]]

# Keep a heap object live across many collections. Require a real sweep, since
# a missing stack bound can make the collector skip work without failing a run.
cat > roots.ax <<'EOF'
fn main() -> i64 {
    let roots = [concat("kept:", argv(1))]
    var total := 0
    for i in 0..20000 {
        let row = [i, int_to_str(i)]
        total := total + get(row, 0)
    }
    if total == 199990000 && get(roots, 0) == "kept:alive" { 0 } else { 1 }
}
EOF
AX_GC=1 "$ax" build --native-only roots.ax
AX_GC_STATS=1 AX_GC_THRESHOLD=65536 ./roots alive 2>gc.log
grep -q '^GCSTATS n=2 ' gc.log

# Leaving `with Region` by break, continue or return closes its arena (ADR-0201). Without that, this
# loop needs several GB.
cat > leave.ax <<'EOF'
fn skip(n: i64) -> i64 {
    var c := 0
    for i in 0..n {
        with Region { let xs = [i, i + 1, i + 2]  if i % 2 == 0 { continue }  if i == n - 1 { break }  len(xs) }
        c := c + 1
    }
    c
}
fn last(n: i64) -> List[i64] { with Region { let xs = [n, n + 1]  if n > 0 { return xs }  0 }  let r = [0]  r }
fn main() -> i64 {
    var s := skip(300000)
    for i in 1..300000 { s := s + len(last(i)) }
    if s == 749997 { 0 } else { print(s) 1 }
}
EOF
AX_GC=1 "$ax" build --native-only leave.ax
( [[ "$(uname)" == Darwin ]] || ulimit -v 1000000; ./leave )

# A C library keeps what it allocated (ADR-0225): setenv copies the text and the table of variables, and
# only libc points to them. No collection and no region may free them. Also blocks that change hands.
cat > clib.ax <<'EOF'
fn c(name: Str) -> i64 { dlsym(sys_dlopen(untag(0)), name) }
fn cs(s: Str) -> i64 {
    let n = len(s)
    let p = mem_alloc(n + 1)
    for i in 0..n { store8(p, i, ord(char_at(s, i))) }
    store8(p, n, 0)
    p
}
fn put(k: Str, v: Str) -> i64 { call3(c("setenv"), cs(k), cs(v), untag(1))  0 }
fn churn(n: i64) -> i64 { let l = list()  for i in 0..n { push(l, "${i}") }  len(l) }
fn main() -> i64 {
    put("AX_KEPT", "by libc")
    with Region { put("AX_KEPT2", "in a region")  0 }
    let theirs = call3(c("strdup"), cs("theirs"), untag(0), untag(0))
    let ours = call3(c("realloc"), cs("ours"), untag(4000), untag(0))
    churn(3000)
    print("${getenv("AX_KEPT")}, ${getenv("AX_KEPT2")}, ${load8(theirs, 5)} ${load8(ours, 3)}")
    mem_free(mem_realloc(theirs, 5000))
    call3(c("free"), ours, untag(0), untag(0))
    churn(3000) - 3000
}
EOF
want="by libc, in a region, 115 115"
"$ax" build --native-only clib.ax
[[ "$(./clib)" == "$want" ]]
AX_GC=1 "$ax" build --native-only clib.ax
for n in 0 100 1000; do [[ "$(AX_GC_STRESS=$n ./clib)" == "$want" ]]; done

# A program that passes the check runs, also when the native code cannot (artex-v8dk): the
# interpreter takes it, `ax build` makes a program of it, and --native-only says why not.
cat > latent.ax <<'EOF'
effect Ask { gr[2] ask() -> i64 }
effect Fail { fail(m: Str) -> Never }
handler H(n: i64) for Ask { ask() => {
    let first = resume(n)
    resume(first - 1)
} }
struct Cb { f: (i64) -> i64 }
fn g(n: i64) -> i64 { if n > 5 { fail("x") } else { n } }
fn main() -> i64 {
    let cb = Cb(fn(x) => x + ask())
    print("${with H(5) { (cb.f)(1) }} ${g(3)}")
    if len(argv(1)) > 0 { print(g(9)) }
    0
}
EOF
[[ "$("$ax" run latent.ax 2>/dev/null | grep -v '^note: ')" == "6 3" ]]
"$ax" build latent.ax > /dev/null 2>&1
[[ "$(./latent)" == "6 3" ]]
if ./latent more > latent.out 2>&1; then false; fi
grep -q '^6 3$' latent.out
grep -q 'unhandled effect op `fail`' latent.out
if "$ax" build --native-only latent.ax > latent.out 2>&1; then false; fi
grep -q 'a function kept as a value can perform in it' latent.out

# Cells in pages (ADR-0243): thousands of collections while blocks of every size are freed and used again.
AX_GC=1 AX_GC_STRESS=5000 AX_GC_STATS=1 "$ax" test "$root/compiler/selfhost/tests/pages_tests.ax" > pages.log 2>&1
grep -q " 0 failed" pages.log
(( $(grep -c GCSTATS pages.log) > 1000 ))

# Outer variables assigned in a region (ADR-0211): the same output with and without the collector, and
# under stress, where a value left in the arena reads as poison. Then a loop that must not grow.
grep -v '^//' "$root/compiler/selfhost/tests/prep/ok_region_vars.ax" > rvars.ax
"$ax" build --native-only rvars.ax
./rvars > rvars.plain
AX_GC=1 "$ax" build --native-only rvars.ax
./rvars | cmp - rvars.plain
AX_GC_STRESS=200 ./rvars | cmp - rvars.plain
cat > rvloop.ax <<'EOF'
fn main() -> i64 {
    var c := 0
    var l := [0]
    var s := ""
    for i in 0..3000000 { with Region { let t = [i, i, i]  c := c + len(t)  l := [i, get(l, 0)]  s := "k${i}"  if i % 5 == 0 { continue }  l := push(l, c)  0 } }
    if c == 9000000 && len(l) == 3 && s == "k2999999" { 0 } else { 1 }
}
EOF
AX_GC=1 "$ax" build --native-only rvloop.ax
( [[ "$(uname)" == Darwin ]] || ulimit -v 1000000; ./rvloop )

# Conservative roots can look like a List header followed by arbitrary
# bytes. The word "@row:chk" triggered a false buffer hit on Darwin.
cat > gcwords.ax <<'EOF'
fn main() -> i64 {
    let h = sys_dlopen(untag(0))
    let snap = dlsym(h, "ax_gc_snapb")
    let find = dlsym(h, "ax_gc_snapfind")
    let mark = dlsym(h, "ax_gc_mark_val")
    let fake = mem_alloc(32)
    store64(fake, 0, untag(2))
    store64(fake, 8, untag(1))
    store64(fake, 16, untag(1))
    store8(fake, 24, 64)
    store8(fake, 25, 114)
    store8(fake, 26, 111)
    store8(fake, 27, 119)
    store8(fake, 28, 58)
    store8(fake, 29, 99)
    store8(fake, 30, 104)
    store8(fake, 31, 107)
    if is_null(snap) || is_null(find) || is_null(mark) { 2 } else {
        call3(snap, 0, 0, 0)
        let base = call3(find, fake, 0, 0)
        let last = call3(find, untag(tag(fake) + 31), 0, 0)
        let end = call3(find, untag(tag(fake) + 32), 0, 0)
        let bogus = call3(find, load64(fake, 24), 0, 0)
        if base < 0 || last != base || end >= 0 { 3 }
        else if bogus >= 0 { 4 }
        else { call3(mark, fake, 0, 0) 0 }
    }
}
EOF
AX_MEMORY=collected "$ax" run --native-only gcwords.ax

# Inspect the actual arena stack, including the restore after a nested region.
# Grow the parent's list through realloc in the child, then promote it.
cat > arena.ax <<'EOF'
fn depth(f: i64) -> i64 { tag(call3(f, untag(0), untag(0), untag(0))) }
fn size(xs: ref List[i64]) -> i64 { len(xs) + len(xs) }
fn main() -> i64 {
    let f = dlsym(sys_dlopen(untag(0)), "ax_region_cur")
    if is_null(f) { 2 } else {
        let kept = with Region {
            let xs = list(1)
            let inner = with Region {
                for i in 0..12000 { push(xs, i) }
                depth(f)
            }
            push(xs, inner)
            push(xs, depth(f))
            region_promote(xs)
        }
        if depth(f) == 0 && size(kept) == 24006 && get(kept, 12000) == 11999 && get(kept, 12001) == 2 && get(kept, 12002) == 1 { 0 } else { 3 }
    }
}
EOF
AX_GC=0 AX_MEMORY=manual "$ax" build arena.ax
if grep -q '@md_' arena.ll arena.manual.ll; then exit 1; fi
AX_GC=1 AX_GC_STATS=1 AX_GC_THRESHOLD=1 ./arena 2>arena.log
if grep -q '^GCSTATS' arena.log; then exit 1; fi
AX_GC=1 AX_MEMORY=collected "$ax" run arena.ax
AX_MEMORY=manual-debug "$ax" run arena.ax

# Test the compiled binary itself. A front-end rejection or a segmentation
# fault must never count as a successful allocator diagnostic.
debug_error() {
  echo "fn main() -> i64 { $2 }" >problem.ax
  AX_MEMORY=manual-debug "$ax" build problem.ax >/dev/null
  local rc=0
  ./problem >problem.log 2>&1 || rc=$?
  if [[ $rc != 1 ]] || ! grep -Fq "manual-debug: $1" problem.log; then
    cat problem.log >&2
    echo "expected manual-debug: $1 (exit $rc): $2" >&2
    exit 1
  fi
}
debug_error 'double free' 'let p = mem_alloc(8) let alias = p mem_free(p) mem_free(alias) 0'
debug_error 'use after free' 'let p = mem_alloc(8) mem_free(p) load8(p, 0)'
debug_error 'leak:' 'let p = mem_alloc(8) store64(p, 0, 42) 0'
debug_error 'foreign pointer' 'mem_free(untag(42)) 0'
debug_error 'foreign pointer' 'let p = mem_realloc(untag(42), 8) 0'
debug_error 'foreign pointer' 'let p = mem_alloc(8) mem_free(untag(tag(p) + 1)) 0'
debug_error 'foreign pointer' 'let x = load_f32(untag(42), 0) 0'
debug_error 'stale pointer after realloc' 'let p = mem_alloc(8) let q = mem_realloc(p, 16) store8(p, 0, 1) 0'
# Typed raw memory (ADR-0241) under the same checks.
debug_error 'double free' 'let p = alloc[i32](4) let q = p free(p) free(q) 0'
debug_error 'use after free' 'let p = alloc[i32](4) free(p) p[0]'
debug_error 'leak:' 'let p = alloc[i32](4) p[1]'
debug_error 'foreign pointer' 'let p = alloc[i32](4) free((p as i64 + 4) as Ptr[i32]) 0'
debug_error 'null pointer' 'let p = 0 as Ptr[i32] p[0]'
debug_error 'out-of-bounds' 'let p = alloc[i32](4) let n = len("abcd") p[n] := 1 free(p) 0'
debug_error 'out-of-bounds' 'let p = alloc[i32](4) let n = 0 - len("a") p[n] := 1 free(p) 0'
debug_error 'out-of-bounds or misaligned' 'let p = alloc[u8](16) let q = (p as i64 + 2) as Ptr[i32] q[1]'
debug_error 'use after region exit' 'region_enter() let p = mem_alloc(8) region_exit() region_enter() load64(p, 0)'
debug_error 'out-of-bounds' 'let p = mem_alloc(8) store8(p, 0 - 1, 1) 0'
debug_error 'out-of-bounds' 'let p = mem_alloc(16) store64(p, 1, 1) 0'
debug_error 'out-of-bounds' 'let p = mem_alloc(4) store_f32(p, 4, 1.5) 0'
debug_error 'out-of-bounds' 'let p = mem_alloc(8) let q = mem_alloc(4) memcopy(p, 0, q, 0, 8) 0'
debug_error 'out-of-bounds' 'let p = mem_alloc(8) let q = mem_alloc(4) memcopy(q, 0, p, 0, 8) 0'
# A text in two structs (ADR-0293): the message names where it was used, freed and made.
text_error() {
  printf 'struct User { name: Str }\nstruct LogLine { text: Str }\nfn main() -> i64 {\n    let name = int_to_str(42)\n    let a = User(name)\n    let b = LogLine(name)\n%b    0\n}\n' "$3" >text.ax
  AX_MEMORY=manual-debug "$ax" build text.ax >/dev/null
  local rc=0
  ./text >text.log 2>&1 || rc=$?
  if [[ $rc != "$1" ]] || ! grep -Fq "$2" text.log; then
    cat text.log >&2
    echo "expected $2 (exit $rc): $3" >&2
    exit 1
  fi
}
text_error 0 'manual-debug: leak: a text of 2 bytes was never freed, made at text.ax:4:16' '    print(b.text)\n'
text_error 1 'manual-debug: double free at text.ax:8:5' '    free(a.name)\n    free(b.text)\n'
text_error 1 'the text was freed at text.ax:7:5, made at text.ax:4:16' '    free(a.name)\n    free(b.text)\n'
text_error 1 'manual-debug: use after free at text.ax:8:11' '    free(a.name)\n    print(b.text)\n'
text_error 0 '42' '    print(b.text)\n    free(name)\n'
if grep -q 'manual-debug' text.log; then cat text.log >&2; exit 1; fi
# `free` in a loop, in `defer` on every way out, with a constant, and in a region (artex-820.34): no error, and nothing is left.
cat > free.ax <<'EOF'
effect Stop { stop() -> Never }
handler Halt: Stop { stop() => 0 - 1 }
struct User { name: Str }
// the pattern of docs/reference: made, freed at the end of the block on every way out
fn early(n: i64) -> i64 {
    let name = "user-${n}"
    defer free(name)
    if n % 2 == 0 { return len(name) }
    let line = "${name}: ${n * 2}"
    defer free(line)
    len(line)
}
fn halts(n: i64) -> i64 performs stop {
    let name = "user-${n}"
    defer free(name)
    if n > 2 { stop() }
    len(name)
}
fn main() -> i64 {
    var sum := 0
    for i in 0..1000 {
        let s = "k${i}"
        let t = s + ","
        free(s)
        sum := sum + len(t)
        free(t)
        sum := sum + early(i)
        let u = User("n${i}")
        let more = shared(u.name)
        free(u.name)
        sum := sum + len(more)
        free(more)
    }
    for i in 0..4 { sum := sum + with Halt { halts(i) } }
    for i in 0..100 {
        defer free("a constant")
        let c = if i > 50 { "one" } else { "two" }
        free(c)
        free(c)
        let own = copy(c)
        sum := sum + len(own)
        free(own)
    }
    // a region frees its texts itself, and `free` leaves them alone
    for i in 0..100 {
        sum := sum + with Region {
            let r = "region ${i}"
            free(r)
            let q = r + "!"
            len(q) + len(r)
        }
    }
    print(sum)
    0
}
EOF
for mode in manual manual-debug; do
  AX_MEMORY=$mode "$ax" run free.ax >free.log 2>&1
  if [[ "$(cat free.log)" != 21590 ]]; then cat free.log >&2; exit 1; fi
done
# Nothing is left of a text with a hole but the text itself, of two pieces as of more (artex-820.31).
text_error 0 'user-42' '    let t = "user-${a.name}"\n    let u = "${len(t)}"\n    let v = "${1.5}, ${true}, ${[1, 2]}, ${len(t)}"\n    print(t)\n    free(t)\n    free(u)\n    free(v)\n    free(name)\n'
if grep -q 'manual-debug' text.log; then cat text.log >&2; exit 1; fi
cat > debug.ax <<'EOF'
fn read_buf(p: Dyn) -> i64 { ftoi(load_f32(p, 4)) }
fn test_debug() -> i64 {
    let second = with Region { let a = [1.0, 2.0] read_buf(a) }
    let a = mem_realloc(untag(0), 4)
    store_f32(a, 0, 1.5)
    region_enter()
    let p = mem_alloc(8)
    store64(p, 0, 42)
    region_enter()
    let q = mem_realloc(p, 16)
    let b = mem_realloc(a, 8)
    region_exit()
    let k = load64(q, 0)
    memcopy(q, 8, b, 0, 4)
    let x = load_f32(q, 8)
    region_exit()
    mem_free(b)
    mem_free(untag(0))
    if k == 42 && x == 1.5 && second == 2 { 0 } else { 1 }
}
fn main() -> i64 { test_debug() }
EOF
AX_MEMORY=manual-debug "$ax" run debug.ax
AX_MEMORY=manual-debug "$ax" test debug.ax
echo 'fn test_bad() -> i64 { let p = mem_alloc(8) 0 } fn main() -> i64 { 0 }' >leak.ax
if AX_MEMORY=manual-debug "$ax" test leak.ax >leak.log 2>&1; then exit 1; fi
grep -Fq 'manual-debug: leak:' leak.log
for mode in owned typo; do
  if AX_MEMORY="$mode" "$ax" build arena.ax >mode.log 2>&1; then exit 1; fi
  grep -Fq "AX_MEMORY=$mode" mode.log
done
if AX_MEMORY=manual AX_GC=1 "$ax" build arena.ax >mode.log 2>&1; then exit 1; fi
grep -Fq 'conflicts' mode.log

# A deferred free follows the selected result on both normal exits.
cat > scratch.ax <<'EOF'
fn scratch(n: i64) -> i64 {
    let p = mem_alloc(16)
    defer mem_free(p)
    store64(p, 8, n)
    if n > 0 { load64(p, 8) } else { 0 }
}
fn test_scratch() -> i64 {
    if scratch(42) == 42 && scratch(0) == 0 { 0 } else { 1 }
}
fn main() -> i64 { test_scratch() }
EOF
"$ax" verify scratch.ax >scratch.log
grep -Fq '1/1 proved-manual obligation(s) discharged' scratch.log
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only scratch.ax
done
sed 's/store64(p, 8, n)/mem_free(p)/' scratch.ax >double.ax
sed 's/if n > 0 { load64(p, 8) } else { 0 }/p/' scratch.ax >dangling.ax
for cmd in check verify test build run; do
  for bad in double dangling; do
    if "$ax" "$cmd" "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
    grep -Fq 'deferred buffer' "$bad.log"
  done
done

cat > exits.ax <<'EOF'
effect Fail { ghost fail(code: i64) }
effect Ask { lin ask(n: i64) -> i64 }
handler H for Ask { ask(x) => resume(x + 1) }
fn scratch(n: i64) -> i64 performs fail {
    let p = mem_alloc(8)
    defer mem_free(p)
    store64(p, 0, n)
    if n > 0 { fail(load64(p, 0)) } else { load64(p, 0) }
}
fn recover(n: i64) -> i64 {
    try { scratch(n) + 10 } handle Fail(e) => e + 100
}
fn resumed(n: i64) -> i64 {
    let p = mem_alloc(8)
    defer mem_free(p)
    store64(p, 0, n)
    with H { let k = ask(load64(p, 0)) load64(p, 0) + k }
}
fn directed(n: i64) -> i64 {
    let p = mem_alloc(8)
    defer mem_free(p)
    store64(p, 0, n)
    with c = H { let k = c.ask(load64(p, 0)) load64(p, 0) + k }
}
fn inner(n: i64) -> i64 performs fail {
    if n > 0 { fail(n) } else { n }
}
fn relay(n: i64) -> i64 performs fail { inner(n) + 1 }
fn guarded(n: i64) -> i64 performs fail {
    let p = mem_alloc(8)
    defer mem_free(p)
    store64(p, 0, n)
    let k = relay(load64(p, 0))
    relay(k) + load64(p, 0)
}
fn caught(n: i64) -> i64 {
    try { guarded(n) + 10 } handle Fail(e) => e + 100
}
fn test_exits() -> i64 {
    if recover(7) == 107 && recover(0) == 10 && resumed(5) == 11 && directed(6) == 13
        && caught(7) == 107 && caught(0) == 101 && caught(0 - 2) == 8 { 0 } else { 1 }
}
fn main() -> i64 { test_exits() }
EOF
"$ax" verify exits.ax >exits.log
grep -Fq '5/5 proved-manual obligation(s) discharged' exits.log
sed -e 's/let p = mem_alloc/let aff p = mem_alloc/g' -e '/defer mem_free(p)/d' exits.ax >affine.ax
"$ax" verify affine.ax >affine.log
grep -Fq '5/5 proved-manual obligation(s) discharged' affine.log
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only exits.ax
  AX_MEMORY="$mode" "$ax" run --native-only affine.ax
done
AX_MEMORY=manual-debug "$ax" test affine.ax
cat > drops.ax <<'EOF'
effect Fail { ghost fail(code: i64) }
fn check_value(n: i64) -> i64 performs fail {
    if n > 0 { fail(n) } else { 2 }
}
fn checked(n: i64) -> i64 performs fail {
    let aff a = mem_alloc(8)
    let b = mem_alloc(16)
    defer mem_free(b)
    let aff c = mem_alloc(1)
    store64(a, 0, n)
    store64(b, 8, load64(a, 0) + 1)
    store8(c, 0, 10)
    let k = check_value(load64(b, 8))
    k + load8(c, 0) + load64(a, 0)
}
fn direct(n: i64) -> i64 performs fail {
    let aff a = mem_alloc(8)
    let aff b = mem_alloc(16)
    store64(a, 0, n)
    store64(b, 8, load64(a, 0) + 1)
    if n > 0 { fail(load64(b, 8)) } else { load64(a, 0) }
}
fn caught(n: i64) -> i64 { try { checked(n) } handle Fail(e) => e + 100 }
fn recover(n: i64) -> i64 { try { direct(n) } handle Fail(e) => e + 100 }
fn test_drops() -> i64 {
    if caught(4) == 105 && caught(0 - 1) == 11 && recover(3) == 104 && recover(0) == 0 { 0 } else { 1 }
}
fn main() -> i64 { test_drops() }
EOF
"$ax" verify drops.ax >drops.log
grep -Fq '7/7 proved-manual obligation(s) discharged' drops.log
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only drops.ax
done
AX_MEMORY=manual-debug "$ax" test drops.ax
sed -e '1i\
struct Buffer release mem_free { ptr: i64 }
' -e 's/let aff a = mem_alloc(8)/let aff a = Buffer(ptr: mem_alloc(8))/' \
  -e 's/store64(a,/store64(a.ptr,/g' -e 's/load64(a,/load64(a.ptr,/g' drops.ax >wrapper.ax
"$ax" verify wrapper.ax >wrapper.log
grep -Fq '7/7 proved-manual obligation(s) discharged' wrapper.log
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only wrapper.ax
done
sed 's/let aff a = Buffer/let a = Buffer/' wrapper.ax >wrapper_bad.ax
if "$ax" check wrapper_bad.ax >wrapper_bad.log 2>&1; then exit 1; fi
grep -Fq 'only in a function-entry' wrapper_bad.log
echo 'fn main() -> i64 { let aff p = mem_alloc(8) mem_free(p) 0 }' >affine_double.ax
sed 's/fail(load64(p, 0))/fail(p)/' exits.ax >abort_alias.ax
sed 's/lin ask/gr[2] ask/;s/resume(x + 1)/resume(x) + resume(x)/' exits.ax >replay.ax
sed 's/relay(load64(p, 0))/relay(p)/' exits.ax >helper_alias.ax
for cmd in check verify test build run; do
  for bad in abort_alias replay helper_alias affine_double; do
    if "$ax" "$cmd" "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
    grep -Fq 'deferred buffer' "$bad.log"
  done
done

echo 'fn f(x: lin i64) { let y = x  x } fn main() { 0 }' >moved.ax
if "$ax" check moved.ax >move.log 2>&1; then exit 1; fi
grep -Fq 'after move' move.log
echo 'fn f(xs: ref List[i64]) { push(xs, 1) } fn main() { 0 }' >alias.ax
if "$ax" check alias.ax >alias.log 2>&1; then exit 1; fi
grep -Fq 'shared borrow' alias.log

cat > borrow.ax <<'EOF'
fn append(xs: mut List[i64], n: i64) -> i64 { push(xs, n)  len(xs) }
fn size(xs: ref List[i64]) -> i64 { len(xs) }
fn test_view() -> i64 {
    let xs = [1]
    let view = xs
    let n = size(view)
    append(xs, n)
    if len(xs) == 2 { 0 } else { 1 }
}
fn main() -> i64 { test_view() }
EOF
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run borrow.ax
done
sed 's/if len(xs)/if len(view)/' borrow.ax >late.ax
for cmd in check verify test build; do
  status=0
  "$ax" "$cmd" late.ax >late.log 2>&1 || status=$?
  [[ "$status" == 1 ]]
  grep -Fq 'error[AX0013]' late.log
  grep -Fq 'exclusive borrow' late.log
done

cat > disjoint.ax <<'EOF'
struct Pair { left: List[i64], right: List[i64] }
fn both(a: mut List[i64], b: mut List[i64]) -> i64 {
    push(a, 4)
    push(b, 5)
    len(a) + len(b)
}
fn bump(xs: mut List[i64]) -> i64 { push(xs, 7) len(xs) }
fn grow(rows: mut List[List[i64]]) -> i64 { push(rows, [2]) len(rows) }
fn test_disjoint() -> i64 {
    let p: Pair = Pair(right: [3], left: [1, 2])
    let n = both(p.left, p.right)
    let left = p.left
    let m = bump(p.right)
    let old = len(left)
    let after = bump(p.left)
    let rows = [[1, 2]]
    let first = rows[0]
    let size = len(first)
    let count = grow(rows)
    if n == 5 && m == 3 && old == 3 && after == 4 && size == 2 && count == 2 { 0 } else { 1 }
}
fn main() -> i64 { test_disjoint() }
EOF
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only disjoint.ax
done
sed 's/both(p.left, p.right)/both(p.left, p.left)/' disjoint.ax >overlap.ax
sed 's/size == 2/len(first) == 2/' disjoint.ax >live_element.ax
for bad in overlap live_element; do
  for cmd in check verify build test run; do
    if "$ax" "$cmd" "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
    grep -Fq 'error[AX0013]' "$bad.log"
    grep -Fq 'exclusive borrow' "$bad.log"
  done
done

cat > nested.ax <<'EOF'
struct Table { rows: List[List[i64]] }
struct Book { left: Table, right: Table }
fn add(rows: mut List[List[i64]]) -> i64 { push(rows, [9]) len(rows) }
fn probe(i: i64) -> i64 {
    let p = Book(right: Table([[2]]), left: Table(rows: [[1], [3, 4]]))
    let row = p.left.rows[i + 1]
    let m = add(p.right.rows)
    let n = len(row)
    let k = add(p.left.rows)
    m * 100 + n * 10 + k
}
fn test_nested() -> i64 { if probe(0) == 223 && probe(0 - 1) == 213 { 0 } else { 1 } }
fn main() -> i64 { test_nested() }
EOF
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only nested.ax
done
sed 's/let m = add(p.right.rows)/let m = add(p.left.rows)/' nested.ax >nested_alias.ax
sed 's/rows\[i + 1\]/rows[add(p.left.rows)]/' nested.ax >nested_index.ax
for bad in nested_alias nested_index; do
  if "$ax" check "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
  grep -Fq 'exclusive borrow' "$bad.log"
done
sed 's/{ test_nested() }/{ probe(3) }/' nested.ax >nested_oob.ax
if "$ax" run --native-only nested_oob.ax >nested_oob.log 2>&1; then exit 1; fi
grep -Ei 'out of bounds|out of range' nested_oob.log >/dev/null

cat > growth.ax <<'EOF'
fn grow(xs: mut List[i64]) -> i64 where result == 1 {
    let before = len(xs)
    push(xs, 7)
    len(xs) - before
}
fn main() -> i64 {
    let xs = [1]
    let delta = grow(xs)
    if delta == 1 && len(xs) == 2 { 0 } else { 1 }
}
EOF
"$ax" verify --strict --no-z3 --receipt growth.json growth.ax >growth.log
grep -Fq 'grow: `result == 1` — PROVED [native, checked]' growth.log
grep -Fq '"certificate": "checked"' growth.json
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only growth.ax
done
sed 's/result == 1/result == 0/' growth.ax >stale.ax
if "$ax" verify --strict --no-z3 stale.ax >stale.log 2>&1; then exit 1; fi
grep -Fq 'grow: `result == 0` — UNDECIDED' stale.log

cat > caller.ax <<'EOF'
fn add(n: i64, xs: mut List[i64] where len(xs) == 1) -> i64 where result == len(xs) {
    push(xs, n)
    len(xs)
}
fn pair(xs: ref List[i64] where len(xs) == 2) -> i64 where result == 2 { len(xs) }
fn size() -> i64 where result == 4 {
    let xs: List[i64] = [1]
    let n = add(2, xs)
    pair(xs)
    len(xs) + n
}
fn main() -> i64 { if size() == 4 { 0 } else { 1 } }
EOF
"$ax" verify --strict --no-z3 caller.ax >caller.log
grep -Fq '2/2 call-site' caller.log
grep -Fq 'size: `result == 4` — PROVED [native, checked]' caller.log
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only caller.ax
done
sed 's/^    pair(xs)/    add(3, xs)/' caller.ax >repeat.ax
if "$ax" verify --strict --no-z3 repeat.ax >repeat.log 2>&1; then exit 1; fi
grep -Fq '1/2 call-site' repeat.log

cat > branches.ax <<'EOF'
fn bump(xs: mut List[i64]) -> i64 { push(xs, 9) len(xs) }
fn joined(k: i64) -> i64 where result == 5 {
    let a = [1]
    let b = [2, 3]
    if k > 0 { bump(a) } else { bump(a) }
    bump(b)
    len(a) + len(b)
}
fn main() -> i64 { if joined(1) == 5 && joined(0) == 5 { 0 } else { 1 } }
EOF
"$ax" verify --strict --no-z3 branches.ax >branches.log
grep -Fq 'joined: `result == 5` — PROVED [native, checked]' branches.log
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only branches.ax
done
sed 's/else { bump(a) }/else { 0 }/' branches.ax >unequal.ax
if "$ax" verify --strict --no-z3 unequal.ax >unequal.log 2>&1; then exit 1; fi
grep -Fq 'joined: `result == 5` — UNDECIDED' unequal.log
sed 's/if k > 0 { bump(a) } else { bump(a) }/let alias = if k > 0 { a } else { b }/' branches.ax >escaped.ax
if "$ax" check escaped.ax >escaped.log 2>&1; then exit 1; fi
grep -Fq 'error[AX0013]' escaped.log
grep -Fq 'exclusive borrow' escaped.log

cat > looploan.ax <<'EOF'
fn append(xs: mut List[i64], n: i64) -> i64 { push(xs, n) len(xs) }
fn count(k: i64) -> i64 {
    let xs = [0]
    var j := 0
    while j < k { append(xs, j) j := j + 1 }
    for i in 0..k {
        for n in 0..i { append(xs, n) }
    }
    append(xs, k)
    len(xs)
}
fn test_looploan() -> i64 {
    if count(0) == 2 && count(1) == 3 && count(5) == 17 { 0 } else { 1 }
}
fn main() -> i64 { test_looploan() }
EOF
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only looploan.ax
done
sed 's/append(xs, j) j/append(xs, j) let escaped = list(xs) j/' looploan.ax >loopescape.ax
for cmd in check verify test build run; do
  if "$ax" "$cmd" loopescape.ax >loopescape.log 2>&1; then exit 1; fi
  grep -Fq 'error[AX0013]' loopescape.log
  grep -Fq 'across loop iterations' loopescape.log
done

cat > fields.ax <<'EOF'
struct Batch { items: List[i64], label: Str }
fn commit(b: lin Batch) -> i64 {
    match b { Batch(items: xs, label: name) => len(xs) + len(name) }
}
fn test_batch() -> i64 {
    let b = Batch(label: "jan", items: [1, 2])
    let n = commit(b)
    if n == 5 { 0 } else { 1 }
}
fn main() -> i64 { test_batch() }
EOF
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only fields.ax
done
"$ax" test --native-only fields.ax
sed 's/match b { Batch(items: xs, label: name) => len(xs) + len(name) }/let name: Str = b.label let xs = b.items len(xs) + len(name)/' fields.ax >project.ax
for mode in manual manual-debug collected; do
  AX_MEMORY="$mode" "$ax" run --native-only project.ax
done
sed 's/let xs = b.items/let other = b.items let xs = b.items/' project.ax >repeat.ax
sed 's/let n = commit(b)/commit(b) let n = commit(b)/' fields.ax >twice.ax
sed 's/len(xs) + len(name)/len(xs) + len(xs) + len(name)/' fields.ax >reused.ax
for cmd in check verify test build run; do
  for bad in twice reused repeat; do
    if "$ax" "$cmd" "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
    grep -Fq 'error[AX0013]' "$bad.log"
  done
  grep -Fq 'single-use `Batch`' twice.log
  grep -Fq 'linear `b.items` used more than once' reused.log
  grep -Fq '`b.items` used after move' repeat.log
done

cat > factory.ax <<'EOF'
struct Batch { count: i64 }
fn commit(b: lin Batch) -> i64 { match b { Batch(count: n) => n } }
fn make(k: i64) -> Batch { if k > 0 { Batch(k) } else { Batch(0) } }
fn relay(k: i64) -> Batch { let b: Batch = make(k) b }
fn alias(b: Batch) -> Batch { b }
fn test_factory() -> i64 {
    let b = relay(3)
    let n = commit(b)
    if n == 3 && commit(make(0)) == 0 { 0 } else { 1 }
}
fn main() -> i64 { test_factory() }
EOF
for mode in manual collected; do
  AX_MEMORY="$mode" "$ax" run --native-only factory.ax
done
sed 's/let n = commit(b)/commit(b) let n = commit(b)/' factory.ax >repeat_factory.ax
sed 's/let b = relay(3)/let b = alias(relay(3))/' factory.ax >alias_factory.ax
for cmd in check verify test build run; do
  for bad in repeat_factory alias_factory; do
    if "$ax" "$cmd" "$bad.ax" >"$bad.log" 2>&1; then exit 1; fi
    grep -Fq 'error[AX0013]' "$bad.log"
  done
  grep -Fq 'more than once' repeat_factory.log
  grep -Fq 'fresh struct' alias_factory.log
done

# A handler that resumes twice around I/O needs the embedded interpreter. Runtime errors
# must reach the shell even if the interpreter's value projection returns zero.
cat > fallback.ax <<'EOF'
effect Ask { gr[2] ask() -> i64 }
handler H for Ask { ask() => resume(1) + resume(100) }
fn put(p: i64, v: i64) -> i64 { store64(p, 0, v)  v }
fn body() -> i64 performs ask { print("start")  let p = mem_alloc(8)  let a = put(p, ask())  a + 1 }
fn main() -> i64 { print(with H { body() })  get([1], 4) }
EOF
if AX_GC=0 AX_MEMORY=manual "$ax" build fallback.ax >mode.log 2>&1; then exit 1; fi
grep -Fq 'AX_MEMORY=manual requires native execution' mode.log
if AX_MEMORY=manual-debug "$ax" build fallback.ax >mode.log 2>&1; then exit 1; fi
grep -Fq 'AX_MEMORY=manual-debug requires native execution' mode.log
"$ax" build fallback.ax
status=0
./fallback >fallback.log 2>&1 || status=$?
[[ "$status" == 1 ]]
grep -q 'out of bounds' fallback.log

# Exercise the dynamic tier and library lookup with a real multi-module project.
cp -R "$root/apps/ledger" ledger
"$ax" test ledger/tests/app_tests.ax
"$ax" test ledger/tests/lifecycle_tests.ax
"$ax" test --native-only ledger/tests/files_tests.ax

# Posting with the program itself: an edit of a posted transaction, a reversal, and a stop between
# the two files (ADR-0190).
"$ax" build ledger/main.ax
printf '2024-01-01 Rent\n    expenses:rent   500\n    assets:bank    -500\n' >posted.journal
[[ "$(ledger/main check posted.journal)" == 'ok: 1 transactions' && ! -e posted.journal.posted ]]
ledger/main post posted.journal 1
if ledger/main post posted.journal 1 2>post.log; then exit 1; fi
grep -Fq 'error[already-posted]' post.log
cp posted.journal before.journal
sed 's/500/600/' before.journal >posted.journal
if ledger/main check posted.journal 2>post.log; then exit 1; fi
grep -Fq 'posted transaction 1 (2024-01-01 Rent) was edited, at line 1: posting 1 is expenses:rent 6.00' post.log
cp before.journal posted.journal
ledger/main reverse posted.journal 1
cp posted.journal after.journal
cp before.journal posted.journal
if ledger/main check posted.journal 2>post.log; then exit 1; fi
grep -Fq 'error[interrupted]' post.log
ledger/main recover posted.journal
cmp posted.journal after.journal
[[ "$(ledger/main check posted.journal)" == 'ok: 2 transactions' ]]

# The ledger against its lifecycle model, on both tiers. The unit catches a bug planted in its own
# adapter and prints the token; here the token must reproduce it in a new process on each tier.
conform=ledger/tests/conform_tests.ax
axc="$(dirname "$ax")/../libexec/artex/axc"
[[ -x "$axc" ]] || axc="$root/compiler/target/native/axc"
interp_conform() {
  ( ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true
    AX_GC=1 AX_STD_DIR="$root/lib/std" "$axc" interp-test "$conform" )
}
"$ax" test --native-only "$conform" >conform.log 2>&1 || { cat conform.log; exit 1; }
interp_conform >conform.interp.log 2>&1 || { cat conform.interp.log; exit 1; }
diff <(grep -v -e '^warning:' -e 'warnings\{0,1\} generated\.$' conform.log) conform.interp.log
token="$(sed -n 's/^  broken post token: //p' conform.log)"
[[ "$token" == prop1/ledger-broken-post/* ]]
for tier in native interp; do
  status=0
  if [[ "$tier" == native ]]; then
    AX_PROP_REPLAY="$token" "$ax" test --native-only "$conform" >replay.log 2>&1 || status=$?
  else
    AX_PROP_REPLAY="$token" interp_conform >replay.log 2>&1 || status=$?
  fi
  [[ "$status" != 0 ]]
  grep -Fq 'FAIL: property `ledger-broken-post`: post.balanced.nonzero.balances (case 1, 0 shrinking runs)' replay.log
  grep -Fq 'counterexample: [edit_a_up, edit_b_down, balance, post]' replay.log
  grep -Fq 'FAIL test_broken_post_is_caught' replay.log
  grep -Eq '11 passed, 1 failed' replay.log
done
"$root/scripts/project-smoke.sh" "$ax"
"$root/scripts/cli-smoke.sh" "$ax"
python3 "$root/scripts/prompt-smoke.py" "$ax"
"$root/scripts/hostile-names.sh" "$ax"
"$root/scripts/macro-smoke.sh" "$ax"
echo "native smoke: proof, native run, file I/O, manual arenas, grades, GC, ledger tests, projects and hostile names passed"
