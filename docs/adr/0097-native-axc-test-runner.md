<!-- opus-4.8 · 2026-07-13T04:30-0400 (EDT) · context: artex-m24g, surfaced while wiring axc verify —
     the self-host test suite runs on the Rust seed we are removing (ADR-0068). -->
---
status: accepted
---

# Native `axc test`: the self-host test suite, driven by Artex

The `self_hosted_*` tests — the Artex compiler's own suite — live in `compiler/src/jit.rs` and are
driven by the Rust seed's `eval_fn`. That means the tests *for* Artex run on the stage-0 Rust host we
are deleting (ADR-0068). This adds an Artex-native test runner so the suite can be written in `.ax` and
driven by `axc` itself — no Rust, no `cargo test`, no `eval_fn`.

## Decision

`axc test <unit.ax>` runs every `test_*` function in a resolved unit through the interpreter and reports.

- **Convention.** `fn test_NAME() -> i64` returns `0` = PASS, else the count of failed checks. The
  `tests/prelude.ax` support module gives `chk(label, cond)` / `chk_i(label, got, want)` — each returns
  `0`/`1` and prints the label on failure — so a test sums its checks. Discovery is by the `test_`
  name prefix.
- **Runner (`eval.ax::run_tests`).** Parse the resolved unit **once**, then evaluate each `test_*` fn's
  body in an empty env via `eval` — the Artex analogue of the Rust host's `eval_fn` harness (a test
  calls the real front end, e.g. `tc_ok(src)`, and asserts). Prints a per-test PASS/FAIL line and a
  `N passed, M failed` summary; the command exits non-zero iff any test failed.
- **Command (`llvm.ax::axc_test`).** Resolve the use graph **leniently** (`unit_of_file`'s flat
  concatenation, as the compiler's own build does) — deliberately *not* the strict module-dialect
  resolve (`unit_resolve_err`), which the compiler modules do not yet satisfy (ADR-0064 Rung 2 /
  `artex-ilt3` is unfinished). Gate only on lex/parse; a missing module or a typo'd test body surfaces
  as an interpreter error. `scripts/ax test` routes to native `axc` (the compile-path arm).
- Test units live under `selfhost/tests/` and `use` the compiler modules root-relative to
  `selfhost/artex.pkg` (`use tests::prelude`, `use typeck`, …).

## Consequences

- **The self-host suite has an Artex home**: `selfhost/tests/effect_tests.ax` is the first migrated unit
  (strict param rows ADR-0093 + declared-Failure preconditions ADR-0096) and passes via
  `scripts/ax test` — 6/6, exit 0, all Artex. A deliberately-failing check reports FAIL and exits 1.
- **Fixpoint-neutral**: the runner (`run_tests`/`tst_each`/`axc_test`) is compiler-resident but runs only
  under `axc test`, never during `emit`; the test units are *not* in `artex.ax`'s use graph, so they are
  outside `SELFHOST_SRC` and the compiler build. `scripts/rebuild-native.sh` holds byte-for-byte (seed
  re-blessed). Gates: lib/integration 365/0.
- **Interim, not yet complete** (stays on `artex-m24g`): the migrated unit *duplicates* a few `jit.rs`
  assertions rather than replacing them — the `jit.rs` `self_hosted_*` tests remain the safety net until
  (1) the full suite is ported to `.ax` units, (2) `scripts/ax test` is wired into CI/`bootstrap.sh`, and
  only then (3) the `jit.rs` copies are deleted. Performance: a test interprets the compiler on tiny
  inputs (same profile as the `eval_fn` harness) — fine for small units; a compile-and-run test tier is
  a later option if needed.

Cross-references: ADR-0068 (the full-Artex endgame this serves), ADR-0064 / `artex-ilt3` (the strict
module dialect this steps around for now), ADR-0093/0096 (the assertions the first unit migrates),
`artex-m24g`.
