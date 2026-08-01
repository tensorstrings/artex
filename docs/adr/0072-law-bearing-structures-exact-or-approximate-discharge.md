---
status: proposed
---

# Law-bearing structures: routing a law obligation to an exact or a sampled-approximate discharge tier

**Status: Proposed** — first mechanism slice of the "first-class structure" this language is built on
(ADR-0005). Spike `artex-yiu.9`. Realized data-level in `compiler/selfhost/laws.ax` +
`laws_demo.ax`; surface syntax is deliberately out of scope (see *Consequences*).

> **Spike landed (artex-yiu.9).** A `Monoid` structure — operations `combine`/`unit` bearing the
> associativity + left/right-unit **laws** — is instantiated four ways, and the *same* law text is
> discharged through two tiers selected by the carrier. `ax run selfhost/laws_demo.ax` returns 100:
> `Monoid[Int]` under `+`/`0` has all three laws **proven** (exact tier) and routes to `exact`; a
> bogus `combine = −` is **refuted** with the imbalanced counterexample variable `c`; `Monoid[Float]`
> under `+`/`0.0` **holds-to-δ** (approx tier) and routes to `approx`; a bogus `combine = avg`
> (averaging) is **violated** on every one of 64 samples. The exact tier is anchored in the Rust
> suite (`self_hosted_law_bearing_structures_exact_tier`); the float/approx tier is native-only
> (the tree-walk interpreter has no float builtins) and gated by the native `ax run`.

## Context

ADR-0005 resolved *what* a structure is — a **first-class structure = carrier + operations +
law-evidence** — and settled that laws "ride along as proof-evidence fields … dischargeable on the
Verification gradient." It did not say *how* a law is discharged, and it presumed the exact end of
that gradient (SMT / promotion to Lean). But the numeric core (ADR-0052 floats; the deviation-bound
line of the defect grade, spike `artex-8rw`) has laws that hold only *approximately* — IEEE `+` is
associative only to within rounding, never exactly — so the exact machinery (`vc.rs`/`verify.ax` →
SMT/`proofck`) returns *refuted* on a law that is true-to-δ and genuinely useful. A structure whose
only verdict is "exactly holds / refuted" cannot describe a float monoid at all.

The verification substrate already routes by a classifier: `Modality::Universal | Existential`
(`vc.rs`) picks SMT vs ZK; `RefinementCheck::Skipped` is the current escape when a goal leaves the
decidable fragment. There is a natural exact leaf in the self-hosted tier — `proofck.ax`'s
`kernel_checks` over `lia.ax`'s Farkas/witness checkers, the same path `units.ax` discharges a
domain obligation through. What did **not** exist is any sampled / bounded-numeric check: no
`proptest`/RNG anywhere in the tree (confirmed greenfield).

## Decision

A **law becomes a universally-quantified obligation** `∀ vars. lhs == rhs` when a structure is
instantiated (each operation inlined to the instance's concrete body over the law's bound
variables), and the obligation is **routed to one of two discharge tiers by the carrier's
decidability**:

- **Exact tier** — a decidable carrier (integers; the operations linear over `+ − ×`). The equation
  is decided by a **canonical linear normal form**: normalize both sides to `const + Σ cᵢ·varᵢ` and
  compare. This is *sound and complete* for the linear-equality fragment (normalization is
  canonical — the same fact the LIA leaf in `lia.ax`/`proofck.ax` rests on), so the searcher and the
  checker coincide and no Farkas certificate need be hand-built. Verdict is **`proven`**, or
  **`refuted`** with the counterexample variable carrying the residual imbalance (the first nonzero
  coefficient of `lhs − rhs`). A carrier that is nominally decidable but whose law is *nonlinear*
  (a var·var or a division) falls through to the approx tier.

- **Approx tier** — a float / nonlinear carrier where exact discharge does not apply. The law is
  checked by a **sampled property-test runner**: evaluate both sides over N assignments drawn from a
  **deterministic** LCG (fixed seed — so the demo is reproducible *and* the self-host fixpoint stays
  byte-identical across builds) and accept iff `|lhs − rhs| ≤ δ` on every sample. Verdict is
  **`holds`** (associativity-holds-to-δ), or **`violated`** with the count of witnessing samples.

The **routing is legible**: `tier_of(law, instance)` reports `exact`/`approx`, exactly as `units.ax`
reports a domain's decidability grade (ADR-0065). This is the sense in which a grade "is one more
thing a law carries": *which tier discharged it* is itself reportable evidence.

## Why this shape

- **It matches the two ends of the Verification gradient the language already has** — the exact leaf
  is `proofck`/`lia` (ADR-0046/0054), the approximate end is new but is the operational reading of
  the deviation-bound line of the grade quantale (`artex-8rw`): δ *is* an ε-metric tolerance. Routing
  by decidability is the same move `Modality` and `RefinementCheck::Skipped` already make.
- **Both tiers must reject as well as accept.** A law checker that only ever says "holds" is worse
  than none — it launders unsound instances. The spike pins refutation on both sides: `combine = −`
  is refuted exactly (with a counterexample), `combine = avg` is refused by sampling (with
  witnesses). This is the `units.ax` discipline (a tampered proof *quarantines*) carried to laws.
- **Data-level first, on purpose.** Proving the *mechanism* (law → obligation → route → discharge)
  needs no new surface syntax, so the frozen stage-0 grammar (ADR-0071) and the self-host fixpoint
  are untouched — the same reason `units_demo` drives its domain via helper records rather than new
  tokens.

## Consequences

- **Surface syntax is a separate step — its first slice landed (artex-d43o).** `structure Monoid { }`
  declarations and trait bounds `[T: Monoid]` are **native-only** surface: per ADR-0071 the stage-0
  seed parser is frozen, so this is added to `selfhost/parse.ax` + `typeck.ax` only and validated by
  the fixpoint + `.ax`-level tests, not host agreement. The landed slice is **parse + elaborate +
  well-formedness**: a `[T: Bound]` header parses (the bound is skipped from the type-param name list
  and recorded under a sparse `@bounds:NAME` ftable key — records stay 8-slot, so the fixpoint is
  untouched), a `structure Name { }` declaration registers `@structure:Name` (name-only; the body
  and its laws stay data-level in `laws.ax`), and the typeck gate requires every bound to **name a
  declared structure** — `[T: Bogus]` is `unknown structure bound \`Bogus\` on type parameter \`T\``.
  Under erasure a bound never changes a body's type, so a bounded generic still runs (`id[T: S]` is
  the identity).
- **Call-site membership dispatch landed (artex-poup).** `instance S[Carrier] { }` declarations
  register `@instance:S:Carrier`, and `tc_call` — once jv9.7 inference binds a bounded type-param
  `T:=Carrier` from the arguments — requires that instance to exist: `combo("a","b")` on
  `combo[T: Monoid]` with only `instance Monoid[i64]` declared is `no instance of \`Monoid\` for
  \`Str\``. A param that never reaches a concrete type (stays `TyAny`) imposes **no** obligation —
  the Boundary stays permissive, exactly as jv9.7's inference does, so erased/dynamic calls are
  unaffected. This is *existence* membership.
- **Instance LAW discharge landed (artex-g57m).** A `structure` body now carries its laws
  (`law NAME: L == R`, parsed to `@slaws:S`) and an `instance` body its op definitions
  (`op(params) = expr`, parsed to `@iops:S:Carrier`). At check time every declared **integer-carrier**
  instance is discharged: for each law, the instance's op bodies are inlined into `L` and `R` and the
  two sides are compared in **linear normal form** — the compiler-native realization of this ADR's
  EXACT tier, decided over *all* integers (not sampled). `instance Monoid[i64] { combine(a,b)=a+b
  unit()=0 }` is accepted (assoc/lunit/runit proven); `combine=a-b` is `instance Monoid[i64] violates
  law \`assoc\``; `unit()=5` violates `lunit`. Rather than couple the compiler unit to `laws.ax` (which
  would drag in its float approx-tier and the host-parity question), the check is a **fresh, float-free
  LNF over the AST** with a fused inline-env (no AST reconstruction) — `laws.ax` stays the canonical
  full engine (it also owns the sampled APPROX tier). Its deferred half — nonlinear laws and float
  carriers — landed as the next bullet (artex-jv9.9).
- **Approx-tier discharge at compile time landed (artex-jv9.9).** The deferred half of g57m. When the
  exact-linear tier is inconclusive — a **nonlinear** law (`a·b`, a division) or a **float carrier** —
  the instance is now discharged by a **float-free exact-rational sampled property-test** inside
  `typeck.ax`: each law's free variables are sampled as rationals (`num/den` i64 pairs, deterministic
  LCG), both sides are evaluated in exact rational arithmetic over the inlined op bodies, and the law
  is **refuted** iff `lhs ≠ rhs` on any sample (accepted = *holds on N samples*, a strictly weaker
  grade than exact `proven`). Two design points make this the right realization rather than lifting
  `laws.ax`'s IEEE sampler into the checker: **(1) rationals, not IEEE floats**, keep the check
  identical across every engine that runs `typeck.ax` (native `axc`, the bytecode VM, the fixpoint) —
  the tree-walk's separate `_bits` float ABI never enters, preserving g57m's "float-free at typecheck
  time" invariant and the byte-for-byte fixpoint; a native-only IEEE anchor would instead **split the
  well-formedness judgment by engine** (accept-here / reject-there), which a compiler's judgment must
  never do. **(2)** exact rational arithmetic answers the **algebraic** law question with **no rounding
  noise, so no δ** — it asks "did the author write an associative operation," not "does IEEE rounding
  break it" (the latter is a separate numerical-stability grade). The exact-linear tier is
  **carrier-agnostic** (integer-coefficient linear identities hold over ℤ and ℝ alike), so `f32`
  reuses it for the linear laws and the rational sampler covers only the nonlinear residue; a float
  literal (`0.0`) is parsed to its exact rational rather than through any IEEE builtin.
  `instance Monoid[i64] { combine=a*b+1 }` and the averaging `instance Monoid[f32] { combine=(a+b)/2 }`
  are now both **refused** naming `assoc` (`… violates law \`assoc\` (approx: sampled counterexample)`),
  while a lawful `Monoid[f32]` under `+`/`0.0` is accepted — verified end-to-end through native
  `ax check`. **Sound one-way:** exact arithmetic never *falsely* refutes a lawful instance; it may
  miss an off-sample violation (property-testing is incomplete), which is exactly why "holds" is a
  weaker grade than "proven." A latent g57m bug was fixed in passing: `lk_lnf`'s add/sub path read a
  nonlinear operand's coefficient unguarded — harmless for i64 (units are integer literals) but an
  `f32` `unit()=0.0` inlines a nonlinear `fval` node, so it now guards and falls through to the
  sampler, mirroring `laws.ax`'s `lnf`.
- **The exact tier is a decision procedure, not a certificate check.** For the linear-equality
  fragment that is sound and complete and needs no proof term; a *larger* fragment (nonlinear-but-
  decidable, or connective structure above the arithmetic leaf) would route back through
  `proofck.ax`'s `kernel_checks` with a real certificate, as `units.ax` does. The seam is the same.
- **The approx tier is sampling, not a proof.** `holds` is "no counterexample found in N samples to
  tolerance δ" — a bounded-confidence verdict, honestly weaker than the exact `proven`. A *proof* of
  an approximate law (a symbolic `|lhs − rhs| ≤ δ` over ℝ) already has a home on `vc.rs`'s real-sorted
  `discharge_smt_real` path; wiring the approx tier to *also* emit that symbolic obligation (sample
  to find a witness, then prove the bound when none is found) is the natural next rung.
- **δ, sample count, and the sampler are fixed constants** in the spike (δ = 0.01, N = 64, one LCG).
  A real surface must let a law *declare* its tolerance (the deviation-bound grade, `artex-yiu.5`) and
  must widen sampling beyond a single fixed seed. Named as open, not hidden.
- **Host-tier limitation surfaced and fixed (artex-yq2m).** The Rust JIT's compiled→dynamic scalar
  boundary marshals ≤3 args (`scalar::MAX_SCALAR_ARITY`); a 4-arg scalar kernel *entered from the
  interpreter* (`invoke_scalar`) tripped it. Fixed by scoping the cap to the **interpreter entry** —
  `has_scalar` refuses to cross into a >3-arg kernel (the interpreter then runs it directly, always
  correct) — while keeping >3-arg fns fully scalar-**compiled** as valid compiled→compiled `func.call`
  targets (any arity). A blanket exclusion from classification was the wrong first cut: it demoted the
  self-hosted lexer/parser's own 4-arg kernels and regressed the fixpoint tests. Host residue the
  substrate endgame (ADR-0068) deletes regardless.
