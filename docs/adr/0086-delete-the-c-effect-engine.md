# ADR-0086: Delete the C effect engine — the substrate endgame's effect obligation, closed

- Status: Accepted
- Date: 2026-07-12
- Tags: effects, runtime, substrate-endgame, ADR-0068, ADR-0077, ADR-0081, ADR-0082, ADR-0084, ADR-0085
- Beads: artex-puxf (epic — retire the C floor)

## Context

The substrate endgame (ADR-0068) is full Artex over LLVM with no Rust and no C. The effect runtime —
`runtime.c` layer-3: `ax_eff_push/clause/perform/eff_run`, a `setjmp`/`longjmp` replay engine over the
`g_eff` prompt stack — was the last algorithmic C. ADR-0077/0079/0080/0081 moved the native effect path
onto the Artex `ax_ms_*` replay driver (rt.ax) and *guarded* the C engine out of the shipped floor
(`runtime_min.c` defines `AX_EFF_PORTED`), keeping it in `runtime.c` as the retired reference and the
differential-test oracle. It was left in place because a residual un-native effect shape still emitted
`ax_eff` calls that needed *something* to link.

Two things since then removed that reason:
- ADR-0082 (+ this arc's widening: nested regions, directed, try-in-driver, recursive helpers) shrank the
  native residue to conservative-gate and continuation-capture tails.
- ADR-0084/0085 built the **effect gradient**: the interpreter (`eval.ax`) was fixed for cross-fn
  multi-shot and made the fallback tier — `axc run` interprets an un-native program in-process, and
  `axc build` embeds the interpreter into a standalone exe. So **nothing a program runs links `ax_eff`**:
  native shapes emit none, un-native shapes interpret.

## Decision

**Delete the C effect engine.** Remove `runtime.c`'s `#ifndef AX_EFF_PORTED … #endif` block (the ~184-line
layer-3 replay engine) outright, replaced by a tombstone comment pointing at the ADR trail and git
history. The block was already self-contained — `runtime_min.c` (`#define AX_EFF_PORTED` + `#include
runtime.c`) excluded it and linked — and nothing outside it referenced its symbols (it *called into* the
value model, not the reverse). So the deletion is behaviour-preserving for every build.

The `ll_*_runtime` lowerings and the `declare @ax_eff_*` lines in `ll_declares` **stay**: they are the
gradient's marker. An un-native shape still emits `call @ax_eff_*` in the IR `compile_ll` produces, and
`ir_uses_runtime_effects` scans for exactly that to route the program to the interpreter (ADR-0085). That
IR is scanned or replaced (by `compile_interp_exe`), never linked — so the emitted `ax_eff` calls never
reach clang, and no definition is needed.

## Consequences

- **The last algorithmic C is gone.** `runtime.c` is now non-algorithmic residue: the value-model
  reference (ported to rt.ax, kept as the differential-test oracle), the IO/entry shim, GC interposition,
  and libc externs (linking, not source — ADR-0068). The substrate endgame's *effect* obligation is
  discharged: no Rust and no C implements effects anywhere in the toolchain.
- **Behaviour-preserving.** `runtime_min.c` already excluded the block, so the shipped floor is
  byte-identical and the self-compile fixpoint holds byte-for-byte from the unchanged seed. `runtime.c`
  compiles standalone with zero `ax_eff` symbols; the value-model oracle tests (`self_hosted_rt_ax_phase*`,
  which link full `runtime.c`) still pass — they exercise the value model, not effects.
- **No test needed the engine.** Every effect test asserts zero `ax_eff` calls (native) and runs through
  the `ax_ms_*` driver or the interpreter; the `runtime.c`-linked tests are value-model/match programs
  that never call `ax_eff`. Full suite green after deletion.
- **The oracle is narrower now.** `runtime.c` remains the C baseline for the *value model* only; it is no
  longer an effect oracle (there is no C effect engine to diff against — the Artex driver and interpreter
  are the reference, cross-checked by the native/VM/interpreter tiers).

## Alternatives considered

- **Keep the guarded engine as reference (status quo, ADR-0081).** Rejected: with the gradient absorbing
  the residue, the engine is dead code in every build. Git history is the reference; a tombstone comment
  preserves the pointer.
- **Also delete the `ll_*_runtime` lowerings / `ax_eff` declares.** Rejected: they are load-bearing as the
  gradient's un-native marker. Removing them would leave the classifier no signal to detect an un-native
  shape. They emit calls that are never linked — harmless, and useful for `axc emit` inspection.
