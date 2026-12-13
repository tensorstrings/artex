<!-- fable-5.2 · 2026-12-12 · context: VISION §2.5 (proof is first-class, from spec to code).
     ADR-0158 made contracts compose; this ADR is the first step of writing proofs in the
     language. Design agreed with the owner in session; implementation follows. -->

# ADR-0161: Proof authoring in `.ax` — `pure fn`, `lemma`, `assert`, `decreases`

- Status: accepted (owner, 2026-12-12) — implemented in the working tree (2026-12-13, see Implemented)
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

## Implemented (2026-12-13)

### Syntax chosen

All four words are **contextual**: keywords in one position only, so `fn pure(..)`,
`let lemma = ..`, `let decreases = ..` and the run-time `assert(cond, msg)` builtin keep working
(checked across the compiler, `lib/std`, the tests, the tour and the examples — the only
existing uses were the runtime `assert(..)` call and identifiers named `pure`).

- `pure fn name(..) -> T ..` (also `pub pure fn`): `pure` directly before `fn` at declaration
  position. Recorded as the sparse `@pure:name` key.
- `lemma name(params where pre) where post decreases e { body }`: `lemma` at declaration
  position followed by a name and `(`. No `->`; the postcondition speaks over the parameters.
- `decreases e`: the last header clause, after any `-> T where ..` / `performs ..`, directly
  before `{` — on a fn or a lemma. One integer expression over the parameters.
- `assert p`: a statement. `assert` followed by anything but `(` starts a proof step; `assert (`
  is the run-time builtin unless the matching `)` is followed by a binary operator
  (`assert (a + b) / 2 <= b`). A tail `assert` gives the block the unit value `0`, like `var`.
- A lemma call is a call in **statement position**: on its own line, as the tail of a lemma body,
  or as the tail of an `if`/`match` arm in statement position (`if n > 0 { steps(n - 1, a) }`).

`ax fmt` formats the new forms through its token rules (idempotent; `fmt --verify` clean on every
changed file); `ax doc` lists fns only (lemmas are not listed); `ax spec` renders a lemma's
pre/post like a fn's; the LSP publishes `AX0034` diagnostics like any other.

### What landed

1. **`pure fn`** (check tier, `verify.ax::proof_err_ft`, run by the resolver gate after the
   unbound-callee scan; new code `AX0034`, with an `ax explain` paragraph). A pure body may not
   perform an operation or install a handler, call an I/O / process / clock / raw-memory
   builtin (anything outside eval.ax's pure `is_builtin` set), call a function value, or call a
   fn not declared `pure fn` (a loop helper is checked as part of its fn). Mutation (`push`,
   `set`, `insert`) is allowed only on a **fresh local**: a `let` bound to `list()`, `dict()`,
   `dict_copy(..)`, a literal, or an alias of one. The same walk (no mutation, no lemma) checks
   every `where` / `decreases` predicate, every `assert` predicate and every lemma argument, and
   a lemma body (no mutation at all).
2. **`assert p`**: its own verdict line (`assert f: `p` at L:C — ...`), counted with the other
   obligations under the ADR-0155 exit policy (a REFUTED assert fails the run); afterwards `p` is
   a fact on the path. Erased from every codegen body by the parser, so neither tier runs it;
   `ax check` type-checks it (a non-Bool predicate is `AX0005`) and requires the pure fragment.
3. **`lemma`**: parsed under the `@lemma:<name>` key (an `@` key — no codegen pass on either tier
   visits those); verified like a postcondition (`lemma L: `post` — ...` lines and a
   `lemma N/M lemma(s) proved` count); a statement call checks the lemma's preconditions (an
   ordinary call-site line) and, only if they are proved, adds the postcondition at the actual
   arguments, under the ADR-0158 taint (`PROVED [native] modulo the lemma `L` (REFUTED)`).
4. **`decreases e`**: at each direct self-call the verifier proves `e[args] < e` and `0 <= e`
   (one `decreases f: `e` at the call L:C — ...` line per site). For a fn with a proved measure
   the "assuming termination" label goes. A self-recursive lemma without `decreases` is an
   `AX0034` check error; with an unproved measure it is never established. **Mutual recursion:**
   lemmas may not be mutually recursive (`AX0034`, refused rather than half-supported); a
   mutually recursive fn family keeps its label even with measures (only self-calls are
   measured).
5. **Riding along.** Loop invariants: an invariant that does not prove from the loop's
   arithmetic is retried at check time with callee contracts assumed (the contract walk); verify
   prints such an invariant on its own `loopinv` line with the taint. A **list literal's length**
   is known: a literal argument has exactly its length, a let-bound literal gives `len >= n`
   (lists only grow). Verification_11's call is REFUTED now (it was UNDECIDED).
6. **Solver** (`lia.ax`): after the two existing attempts fail on a VC with non-linear
   hypotheses, it retries with only the non-linear hypotheses that share a variable with the
   goal, then with none. Weaker VCs, so VALID stays sound; it gives a goal the lowering budget
   that an `assert` chain's earlier facts had used up.
7. **Report / oracle.** Taints can now name an assert, a lemma, a termination measure, or "the
   contract of `f` as used in ghost code". `ax verify --oracle` prints the assert, lemma and
   decreases VCs (the same VC objects the report decides). Dependency labels contain `:`, so the
   SMT side now quotes such symbols `|..|` (all other queries are byte-identical).

### Soundness arguments

- **Erasure.** Ghost code is removed by the parser (`ghost_pass`, at the end of every
  `parse_defs` run whose tokens contain a ghost form), so every pipeline that builds a table —
  native emit, lib emit, the interpreter, `ax test` — sees bodies without it, and lemmas live
  under `@` keys no codegen visits. The ghost-ful bodies come back only through `ghost_view`,
  which only the check and verify tiers call. A lemma in expression position, a lemma passed as
  a value, and a ghost statement inside a loop body are positioned refusals, so ghost code cannot
  flow into a run-time value.
- **Facts carry their justification.** Every assumed fact — a lemma's or a fn's postcondition,
  an assert — carries a dependency label inside the same hypothesis (`q ∧ v == v`, `v` naming
  the lemma, `@a:<tok>` or `@t:f`), so the existing taint and contract-stripping see it. This
  fixed a latent ADR-0158 hole: a postcondition that does not mention `result` (`where n > 5`)
  survived stripping, so a verdict leaning on an unproved one could read plain PROVED. A lemma's
  facts are added only after its preconditions prove.
- **Ghost facts are justified bottom-up.** The greatest fixpoint of ADR-0158 is sound for
  runtime calls (partial correctness by induction on an actual call tree) but not for ghost
  calls, which never run: a lemma and a fn proving each other, or a lemma using a non-terminating
  fn's contract (`result == result + 1`), would prove anything. Lemmas and ghost uses of a
  contract (`@t:f`: f's postcondition AND its termination — no loop, measured self-calls,
  terminating callees) are therefore admitted one at a time, each only when it proves with every
  dependency already good; the only self-assumption allowed is the induction hypothesis, and it
  requires the entry's measure to be proved too. A cycle through two ghost entries is never
  admitted. The runtime fixpoint is recomputed between admissions.
- **Measures.** `0 <= e` where the caller recurses plus `e[args] < e` at every self-call makes
  the measure a strictly decreasing sequence of naturals along any recursion, so the recursion
  is finite and the induction hypothesis at the recursive call is justified.

Negative tests (`compiler/selfhost/tests/proof_tests.ax`, 21 tests; oracle corpus
`tests/oracle/proof.ax`): a false lemma used by a caller (modulo the lemma); circular lemmas A→B→A
(refused); a recursive lemma "proving" `1 == 0` (refused without a measure; with a non-decreasing
or possibly-negative measure the measure is REFUTED and the lemma not proved); `assert false`
after an infeasible branch (PROVED) and on a feasible one (REFUTED, run fails); facts after an
unprovable assert (modulo the assert); a non-terminating pure fn's contract used in an assert
(modulo); a lemma and a pure fn justifying each other (neither proved); an unproved result-free
postcondition (modulo — the label fix).

### What did not land

- **Lemma statements cannot mention functions** (calls in a `where` are outside the solver's
  fragment; a `pure fn` called there is allowed by the check and UNDECIDED at verify). Real
  induction over a recursive function needs `spec fn` unfolding (Deferred above). Lemmas over
  function results take them as parameters.
- **Products are atoms without distribution** in the native solver: an inductive step needing
  `t - c == (n - 1) * c` from `t == n * c`, or `a * a <= a * b` from `a <= b`, is UNDECIDED
  natively and `PROVED by z3 only`. Six or more `/`-nodes in one VC exceed the lowering cap
  (a chain `x / 2 / 2 / 2 == x / 8` built from proved steps stays UNDECIDED natively).
- A lemma fact or assert inside a statement-position `if` arm does not survive the join.
- Ghost statements inside loop bodies are refused, not supported.
- Only direct self-calls are measured; `decreases` on a mutually recursive fn family is accepted
  but buys nothing (its "no recursive call" line says so for a fn whose recursion is indirect).
- `ax doc` does not list lemmas.

Added on merge (2026-12-13): a lemma may have an empty body, `lemma l(..) where P { }`, for a
statement the solver proves unaided. Only a lemma may.
