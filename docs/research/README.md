# Research spikes — `artex-yiu` (inspiration & new domains)

Four design spikes exploring inspiration and new domains for Artex, each grounded in the
existing pillars (the gradient, the effect row, grades, ocap capabilities, the 3-layer proof
stack, the cost-quantale V). Each note ends with a recommendation and proposed follow-up beads.

| note | spike | headline |
|------|-------|----------|
| [yiu-1](yiu-1-verification-inspiration.md) | verification inspiration beyond Lean | Proof tier goes **prover-agnostic at the VC boundary** (Why3 *architecture*, not dependency); steal Dafny's counterexample-as-diagnostic + F*'s separate-effects-and-refinements-joined-at-a-WP-VC |
| [yiu-2](yiu-2-smart-contracts.md) | verified smart-contract language | **Move (Aptos/Sui) first**: linear Grades ≈ resource types, effect row makes reentrancy/gas visible, refinements hit the Move-Prover/Certora SMT substrate, ocap replaces ambient `msg.sender`. Killer feature: contract + spec collapse into one artifact |
| [yiu-3](yiu-3-zk-and-privacy.md) | ZK / privacy primitives | "ZK proofs are proofs" holds *only across a modality seam*: SMT VCs are **universal**, ZK proofs **existential** — so ZK doesn't replace SMT; it's a **Cast discharged by a verifier** (proof-carrying code). Backend: ACX-IR → Plonky3. Sequence: bridge → privacy-lib → DSL |
| [yiu-4](yiu-4-gpu-metered-compute.md) | decentralized GPU / metered compute | GPU rung = `linalg` → MLIR `gpu` → **SPIR-V first**. Novel: a kernel's **cost-grade (V) is the native metering unit** for distributed compute; offload is an effect+capability; the **Defect bound is the accuracy SLA** |

Later notes include [MLIR for arrays](mlir-arrays.md) (artex-q54): measurements on CPU and GPU.

## The cross-cutting convergence: a prover-agnostic VC

The single most important finding spans **three** spikes. yiu-1 (verification) argues Promotion
should emit a **prover-neutral verification condition** dispatched to many backends (Why3-style),
not a Lean-only handoff. yiu-3 (ZK) independently extends this: a ZK proof is *another discharger*
of the same VC — giving **three dischargers on one VC IR**:

- **SMT** (Z3/cvc5) — universal (∀ inputs), checked once at compile time — today's L1 rung.
- **Lean / a dependent prover** — universal, external, for deep coherence-defect obligations beyond SMT.
- **ZK** (Plonky3/Halo2) — *existential* (∃ witness), knowledge-sound, checked **per-instance by a
  caller** — proof-carrying code at a Boundary, optionally secret.

The seam yiu-3 surfaces is load-bearing: the first two discharge a **universal** VC; ZK discharges
an **existential** statement, so it is *not* a drop-in substitute for SMT — it is a new kind of
**Cast whose Schema is discharged by a verifier** ("ZK-Schema", `x as T via zk(s)`). This reframes
Promotion's target from "Lean" to "a VC IR with a discharger lattice," and is the recommended
flagship ADR. yiu-2 (Move Prover / Certora) and yiu-4 (verified offloaded compute) both *consume*
this same VC machinery, so the decision pays off across every domain.

## Recommended next steps (curated from the four notes)

Filed as follow-up beads (see `bd ready`); the flagship is the prover-agnostic VC IR ADR.
Near-term and actionable on the *existing* `verify.rs`: Dafny-style counterexample diagnostics and
SMT-stability infrastructure (caching/fuel/hints). Domain entry points, in rough order of
fit-to-existing-strength: **Move contracts** (reuses a deployed verifier) and the **SPIR-V GPU
rung** (a backend swap on the typed-region pipeline) are the most tractable; the **ZK bridge** is
the deepest idea; **privacy-lib** and **metered-compute** are the boldest bets.

## Later surveys

- [whole-system-compiler](whole-system-compiler.md): calculated compilers, Hydro, query planning, data
  structure synthesis and incremental computation, with ranked proposals. The first one is built as a
  prototype (ADR-0209).
- [compilers-2026-12-28](compilers-2026-12-28.md): about 200 compilers and what each one does.
  [Its analysis](compilers-2026-12-28-analysis.md) compares them with Artex and ranks what is worth taking
  (artex-0n8i).
