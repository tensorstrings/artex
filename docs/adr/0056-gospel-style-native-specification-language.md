---
status: proposed
---

# A GOSPEL-style native specification surface — contracts on functions, interfaces, and effect-row Operations

**Status: Proposed**

Artex adopts a **native contract surface** — `requires` / `ensures` / `modifies` clauses and
`invariant`s — modeled on **GOSPEL** (the OCaml behavioural specification language) and discharged in
the **Cameleer** style (GOSPEL contracts → Why3 VCs). The surface is *not* a separate spec file or
annotation dialect: a contract is sugar over the same refinement predicates the **Core** already
carries (`where`, ADR-0007), it lowers to obligations on the **prover-agnostic VC IR** (ADR-0039),
and — the load-bearing decision — it attaches **not only to functions and interfaces but to
individual Operations in the unified Effect row** (ADR-0003/0008), so an Operation can declare
refinement pre/post that every **Handler** must satisfy and every perform-site may assume.

## Context

Artex already has the two halves of a contract system but has never joined them:

- **Refinements on values.** ADR-0007's `x: T where p` (sugar for `{v: T | p}`) and the return-position
  `-> T where q` give function pre/postconditions in everything but name. ADR-0001's **Core** checks
  these decidably (SMT), and ADR-0039 lowered them to a neutral **VC IR** (`VC = Goal(hyps, goal,
  prov)`), with **Promotion** to the **Proof tier** for what SMT can't reach.
- **The Effect row.** ADR-0003 unifies value/error/capability into one scoped-label row; ADR-0008 makes
  the labels **Operation**s (`op(args) -> Ret`), each carrying a **Continuation multiplicity** grade.

What is missing is a *behavioural* specification vocabulary that (a) reads like a contract rather than a
refinement buried in a type, (b) covers **frame conditions** (what a call *modifies* — GOSPEL's
`modifies`, absent from bare refinements), (c) attaches to an **Operation** so the row itself carries a
pre/post per effect primitive, and (d) states data-structure **invariant**s once, on an interface, so
every implementation owes them.

GOSPEL is the right model: it is a *lightweight, decidable-leaning* behavioural spec language (pure
logical `requires`/`ensures`, `modifies`, `raises`, type invariants, `pure` functions, `ghost`
parameters) that Cameleer discharges through Why3's neutral VC layer to many provers — exactly the
architecture ADR-0039 already committed to. It is the F*-aligned refinement pre/post work of
**artex-apl** given a *concrete named surface* and extended down onto the row.

This ADR fixes that surface and its lowering. It does **not** invent new logic: every clause is a view
over refinements + the VC IR + the effect row.

## Decision

### 1. One clause vocabulary, sugar over refinements

A `spec { … }` block (or inline clauses) attaches to a function, an interface member, or an Operation:

```
fn withdraw(acct: Account, amt: i64) -> i64 <Ledger>
  requires amt > 0
  requires amt <= acct.balance
  ensures  result == old(acct.balance) - amt
  modifies acct.balance
```

- **`requires p`** — a precondition. Desugars into a refinement on the (conjoined) argument binding: an
  obligation on the *caller*, an assumption for the *callee*. Multiple `requires` conjoin.
- **`ensures q`** — a postcondition. `result` names the return (as in ADR-0007); `old(e)` names the
  pre-state value of `e` (see frame story below). An assumption for the caller, an obligation on the
  callee.
- **`modifies l, …`** — the **frame condition**: the *only* locations a call may mutate. Everything not
  named is implicitly framed as unchanged (`ensures old(x) == x` for all `x ∉ modifies`). This is the
  one clause with no existing refinement encoding; §3 gives its semantics.
- **`invariant p`** — attached to a `type`/`struct`/interface, a predicate that holds at every public
  **Boundary**: assumed on entry to each member, re-proved on exit. Desugars to an implicit
  `requires`+`ensures` pair injected into every member's spec.
- **`pure`** and **`ghost`** carry the GOSPEL meaning already native to Artex: a `pure fn` may appear in
  specs (it is admissible in the VC term vocabulary); a `ghost` binding (ADR-0008's `gr[0]`) is
  spec-only and erases. No new keywords — these reuse the grade lattice.

`requires`/`ensures`/`modifies` are therefore **surface sugar**, not a second checker. `where` remains
the terse in-type form; `spec { }` is the readable, multi-clause, frame-carrying form for functions,
interface members, and Operations. They lower to the *same* VC IR.

### 2. Contracts on Operations in the Effect row (the load-bearing part)

An Operation declaration (ADR-0008) may carry a spec:

```
effect Ledger {
  withdraw(acct: Account, amt: i64) -> i64
    requires amt > 0 && amt <= acct.balance      // precondition on the perform-site
    ensures  result == amt                        // postcondition the Handler must establish
    modifies acct.balance
}
```

This creates a **two-sided obligation**, the effectful analogue of a function contract:

- **Perform-site (caller of `op`)** — owes the Operation's `requires` as a VC, and may **assume** its
  `ensures` about the resumed value. The precondition is checked wherever the row demands the label.
- **Handler-site (the interpreter)** — may **assume** `requires`, and **must prove** `ensures` holds of
  the value it passes to the **Resumption** (and that it modified nothing outside `modifies`). This
  slots directly into the handler-conformance check ADR-0008 already runs (resume-count ≤ ceiling);
  the contract adds a refinement obligation on the resumed value.

Because the row is labelled by Operations, each label carries at most one spec — the contract is
single-valued exactly as multiplicity is. A **row alias** (`type Parse = <peek, fail, choice>`) inherits
its members' contracts unchanged. This is precisely the F*-aligned pre/post-on-Operations that
**artex-apl** asked for; see §6.

**Multiplicity interacts with the postcondition.** The Operation's Continuation multiplicity scopes what
`ensures` means:

- `gr[1]` (ordinary) — `ensures` is proved once, of the single resumed value.
- `gr[0]` (a **Failure** — never resumes) — there is no resumed value, so an `ensures` on `result` is
  ill-formed; only a `requires` (the precondition to raising) is admissible. This mirrors GOSPEL's
  `raises`: the error surface (the row filtered to multiplicity 0, ADR-0003) carries preconditions, not
  postconditions.
- `gr[*]` (multi-shot / PPL) — `ensures` must hold of **every** resumed value (a ∀ over invocations),
  since the Handler may resume many times. This is a genuine strengthening the VC IR expresses with a
  `PForall` over the resumption.

### 3. The frame / heap story (`modifies` and `old`)

Bare refinements are pure; `modifies` and `old(e)` need a heap model. We take the *lightweight* GOSPEL
road, not full separation logic:

- **`old(e)`** snapshots `e`'s pre-state value. It lowers to an extra VC variable `e_old : VSort` bound
  in the goal's hypotheses (`hyps` in `VC = Goal(hyps, goal, prov)`, ADR-0039) — no new IR construct,
  just an additional term the postcondition may reference.
- **`modifies l, …`** lowers to an **implicit conjunction of frame equalities** `⋀_{x ∉ modifies}
  x_post == x_old` added to the callee's proof obligations and to the caller's assumptions. A location
  reached only through a `lin`/`aff` **Grade** (ADR-0002) is *already* uniquely owned, so its frame is
  the grade theorem — no heap reasoning needed. Frame for shared/aliased state is the honest hard case
  and is scoped to the region model (open question Q2).
- The IR gap is deliberately small: the VC IR (ADR-0039) gains **only** `old`-variables and frame
  equalities, both expressible in the existing `VTerm`/`VPred` grammar. No separation-logic connective
  enters the **Core** — heavy heap reasoning **Promotes** to the **Proof tier** (ADR-0001), the same
  discipline used everywhere else.

### 4. Lowering to the VC IR

A contract compiles to a *set* of `VC` values on the ADR-0039 IR, one per proof obligation, each tagged
with **provenance** (`VProv(span, originating-clause, strength-grade)`):

| Surface clause | Obligation owner | VC shape |
|---|---|---|
| `requires p` (fn/op) | caller / perform-site | `Goal(context, ⟦p⟧, prov)` |
| `ensures q` (fn/op) | callee / Handler | `Goal(pre ∧ frame, ⟦q⟧, prov)` |
| `modifies l` | callee / Handler | `Goal(pre, ⋀_{x∉l} x_post==x_old, prov)` |
| `invariant i` | every member | injected `requires i` + `ensures i` |
| `ensures q`, `gr[*]` op | Handler | `PForall(k, …, ⟦q⟧[result:=resume_k])` |

Discharge is unchanged: SMT by default, **Promotion** to Lean for what it can't reach, ZK at a **Cast**
for instance obligations (ADR-0039/0040). The **Grade** still selects proof *strength*; the backend
never leaks into the type. VC *generation* for contracts is pure logic over the AST, so it self-hosts in
the planned `verify.ax` alongside refinement generation (ADR-0039 §verify.ax) — a contract is just more
input to the same generator.

### 5. Interfaces and behavioural subtyping

An `interface` member declares a contract its implementations owe. Conformance follows the standard
Liskov variance, checked as VCs:

- an implementation's `requires` may be **weaker** (`impl.pre` implied by `iface.pre`);
- its `ensures` and `invariant` must be **stronger** (`impl.post ⇒ iface.post`);
- its `modifies` must be a **subset** of the interface's.

These are three more `Goal`s on the VC IR, discharged at the implementation site. Interface invariants
are the natural home for GOSPEL-style type invariants (a `RingBuffer` whose `head < capacity` always).

### 6. Relationship to artex-apl (F*-aligned refinement pre/post on Operations)

**This ADR subsumes and concretizes artex-apl.** artex-apl asked for F*-style refinement pre/post on
effect-row Operations; that is exactly §2, now given (a) a named GOSPEL surface, (b) a frame clause F*
folds into its `ST`/`STATE` effect but which we make explicit, and (c) a lowering that is a strict
extension of ADR-0039 rather than a new logic. Where F\* would use a Dijkstra monad / WP-calculus to
compose Operation specs through the effect, Artex instead **composes them through the Handler
conformance check** (ADR-0008): the two-sided obligation *is* the WP transformer, discharged pointwise
on the VC IR. artex-apl should be closed as **realized by ADR-0056**, with its remaining substance
(effect-indexed WP composition) reopened only if the pointwise scheme proves too weak (Q3).

## Consequences

- **Contract and code are one artifact** — extending ADR-0041's "spec collapses into the type" from
  smart contracts to the whole language: the `where`/`spec` *is* the proved property, the row *is* the
  effect frame, the grade *is* the resource discipline. Contracts are exportable as GOSPEL/Cameleer or
  Move-Prover specs precisely because they already live on the neutral VC IR.
- **The Effect row gains behavioural meaning.** An Operation is no longer just a typed hole; it is a
  contract every Handler must honor — reentrancy-, protocol-, and defect-bound properties become
  Operation postconditions (ties into ADR-0003's temporal `(Φμ,Φν)` note and ADR-0041's reentrancy row).
- **Opt-in, gradual, zero-tax.** A function/Operation with no clauses owes nothing (ADR-0001: unverified
  code runs). Adding one clause adds one VC. Nothing here is mandatory.
- **Small, bounded IR growth.** Only `old`-variables and frame equalities enter the VC IR; no
  separation-logic connective enters the Core. Heavy heap/aliasing reasoning Promotes.
- **Trade accepted (from ADR-0003).** There is still no syntactically distinct error channel; a
  `gr[0]` Operation's precondition *is* the GOSPEL `raises` contract, read off the multiplicity-0 slice.
- **New checker surface.** Handler conformance (ADR-0008) must additionally discharge Operation
  `ensures`/`modifies` VCs; interface conformance must discharge the variance VCs. Both reuse the
  existing generate-then-discharge pipeline.

## Open questions

- **Q1 — `old`/mutation model.** Artex's mutation and aliasing model is not fully pinned. `modifies`
  presupposes identifiable, comparable locations; how `old` interacts with graded ownership,
  reassignment, and interior mutability needs the region/heap ADR before this is fully sound. The
  `lin`/`aff` path is clear; shared state is not.
- **Q2 — Framing shared state without separation logic.** The lightweight frame equalities work for
  owned locations; genuinely shared/aliased heap may force either a Promotion to separation logic in the
  Proof tier or a heavier native footprint. How far the lightweight road goes is unproven.
- **Q3 — Pointwise vs WP composition on the row.** Composing Operation specs pointwise through Handler
  conformance may be weaker than F*'s Dijkstra-monad WP composition for deeply effectful code (e.g.
  specs that must thread state across many performs). If so, reopen artex-apl's WP-composition substance.
- **Q4 — `pure` admissibility fixpoint.** Which Artex functions are admissible in spec position
  (`pure`, total, terminating) needs a precise, decidable rule so specs cannot smuggle divergence/effects
  into the VC term vocabulary.
- **Q5 — Multi-shot postconditions in practice.** The ∀-over-resumptions reading of `ensures` on a
  `gr[*]` Operation is sound but may be hard for SMT; whether PPL/backtracking Operations get useful
  contracts, or need Promotion by default, is untested.
