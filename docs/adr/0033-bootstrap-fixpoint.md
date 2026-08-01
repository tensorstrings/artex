---
status: accepted
---

# The bootstrap fixpoint: the self-hosted compiler compiles its own source

`artex.ax`'s self-hosted compiler compiles **its own source** into bytecode, and that
self-compiled compiler reproduces the original's output byte-for-byte. The rite of passage
of the north star (artex-bj6): *artex compiling artex into a compiler that reproduces
itself.*

## Context

The pieces were all in place: a self-hosted front end + emitter covering the full scalar
surface (bj6.8/bj6.9), a bytecode ABI the emitter targets (bj6.7), a portable VM that runs
that bytecode (bj6.5), and tagged handles so the compiler runs natively and fast (bj6.14).
What remained was to close the loop — point the compiler at itself.

## Decision

The fixpoint is demonstrated (`jit::tests::bootstrap_fixpoint`) as:

1. **gen1** — the self-hosted compiler (`compile_bc`), run on the host JIT (native).
2. gen1 compiles **its own source** `S` = `lexer.ax ++ artex.ax` → bytecode `B` = **gen2**,
   the compiler-as-bytecode. (`parse_defs` skips the `use lexer` line; the prepended lexer
   source supplies its functions.)
3. **gen2**, decoded and run **on the VM**, compiles a test program `P` → `B2`.
4. gen1 also compiles `P` → `B1`.
5. **`B1 == B2`**, and both run to `42`.

For a single-function `P` there is no function-table ordering ambiguity (one chunk), so the
equality is **byte-for-byte** — a strictly stronger claim than behavioural agreement. The
whole thing runs in well under a second: gen1 compiles the ~900-line compiler source
natively; gen2 compiles the tiny `P` on the explicit-stack VM.

## Consequences

- The compiler, written in Artex, compiled by itself, produces a compiler that reproduces
  its own output. The Rust host is no longer logically *required* to build the compiler —
  it is the stage-0 seed that every self-hosted compiler keeps.
- **Scope of the claim.** gen2 runs on the portable bytecode VM; the VM (and the host that
  loads stage-0) remain Rust. Removing those is the further work: the VM written in Artex
  (bj6.12) and/or native emission via MLIR FFI (bj6.11). A multi-function byte-for-byte
  fixpoint additionally wants a deterministic function-table order (sorted names) — today's
  fixpoint sidesteps it with a single-function `P`.
- The honest summary: **Stage 3's core is reached** — a self-hosted compiler that compiles
  itself — on the VM backend, with the remaining rungs being *which substrate* runs it.
