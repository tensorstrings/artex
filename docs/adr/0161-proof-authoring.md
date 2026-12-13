<!-- fable-5.2 · 2026-12-12 · context: VISION §2.5 (proof is first-class, from spec to code).
     ADR-0158 made contracts compose; this ADR is the first step of writing proofs in the
     language. Design agreed with the owner in session; implementation follows. -->

# ADR-0161: Proof authoring in `.ax` — `pure fn`, `lemma`, `assert`, `decreases`

- Status: accepted (owner, 2026-12-12) — implemented in the working tree (2026-12-13, see Implemented; round 2: functions inside specifications; round 3: purity through loops, function values and `break`)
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

- ~~**`spec fn`** — a pure function used only in contracts, so a specification can name a
  concept (`sorted(xs)`). It needs the solver to unfold definitions.~~ Landed for integer and
  Bool functions in round 2 (below); `sorted(xs)` needs collection contents, still deferred.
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
- ~~A lemma fact or assert inside a statement-position `if` arm does not survive the join.~~ Closed
  2026-12-13 (the verify-walk lane, ADR-0164 "the replay check and the fuzz gate"): after
  `if c { A } else { B }` the path holds `(c ∧ facts(A)) ∨ (¬c ∧ facts(B))`; a request (a
  contract/unfolding permission) under the `∨` is hoisted when its label is ghost and dropped
  when it is a run-time one.
- Ghost statements inside loop bodies are refused, not supported.
- Only direct self-calls are measured; `decreases` on a mutually recursive fn family is accepted
  but buys nothing (its "no recursive call" line says so for a fn whose recursion is indirect).
- `ax doc` does not list lemmas.

Added on merge (2026-12-13): a lemma may have an empty body, `lemma l(..) where P { }`, for a
statement the solver proves unaided. Only a lemma may.

## Implemented, round 2 (2026-12-13): functions inside specifications

The first item of the Deferred list: a specification may name a function, and a lemma may be
a real induction over a recursive function.

### Syntax chosen

- `spec fn name(params) -> T [where post] [decreases e] { body }` (also `pub spec fn`):
  `spec` is contextual — a keyword only directly before `fn` at declaration position, so
  `fn spec(..)` and `let spec = ..` keep working. The record lands under `@specfn:<name>` (an
  `@` key: erased from both tiers exactly like a lemma) with the `@pure:<name>` marker;
  `ghost_view` materializes it under its name (`@isspec:<name>`).
- `unfold f(args)`: a statement; `unfold` is a keyword only when followed by a name and `(`
  (`unfold(x)` is a call, `let unfold = ..` a binding). It rides the assert machinery —
  parsed to `let $ga$<tok> = @assert(@unfold(f(args)))` — so it is erased from every codegen
  body, refused inside loop bodies, and type-checked; it has no verdict line of its own.
- The unfolding rule (Dafny-style): inside a lemma, every mention of a function in the lemma's
  statement (its `where`s and its postcondition) and in the `assert` steps of its body is
  unfolded one level; `unfold f(args)` requests one more unfolding at that point, anywhere a
  ghost statement may stand. Nothing else is unfolded — in particular not the calls an
  unfolding produces. The hard cap is the solver's: one unfolding per request, at most 24
  applications and 16 definitions per obligation, and the 16-case budget of the native solver.

### What landed

1. **Calls as terms.** In contract mode (the verify walk) a call to a *spec-eligible* function
   — `pure fn` or `spec fn`, every parameter and the result `i64` or `Bool` — is the VTerm
   `["app", f, args]` (a Bool call in predicate position is `f(..) == 1`). Run-time calls,
   ghost mentions, lemma statements and instantiated callee contracts all produce the same
   term, so a lemma about `f(n)` speaks about the value a run-time `let d = f(n)` holds.
   Functions over other types stay opaque, as before.
2. **Requests and definitions.** What may be assumed about an occurrence rides beside it as a
   request hypothesis `["and", ["inst"|"unf", APP], (L == L)]`: "inst" for its contract (at
   every run-time call of a function with a postcondition, and at every ghost mention), "unf"
   for one unfolding (the rule above). The label `L` is the ADR-0158 dependency — `f` at a
   run-time call (partial correctness: the call returned), `@t:f` in ghost code and for every
   unfolding (f's postcondition *and* its termination). The definitions travel with the VC as
   slot 4 (`verify.ax fx_vc`): one record `[name, params, pres, pok, post, body, rbool]` per
   function the VC applies (closed under the functions their bodies and contracts apply).
3. **The solver** (`lia.ax fx_reduce`): Ackermann's reduction — every distinct application
   (arguments compared after atomizing inner applications; a linear argument by its normal
   form, so `f(2 - 2)` is `f(0)`) becomes a fresh variable `$ap$<k>`, and the facts become
   hypotheses: `NOT pre OR post` per "inst" request, `NOT pre OR f(a) == body(a)` per "unf"
   request (an `ite` becomes a case split; a condition that is ground after substitution is
   decided on the spot), `0 <= f(a) <= 1` for a Bool result, and — only when the first attempt
   fails — congruence facts `a_i != b_i OR f(a) == f(b)` for pairs whose arguments are not
   apart by a constant (at most 8; a third attempt keeps them and drops the unfoldings, so a
   pure congruence proof is not crowded out). An application is uninterpreted, so a model of
   the reduced VC is no counterexample: such an obligation is never REFUTED natively, and a z3
   `sat` on it is UNDECIDED.
4. **`spec fn`** (check tier, AX0034): a call from run-time code — an ordinary body, a `pure fn`
   body, a loop body, outside its asserts and lemma arguments — is refused, positioned; a spec
   fn body is checked as pure, with spec calls allowed. `unfold` of anything but a call to a
   spec-eligible function, of a self-recursive one without `decreases`, or of a body outside
   the fragment is refused, positioned. `ax fmt` formats both forms through its token rules
   (idempotent); `ax doc` lists `spec fn`s and lemmas (it listed fns only; a spec fn crashed
   it); `ax spec` renders refinements that call functions; the LSP publishes the new AX0034
   diagnostics like any other.
5. **Riding along.** (a) Products are also tried distributed over monomials
   (`lia.ax nl_lower_d`, the last attempt): `(n - 1) * n` and `n * (n + 1)` share the atom
   `n·n`, so a polynomial closed form's inductive step is linear; `cert.ax` lowers a product
   with no def of its own through the monomial defs the same way (exact by distributivity).
   (b) The native solver decides a ground comparison when it builds its case split (true: the
   empty case; false: no case), and the certificate covers a checker case holding such a false
   atom with a one-premise leaf. (c) In contract mode, a block in a discarded value position
   whose first step is a `$stmt$`/`$ga$` statement is walked on the spine, so lemma facts in a
   bare `if`'s multi-statement arm (`if n >= 2 { L(n - 1)  L(n - 2) }`) reach the arm's end.
   (d) Library functions the check accepts are declared `pure fn` (160 of 363; reference
   stdlib.md lists per module and why the rest are not).

### Soundness arguments

- **Congruence.** A `pure fn` over integers and Bools is deterministic: it reads nothing but its
  arguments (no effect, no I/O, no clock, no mutation of what it was given). So two calls with
  equal arguments that both return give equal results, and the uninterpreted-function reading
  is a relaxation of the real one.
- **Contracts as `pre ⇒ post`.** The fact holds of the real function wherever the call returns
  (partial correctness: the run-time label), or wherever it is mentioned once the function is
  known to terminate (the ghost label `@t:f`, admitted bottom-up as in round 1). Stated as an
  implication it yields nothing at a mention whose precondition is not proved there, so a
  partial function's contract is never applied outside its domain.
- **Unfolding.** For `f` with precondition `P`, body `B`, and a proved measure at every
  self-call (`@dec:f` inside `@t:f`), there is a function `F` with `F(a) = B[F](a)` whenever
  `P(a)`: define it by well-founded recursion on the measure, which decreases and stays
  non-negative at every recursive call made from a `P`-input; outside `P`, `F` is the run-time
  value where the call returns and arbitrary elsewhere. Every unfolding fact `NOT P(a) OR f(a) ==
  B(a)` holds of that `F`, and every run-time call that returns agrees with it, so a VC valid
  for every interpretation satisfying the facts holds of the program. Without a measure there
  may be no such `F` (`f(x) = f(x) + 1`): such a function is never unfolded (statically, and
  `ax check` refuses `unfold` of it), and one whose measure is not proved taints the verdict
  `modulo` it. Mutual recursion is never unfolded.
- **`spec fn` erasure.** The record lives under an `@` key no codegen pass visits, so neither
  tier can call it; the check tier refuses every run-time call before any tier runs.
- **Ghost cycles.** A spec fn whose contract is proved through a lemma that uses that contract
  is a cycle through two ghost entries and is never admitted (pinned: `specfn_tests
  test_spec_lemma_cycle`).

### Certificates

Every native PROVED over function terms carries the certificate `["fx", atoms, just, inner]`
(ADR-0164's format section): the checker rebuilds the plain VC from the obligation's own
definition records and requests — it re-derives every fact by substitution, checking an
unfolding against the body it was given and a fact only where its request is — and then checks
`inner` on it. Lean replays the same proof with each function an opaque symbol bound by the
theorem and every assumed fact stated as a hypothesis; congruence facts are proved in Lean
(`grind`), not assumed. z3 sees uninterpreted functions with exactly the inst/unf/bool facts the
native side derives (no recursive definitions, no quantified axioms); its own congruence
replaces the native congruence facts.

### The worked proofs (all native; `tests/oracle/specfn.ax`, `specfn_tests`, reference snippets 19–21)

| Statement | Native? |
|---|---|
| `2 * sum_to(n) == n * (n + 1)` by induction | PROVED [native, checked] — through the distributed monomial `n·n` (before (5a) it was PROVED by z3 only) |
| `0 <= n <= m ==> tri(n) <= tri(m)` | PROVED [native, checked] |
| `dbl_rec(n) == 2 * n`, then `odd_of`'s run-time postcondition `result == 2 * n + 1` from it | both PROVED [native, checked] |
| `fib(n) >= 0`, `fib(n) >= 1` for `n >= 1`, `fib(n) >= n - 1` | PROVED [native, checked], with two `unfold`s at `n == 2` |

Negative tests pinned (specfn_tests, 18 tests; oracle corpus): unfolding `bad(x) = bad(x) + 1`
(not unfolded: `bad(x) == bad(x) + 1` UNDECIDED; `unfold bad(x)` refused); a spec fn called from
run-time code, a pure fn body and a loop body (refused); congruence with different arguments
(UNDECIDED); a contract and an unfolding where the precondition may fail (UNDECIDED; proved
where it holds); a lemma about `tri` calling itself with a non-decreasing measure (measure
REFUTED, lemma not proved); a spec fn and a lemma justifying each other (neither proved); false
neighbours of every worked proof (`tri(n) == tri(n - 1)`, `2 * sum_to(n) == n * n`, `fib(n) >=
n`, the reversed monotonicity, `odd_bad`); corrupted certificates (a fact without its request,
a different definition, no definition, a definition over a free name, a misnamed atom, a 0..1
fact for an integer function, a self-congruence, a plain certificate or a counterexample for a
function-term obligation — all rejected).

### What did not land

- Quantifiers and collection contents (still Deferred): a function over lists, strings or
  records is opaque.
- No automatic induction, and no unfolding beyond the rule above; a proof that needs `f(n - 2)`
  from an unfolding of `f(n - 1)` writes `unfold f(n - 1)`.
- The 16-case budget bounds how many unfoldings and congruence facts one obligation can use;
  past it the obligation is UNDECIDED natively (z3 may still prove it).
- ~~A lemma fact still does not survive the join of a statement-position `if` (only the end of
  the arm, item 5c).~~ Closed 2026-12-13 (the join, above).
- Measured on the oracle corpus (now 12 files, 270 VCs, `tests/oracle/specfn.ax` new): z3 gate
  258 agree, 0 RED, 2 worklist (the pre-existing `amgm`, `far`), 258 certificates checked, 0
  rejected; Lean gate 245 agree, 0 RED, 13 Lean-could-not-prove (the same 13 as before: the
  function-term obligations are all closed by Lean's `omega`/`grind`), 234 replays accepted, 0
  rejected. Tour + examples `ax verify`: no verdict changed.

## Implemented, round 3 (2026-12-13): purity that sees loop accumulators, function values and `break`

Tracker: artex-ohff. 203 of 363 `lib/std` functions could not be `pure fn`; the avoidable causes
were three refusals of the AX0034 walk (`verify.ax pe`).

### What the walk knows about a value

`fr` now maps a local to an abstract value instead of a fresh bit: unknown; fresh (created during
this call, reachable only from its locals); a pure function value; no value (an abort); or, for
the loop hoist's own `$`-named binders only, a carrier — a fresh list built by `push` from
`list()` with an abstract value per element (`$lv$`, `$phi$`, `$lr$` thread loop state through
these). A user binder never holds a carrier (`set` could change an element), so an element read
`get(c, k)` is trusted only on unspellable binders.

### (a) Loop accumulators

A loop is a hoisted helper `$loop$f$k(cursor.., state.., free..)` called once from its join. The
helper is walked with each parameter's abstract value taken from the entry call, as an induction
hypothesis A. At every self-call and at every break/continue carrier performed to the helper's
`$lx$` operation, the value at a fresh (or pure-function) position must again be fresh (or a pure
function); a position that is not is dropped from A and the helper is walked again (A only
shrinks; after 6 rounds every position is dropped). At the fixpoint A holds at entry and is
preserved by every iteration, so it holds at every iteration; the helper's result — the join of
its non-recursive exits, the recursive call contributing nothing — carries the state's abstract
values back to the join, where `$lv$`'s elements rebind the surface variables. Soundness: a
position is fresh only if every value that reaches it (entry, next iteration, break) is fresh;
fresh means unreachable from the arguments and from anything that outlives the call, so mutating
it is unobservable. Aliasing stays refused: an argument assigned to the accumulator on any path
(`acc := xs`), the accumulator stored into an argument (that mutates the argument), captured by a
lambda (a lambda body starts with no fresh locals), or passed to another function (callees treat
their parameters as not fresh).

### (b) Function values

A `pure fn` may call a function-typed parameter (type text `fn(..)->..`); the call is pure
relative to that argument. Every call from pure code (a `pure fn`, a `spec fn`, a `where`, a
`decreases`, an `assert`, a lemma argument) to a `pure fn` must pass, for each function-typed
parameter, a pure function value: a lambda (its body is walked in the same mode), a named `pure
fn` (not a `spec fn` or lemma, which have no run-time body), the caller's own function-typed
parameter, or a local bound to one of these. From ordinary code anything may be passed: its
result is not used in a specification. A function value read out of data (`let g = get(gs, 0)`)
is not callable in pure code. Soundness for the solver is unaffected: a higher-order function is
never spec-eligible (its parameters are not all `i64`/`Bool`), so it is never a congruence term,
and every function value that reaches a call inside a spec-eligible pure fn is a lambda or a
named pure fn whose own body passed the walk.

What is left: purity in function types (`pure fn(i64) -> i64`), so a function value stored in data
could be called; contracts on function types (Deferred above).

### (c) An effect handled inside the body

In pure modes a `try` is walked with its effect marked handled for the body: an operation of that
effect inside the body cannot escape (the `try` handler does not resume), so it is allowed; the
handler runs outside the try and gets no mark. A lambda body drops every mark (it may run later,
outside the try). `break`/`continue` are exactly this shape (the hoist's own `try` around the
loop body), which is what `all`, `any`, `contains`, `find`, `index_of` needed. A `with` handler is
still refused.

### Negative tests (`purity_tests`, 8 tests, 35 checks)

Refused: an argument aliased into the loop state, the state replaced by an argument inside the
loop or on one branch, a free loop variable aliasing an argument, the accumulator after a `break`
that may carry an argument, a closure capturing the accumulator, the accumulator stored into an
argument, an element read back out of a user list; a lambda argument with an impure body, an
impure fn passed by name, a `Dyn` parameter passed as the function, a closure read out of data, a
lambda mutating a captured argument, a predicate passing an impure fn to a pure HOF, a spec fn
passed as a value; an effect the try does not handle, an operation in the try's handler, a lambda
made inside a try escaping it, a `with` handler. Accepted: `for`, `for x in xs`, two loops, nested
loops, a `while` with a several-variable φ and a push after the loop, a dict accumulator; calls of
a function parameter, lambdas, named pure fns, a parameter passed on, a let-bound lambda; `break`,
a `try` handling its own effect. The interpreter runs the relaxed bodies unchanged.

### The library, re-marked to a fixpoint

Every `lib/std` fn started `pure`; AX0034's first refusal removed the marker from the named fn,
repeated over all modules until a full pass checked clean (156 removals). 225 of 381 functions are
pure (160 of 363 before; `mc` was added since): `list` 29/29, `str` 37/37, `dict` 7/8, `option`
10/11, `ad` 65/81, `set` 5/11, `mc` 9/18; unchanged `json` 23/34, `quantum` 15/27, `mat` 6/14,
`trace` 5/11, `vec` 5/23, `rand` 1/5, `io` 1/7, `net` 2/19, `t3` 5/5; `proc`, `region`, `time`,
`sb`, `wire` 0. What still cannot be pure, and why, is in `docs/reference/stdlib.md`; the main
remaining avoidable cause is an accumulator passed as an ARGUMENT to a named helper that mutates
it (`json`'s `sj_*_go`, `set`'s `add`): purity relative to the caller's ownership of an argument
needs a per-function "mutates parameter i" summary, not taken here. None of the 65 newly pure
functions has only `i64`/`Bool` parameters and result, so no new solver term appeared. All `std_*`
units pass; `ax check` time over `lib/std` is unchanged (1.93 s → 1.92 s).

What a newly pure list function buys a user now: it may be called in a `where`, `assert` or lemma
statement and from pure code. What it does not: the solver sees lists only through `len` of a
variable, so an obligation over its value is OUTSIDE PROFILE (ADR-0164).
