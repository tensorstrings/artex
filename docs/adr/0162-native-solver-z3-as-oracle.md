<!-- fable-5.2 · 2026-12-12 · context: the owner ruled in session that anything Z3 does for
     Artex must be built in and first-class; Z3 is installed only as a means to judge the
     native solver. This ADR records that ruling and the mechanism proposed to serve it. -->

# ADR-0162: The native solver is the prover; Z3 is the oracle it is judged against

- Status: principle accepted (owner, 2026-12-12); mechanism (§2–§4) proposed
- Date: 2026-12-12
- Refines: ADR-0099 step 3 (the Z3 subprocess driver), ADR-0155 (verdicts), ADR-0158, ADR-0161
- Serves: VISION §2.5 (proof is first-class), ADR-0068 (full Artex, no foreign substrate)

## Context

`ax verify` discharges obligations with a built-in solver (`lia.ax`, linear integer
arithmetic by Fourier–Motzkin with case splits) and escalates what it cannot decide to a `z3`
subprocess when one is installed (`smt.ax`). Measured on 2026-12-12 with Z3 4.13.3: non-linear
goals (`x * x >= 0`, `x * y >= x` under `1 <= x, y`) are PROVED or REFUTED only through Z3;
`%` goals are not sent and stay UNDECIDED. So the same program verifies differently on a
machine with Z3 and one without, and part of the proof story lives outside the language.

## Decision

1. **Principle (owner).** Every obligation Artex can discharge, it discharges with a solver
   written in Artex. Z3 is not a dependency of any verdict; it is kept as an independent
   judge of the native solver.
2. **Verdicts come from the native solver.** Each verdict line names the engine. Until the
   native solver covers a fragment, a Z3-only result is printed as such
   (`PROVED by z3 only`), so the gap is visible and a report is reproducible by reading it.
   The end state is that the default `ax verify` never calls Z3.
3. **The oracle gate.** A test gate runs a corpus of obligations through both engines and
   compares. A disagreement between PROVED and REFUTED in either direction is red: one of
   the two is wrong. "Z3 decides, native does not" is not red; it is the ordered worklist
   for the native solver. The gate is skipped, loudly, where Z3 is absent.
4. **Growth order for the native solver**, by what the language's own programs need:
   `%` and `/` by constants (linearizable); products of a variable with a bounded or
   sign-known variable (case analysis and interval reasoning); then non-linear polynomial
   reasoning. Each step lands with oracle-gate cases.

## Honest limits

Non-linear integer arithmetic is undecidable; Z3 itself gives up on it routinely. "Everything
Z3 does" therefore means the fragments Z3 decides in practice on Artex obligations, as
measured by the oracle gate — not completeness. UNDECIDED stays a first-class, non-failing
verdict (ADR-0155).

## Open

- The SMT query file is a fixed path in `/tmp` (ADR-0155 open item); the oracle gate needs it
  per-process.
- Whether the native solver should emit checkable proof certificates, so a PROVED can be
  re-checked by a small independent checker. This is the natural next step toward proofs as
  objects and is not decided here.
