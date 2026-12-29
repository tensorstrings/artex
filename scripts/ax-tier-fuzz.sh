#!/usr/bin/env bash
# The TIER FUZZ GATE (artex-58f.3, ADR-0152): generated programs must answer the same on every tier.
#
# The difftier arm of scripts/ax-test.sh compares the hand-written test units; this script compares
# programs nobody wrote. compiler/selfhost/tests/tierdiff_gen.ax (a std::prop generator, ADR-0177)
# writes well-typed programs; each runs on
#   native   `ax build --native-only`, collector off, the executable run directly
#   gc       the same with AX_GC=1 and the collector under stress (AX_GC_STRESS, ADR-0192)
#   interp   `axc interp-run` with AX_INTERP=eval, the tree-walking interpreter (eval.ax, the reference)
#   prep     the same with AX_INTERP=prep, the prepared evaluator (prep.ax, ADR-0198): it must answer
#            exactly as the reference does, and a program it refuses is a finding (`prep:norun`)
#   vm       tierdiff_vm.ax: compile_bc + the bytecode VM, stepped from outside
# and the printed lines, the exit status and the kind of run-time death are compared.
#
# NO SILENT FALLBACK. Every tier answers `ran` or `norun <why>`, and only `ran` counts for that tier.
# A program `--native-only` refuses is a finding (`native:norun`), not a pass; so is a `gc` binary
# without the collector linked in. The VM is a partial tier: it has no types (so no checks where a
# Dyn value meets a type, and Bools and enums print differently) and knows a fixed list of
# builtins. Programs outside that are `norun` for the VM, counted by reason, and the run fails if
# the VM ran too few.
#
# Agreement is not correctness: the tiers share one runtime. A generated program that every tier ends
# with a crash, a hang, out of memory or an unknown message is a finding too (`native:oom`).
#
# usage: scripts/ax-tier-fuzz.sh                      the CI mode: self-test, corpus, fixed seed
#        scripts/ax-tier-fuzz.sh --seed S [--count N] [--seconds T] [--runs R]
#                                                     a longer search; T repeats with S+1, S+2, ..
#        scripts/ax-tier-fuzz.sh --replay '<token>'   one program from its token, all tiers shown
#        scripts/ax-tier-fuzz.sh --file f.ax          one program from a file, all tiers shown
#        scripts/ax-tier-fuzz.sh --corpus | --selftest
#   TD_J   parallel programs (default: 6, or fewer cores)
#   TD_OFF the constructs not to generate, instead of the listed ones (TD_OFF= generates all)
#   TD_STRESS         bytes between collections on the gc tier (default 200; 1 = every allocation)
#   TD_STRESS_INTERP  the same for both interpreters (default: not stressed; 1048576 is practical)
#   TD_OUT where findings are written (default: a fresh temporary directory, printed)
#
# Each distinct disagreement is minimized by std::prop (`--runs` executions, default 150; a kept
# step must show the SAME disagreement) and saved as a small .ax file whose header holds its
# identity and replay token. To keep one, copy it to compiler/selfhost/tests/tierdiff/ and list it
# in compiler/selfhost/tests/tierdiff_known.txt, which also names the constructs to stop
# generating until the bug is fixed.
set -uo pipefail

self="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
root="$(cd "$(dirname "$self")/.." && pwd)"
ax="$root/scripts/ax"
axc="$root/compiler/target/native/axc"
tests="$root/compiler/selfhost/tests"
known="$tests/tierdiff_known.txt"
export LC_ALL=C

if ! type -P timeout >/dev/null; then
  gt="$(type -P gtimeout || true)"
  [[ -n "$gt" ]] || { echo "ax-tier-fuzz: timeout or gtimeout required (on macOS: brew install coreutils)" >&2; exit 2; }
  timeout() { "$gt" "$@"; }
fi
limits() {   # [KB]: an address-space cap where the system has one, and the deep stack `ax` uses
  [[ "$(uname)" == Darwin ]] || ulimit -v "${1:-6000000}" 2>/dev/null
  ulimit -Ss "$(ulimit -Hs)" 2>/dev/null
}

# ── one program ──────────────────────────────────────────────────────────────────────────────

# what stopped the program: "none" or a short name, from its output and exit status.
death_of() {   # <out file> <rc>
  local l
  case "$2" in
    124|137) echo timeout; return ;;
    12[89]|13[0-9]|14[0-9]|15[0-9]) echo "signal$(($2 - 128))"; return ;;
  esac
  l="$(grep -a -m1 '^error: ' "$1" || true)"
  case "$l" in
    '') echo none ;;
    *'integer overflow'*) echo overflow ;;
    *'division by zero'*) echo div0 ;;
    *'no `match` arm'*) echo nomatch ;;
    *'type mismatch at the dynamic'*) echo boundary ;;
    *'is not in the dict'*) echo key ;;
    *'out of bounds'*) echo index ;;
    *'compound value'*|*'between a Str and a number'*) echo order ;;
    *'error: panic: '*) echo panic ;;
    *'ssert'*) echo assert ;;
    *'unhandled effect'*) echo unhandled ;;
    *'non-numeric value'*) echo nonnumeric ;;
    *'out of memory'*) echo oom ;;
    *) echo "other" ;;
  esac
}
# run a command with a time limit: its status, or 124. The first timeout is retried with six times
# the limit, so a loaded machine is not reported as a hang. TD_RETRY=0 leaves the second try out:
# minimizing a disagreement that is not a timeout makes many programs that loop for ever, and for
# those the first limit is enough (artex-4zj5).
timed() {   # <seconds> <out> <err> <cmd..>
  local s="$1" o="$2" e="$3" rc; shift 3
  timeout "$s" "$@" > "$o" 2> "$e"; rc=$?
  if [[ "$rc" -eq 124 && "${TD_RETRY:-1}" != 0 ]]; then timeout $((s * 6)) "$@" > "$o" 2> "$e"; rc=$?; fi
  return "$rc"
}
# sed for the planted disagreement of the self-test: TD_PLANT='<tier>:<sed script>'
planted() {   # <tier> <source> <dest>
  if [[ "${TD_PLANT:-}" == "$1:"* ]]; then sed "${TD_PLANT#*:}" "$2" > "$3"; else cp "$2" "$3"; fi
}
record() {   # <tier> <rc>: the program ran; its output is <dir>/<tier>.out, with what stopped it at the end
  grep -av '^GCSTATS' "$d/$1.err" | sed -n '/^error: /,$p' >> "$d/$1.out"
  echo "ran" > "$d/$1.st"
  echo "$2" > "$d/$1.rc"
  death_of "$d/$1.out" "$2" > "$d/$1.death"
  # the lines before the message of a death
  sed '/^error: /,$d' "$d/$1.out" > "$d/$1.lines"
}
norun() { echo "norun $2" > "$d/$1.st"; }
run_native() {   # <tier> <AX_GC value or "">
  local t="$1" rc
  mkdir -p "$d/$t"
  planted "$t" "$d/p.ax" "$d/$t/p.ax"
  if ! ( cd "$d/$t" && limits && export AX_GC="$2" && { [[ -n "$2" ]] || unset AX_GC; } && timeout 120 "$ax" build --native-only p.ax ) > "$d/$t.build" 2>&1; then
    norun "$t" "$(grep -a -m1 -E '^(error|note)' "$d/$t.build" | cut -c1-160)"; return
  fi
  if grep -aq '^note: not AOT-native' "$d/$t.build"; then norun "$t" "fell back to the interpreter"; return; fi
  if [[ -n "$2" ]] && [[ "$(nm "$d/$t/p" 2>/dev/null | grep -c 'ax_gc_sweep')" -eq 0 ]]; then norun "$t" "the collector is not linked"; return; fi
  { ( cd "$d/$t" && limits && { [[ -z "$2" ]] || export AX_GC=1 AX_GC_STRESS="${TD_STRESS:-200}" AX_GC_STATS=1; } && timed 10 "$d/$t.out" "$d/$t.err" ./p ); rc=$?; } 2>/dev/null
  record "$t" "$rc"
  rm -rf "${d:?}/$t"
}
run_interp() {   # <tier> <evaluator>
  local t="$1" rc
  mkdir -p "$d/$t"
  planted "$t" "$d/p.ax" "$d/$t/p.ax"
  { ( cd "$d/$t" && limits && export AX_INTERP="$2" AX_GC=1 AX_STD_DIR="$root/lib/std" && { [[ -z "${TD_STRESS_INTERP:-}" ]] || export AX_GC_STRESS="$TD_STRESS_INTERP"; } && timed 10 "$d/$t.out" "$d/$t.err" "$axc" interp-run p.ax ); rc=$?; } 2>/dev/null
  if [[ "$rc" -eq 3 ]] && grep -aq '^error: prep: not covered' "$d/$t.err"; then norun "$t" "$(grep -a -m1 '^error' "$d/$t.err" | cut -c1-160)"; return; fi
  record "$t" "$rc"
}
run_vm() {
  local rc why
  why="$(sed -n 's/^\/\/ novm: //p' "$d/p.ax" | head -1)"
  if [[ -n "$why" && "$why" != - ]]; then norun vm "$why"; return; fi
  mkdir -p "$d/vm"
  planted vm "$d/p.ax" "$d/vm/p.ax"
  { ( cd "$d/vm" && limits && timed 10 "$d/vm.out" "$d/vm.err" "$TD_VM" p.ax ); rc=$?; } 2>/dev/null
  case "$rc" in
    97) norun vm "$(grep -a '^vm-unsupported' "$d/vm.out" | tail -1)" ;;
    98) norun vm "step budget spent" ;;
    *) record vm "$rc" ;;
  esac
}
unplaced() { grep -av '^ *\(-->\|[0-9]* *|\)' "$d/$1.out" > "$d/$1.words"; }
# the first difference between two tiers that both ran, as an identity; "" when there is none.
compare() {   # <a> <b>
  local a="$1" b="$2" da db ra rb
  da="$(cat "$d/$a.death")"; db="$(cat "$d/$b.death")"
  ra="$(cat "$d/$a.rc")"; rb="$(cat "$d/$b.rc")"
  if [[ "$da" != "$db" ]]; then echo "$a/$b:death:$da:$db"
  elif ! cmp -s "$d/$a.lines" "$d/$b.lines"; then echo "$a/$b:output"
  elif [[ "$b" == vm ]]; then
    # a death inside the VM carries the VM's own message, position and status: the kind is compared
    if [[ "$da" == none && "$ra" != "$rb" ]]; then echo "$a/$b:status:$ra:$rb"; fi
  elif [[ "$ra" != "$rb" ]]; then echo "$a/$b:status:$ra:$rb"
  elif ! cmp -s "$d/$a.out" "$d/$b.out"; then
    # compare the words without the source position and excerpt of each message
    unplaced "$a"; unplaced "$b"
    if cmp -s "$d/$a.words" "$d/$b.words"; then
      if ! grep -aq '^ *-->' "$d/$a.out"; then echo "$a/$b:$a-no-position:$da"; return; fi
      if ! grep -aq '^ *-->' "$d/$b.out"; then echo "$a/$b:$b-no-position:$da"; return; fi
      echo "$a/$b:position:$da"; return
    fi
    # one tier printed more after the same message: it went on running after the death
    if head -c "$(wc -c < "$d/$a.words")" "$d/$b.words" | cmp -s - "$d/$a.words"; then echo "$a/$b:$b-runs-on:$da"; return; fi
    if head -c "$(wc -c < "$d/$b.words")" "$d/$a.words" | cmp -s - "$d/$b.words"; then echo "$a/$b:$a-runs-on:$da"; return; fi
    echo "$a/$b:message:$da"
  fi
}
accepted() {   # <identity>: does a pattern of TD_ACCEPT match it?
  local x
  set -f
  for x in ${TD_ACCEPT:-}; do
    # shellcheck disable=SC2254
    case "$1" in $x) set +f; return 0 ;; esac
  done
  set +f
  return 1
}
run_one() {   # <file> <dir>: writes <dir>/verdict (REJECT .. | DIFF <identity> | SAME, then one line a tier)
  local t x y id="" kn="" tiers="${TD_TIERS:-native gc interp prep vm}"
  d="$2"; rm -rf "$d"; mkdir -p "$d"
  d="$(cd "$d" && pwd)"
  cp "$1" "$d/p.ax"
  if ! ( cd "$d" && limits && timeout 60 "$ax" check p.ax ) > "$d/check" 2>&1; then
    echo "REJECT $(grep -a -m1 '^error' "$d/check" | cut -c1-200)" > "$d/verdict"; return
  fi
  for t in $tiers; do
    case "$t" in native) run_native native "" ;; gc) run_native gc 1 ;; interp) run_interp interp eval ;; prep) run_interp prep prep ;; vm) run_vm ;; esac
  done
  if [[ "$tiers" == *native* && "$(cat "$d/native.st")" != ran ]]; then id="native:norun"
  elif [[ "$tiers" == *gc* && "$(cat "$d/gc.st")" != ran ]]; then id="gc:norun"
  elif [[ "$tiers" == *prep* && "$(cat "$d/prep.st")" != ran ]]; then id="prep:norun"
  else
    for x in "native gc" "native interp" "interp prep" "native vm"; do
      # shellcheck disable=SC2086
      set -- $x
      if [[ -z "$id" && -f "$d/$1.st" && -f "$d/$2.st" && "$(cat "$d/$1.st")$(cat "$d/$2.st")" == ranran ]]; then
        # an accepted difference is noted, and the other tiers are still compared
        y="$(compare "$1" "$2")"
        if [[ -n "$y" ]] && accepted "$y"; then kn="$y"; else id="$y"; fi
      fi
    done
  fi
  # every tier may share a runtime bug: a small program has no business dying these ways
  if [[ -z "$id$kn" && -f "$d/native.death" ]]; then
    case "$(cat "$d/native.death")" in oom|timeout|signal*|other) id="native:$(cat "$d/native.death")" ;; esac
  fi
  { if [[ -n "$id" ]]; then echo "DIFF $id"; elif [[ -n "$kn" ]]; then echo "KNOWN $kn"; else echo SAME; fi
    for t in $tiers; do
      if [[ "$(cat "$d/$t.st")" == ran ]]; then echo "$t ran rc=$(cat "$d/$t.rc") death=$(cat "$d/$t.death")$([[ "$t" != gc ]] || echo " collections=$(grep -c '^GCSTATS' "$d/gc.err")")"; else echo "$t $(cat "$d/$t.st")"; fi
    done; } > "$d/verdict"
}
show_one() {   # <file>: every tier's answer
  local w="$work/show" t
  run_one "$1" "$w"
  cat "$w/verdict"
  for t in native gc interp prep vm; do
    [[ -s "$w/$t.out" ]] && { echo "--- $t"; cat "$w/$t.out"; }
  done
  grep -q '^SAME' "$w/verdict"
}
if [[ "${1:-}" == --one ]]; then run_one "$2" "$3"; exit 0; fi

# ── setup ────────────────────────────────────────────────────────────────────────────────────

[[ -x "$axc" ]] || { echo "ax-tier-fuzz: missing native compiler; run scripts/rebuild-native.sh first" >&2; exit 2; }
work="$(mktemp -d "${TMPDIR:-/tmp}/axtier.XXXXXX")" || exit 2
trap 'rm -rf "$work"' EXIT
start=$SECONDS
cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
J="${TD_J:-$(( cores < 6 ? cores : 6 ))}"
export TD_RUNNER="$self" TD_VM="$work/vm/tierdiff_vm"
gen="$work/tierdiff_gen"

mkdir "$work/vm"
cp "$root"/compiler/selfhost/*.ax "$work/vm/"
cp "$tests/tierdiff_vm.ax" "$work/vm/"
cp "$tests/tierdiff_gen.ax" "$work/"
# vm.ax exports only `run_on_vm`; the copy the driver is built from exports what stepping needs.
for f in vm_loop vm_main_idx vm_pushn vm_pushframe; do
  grep -q "^fn $f(" "$work/vm/vm.ax" || { echo "ax-tier-fuzz: vm.ax no longer has \`fn $f\`" >&2; exit 2; }
done
sed -E 's/^fn (vm_loop|vm_main_idx|vm_pushn|vm_pushframe)\(/pub fn \1(/' "$root/compiler/selfhost/vm.ax" > "$work/vm/vm.ax"
for f in "$work/vm/tierdiff_vm" "$gen"; do
  # these two compile most of the compiler: about 3 GB resident uncollected, more address space (artex-9dz)
  if ! ( limits 14000000; "$ax" build --native-only "$f.ax" ) > "$f.log" 2>&1; then echo "ax-tier-fuzz: $(basename "$f").ax did not build"; tail -5 "$f.log"; exit 2; fi
done

# constructs with a known disagreement are left out of generated programs: `off <name> <bead> <why>`
off="$(awk '$1 == "off" { printf "%s%s", s, $2; s = "," }' "$known" 2>/dev/null)"
off="${TD_OFF-$off}"
# differences too common to leave out, tolerated in generated programs: `accept <identity pattern> <bead> <why>`
accept="$(awk '$1 == "accept" { printf "%s%s", s, $2; s = " " }' "$known" 2>/dev/null)"
fail=0

# ── the corpus: programs whose verdict is recorded ───────────────────────────────────────────

corpus() {
  local kind file want ref why got n=0 bad=0
  awk '$1 == "case" { print $2 }' "$known" | xargs -P "$J" -I{} bash -c '"$1" --one "$2/$4" "$3/case/$4"' _ "$self" "$root" "$work" {}
  while read -r kind file want ref why; do
    [[ "$kind" == case ]] || continue
    n=$((n + 1))
    got="$(head -1 "$work/case/$file/verdict")"; got="${got#DIFF }"
    [[ "$got" != REJECT* ]] || got=REJECT
    if [[ "$got" != "$want" ]]; then
      bad=$((bad + 1))
      echo "==> FAIL: $file: recorded \`$want\` ($ref: $why), now \`$got\`"
      if [[ "$got" == SAME ]]; then echo "          fixed: change its line in tierdiff_known.txt to SAME, and drop the \`off\` line of its construct"; fi
      sed -n '2,$s/^/            /p' "$work/case/$file/verdict"
    fi
  done < "$known"
  echo "==> ax-tier-fuzz corpus: $n recorded program(s), $bad changed"
  [[ "$bad" -eq 0 ]] || fail=1
}

# ── the self-test: the harness must see planted disagreements ────────────────────────────────

st_expect() {   # <name> <pattern the first verdict line must match> <plant> <file>
  local got tiers="native gc interp prep vm"
  case "$3" in native:*|gc:*) tiers="native gc" ;; interp:*) tiers="native interp" ;; prep:*) tiers="interp prep" ;; vm:*) tiers="native vm" ;; esac
  TD_TIERS="$tiers" TD_PLANT="$3" run_one "$4" "$work/st"
  got="$(head -1 "$work/st/verdict")"
  # shellcheck disable=SC2254
  case "$got" in
    $2) st_ok=$((st_ok + 1)) ;;
    *) echo "==> FAIL: self-test \`$1\`: expected \`$2\`, got \`$got\`"; sed 's/^/            /' "$work/st/verdict"; fail=1 ;;
  esac
}
selftest() {
  local f="$work/st.ax" p="$work/stf.ax" e="$work/stm" tok
  st_ok=0
  printf 'fn f(x: i64) -> i64 { x - 3 }\nfn main() -> i64 {\n    print(f(10))\n    if f(3) == 0 { print("zero") }\n    print(100 / f(4))\n    0\n}\n' > "$f"
  st_expect "no plant" SAME "" "$f"
  st_expect "output, gc" "DIFF native/gc:output" 'gc:s/print(f(10))/print(f(11))/' "$f"
  st_expect "output, interp" "DIFF native/interp:output" 'interp:s/zero/nought/' "$f"
  st_expect "output, prep" "DIFF interp/prep:output" 'prep:s/zero/nought/' "$f"
  st_expect "output, vm" "DIFF native/vm:output" 'vm:s/zero/nought/' "$f"
  st_expect "status, interp" "DIFF native/interp:status:0:4" 'interp:s/^    0$/    4/' "$f"
  st_expect "status, vm" "DIFF native/vm:status:0:4" 'vm:s/^    0$/    4/' "$f"
  st_expect "death, native" "DIFF native/gc:death:div0:none" 'native:s/f(4)/f(3)/' "$f"
  st_expect "death, vm" "DIFF native/vm:death:none:div0" 'vm:s/f(4)/f(3)/' "$f"
  sed 's/f(4)/f(3)/' "$f" > "$p"
  st_expect "position of a death" "DIFF native/interp:position:div0" 'interp:s/print(100/print( 100/' "$p"
  st_expect "position of a death, prep" "DIFF interp/prep:position:div0" 'prep:s/print(100/print( 100/' "$p"
  st_expect "a program prep refuses" "DIFF prep:norun" 'prep:s/^    0$/    nosuch(8)  0/' "$f"
  # a program that needs the interpreter is not a native pass
  st_expect "no silent fallback" "DIFF native:norun" "" "$root/docs/reference/snippets/pitfalls_9.ax"
  # the VM refuses a builtin it does not have, instead of answering something else
  printf 'fn main() -> i64 {\n    let xs = [1, 2]\n    set(xs, 0, 5)\n    print(xs)\n    0\n}\n' > "$p"
  st_expect "vm: unknown builtin" SAME "" "$p"
  if grep -q '^vm norun vm-unsupported: set' "$work/st/verdict"; then st_ok=$((st_ok + 1)); else echo "==> FAIL: self-test: the VM ran a program with \`set\`"; fail=1; fi
  echo 'fn main() -> i64 { "a" + 1 }' > "$p"
  st_expect "a program that does not check" "REJECT*" "" "$p"
  # a planted wrong operator in a generated program is found and minimized. Assignments are left
  # alone: a loop counter that runs backwards never ends, and each shrink step would wait for the limit.
  local plant='prep:/ := /!s/ + / - /g'
  mkdir -p "$e"
  "$gen" gen 5 40 "$e" "$off"
  for p in "$e"/p0*.ax; do
    grep -q ' + ' "$p" || continue
    TD_TIERS="interp prep" TD_PLANT="$plant" run_one "$p" "$work/st"
    grep -q '^DIFF' "$work/st/verdict" || continue
    tok="$(sed -n 's/^\/\/ replay: //p' "$p")"
    TD_RETRY=0 TD_TIERS="interp prep" TD_PLANT="$plant" "$gen" min "$tok" 60 "$e" > "$e/min.log"
    break
  done
  if [[ -f "$e/min.ax" ]] && grep -q ' + ' "$e/min.ax" && [[ "$(wc -l < "$e/min.ax")" -lt "$(wc -l < "$p")" ]]; then
    st_ok=$((st_ok + 1)); [[ -z "${TD_VERBOSE:-}" ]] || cat "$e/min.ax"
  else echo "==> FAIL: self-test: a planted wrong operator was not found and minimized"; cat "$e/min.ax" 2>/dev/null; fail=1; fi
  echo "==> ax-tier-fuzz self-test: $st_ok of 17 checks passed"
}

# ── generated programs ───────────────────────────────────────────────────────────────────────

out=""
tot=0; rej=0; same=0; diffs=0; knowns=0
batch() {   # <seed> <count> <minimizer runs> <programs minimized per identity>
  local seed="$1" b="$work/b$1" f id n tok tiers retry
  mkdir -p "$b"
  if ! "$gen" gen "$seed" "$2" "$b" "$off" > "$b/gen.log" 2>&1; then echo "==> FAIL: the generator stopped (seed $seed)"; tail -3 "$b/gen.log"; fail=1; return; fi
  find "$b" -name 'p*.ax' | sort | xargs -P "$J" -I{} env TD_ACCEPT="$accept" bash -c '"$1" --one "$2" "${2%.ax}"' _ "$self" {}
  for f in "$b"/p*.ax; do
    tot=$((tot + 1))
    head -1 "${f%.ax}/verdict" >> "$work/heads"
    sed -n '2,$p' "${f%.ax}/verdict" >> "$work/tiers"
    sed -n 's/^\/\/ uses: //p' "$f" | tr ',' '\n' >> "$work/uses"
    case "$(head -1 "${f%.ax}/verdict")" in
      SAME) same=$((same + 1)) ;;
      KNOWN*) knowns=$((knowns + 1)) ;;
      REJECT*) rej=$((rej + 1)) ;;
      DIFF*) diffs=$((diffs + 1)); fail=1
        echo "$(wc -c < "$f") $(head -1 "${f%.ax}/verdict" | cut -d' ' -f2) $f" >> "$b/found" ;;
      *) echo "==> FAIL: no verdict for $f"; fail=1 ;;
    esac
  done
  [[ -f "$b/found" ]] || { rm -rf "$b"; return; }
  if [[ -z "$out" ]]; then out="${TD_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/axtier-found.XXXXXX")}"; mkdir -p "$out"; fi
  # the smallest programs of each identity, minimized
  sort -n "$b/found" | while read -r _ id f; do
    n="$(grep -c -Fx "$id" "$work/minimized" 2>/dev/null || true)"
    [[ "${n:-0}" -lt "$4" ]] || continue
    echo "$id" >> "$work/minimized"
    tok="$(sed -n 's/^\/\/ replay: //p' "$f")"
    case "$id" in native/gc*) tiers="native gc" ;; native/interp*) tiers="native interp" ;; interp/prep*|prep*) tiers="interp prep" ;; native/vm*) tiers="native vm" ;; gc*) tiers="native gc" ;; *) tiers="native" ;; esac
    n="$(echo "$id" | tr -c 'a-zA-Z0-9\n' '_')_s${seed}_$(basename "$f" .ax)"
    mkdir -p "$b/min_$n"
    echo "==> DISAGREE $id  (seed $seed, $(basename "$f"))"
    retry=0; [[ "$id" != *timeout* ]] || retry=1
    if TD_RETRY="$retry" TD_ACCEPT="$accept" TD_TIERS="$tiers" "$gen" min "$tok" "$3" "$b/min_$n" | sed 's/^/    minimized: /' && [[ -f "$b/min_$n/min.ax" ]]; then
      cp "$b/min_$n/min.ax" "$out/$n.ax"
    else cp "$f" "$out/$n.ax"; echo "    not minimized (the disagreement did not repeat?): the generated program is kept"; fi
    sed 's/^/    | /' "$out/$n.ax"
    run_one "$out/$n.ax" "$work/again"
    sed -n '2,$s/^/    /p' "$work/again/verdict"
    echo "    saved: $out/$n.ax"
  done
  rm -rf "$b"
}
summary() {
  local t ran no vmran collected
  echo "==> ax-tier-fuzz: $tot program(s) in $((SECONDS - start))s — $same agree, $knowns differ in an accepted way, $diffs disagree, $rej refused by \`ax check\`$( [[ -z "$off" ]] || echo "; not generated: $off")"
  for t in native gc interp prep vm; do
    ran="$(grep -c "^$t ran" "$work/tiers" || true)"; no="$(grep -c "^$t norun" "$work/tiers" || true)"
    echo "    $t: ran $ran, did not run $no; deaths: $(sed -n "s/^$t ran .*death=\([^ ]*\).*/\1/p" "$work/tiers" | sort | uniq -c | sort -rn | awk '{ printf "%s%s %s", s, $2, $1; s = ", " }')"
  done
  echo "    constructs, by programs: $(grep -v '^-$' "$work/uses" | sort | uniq -c | sort -rn | awk '{ printf "%s%s %s", s, $2, $1; s = ", " }')"
  collected="$(grep '^gc ran' "$work/tiers" | grep -vc 'collections=0' || true)"
  echo "    gc: the collector ran at least once in $collected program(s)"
  if (( collected * 4 < tot )); then echo "==> FAIL: the collector ran in fewer than a quarter of the programs"; fail=1; fi
  vmran="$(grep -c '^vm ran' "$work/tiers" || true)"
  echo "    not run by the vm, by reason: $(sed -n 's/^vm norun //p' "$work/tiers" | sort | uniq -c | sort -rn | head -12 | awk '{ n = $1; $1 = ""; printf "%s%s (%s)", s, substr($0, 2), n; s = "; " }')"
  if [[ "$knowns" -gt 0 ]]; then echo "    accepted: $(sed -n 's/^KNOWN //p' "$work/heads" | sort | uniq -c | awk '{ printf "%s%s (%s)", s, $2, $1; s = ", " }')"; fi
  if [[ "$rej" -gt 0 ]]; then
    echo "    refused, by message:"
    sed -n 's/^REJECT //p' "$work/heads" | sed 's/`[^`]*`/../g' | cut -c1-140 | sort | uniq -c | sort -rn | head -8 | sed 's/^/    /'
  fi
  if (( rej * 20 > tot )); then echo "==> FAIL: more than 5% of the programs were refused by \`ax check\`: the generator is weak"; fail=1; fi
  if (( vmran * 5 < tot )); then echo "==> FAIL: the VM ran fewer than a fifth of the programs"; fail=1; fi
  [[ -z "$out" ]] || echo "==> minimized programs: $out"
}

mode=ci; seed=""; count=200; seconds=0; runs=150
while [[ $# -gt 0 ]]; do
  case "$1" in
    --seed) mode=search; seed="$2"; shift ;;
    --count) count="$2"; shift ;;
    --seconds) seconds="$2"; shift ;;
    --runs) runs="$2"; shift ;;
    --replay) mode=replay; arg="$2"; shift ;;
    --file) mode=file; arg="$2"; shift ;;
    --corpus) mode=corpus ;;
    --selftest) mode=selftest ;;
    *) sed -n '/^# usage/,/^#   TD_OUT/s/^# \{0,1\}//p' "$self"; exit 2 ;;
  esac
  shift
done
: > "$work/tiers"; : > "$work/uses"; : > "$work/heads"
case "$mode" in
  replay) "$gen" show "$arg" > "$work/r.ax" || { cat "$work/r.ax"; exit 1; }; cat "$work/r.ax"; show_one "$work/r.ax"; exit $? ;;
  file) show_one "$arg"; exit $? ;;
  corpus) corpus ;;
  selftest) selftest ;;
  ci) selftest; corpus; batch 20261224 120 60 1; summary ;;
  search)
    while :; do
      batch "$seed" "$count" "$runs" 2
      seed=$((seed + 1))
      (( SECONDS - start < seconds )) || break
    done
    summary ;;
esac
if [[ "$fail" -ne 0 ]]; then echo "==> ax-tier-fuzz: RED"; exit 1; fi
echo "==> ax-tier-fuzz: green ($((SECONDS - start))s)"
