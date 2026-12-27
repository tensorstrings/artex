#!/usr/bin/env bash
# Rebuild `axc` with NO Rust and NO C — from the checked-in seed + the current .ax source
# (artex-0tb.14.4; C floor retired by ADR-0124).
#
# We ship the compiler's own LLVM IR as a seed (compiler/seed/axc.ll.gz + rt.ll.gz), which can be read, and
# rebuild axc from it and the current selfhost/*.ax source. The seed may be STALE - it only has to parse the
# current source (bootstrap-restaging.md, ADR-0033/0064). The chain seed -> gen1 -> gen2 -> gen3 converges: gen2
# and gen3 are both the current-source compiler compiling itself, so they must be byte-identical.
#
#   seed  (checked-in IR)   LLVM's lli runs it, once per seed: it makes itself a program   -> axc_seed
#   gen1  axc_seed emits current source                      -> axc_gen1
#   gen2  axc_gen1 emits current source                      -> axc        [current codegen]
#   gen3  axc emits current source (under AX_GC=1)           -> assert == gen2  (fixpoint)
#
# On x86-64 Linux the compiler turns its IR into programs itself (own.ax, elf.ax; ADR-0212, ADR-0219): no C
# compiler and no linker runs. On Apple Silicon clang still does that.
#
# Every link is emitted IR only (ADR-0124): the program module carries its own entry floor
# (argv state + abort stubs), rt.ll the value model + the weak non-GC floor, gc.ll the
# collector (emitted from gc.ax at stage C2b — it needs no seed), and gcoff.ll the 1-line
# strong `@ax_gc_default = 0` override that keeps axc's own COMPILE work untracked (the
# -DAX_GC_DEFAULT_OFF replacement; per-allocation tracking is ~1.6x on whole-compiler emits).
#
# axc resolves its own `use` graph from the entry file (ADR-0064 b2) — no external module
# concatenation, no hand-maintained list. Pass --refresh-seed to update the canonical pair
# after a successful build. A plain rebuild never edits tracked files.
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
(( own )) || command -v clang >/dev/null || { echo "rebuild-native: clang not found (the compiled foundation)"; exit 2; }

# Emitting the whole compiler is deeply recursive. Lift the stack limit so axc's recursive
# descent over its own source does not overflow.
ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true

out="target/native"; mkdir -p "$out"
seed="seed/axc.ll.gz"
rtseed="seed/rt.ll.gz"

# the unit ENTRY — axc resolves the use graph itself (ADR-0064 b2; the mods= lockstep is dead).
entry="selfhost/artex.ax"
# The compiler's own IR leaves out the inlinable runtime copies (ADR-0169 fix 4): they made axc a third
# larger and doubled the CPU time clang needs, and axc is no faster with them.
emit_self() { AX_RT_INLINE=0 "$1" emit "$entry" axc_main; }

# link emitted IR against the Artex value-model library (+ optionally the collector). `$rt`
# starts as the checked-in seed's value model (stale ok — it only has to run axc_seed and link
# gen1), then is RE-EMITTED from the current rt.ax by gen1 (stage C2) — gen1, NOT the seed,
# because a stale seed cannot compile a rt.ax that uses intrinsics added since the seed was cut.
# A failed link is FATAL — swallowing it leaves a stale binary from a prior run masking the break.
rt="$out/rt.ll"
gc="$out/gc.ll"
gcoff="$out/gcoff.ll"
# --export-dynamic (ADR-0100): axc's own @ax_* runtime symbols must be dlopen-visible so the
# interpreter tier (axc test/repl) can run JIT'd objects that call back into the value model.
# -O2: LLVM tail-call elimination is the compiler's own O(1)-stack floor (ADR-0116 gate 2).
export_dynamic=-Wl,--export-dynamic
if [[ "$AX_HOST" == darwin-arm64 ]]; then export_dynamic=-Wl,-export_dynamic; fi
# Drop unreachable code, as a user build does (llvm.ax ll_gc_flags); Darwin keeps every symbol.
sections=(); [[ "$AX_HOST" == darwin-arm64 ]] || sections=(-ffunction-sections -fdata-sections)
# compile the IR ($1) to $2, unless it is byte for byte the IR ($3) of an object we just made ($4).
# With a fresh seed the three generations are equal and clang (28 s of CPU) runs once.
# Across runs too (artex-j5k3): an object is kept under the SHA-256 of its IR, the flags and the version of
# clang, so `--refresh-seed` and the run that checks the new seeds compile the same IR once. The emitters
# always run; only clang on known bytes is saved. AX_OBJ_CACHE=0 turns it off; the newest 8 are kept.
clang_id=""; (( own )) || clang_id="$(clang --version | head -2) ${sections[*]:-}"
objs="$out/objs"
if [[ "${AX_OBJ_CACHE:-1}" == 0 ]] || ! command -v sha256sum >/dev/null; then objs=""; else mkdir -p "$objs"; fi
compile() {
  if [[ -n "${3:-}" ]] && cmp -s "$1" "$3"; then cp "$4" "$2"; return; fi
  local key=""
  if [[ -n "$objs" ]]; then
    key="$objs/$( { printf '%s\n' "$clang_id"; cat "$1"; } | sha256sum | cut -d' ' -f1).o"
    if [[ -s "$key" ]]; then cp "$key" "$2"; touch "$key"; return; fi
  fi
  clang -O2 ${sections[@]+"${sections[@]}"} -Wno-override-module -c "$1" -o "$2" || return
  if [[ -n "$key" ]]; then cp "$2" "$key.${2##*/}" && mv "$key.${2##*/}" "$key"; fi      # no BASHPID in the bash 3.2 of macOS
}
# wait for each of the given jobs; one failure is a failure
join() { local p rc=0; for p in "$@"; do wait "$p" || rc=1; done; return $rc; }
# the compiler's own code: `optsize` makes axc 5% smaller and it is no slower. (-Os and -Oz give more code
# than this, and -Oz is slower.) Not for the runtime, the collector or the interpreter.
compile_self() {
  if [[ -n "${3:-}" ]] && cmp -s "$1" "$3"; then cp "$4" "$2"; return; fi
  sed '/^define /s/ {$/ optsize {/' "$1" > "$2.ll"
  compile "$2.ll" "$2"; rm -f "$2.ll"
}
link() {
  local log
  # -lm (ADR-0128): rt.ll's libm bridges (@ax_sqrt..@ax_hypot) resolve from libm at link.
  if ! log=$(clang -O2 "$export_dynamic" "$@" -lm 2>&1); then
    printf '%s\n' "$log" | grep -v 'overriding the module target triple\|warning generated' || true
    echo "rebuild-native: FAIL — clang link failed for ${*: -1}"; exit 1
  fi
  printf '%s\n' "$log" | grep -v 'overriding the module target triple\|warning generated' || true
}
boot="$out/axc_gen1"
if (( dev && !own )); then echo "rebuild-native: --dev is for x86-64 Linux"; exit 2; fi
if (( own )); then
  export AX_BACKEND=own
  compile() { local why; why=$("$boot" own-obj "$1" "$2") || { echo "rebuild-native: FAIL — $why" >&2; exit 1; }; }
  # $1 = the IR of a compiler, $2 = the program, $3 = the runtime to put it on
  own_axc() {
    "$boot" own-exe "$2.new" "$3" "$1" || { echo "rebuild-native: FAIL — our own backend did not make $2"; exit 1; }
    mv -f "$2.new" "$2"
  }
  printf '@ax_gc_default = global i64 0\n' > "$gcoff"
  if (( dev )); then
    [[ -x "$boot" ]] || { echo "rebuild-native: --dev needs one full rebuild first (scripts/rebuild-native.sh)"; exit 2; }
    rm -f "$out/axc" "$out"/{rt,gc}.ax "$out"/{own,owngc,owninterp,llvm,llvmgc}.exe
  else
    rm -f "$out"/axc{_seed,_gen1,} "$out"/{rt,gc}.ax "$out"/{own,owngc,owninterp,llvm,llvmgc}.exe "$out/rt.cache.ll"   # never let stale binaries mask a failed stage
    echo "==> stage A: the checked-in seeds (axc IR + rt value model) -> axc_seed"
    gunzip -c "$seed" > "$out/seed.ll"
    gunzip -c "$rtseed" > "$rt"
    key=""; if [[ -n "$objs" ]]; then key="$objs/$(cat "$out/seed.ll" "$rt" | sha256sum | cut -d' ' -f1).seed"; fi
    if [[ -n "$key" && -s "$key" ]]; then cp "$key" "$out/axc_seed"; touch "$key"; else
      lli=""; for v in "${AX_LLVM_BIN:+$AX_LLVM_BIN/lli}" lli lli-22 lli-21 lli-20 lli-19 lli-18 lli-17; do
        if [[ -n "$v" ]] && command -v "$v" >/dev/null; then lli="$v"; break; fi
      done
      [[ -n "$lli" ]] || { echo "rebuild-native: the first build runs the seed with LLVM's lli: install the package llvm (17 or newer), or set AX_LLVM_BIN"; exit 2; }
      echo "    $lli runs the seed; about a minute, once per seed"
      "$lli" -O0 --extra-module="$rt" "$out/seed.ll" own-seed "$out/axc_seed" "$out/seed.ll" "$rt" \
        || { echo "rebuild-native: FAIL — the seed did not make itself a program"; exit 1; }
      if [[ -n "$key" ]]; then cp "$out/axc_seed" "$key.new" && mv "$key.new" "$key"; fi
    fi
    echo "==> stage C (gen1): axc_seed re-emits the compiler from current source (resolving its own use graph)"
    # gen1 gets the SEED's runtime: the current rt.ax may need a function that only the current compiler emits
    "$out/axc_seed" own-base "$out/ownseed.exe" "$rt" || { echo "rebuild-native: FAIL — the seed's runtime"; exit 1; }
    emit_self "$out/axc_seed" > "$out/gen1.ll"
    boot="$out/axc_seed" own_axc "$out/gen1.ll" "$out/axc_gen1" "$out/ownseed.exe"
  fi
else
rm -f "$out/axc_seed" "$out/axc_gen1" "$out/axc" "$out"/{rt,gc}.ax "$out"/own{,gc,interp}.exe "$out/rt.cache.ll"   # never let stale binaries mask a failed stage

echo "==> stage A: clang the checked-in seeds (axc IR + rt value model) -> axc_seed (pure IR)"
gunzip -c "$seed" > "$out/seed.ll"
gunzip -c "$rtseed" > "$rt"
# seed-vintage links carry no collector: axc_seed/axc_gen1 only EMIT (untracked either way);
# rt.ll's weak non-GC floor closes the GC symbols. The collector joins at stage D.
compile_self "$out/seed.ll" "$out/seed.o"
link "$out/seed.o" "$rt" -o "$out/axc_seed"

echo "==> stage C (gen1): axc_seed re-emits the compiler from current source (resolving its own use graph)"
emit_self "$out/axc_seed" > "$out/gen1.ll"
compile_self "$out/gen1.ll" "$out/gen1.o" "$out/seed.ll" "$out/seed.o"
link "$out/gen1.o" "$rt" -o "$out/axc_gen1"      # gen1 links the SEED rt (old value model, still correct)
fi

echo "==> stage C2: gen1 (current codegen) re-emits rt.ll from CURRENT rt.ax"
"$boot" emit-lib selfhost/rt.ax > "$rt"   # replaces the seed's; gen2/gen3/smoke link this one
echo "==> stage C2b: gen1 emits the collector from gc.ax (ADR-0124; gc.ll needs no seed)"
"$boot" emit-gc selfhost/gc.ax > "$gc" & jobs_c2=($!)
# the interpreter for stage E2, beside the stages that do not need it
"$boot" emit-applib "$entry" > "$out/interp.ll" & jobs_c2+=($!)
printf '@ax_gc_default = global i64 0\n' > "$gcoff"   # axc's own link: collector present, default OFF

echo "==> stage D (gen2): axc_gen1 re-emits it -> axc (current codegen; pure-IR link incl. the collector)"
emit_self "$boot" > "$out/gen2.ll"
join "${jobs_c2[@]}" || { echo "rebuild-native: FAIL — axc_gen1 could not emit the collector or the interpreter"; exit 1; }
compile "$out/interp.ll" "$out/interp.o" & job_interp=$!
(( own )) || compile_self "$out/gen2.ll" "$out/gen2.o" "$out/gen1.ll" "$out/gen1.o"
compile "$rt" "$out/rt.o"
compile "$gc" "$out/gc.o"
# JIT objects (ADR-0100) call the value model and nothing else in the host: export what an application
# module can declare and the two runtime modules define, not the compiler's own functions. The compiler
# looks up ax_args_n itself (project.ax pj_argc).
{ echo '{ ax_args_n; ax_args_p; g_rg_any;'
  sed -n 's/^define .*@\(ax_[A-Za-z0-9_]*\)(.*/\1;/p' "$rt" "$gc"
  sed -n 's/^declare .*@\(ax_[A-Za-z0-9_]*\)(.*/\1;/p' "$out/interp.ll"
  echo '};'; } > "$out/rt.dyn"
if [[ "$AX_HOST" != darwin-arm64 ]]; then export_dynamic="-Wl,--gc-sections,-z,noseparate-code,-z,pack-relative-relocs,--dynamic-list=$out/rt.dyn"; fi
if (( own )); then
  "$boot" own-base "$out/ownaxc.exe" "$gcoff" "$gc" "$rt" || { echo "rebuild-native: FAIL — our own backend did not make the runtime"; exit 1; }
  own_axc "$out/gen2.ll" "$out/axc" "$out/ownaxc.exe"
else link "$out/gen2.o" "$out/rt.o" "$out/gc.o" "$gcoff" -o "$out/axc"
fi

# gen3 runs UNDER THE COLLECTOR (AX_GC=1, the heaviest compile in the repo): gen2 (untracked
# emit) == gen3 (collected emit) byte-for-byte then continuously proves the collector never
# perturbs compilation — the ADR-0067 §5c crux asserted by the gate on every run (ADR-0119).
if (( dev )); then echo "==> --dev: no fixpoint"; else
echo "==> stage E (gen3): fixpoint — axc re-emits itself under the collector, must equal gen2 byte-for-byte"
AX_GC=1 emit_self "$out/axc" > "$out/gen3.ll" & job_gen3=$!      # compared after stage F
fi

# The effect gradient's `axc build` embeds the interpreter for an un-native effect shape (ADR-0085). Emit
# the interpreter unit as an APPLICATION library once and compile it to interp.o, so `axc build` links a
# tiny wrapper against it instead of re-emitting the ~95k-line interpreter per program (~8x faster build).
# A local build artifact (like axc itself), not shipped — .o is not portable; the source is the seed.
echo "==> stage E2: interpreter -> interp.o (effect gradient's axc build embeds it, ADR-0085)"
join "$job_interp" || { echo "rebuild-native: FAIL — interp.ll was refused"; exit 1; }

# What a build would otherwise make from rt.ax and gc.ax every time (llvm.ax rt_built). The two source
# copies go last: axc uses the pieces only while they equal the sources.
echo "==> stage E3: the runtime pieces beside axc (rt.o, gc.o, rt.inl, rt.dyn; ADR-0144)"
"$out/axc" emit-inl > "$out/rt.inl"
cp selfhost/rt.ax selfhost/gc.ax "$out/"
# What a build puts a program on (ADR-0212, elf.ax elf_base): the runtime as a program with fixed addresses, alone,
# with the collector, and with the interpreter too. Where LLVM's opt and llc are installed, the first two also as
# LLVM compiles them, for --backend=llvm.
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
