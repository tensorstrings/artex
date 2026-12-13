<!-- fable-5.2 · 2026-12-13 · context: after ADR-0162 (Z3 as oracle for the native solver) the
     owner extended the same principle to Lean and Quint, and pointed at Google's Anneal
     (Rust verified in Lean 4, public alpha 2026-12-08) as a source of ideas. Direction only;
     nothing here is built. -->

# ADR-0164: Lean and Quint are oracles too — proofs and models are native, judged from outside

- Status: direction accepted (owner, 2026-12-13); step 1 (certificates, native checker, Lean oracle) implemented — see the end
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
- How an Artex effect handler or state machine maps to a Quint module.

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
~60 are the format comment; the producer is ~265 lines of `lia.ax`.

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
- The receipt-per-run idea (Anneal): `--cert` is a first piece; assumptions and the overflow
  footer are not yet in it.
