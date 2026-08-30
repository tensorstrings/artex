<!-- fable-5 · 2026-08-30 · context: E4, the owner-promoted evidence keystone (ADR-0141's
     recorded stretch; artex-vti6's remainder). Produced by the options brief
     docs/design/e4-clause-evidence-options.md (probe-backed, /tmp/e4-probes) and one
     adversarial probe critic (/tmp/e4-critic; the fold binds): the floor measured (a
     dim-generic op DECLARES fine; the clause body refuses AX0005 on field/dim-dep use;
     literal dims work); a NEW strictly-silent hole found and widened (a clause reading
     a raw header nat FABRICATES through FOUR deterministic faces — render leak,
     arithmetic exit 152 stable, silent branch, container leak — and NEVER crashes:
     worse than roq9's fn path, which had a SIGFPE alarm; root: nat_fix is
     natset-restricted, clauses have no natset); the root seam exact (clause_tenv
     typeck.ax:445-452 lacks the natb E3 gave param_tenv:1585-1588); F1-a's cost
     claim REFUTED by the critic (X3 evidence is COMPILE-TIME-CONSTANT — dt_ae emits
     an AVar from the call site's static type; dc_wrapper emits the clause ONCE
     module-wide with no binding point — mixed_clause proves an Array field's presence
     does not help); the monomorphic bridge confirmed free. Both slices owner-signed
     2026-08-30. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-30
bead: artex-vti6 (E4 = the remainder); the slice beads filed on acceptance; the
  customer: std/nn's fully-generic backward (nn-options.md)
---

# ADR-0145 — Clause evidence: the binder floor, then the first runtime evidence source

## Context

ADR-0141 fixed evidence for fns (E1 mask+floor, E2 typed lambdas, E3 struct @dim
binding) and recorded E4 — "E3 for clause binders" — as the stretch. The brief measured
the clause floor: declarations check, literal-dim clauses work with real kernels,
symbolic clauses refuse at the body — and found the fn-path fabrication reproduced at
clause binders as a STRICTLY SILENT hole (four deterministic wrong-value faces, no
crash face at all). The critic then refuted the cheap version of the fix: a
module-wide generic clause has no call site to bind compile-time evidence from, so
the multi-shape customer (one adjoint clause serving Dense[2,2] AND Dense[2,1])
requires evidence that does not exist anywhere in the language yet: runtime.

## Decision (the two signed slices)

1. **E4a — the clause-binder refusal floor (FIRST, strictly).** The four-face
   fabrication dies named: a clause body using a header nat the clause cannot ground
   refuses at check with a positioned AX0005-class error naming the nat, the payload
   type, and this ADR (the E1 pattern applied via the clause path's missing natset).
   Literal-dim clauses (the monomorphic bridge — confirmed free) are untouched;
   byte-identity outside the refusing shapes.
2. **E4b — natb threading + THE FIRST RUNTIME EVIDENCE SOURCE.** clause_tenv gains
   the natb seam (mirroring param_tenv→ty_of_name_b, the E3 mechanism) so generic
   clause bodies TYPECHECK; and the binder's nats MATERIALIZE at runtime from the
   payload's dimensioned Array field (an ax_len-class read emitted at the clause
   binder + the matching interp-env seed) — the first runtime evidence in a language
   whose every prior source is compile-time-static. Scope: clause binders whose
   payload type carries a field with the needed dim; shapes with NO such field KEEP
   E4a's refusal (no fabrication, no guessing). F1-b (evidence through the effect
   stack / the effect-ABI analog of runtime headers) stays REJECTED-unless-forced.
3. Scope edges recorded: resume-typed nat evidence OUT (a distinct declaration-level
   floor; does not block nn); fn[N] lambda own-nats OUT (the clause-RETURNED
   backpropagator rides landed E2); multi-payload clauses IN (free under the
   mechanism).

## The ladder (each slice gated; stop-per-slice; Opus gate-holders; suites alone)

- **E4a**: the floor. Pins: all four probe faces flip to the named refusal (both
  tiers); literal-dim clause kernels byte-identical; the suite green.
- **E4b**: the feature. Pins: the brief's (b)/(b′) shapes check AND run CORRECT on
  both tiers (the mixed-carrier clause computes; the value comes from the field's
  runtime length); the no-field shape still refuses; natdim-style permanent pins.
- **Acceptance**: the nn Dense[I,O]-generic reverse clause built ONCE — a 2→2→1 MLP
  trains end-to-end through a single generic adjoint clause, gradient bit-identical
  to the monomorphic-per-shape control.

## Consequences

- The evidence law gains its final clause: no path fabricates — fn or clause, static
  or runtime. The nn library campaign's full generality unblocks on acceptance.
- Runtime evidence is a NEW KIND of thing in the language — E4b's ledger must record
  its exact carrier and cost so later campaigns (S5's typed carrier, vmap) can reuse
  rather than reinvent.
- NOT done here: F1-b; resume-typed nats; fn[N]; any change to the fn path.

## Amendment (2026-08-30, the ax_dim stop-hatch — owner-signed same day)

The axis>0 follow-on's premise was FALSE and the gate-holder stopped clean: native f32
arrays carry NO runtime shape (a bare mem_alloc buffer — parse.ax:3505; mat_new
discards its axes at allocation, :3590; len on typed f32 compile-time-folds to the
axis PRODUCT, :3302-3306) — ADR-0136's dims-as-compile-time doctrine working as
designed. "Read the extent off the header" cannot ship; a shape header is a
value-model layout campaign standing doctrine rejects. **The owner signed
DIMS-AS-DATA GROUNDING**: E4b's rule gains a BY-VALUE source — a carrier's explicit
dims field grounds nats from its element VALUES (`let O = get(binder.shape, 0)`)
alongside the by-length rule; same prelude carrier, same first-source-wins order,
same die-named consistency guards where a second source exists. The flat f32 buffer
(sgemm fidelity) and the no-header doctrine are both kept; the nn matrix carrier
becomes Dense[I,O]{shape: Array[i64,2], w: Array[f32,...], ...}. The nested
value-model carrier remains a zero-change alternative for non-performance shapes;
the f32 shape-header route stays REJECTED.

## Execution ledger

- E4a (the clause floor): 75a486e — clause_op_nats derives the op's payload header
  nats via E1's @nm: mask over the @opt: payload strings (empty for every
  non-nat-generic op — the && short-circuit keeps the selfhost unit byte-identical);
  cnat_find walks the clause body for a bare ACtor of a payload nat (all four faces
  surface); the refusal fires in check_defs' @h: arm BEFORE tc, twinned in def_err.
  AX0005-class (no new code — the type-error marker, as E1's floor). All four probe
  faces flip to positioned refusals, ONE check-time gate fencing both tiers; scope
  fences held verbatim (decl ok; literal-dim clauses exit 2/exit 30 byte-identical;
  pd's declaration floor and the field-path tc refusal untouched). natdim 80/80
  (two permanent pins added); fixpoint twice, re-blessed, suite green alone.
- E4b (natb + the runtime source): c38c8bb — the natb seam AND the language's first
  runtime evidence. (1) CHECK: `clause_tenv` (typeck.ax:445-460) now threads a `natb =
  nat_atoms(cg_ground_set(clause_grounds(..)))` via `ty_of_name_b` (`ct_go`), mirroring
  `param_tenv` (typeck.ax:1664) — but scoped to the RUNTIME-GROUNDABLE nats only (a nat some
  Array field's FIRST axis names, `clause_grounds`), so a nat-header clause body TYPECHECKS its
  field projections + dim-dep kernels, while a nat NO len-read can reach (fieldless, or a matrix
  inner dim at axis > 0) stays out of the natb → the kernel refuses NAMED "cannot infer nat"
  (no fabrication). E4a's bare-payload-nat-as-value refusal (`cnat_find`) is unchanged — the
  floor survives. (2) THE RUNTIME EVIDENCE CARRIER (record it — S5/vmap reuse): at the SHARED
  `elaborate_evidence`/`ev_defs` `@h:` seam (typeck.ax:~3364), the ev-walked clause body is
  wrapped by `cg_prelude` = `cg_lets` ∘ `cg_guards`: for each grounded nat, a `let N =
  len(binder.field)` prologue (an ax_len-class read — interp `len_of`; native `@ax_len =
  tag(load64@8)`; the field is an `AField` the emit path lowers to a positional load / the
  interp resolves by name). The body's ev-inserted `AVar(N)` evidence references (the E3
  convention — X3's `dt_ae`) then resolve to that runtime length. ONE seam serves BOTH tiers
  (`elaborate` and `elaborate_run` both call `elaborate_evidence`), so tier-parity is by
  construction. COST: per grounded nat, one `len` (a load) + one local binding at each clause
  entry; zero when the op has no groundable payload nat (empty `clause_grounds` → no wrap →
  byte-identical, the fixpoint anchor — held twice, seed re-blessed). MULTI-NAT: `cg_all`
  collects every axis-0 field occurrence in binder→field order; `clause_grounds` = FIRST per nat
  (the grounding source — first-field-wins, deterministic, documented). CONSISTENCY POSTURE
  (the ADR-0139 die-named doctrine): each LATER field claiming an already-grounded nat gets a
  `cg_guards` check — `len(field_k) == N` gates the body else a NAMED runtime death (print +
  `sys_exit(1)` native; the interp's unknown-`sys_exit` @rtdeath unwind) in TAIL position so
  BOTH tiers propagate the abort — a malformed value dies named, never silent-trusts. The guard
  makes a multi-same-nat carrier non-tail-resume (replay path); the single-source customer
  (TR[N], Dense[I,O] — distinct nats per field) has no check and keeps the direct one-shot path.
  Files: typeck.ax (clause_tenv/ct_go, the cg_* block, ev_defs @h: arm, cnat_refusal wording);
  natdim_tests.ax (7 permanent pins). natdim 87/87; fixpoint twice; suite green alone.
- Acceptance (the nn generic clause): DEMONSTRATED at the 1-D-field form (test_e4b_acceptance) —
  a SINGLE dim-generic reverse clause over a multi-nat carrier `Lin[I,O,K]`, built once, computes
  a real matmul-transpose contraction `sum_{o<O} sum_{i<I} W[o*I+i]*g[o]` (the linear-layer
  adjoint's core reduction); `reduce[I,O,K]` recovers all three dims from the carrier's 1-D fields
  at run time; the gradient is BIT-IDENTICAL to a monomorphic-per-shape control clause (both call
  the same `reduce`) AND to the hand value 360 — BOTH tiers. The monomorphic-per-shape backward is
  thereby deletable. REMAINDER (the honest edge): a native f32 WEIGHT MATRIX carrier
  (`w: Array[f32,O,I]`) grounds its INNER dim only at axis > 0, beyond this len-based (axis-0)
  source — the flat-`K` encoding here is the 1-D-field form of the same contraction. The follow-on
  that lifts the 2-D-weight carrier is a per-axis extent read `ax_dim(arr,k)` (a new rt primitive:
  read axis-k extent off the array shape header) + extending `cg_field_nat`/`cg_lets` to emit it
  for axis > 0 — ~a half-day, no new evidence ABI (the same natb + prelude, a different length
  read). Filed as the E4b follow-on.
- DIMS-AS-DATA (the by-VALUE source; the amendment realized): artex-sd7y — the ax_dim(arr,k)
  follow-on hit its own stop-hatch (no runtime shape header on f32 arrays to read), and the owner
  re-scoped to the amendment's BY-VALUE source. SETTLED CONVENTION (v1, TYPE-driven — no magic
  field name): a payload field of type `Array[i64, K]` whose single axis is the LITERAL K == the
  payload's header-nat COUNT is the DIMS FIELD; its K elements correspond IN ORDER to the header
  nats (type-param declaration order), so nat at position p grounds `let nat_p = get(binder.field,
  p)` (value-model `get` — works today, no layout change, no new primitive). Example: `Dense[I,O] {
  shape: Array[i64,2], w: Mat[f32,O,I] }` grounds I = get(g.shape,0), O = get(g.shape,1); the real
  f32 weight buffer carries no runtime dims and needs none. WHY THIS over a per-nat scalar `i: i64`
  field name-matched to nat `I` (the "less magical?" probe): the scalar-name route was REJECTED as
  MORE magical — every other evidence source binds a nat through a value's TYPE (by-length: the
  Array axis; by-value: the Array shape + element positions); a field-SPELLING → type-parameter
  binding exists nowhere else in the language and would need a second case-fold convention (nats
  UPPER, fields lower). The positional dims field reuses the proven value-model `get` and matches
  the owner's signed spelling. MECHANISM (compiler/selfhost/typeck.ax): `cg_dimnats` (the header
  nats in type-param order — the position→nat map) + `cg_dims_nats` (the dims-field test: i64 array,
  one literal axis == nat count) + `cg_dims_emit` (one by-value occurrence per position) at
  ~:592–658; the by-length source now EXCLUDES f32 fields — `cg_field_nat` gained an `el == "i64"`
  guard (~:576) because an f32 array's `len` compile-time-folds to the axis PRODUCT (the stop-hatch),
  so it is never a runtime length source; occurrences gained a [kind, pos] pair and one `cg_read`
  (~:697) dispatches `"len"` → `len(binder.field)` vs `"get"` → `get(binder.field, pos)`, so BOTH
  grounding (`cg_lets`) and the consistency guard (`cg_guards`) serve either source — a by-value
  source cross-checking a by-length source (or the reverse) is one AEq. COMPOSITION: by-value and
  by-length occurrences land in field DECLARATION order, so `cg_pick` first-per-nat = global
  FIRST-SOURCE-WINS across both kinds; a later source for a grounded nat becomes a die-named guard
  (ADR-0139 doctrine). The natb (clause_tenv) and the shared `elaborate_evidence` seam are
  unchanged — tier-parity by construction. THE MATRIX-CARRIER ACCEPTANCE CLOSED: the nn
  Dense[I,O]-generic reverse clause over a REAL flat-f32 weight buffer — the linear-layer adjoint
  contraction sum_{o<O} sum_{i<I} W[o*I+i]*g[o] over `w: Mat[f32,O,I]` / `g: Vec[f32,O]` (typed
  indexing → native load_f32, the ad_tests `mmc` pattern), BOTH nats grounded BY VALUE from the i64
  `shape` field — gradient BIT-IDENTICAL to a monomorphic-per-shape control (both call the same
  generic `reduce`) AND to the hand value 360, BOTH tiers. The monomorphic-per-shape backward is now
  deletable at the matrix form, not just the 1-D form. natdim 92/92 (5 permanent pins added:
  by-value grounding, by-value multi-shape, the f32-only fieldless refusal, the by-value×by-length
  cross-check guard, the flat-f32 matrix acceptance); fixpoint twice (rt.ax UNCHANGED — no rt
  re-bless), seed re-blessed, suite green alone.
