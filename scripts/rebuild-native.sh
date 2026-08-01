#!/usr/bin/env bash
# Rebuild `axc` with NO Rust — from the checked-in seed + the current .ax source (artex-0tb.14.4).
#
# This is the "Rust host is not needed to build the compiler" proof. Like rustc bootstrapping from
# a prebuilt beta, we ship the compiler's own LLVM IR as a seed (compiler/seed/axc.ll.gz) and use
# ONLY clang + that seed + the current selfhost/*.ax source to rebuild axc. The re-anchored
# fixpoint (bootstrap-restaging.md, ADR-0033/0064): the seed may be STALE — it only has to parse
# the current source. The chain seed -> gen1 -> gen2 -> gen3 converges: gen2 and gen3 are both the
# current-source compiler compiling itself, so they must be byte-identical.
#
#   seed  (checked-in IR)   clang seed.ll + runtime.c        -> axc_seed   [stale ok, no Rust]
#   gen1  axc_seed emits current source                      -> axc_gen1
#   gen2  axc_gen1 emits current source                      -> axc        [current codegen]
#   gen3  axc emits current source                           -> assert == gen2  (fixpoint)
#
# axc resolves its own `use` graph from the entry file (ADR-0064 b2) — no external module
# concatenation, no hand-maintained list. To REFRESH the seeds (Rust-free): run this script,
# then `gzip -c compiler/target/native/gen2.ll > compiler/seed/axc.ll.gz` and
# `gzip -c compiler/target/native/rt.ll > compiler/seed/rt.ll.gz`.
set -euo pipefail

cd "$(dirname "$0")/../compiler"
command -v clang >/dev/null || { echo "rebuild-native: clang not found (the compiled foundation)"; exit 2; }

# Emitting the whole compiler is deeply recursive (the Rust seed uses a 512 MB thread for the same
# reason). Lift the stack limit so axc's recursive descent over its own source does not overflow.
ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true

out="target/native"; mkdir -p "$out"
# The value model now lives in Artex (selfhost/rt.ax -> rt.ll, artex-9j2.5); the C is the floor-only
# runtime_min.c (runtime.c with the value model compiled out). Every binary links rt.ll + runtime_min.c.
runtime="selfhost/runtime_min.c"
seed="seed/axc.ll.gz"
rtseed="seed/rt.ll.gz"

# the unit ENTRY — axc resolves the use graph itself (ADR-0064 b2; the mods= lockstep is dead).
entry="selfhost/artex.ax"

# link an IR file against the Artex value-model library + the C floor. `$rt` starts as the checked-in
# seed's value model (stale ok — it only has to run axc_seed and link gen1), then is RE-EMITTED from
# the current rt.ax by gen1 (stage C2) — gen1, NOT the seed, because a stale seed cannot compile a
# rt.ax that uses intrinsics added since the seed was cut (e.g. mem_realloc, ADR-0067).
# A failed link is FATAL — swallowing it leaves a stale binary from a prior run masking the break.
rt="$out/rt.ll"
link() {
  local log
  # --export-dynamic (ADR-0100): axc's own @ax_* runtime symbols must be dlopen-visible so the
  # interpreter tier (axc test/repl) can run JIT'd objects that call back into the value model.
  # -O2: LLVM tail-call elimination is the compiler's own O(1)-stack floor (ADR-0116 gate 2) —
  # eval.ax's self-tail interpreter walk and every hoisted loop helper rely on it. The old
  # ADR-0038 TCE evidence was the retired MLIR -O3 tier; a bare `clang` link eliminated nothing.
  # gc.c (ADR-0119 / artex-panx): axc links the ADR-0067 collector so its interpreter surfaces
  # (`axc run` fallback / `axc test` interpreter tier / repl) can collect — they re-exec into a
  # GC-armed child (AX_GC=1). -DAX_GC_DEFAULT_OFF keeps axc's own COMPILE work untracked
  # (per-allocation tracking is ~7-25x on whole-compiler emits); AX_GC=1/0 at runtime overrides.
  # Linking gc.c changes no emitted IR (interposition is at the malloc/free/realloc symbols, the
  # ADR-0067 §5c crux). -DAX_GC_REGISTRY compiles runtime.c's non-GC fallback floor out of the
  # runtime TU (artex-8uye).
  if ! log=$(clang -O2 -Wl,--export-dynamic "$1" "$rt" "$runtime" -DAX_GC_REGISTRY -DAX_GC_DEFAULT_OFF selfhost/gc.c -o "$2" 2>&1); then
    printf '%s\n' "$log" | grep -v 'overriding the module target triple\|warning generated' || true
    echo "rebuild-native: FAIL — clang link failed for $2"; exit 1
  fi
  printf '%s\n' "$log" | grep -v 'overriding the module target triple\|warning generated' || true
}
rm -f "$out/axc_seed" "$out/axc_gen1" "$out/axc"   # never let stale binaries mask a failed stage

echo "==> stage A: clang the checked-in seed (axc + rt value model) -> axc_seed (no Rust)"
gunzip -c "$seed" > "$out/seed.ll"
gunzip -c "$rtseed" > "$rt"
link "$out/seed.ll" "$out/axc_seed"

echo "==> stage C (gen1): axc_seed re-emits the compiler from current source (resolving its own use graph)"
"$out/axc_seed" emit "$entry" axc_main > "$out/gen1.ll"
link "$out/gen1.ll" "$out/axc_gen1"               # gen1 links the SEED rt (old value model, still correct)

echo "==> stage C2: gen1 (current codegen) re-emits rt.ll from CURRENT rt.ax (no Rust)"
"$out/axc_gen1" emit-lib selfhost/rt.ax > "$rt"   # replaces the seed's; gen2/gen3/smoke link this one

echo "==> stage D (gen2): axc_gen1 re-emits it -> axc (current codegen)"
"$out/axc_gen1" emit "$entry" axc_main > "$out/gen2.ll"
link "$out/gen2.ll" "$out/axc"

# gen3 runs UNDER THE COLLECTOR (AX_GC=1, the heaviest compile in the repo): gen2 (untracked
# emit) == gen3 (collected emit) byte-for-byte then continuously proves the collector never
# perturbs compilation — the ADR-0067 §5c crux asserted by the gate on every run (ADR-0119).
echo "==> stage E (gen3): fixpoint — axc re-emits itself under the collector, must equal gen2 byte-for-byte"
AX_GC=1 "$out/axc" emit "$entry" axc_main > "$out/gen3.ll"
if ! cmp -s "$out/gen2.ll" "$out/gen3.ll"; then
  echo "rebuild-native: FAIL — fixpoint broken (gen2 != gen3); the compiler is not self-stable"
  echo "                (gen3 ran under AX_GC=1 — if an untracked re-emit matches gen2, suspect"
  echo "                 the ADR-0067 collector, not codegen; see ADR-0119)"
  exit 1
fi

# The effect gradient's `axc build` embeds the interpreter for an un-native effect shape (ADR-0085). Emit
# the interpreter unit as an APPLICATION library once and compile it to interp.o, so `axc build` links a
# tiny wrapper against it instead of re-emitting the ~95k-line interpreter per program (~8x faster build).
# A local build artifact (like axc itself), not shipped — .o is not portable; the source is the seed.
echo "==> stage E2: interpreter -> interp.o (effect gradient's axc build embeds it, ADR-0085)"
"$out/axc" emit-applib "$entry" > "$out/interp.ll"
clang -O2 -c "$out/interp.ll" -o "$out/interp.o" 2>&1 | grep -v 'overriding the module target triple\|warning generated' || true

echo "==> stage F: smoke test — axc build fib(10) -> 55 (linking the Artex value model + the C floor)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
printf 'fn fib(n: i64) -> i64 { if n < 2 { n } else { fib(n - 1) + fib(n - 2) } } fn main() -> i64 { fib(10) }' > "$tmp/p.ax"
AX_RUNTIME="$(pwd)/$runtime" AX_RT_LIB="$(pwd)/$rt" "$out/axc" build "$tmp/p.ax" 2>&1 | grep -v 'overriding the module target triple\|warning generated' || true
set +e; "$tmp/p"; code=$?; set -e
[[ "$code" == "55" ]] || { echo "rebuild-native: FAIL — fib(10) = $code, expected 55"; exit 1; }

echo "==> OK: axc rebuilt from source with clang + the checked-in seed — NO Rust, NO cargo."
echo "        fixpoint byte-for-byte; -> $out/axc"
