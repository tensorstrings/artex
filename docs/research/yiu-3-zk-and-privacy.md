# yiu-3 — ZK proofs, privacy primitives, and the Proof-tier ↔ ZK bridge

Status: research note (design spike, bead **artex-yiu.3**). No compiler code; output is this note.
Frame for the whole note: **ZK proofs are proofs.** Artex's Verification pillar (the Proof tier reached
by Promotion) and ZK proof *generation* are the same shape — a verification condition discharged by
*evidence a relying party checks without re-running the work*. This note scopes how far that
correspondence carries, and where it breaks.

Companion beads: **artex-dxw** (value model — exact/inexact as a Defect grade, rationals as the
defect=0 field) supplies the field/rational vocabulary the ZK-DSL angle needs; **artex-yiu.1**
(verification inspiration) supplies the Why3 *prover-agnostic VC* idea that the bridge generalizes.
Grounding: `CONTEXT.md` (Verification, Core, Index, Proof tier, Promotion, Defect, Grade),
`docs/adr/0001` (decidable Core + external Lean Proof tier), `compiler/src/verify.rs`
(the L1 SMT machinery: a VC is `hyps ⇒ goal`, asserted as `hyps ∧ ¬goal`; `unsat` = Valid).

---

## 1. Recommendation (TL;DR)

Three questions the bead asks, answered up front.

**Q1 — Is "refinement obligations → ZK constraints" feasible?**
*Partially, and the gap is the whole story.* The mechanical lowering is real and has direct prior art:
a refinement predicate is a system of constraints over variables, and a ZK arithmetization (R1CS /
PLONKish / AIR) is *also* a system of constraints over variables — CODA (Liu et al., *Certifying
Zero-Knowledge Circuits with Refinement Types*, arXiv 2304.07648) is essentially this construction in
reverse (refinement types *certifying* circuits). **But Artex's Core is decidable over integers/reals
with an *order* (`verify.rs` is linear integer arithmetic with `<=`), and a ZK circuit lives in a
finite field GF(p) which has *no order* — equality is the only native predicate** (confirmed: the
SMT-LIB theory of finite fields, arXiv 2407.21169, supports only `=`). Every `<=` in an Artex
refinement becomes a *range proof / bit-decomposition gadget* in a circuit, not a primitive. So the
correspondence is faithful only after you pay for order-encoding, and the semantics genuinely differ
(`a = b·q + r` in a field is *not* integer division until you add `r < b` as an explicit range check —
the canonical ZK soundness bug). **Feasible, but it is a compilation with a real semantic gap, not an
identity.** Detail in §2 and §3.

**Q2 — Recommended ZK backend.**
**Two-tier, mirroring Artex's existing one-IR→many-backends discipline:**
- **Pivot IR: an ACIR-style "Artex Constraint IR" (ACX-IR).** Do not bind to a proof system. Noir's
  ACIR (proving-system-agnostic constraint IR, the LLVM-of-circuits) is the exact precedent and the
  exact analogue of Artex's *prover-agnostic VC* ambition from yiu.1 (Why3). This is the single most
  important architectural decision.
- **First concrete backend: a STARK / AIR prover — Plonky3** (fastest STARK prover; no trusted setup;
  AIR fits Artex's typed-region/loop codegen; small-field Goldilocks aligns with native scalar work).
  *Rationale:* **no trusted setup** is non-negotiable for a language that markets *guarantees* — a
  per-circuit trusted ceremony is a trust hole that contradicts the whole pitch. Halo2 (PLONKish,
  great lookup tables) is the strong second target reached *through* the same ACX-IR; Groth16/R1CS
  reachable too (Noir's Interstellar project already retargets ACIR→R1CS→Arkworks), but its
  per-circuit trusted setup makes it a poor *default*.

**Q3 — Privacy-lib, ZK-DSL, or the proof↔ZK bridge FIRST?**
**Order: bridge (research) → privacy-lib (product) → DSL (long-horizon).**
- **FIRST, the proof↔ZK bridge — as a research result, not a feature.** It is the highest-leverage,
  lowest-code item: it asks whether Promotion can target a *prover-agnostic VC* that some dischargers
  are SMT, some are Lean, and some are **ZK proofs a caller verifies**. This sharpens the Proof tier's
  architecture (yiu.1's Why3 question) and costs a design ADR, not a circuit compiler. It is also the
  intellectually load-bearing part (§2).
- **SECOND, a privacy-primitive library (Monero-shaped: Bulletproofs+, ring signatures, RingCT,
  stealth addresses, view keys).** This is a *library* over Artex's value model and effect system — it
  needs no general circuit compiler, exercises the field/rational value model (artex-dxw) and the
  Object-capability discipline (view keys = graded Capabilities), and ships demonstrable value. It is
  the de-risked product bet.
- **LAST, Artex-as-a-general-ZK-DSL.** Highest cost, most competition (Noir/Cairo/Leo are mature),
  and only worth it if the bridge proves the refinement→constraint story is *differentiating* rather
  than redundant. Defer until the bridge result is in.

One-line: **the bridge is the thesis, the privacy lib is the product, the DSL is the moonshot.**

---

## 2. The Proof ↔ ZK bridge (the deep part)

### 2.1 What an Artex L1 VC actually is

From `verify.rs`: a VC is an implication `hyps ⇒ goal`, e.g. for `fn inc(x where 0 <= x) -> r where
0 <= r { x + 1 }` the VC is `(0 ≤ x) ⇒ (0 ≤ x + 1)`. It is discharged by **proving the negation
unsatisfiable**: assert `hyps ∧ ¬goal`, get `unsat` ⇒ Valid. This is a *universally quantified*
statement: *for all* `x` in the (integer) domain, the implication holds. The discharger (Z3) certifies
**validity** — the property holds on every input.

### 2.2 What a ZK proof actually is

A ZK proof certifies a *different* modality. Given a circuit `C(public, witness)` (a system of
field constraints), a prover who knows a `witness` produces `π` such that a verifier, holding only
`public` and `π`, is convinced **∃ witness. C(public, witness) = 0** — *existential*, *per-instance*,
and *knowledge-sound* (the prover demonstrably *knew* a satisfying witness). It says nothing about
other inputs; it is a witness to one point, not a universal law.

### 2.3 The modality mismatch — and how to bridge it

This is the crux and it is easy to get wrong.

| | Artex L1 VC (SMT) | ZK proof |
|---|---|---|
| Quantifier | ∀ (validity) | ∃ (knowledge) |
| Scope | all inputs, compile time | one instance, run time |
| Domain | ℤ / ℝ with order (`≤`) | GF(p), equality only |
| What's certified | the *spec* is a theorem | *this run* satisfied the spec |
| Who checks | the compiler, once | a *caller / relying party*, each instance |
| Determinism | (caveat: SMT seed-unstable) | randomized prover, but *verification* is deterministic |

There are **two genuinely different bridges**, and conflating them is the trap:

**(A) ZK as an alternative discharger for the *same universal VC* (compile-time).**
Here you want to keep the ∀ modality and merely swap Z3 for a ZK *circuit-SAT/validity* argument. This
is mostly a category error: a single ZK proof is existential. To use ZK to certify a universal
property you must either (i) prove validity of the *circuit itself* (an under-constrainedness /
soundness statement: "C is satisfied **iff** the spec holds" — exactly CODA's and CertiPlonk's job,
and that is done with refinement types / Coq, *not* with a ZK proof), or (ii) accept that ZK does not
replace the SMT validity check. **Verdict: ZK does not discharge a universal L1 VC.** What it
discharges is the *next* thing.

**(B) ZK as run-time proof-carrying evidence for an *instance obligation* (Promotion's true ZK form).**
This is the real bridge and it reframes Promotion. Some obligations are not "∀ inputs the spec holds"
but "*this value* satisfies its refinement, and I can convince you **without showing you the value**."
That is precisely a refinement predicate evaluated at a *runtime witness*, turned into a circuit,
proven, and **checked at a Boundary by the relying party** — i.e. a **Cast whose Schema is discharged
by a ZK proof instead of a runtime check.** Concretely:

- An Artex Cast `x as T via s` performs the Schema `s` (the boundary check). Today `s` is a runtime
  predicate; a `CastFail` Failure climbs if it rejects (`CONTEXT.md`: Schema-as-Cast).
- A **ZK-Schema** is a Schema whose check is *the verifier side of a circuit*. The producing region
  holds the secret witness, runs the prover, attaches `π`; the consuming region runs only the verifier.
  `x as T via zk(s)` succeeds iff `Verify(π, public) = ⊤`. The refinement predicate of `T` *is* the
  circuit `C`. This is **proof-carrying code where the proof is a ZK proof and the Cast is the
  verification point** — the cleanest fit of ZK into Artex's existing machinery, because the Boundary
  is *already* where Artex localizes trust.

So Promotion bifurcates by modality:
- **Promotion to Lean** = escalate a *universal* obligation SMT can't discharge to an external pure
  prover (existing ADR-0001; a static, shared-VC handoff).
- **Promotion to ZK** = lower an *instance/existential* obligation to a circuit, proven by the
  producer and verified by the consumer at a **Cast Boundary**. It is *not* a smooth gradient cast of
  a value; it is a discharge of the Boundary's Schema by externally-checkable evidence.

These are duals: Lean handles "∀, the compiler proves it once"; ZK handles "∃, the caller checks it
each time, possibly under secrecy." Both are *Promotion* in the precise CONTEXT.md sense (escalating an
obligation via shared term vocabulary), and both keep the Core decidable. **This is the unifying
insight: Promotion's target is a prover-agnostic VC with at least three discharge strategies — SMT
(decidable, universal, compile-time), Lean (undecidable, universal, external), ZK (existential,
per-instance, caller-verified, possibly zero-knowledge).** That trio is exactly the yiu.1 Why3 idea
extended one axis further than Why3 itself goes (Why3 dispatches universal VCs to many *theorem*
provers; Artex would add a *cryptographic* discharger that changes the modality and adds privacy).

### 2.4 What "discharge by a ZK proof the caller verifies" buys (and costs) for the gradient

- **Buys: trust without re-execution + secrecy.** A typed Region can consume a value from an untrusted
  Region and get the typed Region's guarantee *and* learn nothing beyond the predicate — a strict
  superset of what a runtime Schema check gives (which forces revealing the value). This is genuinely
  new on the gradient: a Boundary that transmits a *proof of a property* rather than the value.
- **Buys: the Grade can select the discharge strategy.** Artex's signature move is *grade-as-selector*
  (it already selects effect lowering, V resolution, multiplicity, escape-soundness layer, and
  verification strength). A verification-strength grade could additionally select *who checks and how*:
  `ghost` = SMT-erased at compile time; a runtime grade = a ZK-Schema checked at the Boundary. ZK
  becomes the *cryptographic enforcement point* of the same grade that statically is SMT — directly
  analogous to ADR-0010's escape-soundness stack (static scope-tag at the typed Pole, runtime trap at
  the Cast Boundary).
- **Costs: knowledge-soundness ≠ validity.** A ZK-Schema proves *this witness* satisfies the
  predicate; it does **not** prove the predicate is the right predicate, nor that the circuit faithfully
  encodes it. The trust moves to *circuit ↔ refinement faithfulness* (the CODA / underconstrained-
  circuit problem; several $M stolen to such bugs). Artex must *itself* verify the lowering — which
  loops back to L1/Lean verifying that `C` is sound w.r.t. the refinement. **The bridge does not
  remove the need for L1; it sits on top of it.**
- **Costs: prover non-determinism & cost.** Proving is heavy and randomized (verification is cheap and
  deterministic — the asymmetry is the point). A `CastFail` now has a *performance* failure mode
  (proving OOM/timeout), which should surface as a Failure/Interruption, never a silent Panic.

---

## 3. Artex-as-ZK-DSL feasibility

### 3.1 Field elements as an Index domain (ties to artex-dxw)

`CONTEXT.md`: an **Index** is "a value permitted to appear in a type from a restricted decidable
domain." A field element `GF(p)` is a clean Index domain: finite, decidable equality, a closed
arithmetic. So `Field[p]` (and vectors/`Array[Field[p], N]`) sit naturally as indexed types, and the
dxw value model already wants *rationals as the defect=0 field* — `GF(p)` is the *other* exact field,
the one circuits compute in. **Recommendation: treat `Field[p]` as a first-class numeric tower
member alongside the rationals from dxw**, with the explicit caveat that `GF(p)` is *unordered* — so
the refinement language over `Field[p]` admits `=`, `≠`, and arithmetic, but **`<` / `≤` are not
field predicates**; they desugar to range gadgets (bit-decomposition + per-bit booleanity
constraints). This is the single most important type-system fact for the DSL.

### 3.2 Refinement → constraint lowering

The lowering is structural and mirrors `verify.rs`'s `as_int`/`as_bool` walk, retargeted:

| Artex refinement fragment | Field-circuit lowering |
|---|---|
| `a + b`, `a - b`, `a * b` | native field add/mul gates |
| `a == b` | `a - b = 0` (the one native predicate) |
| `a != b` | introduce inverse witness `w`: `(a-b)·w = 1` |
| `b is a bit` | `b·(b-1) = 0` (booleanity) |
| `0 <= x < 2^n` (range) | bit-decompose `x = Σ bᵢ2ⁱ`, each `bᵢ·(bᵢ-1)=0` — **the cost center** |
| `a <= b` over bounded ints | range-check `b - a` (n-bit) — *not* a primitive |
| integer `q = a / b`, `r = a % b` | `a = b·q + r` **plus** `0 ≤ r < b` (range) — omitting the range = the classic soundness bug |
| `if c then …` (c a bit) | multiplexer: `out = c·t + (1-c)·f` |
| bounded loop | unroll (circuits are fixed-size; data-dependent length must be bounded) |

Two hard constraints the DSL must enforce, both absent from the SMT path:
1. **Everything must be bounded & finite** — no unbounded recursion, no data-dependent loop bounds,
   no dynamic allocation in a circuit Region. This is *more* restrictive than the decidable Core; it
   is a sub-Region of it. The Effect row is the natural enforcer (a circuit Region forbids the IO/alloc
   Operations).
2. **Under-constraining is silent and catastrophic.** A missing constraint doesn't fail loudly; it
   admits forged witnesses. The DSL must generate constraints *exhaustively from the refinement*
   (Noir's lesson: more constraints, fewer manual gaps, at a perf cost) and *Artex should L1/Lean-prove
   that the generated `C` is sound & complete w.r.t. the source predicate.* This is the place Artex's
   verification pillar earns its keep inside the DSL — "the compiler verifies its own circuit lowering"
   is the natural extension of ADR-0037 (self-verification of the self-hosted compiler).

### 3.3 Fit with Artex's typed-region codegen, and backend choice

Artex already lowers a *typed scalar Region* to native code through a textual-LLVM-IR path
(ADR-0017/0023/0034) crossing Boundaries (ADR-0018) with fixnum-tagged values (ADR-0035). A **circuit
Region** is the same idea one notch further: a Region whose codegen target is **not** machine code but
**a constraint system (ACX-IR)**. The typed-region discipline (everything statically sized, no boxing,
effect-row-bounded) is *exactly* the discipline a circuit needs — Artex's "compiled Pole" Region is
already 80% of a "circuit Pole" Region. **The arithmetization that fits best is AIR**: AIR is a table
of columns (registers) with transition constraints between rows — which is the natural image of a
*bounded loop over a typed array*, the bread-and-butter shape of Artex's numeric core. PLONKish (Halo2)
fits *gates with lookups* (good for table-driven Schemas/bit-ops); R1CS fits flat dataflow.

**Backend verdict (restating Q2 with the codegen rationale):**
- **Plonky3 (AIR / STARK)** as the first concrete backend — fastest prover, **no trusted setup**, small
  (Goldilocks) field that pairs with the native scalar work, and AIR matches typed-loop codegen. The
  STARK speed advantage is large (a SHA-256 microbench had starky ~38× over halo2).
- **Halo2 (PLONKish)** second, reached through ACX-IR, for lookup-heavy circuits.
- **All behind ACX-IR (the ACIR analogue).** Never let a proof system leak into the surface language —
  this is the prover-agnostic-VC principle (yiu.1/Why3) applied to circuits.
- **Avoid Groth16/R1CS as a default** purely because of its per-circuit trusted setup; keep it as a
  reachable target (Interstellar shows ACIR→R1CS is feasible) for ecosystems that demand it.

---

## 4. Privacy-primitive-library angle (Monero-shaped)

This is a **library** story, deliberately *not* a SNARK/DSL story, and it is the lowest-risk way to
ship ZK-shaped value.

- **What it is:** Bulletproofs+ (aggregate range proofs, **no trusted setup**, ~log-size), ring
  signatures (MLSAG/CLSAG), RingCT (sum-to-zero + all-outputs-positive), stealth addresses, view keys.
  Monero swapped Borromean range proofs for Bulletproofs to shrink >10kB proofs to <1kB; Bulletproofs
  verify slower than a SNARK but need no ceremony — acceptable for a full-node verifier model.
- **Why it fits Artex with *no* circuit compiler:** these are *fixed, well-specified protocols* built
  from elliptic-curve and field arithmetic — i.e. a numeric library over the dxw value model
  (`Field[p]`, EC points), not arbitrary circuits. No general arithmetization needed.
- **Where it exercises Artex's distinctive machinery (the reason to do it *in* Artex, not bind a C
  lib):**
  - **View keys = graded Capabilities.** A view key is exactly an Object-capability: a sealed,
    unforgeable, *least-privilege* handle that grants *read* (decrypt/audit) authority but not *spend*
    authority. The `lin`/`aff`/`ghost` grades model single-use vs revocable vs static audit rights.
    This is a showcase for ADR-0009's capability reification.
  - **Range proofs = refinement obligations made cryptographic.** "this committed amount ∈ [0, 2⁶⁴)"
    *is* a refinement `0 <= v < 2^64` whose discharge is a Bulletproof — a concrete, shipping instance
    of the §2.3(B) ZK-Schema, but with a *fixed* circuit (no general DSL).
  - **Sum-to-zero = a Defect/linear invariant** the value model and grade system can state.
- **Scope decision:** build the privacy lib as the *vertical slice* that proves out (a) the
  `Field[p]`/EC value model (dxw), (b) view-keys-as-Capabilities, and (c) one hard-wired ZK-Schema
  (the range proof). It is the privacy product *and* the smallest end-to-end test of the bridge — do
  it **before** the general DSL.

---

## 5. ZK-language landscape, mapped to Artex

| System | Arithmetization / backend | Trusted setup | Mapping to Artex |
|---|---|---|---|
| **Circom** | R1CS, low-level (you write signals/constraints) | per-circuit (Groth16) | *Anti-model.* Manual constraints = the under-constrained-bug surface Artex's refinement-driven lowering should eliminate. |
| **Noir (Aztec)** | **ACIR** IR → Barretenberg (UltraHonk/PLONKish), retargetable | backend-dependent | **The architectural model.** ACIR = prover-agnostic constraint IR = Artex's ACX-IR. Rust-like surface, auto-constraint generation. Closest sibling; steal the IR layering. |
| **Cairo (StarkNet)** | AIR / STARK | none | Validates the AIR-for-typed-loops + no-setup direction; but it's a zkVM/general-compute target, broader than Artex needs first. |
| **Leo (Aleo)** | R1CS-ish, privacy-contract focus | setup | Closest *privacy-contract* product analogue; informs the privacy-lib UX more than the DSL. |
| **zkLLVM (=nil;)** | LLVM IR → circuits | backend-dependent | Tempting (Artex already emits textual LLVM IR, ADR-0034) — but LLVM→circuit has a *large* semantic gap (the "compiler is the most dangerous thing in your ZK stack" problem). Prefer a *purpose-built* ACX-IR with a small gap over reusing LLVM. |
| **Halo2** | PLONKish + lookups | none (IPA) / KZG variant | Second backend behind ACX-IR; lookup tables suit Schema/bit-op circuits. |
| **Plonky2** | PLONKish + FRI, recursion | none | Fast, recursion-friendly; strong if Artex ever needs proof aggregation. |
| **Plonky3** | **AIR / STARK**, fastest prover | none | **First backend pick.** Speed + no setup + AIR-fits-typed-loops + small field. |
| **RISC Zero / SP1** | zkVM (prove a RISC-V/Rust execution) | none | The *orthogonal* option: don't compile Artex→circuit, prove an Artex *binary's execution* in a zkVM. Lowest semantic gap (no DSL), highest prover cost. A viable "ZK without a DSL" escape hatch worth a sentence in any follow-up. |

Two meta-lessons from the survey, both load-bearing for Artex:
1. **The IR is the product** (ACIR's success). Bind to a constraint IR, not a proof system.
2. **The compiler is the attack surface.** ZK soundness bugs are translation bugs; a verification-first
   language that *proves its own lowering sound* (CODA/CertiPlonk territory, and Artex's
   self-verification ethos, ADR-0037) is differentiated precisely here.

---

## 6. Open questions & risks

1. **The order gap is fundamental.** Refinements lean on `≤` (`verify.rs` is LIA-with-order); GF(p) has
   no order. Every comparison becomes a range gadget. This is *the* semantic gap — not a detail.
2. **SMT-over-fields is young.** cvc5/Yices now have a native finite-field theory (QF_FFA, Gröbner-
   basis decision procedure, arXiv 2407.21169) — equality only, no order. *Open:* should Artex's L1, for
   circuit Regions, dispatch to **ff-cvc5** (to verify *circuit faithfulness*) rather than Z3-LIA? The
   bridge may need *two* SMT theories: LIA for ordinary Core, QF_FFA for circuit-soundness VCs.
3. **Knowledge-soundness ≠ validity.** A ZK proof attests *a* witness, not *the spec*. The trust shifts
   to circuit↔refinement faithfulness; Artex must verify that lowering (loops back to L1/Lean).
4. **Under-constraining is silent.** Missing a constraint forges no error, only forged witnesses.
   Exhaustive constraint generation + a soundness/completeness proof of the lowering is mandatory, not
   optional.
5. **Prover non-determinism & cost.** Proving is heavy/randomized; a ZK-Schema's *proving* can fail on
   resources. Must surface as Failure/Interruption, never a Panic. Verification stays cheap/deterministic
   — that asymmetry is the whole value, but the cost lands on the producer Region.
6. **Boundedness is stricter than decidability.** A circuit Region forbids unbounded loops/recursion/
   alloc — a *sub-Region* of the decidable Core. The Effect row should enforce it.
7. **Modality confusion is the conceptual trap.** Do not market "ZK replaces SMT." ZK discharges
   *instance* obligations at a Boundary (§2.3 B); SMT/Lean discharge *universal* ones. They compose;
   one does not substitute for the other.
8. **Curve/field choice couples backend ↔ value model (dxw).** `Field[p]` must agree with the chosen
   prover's field (Goldilocks for Plonky3, BN254 for Barretenberg, …). The numeric tower can't pick `p`
   independently of the backend — design the dxw field type as *parameterized by the prover's field*.
9. **Don't out-Noir Noir.** Circom/Noir/Cairo/Leo are mature. A general Artex ZK-DSL only wins if the
   refinement→constraint + self-verified-lowering story is *differentiating*. The bridge result decides
   this; until then the DSL is speculative.

---

## 7. Proposed follow-up beads

1. **ADR: Promotion targets a prover-agnostic VC with three dischargers (SMT / Lean / ZK).** Formalize
   §2.3: universal-VC dischargers (SMT, Lean) vs the instance-VC ZK discharger; the modality split; how
   it extends yiu.1's Why3 idea. *(spike → ADR; the headline deliverable.)*
2. **Design: ZK-Schema — a Cast whose Schema is discharged by a verifier (§2.3 B).** Surface
   (`x as T via zk(s)`), the producer/consumer split, Grade-as-selector for "who checks where,"
   failure semantics (Failure not Panic). *(design)*
3. **Spike: `Field[p]` as an Index domain in the numeric tower (joins artex-dxw).** Unordered field
   semantics, `=`/`≠`/arith only, `<`/`≤`→range-gadget desugaring, field parameterized by backend prover.
   *(spike; co-owned with dxw.)*
4. **Spike: refinement → constraint lowering table + soundness obligation (§3.2).** The structural
   lowering, the boundedness Region restriction, and the requirement that Artex L1/Lean prove the
   generated circuit sound & complete w.r.t. the source predicate (ADR-0037 extension). *(spike)*
5. **ADR: ACX-IR — a prover-agnostic Artex Constraint IR (the ACIR analogue) + first backend Plonky3.**
   Justify the IR-not-proof-system binding; AIR-for-typed-loops; no-trusted-setup as a hard
   requirement; Halo2/R1CS as later targets. *(ADR)*
6. **Privacy-primitive library MVP: Bulletproofs+ range proof + view-keys-as-Capabilities (§4).** The
   de-risked vertical slice: one hard-wired ZK-Schema (range proof) over the `Field[p]`/EC value model,
   view keys as graded Object-capabilities. Ships value, tests the bridge end-to-end, needs no DSL.
   *(feature; do before the general DSL.)*
7. **Spike: should L1 dispatch circuit-soundness VCs to ff-cvc5 (QF_FFA) vs Z3-LIA? (§6.2)** Two-theory
   question for the bridge; ties to yiu.1's prover-agnostic backend. *(spike)*
8. **Spike: zkVM escape hatch (RISC Zero / SP1) — prove an Artex execution instead of compiling to a
   circuit.** Evaluate the orthogonal "ZK without a DSL" path: lowest semantic gap, highest prover cost.
   *(spike; low priority, scoping only.)*
