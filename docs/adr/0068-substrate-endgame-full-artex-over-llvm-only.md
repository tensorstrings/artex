---
status: accepted
---

# The substrate endgame: full Artex over LLVM-IR/MLIR — no Rust, no C

Owner decision (2026-07-05), sharpening ADR-0036's "honest floor". ADR-0036 accounted the
lasting substrate as *LLVM/clang + the ~200-line C runtime* (with the Rust seed as history).
This ADR narrows the target: **the lasting substrate is Artex + LLVM alone.** Textual LLVM-IR
(and MLIR where a dialect fits better) is the *only* hook into the native world. Rust and C are
both transitional, each with a tracked exit path. This is a direction ADR: it doesn't do the
work, it makes every future "just add a bit of C/Rust" decision carry a burden of proof.

## What the words mean precisely

- **"No C":** no `.c` source compiled into shipped binaries or the compiler's own floor.
  `extern` declarations against libc/OS symbols (`@malloc`, `@free`, `@realloc`, `@memcpy`,
  read/write/open syscalls or their libc wrappers) remain — that is *linking*, not C source.
  The floor logic itself (`runtime_min.c`'s residue: IO shim, `str_make`, the effect
  `setjmp`/`longjmp` layer, ADR-0067's transitional `gc.c`) ports to `rt.ax` over the ADR-0050
  systems layer, or to IR emitted by `llvm.ax`.
- **"No Rust":** the Rust host exits the loop entirely — not just the codegen path (done,
  ADR-0036) but its residual duties: seed refresh, the prover drivers, and its role as
  differential oracle. Each needs a successor, not deletion-by-neglect.
- **"LLVM-IR/MLIR is the hook":** the self-hosted compiler emits textual IR and drives the
  LLVM toolchain (`clang` today as assembler/linker driver). External *tools* invoked as
  subprocesses at check time (Z3, Lean, clang) are outside the substrate — they don't ship in
  binaries and aren't part of the value model. The ADR-0046 stance ("SMT discharge stays
  native") is thereby reinterpreted: the *solver* stays external; the *driver* that generates
  VCs and talks to it becomes Artex (VC generation already is — `verify.ax`; `lia.ax` already
  discharges the linear fragment with no solver at all).

## Exit paths (the actual content)

| transitional piece | successor | status |
|---|---|---|
| `runtime.c` value model ① | `rt.ax` | **done** (artex-9j2; default build ships it) |
| growth/scratch leak | `mem_realloc`/`mem_free` intrinsics | ADR-0067 Rung A |
| `gc.c` (registry + collector) | mark walk → `rt.ax`; allocator bookkeeping → systems layer | ADR-0067 §5d — transitional by construction |
| IO/entry shim, `str_make` floor | `extern` syscall decls + `rt.ax`/`llvm.ax` open-coding | open — file under the floor-shrink epic |
| effect runtime ③ (`setjmp`/`longjmp`) | the hardest piece: an Artex/IR strategy for the trail + non-local exit (likely `@llvm.eh.sjlj` intrinsics or explicit-CPS lowering per ADR-0006 evidence-passing) | open — needs its own ADR; pairs with artex-wk0.9 |
| Rust: seed refresh (`ax emit-self`) | the native `axc` re-emitting itself already holds the fixpoint; seed refresh becomes "run axc, gzip" once the module dialect lands | blocked on ADR-0064 |
| Rust: typeck/grade/verify oracles | differential role retires when the `.ax` ports are trusted + self-verified (artex-s7c) | open, long tail |
| Rust: MLIR JIT tier (`jit.rs`/`scalar.rs`) | the gradient's JIT tier re-lands on the self-hosted path (emit MLIR/LLVM textually, JIT via LLVM tools); until then the JIT tier is a host-only convenience, not substrate | open — artex-wk0 |
| `clang` as driver | stays for now (it *is* the LLVM hook); direct `llc`/`lld` invocation is an optimization, not a requirement | accepted residue |

## Consequences

1. **Burden of proof reverses.** Any new native-floor code must name its port path and be
   tagged transitional (ADR-0067 §5d is the template). "We'll port it later" without a named
   successor is not acceptance criteria.
2. **ADR-0064 gains priority.** The unified module system retires two hand-maintained lockstep
   surfaces (the module concat list in `rebuild-native.sh`/`cli.rs`, and seed-refresh
   mechanics) and unblocks the Rust-free seed refresh. It is the biggest single de-risking
   step toward this endgame.
3. **The differential-oracle question becomes explicit.** `runtime.c` and the Rust passes are
   kept today *as oracles*, not as products. When an oracle retires, its replacement is
   self-verification (artex-s7c) or a frozen golden corpus — decided per-oracle, not assumed.
4. **CI must gate the no-Rust path** (the `rebuild-native.sh` fixpoint), since that path is now
   the product, not the demo.

Cross-references: ADR-0036 (honest floor — superseded in its "lasting C runtime" accounting),
ADR-0050 (systems layer — the porting substrate), ADR-0064 (module system — the unblocking
step), ADR-0067 (first application of the transitional-C rule), ADR-0006/0046 (reinterpreted
boundaries: evidence-passing, external provers).
