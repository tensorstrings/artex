# ADR-0195: Implement a Specification by a Proved Program

- Status: **proposed** (step A implemented; the owner has not confirmed it)
- Date: 2026-12-25
- Refines: ADR-0161 (`spec fn`, lemmas), ADR-0155 (what `check` and `verify` each decide), ADR-0158

## Context

A `spec fn` says clearly what a function computes and is erased, so a program that needs the value
must call a separate fast function. A lemma can prove the two equal, but nothing uses that proof: the
caller names the fast function, and its contracts have to be stated about the fast function too.

Univalence promises that equal things may be swapped. For first-order integer functions a proved
equation on a stated domain is enough, without any new type theory.

## Decision

```
implement SPEC by FN [when CONDITION] using LEMMA
carry LEMMA to FN using LEMMA as NEW_NAME
```

Both words are contextual: a declaration only at declaration position and before a name.

**`implement`** makes the `spec fn` callable at run time. A call runs `FN` inside `CONDITION`. Outside
it, the program dies with `panic: contract violation: ...`, the arguments, and the position of the
`when`. The verifier keeps reasoning about the specification.

The parser adds one ordinary function under the specification's name, `if CONDITION { FN(..) } else
{ panic(..) }`, to the table both tiers read. The checker's view of the table puts the specification
back. Neither tier has code of its own for this, so they agree by construction.

**What is checked.** Without a solver, next to the ADR-0161 rules:

1. the names exist, `SPEC` is a `spec fn`, and `FN` is a `pure fn`;
2. the signatures are equal, over `i64` and `Bool`;
3. the lemma's statement is exactly `SPEC(x, ..) == FN(x, ..)`, or the reverse, over all its
   parameters;
4. `CONDITION` only compares `i64` parameters and literals, so testing it cannot fail;
5. a specification has one implementation;
6. `FN` does not reach `SPEC` through run-time calls, other `implement` declarations included.

With the solver:

7. the lemma is PROVED natively with checked certificates, and rests on nothing unproved;
8. `SPEC` and `FN` are both proved to terminate;
9. `CONDITION` implies the lemma's precondition and the `where` of `FN`.

**Where the proof is enforced: in the front end**, so `check`, `build`, `run`, `test`, `emit`,
`interp-run`, `interp-test` and the REPL all refuse an unproved `implement`. In general `ax check` does
not discharge contracts (ADR-0155), because an unproved contract changes no behaviour. An `implement`
chooses which program runs, so there the proof is part of whether the program is valid. Loop
invariants are already discharged by `check`. Only units with an `implement` pay, and only for the
part of the unit the three names reach.

Z3 does not count: its verdict carries no certificate, and whether a program builds may not depend on
an installed tool. `ax verify` does not stop at an unproved `implement`. It prints a line for each one
and exits 1, so the rest of the report is there to repair the proof with.

When the lemma is not proved, both functions are run on small inputs. A disagreement is reported in
place of UNDECIDED: "`pages(10)` is 1, but `pages_fast(10)` is 2".

**`carry`** restates a theorem about `SPEC` as one about `FN`. It adds the equation's precondition for
each application, and proves the result by calling the equation and then the theorem. The generated
lemma is an ordinary one, so the generator is not trusted.

## Soundness

- Inside `CONDITION`, (9) gives the lemma's precondition, (7) gives `FN(x) = SPEC(x)` over the
  unbounded integers, and a run that returns agrees with that model because arithmetic is exact or
  traps (ADR-0154). So a returned value is the specification's value, and contracts proved about the
  specification hold of the running program.
- Outside it nothing is returned.
- (6) and (8) rule out an implementation that calls itself through its own specification. Without (6)
  the true lemma `spec1(x) == impl1(x)`, with `impl1` calling `spec1`, would give an endless loop.
- `FN` may still overflow and trap, or run out of stack. No earlier behaviour is lost, because the
  specification could not be called before.

This argument is not machine-checked. The parser's wrapper and rules 1 to 6 are trusted.

## Consequences

- The death names the declaration, not the call. The position of the call would need a hidden
  argument or a rewrite of every call site.
- What the solver cannot prove cannot be used. A `where` on `FN` adds case splits to every unfolding
  and can put a proof out of reach. The `when` already guards the call, so leave it off.
- `Bool` parameters are accepted, but the native solver does not split on one: a pair that branches on
  a `Bool` parameter is proved by Z3 only, so it is refused today.
- The REPL has the same gate, but it takes no line that begins with `pure`, `spec`, `lemma` or
  `implement`; that is older than this ADR.
- `emit-lib`, `emit-gc` and `emit-applib` check nothing, as before.

## Deferred

- **Replacing a function that already runs** (step B). It needs a proof that `FN` cannot trap where
  the original did not.
- **Range proofs**, which step B depends on.
- Proving `CONDITION` at each call site instead of testing it.
- `implement` and `carry` lines in the JSON receipt and in `ax doc`.
