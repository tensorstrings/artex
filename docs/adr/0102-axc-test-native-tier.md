<!-- fable-5 · 2026-07-28 · context: the ADR-0101 sponge widening made hash-heavy test units
     unaffordable on ADR-0097's interpreter path — fri/stark units OOM'd the machine. -->
---
status: accepted
---

# `axc test` runs natively: the test unit is a program

ADR-0097's runner evaluates every `test_*` fn through the interpreter. That was affordable for the
t=3 hash stack; the widened t=16 Poseidon (ADR-0101) is ~35× more interpreted work per permutation,
and the no-GC interpreter never frees evaluation cells — measured ~35MB leaked **per permutation**
(~7.7GB RSS for 14 permutations; the FRI/STARK units OOM'd outright). `AX_JIT=1` only halves it.
The same units compiled run in milliseconds at ~1MB. The tier was wrong, not the hash.

## Decision

`axc test <unit.ax>` now **compiles the unit and runs it natively**, with the interpreter demoted
to the dynamic-tier fallback — the ADR-0085 gradient applied to the test harness:

- **Runner synthesis.** Discover `test_*` fns from the resolved unit's def table (the same sorted
  `keys()` order the interpreter used), synthesize a `main` that calls each via a small
  `__ax_tr(name, r)` reporter (per-test `  PASS/FAIL name` lines, the `  N passed, M failed`
  summary, exit 0 iff no failures — **output/exit contract identical to ADR-0097**), and append it
  AFTER the entry source in a sibling `<stem>__ntest.ax`, so the synthesized `main` is the unit's
  last def and wins the table (a unit's own placeholder `main` is shadowed).
- **Build + exec.** The temp entry resolves through the same use graph, compiles through the
  standard build path (`compile_ll` → `build_ll_at`), executes with the exit code propagated, and
  the artifacts are removed.
- **Fallback = the interpreter, exactly as before.** If the front end rejects the synthesized unit
  (`front_err`) or the emitted IR has a non-native effect shape (`ir_uses_runtime_effects`), the
  runner falls back to `eval.ax::run_tests`. Semantics agree across tiers by the self-host bet;
  the lenient (non-strict-module) resolution rationale of ADR-0097 is unchanged.

## Consequences

- The whole 22-unit suite runs in ~42s (dominated by per-unit clang links), peak RSS ~200MB per
  unit; `poseidon_tests` went from 4.8s/7.7GB interpreted to 0.2s/118MB native.
- Test fns now exercise the **compiled** tier by default — the same tier `build-demos.sh` gates —
  while effect-shaped units keep interpreter coverage via the fallback. Units that specifically
  target interpreter/JIT machinery (`jit_tests`, `jit_tier_tests`, `effect_tests`) pass unchanged.
- The interpreter's unbounded-allocation behavior under heavy workloads remains the substrate
  issue it always was (`artex-8uye` / the `artex-puxf` GC floor) — this ADR routes around it for
  tests, it does not fix it.
