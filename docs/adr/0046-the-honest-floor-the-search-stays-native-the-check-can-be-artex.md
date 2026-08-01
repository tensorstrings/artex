---
status: accepted
---

# The honest floor, refined: the *search* stays native; the *check* can be Artex

ADR-0036 said the substrate (LLVM/clang) and the heavy engines (SMT/prover) "stay native." That
was too coarse. The right cut is by **role, not by component**: the expensive *search* (finding a
proof, a model, a satisfying witness, optimized machine code) stays native; the *check* — verifying
the result — is small and **can be Artex**. Several pieces now demonstrate this (artex-6rh), shrinking
the trusted/native surface toward LLVM/clang + the hardware.

## Context

ADR-0036's floor ("self-hosting never reaches zero native deps; Rust rides LLVM; verification rides
Z3") framed whole *components* as irreducibly native. But proving vs checking, solving vs deciding,
and codegen vs the decidable fragment are different costs — and the cheap half is often self-hostable.
The `artex-6rh` spikes set out to test this, and the results are in.

## The decision: classify by role

| role | cost | native? | evidence |
|---|---|---|---|
| **machine-code generation** | high | **native (LLVM/clang)** — the hard floor | ADR-0034/0036 |
| **proof *search*** (nonlinear/quantified SMT, dependent proofs) | high | **native** (Z3, Lean) | ADR-0001/0039 |
| **deciding a *decidable fragment*** | low–med | **can be Artex** | `src/lia.rs` — Fourier–Motzkin decides L1 linear validity with **no Z3** (jt/field proven solver-free), portable to `lia.ax` (artex-6rh.1) |
| **proof / model *checking*** | low | **can be Artex** | the VC IR + verdict are Artex data; an LCF-style checker over a certificate is small (artex-6rh.2) |
| **ZK *verification*** (vs proving) | low | **can be Artex** | a Schnorr verifier (`g^s = t·y^c mod q`) is a ~12-line `.ax` program, run by the interpreter — honest proof ✓, tampered ✗ (artex-6rh.3); the STARK *prover* stays native (`stark.rs`) |
| **multi-shot continuations** | — | **Artex** (with CPS) | `src/cps.rs` reifies the continuation — not the native cliff ADR-0045 implied |

So the floor is **not** "the solver/prover stays native." It is: **the SEARCH stays native; the CHECK
can be Artex.** A native engine may *find* the witness/proof/code (and stay untrusted); a small
Artex *checker* re-verifies it, moving that link of trust into the self-hosted language.

## Why this matters

- **Smaller TCB.** What you must *trust* shrinks toward the Artex checker + LLVM/clang + hardware; the
  big search engines become untrusted oracles (proof-carrying discipline).
- **More self-hosting, honestly.** The decidable-fragment decider, the proof checker, and the ZK
  verifier can all be Artex — a real extension of the self-hosting story past "the compiler," without
  the dishonesty of claiming to self-host a SAT search or a SNARK prover.
- **It sharpens, not contradicts, ADR-0036.** Machine codegen and the hard proof search remain native
  — that floor is real. This ADR just stops over-claiming which *whole components* are stuck there.

## Consequences & open

- **Port the deciders/checkers/verifiers to `.ax`** to realize the gain: `lia.ax` (artex-6rh.1
  follow-up), an Artex proof checker over a certificate format (artex-6rh.2), the ZK verifier as a
  library (built host-side as a demo; a `.ax` library is the product).
- **Certificate formats are the interface** between the native searcher and the Artex checker (LRAT
  for SAT/SMT, a Lean export, a STARK/Schnorr transcript) — pinning them is the next design step.
- **The hard floor is unchanged:** LLVM/clang for codegen, the hardware, and the genuinely hard
  *search* (nonlinear SMT, dependent proofs, SNARK proving) stay native.

See ADR-0036 (the original floor), `src/lia.rs`, `src/cps.rs`, `src/stark.rs`, and the
`zk_verifier_runs_in_artex` test.
