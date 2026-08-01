<!-- opus-4.8 · 2026-07-13 · context: artex-ilt3 (ADR-0064 Rung 2), drafted toward the ADR-0068
     vision at the owner's direction while draining Rust residue; the resolve.ax extraction
     (slice b2 item 3) landed this session and de-risked the front end. -->
---
status: accepted
---

# The ilt3 flip: module-dialect the selfhost source, retire the Rust front end and seed-refresh

Operationalizes **ADR-0068 line 42** ("seed refresh becomes *run axc, gzip* once the module dialect
lands") and **ADR-0064 Rung 2** (the selfhost dialect flip, bead `artex-ilt3`), and resolves the one
question those left open: what happens to the honest floor when the frozen Rust parser can no longer
read the language. This is a *direction* ADR — it fixes the target and the order of retirement; the
work is the `artex-ilt3` bead's remaining steps.

## Context — the blocker is down to one dependency

The compile path is already 100% native: `scripts/ax check|verify|build|run|emit|test` route to
`axc`, never the Rust host (which now serves only `spec|repl|bootstrap`). The seed can be refreshed
with **no Rust** — `gzip -c target/native/gen2.ll > seed/axc.ll.gz` — exercised twice this session
around the `resolve.ax` extraction, fixpoint-clean both times.

What still forces the Rust host to *parse the selfhost source* is a single frozen capability:
`src/parser.rs` reads exactly **one identifier** after `use` (`Item::Use(self.ident()?)`, parser.rs:158)
— it cannot parse `use path::{a, b}` selector imports or qualified `use` paths. So flipping the
selfhost source to the module dialect (pub-with-teeth, selectors, qualified `mod::name` refs) breaks
`parse_program(SELFHOST_SRC)`, and with it the two remaining Rust duties that read that source:

1. **Seed birth** — `ax emit-self` / `build-native.sh` / `bootstrap.sh`.
2. **The Rust front end / prover driver** — `front_checked` → `ax_front_err` (runs the self-hosted
   checker over `SELFHOST_SRC`) and the `verify.rs`/`vc.rs`/`lia.rs` VC-generation-and-Z3-discharge
   driver, which must parse the *user's* program to verify it.

ADR-0071 already anticipated this: the seed parser is **frozen**, the host is a differential oracle
**on the shared subset only**, and native-only surface is validated by the fixpoint + the self-hosted
checks — "once the seed is retired, there is one grammar and the oracle question dissolves." The flip
is exactly that retirement.

## Decision

1. **The flip proceeds.** The selfhost source adopts the module dialect. This moves it *outside* the
   frozen seed's shared subset — legitimate and expected under ADR-0071 §2–§3: its correctness rests
   on the bootstrap fixpoint (ADR-0033) and the self-hosted `tc_err`/`gd_err`/grade/resolver checks,
   not on host agreement.

2. **Native re-bless is the sole seed path.** "Run `axc`, gzip" (ADR-0068 line 42) becomes *the* seed
   refresh. Retire `ax emit-self`, `build-native.sh`, `bootstrap.sh`, and the hand-maintained
   `SELFHOST_SRC` concat order + module-list lockstep in `cli.rs` — `axc` resolves its own use graph
   (ADR-0064 b2). `rebuild-native.sh` (clang + checked-in seed, no Rust) is the product build and the
   CI gate.

3. **The Rust front end retires.** `front_checked` / `ax_front_err` / `with_selfhost_prog` and
   `visibility.rs` (the Rust visibility lint) go. The lint's logic is already self-hosted
   (`verify.ax::vis_lint_*`, and now `resolve.ax::resolve_err`) and gated by the fixpoint plus the
   migrated-unit lint. `check`/`verify`/`build` are native already; nothing in the daily loop regresses.

4. **The honest floor, per ADR-0046 as reinterpreted by ADR-0068.** The *solver* (Z3, Lean) stays an
   external subprocess — outside the substrate, never shipped, not touched by this ADR. What retires is
   the **Rust driver** that generates VCs and talks to it (`verify.rs`/`vc.rs`), whose successor is the
   native driver: `verify.ax` already generates the VC IR, `lia.ax` already decides the L1 linear
   fragment solver-free, and a native VC→Z3/Lean hand-off is the `artex-s7c` thread. **Until that native
   hand-off lands, `axc verify` is the honest floor for the decidable fragment (lia/L1, Z3-free), and
   nonlinear/quantified discharge is a *named gap* owned by `artex-s7c` — not a reason to keep the Rust
   parser alive.** The raw Rust host binary may stand in as a transitional Z3 driver for the
   non-dialect subset, tagged transitional under the ADR-0068 burden-of-proof rule.

5. **Oracle retirements are named** (ADR-0068 consequence 3 / ADR-0071 §4). When the selfhost source
   leaves the shared subset, `self_hosted_checker_matches_host_on_shipped_files` and
   `self_hosted_visibility_lint_matches_host` lose their host side. Their successor is self-hosted
   self-verification (fixpoint + the `.ax` test suite, `scripts/ax-test.sh`) plus a **frozen golden
   corpus** pinning the diagnostic strings the host lint used to cross-check. Fail-closed skips stay
   *named*, never silent.

## Sequence (low-risk-first; each step fixpoint-gated)

- **(a) — done this session.** Extract `resolve.ax` out of `verify.ax`; make the module-info
  foundation `pub` (`vis_infos`, `mi_*`, `qualified_of`). [ilt3 slice b2, item 3]
- **(b)** Give `pub` teeth in the selfhost source, module by module — each change fixpoint-gated. The
  opt-in model (ADR-0064) keeps this bootstrap-safe: a unit with no `pub` has no private symbols.
- **(c)** Introduce selector imports / qualified refs where they sharpen a boundary (optional — the
  flat surface already resolves clean; this is the step that crosses out of the shared subset).
- **(d)** Make native re-bless the documented sole seed path; confirm `build-native.sh` is redundant;
  retire it + `emit-self` + `bootstrap.sh`.
- **(e)** Retire `front_checked`/`ax_front_err`/`SELFHOST_SRC`/`visibility.rs`; move the host-pinned
  files (`parser`/`fmt`/`lang`/`tc`, the `admit`/`legible`/`units`/`proofck` demos, `staging`/
  `hack_elab` demos) to `history/` + `demos/`.
- **(f)** Delete the flat-unit branch in `resolve.ax::resolve_err` (`res_is_module_unit`) — the dialect
  trigger becomes unconditional — **only after every unit is module-dialect**. Doing it earlier would
  brick the still-flat selfhost unit itself.

## Consequences

- **Burden of proof reverses (ADR-0068).** No new Rust to enable removing Rust — in particular, the
  frozen parser is *not* widened to parse the module dialect; that would add substrate to delete it.
- **The fixpoint + `ax-test.sh` become the sole front-end gate.** CI already gates the no-Rust
  `rebuild-native.sh` fixpoint; the migrated `.ax` suite (ADR-0097) carries what the host oracle did.
- **The Z3 gap is explicit and owned.** Retiring the Rust discharge driver makes `axc verify`'s
  decidable-fragment floor the honest surface; nonlinear/quantified proof is a stated `artex-s7c`
  deliverable, tracked, not hand-waved.
- **`artex-rkov` is subsumed.** The verify-routing discrepancy (docs claim a Rust Z3 floor that
  `scripts/ax` no longer routes to) resolves *toward this vision*: correct the docs to name `axc verify`
  as the native decidable-fragment floor, and mark the raw-host Z3 driver transitional.

## Execution status (2026-07-13)

Executed steps (a)–(e), all gates green (native fixpoint gen2==gen3, `ax-test.sh` 44/44,
`build-demos.sh` 9/9, `cargo test --release` 222/0 with 161 ignored):

- **(a)** `resolve.ax` extracted; **(e-partial)** `visibility.ax` extracted (the `.ax` visibility
  lint, successor to `visibility.rs`).
- **(b+c)** The 16 selfhost modules flipped to the module dialect: 159 selector-import edges + 11
  `pub` promotions (computed by a source analyzer, validated by the native resolver). The unit is
  module-dialect; the frozen host parser can no longer load it. The aux `proofck.ax` + `demos/*`
  flipped likewise so `build-demos.sh` stays green.
- **(d)** `build-native.sh`/`bootstrap.sh` retired; native re-bless documented as the sole seed path.
- **(e)** The 155 host-parses-selfhost tests (`self_hosted_*`, `runtime::tests::artex_*`, the module
  corpus) are **quarantined** `#[ignore]` with a named reason (quarantine-first; deletion is a later
  cleanup). CI's `test` job dropped `ax bootstrap` + `stage1_native_compiler_binary`; the no-Rust
  `rebuild-native.sh` fixpoint is the authoritative self-host gate.

**Delete pass DONE (2026-07-13, second commit):** physically deleted the whole retired Rust host
compile+seed cluster — `SELFHOST_SRC`, `with_selfhost_prog`, `ax_front_err`, `front`/`front_checked`,
`check`/`build`/`build_file`/`run`/`run_tiered`/`run_vm`, `emit_self`/`emit_lib`, `bootstrap`/
`bootstrap_inner`, the orphaned helpers (`tally`/`kernel_dim`/`first_typed_kernel`/`run_bc_main`/
`render_bc`/`strict_policy`/`run_tier`), `src/visibility.rs`, and the `axc`/`axb`/`axr` alias bins.
Their ~12 host-parses-selfhost tests were deleted (the quarantine's "delete-later" for exactly those).
The Rust host now exposes only `repl`/`spec`/`doc` + the unit loaders + the JIT/VM machinery + the Z3
discharge (`verify.rs`/`vc.rs`/`lia.rs`, kept — its own tests exercise it; the native VC→Z3 successor
is `artex-s7c`). `cargo test` 218/0 (130 ignored). CLAUDE.md/ARCHITECTURE.md/`scripts/ax` updated.

**Still remaining:** move the host-pinned aux files (`parser`/`fmt`/`lang`/`tc`, `admit`/`legible`/
`units`) to `history/`. Step (f) — deleting the flat-unit branch in `resolve_err` — is **deliberately
NOT done**: user programs are legitimately flat, so that branch stays (not merely transitional).

Cross-references: ADR-0033 (fixpoint), ADR-0046 (honest floor — reinterpreted), ADR-0064 (module
system — the unblocking step), ADR-0068 (endgame — line 42 realized here), ADR-0071 (frozen seed
grammar — the oracle question this dissolves). Beads: `artex-ilt3` (execution), `artex-s7c` (native
discharge successor), `artex-rkov` (verify-routing docs).
