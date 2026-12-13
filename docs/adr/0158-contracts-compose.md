<!-- fable-5.2 · 2026-12-12 · context: after ADR-0155 made verdicts trustworthy, the next gap
     was that `ax verify` proved each function alone and never used what it had proved.
     This ADR records the modular (contract-based) rule the fix lane implemented on the
     built-in linear-arithmetic floor. Proposed until the owner signs it. -->

# ADR-0158: Contracts compose — a proved postcondition is an assumption at its call sites

- Status: accepted (owner, 2026-12-12) — implemented
- Date: 2026-12-12
- Refines: ADR-0155 (verdicts; closes its open "Composition" item), ADR-0125 (the obligation
  on the binder), ADR-0091/0094/0096 (native verify)
- Serves: VISION §2.5 (proof is first-class, from spec to code)

## Context

`ax verify` checked each function's `where` refinements in isolation. The result of a call
was an unconstrained value, so `inc(inc(x))` could not be proved from `inc`'s own contract,
recursion was never proved, a `!=` guard made a path unprovable, and `==` goals and `len`
were outside the fragment. Proofs that cannot build on each other do not scale past one
function.

## Decision

In the verify tier only:

1. **Calls assume the contract.** At a call to a function with a postcondition in the
   fragment, the result is a fresh symbol and the postcondition is assumed at the actual
   arguments — provided every precondition of the callee proves on the current path.
   Otherwise the result is unconstrained and the report says why. No assumption is made
   when the call sits under a `with` handler body (the handler may supply the value) or
   when a local binding shadows the function's name. Let-bound results and `if` guards
   carry the fact along the path.
2. **Taint.** A postcondition is *good* if it is proved and leans only on good contracts
   (a greatest fixpoint, so a recursive family that proves its posts by assuming them stays
   good). A verdict that leans on a contract that is not good prints
   `PROVED modulo the postcondition of f (REFUTED|UNDECIDED)`; it is never plain PROVED and
   is not counted as proved. A refutation that leans on such a contract is UNDECIDED. An
   obligation that proves with every contract hypothesis removed stays plain PROVED.
3. **Recursion is partial correctness.** An obligation proved by assuming its own recursive
   family's postcondition prints `PROVED (assuming termination …)`. There is no termination
   argument yet.
4. **Solver.** `!=` and `or` hypotheses are case-split (capped at 16); non-linear or
   over-cap hypotheses are dropped, which is sound and forbids a refutation. The negated
   goal is split the same way, so `==`, `&&` and `||` goals decide.
5. **`len`.** `len(x)` is a non-negative variable, consistently on both sides of a call.
   Because `push` grows a list in place, hypotheses bounding a length from above are
   dropped and a length is never used for a refutation.
6. **What PROVED means.** The report states once that proofs are over unbounded integers
   and mean "holds whenever the function returns normally"; integer overflow traps at run
   time (ADR-0154 F1).

No verdict on the tour or examples changed. Verify times are unchanged.

## Open

- The Z3 path matches by reading only; Z3 is not installed where this was built.
- Calls through closures and function values carry no contract.
- ~~Loop invariants checked at `ax check` do not assume contracts.~~ Closed by ADR-0161: an
  invariant that needs a callee contract is accepted on the contract walk and gets its own
  `loopinv` verdict line with the taint.
- ~~A literal list's length is not known.~~ Closed by ADR-0161 (a literal argument's length is
  exact; a let-bound literal gives a lower bound).
- ~~Termination: a decreasing `where` measure is the next obligation.~~ Closed by ADR-0161
  (`decreases e`; a proved measure drops the "assuming termination" label for self-recursion).
- A postcondition that does not mention `result` escaped contract stripping (found and fixed by
  ADR-0161: assumed facts now carry their dependency label).
- Found 2026-12-13 by the first application (`apps/ledger`) and fixed by the verify-walk lane
  (ADR-0164, "the replay check and the fuzz gate"): the walk that builds obligations lost path
  information, so correct code was REFUTED — a branch condition written with `&&`/`||`/`!` or
  bound to a Bool `let` was no hypothesis; a branch that never returns (a `-> Never` Failure
  op, `panic`) was read as a value; a match arm did not know the earlier arms failed; a `let`
  bound to an `if` was unconstrained. §1's "Let-bound results and `if` guards carry the fact
  along the path" now holds for every condition shape the walk can state; a condition it cannot
  state marks the path lossy (no refutation, OUTSIDE PROFILE), and every REFUTED postcondition
  over `i64` parameters is replayed by running the function on the counterexample.
- §6 refined: PROVED is vacuous on a path that ends in `panic`, `exit`, `assert(false, ..)`, a
  `-> Never` operation, or a call to a `-> Never` function whose body provably never returns (a
  `-> Never` function that can return is not trusted — `ax check` does not yet refuse one).

## Where this points

The verifier is now a contract table and a walk that assumes and taints. The next step
toward specs and proofs written in the language is to make a contract a first-class
declaration — a `spec`/`lemma` whose body is the proof (calls to other lemmas and an
`ensures`), checked by this walk and usable by callers under the same taint rule. That
needs two things the language lacks: a declared pure/ghost marker for functions, so
soundness stops resting on heuristics about what a call may do, and an immutability or
ownership fact for collections, so length reasoning can keep upper bounds. This is a
design for the owner to rule on, not something this ADR decides.

## Owner direction (2026-12-12)

Accepted. Termination (`decreases`), loop invariants on the contract walk, and literal list
lengths ride with proof authoring (ADR-0161). Contracts on function types wait. The Z3 path
needs Z3 installed to be tested.
