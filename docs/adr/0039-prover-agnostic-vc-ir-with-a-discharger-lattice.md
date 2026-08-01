---
status: accepted
---

# Promotion targets a prover-agnostic VC IR with a modality-classified discharger set

**Promotion** (ADR-0001) hands off a proof obligation as a **prover-neutral verification-condition
IR (the VC IR)** with a shared term vocabulary — *not* a Lean term. Backends that discharge a VC
form a set classified by **modality**: **SMT** and a **dependent prover (Lean)** discharge
*universal* VCs (∀ inputs, compile-time); **ZK** discharges an *existential* instance obligation at
a runtime **Boundary** (a **Cast** whose **Schema** is a verifier). The **Grade** selects proof
*strength*; dispatch selects the *backend* — the backend never leaks into the type.

This generalizes ADR-0001's "Promotion to Lean" and unifies three otherwise-separate spike findings
(`docs/research/yiu-1`, `yiu-3`, consumed by `yiu-2`/`yiu-4`).

## Context

The verification thesis is a gradual 3-layer stack: **L1** SMT refinements over the decidable
**Core** (`compiler/src/verify.rs`: a VC is `hyps ⇒ goal`, discharged by `unsat` of
`hyps ∧ ¬goal` via Z3); **L2** an external dependent **Proof tier** reached by **Promotion**; **L3**
temporal obligations carried on the **Effect row** and discharged by the same CHC/SMT substrate.
ADR-0001 fixed L2 as *Lean*, reached by a shared-VC handoff.

Two spikes converged on widening that handoff:

- **yiu-1** (Why3/Dafny/F* survey): make Promotion **prover-agnostic at the IR boundary**,
  Lean-default at the surface — adopt Why3's *architecture* (neutral VC → many provers), not Why3 as
  a dependency. Creusot/Prusti validate the dispatch architecture on the Rust host.
- **yiu-3** (ZK): a ZK proof is *another discharger of the same VC machinery* — but across a
  **modality seam**. An L1 VC is **universal** (∀ inputs, validity, checked once); a ZK proof is
  **existential** (∃ witness, knowledge-sound, checked per-instance by a relying party). So ZK does
  **not** replace SMT on a universal VC; it discharges an *instance* obligation as proof-carrying
  evidence at a **Cast**.

Today `verify.rs` couples three things that this ADR separates: VC *generation* (refinement AST →
obligation), the VC *representation*, and VC *discharge* (the Z3 call). Naming the VC IR is what lets
them be pulled apart.

## Decision

**1. Promotion targets a prover-neutral VC IR.** A promoted obligation is a value in a defined IR,
not a backend term. Shape (expressed as Artex data, in the "IR-as-Artex-data" tradition of the
bytecode ABI, ADR-0030 — which is also what lets it be *generated* in `.ax`; see §verify.ax):

```
// sorts a VC variable can range over (the decidable Core's Index domains + the field escape)
enum VSort { SInt, SBool, SField(i64) }            // SField(p) = GF(p), for the ZK discharger

enum VTerm {
  TVar(Str, VSort),
  TInt(i64),
  TAdd(VTerm, VTerm), TSub(VTerm, VTerm), TMul(VTerm, VTerm),   // linear fragment today
  TApp(Str, Dyn),                                  // uninterpreted/escape symbol + args
}
enum VPred {
  PCmp(Str, VTerm, VTerm),                         // "<=", "<", "==", ... (order is SInt-only)
  PNot(VPred), PAnd(VPred, VPred), POr(VPred, VPred),
  PForall(Str, VSort, VPred),                      // quantifier escape (promotable tier)
}
// a verification condition + everything a backend needs to mean the same thing the Core meant.
enum VC { Goal(Dyn, VPred, VProv) }                // hyps : [VPred], goal, provenance
enum VProv { Prov(Str, Str, Str) }                 // source span, originating refinement, strength-grade
```

The **provenance / term-vocabulary map** (Core term ↔ VC symbol ↔ backend symbol) travels *with* the
VC: a promoted goal must *mean the same thing* on both sides of the boundary, or Promotion is a
soundness hole (you prove a different theorem than the one you owed).

**2. Dischargers are classified by modality, not ranked.** A discharger is
`VC -> Verdict` over one modality:

| Discharger | Modality | Scope / when | Checked by | Role |
|---|---|---|---|---|
| **SMT** (Z3 / cvc5) | ∀ universal | all inputs, compile time | the compiler, once | today's L1 (`verify.rs`); the default |
| **Dependent prover** (Lean) | ∀ universal | external, compile/dev time | the proof tier | deep obligations SMT can't reach (ADR-0001) |
| **ZK** (Plonky3 / Halo2) | ∃ existential | one instance, run time | a *caller / relying party* | proof-carrying evidence at a **Cast** |

ZK is **not** a drop-in for SMT. It discharges a different statement: *"this runtime value satisfies
its refinement, provable without revealing it."* That is a **ZK-Schema** — a **Cast** `x as T via
zk(s)` whose **Schema** is the *verifier side* of a circuit whose constraints are `T`'s refinement
predicate (the producing region runs the prover and attaches `π`; the consuming region runs only
`Verify(π, public)`). The **Boundary** is already where Artex localizes trust (Schema-as-Cast), so
this is the cleanest fit. So **Promotion bifurcates by modality**: a *universal* obligation Promotes
to Lean/SMT; an *instance* obligation discharges via a ZK-Schema at a Cast. (Tracked separately as
the ZK-Schema bead.)

**3. Two seams, not one** (resolving yiu-1 Q1). A truly neutral VC works for the
*SMT-hard-but-promotable* tier — nonlinear arithmetic, quantifiers — where multi-prover genuinely
helps. The *deep* coherence-defect obligations (pentagon, associahedron-diameter) are higher-order/dependent and
may have no faithful prover-neutral encoding; they keep a **Lean-native channel**. The VC IR carries
a flag for which channel an obligation takes; neutrality is a goal for the first tier, not a tax on
the second.

**4. The Grade selects strength; dispatch selects the backend** (resolving yiu-1 Q3). The novel
"grade carries proof-obligation strength" thesis (ADR-0001) stays backend-independent: a verification
**Grade** says *how much must be proved*, never *which prover*. Backend choice lives in the dispatch
layer / build config, so an implementation concern never leaks into a type.

**5. Why3 is a blueprint, not a dependency.** Adopt the architecture (neutral VC + shared vocabulary
+ multi-backend dispatch + `split_goal`-style VC management); do **not** take a Why3 runtime
dependency — its core has no dependent power, and the obligations that need a prover beyond SMT need
Lean/Coq-class dependency — and the underlying coherence-defect calculus is already formalized in
Lean. Lean is the first and default universal backend.

### What this means for `verify.rs` → a future `verify.ax`

The VC IR is the seam that makes self-hosting verification tractable. Verification splits into:

- **VC generation** — refinement AST → `VC`. Pure logic over the Core's AST; **self-hostable** (a
  `verify.ax` can build the IR exactly as `emit.ax` builds bytecode).
- **VC discharge** — `VC -> Verdict`. SMT discharge needs **Z3** (a native dependency); the
  self-hosted compiler reaches it the same way it reaches every other native helper — a runtime call
  (`ax_*`, like `runtime.c`), *not* a port of Z3 to Artex.

So a full `verify.ax` is **not** blocked on porting an SMT solver: generation moves to `.ax` now, and
discharge stays a backend behind the VC-IR boundary (SMT via a Z3 runtime call, Lean via the
Promotion handoff, ZK via a prover library). This is the same host-owns-the-native-substrate split
the whole project runs on (`ARCHITECTURE.md`): the *logic* self-hosts, the *substrate* stays native.

## Consequences

- **One VC machinery, many domains.** yiu-2 (Move Prover / Certora-style contract specs) and yiu-4
  (Defect-bound accuracy SLAs for offloaded compute) both *consume* this VC IR rather than inventing
  their own — the decision pays off across every domain spike.
- **ZK enters without distorting the Core.** ZK is a Cast discharger at a Boundary, not a new logic in
  the type system; the decidable Core is untouched.
- **Promotion's contract is sharper.** It is a shared-VC, shared-*vocabulary* handoff (ADR-0001) — now
  with an explicit IR and an explicit modality on each obligation.

### Honest limits

- **Neutral-encodability is unproven for the deep tier** (yiu-1 Q1): the two-seam design is a hedge,
  not a guarantee — some deep coherence goals may only mean something in Lean's term language.
- **Vocabulary drift is a soundness hole** (yiu-1 Q2): keeping Core terms, SMT sorts, and Lean/ZK
  symbols in sync is the load-bearing, still-unsolved engineering; the provenance map is necessary but
  not sufficient.
- **The order/field gap is real** (yiu-3): the Core reasons over ordered ℤ (`<=`); GF(p) is unordered
  (equality only), so every comparison becomes a range/bit-decomposition gadget and integer division
  needs an explicit `r < b` check (the canonical ZK soundness bug). The refinement→constraint lowering
  is a compilation with a genuine semantic gap, not an identity — and the lowering *itself* owes a
  soundness obligation ("the circuit is satisfied **iff** the refinement holds", CODA/CertiPlonk
  shape), which is an L1/Lean obligation, not a ZK one.
- **SMT instability persists** (ADR-0001, ADR-0030-era caveats): the VC IR makes caching/fuel/hints a
  *property of the IR layer* rather than of `verify.rs`, but does not remove the need.
- **Scope.** This ADR fixes the *architecture*. The IR schema above is a sketch to be pinned (sorts,
  theories, the exact term-vocabulary map, one worked promotion example) before implementation.

## Follow-ups (filed)

- Spike: define the Promotion VC IR concretely (sorts/theories/goal/provenance + vocabulary map; one
  worked example) — the schema above is the starting point.
- ZK-Schema: a Cast whose Schema is discharged by a verifier (the existential discharger).
- `Field[p]` as an Index domain (the SField sort; joins artex-dxw).
- L1 hardening: SMT-stability infrastructure at the IR boundary.
- (later) `verify.ax`: self-host VC *generation* over this IR; keep discharge as a backend.

See `docs/research/yiu-1-verification-inspiration.md` §1,§3 and `yiu-3-zk-and-privacy.md` §2 for the
full reasoning, and ADR-0001 (Core + Promotion), ADR-0037 (the first self-hosted L1 obligation).
