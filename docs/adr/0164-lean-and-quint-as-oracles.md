<!-- fable-5.2 · 2026-12-13 · context: after ADR-0162 (Z3 as oracle for the native solver) the
     owner extended the same principle to Lean and Quint, and pointed at Google's Anneal
     (Rust verified in Lean 4, public alpha 2026-12-08) as a source of ideas. Direction only;
     nothing here is built. -->

# ADR-0164: Lean and Quint are oracles too — proofs and models are native, judged from outside

- Status: direction accepted (owner, 2026-12-13); step 1 (certificates, native checker, Lean oracle) and step 3 (native model checker, Quint oracle) implemented; the receipt per run and the declared profile `artex-verify-1` implemented — see the end
- Date: 2026-12-13
- Refines: ADR-0162 (native solver, Z3 as oracle), ADR-0001 (external Lean proof tier),
  ADR-0055 (model-checking tier), ADR-0161 (proof authoring)
- Serves: VISION §2.5

## Decision

The ADR-0162 principle holds for every proof layer: Artex does the work with machinery written
in Artex, and an external tool is kept only as an independent judge.

| Layer | Native capability | Oracle | What a disagreement means |
|---|---|---|---|
| Decision (arithmetic obligations) | `lia.ax` | Z3 (ADR-0162, built) | one engine's verdict is wrong |
| Proof (why a PROVED holds) | proof certificates emitted by the solver and by lemmas, re-checked by a small native checker | Lean 4 checks the same certificate; Lean automation also tries each exported obligation | the certificate or the native checker is wrong |
| Model (stateful, effectful, concurrent behaviour over all interleavings) | native model checker over Artex state machines and effect handlers (ADR-0055) | Quint: the same machine and invariant exported as a Quint spec | the native checker or the export is wrong |

Order of work: (1) certificates for every native PROVED path, checked natively and by Lean;
(2) Lean as oracle for lemmas needing induction over data, alongside `spec fn`; (3) measure
what the ADR-0055 tier does today, then the Quint oracle.

An oracle gate is skipped, loudly, where its tool is absent. No verdict depends on an oracle.

## Ideas taken from Anneal (read from secondary coverage only; verify against its repository before relying on details)

- **A receipt per run** that separates what was proved, what was assumed, and what was left
  unproved. Artex has the pieces (verdicts, taint, "modulo", "assuming termination", the
  overflow footer); they should become one machine-readable artifact per `ax verify`.
- **Code, spec and proof as three named things** linked by the tool. ADR-0161 gives Artex the
  proof and the contract inline; `spec fn` supplies the third.
- **A declared verification profile**: the tool states the language fragment it covers and
  refuses the rest, instead of degrading silently. Artex should name its verifiable fragment
  the same way and report anything outside it as such.
- **Unsafe code is in scope.** The raw-word floor (`rt.ax`, `gc.ax`, FFI, future hardware
  interfaces) is where Artex most needs proof and currently has none; a raw-word type
  separate from `Dyn` (artex-l6u5) is the precondition.

## Open

- ~~The certificate format, and whether Lean checks it by a translation or by a checker
  written in Lean.~~ Step 1: the format below; Lean checks it by translation (a replay per
  certificate), not by a checker written in Lean.
- ~~How an Artex effect handler or state machine maps to a Quint module.~~ Step 3: by hand-written
  twins with the same variables, actions and invariants, judged by replay and coverage; a
  machines-as-data surface would make the export mechanical (see step 3).

## Implemented (step 1, 2026-12-13): certificates, a native checker, Lean as judge

A native PROVED or REFUTED in `ax verify` now means: the solver produced a proof object, and a
small independent checker accepted it. Lean 4 judges the same objects from outside.

### What existed, and what was done with it

`lia.ax` already had certificate checkers from the artex-6rh epic: `farkas_check` (Farkas
multipliers), `witness_check` (an integer model) and `cutplane_check` with its producer
`cutplane_cert` (a trace of non-negative combinations and GCD cuts), plus `proofck.ax`, an LCF
connective kernel whose arithmetic leaf calls `farkas_check`. They covered conjunctive linear VCs
only (no `!=`, `||`, `/`, `%`, products, lengths), re-lowered the VC with the solver's own
lowering (so the checker shared the solver's code and trusted it), and were wired to nothing:
no verdict depended on them. They are kept unchanged for proofck and its demos.

The new certificate keeps the cutting-plane trace as its leaf — same step kinds, same meaning
(`["comb", [[j, λ], ..]]`, `["cut", j, g]`) — and wraps it in what the newer PROVED paths need:
fresh names for non-linear terms, justified facts, case splits. The checker (`cert.ax`) is new
and separate: it imports nothing from `lia.ax` and does its own lowering.

### Certificate format

In memory the certificate is nested Artex lists; `ax verify --cert out.json f.ax` writes the
same structure as JSON arrays (tags are strings), one record per distinct condition:

```
{"format": "artex-cert-1", "file": "f.ax", "certificates": [
  {"verdict": "PROVED" | "REFUTED",
   "obligation": {"hyps": [VPred..], "goal": VPred},
   "uses": {"hyps": [i..], "dropped": [i..], "assumes": [name..]},
   "certificate": C}, ..]}
```

VPred/VTerm are verify.ax's VC IR (`["cmp", op, t, t]`, `["and"|"or", p, p]`; `["int", n]`,
`["var", x]`, `["add"|"sub"|"mul"|"div"|"mod", t, t]`). `uses` is informational (not checked):
the hypotheses the certificate's items include, those it drops (weakening — always sound), and
the contract/lemma/assert facts among the included ones (`$r$<k>$<name>` results), so the taint
a verdict rests on is visible in the artifact.

```
C ::= ["refuted", [[var, value], ..]]                       a counterexample
    | ["proved", defs, items, proof]
defs:  ["div", q, L, k, src]      q = L tdiv k, k in 1..2^31 (src: source term, display only)
       ["mul", m, A, B, src]      m = A * B
       L, A, B linear forms [[[var, coeff], ..], konst]; each def over the VC's names and
       earlier defs only; a def name is fresh and not a "$len$" name
items (item j may cite only items < j):
       ["hyp", i]                 hypothesis i lowered through defs; its atoms bounding a length
                                  from above, or mentioning a name defined from a length, dropped
       ["ngoal"]                  the negated goal
       ["div", d]                 truncating-division side condition of def d:
                                  (A>=0 ∧ 0<=A-kq<=k-1) ∨ (A<0 ∧ -(k-1)<=A-kq<=0)
       ["len", v]                 v >= 0 for a "$len$" name
       ["sq0", d] / ["sq", d, c]  A*A >= 0 / (A-c)(A-c-1) >= 0 (|c| <= 1000)
       ["mc", d, s1, c1, s2, c2, i1, i2]
                                  (s1A+c1)(s2B+c2) >= 0, s = ±1, given lemma items i1, i2 that
                                  state exactly s1A+c1 >= 0 and s2B+c2 >= 0 (McCormick, signs)
       ["sos", L]                 L*L >= 0, L a linear form over the VC's names and the defs'
       ["prod", i1, i2]           L1*L2 >= 0, given lemma items i1: L1 <= 0 and i2: L2 <= 0
       ["zero", i1, i2, M]        L*M >= 0, M any linear form, given lemma items i1: L <= 0 and
                                  i2: -L <= 0, so L = 0
                                  (all three: the product distributed into monomials x*y, each of
                                  which must have a "mul" def; then divided by the gcd)
       ["split", d, w, lo, hi, i1, i2]
                                  OR over v in lo..hi (<= 16 values) of (X = v ∧ m = v·Y), given
                                  lemma items stating X >= lo and X <= hi
       ["lemma", L, proof]        L <= 0, by `proof` refuting the selected items ∧ -L+1 <= 0
proof: ["cases", sel, leaves]     the selected items in DNF (<= 4096 cases); every case must
                                  contain all premises of some leaf
leaf:  ["leaf", premises, steps]  D := premises (atoms L <= 0); each step appends
                                  ["comb", [[j, λ>=0], ..]] (Σ λ·D[j]) or ["cut", j, g]
                                  (g > 1 divides every coefficient of D[j]: divide, round the
                                  constant up); the last D must be a constant k <= 0 with k > 0
```

Atoms are normalized the way the solver lowers comparisons: `l < r` is `l - r + 1 <= 0`
(integers), and an atom from a comparison is divided by the gcd of its coefficients, constant
rounded up (exact over ℤ). A dropped hypothesis is simply not an item. Soundness argument: from a
model of the hypotheses and the negated goal, extend it by evaluating every def; each item then
holds (by induction — a lemma's atom too, or its own cases would yield a model in which a leaf's
premises hold, and comb/cut are sound over ℤ, so `k <= 0` with `k > 0` would hold); so some case
of the main proof holds and its leaf derives the same impossibility.

**Squares and products of forms** (`"sos"`, `"prod"`, added 2026-12-25; ADR-0162, sums of squares).
In the extended model L has an integer value, so L·L >= 0; L1 and L2 have values <= 0 because their
lemmas hold, so L1·L2 >= 0. The checker expands the product itself with `mul_dist`, the routine
that lowers a product in the obligation: `(Σ cᵢxᵢ + a)(Σ dⱼyⱼ + b)` becomes a linear form in the
names and the defs of `xᵢ·yⱼ`, an identity over ℤ. The certificate supplies only L or two indices,
never the expansion. A missing monomial def, an unknown name, an index that is not an earlier
lemma, or an integer past 2^60 rejects the certificate. The negated goal may appear as an item
before the last one, so a lemma can cite it; that is the same argument, since every item is a fact
of the assumed counter-model. In Lean the two items are `ax_sq0` (proved in the preamble from core
`Int` lemmas) and `Int.mul_nonneg_of_nonpos_of_nonpos`, with `grind` for the expansion.

**An equation times a form** (`"zero"`, added 2026-12-25; ADR-0194). The two cited lemmas must be
exact opposites, so L has the value 0 in the extended model and L·M = 0 for every M; the expansion
is `mul_dist` again. In Lean: `L = 0` by `omega`, then `L * M = 0` by `Int.zero_mul`.

**Monomials grouped another way** (same date). When `x*y` has no `mul` def, the checker also accepts
a def with the same factors: the factors of a name are those of both sides of its `mul` def when both
are plain names, else the name itself, at most 16. This is associativity and commutativity over ℤ.

**Function terms (ADR-0161 round 2).** A VC may apply functions — VTerm `["app", f, [t..]]` —
and then carries a fifth slot, the definition records, plus request hypotheses:

```
VC     ::= [hyps, goal, "universal", "L1", fns]          (fns only when some term is an "app")
fns:   [[name, params, pres, pok, post, body, rbool], ..]
       pres  [VPred..] over params; pok = 1 when they are ALL of f's `where`s
       post  [] | [VPred over params and "result"]
       body  [] | [VBody]   VBody ::= ["val", VTerm] | ["bool", VPred] | ["ite", VPred, VBody, VBody]
       rbool 1 = a Bool result (0 or 1)
hyp    ::= .. | ["and", ["inst"|"unf", APP], ["cmp", "==", L, L]]   a request (L its dependency label)
C      ::= .. | ["fx", atoms, just, inner]
atoms: [[a, f, args], ..]   a fresh name for f(args); args over the VC's names and earlier
                            atoms, no "app" inside; keyed by f and its arguments, a linear
                            argument (int, var, +, -, * by a constant) by its normal form
just:  ["inst", i]          NOT pre_1[args_i] OR .. OR post[args_i, result := a_i]
       ["unf", i]           NOT pre_1[args_i] OR .. OR a_i == body[args_i]
       ["bool", i]          0 <= a_i AND a_i <= 1          (rbool = 1)
       ["cong", i, j]       args_i[1] != args_j[1] OR .. OR a_i == a_j   (the same f, i != j)
```

`a == body` is `a == t` for `["val", t]`, `(p ∧ a == 1) ∨ (¬p ∧ a == 0)` for `["bool", p]`,
`(c ∧ a == t) ∨ (¬c ∧ a == e)` for `["ite", c, t, e]`; a condition that is ground after
substitution (no name, no application; evaluated with the run-time arithmetic, values within
2^40) picks its branch, and a ground-false `NOT pre` disjunct is dropped (a ground-true one makes
the fact `0 <= 0`). An "inst"/"unf" fact needs pok = 1, a post / a body, and a request of that
kind for that application in the obligation. The checker validates the records (each speaks
only of its own params), the atoms (fresh, functions with matching records, arguments
over known names, one atom per key), rebuilds the plain VC — the facts in `just` order, then
the non-request hypotheses with every application replaced by its atom (an application with
no atom rejects) — and checks `inner`, a `proved` certificate, on it. A REFUTED certificate is
never accepted for such a VC. Soundness: from a model of the hypotheses and the negated goal
with each f interpreted by a function F satisfying its record (its `where`s imply its post;
on its `where`s it equals its body), give each atom its application's value; every fact holds,
so the plain VC has a model, which `inner` excludes. That F exists — the contract proved, the
definition terminating — is the report's bookkeeping (the request's label), as for any
contract.

**Distributed products (same round).** A product `A * B` with no `mul` def of its own is lowered
as `ka·B + kb·A − ka·kb + Σ cᵢdⱼ·mᵢⱼ` (A = Σ cᵢxᵢ + ka, B = Σ dⱼyⱼ + kb), each `mᵢⱼ` a `mul` def of
the single variables `xᵢ·yⱼ` (either order); exact by distributivity. **Ground atoms.** The
solver decides a ground comparison while building its case split, so its proof has no leaf for
a case holding a false ground atom; the certificate adds a leaf `[["leaf", [[[], k]], []]` per
such atom `k <= 0` (k > 0), which covers every checker case holding it.

In Lean, a function is an opaque symbol `«@f» : Int → .. → Int` bound by the theorem; `ob_N`
states the native side's instantiated facts (inst, unf, bool) as hypotheses next to the
obligation's own, and `ob_N_replay` replays the inner certificate with each atom rendered as its
application — the congruence facts are not hypotheses but proved in the replay (`grind`).

**Integrality.** Every multiplier is an integer and every cut is the exact integer rounding, so a
certificate is a cutting-plane proof over ℤ, not only a refutation of the rational relaxation;
the solver's GCD tightening during Fourier–Motzkin becomes `cut` steps. No PROVED path relies on
something the format cannot express, so none was downgraded. No REFUTED was downgraded either:
the counterexample search found a witness for every native REFUTED met (including the
dark-shadow ones).

### Where it runs

`smt.ax certify` re-runs the native decision with recording (`lia.ax lia_cert`, mirroring
`discharge_lia_k`/`lia_core`/`hyps_dnf`/`fm` step for step; `lia_witness` for REFUTED) and calls
`cert.ax cert_check` on every native verdict the report uses: refinements, call sites, asserts,
lemmas, decreases, contract-assuming loop invariants, the failure surface, the "definite" claim
behind a definite REFUTED, and the `--oracle` table (a fifth column, `checked`/`REJECTED`). The
check-tier invariants the report only counts are certified through their contract-mode VCs. A
missing or rejected certificate is an internal error: the obligation reads `UNDECIDED (INTERNAL
ERROR: …)`, the report ends with an `INTERNAL ERROR` line naming the obligation, the headline is
`verify FAILED: INTERNAL ERROR`, exit 1. Lines read `PROVED [native, checked]`; a `certs` line
counts the checked verdicts and the rejections. `ax check`/`emit` are unchanged (no certificates
on the compile path).

**Checker size.** `cert.ax` is 503 lines up to the export helper (≈410 non-comment), of which
~60 are the format comment; the producer is ~265 lines of `lia.ax`. After ADR-0161 round 2 (function terms, distributed products, ground
leaves) `cert.ax` is 795 lines (the function-term part ≈250, of which ≈25 are the format
comment and soundness argument, and ≈20 for distributed products); the round-2 producer in
`lia.ax` is ≈360 lines (function terms, distribution, ground leaves).

### What the checker found

A **solver soundness bug**. The length filter drops a hypothesis constraint that bounds a
`$len$` variable from above (a length may have grown since), but `len(xs) / 2 <= 3` lowers to
`~q0 <= 3`, where the length is hidden behind the quotient. A function taking
`xs where len(xs) / 2 <= 3`, pushing eight elements and returning `len(xs) / 2` was `PROVED
[native]` against `result <= 3`; it returns 5. The checker's own rule (an atom mentioning a name
defined from a length is stale) rejected the certificate. Fixed in `lia.ax`: a hypothesis with a
length under `/`, `%` or a product is dropped before lowering (`nl_lower_p`, recorded as
`"drop"`); pinned in `cert_tests` (VC and whole program).

### Lean

Lean 4.36.0, core only: Mathlib is not available offline (a `~/.cache/mathlib` of `.ltar`
archives exists, but no Mathlib project to use it from), so `omega`, `decide`, `grind` and core
`Int` lemmas are what the export uses. Note: the first `lean --version` through the elan proxy
triggered elan's automatic download of the default `stable` toolchain (4.36.0); the scripts now
call a toolchain binary directly (`AX_LEAN`, else the newest `~/.elan/toolchains/*/bin/lean`)
and never go through the proxy.

`ax verify --lean dir f.ax` writes `dir/<stem>.lean`: a preamble proving `ax_tdiv_spec` (the
truncating side condition, from `Int.tdiv_eq_ediv_of_nonneg` and core `ediv` lemmas — Lean's
`Int.tdiv`/`Int.tmod` match Artex: `-7/3 = -2`, `-7%3 = -1`, `7/-3 = -2`, `7%-3 = 1`, measured),
`ax_sq`, `ax_sq0`; then per VC: `ob_N` (the statement over `Int`, every literal typed, length
facts as hypotheses, length hypotheses that bound from above omitted as on the z3 side; proof:
`omega` with the tdiv/tmod facts), `ob_N_cex` for a REFUTED (Lean `decide`s the native
counterexample), a `#eval` grid search over -5..5 for a PROVED with at most 3 variables
(prints `GRIDCEX` if Lean's evaluator finds a counterexample), and `ob_N_replay`.

**Replay.** The certificate becomes a Lean proof of the same statement: by contradiction; each
item a `have` justified by the corresponding Lean lemma (a hypothesis/¬goal lowered — `omega`
does the normalization, `grind` if a product's factors are written in another order; `div` from
`ax_tdiv_spec`; `len` from the statement; `sq`/`sq0` from `ax_sq`/`ax_sq0` with `grind`
expanding; `mc` from `Int.mul_nonneg` over the cited lemmas with `grind` expanding; `split` by
cases on the factor; `lemma` by its own nested replay); the case split is `rcases` over the
selected items; each case is closed by trying the leaves (`first | … | …`), each leaf's premises
found by `assumption`, and each comb/cut step is a separate top-level lemma whose hypotheses are
exactly that step's premises, proved by `omega`. So Lean's kernel checks the certificate's
structure — which facts, which case split, which premises per step — while the local
arithmetic of each step (and the normalization of each item) is closed by Lean's own decision
procedures. Every node kind replays: hyp, ngoal, div, len, sq0, sq, mc, split, lemma, cases,
comb, cut. Not replayed: a certificate citing a hypothesis the Lean statement omits (none in the
corpus), or with more than 400 steps.

`scripts/ax-lean-oracle.sh` runs this over the oracle corpus (sequential, 6 GB/8 GB caps, a
600 s budget, `lean -j1`; skips with exit 0 when no toolchain is found).

### Measured

| | result |
|---|---|
| oracle corpus, z3 gate | 200 VCs: 196 agree, 0 RED, 2 worklist, 2 undecided by both; 196 native verdicts certificate-checked, 0 rejected |
| oracle corpus, Lean gate | 200 VCs: 183 agree, 0 RED, 0 worklist, 13 Lean-could-not-prove (native PROVED), 4 undecided by both; 172 PROVED certificates replayed and accepted by Lean, 0 not replayed, 0 rejected; ≈12 s |
| tour + examples + oracle `ax verify` | 57 files: no verdict changed (only the `checked` marker and the `certs` line); 178 checked verdict lines, 0 rejected |
| adversarial (`cert_tests`) | 12 tests pass: accepted on linear, gcd cut, `!=`, `==`, `%`, `/` by a negative constant, `(x/4)*4 + x%4`, square, McCormick, bounded split, length, counterexamples; rejected: a changed multiplier, a negative one, one past 2^60 (rejected, no trap), a case with no leaf, three wrong counterexamples, a floor-rounding quotient, a stale length bound, a non-fresh def, a length fact for a non-length, a leaf without contradiction, a non-dividing cut, a misquoted McCormick bound, an out-of-range hypothesis index |
| verify time | tour 0.88 s → 0.87 s; oracle corpus (`--no-z3`) 0.40 s → 0.42 s |
| after ADR-0161 round 2 (function terms) | z3 gate: 12 files, 270 VCs, 258 agree, 0 RED, 2 worklist, 258 certificates checked, 0 rejected; Lean gate: 245 agree, 0 RED, 13 Lean-could-not-prove, 234 replays accepted, 0 rejected; tour + examples: no verdict changed |

The 13 Lean-could-not-prove are the product obligations (`omega` treats `x*y` as an atom) and
one `assert` over a lemma fact; for all of them the certificate replay is accepted, i.e. Lean
checks the native proof even where its automation finds none.

### Open

- Verdicts that are bookkeeping rather than arithmetic are not certified: contract taint and
  the greatest-fixpoint "good" set (ADR-0158), "no recursive call" for `decreases`, the `@t:`
  termination entries, the ε-law lines (ADR-0131), the memory-token lines. z3-only verdicts
  carry no certificate (z3 is the oracle).
- The checker reads a certificate assuming its shape (a string where an integer belongs traps
  rather than rejects — Artex has no runtime type test); arithmetic and semantic errors reject.
- Lean replay closes each local step with `omega`/`grind`; replaying comb steps as explicit
  `Int.add_le_add`/`Int.mul_le_mul` terms, and cuts by a core lemma, would leave Lean's
  decision procedures out of the check entirely.
- The older `farkas_check`/`cutplane_check`/`witness_check` in `lia.ax` overlap `cert.ax`;
  proofck's arithmetic leaf could move to `cert.ax` and they could be retired.
- ~~The receipt-per-run idea (Anneal): `--cert` is a first piece; assumptions and the overflow
  footer are not yet in it.~~ Built: `ax verify --receipt` and the report's `receipt` line (see
  the receipt and profile section below).

## Implemented (step 3, 2026-12-13): the model layer — a native checker, Quint as judge

### What existed

ADR-0055 (status: proposed) described a `spec` block with `invariant`/`temporal`/`fairness`, an
explicit-state explorer as a handler over multi-shot `choice`, symmetry reduction, BMC as an SMT
query and replayable traces. None of the surface was built: no `spec`, `always`, `eventually`,
`leads_to` or fairness anywhere in the compiler, `lib/std`, tests or examples, and no command
exposed model checking (verification.md said so). What existed was one tracer bullet,
`compiler/selfhost/demos/mc.ax` (artex-s7c.5): a BFS safety explorer over two hard-wired systems
dispatched by integer id, states as int lists keyed by a hand-joined string, run by nothing in the
suite (it still runs: exit 0). So the measured answer was: a user could write nothing; nothing
was checked on any tier.

### What landed

**`lib/std/mc.ax`, a library** (not a CLI entry, not a `spec` block). A machine is ordinary
Artex: a list of initial states, `next(s) -> [state]` (nondeterminism = several successors) and
named invariants `[name, pred]`. `mc_check` runs a breadth-first search with a visited set and
returns one `McResult` per property: `HOLDS` only when every reachable state was generated and
expanded within the caps; `VIOLATED` with a shortest trace (BFS order); `BOUND` with the cap
named (`state cap N`, `depth cap N`, `time cap N ms`) — never `HOLDS`. The depth cap counts as hit
only when a state at the cap has a *new* successor, so a closed frontier at the cap is still
exhaustive. `opts.deadlock` adds the deadlock check (an expanded state with no successors).
`mc_eventually` judges "eventually P" over maximal paths without fairness: a reachable cycle
through not-P states (reported as a lasso: `trace` plus `loop_at`) or a not-P dead end; a lasso
found in a capped graph is still real, otherwise a capped search is `BOUND`. `mc_report` prints
traces; `mc_emit`/`mc_emit_states` print a tab-separated form for tools. A library first because
the machine *is* a program: it is checked from a test unit or a `main` with no new syntax, and a
CLI would only add a naming convention; `ax model` can wrap it later.

**State identity.** Dict keys are strings, and the language has no runtime type test, so a state
cannot be canonically encoded in Artex. The visited set is a dict from `to_str(s)` to a bucket of
state indices, and membership is structural `==` (ADR-0151) inside the bucket. `to_str` is
deterministic on structure, so equal states always share a bucket and are one state; it is not
injective (`[1, 2]` and `["1, 2"]` collide; a dict renders as `{N keys}`), which only costs
speed. Inherited edges, documented: NaN is not equal to itself and `0.0`/`-0.0` are equal but
render differently, so such states can be revisited (the caps still bound the search); a closure
in a state dies named in `==`.

**Tiers.** Native and interpreter both run it (`std_mc_tests` passes on both). The time cap reads
`std::time`, a native seam; pass `max_ms = 0` on the interpreter.

**A `choose` front end** works with no library change: an effect `gr[*] choose(n) -> i64` whose
handler resumes every branch and concatenates the resulting state lists turns a straight-line
`step(s)` into `next` (`docs/reference/snippets/verification_21.ax`). It runs on the interpreter
(the whole program is demoted: multi-shot is not AOT-native). Measured on a 3375-state machine,
`axc interp-run`: list form 3.45 s, `choose` form 3.63 s — the replay driver re-runs only the
body prefix before `choose`, here one statement; a body with c sequential choices of n branches
replays its prefixes O(n^c) times. The real cost is the tier (~200x slower than native).

### Quint as the judge

Quint 0.35.0 offline gives `typecheck`, `run` (random simulation, typescript backend) and
`test`; `verify` needs Apalache (not installed, not fetched). So Quint cannot prove an invariant
here, and the gate is built so that each side establishes only what it can:

| Native verdict | What Quint is asked | Red when |
|---|---|---|
| HOLDS (exhaustive) | simulate (2000 runs, >= 20 steps) with the invariant | Quint finds a violation |
| VIOLATED + trace | replay the trace: state 0 is a Quint initial state, each step is observed among the sampled one-step successors of the previous state (`--init` at state i, `--observation` state i+1), the last state breaks the Quint invariant | any replay check fails |
| exhausted graph | 300 random traces written as ITF; every Quint-reached state must be a native state | Quint reaches a state the native search never generated |
| BOUND | simulate | (Quint violation is worklist, not red) |
| liveness | — | native-only: the simulator checks state invariants only |

The corpus, `compiler/selfhost/tests/model/`, holds seven machines, each twice (`X.ax`, `X.qnt`,
same variables, actions and invariants, reviewed side by side): a bounded counter, the
check-then-set mutex bug, Peterson, a three-node token ring, an off-by-one bounded buffer (list
state), shared-memory two-phase commit (string and list state), and opposite-order locks
(deadlock). The native deadlock check is compared with a hand-written Quint invariant
`deadlock_free` (the disjunction of the action guards). Each Artex twin renders its state as
`var=quint-literal;..`, which is how the script builds the replay module and compares ITF states;
a variable the rendering misses makes Quint refuse the replay, so the variable correspondence is
checked too.

`scripts/ax-model-oracle.sh` runs it: sequential, native under 6 GB/120 s, quint under 300 s and a
4 GB node heap, fixed seed, typescript backend only (the default rust backend downloads an
evaluator on first use), skips with exit 0 where quint is absent. A clearly marked PROPOSED block
in `scripts/ax-test.sh` calls it.

### Measured

| | result |
|---|---|
| model oracle, 7 machines | 24 comparisons (17 properties + 7 coverage): 23 agree, 0 RED, 0 suspect, 0 worklist, 1 native-only (Peterson liveness); 5 native counterexamples replayed and confirmed by Quint; ≈40 s |
| coverage | in every machine Quint's 300 traces reached exactly the native state set (6, 13, 20, 6, 12, 22, 6 states) |
| negative controls (mutated twins, not committed) | a tightened Quint guard: replay RED at step 3 -> 4; a tightened Quint invariant: HOLDS-vs-violation RED; an extra Quint action: coverage RED |
| native speed | 27 000 states (3 successors each) 0.13 s; 216 000 states 1.0 s (≈210k states/s, ≈630k transitions/s), 1.18 GB peak at the default GC=0 (≈5.4 KB/state); the same built with AX_GC=1: 6.3 s, 0.59 GB |
| interpreter speed | 3375 states 3.45 s (≈1k states/s), 3.9 GB (`interp-run`, no collector) |

### What the work found

Two silent native miscompiles, both the slot-0 family (the field name survives to the emitter,
`str_to_int(name) = 0`, the interpreter reads by name): a typed binding of a `Dyn`
(`let r: R = d` — `r.b` read `r.a`), and a struct parameter read inside a loop body (the loop
helper's parameter is typed in type_loops' `@lptab`, not in the slot-4 types field elaboration
read). Both fixed in `parse.ax` (`struct_of_expr` reads the `@ty:`/`@cast:` wrapper;
`lp_struct_env` adds `@lptab` struct types to a loop helper's field env), pinned by
`fieldelab_tests` (fails on the old seed, passes on both tiers now). Also found, not fixed: a
`let` as the last statement of a loop body crashes the front end with an internal index error
instead of the named "expected expression"; `axc interp-test` prints PASS for a test whose body
hit interpreter errors (seen with an unresolvable import).

### Recommendation: machines as data

Hand-written twins work but their equivalence is a review, not a check. For this corpus the
mechanical export is feasible with one restriction: a machine described as data — variables with
finite domains (int ranges, bools, strings, fixed-length lists of those) and named actions, each a
guard and an update written in a small expression fragment (arithmetic, comparison, boolean
connectives, field and list index, list replace/append/tail) — the fragment `verify.ax`'s VC IR
already nearly covers. From that one description Artex can derive both `next` (all enabled
actions) and the Quint module, and traces can carry action names, which makes the replay exact
instead of sampled. That description is probably the right first-class surface for ADR-0055's
`spec`, with the general `next` function kept as the escape hatch.

### Open

- No oracle for liveness (Quint's simulator has none; Apalache is the path, if it is ever
  installed). Fairness is not implemented; `mc_eventually` is fairness-free and stutter-free.
- The coverage check proves the native search did not miss a state Quint saw; it cannot show
  Quint saw every native state except by count, and says so.
- Hashing is `to_str`, O(size of state) per lookup; a runtime structural hash builtin would
  remove the rendering cost and the float edges.
- Symmetry and partial-order reduction, BMC through the SMT driver, and the `spec` surface of
  ADR-0055 remain unbuilt.

## Implemented (2026-12-13): the receipt per run, and the declared profile `artex-verify-1`

Two of the "Ideas taken from Anneal": one machine-readable statement of what a run established,
and a named fragment the verifier states it covers, with everything outside it reported as such.

### The receipt

Every verdict line the report prints is also a record, made at the line's own call site in
`llvm.ax` from the same verdict and the same rendered text (`rc_add` takes the line it prints
and reads the verdict word back out of it): kind (refinement, call site, assert, lemma,
decreases, loop invariant, failure surface, ε-law, memory token), function, obligation,
position, verdict, engine (`native` with a checked certificate, `z3 only`, `bookkeeping`, none),
the dependency labels the verdict leans on, its "assuming termination" flag, and the exact line.
A check-tier loop invariant that the report only counts gets a record too (certified through its
contract-mode VCs, as before). The blocks the report renders as text only (failure surface,
ε-laws, memory tokens) are parsed back from that text. There is no second analysis.

`rc_finish` sorts the records into three groups:

- **proved**: verdict PROVED with a checked certificate — including a `PROVED modulo …`, which
  then rests on assumed items;
- **assumed**: what proved items lean on that the run did not prove — every label of a `modulo`
  taint (a contract, lemma, assert, measure or ghost contract that is not established, with its
  verdict), the termination of a recursion proved "assuming termination", the integer model
  (unbounded integers; PROVED means "whenever it returns normally"; i64 traps), the builtin model
  of `len` (when a proof's VCs speak of a length), the raw-memory and foreign builtins
  (`mem_*`, `load*`/`store*`, `tag`, `sys_*`, region brackets) a proved function calls, and the
  verdicts accepted without a certificate (PROVED by z3 only, the ε-law floor, the memory-token
  bookkeeping, a `decreases` with no recursive call). Dependencies are followed: a proved item
  using a contract inherits what that contract's own record rests on (a fixpoint, capped at 32
  rounds). The good contracts a stripped-contract proof did not need are still followed — an
  over-approximation, which can only list more;
- **not proved**: REFUTED, UNDECIDED, OUTSIDE PROFILE, UNPARSED, CAN FAIL.

Not listed as assumptions: dropped hypotheses (dropping one weakens what the solver may use,
which is sound; `--cert` lists them under `uses.dropped`).

`ax verify --receipt out.json f.ax` writes `artex-receipt-1`: the profile name; the tool (the
`axc` path, its SHA-256 by `sha256sum`, and `git rev-parse HEAD` of the checkout holding the
binary with a dirty flag from `git status --porcelain` — read at run time, not embedded at build
time); the flags; the SHA-256 of the entry file and of the resolved unit that was verified; oracle
availability (z3 present/absent/disabled; Lean and Quint present/absent, by a lookup only — never
run); the headline and exit status; the three groups; one record per obligation with the
assumed items it rests on. The report's last line is the human summary
(`receipt    N proved (checked), M assumed, K not proved — assumed: …`, at most six names), printed
when the run judged at least one obligation; a unit with nothing to judge is byte-identical to
before.

### The profile

`verify.ax vprof_table` is the single table: 17 rows inside (types `i64`, `Bool`, `Field[p]`,
lengths; arithmetic, `/` `%` by a nonzero constant, comparisons, connectives, calls to spec-eligible
pure fns and to contracted fns; the statement spine, loops through invariants, proof statements;
`fn` contracts, `pure fn`/`spec fn`/`lemma`, `decreases`, unmeasured recursion) and 16 outside
(floats, strings, collection contents, field reads, opaque calls, other builtins, `len` of an
expression, variable divisors, function values, `if`/`match` as a value, constructors, a bare
Bool variable as a predicate, effects, loops without an invariant or with `break`, termination of
loops and mutual recursion, other forms). `ax verify --profile` prints it; the receipt records its
name. It is versioned by name: moving a row means `artex-verify-2`.

A not-proved verdict is split by what it turns on:

| Reason (`smt.ax` verdict) | Verdict now |
|---|---|
| `frag`: the predicate, or a VC term, is outside the fragment | OUTSIDE PROFILE, naming the first outside construct of the predicate (`pf_pred`), else of the VC goal (a variable divisor) |
| `unc` over an unrefined parameter of the function framing the VC | UNDECIDED (inside: add a `where`) |
| `unc` over a length, a contract result (`$r$`), a result whose precondition was not proved (`$u$`), an assert's fact | UNDECIDED |
| `unc` over a value the walk minted for an out-of-fragment construct (`$o$k`, an unconstrained `let`, a pattern bound from a non-fragment scrutinee, a post-loop state name of a loop with no invariant or with break) | OUTSIDE PROFILE, naming it |
| `unc` over a post-loop state name of a loop with an invariant | UNDECIDED (the invariant does not pin it down) |
| `unc` over a call under a handler (`$w$`) | OUTSIDE PROFILE (effects) |
| `noz3`, `z3gaveup`, `z3off` | UNDECIDED |
| `taint` (refuted only under an unproved contract) | UNDECIDED |
| `certbad` | UNDECIDED (INTERNAL ERROR), unchanged |

Naming the construct needs provenance the walk did not keep: every opaque name the contract-mode
walk mints records `[profile row, construct, token position]` under `@opq:<walk>|<name>`, where
`<walk>` (`<fn>|<target>`, set at each walk entry) identifies a deterministic walk, so the names are
exactly the old ones (no VC, query or certificate changed). `vd_class` reads it back for the
obligation's own walk.

**Exit policy.** OUTSIDE PROFILE counts like UNDECIDED (ADR-0155 §2): not proved, exit 0, named
in the headline (`ok, with 1 OUTSIDE PROFILE obligation(s) — not proved`, or `… N UNDECIDED and M
OUTSIDE PROFILE …`; the FAILED headline adds `, M outside the profile`); `--strict` fails on it.
A report with no OUTSIDE PROFILE verdict keeps its old headline bytes.

### Measured

| | result |
|---|---|
| verdict changes, tour + examples (46 files) | none (only the appended `receipt` line) |
| verdict changes, reference snippets + oracle corpus (38 files) | one: `oracle/hard.ax` `vdiv` (`result <= x` over `x / y`) UNDECIDED → OUTSIDE PROFILE |
| z3 oracle gate | 12 files, 270 VCs: 258 agree, 0 RED, 2 worklist, 258 certificates checked, 0 rejected (unchanged) |
| Lean oracle gate | 245 agree, 0 RED, 13 Lean-could-not-prove, 234 replays accepted, 0 rejected (unchanged) |
| verify time, `--no-z3` | tour 1.01 s → 1.01 s; oracle corpus 0.58 s → 0.61 s (baseline relinked at -O2 for the comparison) |
| tests | `receipt_tests` (12): an independent reading of the printed report agrees with the receipt line for line on six units; an unproved lemma under a proved caller is listed as assumed and the caller rests on it; termination, the integer model and the `len` model are listed when used; OUTSIDE PROFILE verdicts, positions, exit policy; the JSON |

### Found along the way

- `docs/reference/snippets/verification_15.ax` (`pure fn count_down ... decreases n`) prints
  `PROVED [native, checked] modulo the contract of `count_down` as used in ghost code ...` at
  490c59b, before this work; the reference shows plain PROVED. A spec-eligible pure fn's
  run-time recursive call is now a term whose request leans on `@t:count_down`, which the
  stratified admission does not grant. Left as found; the receipt shows the assumption.
- `where` cannot hold a lambda: its parameters read as unbound names (`AX0003`). A pure
  higher-order function is called in a specification with a named `pure fn`.

### Open

- Hypotheses dropped by the solver and the length-filter drops are in `--cert`, not in the
  receipt.
- The tool commit is read from the binary's checkout at run time; a binary copied elsewhere
  reports none. Embedding it at build time needs a rebuild-script hook.
- An OUTSIDE PROFILE from a VC term (a variable divisor reached through the body) names the term
  but has no source position.

## Implemented (2026-12-13): the replay check and the fuzz gate (the verify-walk lane)

### Why

The first application (`apps/ledger`) and a documentation audit found correct code REFUTED
`[native, checked]`. Every case had one cause: the walk that BUILDS obligations (`verify.ax
sw_go`) lost path information — a condition written with `&&`/`||`/`!` or bound to a Bool
`let`, a branch ending in a `-> Never` operation read as a value, `if`s and `:=`s in loop bodies,
the facts of a nested `if` at its join, a match arm not knowing the earlier arms failed. The
engines, the certificate checker and both oracles only ever see the obligation the walk built,
so none of them could notice: the certificate of a wrong obligation is a good certificate.

### The walk (fixes; ADR-0158/0161 open items)

Branch conditions become a [then-fact, else-fact] pair by De Morgan with short-circuit order;
a path that never returns (panic, exit, `assert(false, ..)`, a mult-0 operation, a call to a
`-> Never` fn whose body never returns — a greatest fixpoint over the declared set) holds
`1 <= 0`; a `let` bound to an if/match/block is a sub-walk whose live leaves are joined as a
disjunction (≤ 8 leaves), which is also the join of a statement-position `if`; later match arms
carry the negation of earlier ones; a run-time `assert(c, ..)` leaves `c`; loop invariants may
name any helper parameter (state or a name the loop does not assign), substituted positionally
at entry, self-call and join. Contract requests under an `∨` are hoisted when ghost ("@t:") and
dropped when run-time (a permission removed only weakens). A condition or arm the walk cannot
state appends a LOSSY marker (`["unsupported", "lossy:<id>"]`) to both paths: every engine drops
an unsupported hypothesis and, having dropped one, may not refute — the report names the
construct (OUTSIDE PROFILE, `vd_class` "lossy").

### The replay check (`verify.ax rp_run`, `llvm.ax rf_line`)

Every native REFUTED postcondition of a fn whose parameters are all `i64` is RUN on the
counterexample (the witness of the first refuted VC, completed with 0 for names it leaves out)
by a small evaluator of the integer fragment: Artex's truncating `/` and `%`, comparisons,
short-circuit `&&`/`||`, if/match on integers with guards, `let` (ghost asserts skipped, lemma
calls 0), calls to other unit fns, the loop helpers' carrier lists (`list`/`push`/`get`/`len`),
panic/exit/assert/mult-0 ops as deaths; caps 200000 steps and call depth 400; any magnitude past
2^60 or any other form is "no conclusion". If the run returns a value satisfying the
postcondition, or does not return, the verdict becomes `UNDECIDED (INTERNAL ERROR: the refutation
does not replay: running `f` on the counterexample a = 3 returns 3, which satisfies the
postcondition …)`, the box counts it ("rbad"), and the run fails `verify FAILED: INTERNAL ERROR —
N refutation(s) did not replay`. It lives in `ax verify` itself so users are protected, not only
the suite. Cost: only on REFUTED postconditions, one evaluation each (tour verify time is
unaffected by it — the tour has none). `AX_VERIFY_CEX=1` prints the replayed input as a `cex`
line (the fuzzer reads it; user lines are unchanged). Not replayed: call-site, assert and lemma
refutations, and fns with a non-`i64` parameter (no faithful integer witness) — documented gaps.

### The fuzz gate (`scripts/ax-verify-fuzz.sh`, `tests/fuzz/verifywalk_gen.ax`)

A generator written in Artex emits per seed 16 branchy functions and 4 loops with contracts plus
a run-time twin (never-returning expressions replaced by a sentinel; each invariant checked at
every loop head) whose `main` runs each function over a grid (parameters in -4..4 under their
`where`s). RED: PROVED with a violating grid input; REFUTED with none (unless the replayed
counterexample lies outside the grid); a withdrawn refutation; a rejected certificate; a crash.
Seed corpus `tests/fuzz/verifywalk_seeds.txt` (15 + 3 regression seeds, ~360 functions, ~20 s).

| run | functions | PROVED | REFUTED | UNDECIDED / OUTSIDE | RED |
|---|---|---|---|---|---|
| seeds 1-400, before the two fixes below | 7940 | 2926 | 940 | 4023 / 49 | 2 cert rejected (+1 earlier in seeds 1-60) |
| seeds 401-767, after fixes (1)(2) | 7274 | 2862 | 771 | 3583 / 57 | 1 cert rejected → fix (3) |
| corpus (19 seeds) and seeds 768-~1100, after fix (3) | 379 + ~7000 | | | | 0 |

Measured: the corpus gate takes ~21 s; tour `ax verify --no-z3` 0.79 s → 0.87 s (10 files; the
cost is the walk's extra conversions and the per-run module-position table, not the replay);
z3 oracle 13 files / 307 VCs, 295 agree, 0 RED, 295 certificates checked, 0 rejected; Lean
oracle 282 agree, 0 RED, 268 replays accepted, 0 rejected.

Found by the fuzzer and fixed: (1) `cert.ax` expanded ground atoms (`0 <= 0`, `a == a`) into
cases the solver had decided, so a join full of them passed the checker's 4096-case cap while
the solver's split stayed under 16 — the checker now decides ground atoms as `lia.ax dnf_le`
does (a false one removes the case, a true one is dropped; sound: every model satisfies a
remaining case); (2) `lia_witness` left a name of an untaken disjunct unassigned, so the checker
rejected a REFUTED certificate — the witness is completed with 0 and re-checked; (3) `lia.ax`
keyed a quotient by the dividend's TEXT, so `a % 2` and `(a - 0) % 2` on one path got two defs
over one linear form, which `cert.ax find_div` merged — a PROVED certificate "covered by no leaf";
quotients are now keyed by the linear normal form, as the checker looks them up. (Also, a binder a
join defines in every disjunct counts as determined for the REFUTED/UNDECIDED anchoring, `smt.ax
eq_defs`.) Never found: a
PROVED with a violating input, or a false REFUTED, after the walk fixes. Not caught by this
fuzzer (by construction): call-site obligations, Bool parameters, collections.

### Also in the lane

The coefficient guard (`lia.ax vc_big`: a comparison of magnitude past 2^32 is declined —
UNDECIDED "coefficient out of range" — before any fixnum arithmetic; cert.ax's 2^60 bound is
thus never reached by the producer); conjunctive postconditions split into one VC per conjunct;
the `pure fn` + `decreases` modulo label (the duplicate ghost request of a run-time application
is not added); `@t:f` entries for spec fns named in parameter `where`s (call-site preconditions
may mention them); positions mapped to the module file (`path:L:C`); loop-helper failure
surfaces under the enclosing fn's row; can-fail witnesses counted apart on the `certs` line;
`--cert`/`--receipt` honoured next to `--lean`/`--oracle`.

## Owner rulings on state machines as data (2026-12-19; design in docs/design/machines-2026-12-19/)

- **Data first, then syntax**: a machine is a library value with an inspectable expression
  type; the block form is sugar over it.
- **Apalache is installed** (0.62.4, fetched by `quint verify` on 2026-12-19), so the Quint
  oracle can decide bounded HOLDS and temporal properties instead of only failing to
  contradict. The gate skips loudly where it is absent.
- **Keyword: `machine`** (owner, 2026-12-19, after seeing the alternatives `spec`, `model`,
  `protocol`, `system`, `automaton`, `process`).

