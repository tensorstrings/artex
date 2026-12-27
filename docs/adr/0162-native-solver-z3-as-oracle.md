<!-- fable-5.2 · 2026-12-12 · context: the owner ruled in session that anything Z3 does for
     Artex must be built in and first-class; Z3 is installed only as a means to judge the
     native solver. This ADR records that ruling and the mechanism proposed to serve it. -->

# ADR-0162: The native solver is the prover; Z3 is the oracle it is judged against

- Status: principle accepted (owner, 2026-12-12); mechanism (§2–§4) implemented 2026-12-12 (see
  Implemented), pending owner review
- Date: 2026-12-12
- Refines: ADR-0099 step 3 (the Z3 subprocess driver), ADR-0155 (verdicts), ADR-0158, ADR-0161
- Serves: VISION §2.5 (proof is first-class), ADR-0068 (full Artex, no foreign substrate)

## Context

`ax verify` discharges obligations with a built-in solver (`lia.ax`, linear integer
arithmetic by Fourier–Motzkin with case splits) and escalates what it cannot decide to a `z3`
subprocess when one is installed (`smt.ax`). Measured on 2026-12-12 with Z3 4.13.3: non-linear
goals (`x * x >= 0`, `x * y >= x` under `1 <= x, y`) are PROVED or REFUTED only through Z3;
`%` goals are not sent and stay UNDECIDED. So the same program verifies differently on a
machine with Z3 and one without, and part of the proof story lives outside the language.

## Decision

1. **Principle (owner).** Every obligation Artex can discharge, it discharges with a solver
   written in Artex. Z3 is not a dependency of any verdict; it is kept as an independent
   judge of the native solver.
2. **Verdicts come from the native solver.** Each verdict line names the engine. Until the
   native solver covers a fragment, a Z3-only result is printed as such
   (`PROVED by z3 only`), so the gap is visible and a report is reproducible by reading it.
   The end state is that the default `ax verify` never calls Z3.
3. **The oracle gate.** A test gate runs a corpus of obligations through both engines and
   compares. A disagreement between PROVED and REFUTED in either direction is red: one of
   the two is wrong. "Z3 decides, native does not" is not red; it is the ordered worklist
   for the native solver. The gate is skipped, loudly, where Z3 is absent.
4. **Growth order for the native solver**, by what the language's own programs need:
   `%` and `/` by constants (linearizable); products of a variable with a bounded or
   sign-known variable (case analysis and interval reasoning); then non-linear polynomial
   reasoning. Each step lands with oracle-gate cases.

## Honest limits

Non-linear integer arithmetic is undecidable; Z3 itself gives up on it routinely. "Everything
Z3 does" therefore means the fragments Z3 decides in practice on Artex obligations, as
measured by the oracle gate — not completeness. UNDECIDED stays a first-class, non-failing
verdict (ADR-0155).

## Open

- ~~The SMT query file is a fixed path in `/tmp`~~ — resolved: per process (Implemented, §2).
- ~~Whether the native solver should emit checkable proof certificates, so a PROVED can be
  re-checked by a small independent checker.~~ Decided and built: ADR-0164 step 1.

## Implemented (2026-12-12)

### 1. The engine on every verdict

Every PROVED/REFUTED line names its engine: `PROVED [native]`, `REFUTED [native] (…)`, or
`PROVED by z3 only` / `REFUTED by z3 only (…)`; the modulo and recursion forms carry the same
marker (`PROVED [native] modulo …`, `PROVED [native] (assuming termination …)`). The summary
lines count the engines apart — `refine N fn refinement(s) proved (a native, b by z3 only)`,
`callsite d/n … discharged (a native, b by z3 only)` — and the FAILED headline adds
`(k by z3 only)` when a refutation came from z3. The failure-surface line says `(native)` or
`(z3 only)`. `ax verify --no-z3` (or `AX_NO_Z3=1`) turns escalation off; the undecided reason
then reads `the native solver cannot decide it; z3 escalation disabled` and a note says so.
Flags may appear in any order around the file; `--strict` is unchanged.

### 2. The oracle gate

`ax verify --oracle f.ax` decides every VC of every obligation (refinements, call sites, the
failure surface) with both engines independently and prints `oracle <obligation>#<i> <native>
<z3>` (P/R/U; z3 `-` when it is not sent). The comparison is per VC, the formula both engines
decide — not per report line, whose wording also depends on anchors and taint.
`scripts/ax-oracle.sh` runs it sequentially over `compiler/selfhost/tests/oracle/*.ax` (linear,
`!=`/`||`, `==`, `len`, composition, recursion, products, `%`, `/`, and a `hard.ax` of shapes at
the edge): P against R is red (exit 1), as is a crashed run; "z3 decides, native does not" is
the printed worklist; "native decides, z3 does not" is listed. It skips with exit 0 where z3 is
absent, and is one more step of `scripts/ax-test.sh`.

The query and the answer live in a new private directory (mode 0700) under `$TMPDIR` (else `/tmp`), removed after use
(`listops.ax` `priv_dir`, artex-69p); z3 runs with `-T:5`.

Auditing the SMT side as trusted code found:

- **`!=` was serialized with one `)` too many** (`(not (= a b)))`). Every query with a `!=`
  hypothesis or goal was a z3 parse error, read as UNKNOWN — so z3 had never decided a `!=`
  obligation. Fixed; pinned in `smt_tests`.
- **Division semantics.** Artex `/` truncates toward zero and `%` takes the dividend's sign, on
  both tiers (measured: `-7 / 3 = -2`, `-7 % 3 = -1`, `7 / -3 = -2`, `7 % -3 = 1`). SMT-LIB
  `div`/`mod` are Euclidean. The translation is `t / d = (ite (>= t 0) (div t d) (- (div (- t)
  d)))`, `t % d = t - d·(t / d)`, and only a nonzero constant divisor is sent (division by zero
  traps in Artex and is uninterpreted in SMT-LIB). Before, `/` and `%` were not sent at all.
- **A z3 `sat` over a weakened query was trusted.** Unsupported hypotheses are dropped before
  the query; a model of the weaker query need not satisfy the dropped one, yet `sat` led to
  REFUTED. Latent — the SSA walk rarely let an unsupported hypothesis through — but now a `sat`
  counts only when no hypothesis was dropped.
- **Length hypotheses differed.** lia keeps the length facts that bound a length from below;
  z3 got none. z3 now gets exactly the ones lia keeps (`len_upclosed`). z3's refutation over a
  length is still withheld, as lia's is.
- `smt_vars_term` did not descend into `/`/`%`, so their variables went undeclared.

### 3. The native solver (`lia.ax`)

A VC with `/`, `%` or a product of two non-constant terms is lowered before Fourier–Motzkin
(`nl_lower`); any other VC takes exactly the old path.

- **`/` and `%` by a constant** (|k| <= 2^31, at most 4 per VC): a fresh quotient q with the
  exact truncating side condition `(t >= 0 ∧ 0 <= t - |k|q <= |k|-1) ∨ (t < 0 ∧ -(|k|-1) <= t -
  |k|q <= 0)`; `t / k` is q (or -q), `t % k` is `t - |k|q`; constant by constant is folded. The
  quotient sorts last so FM eliminates it last and GCD tightening sees `k·q = …` (eliminating it
  first lost `x % 2 == 0 ⇒ x != 1`; measured). A variable divisor stays outside the fragment.
- **Products** (at most 4 atoms per VC): an atom variable plus facts true of every integer
  product under the hypotheses — McCormick inequalities from factor bounds obtained by FM
  projection (which yields the sign rules: `x >= 0 ∧ y >= 1 ⇒ xy >= x`, non-negative ×
  non-negative, etc.), the integer square facts `a² >= 0, a, -a, 3a-2, -3a-2`, and an exact case
  split when a factor ranges over at most 7 values. Bounds above 10^4 in magnitude are not used.
- **Integrality.** The lowering of `/`/`%` is exact, so ℚ-UNSAT of the lowered system is ℤ-UNSAT
  of the original. An atom is an abstraction, so the check-tier `discharge_lia` never reports
  INVALID for a lowered VC.
- **REFUTED rests on an evaluated input.** The verify tier's `discharge_native` runs, after an
  UNKNOWN, a counterexample search (`cex_find`): FM-witness candidates from each case of the
  lowered system, then a grid over the free variables (values 0, ±1, ±2, ±3 and the VC's
  constants c, c±1; at most 6 free variables and 4096 candidates), equation-defined variables
  derived by evaluation. A candidate counts only if every hypothesis evaluates true and the goal
  false, with the runtime's own arithmetic (`cex_check`), values bounded by 2^40 (factors by
  2^30) and division by zero excluded. A VC over a length is never refuted this way.
  *Changed 2026-12-27 (artex-xdie):* a REFUTED of the linear core rests on `cex_find` too. The
  core had refuted systems of equations for which the search, with an elimination of its own (a
  lower cap, no gcd step), found no input: an INTERNAL ERROR. The search now repeats the core's
  eliminations, so an exact case always gives a model; values go to 2^60, the bound of `cert.ax`.
  Where no input can be shown (the models lie beyond 2^60, or a hypothesis speaks of a length)
  the obligation is UNDECIDED.
- **Robustness found by randomized runs.** FM is capped (a set past 400 constraints or a round
  past 4000 pairs gives up as satisfiable-inexact), and an elimination pair whose combination
  could leave ±2^60 is skipped and marks the round inexact: before, both could kill the
  compiler (a generated 4-quotient VC exhausted the stack; i64 overflow traps).

### Measured

Oracle corpus, 10 files, 160 VCs (the "before" native solver is the f7bfab9 `lia.ax` behind the
new driver and SMT side):

| | agree | RED | worklist | native-only | undecided by both |
|---|---|---|---|---|---|
| before | 115 | 0 | 41 | 0 | 4 |
| after | 154 | 0 | 2 | 0 | 4 |

The 41 before were every `/` (8), `%` (13, incl. 3 call sites) and product (20, incl.
`hard.ax`'s `negneg`, `floor2`, `tri`, `amgm`, `far`) obligation. The 2 after are `hard.ax`'s
`amgm` (`x² + y² >= 2xy` needs the square of a difference) and `far` (`x² != 10^6` under
`x >= 0`: the counterexample 1000 is outside the search). The 4 undecided by both are length
obligations (a length is never refuted; a literal list's length is unknown). Randomized
corpora (2520 VCs over `+ - *`, `/`, `%`, `&&`, `||`, `!=`): 0 RED throughout; on the first
1120, worklist 840 before and 31 after. No PROVED/REFUTED disagreement was found in either
direction at any point.

`docs/tour` and `compiler/examples`: no verdict changed (every refinement there is linear).
Verify time on the tour: 0.86 s before, 0.88–0.89 s after (10 files, noise). On the product/
`/`/`%` corpus files the native verdicts are 3–5× faster than the z3 escalations they replace
(e.g. `products.ax` 0.26 s → 0.05 s).

### Changed from §2–§4

- §2: the default `ax verify` still calls z3 for what the native solver leaves UNDECIDED; the
  end state (never calling it) is not reached while the worklist is non-empty.
- §3: the gate compares per VC rather than per report line (see above), and also fails on a
  crashed run.
- §4: products got bound/sign facts and bounded splits but not general polynomial reasoning;
  a bounded counterexample search was added so non-linear REFUTED no longer depends on z3.

### Open

- The native worklist: counterexamples outside the grid and the FM witness (`hard.ax` `far`,
  `sos.ax` `no_disc`), a square of a form in degree-2 monomials the obligation does
  not name (`sos.ax` `cauchy_full`: `(a*y - b*x)^2`), products
  with factors bounded only beyond 10^4, more than 4 quotients in one VC, variable divisors.
- ~~Squares of differences / sums of squares (`amgm`).~~ Done 2026-12-25, see the next section.
- ~~The new PROVED paths are not certified by the Farkas/cutting-plane checker (it re-lowers the
  linear VC only); certificates for lowered VCs would need the side conditions in the kernel.~~
  Resolved by ADR-0164 step 1: every native PROVED (linear, case splits, `/`, `%`, products)
  and REFUTED carries a certificate that `cert.ax` checks on every `ax verify`, with the
  division side condition and the product facts as checked certificate items.

## Implemented (2026-12-25): sums of squares

`x*x + y*y >= 2*x*y` needs `(x - y)^2 >= 0`, a fact about no single product. `lia.ax` `sos_try`
is a last attempt on a VC with a product, run only after every earlier attempt failed, so a VC
that already proved is decided by the same steps as before.

**Method.** Products are distributed into monomial atoms (at most 12). Facts `L*L >= 0` and
`L1*L2 >= 0` are added, each linear in the monomials, and Fourier–Motzkin finishes.

- *Completing the square.* A case of `hyps ∧ ¬goal` is a list of atoms `P <= 0`. It is impossible
  if a non-negative combination of the `P` equals squares plus a positive constant. `sq_ldl` runs a
  fraction-free LDLᵀ elimination on the integer matrix of a quadratic (homogenized, so linear and
  constant terms are included) and returns the squared forms. It is applied to each quadratic atom
  alone, then to pairs `P_i + λ·P_j` and `λ·P_i + P_j` for λ in 1, 2, 4, .., 32 (the S-procedure
  with one hypothesis). Local names defined by an equality are substituted away first.
- *Fixed candidates*, when that is not enough: `(x ± y)^2` for each monomial `x*y`, `(2x ± 1)^2`
  for each `x*x`, and pairwise products of at most 6 linear bounds, including the negated goal
  when it is a single case (`0 <= y ∧ x*x <= y*y ⇒ x <= y` needs that).
- *Integers.* An atom is divided by the gcd of its coefficients and its constant rounded up. The
  square of an odd form therefore gives the integer fact: `(2x - 5)^2 >= 0` is `x*x - 5x + 6 >= 0`.

**Completeness.** With no hypothesis and a single-comparison goal, a quadratic that is non-negative
over the reals always has the decomposition the elimination finds, so it is proved within the size
limits (12 monomials; squared forms up to 2^20, matrix entries up to 2^30). Goals that need a
hypothesis are covered only by the multipliers and products listed above.

**Measured.** Oracle corpus with `tests/oracle/sos.ax` added (21 true, 12 false obligations):

| | VCs | agree | RED | worklist | undecided by both |
|---|---|---|---|---|---|
| before | 351 | 319 | 0 | 22 | 10 |
| after | 351 | 338 | 0 | 3 | 10 |

Randomized quadratics (1440 VCs, one to three variables, about half with hypotheses): 0 RED, no
rejected certificate, worklist 500 before and 49 after (29 z3-PROVED, 20 z3-REFUTED), and 3 proved
natively that z3 left undecided. `ax verify --no-z3` on five of the older corpus files (`products`,
`proof`, `specfn`, `hard`, `walk`) took the same time within 0.01 s.

**Out of reach.** Two multipliers at once, or one that is not a power of two up to 32; integer facts
that hold only because no lattice point falls in the region where the quadratic is negative;
products of an equality with a variable; general degree-4 decompositions (a square over the names
of `x*x` and `y*y` works, Cauchy–Schwarz over four variables does not: `(a*x)*(b*y)` and
`(a*y)*(b*x)` are different atoms).
