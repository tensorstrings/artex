<!-- fable-5 · 2026-08-07 · context: bead artex-tizg S2 (the shape-refinement enabler for the
     linalg pack). Produced by the nat-params research dossier, a design draft, and one
     adversarial critic (ninth design of this project reshaped): confirmed all five draft
     fork positions WITH TEETH, broke the coercion (the vec-birth hole), probed both filed
     footguns worse than filed (584h falsely rejects dim-generic indexing; guv4 swallows
     blocks in statement position), and discovered artex-ct6w (call-site where-discharge
     does not exist at all — pos(-5) passes check AND verify). Probes /tmp/natcrit.
     Design ACCEPTED. -->
---
status: implemented (slices N1–N5, 2026-08-07; commits d27f59d, 733e543, b579ec7, e5366f2 + the N5
  Mat/matmul landing. Deviations from the letter, none from the spirit: the obligation channel
  rides the tc walk inline (the probed-cheaper route — zero new walks, zero new keys, measured
  zero check-time cost on no-dims code); the cast's wrapper-witness rides list packing (a bare
  [int, ptr] pair is runtime-indistinguishable from a 2-list, so wrapper conversion stays a
  vec.ax concern); vec_new/mat_new take their dim as an ordinary TERM argument that is
  simultaneously the type index and the allocation size (sound by construction — no explicit
  nat-application surface needed for v1); matmul's triple loop is spelled as the core recursion
  loops desugar to (a for-statement's hoisted helper drops param types — the documented v1
  limit, filed as a side-find).)
---

# Type-level nat parameters with LIA unification

`fn matmul[M,K,N](a: Mat[f32,M,K], b: Mat[f32,K,N]) -> Mat[f32,M,N]` — the shared K a
check-time fact, a wrong call a positioned error naming the mismatched dim. Nat params
extend the existing (jv9.7) generic header: slot-7 names, inference at call sites,
erasure — with a dim-binding domain beside the Ty domain and the first call-site
obligation channel. Our LIA floor's normalization dissolves Futhark's syntactic-size
weakness (`n+m ≡ m+n` by construction).

## Decision

### Nat params: positional, capitalized, in the shared header

A slot-7 header name used in a dim position IS a nat param. **Nat names must be
capitalized** (the AX0017 discipline already forbids capitalized let-binders, closing
the shadowing hole the critique probed — lowercase nats were shadowable). Dual use
(one name as both element type and dim) is rejected with a positioned error (new
behavior; today it silently checks). A `[N: nat]` marker spelling is NOT free (today
`nat` parses as a phantom trait bound, silently vacuous) and is not v1. Row params
(`@prow`) are unaffected — derived from param fn-types, never from slot 7 (verified).

### Dims become terms; TyArray grows a dim list (paid once)

The `"Array:elem:dim"` fixed-offset literal encoding dies; dims are TERMS (int | var
| add | sub | const-mul — the VTerm vocabulary lia.ax consumes unchanged), one per
axis, with a real (de)serializer replacing the two fixed-offset readers. The full
linear expression vocabulary is v1 (the ladder's (ii)→(iv) is free once the reader
exists). Migration pin list = the dossier's reader census PLUS the critique's three
additions: the ~15 TyArray match sites in typeck, the two string-encoding readers
(`array_of_name`, `f32_ty_dim`), and the behavior fixtures (grade_tests :46-54,
typeck_demo :105-109, std_vec_tests, dependent_index, elementwise, tour 03).
**The parse-time elementwise rewrite is rewired, not bypassed** — the critique proved
it currently fires on symbolic dims with `ANum(0)` (zero-iteration loops, silently
empty results; and the dim-0 return type falsely rejects dim-generic indexing bodies
at the def site — artex-584h's true blast radius): `f32_ty_*`/`rw_bin`/`rw_call` and
the len-fold emit the dim TERM (`AVar(N)` → the evidence value) instead of a baked
literal. Symbolic-dim `tc_index_bound` routes to the VC channel (`0 <= k < N` under
hyps — correctly rejecting unguarded `get(x, 0)` without `where N >= 1`).

### The obligation channel: a facet, not a walk

Call-site dim obligations are the language's FIRST call-site refinement discharge
(the critique's p10 proof: none exists today — filed as artex-ct6w for the general
where-arg case, which will ride this same channel later). Per the ADR-0125 lesson
(a structurally-twin second walk was just killed at measured O(n²) cost), the channel
is **not a new body walk**: dim-call sites collect either as a fourth facet of the
fused grade walk (the V-site shape, gated on a sparse `@dims:NAME` leaf test — and
sparse-key is mandatory: a per-fn key costs a measured +45% self-compile tax) or
inline in the tc walk def_err already pays for — the implementer picks whichever
probes cheaper, the facet route buying path-sensitivity for free. Discharge:
`discharge_lia` in the CHECK gate (blocking — the epic's charter; the gate stays
Z3-free because everything admitted is linear), under v1 hyps = the caller's slot-2
param `where`s + loop-invariant hyps. **The incompleteness posture is stated**: a
dynamically-guarded call (`if n == m { g(a,b) }`) is rejected in v1 unless the facet
route's path conditions land — documented, not a bug. **Typeck learns array shapes
for literal sources** (the two-shadow-systems finding: `take8([1.0, 2.0])` passes
today because literals type TyAny — tc/tc_let mirror the arrset inference so
literal-fed calls carry dim facts); the acceptance demo covers param-, return-, AND
literal-typed sources.

> **Landed (2026-09-04, artex-ct6w):** the general `where`-argument case now rides the
> VERIFY tier — `verify.ax::callsite_obls` reuses the ADR-0116 SSA spine walk (no new
> body walk; hyps = caller prefs + field hyps + PATH CONDITIONS + let-equalities, so
> the dynamically-guarded call above discharges there), rendered as positioned
> `callsite` lines in `fail_report` via `discharge_smt` (lia + z3). `ax check` is
> unchanged; THIS channel remains the check-tier dim-equality floor. Residual (named):
> nat-dim `where`s (`N >= 1`) and out-of-fragment prefs generate no verify obligation
> yet — the sayable gate (`cs_sayable`) documents the boundary.

### Dims materialize as real params (evidence, desugared at elab)

Nat evidence = ordinary i64 params appended at elaboration (slot-0/slot-4), with
dim-term args (`N`, `N-1`, …) appended at rewritten call sites — the arrf rewrite's
exact precedent. Consequences by construction: tier parity (eval/vm/llvm/JIT all see
real params), recursion threads ordinary args, the JIT's `ar < 7` install gate and
call6 ceiling apply unchanged — over the ceiling falls back to interpretation
(correct for i64-array code; moot for f32 code, which is native-only). matmul = 5
args; the 6-arg edge is documented. **A dim-generic fn referenced by NAME is
rejected** with a positioned diagnostic (the fn-ref wrapper bakes declared arity;
evidence makes the value's true arity invisible — artex-wnuk-adjacent, cited).
Monomorphization stays rejected (first instance machinery; the cr8r mangle is
name-textual and arity-blind — verified no collision either way).

### The one coercion, and the birth primitive

`e as Vec[f32, N]` becomes real for this shape (killing artex-guv4's no-op here; the
implementation gets a real type-expression grammar, not `skip_type` — whose
statement-position block-swallowing the critique exposed). **The cast's dim position
accepts TERMS only** (literals, in-scope nats, linear combos) — a runtime-value dim
would be an existential by the back door; inside a dim-generic fn, `e as Vec[f32,N]`
is coherent because N is simultaneously the LIA var and the evidence i64. Sources
must carry a length witness (lists; honestly-constructed wrappers); a bare buffer
has none — and since that rule would leave the library unable to CREATE vectors (the
critique's vec-birth hole), the design adds **the birth primitive**: a module-private
`vec_new[N]() -> Vec[f32,N]` (typed allocation — the one trusted construction site,
doctrinally the Cast at the alloc boundary). `vof(a, n)`'s trusted-n hole **dies,
not becomes honest**; the transitional `[n,buf]` wrapper is a witness only for
vints-shaped construction, and N3 deprecates `vof` before N4 trusts wrappers.
Failure posture: S1's loud-print + NaN-poison until the effect-cliff fix (the
`performs CastFail` upgrade is recorded as the post-cliff target).

### Reshape and the doctrine wall

Reshape ships through the coercion: `m*n = p*q` is nonlinear (lin_of hard-rejects
var·var — verified), so it NEVER enters the check gate; the runtime check compares
evidence values (which exist for every dim-typed source by construction — the
dependency chain is explicit). **All-literal reshapes constant-fold**: a concrete
constraint is LIA-decidable and discharges at check; runtime checks only where
symbolic. The report tier may additionally prove symbolic reshapes as advisory
(the smt.ax pressure valve). Out of v1, pinned: existentials (the TERM-only cast
rule is what keeps them out), broadcast, index-set types, the general `as` surface.

## Slices

N1: dim-term reader + dim-list TyArray + the rewired elementwise rewrite + the 584h
diagnostic + a tracked dim-arithmetic exemplar file (making the grammar/fmt gates
non-vacuous — the critique proved corpus-check is vacuous without it). N2: the
obligation channel + literal-source shape facts + check-gate discharge (acceptance:
wrong-K matmul calls named at check from all three source kinds). N3: evidence
materialization + vof deprecation + wrapper-witness restriction. N4: the coercion +
birth primitive + reshape. N5: `Mat[f32,M,N]` + shape-refined matmul with its OWN
acceptance for flat-index reads and result construction (where the critique says the
slice will actually bleed). Each gated; per-slice commits; queue position: after the
multiplicity campaign currently holding the gate.

## Acceptance

The matmul demo end-to-end (wrong K = positioned check error; right K compiles and
runs); dim-generic bodies index and iterate correctly (584h's both faces pinned);
p7/p9/p10-class probes graduate as pins; the freeze: every existing literal-dim
behavior byte-identical; fixpoint per slice; suite + corpus-check + the new exemplar
green throughout.

## Note, 2026-12-28

N1 accepted any two sizes when one of them had a name, so `-> Array[f32, N]` took an array of size `M` and `len` of
the result was wrong. The declared result and an annotated `let` are now compared like the arguments of a call: the
sizes must be equal for every caller, given the `where`s of the parameters. A list, a `Dyn` value and `e as T` are measured at run
time, as before.
