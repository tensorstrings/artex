<!-- fable-5.2 · 2026-12-12 · context: VISION §2.5 (proof is first-class, from spec to code).
     ADR-0158 made contracts compose; this ADR is the first step of writing proofs in the
     language. Design agreed with the owner in session; implementation follows. -->

# ADR-0161: Proof authoring in `.ax` — `pure fn`, `lemma`, `assert`, `decreases`

- Status: accepted (owner, 2026-12-12) — not yet implemented
- Date: 2026-12-12
- Refines: ADR-0158 (contracts compose), ADR-0155 (verdicts), ADR-0125 (the obligation on the binder)
- Serves: VISION §2.5

## Context

A user can state `where` contracts and `ax verify` discharges them, but there is no way to
write a proof step, a reusable lemma, or an inductive argument. Whatever the solver cannot see
in one step stays UNDECIDED with no recourse. ADR-0158 named the two missing foundations: a
declared pure marker, and termination.

## Decision

1. **`pure fn`.** A marker enforced by `ax check`: no effect operations, no I/O builtins, no
   mutation of arguments (`push`/`insert`/`set` on a parameter or anything reachable from one),
   and calls only to pure functions and pure builtins. Only pure functions may appear inside a
   `where` predicate or a lemma statement.
2. **`lemma name(params where pre) where post { body }`.** A ghost function: checked, then
   erased; it emits no code on either tier and cannot be called for a value. Its body is the
   proof — calls to other lemmas, `assert` steps, and case splits by `if`/`match`. A lemma is
   verified by the ADR-0158 walk like any postcondition.
3. **Induction and `decreases`.** A lemma or function may carry `decreases e`. At each
   recursive call the verifier proves the measure is non-negative and strictly smaller. A
   recursive lemma must carry one; without it the lemma is refused, since an unfounded
   self-call proves anything. With a proved measure, the "assuming termination" label of
   ADR-0158 is dropped for that function.
4. **Use.** A call to a lemma inside a function or lemma body checks the lemma's preconditions
   at that point and adds its postcondition to the known facts from there on, under the
   ADR-0158 taint rule: a fact from a lemma that is not itself proved yields
   `PROVED modulo …`, never plain PROVED.
5. **`assert p`.** A static proof step: `ax verify` gives it a verdict like any obligation,
   and it is a known fact afterwards. It is erased at run time; it is not a run-time check.
6. **Riding along (from ADR-0158's open list).** Loop invariants move onto the contract walk
   so they can assume callee contracts; a literal list's length is known.

## Scope limit

Linear integer arithmetic on the built-in floor, plus whatever Z3 discharges. No quantifiers
and no reasoning about collection contents in this step.

## Deferred

- **`spec fn`** — a pure function used only in contracts, so a specification can name a
  concept (`sorted(xs)`). It needs the solver to unfold definitions.
- Quantifiers and collection contents, which need `spec fn` and an immutability or ownership
  fact for collections.
- Contracts on function types.
