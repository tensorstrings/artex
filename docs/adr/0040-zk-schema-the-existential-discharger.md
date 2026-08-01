---
status: accepted
---

# The ZK-Schema: the existential discharger of the VC IR

The VC IR's **existential** modality (ADR-0039) is discharged by a **ZK-Schema** — a Cast
`x as T via zk(s)` whose **Schema** is a *verifier* rather than a runtime check. This ADR records
how it is implemented today: the discharger's **logical content** (witness existence) over the
decidable field domain, with a real ZK proving backend left as a backend swap.

## Context

ADR-0039 split a verification obligation into a prover-neutral VC with a modality-classified
discharger set: **SMT**/**Lean** discharge *universal* VCs (∀ inputs, validity); **ZK** discharges
an *existential* obligation (∃ witness, knowledge-soundness), per-instance, **at a Boundary**. The
SMT path is built (`vc::discharge_smt`); the existential path was scaffolded only by a *rejection*
("existential → a ZK-Schema") and `Field(p)` was made a dischargeable Index domain (the range
gadget over the `[0,p)` representative).

The open question this ADR answers: what does "discharge an existential VC" *do*, before a real
ZK prover (Plonky3/Halo2) is integrated?

## Decision

**A ZK-Schema accepts iff a witness exists.** `yiu-3` established that a ZK proof certifies
`∃ witness. C(public, witness)` — existential, knowledge-sound, checked by a relying party. The
in-process discharge of that statement is **satisfiability**:

- `vc::Vc::discharge_existential` asserts `field-ranges ∧ hyps ∧ goal` (the goal *un-negated*, vs
  the universal path's `¬goal`) and checks: **`sat` → `Valid`** (a witness exists; the proof would
  verify), **`unsat` → `Invalid`** (the relation is unsatisfiable — nothing to prove), `unknown`.
- `vc::Vc::discharge` dispatches by modality (universal → `discharge_smt`, existential →
  `discharge_existential`).
- `vc::ZkSchema { refinement }` models the Cast `x as T via zk(s)`: `verify()` builds the
  existential VC for `T`'s refinement and discharges it — the verifier's accept/reject. The cast
  value's var carries its sort (e.g. `Field(p)`), so the field range applies.

Worked example (`vc::tests::zk_schema_verifies_by_witness_existence`): for `x: Field[7]`, a
ZK-Schema with refinement `x < 3` **accepts** (witnesses 0/1/2 exist); `x < 0` **rejects** (no
representative in `[0,7)` is `< 0`). The same predicate routes both ways by modality
(`modality_routes_universal_vs_existential`): `x < 7` is both ∀-valid and ∃-satisfiable.

## Consequences

- **The third discharger is real.** SMT (∀), and now the ZK-shaped existential discharger, both
  run over one VC IR; modality is the live classifier, not just documentation.
- **`Field(p)` pays off.** The existential discharger reasons over the field's `[0,p)`
  representative, the domain the ZK seam targets.

### Honest limits

- **SMT-satisfiability is a stand-in for the ZK proof.** We model the proof's *logical content*
  (a witness exists / the relation is satisfiable). We do **not** produce a succinct,
  zero-knowledge, per-instance proof object `π`, nor a `Verify(π, public)`. Those are a real
  backend's job (Plonky3/Halo2, the ACX-IR of `yiu-3`) — a backend swap behind `discharge_existential`.
- **No field multiplication mod p.** The representative encoding handles range + linear/ordered
  reasoning; `x·y mod p` (the heart of arithmetic circuits) is not modeled — a `Cmp(Eq, Mul(..), ..)`
  is integer, not field, arithmetic. Knowledge-of-a-square-root-style relations need the mod, which
  is a follow-up (an explicit quotient var, or a real field theory / ZK backend).
- **No surface `via zk(s)` syntax.** `ZkSchema` is constructed in the IR; the Cast surface
  (`x as T via zk(s)`) and threading a producer-side witness are follow-ups.
- **No producer/prover side.** Only the verifier's accept/reject (satisfiability) is modeled; the
  prover that holds the secret witness and emits `π` is the real backend.

See `docs/research/yiu-3-zk-and-privacy.md` (the modality seam) and ADR-0039 (the discharger set).
