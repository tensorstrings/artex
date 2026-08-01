# The Promotion VC IR — concrete schema + worked example

Spike **artex-xpc**, pinning the IR that ADR-0039 sketched. The canonical, tested definition lives
in **`compiler/src/vc.rs`**; this note is the human-readable schema + the worked example the bead
asks for. The IR is the seam between VC **generation** (refinement AST → VC) and VC **discharge** (a
backend), and it is the shape a future `verify.ax` builds.

## 1. The grammar

```
VSort  ::= Int | Bool | Field(p)                 -- Field(p) = GF(p); ZK-only (unordered)
VTerm  ::= Var(name, VSort) | Int(n)
         | Add(VTerm,VTerm) | Sub(VTerm,VTerm) | Mul(VTerm,VTerm)   -- linear integer fragment today
Cmp    ::= Lt | Le | Gt | Ge | Eq | Ne           -- Lt/Le/Gt/Ge ordered (Int only)
VPred  ::= BoolLit(b) | Cmp(Cmp,VTerm,VTerm)
         | Not(VPred) | And(VPred,VPred) | Or(VPred,VPred)
Modality ::= Universal | Existential
VProv  ::= { origin, strength, vocab }           -- vocab = [(symbol, VSort)] (the term-vocabulary map)
VC     ::= { hyps : [VPred], goal : VPred, modality : Modality, prov : VProv }
```

This is deliberately a touch **more general than today's SMT backend**: `Not` and `Field` exist in the
IR but the current SMT lowering rejects them (the L1 fragment in `verify.rs::as_bool` has no negation;
`Field` is the ZK seam). That headroom is the point — the IR is prover-neutral; each backend declares
the fragment it accepts.

### Theories supported

- **Now (SMT/L1):** quantifier-free linear integer arithmetic — `+ - *`, the six comparisons, `∧`/`∨`.
  Exactly the fragment `verify.rs` discharges via Z3 (`as_int`/`as_bool`).
- **Promotable tier (multi-prover):** nonlinear arithmetic, quantifiers (`Not`, a future `Forall`) —
  where a Why3-style neutral VC + many backends earns its keep (ADR-0039 seam 1).
- **Deep tier (Lean-native channel):** higher-order / dependent coherence-defect obligations that may have no
  faithful neutral encoding (ADR-0039 seam 2) — carried, not necessarily neutralized.
- **ZK (existential):** `Field(p)` terms, equality-only; ordered comparisons become range/bit-decomp
  gadgets in the lowering (the order/field gap, ADR-0039 limits).

### The provenance / term-vocabulary map

`VProv` is what makes Promotion sound: a discharged goal must *mean the same thing* it meant in the
Core. It carries the `origin` (source span / function), the `strength` Grade (the verification grade —
which selects *strength*, never the backend, ADR-0039), and — in a full implementation — the
**term-vocabulary map**: `Core symbol ↔ VC symbol ↔ backend symbol`, so an uninterpreted `TApp("f",…)`
resolves to the same `f` on the SMT, Lean, and ZK sides. Vocabulary drift here is a soundness hole
(you'd prove a different theorem than the one owed); the map is necessary (not yet sufficient) to
prevent it. **Implemented:** `prov.vocab` is the sorted, deduped list of every free `(symbol, VSort)`
the VC mentions (`Vc::vocabulary()`), populated by `from_function` — the canonical signature each
discharger must resolve identically.

**Field as an Index domain.** `Field(p)` (GF(p)) is a decidable Index domain on the universal side:
the SMT backend models a field element as its canonical integer **representative in `[0, p)`** and
auto-asserts `0 <= x < p` for each field var (the range gadget, made explicit). So `x: Field[7] ⇒ x < 7`
discharges Valid and `x < 3` is refuted — reasoning over representatives. GF(p) itself is unordered;
a real ZK discharger handles the field natively (ADR-0039). (Surface `Field[p]` *type syntax* is a
follow-up; today field-sorted VCs are constructed in the IR directly.)

## 2. The two halves (in `vc.rs`)

- **`Vc::from_function(f)` — generation.** Builds the VC from a function's `where`-refinements: param
  refinements → `hyps`, the return refinement with `result` replaced by the body term → `goal`,
  `modality = Universal` (a `where` on a function is a ∀-over-inputs claim). Returns `None` (no
  obligation), `Some(Err(why))` (outside the fragment — let-bodies, non-`+-*` terms), or `Some(Ok(vc))`.
  Pure logic over the AST — **self-hostable** as `verify.ax`.
- **`Vc::discharge_smt()` — the SMT backend.** Rejects an `Existential` VC (that routes to a
  ZK-Schema), then lowers the IR back to the `Expr` fragment and reuses `verify::discharge` (the
  existing, tested Z3 path) — no second, drift-prone solver translation. A production backend would
  translate the IR to the solver directly; the spike's contribution is the *schema* and the seam.

## 3. Worked example — one obligation, three modalities

Take ADR-0037's self-verified emitter helper:

```
fn jt(base: i64, off: i64 where 0 <= off) -> i64 where base <= result { base + off }
```

**Generation** (`from_function`) produces this VC (verified by `vc::tests::generates_the_jt_obligation_as_ir`):

```
VC {
  hyps: [ Cmp(Le, Int(0), Var("off", Int)) ],                      // 0 <= off
  goal:   Cmp(Le, Var("base", Int),                                // base <= base + off
              Add(Var("base", Int), Var("off", Int))),             //   (result := body `base + off`)
  modality: Universal,
  prov: { origin: "jt", strength: "L1" },
}
```

Now the same VC, routed by modality (the ADR-0039 discharger set):

**(1) Universal → SMT (today).** `discharge_smt` lowers to `verify::discharge`, which asserts
`hyps ∧ ¬goal` ≡ `(0 ≤ off) ∧ ¬(base ≤ base + off)` and gets **unsat** ⇒ **Valid**. This is the path
`ax check selfhost/artex.ax → refine jt: verified` already exercises — now reachable through the IR
(`vc::tests::discharges_jt_valid_through_the_ir`). A refuted obligation (`dec`: `x-1` vs `0 ≤ result`)
carries its witness `x=0` through unchanged.

**(2) Universal → Lean (Promotion).** If the goal were nonlinear/quantified and Z3 returned `Unknown`,
the *same* `VC` value is handed to the Lean backend (a dependent prover): the obligation is unchanged,
only the discharger differs. This is Promotion as ADR-0001 defines it — a shared-VC handoff — but with
the VC now an explicit IR value rather than a Lean term. The `strength` grade said "prove this"; the
dispatch layer (not the grade) picked Lean.

**(3) Existential → ZK-Schema (a Cast).** A *different* obligation shape: "*this runtime value* `v`
satisfies refinement `T`, provable without revealing `v`." That is not a ∀-VC — it is `Existential`,
with the refinement predicate compiled to a circuit over `Field(p)` terms. It does **not** go to SMT
(`discharge_smt` rejects it — `vc::tests::existential_vc_is_rejected_by_the_smt_backend`); it becomes a
**ZK-Schema** discharged at a `Cast` `x as T via zk(s)`: the producer runs the prover and attaches `π`,
the consumer runs `Verify(π, public)`. Note the order/field gap: a `Cmp(Le, …)` over `Field(p)` is not
primitive (GF(p) is unordered) and lowers to a range/bit-decomposition gadget — the lowering itself
owes a soundness obligation ("circuit ⇔ refinement"), which is a *universal* (SMT/Lean) VC, not a ZK
one. Modality round-trips.

## 4. What this spike settled / left open

**Settled:** the IR schema is concrete and tested; generation and discharge are cleanly separable
(`vc.rs` proves it on the real `jt`/`dec` obligations); modality classification routes SMT vs ZK
correctly; the IR has the right headroom (`Not`, `Field`) for backends beyond today's L1.

**Open (follow-ups):** (a) pin the **term-vocabulary map** format (the soundness-critical part);
(b) a real **direct** SMT translation (IR→solver, retiring the IR→`Expr` reuse) and wiring
`verify.rs` to build the IR rather than `Expr` pairs; (c) `Forall`/nonlinear in the promotable tier;
(d) `Field[p]` as a first-class Index domain (joins artex-dxw); (e) `verify.ax` building this shape.
