<!-- fable-5 · 2026-07-28 · context: ADR-0099 step 4 left "port vs drop" of the Rust JIT tier as the
     owner's call; the owner chose PORT this session. This ADR fixes the architecture and rungs. -->
---
status: accepted
---

# The native JIT: the compiler is the JIT (port, not drop)

ADR-0099's step-4 fork — port the Rust adaptive-JIT tier (`jit.rs`/`scalar.rs`, the ADR-0022/0023
spine) to native Artex, or drop it and ship AOT-only — is resolved: **port** (owner, 2026-07-28).
The adaptive gradient is a vision commitment (epic `artex-wk0`: a runtime that profiles itself and
monotonically widens its own compiled coverage), not a convenience; AOT-only would orphan it.

## The decision that matters: subprocess-compiler JIT, not in-process codegen

The Rust tier JIT'd through MLIR + inkwell/ExecutionEngine — an in-process compiler stack that is
precisely the Rust residue ADR-0068 exists to remove. The native port does **not** rebuild that.
Instead:

> **The self-hosted compiler is the JIT.** A running program (or its embedded interpreter,
> ADR-0085) emits LLVM IR for a hot function **in-process** (the compiler unit is already linked
> into the embedded-interpreter runtime — `emit_ll_applib` is the compilation-unit emitter), shells
> `clang -shared` for machine code (the same external-tool floor `axc build` already stands on,
> ADR-0036), `dlopen`s the result, `dlsym`s the entry, and installs the raw address behind the
> existing indirect-call machinery (`call3` / the closure `fn`-pointer slot).

Why this shape wins:

- **Zero new substrate.** The emitter is the fixpoint-trusted `llvm.ax`; the only additions are two
  OS-floor intrinsics (`sys_dlopen`/`sys_dlsym` — extern libc symbols, exactly the `sys_open_r`
  pattern) and their `rt.ax` wrappers. No MLIR bindings, no LLVM C-API surface, no new language.
- **The shared value model erases the marshaling problem.** The Rust JIT spent most of its mass on
  the interp↔compiled value boundary. Here both sides speak `rt.ax`'s tagged i64 ABI natively — a
  JIT'd fn is indistinguishable from an AOT fn.
- **Latency fits the tier.** `clang -shared` costs ~100ms — wrong for a trace JIT, right for
  warmup-triggered function-level tiering (ADR-0022's model: interpret cold, compile hot once).
  The cross-run cache (`artex-wk0.7`) amortizes it to zero for steady workloads.
- **It generalizes.** The same nucleus (emit → shared object → dlopen → install) is the
  loading path for a future package/plugin story and the REPL's compiled tier.

Rejected alternative: in-process codegen via LLVM's C API through extern calls. Deferred, not
refuted — if compile latency ever dominates, the subprocess seam is exactly where an in-process
backend would slot; nothing above the seam changes.

## Rungs (each fixpoint-gated; compiler-unit edits follow the re-bless rule)

1. **The nucleus** (`artex-wk0.10`, this session): `sys_dlopen`/`sys_dlsym` floor intrinsics +
   `rt.ax` wrappers + surface builtins, and a demo that at runtime emits an applib for a fn,
   clangs it `-shared`, `dlopen`s, and `call3`s it — runtime compile-and-execute, end to end.
2. **The JIT library** (`artex-wk0.11`): `jit.ax` — `jit_compile(name, ftable) -> fnaddr` with a
   content-addressed `.so` cache dir (the wk0.7 seed), `--export-dynamic` on program links so
   non-self-contained fns resolve host runtime symbols at `dlopen`.
3. **Adaptive tiering in the embedded interpreter** (`artex-wk0.6`, the ADR-0022 transplant):
   call-count warmup in `eval.ax`'s dispatch; at threshold, classify + `jit_compile` + install in
   a fn→address table consulted before tree-walking. Compiled→dynamic callees trampoline back
   through the interpreter (the boundary the Rust tier called `artex_dyn_call`).
4. **Coverage widening + persistence** (`artex-wk0.6` tail + `artex-wk0.7`): widen what
   classifies as compilable; persist the cache across runs keyed by source hash (PGO-like).
5. **Retire `jit.rs`/`scalar.rs`** — the capabilities that matter are native; with them go the
   oracle modules they pinned (`runtime.rs`/`vc.rs`/`verify.rs`/`lia.rs`/`bytecode.rs`/
   `rational.rs`, per ADR-0099 step 4), and **the Rust crate deletes** (ADR-0068 realized).

## Consequences

- `dlopen`/`dlsym` join the named OS floor (extern symbols, linking-not-source, ADR-0068 §floor);
  a `.so` produced by the JIT is process-lifetime (no `dlclose` story needed for tiering).
- The interpreter tier remains the semantic authority: a JIT'd fn must be bit-identical to its
  interpreted result (the differential gate for rung 3 tests).
- JIT'd code is only as trustworthy as the emitter — which is the same emitter the fixpoint gates
  every rebuild. No second compiler appears.

Cross-references: ADR-0022/0023 (the adaptive model being transplanted), ADR-0036 (clang as the
external backend), ADR-0068 (the floor discipline), ADR-0085 (the embedded interpreter this tier
lives in), ADR-0099 (whose step 4 this completes the plan for). Beads: epic `artex-wk0`;
`artex-wk0.10` (rung 1), `artex-wk0.11` (rung 2), `artex-wk0.6` (rung 3-4), `artex-wk0.7`
(persistence), and the step-5 retirement rides ADR-0099.

## Execution status (2026-07-28, same session as the decision)

- **Rung 1 DONE** (`artex-wk0.10`, commit 859e0fc): `sys_dlopen`/`sys_dlsym` floor + `rt.ax`
  wrappers + surface builtins + `demos/jit_probe.ax` (runtime compile-and-call, CI-gated). Also
  fixed `ir_uses_runtime_effects` matching its own format-string constants (compiler-embedding
  units now run truly AOT-native).
- **Rung 2 DONE** (`artex-wk0.11`, commit e34b6d5): `jit.ax` — `jit_compile` with the
  content-addressed `.so` cache; `-Wl,--export-dynamic` on every host link (JIT'd objects resolve
  the host's value model — proven with a list-building fn); the interpreter tier gained the JIT
  floor + driver-IO builtins; `eval_call` unknown-fn guard (the artex-cfbs segfault class closed).
- **Rung 3 DONE** (`artex-wk0.6`, commit acb6211): the adaptive tier in `eval.ax` — opt-in
  profile → whole-unit JIT at warmup 8 → scalar-classified installs → `call3` dispatch.
  Differentially validated (meta-tower + compiled soak); **stark_tests 3.75× (40.4s → 10.8s)**
  with identical results. `jit.ax` joined the compiler unit (first unit cycle, walker-safe).
- **Rung 4 DONE** (`artex-wk0.12` + `artex-wk0.7`, commit 39efb98): `call6` (arity ≤ 6),
  type-directed Str marshaling off the fn row's declared types (a Str crosses as its cell —
  the shared-value-model identity; rettype-directed wrap), string-pure classifier admission,
  and the `AX_JIT_DIR` cache policy (content-hash keys make staleness impossible). Compiled-tier
  Str-return + arity-6 differentials in `demos/jit_tier_demo.ax`. Still open by owner choice:
  **default-on** (`AX_JIT` stays opt-in).
- **Rung 5 DONE** (same session): **`jit.rs`, `scalar.rs`, `lia.rs` deleted**, plus lib.rs's
  MLIR kernel core and the **`melior` dependency** (and the `evspike` leaf that referenced
  them). `runtime.rs` kept the two small type classifiers (moved in) and its
  `native_run_program` boundary now interprets — the meta-JIT backend IS the self-hosted tier.
  Host suite 141/0; experiments + zkstark features build. The crate's remainder is the single
  zkstark-tail cluster (see ADR-0099's step-4 status), deleting when general circuit→AIR
  arithmetization goes native (epic `artex-3p7v`).

## Which symbols are exported (2026-12-25)

`--export-dynamic` on every link kept the whole runtime in every program (a 176 KB hello world, 37 KB
without). On Linux a program now exports its symbols only when loaded code can reach them: it opens an
object other than itself, or looks up a name that is not a literal or contains `ax_` (llvm.ax
ll_call_exports, a `; ax:exports` line in the IR). Everything else is linked with `--gc-sections`. axc and
embedded-interpreter programs export the value model by name (`rt.dyn`), not the interpreter's own
functions. Darwin still exports everything.

## A second backend for the JIT (2026-12-26)

`AX_JIT=own` compiles a hot region with our own backend instead of `clang -shared`: in memory, in about a
millisecond, without the cache. `AX_JIT=1` is unchanged. Design and numbers: ADR-0212.
