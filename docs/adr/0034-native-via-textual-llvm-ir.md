---
status: accepted
---

# Off the Rust host: the self-hosted compiler emits textual LLVM IR

The self-hosted compiler gains a second backend: `emit_ll` lowers the scalar integer
fragment to **textual LLVM IR**, which the **system `clang`** compiles to a native
executable. No Rust codegen (`scalar.rs`/`jit.rs`) is in this path — the route by which
Artex gets off the Rust host (artex-bj6.11).

## Context

The bootstrap fixpoint (ADR-0033) self-hosts the compiler *on the bytecode VM* — but the VM,
the JIT, and the seed are all Rust. To actually leave the Rust host, the compiler must emit
**native** code. Two routes:

- **MLIR via FFI builtins** — call the melior builder from `.ax`. This entrenches a Rust
  MLIR bridge *forever* (the FFI is Rust).
- **Emit IR as text** — the compiler *generates* LLVM IR (a string); an external LLVM
  toolchain compiles it. The Rust codegen becomes dead; Rust shrinks to a seed + a
  shell-out. This is the route that actually removes Rust.

We take the text route.

## Decision

- **`emit_ll` (in `selfhost/artex.ax`)** lowers the scalar integer fragment — `Int`, vars,
  arithmetic, comparisons, `if`, and calls (incl. recursion) — to textual LLVM IR:
  - locals are `alloca`/`load`/`store` (no SSA `phi` to compute — `clang` promotes);
  - bools are `i64` (`icmp` + `zext`), uniform with the VM;
  - `if` is a branch into `then`/`else` blocks that `store` into a result `alloca`, then
    `load` — value-merging without `phi`;
  - functions emit as `@ax_<name>`; `emit_ll_program` adds an `i32 @main` wrapper that calls
    `@ax_main` and truncates the `i64` result to the exit code.
- **`clang -x ir`** compiles the emitted `.ll` to a native exe (verified: `lli`/`llc` aren't
  needed; `clang` reads IR directly).

## Consequences

- **Native, no Rust codegen.** `self_hosted_compiler_emits_native_via_llvm`: the compiler
  emits IR for `2 + 3 * 4`, `fact(5)`, and recursive `fib(10)`; `clang` builds them; the
  native exes return 14 / 120 / 55. The Rust `scalar.rs`/`jit.rs` path is not involved.
- **The floor.** LLVM/`clang` (C++) is now the substrate, plus a stage-0 seed — self-hosting
  never reaches zero native deps (Rust itself rides LLVM). What this removes is *Rust from
  the codegen*, not all native code.
- **Scope / next rungs.** This is the integer tracer bullet — `let`/strings/enums/`match`
  in LLVM IR are harder (memory layout for boxed values) and are later rungs (bj6.11.2/.3),
  on the way to compiling `artex.ax` itself into a standalone native binary (the stage-1
  bootstrap), after which the Rust crate is the seed only.
