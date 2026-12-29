---
status: proposed
---

# The native proof tier: the trusted-kernel / checker boundary

> **Changed by [ADR-0257](0257-the-kernel-reaches-leans-strength.md) (2026-12-29):** the kernel is to reach the strength of Lean's logic. `proofck.ax` is far less than this record says.

> **Partially supersedes [ADR-0001](0001-decidable-core-with-external-lean-proof-tier.md) and
> [ADR-0046](0046-the-honest-floor-the-search-stays-native-the-check-can-be-artex.md).** ADR-0001
> exiled every deep obligation to an *external* Lean **Proof tier** reached by **Promotion**;
> ADR-0046 established the role cut (*search* stays native, *check* can be Artex). This ADR takes
> the next step: it folds the *checking* half of the **Proof tier** *into* Artex as a small
> self-hosted kernel, and fixes exactly where the kernel/checker boundary sits and what the
> resulting trusted computing base (TCB) is. ADR-0001's **Core**/**Promotion** semantics are
> unchanged; what changes is that "Promoted to Lean" no longer implies "trusted because it ran in
> Lean" — a Promoted obligation now returns a **proof certificate** that an Artex kernel re-checks.

## Context

Three prior decisions constrain the design and, taken together, point at it:

- **ADR-0001** kept full dependency *out* of Artex's own kernel: the deep **Proof tier** is
  external Lean, reached by **Promotion**, precisely so Artex never becomes a gradual dependent
  theory (the Fire-Triangle / GRIP results). That is still right for *search and proof
  construction* — building a dependent proof is exactly the thing Artex should not try to host.
- **ADR-0039** already made the *obligation* prover-neutral data: a **VC IR** (`VC = Goal(hyps,
  goal, prov)` over `VTerm`/`VPred`, expressed as Artex data in the "IR-as-Artex-data" tradition
  of the bytecode ABI). Promotion targets this IR, not a Lean term. The IR is the seam this ADR
  builds on: if the *obligation* is Artex data, a *proof of* that obligation can be Artex data too.
- **ADR-0046** drew the load-bearing distinction: classify by **role, not component**. The
  expensive *search* (finding a proof, model, witness, or machine code) stays native; the cheap
  *check* — re-verifying the result — is small and can be Artex. It named the pieces (`lia.ax`, an
  LCF-style checker over a certificate, the Schnorr verifier) but left the *check* side as
  follow-ups and did **not** pin the certificate format, the kernel's logic, or the TCB.

What is still missing, and what this ADR decides, is the concrete shape of the *check* half of the
**Proof tier**: what a proof term *is*, what the kernel *is*, where the trust boundary between
the (native, untrusted) searcher and the (Artex, trusted) kernel falls, and — precisely — what
remains in the TCB after the fold. ADR-0046 promised "an Artex proof checker over a certificate";
this ADR specifies it.

There is a working precedent for the *shape* of the answer. `lia.ax` (ADR-0046, artex-6eq) is a
Z3-free decider for the L1 linear-integer fragment: it consumes the ADR-0039 VC IR and returns
`VALID` / `UNKNOWN` / `INVALID` with **no solver and no FFI** — pure list/map arithmetic in Artex,
differential-tested against `src/lia.rs`. `lia.ax` is a *decision procedure* (it re-derives the
verdict itself); the **Proof tier** needs the strictly weaker and strictly smaller thing — a
*proof checker* that only re-*validates* a certificate the native searcher produced. If Artex can
already host a decider for a decidable fragment, it can certainly host a checker for the
undecidable one.

## Decision

**Fold the *checking* half of the Proof tier into Artex as a small, self-hosted, LCF/de-Bruijn
kernel that validates a proof certificate. Leave all *search* (SMT solving, tactic execution,
dependent proof construction) native and untrusted. The seam between them is a defined proof-term
certificate that travels alongside the ADR-0039 VC.**

Concretely:

### 1. The proof-term language is Artex data (`proof.ax`)

A Promoted obligation is discharged by a native searcher that must now emit not just a `Verdict`
but a **certificate**: a checkable proof term over the same VC vocabulary. The term language is a
small LCF-style natural-deduction core with de Bruijn indices for binders (no name capture,
trivial α-equality — the standard trick that keeps a kernel auditable), expressed as Artex data
exactly as `VC` is:

```
// a proof term certifies `hyps ⊢ goal` for a specific VC. de Bruijn: TmVar(0) = innermost hyp.
enum Pf {
  PfAxiom(Str),                        // named external fact (interface — see §TCB)
  PfHyp(i64),                          // de Bruijn index into the hypothesis context
  PfImpI(Pf),                          // ⇒-intro: bind hyp 0, prove the consequent
  PfImpE(Pf, Pf),                      // ⇒-elim (modus ponens)
  PfAndI(Pf, Pf), PfAndE1(Pf), PfAndE2(Pf),
  PfOrI1(VPred, Pf), PfOrI2(VPred, Pf), PfOrE(Pf, Pf, Pf),
  PfAllI(VSort, Pf),                   // ∀-intro over a Core Index sort (eigenvariable, de Bruijn)
  PfAllE(Pf, VTerm),                   // ∀-elim (instantiate)
  PfLia(Dyn),                          // leaf: a linear-arithmetic step, re-checked by lia.ax
  PfRewrite(VTerm, VTerm, Pf),         // congruence over the decidable term theory
}
```

The `Pf*` connective rules are the pure logical skeleton. Arithmetic leaves (`PfLia`) are **not**
re-searched — they are re-*decided* by the existing `lia.ax` decision procedure, which is already
Z3-free and already in the TCB-eligible category (ADR-0046). This is the key economy: the kernel's
own logic is tiny (structural checking of ~12 connective rules), and the one heavy leaf reuses a
decider Artex already trusts. Nonlinear / quantifier-heavy leaves that `lia.ax` returns `UNKNOWN`
for become `PfAxiom` leaves whose justification is discharged by the native prover — see the TCB.

### 2. The kernel is a total, transparent Artex function (`kernel.ax`)

```
// check(ctx, pf) : the proposition pf proves under hypothesis context ctx, or Fail.
fn check(ctx: Dyn, pf: Pf) -> Result[VPred]
// entry: does this certificate discharge exactly this VC?
fn kernel_checks(vc: VC, pf: Pf) -> Bool     // check([], pf) ≡ (hyps ⇒ goal), α-syntactically
```

The kernel *re-derives* the proposition a term proves and compares it to the VC's goal. It never
trusts the searcher's claim; it recomputes. It is total (structural recursion over `Pf`, bounded
by term size — no fixpoint search) and small enough to *audit by reading*. This is the whole point
of an LCF architecture: soundness reduces to "the kernel's inference rules are individually valid,"
a finite, human-checkable claim, independent of however baroque the search that produced the term
was. The kernel is `ghost`-graded / erased at runtime — it runs at check time only, on the
`ax check` path, exactly where `verify.ax` builds the VC IR today.

### 3. The boundary: search native, certificate checked in Artex

| stage | who | trusted? | artifact |
|---|---|---|---|
| VC *generation* (refinement AST → `VC`) | Artex (`verify.ax`, ADR-0039) | **yes** (TCB) | `VC` |
| decidable-fragment *decide* | Artex (`lia.ax`) | **yes** (TCB) | `Verdict` |
| deep *search* (SMT/tactic/dependent proof) | native (Z3, Lean) | **no** — untrusted oracle | `Pf` certificate |
| certificate *check* | Artex (`kernel.ax`) | **yes** (TCB) | `Bool` |

**Promotion (ADR-0001) is unchanged in direction and vocabulary but gains a return path.** It
still hands a prover-neutral obligation *out* to a native backend; but the backend now hands back a
`Pf` over the shared vocabulary, and the obligation is only *discharged* once the Artex kernel
accepts it. "Promoted to Lean" stops meaning "trusted because Lean said so" and starts meaning
"Lean *found* it, Artex *checked* it." This is proof-carrying discipline (Necula) applied to the
**Proof tier**: the big prover is a witness generator, not a member of the TCB.

### 4. The certificate interface pins ADR-0046's open question

ADR-0046 said "certificate formats are the interface … pinning them is the next design step."
This ADR pins it: the interface is the `Pf` term above, over the ADR-0039 `VTerm`/`VPred`
vocabulary, carrying the same provenance map (`VProv`) so a proof term *means the same thing* on
both sides of the boundary. Backend-specific transcripts (a Lean proof export, an LRAT/DRAT trail
from an SMT solver) are **elaborated into `Pf`** by a native, untrusted adapter — an LRAT trail
becomes a chain of `PfLia`/resolution leaves; a Lean `#print`-style term becomes `Pf` connectives.
The adapter can be arbitrarily buggy: if it emits a bad `Pf`, the Artex kernel rejects it. Only the
kernel and the vocabulary map are trusted.

### 5. What is precisely the TCB

After this fold, the trusted computing base for a *verified* Artex program is:

1. **The Artex kernel** `kernel.ax` (the ~12 LCF inference rules + de Bruijn machinery).
2. **`lia.ax`**, the arithmetic leaf decider (already differential-tested vs `src/lia.rs`).
3. **The VC generator** `verify.ax` — a wrong VC proves the wrong theorem regardless of the
   kernel (this is ADR-0039's "vocabulary drift is a soundness hole," now the *dominant* TCB risk).
4. **The provenance / term-vocabulary map** — the guarantee that a `VTerm` means in the kernel
   what it meant in the Core.
5. **The substrate that runs `kernel.ax`**: the self-hosted evaluator / VM (`eval.ax` / `vm.ax`)
   or the native codegen path, plus LLVM/clang + `runtime.c` + hardware (the hard floor, ADR-0036).

Explicitly **outside** the TCB: Z3, cvc5, Lean, `lean --omega`, tactic engines, SNARK/STARK
provers, the LRAT/Lean→`Pf` adapters. They may be replaced, upgraded, or found buggy without
affecting soundness, provided the kernel keeps rejecting bad certificates. This is the concrete
realization of ADR-0046's "the big search engines become untrusted oracles."

### 6. What stays external and untrusted vs. what is genuinely gone

ADR-0001's *external* **Proof tier** does not disappear — dependent proof *construction* stays
Lean's job, and the Fire-Triangle / GRIP reasoning for *not* making Artex's kernel a gradual
dependent theory is untouched (the kernel here is a **checker over first-order VC-IR terms**, not a
dependent type theory — it never introduces the gradual-dependent unsoundness ADR-0001 avoided).
What changes is the *trust relationship*: Lean moves from "the tier we trust" to "the searcher we
check." The **Proof tier** is now split cleanly along ADR-0046's role cut — its *search* half stays
external and native; its *check* half is Artex and in the TCB.

## Consequences

- **The TCB shrinks and self-hosts.** Trust moves off Z3/Lean/provers and onto a small auditable
  Artex kernel + `lia.ax` + the VC generator. This is a real, honest extension of the self-hosting
  story past "the compiler" — Artex now checks its own proofs, not merely compiles itself
  (ARCHITECTURE.md §3's `verify — self-applied` row advances from "one L1 obligation about itself,"
  ADR-0037, toward "checks the certificates of its own deep obligations").
- **Novel checker-target for the deep tier.** ADR-0037 verified *one L1 refinement about the
  compiler* via the native Z3 rung. With a self-hosted kernel, a Promoted obligation about the
  compiler could be checked *by Artex*, closing the loop the honest way.
- **Two seams remain (ADR-0039 §3), now sharpened.** The *SMT-hard-but-promotable* tier gets
  `Pf` certificates and the Artex kernel. The *deep coherence-defect* tier (pentagon / associahedron-diameter,
  higher-order) may have no faithful first-order `Pf` encoding; those obligations keep a Lean-native
  channel and are, honestly, checked *by Lean* until the kernel's logic grows to cover them. The VC
  IR's channel flag now also selects **"kernel-checkable" vs "Lean-trusted-leaf."**
- **`PfAxiom` is the escape hatch and the honesty valve.** Any step the Artex kernel cannot
  reconstruct (a nonlinear fact, a Lean lemma) enters as a named `PfAxiom` whose truth is *asserted*
  by a native backend. Every `PfAxiom` in a proof is a *named, auditable* residual trust
  dependency — the kernel can *report* the axiom set of a discharged obligation, making the residual
  native trust surface explicit rather than hidden. Zero axioms = fully Artex-checked; a nonempty
  axiom set = a precise ledger of what still rides Z3/Lean.
- **Grade still selects strength; dispatch selects the backend (ADR-0039 §4).** Unchanged: a
  verification **Grade** says *how much must be proved*; whether that proof is kernel-checked or
  Lean-trusted is a dispatch/build concern that never leaks into a type.
- **Aligned with the whole project's split.** The *logic* (the kernel) self-hosts; the *substrate*
  (the search) stays native — the same host-owns-the-native-substrate discipline as codegen
  (ARCHITECTURE.md §4) and VC discharge (ADR-0039).

## Open questions / Frontier

- **Kernel logic coverage.** The `Pf` connectives above are first-order + a linear-arithmetic leaf.
  Which real Promoted obligations fall inside this fragment, and which are irreducibly `PfAxiom`
  leaves? The pentagon/associahedron coherence goals are the stress test — likely the first genuine
  `PfAxiom` residents. Measuring the *axiom footprint* of the real obligation corpus is the first
  spike.
- **Certificate size and generation cost.** LCF proof terms can be large (an SMT proof can be
  megabytes). Does the native searcher emit `Pf` cheaply, and does the Artex kernel check it in
  acceptable time on the `.ax` VM (which still lacks the loop/TCO maturity of artex-xnd.1)? The
  `lia.ax` precedent is encouraging but small.
- **Adapter fidelity vs. TCB purity.** The LRAT→`Pf` and Lean→`Pf` adapters are untrusted by
  design, but a *systematically* wrong adapter that happens to emit kernel-accepted-but-wrong terms
  would be a soundness hole *through* the vocabulary map, not the kernel. Is the vocabulary map
  strong enough to make that impossible, or only unlikely? (This is ADR-0039's "vocabulary drift"
  risk, now the load-bearing one.)
- **Bootstrapping the kernel's own trust.** The kernel runs on `eval.ax` / `vm.ax` / codegen, all
  in the TCB. Should the kernel carry an ADR-0037-style *self-applied* refinement (e.g. "checking
  is monotone in the context"), and can the kernel eventually check *that*? A kernel checking a
  proof about itself is the honest fixpoint of this ADR — and the point where the self-host gate
  (ADR-0033) and the verification gate would merge.
- **Where does `lia.ax` sit — decider or leaf?** Treating `PfLia` as a trusted decider leaf keeps
  the kernel tiny but puts Fourier–Motzkin in the TCB. The alternative — have `lia.ax` *emit* a
  Farkas-certificate `Pf` sub-proof the connective kernel checks — shrinks the trusted core further
  but grows the term language. This is the sharpest knob on the kernel/checker boundary itself.
- **Relationship to the ZK existential discharger (ADR-0040).** ZK verification is *already* an
  Artex-checkable certificate at a **Cast** (an existential, per-instance). Is the `Pf` kernel (a
  universal, compile-time certificate) the same machinery at a different modality, or a genuinely
  separate checker? Unifying them under one "certificate the Artex kernel checks" story is the
  long-horizon consolidation.
