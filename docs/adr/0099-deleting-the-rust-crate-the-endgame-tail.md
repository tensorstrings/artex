<!-- opus-4.8 · 2026-07-13 · context: after ADR-0098 the substrate (compile + seed) is 100% off-Rust;
     this sequences the removal of the last convenience/oracle residue so the Rust crate deletes. -->
---
status: accepted
---

# Deleting the Rust crate: the ADR-0068 endgame tail

After ADR-0098 (the ilt3 flip) the **substrate is already 100% off-Rust**: the compile path is native
`axc`, seed refresh is the native re-bless, and the Rust host's front-end + seed-birth were deleted.
What remains in `compiler/src` — the residual CLI, the prover driver, the REPL, the JIT tier, and the
differential oracles — is reachable by **nothing the product ships**. This ADR fixes the order in which
those retire so the Rust crate deletes entirely, realizing ADR-0068 to the letter. Owner-approved
sequence (2026-07-13).

## The residue, and each exit path

| Piece (Rust) | Reality | Successor | Difficulty |
|---|---|---|---|
| **cli residue** — `spec`, `doc`, `load_modules`/`load_unit`/`unit_source` | `doc` **already** exists natively (`llvm.ax::axc_doc`); loaders are redundant (axc resolves its own use graph) | native `axc spec` (the one gap) + delete the Rust `spec`/`doc`/loaders | **easy** |
| **repl** | interactive eval loop over the Rust tree-walker | a `.ax` REPL over `eval.ax` + stdin (systems layer) | **medium** (DX; artex-0tb) |
| **prover** — `verify.rs`/`vc.rs`/`lia.rs` | VC-gen is already `verify.ax`; `lia.ax` already decides the L1 fragment solver-free (what `axc verify` ships). Only the Z3/Lean **hand-off** is Rust | serialize a VC → SMT-LIB, spawn the solver (extern process), parse the verdict — all `.ax` over the systems layer. The **solver stays external** (ADR-0046/0068, not substrate) | **medium-hard** (artex-s7c) |
| **jit** — `jit.rs`/`scalar.rs` + Rust interp `runtime.rs` | the MLIR/inkwell adaptive-JIT tier; **not on any shipping path** (native run is AOT: emit IR → clang) | either a **new** native JIT (emit MLIR/LLVM textually, JIT via LLVM's C-API through extern calls, artex-wk0) **or drop it** (ship AOT-only) | **hardest / optional** |

Two notes that matter:

- **The prover port restores capability, it doesn't just tidy.** Today `axc verify` is Z3-free
  (decidable fragment only) and the Rust Z3 path is orphaned (its caller was deleted in ADR-0098). So
  s7c *fills a live gap* — nonlinear/quantified discharge, natively driven — not merely a port.
- **Substrate purity does not require the JIT.** `jit.rs`/`scalar.rs` are a Rust-only performance
  experiment with their own tests; the native path already runs AOT. "Replace it with `.ax`" is a *new
  feature* (native adaptive tiering), not a port — so the crate can delete on an AOT-only floor, with
  wk0 a later perf epic.

## The differential-oracle question (ADR-0068 consequence 3)

`typeck.rs`/`grade.rs`/`lia.rs`/`runtime.rs`/`vc.rs` are kept only as **oracles** (the ~218 host-internal
tests that still pass). Per ADR-0068, an oracle retires to a **frozen golden corpus** once its `.ax`
version is trusted + self-verified — exactly the pattern ADR-0098 applied to `visibility.rs`. Each
oracle names its retirement when its port is trusted; none is deleted by neglect.

## Sequence (each step shrinks the crate and keeps every gate green)

1. **cli residue → native.** Add `axc spec`; route `scripts/ax spec` native; delete the Rust
   `spec`/`doc` + `load_modules`/`load_unit`/`unit_source` (and any now-dead helpers/tests). `doc` is
   already native. **← this ADR's immediate next step.**
2. **repl → `.ax`** over `eval.ax` + a stdin line-reader on the systems layer (artex-0tb).
3. **prover driver → `.ax`** (artex-s7c): SMT-LIB serialization + solver subprocess + verdict parsing;
   the solver stays an external tool. Completes the honest floor natively.
4. **jit / interpreter decision** — port (artex-wk0, native tiered JIT) *or* drop (AOT-only). Retire the
   remaining oracles to golden corpora. **The Rust crate deletes; ADR-0068 is fully realized.**

Cross-references: ADR-0068 (endgame + the exit-path table this refines), ADR-0046 (honest floor — the
solver stays external, the driver becomes Artex), ADR-0071 (frozen seed grammar), ADR-0098 (the flip
that made the substrate off-Rust). Beads: `artex-0tb` (repl/DX), `artex-s7c` (native discharge),
`artex-wk0` (native JIT), plus a new bead for step 1.

## Execution status (2026-07-13)

- **Step 1 DONE** (`artex-kzf7`, commit 313fa83): `axc spec` native (byte-identical to the retired Rust
  `ax spec`); Rust `cli::spec`/`doc` deleted. `doc` was already native.
- **Step 2 DONE** (`artex-grcw`, commit 4cac63d): native `axc repl` over `eval.ax` + a new `rt.ax`
  stdin primitive; the **Rust `ax` binary is deleted** — `compiler/` is a library-only crate.
- **Step 3 DONE** (`artex-s7c`): native Z3 discharge driver (`selfhost/smt.ax`) — VC IR → SMT-LIB v2,
  `z3` as an external subprocess (`write_file`/`system`/`read_file`), wired into `axc verify` only
  (fixpoint-neutral). Fills the nonlinear gap; graceful without z3; regression-gated by
  `tests/smt_tests.ax`. Live-solver validation pending an env with z3 installed.
- **Step 4 IN PROGRESS** (2026-07-28, first increment — the replace-before-delete subset):
  **`typeck.rs`, `grade.rs`, `cli.rs` deleted** (+ the stray `jit.rs.probe`), with their ~133
  quarantined differential tests (the `#[ignore]` set from the ilt3 flip) and the two loader-based
  integration harnesses (`tests/modules.rs`, `tests/ax_examples.rs`). Successor gates per the
  ADR-0098 visibility pattern: the fixpoint + `scripts/ax-test.sh` (typing/grade/diag `.ax` units
  pin the native diagnostics) + a **new native examples sweep** in `ax-test.sh` (`ax check` over
  every shipped example — replacing `ax_examples.rs`). The two host-dialect examples
  (`boundary.ax`, `kernel.ax`) moved to `examples/history/` (named quarantine; the host parser's
  own dialect test now reads from there). `grade.rs`'s one live helper (`for_each_subexpr`) moved
  to `ast.rs`. **Still standing, and why**: `runtime.rs`/`vc.rs`/`verify.rs`/`lia.rs`/`bytecode.rs`
  /`rational.rs` are load-bearing for `jit.rs` (decision open) and the kept native provers
  (`stark`/`acir` — retire with epic `artex-3p7v`); `scalar.rs`/`jit.rs` await the **jit decision**
  (port `artex-wk0` vs drop for AOT-only — the owner's call). Host suite 192/0 green (ignored
  130 → 4); every native gate green.
- **Step 4 SECOND increment** (2026-07-28, later the same day): the jit fork resolved as **PORT**
  (ADR-0100, "the compiler is the JIT") and the native tier shipped + soaked the same session
  (rungs 1–3 + widening; stark_tests 3.75× under `AX_JIT=1` with identical results). With the
  capabilities native, **`jit.rs`, `scalar.rs`, `lia.rs` deleted** (+ the `evspike` research leaf
  that referenced them; question answered per ADR-0059/wk0.9), and lib.rs's **entire MLIR kernel
  core with the `melior` dependency** — the interpreter oracle (`runtime.rs`) kept only the two
  small type classifiers (moved in) and its `native_run_program` boundary now interprets (the
  meta-JIT backend is the self-hosted tier). Host suite 141/0; both gated features build. **What
  remains** is exactly the zkstark tail: `stark`/`zk` (gated) ← `acir` ← `vc` ←
  `runtime`/`verify`/`parser`/`lexer`/`ast`/`bytecode`/`rational` — one cluster, one exit path
  (the general circuit→AIR arithmetization going native, epic `artex-3p7v`), plus the
  `cost`/`cps`/`effrow`/`zk` experiments leaves. The crate deletes when that epic closes.
- **Step 4 COMPLETE — the crate is deleted** (2026-07-28, third increment; epic `artex-3p7v`
  slices 11a–11e). The zkstark cluster's exit path landed native: the general circuit→AIR
  arithmetization (`mtrace.ax` row-major multi-column commitments, `cstark.ax` — the single-row
  boundary-quotient encoding; no selectors/padding tricks needed once the STARK is our own —
  plus the `acir.ax` != gadget and the `ac_modular` GF(p) flatten with range/mul_mod gadgets).
  **Replace-before-delete record:** the oracle's last stand was green — `cargo test --release
  --features zkstark` 181/0 — and every exit-path capability family has a native twin with the
  same accept/reject behavior (general satisfaction + violated-gate rejection → `cstark_tests`;
  public outputs → `cstark_tests`; the != gadget → `acir_tests`; range/flatten/modular-mul +
  refinement→circuit→STARK end-to-end → `acirmod_tests`/`acir_tests`; aggregation → native
  multi-constraint sets; square-chain/FRI/Merkle/transcript/Poseidon → their `.ax` units).
  Families beyond the exit path — the in-circuit verifier experiments
  (`poseidon_permutation_circuit`, `monolithic_in_circuit_fri_query_verifier`, …) and the
  packed/copy-constraint tall-trace layer (winterfell-shape workarounds our row-major
  commitment doesn't need) — retire with the crate per the ADR-0068 golden-corpus doctrine and
  are tracked forward by `artex-uok` (in-circuit verifier/recursion, to be re-aimed at the
  native stack). **Deleted:** `compiler/src` (14.9k lines incl. the `spike_gradual_dependent`
  bin), `compiler/tests`, `Cargo.toml`/`Cargo.lock`; CI's Rust job (the `native-no-rust`
  clang-only job is the whole gate now); CLAUDE.md/ARCHITECTURE.md rewritten to the
  one-compiler reality. **ADR-0068 is fully realized: no Rust in the repository.** The
  remaining native floor is the C in `runtime_min.c` (epic `artex-puxf`).
