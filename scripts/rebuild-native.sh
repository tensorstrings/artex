#!/usr/bin/env bash
# Rebuild `axc` with NO Rust and NO C — from the checked-in seed + the current .ax source
# (artex-0tb.14.4; C floor retired by ADR-0124).
#
# We ship the compiler's own LLVM IR as a seed (compiler/seed/axc.ll.gz + rt.ll.gz), which can be read, and
# rebuild axc from it and the current selfhost/*.ax source. The seed may be STALE - it only has to parse the
# current source (bootstrap-restaging.md, ADR-0033/0064). The chain seed -> gen1 -> gen2 -> gen3 converges: gen2
# and gen3 are both the current-source compiler compiling itself, so they must be byte-identical. Which seed began
# makes no difference to them. Refresh it only when it cannot build the source any more (ADR-0250).
#
#   seed  (checked-in IR)   LLVM's lli runs it, once per seed: it makes itself a program   -> axc_seed
#   gen1  axc_seed emits current source                      -> axc_gen1
#   gen2  axc_gen1 emits current source                      -> axc        [current codegen]
#   gen3  axc emits current source (under AX_GC=1)           -> assert == gen2  (fixpoint)
#
# On x86-64 Linux the compiler turns its IR into programs itself (own.ax, elf.ax; ADR-0212, ADR-0219): no C
# compiler and no linker runs. On Apple Silicon owa.ax and macho.ax do the same (ADR-0222, ADR-0224).
#
# Every link is emitted IR only (ADR-0124): the program module carries its own entry floor
# (argv state + abort stubs), rt.ll the value model + the weak non-GC floor, gc.ll the
# collector (emitted from gc.ax at stage C2b — it needs no seed), and gcoff.ll the 1-line
# strong `@ax_gc_default = 0` override that keeps axc's own COMPILE work untracked (the
# -DAX_GC_DEFAULT_OFF replacement; per-allocation tracking is ~1.6x on whole-compiler emits).
#
# axc resolves its own `use` graph from the entry file (ADR-0064 b2) — no external module
# concatenation, no hand-maintained list. --refresh-seed replaces the canonical pair after a
# successful build. A plain rebuild never edits tracked files.
#
# Where LLVM's opt and llc are installed, the axc that is left at the end is gen2's IR compiled by them (ADR-0232): 1.4 to
# 1.6 times faster and a quarter smaller. It must emit gen2 too. AX_AXC_OPT=0 keeps the one our own backend made.
#
# --dev (x86-64 Linux): a quick axc for the edit cycle, about 8 s. The compiler of the last full build
# (axc_gen1) emits the current source. No fixpoint, no restricted launcher: it proves nothing, and it does not
# become a seed. Do a full rebuild before a commit, and when a source needs a compiler newer than axc_gen1.
set -euo pipefail
if [[ $# -gt 1 || ( $# == 1 && "$1" != --refresh-seed && "$1" != --dev ) ]]; then
  echo "usage: $0 [--refresh-seed | --dev]" >&2
  exit 2
fi

dev=0; if [[ "${1:-}" == --dev ]]; then dev=1; fi
cd "$(dirname "$0")/../compiler"
source ../scripts/native-host.sh
own=0; if [[ "$AX_HOST" == linux-x86_64 ]]; then own=1; fi
# LLVM's program $1 of version 17 or newer: from $AX_LLVM_BIN, else the PATH, else where Homebrew keeps it
llvm() {
  local v; for v in "${AX_LLVM_BIN:+$AX_LLVM_BIN/$1}" "$1" "$1"-{22,21,20,19,18,17} "/opt/homebrew/opt/llvm/bin/$1"; do
    if [[ -n "$v" ]] && command -v "$v" >/dev/null; then echo "$v"; return; fi
  done
  echo "rebuild-native: this needs LLVM's $1: install the package llvm (17 or newer), or set AX_LLVM_BIN" >&2; return 1
}

# Emitting the whole compiler is deeply recursive. Lift the stack limit so axc's recursive
# descent over its own source does not overflow.
ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true

out="target/native"; mkdir -p "$out"
seed="seed/axc.ll.gz"
rtseed="seed/rt.ll.gz"

# the unit ENTRY — axc resolves the use graph itself (ADR-0064 b2; the mods= lockstep is dead).
entry="selfhost/artex.ax"
export AX_STD_DIR="$(cd ../lib/std && pwd -P)"   # the compiler uses std::sha
# The compiler's own IR leaves out the inlinable runtime copies (ADR-0169 fix 4): they made axc a third
# larger and doubled the CPU time LLVM needs, and axc is no faster with them.
emit_self() { AX_RT_INLINE=0 "$1" emit "$entry" axc_main; }
# the compiler $1 refused the source; what it said is in the file $2
refused() {
  echo "rebuild-native: FAIL — $1 could not compile the source:" >&2
  head -c 2000 "$2" | head -n 12 >&2
  if [[ "$1" == axc_seed ]]; then
    echo "If the source is right, the seed is older than something the source uses. Refresh it at the last commit it can build" >&2
    echo "(scripts/rebuild-native.sh --refresh-seed there; compiler/seed/README.md)." >&2
  fi
  exit 1
}

# link emitted IR against the Artex value-model library (+ optionally the collector). `$rt`
# starts as the checked-in seed's value model (stale ok — it only has to run axc_seed and link
# gen1), then is RE-EMITTED from the current rt.ax by gen1 (stage C2) — gen1, NOT the seed,
# because a stale seed cannot compile a rt.ax that uses intrinsics added since the seed was cut.
# A failed link is FATAL — swallowing it leaves a stale binary from a prior run masking the break.
rt="$out/rt.ll"
gc="$out/gc.ll"
gcoff="$out/gcoff.ll"
# axc_seed is kept under the SHA-256 of the seeds, so that `--refresh-seed` and the run that checks the new seeds
# start lli once each. AX_OBJ_CACHE=0 turns it off; the newest 8 are kept.
objs="$out/objs"
sha() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }
if [[ "${AX_OBJ_CACHE:-1}" == 0 ]]; then objs=""; else mkdir -p "$objs"; fi
# wait for each of the given jobs; one failure is a failure
join() { local p rc=0; for p in "$@"; do wait "$p" || rc=1; done; return $rc; }
# Apple Silicon: the program $1 from these objects and this IR, linked by the compiler $boot
link() {
  local to="$1"; shift
  "$boot" mac-exe "$to.new" "$@" || { echo "rebuild-native: FAIL — our own backend did not make $to"; exit 1; }
  mv -f "$to.new" "$to"
}
boot="$out/axc_gen1"
if (( dev && !own )); then echo "rebuild-native: --dev is for x86-64 Linux"; exit 2; fi
export AX_BACKEND=own
obj=own-obj; (( own )) || obj=mac-obj
compile() { local why; why=$("$boot" "$obj" "$1" "$2") || { echo "rebuild-native: FAIL — $why" >&2; exit 1; }; }
# the program axc_seed from the seeds: LLVM's lli runs the seed, which does what is given ($1 ..)
plain() { sed -E 's/^(@[^ ]+ = internal )thread_local /\1/' "$1"; }
loops() { "$(llvm opt)" -passes='function(sroa,tailcallelim)' - -o -; }
run_seed() {
  gunzip -c "$seed" > "$out/seed.ll"
  gunzip -c "$rtseed" > "$rt"
  local key="" lli
  if [[ -n "$objs" ]]; then key="$objs/$(cat "$out/seed.ll" "$rt" | sha).seed"; fi
  if [[ -n "$key" && -s "$key" ]]; then cp "$key" "$out/axc_seed"; touch "$key"; return; fi
  lli="$(llvm lli)"
  echo "    $lli runs the seed; about a minute, once per seed"
  # On a Mac it runs a copy. lli has no thread-local variables there, and the compiler starts no threads. lli also
  # does not make loops of self-calls, and the 64 MB of stack a Mac allows are not enough without that.
  local run="$out/seed.ll" lib="$rt"
  if [[ "$AX_HOST" == darwin-arm64 ]]; then
    run="$out/seed.run.bc"; lib="$out/rt.run.bc"
    { plain "$out/seed.ll" | loops > "$run" && plain "$rt" | loops > "$lib"; } || { echo "rebuild-native: FAIL — opt on the seed"; exit 1; }
  fi
  "$lli" -O0 --extra-module="$lib" "$run" "$1" "$out/axc_seed" "$out/seed.ll" "$rt" \
    || { echo "rebuild-native: FAIL — the seed did not make itself a program"; exit 1; }
  if [[ -n "$key" ]]; then cp "$out/axc_seed" "$key.new" && mv "$key.new" "$key"; fi
}
if (( own )); then
  # $1 = the IR of a compiler, $2 = the program, $3 = the runtime to put it on
  own_axc() {
    "$boot" own-exe "$2.new" "$3" "$1" || { echo "rebuild-native: FAIL — our own backend did not make $2"; exit 1; }
    mv -f "$2.new" "$2"
  }
  printf '@ax_gc_default = global i64 0\n' > "$gcoff"
  if (( dev )); then
    [[ -x "$boot" ]] || { echo "rebuild-native: --dev needs one full rebuild first (scripts/rebuild-native.sh)"; exit 2; }
    rm -f "$out"/axc{,_own} "$out"/{rt,gc}.ax "$out"/{own,owngc,owninterp,llvm,llvmgc}.exe
  else
    rm -f "$out"/axc{_seed,_gen1,_own,} "$out"/{rt,gc}.ax "$out"/{own,owngc,owninterp,llvm,llvmgc}.exe "$out/rt.cache.ll"   # never let stale binaries mask a failed stage
    echo "==> stage A: the checked-in seeds (axc IR + rt value model) -> axc_seed"
    run_seed own-seed
    echo "==> stage C (gen1): axc_seed re-emits the compiler from current source (resolving its own use graph)"
    # gen1 gets the SEED's runtime: the current rt.ax may need a function that only the current compiler emits
    "$out/axc_seed" own-base "$out/ownseed.exe" "$rt" || { echo "rebuild-native: FAIL — the seed's runtime"; exit 1; }
    emit_self "$out/axc_seed" > "$out/gen1.ll" || refused axc_seed "$out/gen1.ll"
    boot="$out/axc_seed" own_axc "$out/gen1.ll" "$out/axc_gen1" "$out/ownseed.exe"
  fi
else
rm -f "$out"/axc{_seed,_gen1,_own,} "$out"/{rt,gc}.ax "$out"/own{,gc,interp}.exe "$out/rt.cache.ll"   # never let stale binaries mask a failed stage

echo "==> stage A: the checked-in seeds (axc IR + rt value model) -> axc_seed"
# no collector here: axc_seed and axc_gen1 only emit, and rt.ll's weak floor closes its names
# the seed is the Linux one, so its flags for creating a file are Linux's; ow_write removes the old file first, and
# what is left of them on a Mac still creates a new one
run_seed mac-exe
echo "==> stage C (gen1): axc_seed re-emits the compiler from current source (resolving its own use graph)"
cp "$rt" "$out/seedrt.ll"                       # gen1 gets the SEED's runtime (old value model, still correct)
emit_self "$out/axc_seed" > "$out/gen1.ll" || refused axc_seed "$out/gen1.ll"
boot="$out/axc_seed" link "$out/axc_gen1" "$out/gen1.ll" "$out/seedrt.ll"
fi

echo "==> stage C2: gen1 (current codegen) re-emits rt.ll from CURRENT rt.ax"
"$boot" emit-lib selfhost/rt.ax > "$rt"   # replaces the seed's; gen2/gen3/smoke link this one
echo "==> stage C2b: gen1 emits the collector from gc.ax (ADR-0124; gc.ll needs no seed)"
"$boot" emit-gc selfhost/gc.ax > "$gc" & jobs_c2=($!)
# the interpreter for stage E2, beside the stages that do not need it
"$boot" emit-applib "$entry" > "$out/interp.ll" & jobs_c2+=($!)
printf '@ax_gc_default = global i64 0\n' > "$gcoff"   # axc's own link: collector present, default OFF

echo "==> stage D (gen2): axc_gen1 re-emits it -> axc (current codegen; pure-IR link incl. the collector)"
emit_self "$boot" > "$out/gen2.ll" || refused axc_gen1 "$out/gen2.ll"
join "${jobs_c2[@]}" || { echo "rebuild-native: FAIL — axc_gen1 could not emit the collector or the interpreter"; exit 1; }
compile "$out/interp.ll" "$out/interp.o" & job_interp=$!
compile "$rt" "$out/rt.o"
compile "$gc" "$out/gc.o"
if (( own )); then
  "$boot" own-base "$out/ownaxc.exe" "$gcoff" "$gc" "$rt" || { echo "rebuild-native: FAIL — our own backend did not make the runtime"; exit 1; }
  own_axc "$out/gen2.ll" "$out/axc" "$out/ownaxc.exe"
else
  link "$out/axc" "$out/gen2.ll" "$gcoff" "$out/rt.o" "$out/gc.o"
fi

# gen3 runs UNDER THE COLLECTOR (AX_GC=1, the heaviest compile in the repo): gen2 (untracked
# emit) == gen3 (collected emit) byte-for-byte then continuously proves the collector never
# perturbs compilation — the ADR-0067 §5c crux asserted by the gate on every run (ADR-0119).
if (( dev )); then echo "==> --dev: no fixpoint"; else
echo "==> stage E (gen3): fixpoint — axc re-emits itself under the collector, must equal gen2 byte-for-byte"
AX_GC=1 emit_self "$out/axc" > "$out/gen3.ll" & job_gen3=$!      # compared after stage F
fi

# The optimized axc, beside the stages that follow: the same IR and runtime through LLVM. Kept like axc_seed under the
# SHA-256 of what it is made of and how. -O2 for size is as fast here as plain -O2 and smaller. (`-Os` says nearly
# the same, but LLVM after 22 refuses it.) Without -vectorize-slp=false LLVM 22 makes 21 KB of vector code of SHA-256, which is slower.
# The target is named because LLVM 22 otherwise takes it that there is no memcpy, and copies byte by byte.
fast_opts=(-O2 -force-attribute=optsize -vectorize-slp=false)
fast_axc() {
  local d="$out/fast" key="" opt="$1" llc="$2"
  rm -rf "$d"; mkdir -p "$d"
  if [[ -n "$objs" ]]; then key="$objs/$({ cat "$out/gen2.ll" "$gcoff" "$gc" "$rt" selfhost/link.ax selfhost/elf.ax selfhost/macho.ax; echo "${fast_opts[@]}"; "$opt" --version; "$llc" --version; } | sha).fast"; fi
  if [[ -n "$key" && -s "$key" ]]; then cp "$key" "$d/axc"; touch "$key"; else
    if (( own )); then
      "$opt" "${fast_opts[@]}" -mtriple=x86_64-unknown-linux-gnu "$out/gen2.ll" -o "$d/axc.bc" && "$llc" -O2 -relocation-model=static -filetype=obj "$d/axc.bc" -o "$d/axc.o" \
        && "$boot" llvm-base "$d/base" "$gcoff" "$gc" "$rt" && "$boot" link-exe "$d/axc" "$d/base" "$d/axc.o" || return 1
    else
      "$opt" "${fast_opts[@]}" -mtriple=arm64-apple-macosx11.0.0 "$out/gen2.ll" -o "$d/axc.bc" && "$llc" -O2 -filetype=obj "$d/axc.bc" -o "$d/axc.o" \
        && "$boot" mac-exe "$d/axc" "$d/axc.o" "$gcoff" "$out/rt.o" "$out/gc.o" || return 1
    fi
    if [[ -n "$key" ]]; then cp "$d/axc" "$key.new" && mv "$key.new" "$key"; fi
  fi
  emit_self "$d/axc" | cmp -s - "$out/gen2.ll" || { echo "the compiler LLVM made emits another compiler" >&2; return 1; }
}
job_fast=""
if (( !dev )) && [[ "${AX_AXC_OPT:-1}" != 0 ]]; then
  if opt=$(llvm opt 2>/dev/null) && llc=$(llvm llc 2>/dev/null); then fast_axc "$opt" "$llc" & job_fast=$!
  else echo "    (no LLVM opt and llc: axc stays as our own backend made it, which is slower)"; fi
fi

# The effect gradient's `axc build` embeds the interpreter for an un-native effect shape (ADR-0085). Emit
# the interpreter unit as an APPLICATION library once and compile it to interp.o, so `axc build` links a
# tiny wrapper against it instead of re-emitting the ~95k-line interpreter per program (~8x faster build).
# A local build artifact (like axc itself), not shipped — .o is not portable; the source is the seed.
echo "==> stage E2: interpreter -> interp.o (effect gradient's axc build embeds it, ADR-0085)"
join "$job_interp" || { echo "rebuild-native: FAIL — interp.ll was refused"; exit 1; }

# What a build would otherwise make from rt.ax and gc.ax every time (llvm.ax rt_built). The two source
# copies go last: axc uses the pieces only while they equal the sources.
echo "==> stage E3: the runtime pieces beside axc (rt.o, gc.o, rt.inl; ADR-0144)"
"$out/axc" emit-inl > "$out/rt.inl"
cp selfhost/rt.ax selfhost/gc.ax "$out/"
# What a build puts a program on (ADR-0212, elf.ax elf_base): the runtime as a program with fixed addresses, alone,
# with the collector, and with the interpreter too. Where LLVM's opt and llc are installed, the first two also as
# LLVM compiles them, and then programs of both backends are put on those (ADR-0238).
if (( own )); then
  "$out/axc" own-base "$out/own.exe" "$rt"
  "$out/axc" own-base "$out/owngc.exe" "$gc" "$rt"
  "$out/axc" own-base "$out/owninterp.exe" "$gc" "$rt" "$out/interp.ll"
  "$out/axc" llvm-base "$out/llvm.exe" "$rt" 2>/dev/null && "$out/axc" llvm-base "$out/llvmgc.exe" "$gc" "$rt" \
    || echo "    (no LLVM opt and llc: --backend=llvm will not work)"
fi

echo "==> stage F: smoke test — axc build fib(10) -> 55 (pure emitted IR, no C anywhere)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
printf 'fn fib(n: i64) -> i64 { if n < 2 { n } else { fib(n - 1) + fib(n - 2) } } fn main() -> i64 { fib(10) }' > "$tmp/p.ax"
"$out/axc" build "$tmp/p.ax"
set +e; "$tmp/p"; code=$?; set -e
[[ "$code" == "55" ]] || { echo "rebuild-native: FAIL — fib(10) = $code, expected 55"; exit 1; }
cmp <("$out/axc" emit "$tmp/p.ax") <(AX_RT_CACHE=/dev/null/disabled "$out/axc" emit "$tmp/p.ax") \
  || { echo "rebuild-native: FAIL — rt.inl changes the emitted IR"; exit 1; }

if (( !dev )); then
  join "$job_gen3" || { echo "rebuild-native: FAIL — axc could not re-emit itself under the collector"; exit 1; }
  if ! cmp -s "$out/gen2.ll" "$out/gen3.ll"; then
    echo "rebuild-native: FAIL — fixpoint broken (gen2 != gen3); the compiler is not self-stable"
    echo "                (gen3 ran under AX_GC=1 — if an untracked re-emit matches gen2, suspect"
    echo "                 the ADR-0067 collector, not codegen; see ADR-0119)"
    exit 1
  fi
  echo "==> stage E: gen2 == gen3"
  if [[ -n "$job_fast" ]]; then
    wait "$job_fast" || { echo "rebuild-native: FAIL — LLVM did not make a working axc (AX_AXC_OPT=0 leaves this out)"; exit 1; }
    mv -f "$out/axc" "$out/axc_own"       # the full gate tests this one too
    mv -f "$out/fast/axc" "$out/axc"; rm -rf "$out/fast"
    echo "==> stage E4: axc is the one LLVM optimized; it emits gen2 too"
  fi
fi

if [[ -n "$objs" ]]; then find "$objs" -type f | xargs ls -t | tail -n +9 | xargs rm -f; fi

if (( dev )); then echo "==> OK: a development axc -> $out/axc (not checked: run scripts/rebuild-native.sh before a commit)"; exit 0; fi

echo "==> stage G: the restricted-execution launcher (compiler/restricted, ADR-0176) -> ax-restricted"
../scripts/build-restricted.sh

echo "==> OK: axc rebuilt from source and the checked-in seeds."
echo "        fixpoint byte-for-byte; -> $out/axc"

if [[ "${1:-}" == --refresh-seed ]]; then
  # The seeds only read sources and emit to stdout. Keep a single Linux-ABI pair
  # in Git even when re-blessing from Darwin (open flags differ between hosts).
  if [[ "$AX_HOST" == darwin-arm64 ]]; then
    AX_HOST=linux-x86_64 emit_self "$out/axc" > "$tmp/axc.ll"
    AX_HOST=linux-x86_64 "$out/axc" emit-lib selfhost/rt.ax > "$tmp/rt.ll"
    gzip -nc "$tmp/axc.ll" > "$tmp/axc.ll.gz"
    gzip -nc "$tmp/rt.ll" > "$tmp/rt.ll.gz"
  else
    gzip -nc "$out/gen2.ll" > "$tmp/axc.ll.gz"
    gzip -nc "$rt" > "$tmp/rt.ll.gz"
  fi
  mv -f "$tmp/axc.ll.gz" "$seed"
  mv -f "$tmp/rt.ll.gz" "$rtseed"
  echo "==> Refreshed seeds; rerun scripts/rebuild-native.sh to validate the new pair."
fi
