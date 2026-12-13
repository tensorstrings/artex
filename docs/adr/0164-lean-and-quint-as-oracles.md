<!-- fable-5.2 · 2026-12-13 · context: after ADR-0162 (Z3 as oracle for the native solver) the
     owner extended the same principle to Lean and Quint, and pointed at Google's Anneal
     (Rust verified in Lean 4, public alpha 2026-12-08) as a source of ideas. Direction only;
     nothing here is built. -->

# ADR-0164: Lean and Quint are oracles too — proofs and models are native, judged from outside

- Status: direction accepted (owner, 2026-12-13); mechanism proposed, not implemented
- Date: 2026-12-13
- Refines: ADR-0162 (native solver, Z3 as oracle), ADR-0001 (external Lean proof tier),
  ADR-0055 (model-checking tier), ADR-0161 (proof authoring)
- Serves: VISION §2.5

## Decision

The ADR-0162 principle holds for every proof layer: Artex does the work with machinery written
in Artex, and an external tool is kept only as an independent judge.

| Layer | Native capability | Oracle | What a disagreement means |
|---|---|---|---|
| Decision (arithmetic obligations) | `lia.ax` | Z3 (ADR-0162, built) | one engine's verdict is wrong |
| Proof (why a PROVED holds) | proof certificates emitted by the solver and by lemmas, re-checked by a small native checker | Lean 4 checks the same certificate; Lean automation also tries each exported obligation | the certificate or the native checker is wrong |
| Model (stateful, effectful, concurrent behaviour over all interleavings) | native model checker over Artex state machines and effect handlers (ADR-0055) | Quint: the same machine and invariant exported as a Quint spec | the native checker or the export is wrong |

Order of work: (1) certificates for every native PROVED path, checked natively and by Lean;
(2) Lean as oracle for lemmas needing induction over data, alongside `spec fn`; (3) measure
what the ADR-0055 tier does today, then the Quint oracle.

An oracle gate is skipped, loudly, where its tool is absent. No verdict depends on an oracle.

## Ideas taken from Anneal (read from secondary coverage only; verify against its repository before relying on details)

- **A receipt per run** that separates what was proved, what was assumed, and what was left
  unproved. Artex has the pieces (verdicts, taint, "modulo", "assuming termination", the
  overflow footer); they should become one machine-readable artifact per `ax verify`.
- **Code, spec and proof as three named things** linked by the tool. ADR-0161 gives Artex the
  proof and the contract inline; `spec fn` supplies the third.
- **A declared verification profile**: the tool states the language fragment it covers and
  refuses the rest, instead of degrading silently. Artex should name its verifiable fragment
  the same way and report anything outside it as such.
- **Unsafe code is in scope.** The raw-word floor (`rt.ax`, `gc.ax`, FFI, future hardware
  interfaces) is where Artex most needs proof and currently has none; a raw-word type
  separate from `Dyn` (artex-l6u5) is the precondition.

## Open

- The certificate format, and whether Lean checks it by a translation or by a checker
  written in Lean.
- How an Artex effect handler or state machine maps to a Quint module.
