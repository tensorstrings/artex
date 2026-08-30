<!-- opus-4.8 · 2026-08-29 · context: E4 — "E3 for clause binders", the owner-promoted
     expressiveness KEYSTONE of the evidence line (bd artex-vti6: "E4 — generic effect
     payloads / clause binders — is the true expressiveness keystone ... the nn backward is
     the acceptance customer"). Standing on ADR-0141 (the evidence campaign: E1 the nat-slot
     refusal floor, E2 typed lambda params, E3 struct-param @dim binding — clause 2 DONE at
     1574b4a). Sibling of evidence-campaign-options.md and nn-options.md; input to the probe
     critic pass and the owner's 1-by-1 fork walkthrough. Produced at HEAD d08469b (tree carries
     the ADR-0141 selfhost edits; the built axc is current) WITH probes in /tmp/e4-probes/,
     run via `scripts/ax <check|run|test>`. THE CHARTER: make a dim-generic adjoint CLAUSE
     (a handler clause receiving a nat-generic carrier — TR[M,N], Dense[I,O]) CHECK and EMIT,
     the exact E3 move retrofitted onto handler-clause binders. NOT: general row-polymorphism,
     runtime struct headers, op-level nat headers with nat-typed resume (the return-type floor,
     surfaced not built), fn[N] lambda own-nats (ukcj v2).

     HEADLINE PROBE RESULTS (all verbatim below, every path /tmp/e4-probes/):
     (1) A dim-generic op DECLARATION over a nat-header carrier checks OK — `rt_adj(d: TR[N])`
         (pa_decl.ax) — CONFIRMING ADR-0141's floor-(a); the p3h stale-comment correction holds.
     (2) A clause whose body reads a FIELD then calls a dim-dependent fn REFUSES named AT THE
         CLAUSE — AX0005 "cannot infer nat N", positioned at the field-read call (pb_clause_field.ax,
         pe_dense.ax the Dense[I,O] nn shape). The honest E4 floor.
     (3) THE SILENT-WRONG HOLE, NEW: a clause that reads the payload's RAW HEADER NAT
         (`resume(N)`) checks OK and FABRICATES — prints the ctor name "N", exit 0 — on BOTH
         tiers (pb1_run.ax native, pb1_interp.ax interp). This is roq9's face-2 reproduced AT
         THE CLAUSE: E1's fn-path floor never reached the clause binder.
     (4) The SAME clause at LITERAL dims WORKS — exit 2, both tiers (pc_literal.ax, pc_interp.ax):
         the wrapperless MONOMORPHIC clause, the v1 acceptance, is already green.
     (5) A nat in the op's RETURN/resume type refuses at the DECLARATION itself — AX0005 "N names
         no [..] header type parameter" (pd_resume.ax): a distinct floor, the resume-typed-evidence
         edge, gated on op-level nat headers (not E4's core).
     (6) The E3-vs-E4 contrast is airtight: the identical symbolic-nat body checks CLEAN as a FN
         def (pf_fnbody_clean.ax, `ok`) and refuses as a CLAUSE (pb_clause_field.ax) — E4 is
         precisely param_tenv's natb (E3) applied to clause_tenv. -->

# E4 — clause-binder evidence: the options brief (artex-vti6, "E3 for clause binders")

*A pre-ADR decision brief. The evidence line's promoted keystone (ADR-0141 recorded E4 as "the
stretch, not this campaign"; the owner then promoted it: "the true expressiveness keystone ...
its own design session"). The charter — make a dim-generic adjoint CLAUSE real: a handler clause
receiving a nat-generic carrier (`TR[M,N]`, `Dense[I,O]`) must CHECK and EMIT correct evidence,
the exact E3 struct-param move retrofitted onto the handler-clause binder class. NOT: general
row-polymorphism, runtime struct-cell headers, op-level nat headers with nat-typed resume, fn[N]
lambda own-nats.*

**Motivation, one sentence.** E1→E3 taught nat evidence to flow through struct-typed **fn params**
(`fn use[N](d: TR[N])` checks and materializes N from the field's Array evidence — probe
pf_fnbody_clean.ax, `ok`); the reverse-AD surface's generality now dies at exactly one untaught
binder class — the **handler clause** (`d_adj(g) => .. needN(g.w) ..` refuses "cannot infer nat N"
at the clause, probe pe_dense.ax), because `clause_tenv` types clause binders through `ty_of_name`
with **no `natb`** (typeck.ax:445-452), the one seam E3 added to the fn path (`param_tenv` →
`ty_of_name_b`, typeck.ax:1585-1587) and never carried across.

---

## 0. On the table, already made, deferred

**On the table:** F1 the mechanism fork (type-level-only clause threading vs an
evidence-through-the-effect-stack channel); F2 the monomorphic bridge (how far per-shape clause
declaration gets with zero new machinery); F3 the customer pin (the nn `Dense[I,O]`-generic
backward); F4 the scope edges (resume-typed nat evidence; fn[N] clause-returned closures;
multi-payload clauses).

**Already made, and this brief conforms to it:**
- **E3 — struct-param @dim binding (ADR-0141, 1574b4a).** `def_tenv` builds `natb =
  nat_atoms(keys(nats))` (each fn nat → a self-atom `N` → `TyEnum("N")`, typeck.ax:1576-1577,1599)
  and `param_tenv` threads it via `ty_of_name_b` (typeck.ax:1585-1587), so a nat-header struct
  PARAM carries its dims; `struct_ev_mirror` at `infer_args`' base case reflects the bound nat
  atoms into the `@dim:` channel (typeck.ax:1102-1116,1137); the evidence words are materialized
  from the Array field at the call. **This is the exact machine E4 retrofits onto clauses.**
- **E1 — the nat-slot mask (ADR-0141, 179833d).** `struct_nat_mask` persists `@nm:<struct>`
  (parse.ax:1691-1701), consulted by `nat_dimvars` (parse.ax:1849-1861) so struct-header nats
  enter the fn nat set and the N3 gate refuses (or E3 binds) NAMED — never the nullary-ctor
  fabrication. **The clause path never got this floor** (probe (3) below); E4 reuses the mask.
- **The X1 @opt: precedent (ADR-0137).** An op's declared payload TYPE names are recorded under
  `@opt:<op>` (parse.ax:1381), and `clause_tenv` already seeds the clause body's tenv from them
  (typeck.ax:445-452) — the seam that killed three silent-wrong arms. The applied-head payload
  `TR[N]` **encodes the nat**: `type_name_at` renders it `"TR[N]"` (parse.ax:4752), so N is present
  in `@opt:` — just resolved as an opaque atom bound to no evidence source.
- **The clause emits through the fn evidence engine.** `ev_defs`' `@h:` arm walks the clause body
  with `ev_walk` over `clause_tenv` (typeck.ax:3266-3275) — the SAME `ev_args`/`@dim:` machinery
  fns use. So once `clause_tenv` threads a `natb`, the existing emission materializes the words;
  no emission change beyond the tenv seed.
- **The X3 evidence law (ADR-0137):** one evidence source suffices (the E1 mixed-carrier lesson) —
  a nat recovered from ANY Array field grounds the whole clause.

**Deferred, explicitly (the "E4 does NOT do" list):** op-level nat headers `op[N](..) -> Array[.., N]`
and a nat-typed resume (probe (5)'s declaration floor — surfaced in F4, not built); fn[N] lambda
own-nats (ukcj v2 — the clause-RETURNED backpropagator closure rides E2, already landed; the
clause BINDER is E4); runtime struct-cell headers (ADR-0137 X3 rejected-unless-forced); general
row-polymorphism; compound nat args in payloads (`TR[N+1]` — vti6 clause 3, no customer).

---

## 1. THE FLOOR — exactly what refuses, fabricates, and works today (measured)

Every row probed at HEAD d08469b; `${` in the .ax below is the literal source. The canonical
carrier: `struct TR[N] { v: Array[i64, N] }` and a dim-dependent kernel `fn needN[N](a:
Array[i64, N]) -> i64 { N }` (E3-real on the fn path). **Tier note:** rows (a),(b),(d) are decided
by the shared front end (`ax check`) — the native compile AND the interpreter both gate on it, so
neither tier runs; the refusal is tier-independent. Rows that RUN (b1, c) were confirmed on both
tiers (the interp tier forced via a `gr[*]` multi-shot op, which routes the region to the embedded
interpreter — ADR-0085).

| # | shape | verdict | position / value | probe |
|---|-------|---------|------------------|-------|
| a | dim-generic op DECLARATION `effect RTD { rt_adj(d: TR[N]) -> i64 }` | **checks OK** | — | pa_decl.ax |
| b | clause body reads FIELD → dim-dep fn: `rt_adj(d) => resume(needN(d.v))` | **refuses AX0005** at the clause | `--> :6:25` the `needN(d.v)` call, clause `H:rt_adj` | pb_clause_field.ax |
| b′ | the nn shape: `d_adj(g) => resume(needN(g.w) + needN(g.b))` over `Dense[I,O]` | **refuses AX0005** at the clause | `--> :6:24`, clause `DB:d_adj` | pe_dense.ax |
| b1 | clause reads the RAW header nat: `rt_adj(d) => resume(N)` | **checks OK, FABRICATES** | prints `N` (the ctor name), exit 0 — BOTH tiers | pb1_run.ax / pb1_interp.ax |
| c | the SAME field→fn body at LITERAL dims (`TR2 { v: Array[i64, 2] }`) | **works** | exit 2 (N recovered = 2) — BOTH tiers | pc_literal.ax / pc_interp.ax |
| d | a nat in the op's RETURN type: `rt_adj(d: TR[N]) -> Array[i64, N]` | **refuses AX0005 at the DECLARATION** | `--> :2:45`, "N names no `[..]` header" | pd_resume.ax |

**The load-bearing readings.**

- **(a) confirms the ADR-0141 boundary.** The declaration checks — `op_ptypes` records the payload
  type string, permissive on the nat (parse.ax:1451-1460; the dim-generic-op-OK comment is at
  parse.ax:1439-1447). E4 bites at the CLAUSE, as recorded.

- **(b/b′) is the honest floor, and it is the CUSTOMER's floor.** `needN(d.v)`'s dim inference has
  no grounded N because `clause_tenv` typed `d` as `TR[N]` with N an opaque atom (no evidence
  source), so `d.v` projects to `Array[i64, N]` with N unbound and the kernel call refuses. Verbatim:

  ```
  error[AX0005]: type error in handler clause `DB:d_adj`: cannot infer nat `N` in call to
  `needN`: no argument carries its dim (a Dyn argument has no shape) — pass a shape-typed
  array (ADR-0129)
   --> /tmp/e4-probes/pe_dense.ax:6:24
    |
  6 |     d_adj(g) => resume(needN(g.w) + needN(g.b))
    |                        ^
  ```

  This is the correct interim behavior under the silent-wrong doctrine — a NAMED refusal, exactly
  the E3 posture (F3-fold in evidence-campaign-options.md).

- **(b1) IS A SILENT-WRONG HOLE — the finding.** A clause that reads the payload's header nat
  directly does NOT refuse; it fabricates. `resume(N)` where N is a capitalized name absent from
  `clause_tenv` stays a nullary ctor `ACtor("N",[])` (the roq9 mechanism, parse.ax nat_fix) — and
  the clause emits/interprets it as a data value tagged "N". Verbatim, native:

  ```
  === B1-run native (N should be 3 if evidence threaded; garbage/other = fabrication) ===
  N
  native exit: 0
  ```

  and interp (pb1_interp.ax, `gr[*]`-forced): identical — `N`, exit 0. This is **roq9 face-2**
  ("a bare-return leaking the ctor name at exit 0") **reproduced at the clause binder**. E1 taught
  `nat_dimvars`/`nat_set` to see struct-header nats for FN bodies (parse.ax:1849), firing the N3
  refusal instead of the ctor; **the clause path has no analogous gate**, so this shape is still
  silent-wrong. It is tier-consistent (both fabricate) — no tier-divergence, but a fabrication
  either way. The nn customer reads FIELDS (b′), so this hole is not the customer's blocker, but
  the doctrine requires it become a NAMED refusal (E4a below).

- **(c) is the v1 acceptance, already green.** Declare the op at literal dims and the single
  module-wide clause resolves: `@opt:` carries `Array:i64:2`, `clause_tenv` grounds `d.v`'s dims
  to `[2]`, and `ev_args` materializes evidence from the literal-dimmed field. Exit 2, both tiers.
  **This is the wrapperless MONOMORPHIC clause** (ADR-0141 acceptance pin a) — no new machinery.

- **(d) is a distinct floor, out of E4's core.** A nat in the op's RETURN type refuses at the
  declaration because the op has no `[N]` header to bind it. Verbatim:

  ```
  error[AX0005]: type error in a type-level dim: `N` names no `[..]` header type parameter on
  this fn — declare it: `fn f[N](..)` (ADR-0129)
   --> /tmp/e4-probes/pd_resume.ax:2:45
  ```

  So an adjoint clause that RESUMES with a nat-generic value (`resume(grad: Array[i64,N])`) is
  blocked one level up — at the effect signature, which cannot name a payload nat in its result.
  This wants op-level nat headers (`op[N](d: TR[N]) -> Array[i64,N]`), not clause-binder threading;
  F4 surfaces it as the named escalation.

---

## F1 — the mechanism space: type-level threading vs an evidence channel (THE fork)

To make (b/b′) CHECK and EMIT, two facts must reach the clause body: the header nats must enter
the clause body's **type env** (so `d.v` projects to `Array[i64, N]` with N in scope and the
kernel call binds N), AND a **runtime N** must be materialized. Where does each come from?

**The eval side (interp).** The clause binder binds to the performed VALUE: `perform_walk`'s
tail fast path calls `bind_params(get(clause, 0), argv, ..., seed_clause(...))` (eval.ax:1408;
`seed_clause` at :1370). So `d` IS the actual struct instance at run time, and `d.v` IS the actual
Array with its length — the interpreter is dynamically dim-carrying. The native side emits the
clause once module-wide (`dc_wrapper`: "the stripped direct clause ... emitted once module-wide,
cached `@dcw:<h>:<op>`", llvm.ax:3119-3131; the register entry `ll_osh_clause_reg`, llvm.ax:2013),
through the SAME `ev_walk`/`ev_args` engine as fns (typeck.ax:3266-3275).

**So the payload's own Array field is a runtime evidence source already present at the binder** —
no new channel needed for any carrier that has one. This is THE fork:

- **F1-a — TYPE-LEVEL-ONLY threading (RECOMMENDED).** Retrofit E3's `natb` onto `clause_tenv`,
  the single mirror of `param_tenv`'s E3 change:
  1. Record the op's header nats. `scan_op` today records `@op/@oa/@opt/@mc/@osp/@rt/@m/@mz`
     (parse.ax:1374-1388) — **NO nat set**. Either add `@onats:<op>`, or (cleaner, reuses E1)
     derive the nats at `clause_tenv` time by running the `nat_dimvars` classifier over the op's
     `@opt:` payload strings — `"TR[N]"` carries N (parse.ax:4752), and the `@nm:<struct>` mask
     (parse.ax:1691-1701) says which applied-head slots are nats vs type params (the Pair[T]
     hazard E1 already solved).
  2. In `clause_tenv` (typeck.ax:445-452): build `natb = nat_atoms(op-header-nats)` and thread it
     via `ty_of_name_b` instead of `ty_of_name` — literally `param_tenv`'s line (typeck.ax:1586).
     An op with no header nats yields an empty `natb` → byte-identical `ty_of_name` (the fixpoint
     anchor — the whole selfhost unit has no nat-generic ops).
  3. Nothing else. `ev_defs`' `@h:` arm already walks with `ev_args`; `struct_ev_mirror` at
     `infer_args` (typeck.ax:1102-1137) already reflects the atoms into `@dim:`; the runtime word
     is materialized from `d.v`'s Array evidence exactly as the fn path does.

  **Evidence source: the payload's Array field. One source suffices (E1).** This CHECKs and EMITs
  (b/b′), tier-equal, with ZERO new runtime machinery — the interp already has the value, the
  native side already threads the field's evidence.

- **F1-b — evidence THROUGH the effect stack (REJECT-unless-forced).** A new channel appending nat
  words to the perform/resume ABI (`ll_perform_directed`, llvm.ax:1894; `ax_eff_perform_directed`,
  the runtime call at :1916) so the clause receives N materialized independently of any field.
  This is the ONLY thing that rescues a carrier with NO Array field to recover N from — i.e. the
  raw-nat shape (b1). But the fn path REFUSES that shape too (E1: a nat whose only source is a
  struct type that threads no evidence is a named refusal, not a fabrication). So F1-b buys only
  the shape the whole system otherwise refuses; it is the effect-ABI analog of runtime struct
  headers (X3 rejected). Name it rejected-unless-forced.

**Recommendation: F1-a IN, F1-b OUT (named as the escalation).** Threading `natb` through
`clause_tenv` is the E3 move, one seam, self-evidently sound (the fn path proved it), and it cures
the customer's floor (b/b′) with no new channel. State plainly that a clause whose ONLY nat source
is a bare header nat (b1) stays a REFUSAL, not a materialization — consistent with E1's fn posture.

**But F1-a has a prerequisite the fn path did not: the clause floor (b1) must first flip from
FABRICATION to REFUSAL.** E1 gave the fn path its floor; the clause path never got it. So E4 is
two slices mirroring the campaign's E1→E3:

- **E4a — the clause floor.** Make the clause binder see its op's header nats (step 1 above), so a
  raw-nat read with no evidence source (b1) refuses NAMED at the clause — the N3 gate reaching the
  clause — instead of the `resume(N)` ctor fabrication. Closes the silent-wrong hole.
- **E4b — the feature.** Thread the `natb` into `clause_tenv` (steps 2-3) so an Array-bearing clause
  (b/b′) CHECKs and materializes N from the field. E4a strictly before E4b (the binding is inert
  until the clause natset sees the nats — the E1-before-E3 discipline, verbatim).

---

## F2 — the monomorphic bridge: how far per-shape declaration gets with zero new machinery

**All the way to the v1 acceptance.** Probe (c) is the proof: declare the op at literal dims
(`rt_adj2(d: TR2)`, `TR2 { v: Array[i64, 2] }`) and the single module-wide clause runs correct
(exit 2, both tiers) — the payload type is concrete in `@opt:`, so `clause_tenv`'s existing
`ty_of_name` grounds the field dims and `ev_args` materializes from the literal-dimmed field. One
op decl + one handler per architecture shape = the **wrapperless monomorphic backward**, no E4 at
all. This is what the nn v1 net (a fixed 2→2→1 MLP) already gets — ADR-0141 acceptance pin (a),
green at 1574b4a.

**Is there a per-shape CLAUSE ROW — the way j8g4/M3 specializes fns?** No, and it is not needed.
The closest existing mechanism is the M3 `$sp$f$Carrier` rewrite-tier specialization — one copy
per (fn, bound-carrier tuple), keyed by the carriers inferred at the CALL site, cached and never
user-visible (typeck.ax:3072-3086; `mth_spec_*` :3206-3262). But it specializes **bounded,
method-bearing FNS**, keyed by TYPE-PARAM bounds — not handler clauses, and not by payload nats.
The clause is emitted **once, module-wide** (`dc_wrapper`, llvm.ax:3119); there is no per-perform-
site payload specialization for clauses, and building one would be new machinery modeled on M3.

**Recommendation: the monomorphic bridge is per-shape DECLARATION, not per-shape specialization.**
A specialized-clause-row mechanism is UNNECESSARY: declaring the op at literal dims already yields
a per-shape clause at the source level, and F1-a's type-level threading delivers the GENERIC clause
directly. Do not build a clause-monomorphizer; it is the machinery F1-a exists to avoid. (If a
future customer wanted ONE op declared generic but dispatched to per-shape native clauses without
field evidence — no such customer exists — that would be the M3-for-clauses fork; name it, don't
build it.)

---

## F3 — the customer pin: the nn `Dense[I,O]`-generic backward

The acceptance shape (nn-options CORRECTION-2: "the backward surface is MONOMORPHIC PER SHAPE —
the biggest gap"; the reverse effects declare literal `TRev[2,2]`/`VRev[2]` payloads and their
clauses use 2×2 kernels). E4's payoff is the SINGLE generic reverse clause. The sketch, and what
must work:

```
struct Dense[I, O] { w: Array[f32, O, I], b: Array[f32, O] }
effect Back { d_adj(g: Dense[I, O]) -> i64 }          // (a) declares OK today — probe pe_dense
handler DB for Back {
    d_adj(g) => resume(needN(g.w) + needN(g.b))        // (b) refuses today; E4b makes it check+emit
}
```

- **Declares OK** — probe pe_dense.ax row (a). No change.
- **The clause body must CHECK** under E4b: `clause_tenv` threads `natb = {I, O}` (the two header
  nats of the payload `Dense[I,O]`, per-axis exactly as E3's `Dense[I,O]` fn param walk); `g.w`
  projects to `Array[f32, O, I]`, `g.b` to `Array[f32, O]`, and each `needN`/kernel call binds its
  dim from the now-grounded field. Verbatim TODAY it refuses at `:6:24` (pe_dense.ax) — that
  refusal must flip to `ok`.
- **The clause body must EMIT correct evidence**: N materialized from `g.w`/`g.b`'s Array headers
  (two fields, two nats — the "one source suffices" per axis: O from either field, I from `g.w`).
- **The real acceptance**: an `rt_matvec`-class adjoint clause over `Dense[I,O]` composing through
  TWO layers (Dense[2,2] → Dense[2,1]) with the gradient matching the hand/forward control (the
  autodiff_tensor bit-identity precedent), 0-`ax_eff` where the region compiles native — the
  nn N3 demo's backward, built ONCE not per-shape.
- **The resume edge (F4/probe d):** if the clause must `resume` a nat-generic gradient
  (`resume(dW: Array[f32,O,I])`), that hits the DECLARATION floor (probe (5)) — the op signature
  cannot name a payload nat in its result. The nn backward as written resumes a POSITIONAL LIST /
  scalar seed (autodiff_tensor `gjoin`/`zg_put`), not a nat-typed value, so it clears E4b without
  the resume floor — but confirm against the real reverse handler (§-for-the-critic).

---

## F4 — scope edges

- **Resume-typed nat evidence (probe d): OUT of E4's core, named escalation.** A nat in the op's
  return/resume type refuses at the effect declaration (`N names no [..] header`, pd_resume.ax) —
  it needs OP-LEVEL NAT HEADERS (`op[N](d: TR[N]) -> Array[f32,N]`), a parse + signature-checking
  addition orthogonal to clause-binder threading. Surface it: it is the rung a clause that RETURNS
  a fresh nat-generic value (not recoverable from a payload field) would need. The nn backward
  clears E4b without it (F3); pin it as the follow-on if a customer resumes nat-generic.
- **fn[N] lambda own-nats (ukcj v2): OUT — and a clean boundary.** Adjoint clauses RETURN a
  backpropagator closure (`resume(list(p, fn(d) => ..))`, ad3dyn BackN pattern). That closure's
  param dims ride **E2 (typed lambda params — landed, dcbf4db)**: `fn(d: Mat[f32,2,2]) => ..`
  types with real kernels. A closure generic in its OWN nat (`fn[N](d)`) is still not syntax
  (AX0017) — the closure-ABI evidence work, ukcj v2. **E4 is the CLAUSE BINDER, not the returned
  closure** — the two are disjoint (E2 covers the closure; E4 covers `g`). Keep them separate in
  the walkthrough.
- **Multi-payload clauses: IN, free under F1-a.** An op with several struct-typed payload slots
  (`op(g: Dense[I,O], m: Mom[O])`) accumulates all header nats into the one `natb`; the per-axis
  walk (E3's `Dense[I,O]` mechanism) already handles >1 nat per slot. No extra machinery.
- **Compound nat args (`TR[N+1]`): OUT** — vti6 clause 3, no customer, refuses named today.

---

## Proposed ladder (each compiler slice gated: rebuild-native + ax-test + re-bless)

1. **E4a — the clause floor.** Teach the clause binder its op's header nats (derive at
   `clause_tenv` from `@opt:` payload strings via the `@nm:` mask, or record `@onats:<op>` in
   `scan_op`), so a raw-nat clause read (b1) refuses NAMED at the clause instead of the `resume(N)`
   ctor fabrication. Pin: pb1_run.ax flips `N`/exit-0 → a positioned AX0005 naming the op + the
   missing evidence; pc_literal.ax stays green; the selfhost fixpoint holds (no nat-generic op in
   the unit → empty natset → byte-identical).
2. **E4b — the feature.** Thread `natb` through `clause_tenv` via `ty_of_name_b` (typeck.ax:445-452,
   mirroring param_tenv:1585-1587). Pin: pe_dense.ax + pb_clause_field.ax flip refused → `ok` and
   EMIT correct evidence (needN recovers N from the field); the Dense[I,O] two-layer backward
   composes matching the hand control; every non-nat-generic clause byte-identical.
3. **The E4 acceptance (the customer pin):** the nn `Dense[I,O]`-generic reverse clause built ONCE,
   the monomorphic-per-shape backward (nn CORRECTION-2) deleted — a 2→2→1 MLP trained end-to-end
   with a SINGLE generic adjoint clause, gradient bit-identical to the per-shape control.
4. **File, don't build:** op-level nat headers + nat-typed resume (F4/probe d); fn[N] closure
   own-nats (ukcj v2); an M3-style per-shape clause monomorphizer (F2 — unnecessary); runtime
   struct-cell headers / the effect-stack evidence channel (F1-b); compound nat payloads (vti6.3).

---

## §-for-the-critic — what to fire at

**[source] claims (load-bearing, probe or read to confirm):**

1. **The clause floor (b1) is a genuine silent-wrong, not an artifact of my probe.** I observed
   `resume(N)` print `N` / exit 0 on both tiers (pb1_run.ax, pb1_interp.ax). Re-fire: read the
   raw ctor word un-rendered (return `N + 1000` or a two-digit exit) to pin the exact garbage the
   way roq9's three faces were pinned — does the native side SIGFPE on `N % k` (roq9 face 3)? I
   probed `N % 256` and got exit 0 with no output (pb1_arith.ax) — inconclusive on the SIGFPE face;
   confirm whether the clause-tier ctor takes a different codegen path than the fn-tier one.

2. **F1-a needs no runtime channel BECAUSE the payload has an Array field.** The claim rests on the
   interp binding `d` to the real value (eval.ax:1408) and the native side threading the field's
   evidence via the existing `ev_args`. Confirm against a REAL reverse clause: does `struct_ev_mirror`
   (typeck.ax:1102-1137) fire at the CLAUSE's `infer_args` the same as at a fn's, once `clause_tenv`
   supplies the `natb`? And does a carrier with NO Array field (a pure `struct Scale[N] { k: f32 }`,
   N used only as a value) correctly REFUSE under E4a rather than sneak an materialization?

3. **The op-nat derivation reuses E1's mask cleanly.** I claim `nat_dimvars` over the `@opt:` string
   `"TR[N]"` + `@nm:<struct>` (parse.ax:1849,1691) recovers exactly the header nats, Pair[T]
   untouched. Confirm the `@opt:` encoding for a MULTI-nat payload `Dense[I,O]` carries both
   (`"Dense[I,O]"` via type_name_at:4752) and that a payload that is a nat-header struct nesting
   another (`Mlp[I,H,O]` fields are `Dense[I,H]`) threads through the nested `@nm:` arm
   (parse.ax:1694) — or is refused named.

4. **The resume floor (d) is really one level up, not inside E4.** pd_resume.ax refuses at the
   DECLARATION (`:2:45`), not the clause. Confirm the nn reverse handler's resume value is a
   positional list / scalar (autodiff_tensor `gjoin`/`zg_put`, not a nat-typed carrier) so E4b
   clears the acceptance WITHOUT op-level nat headers — if the real handler resumes a `TRev[M,N]`,
   the resume floor is IN the critical path and the ladder must absorb F4's escalation.

5. **The monomorphic bridge (c) is the honest v1 floor and needs nothing.** Confirm pc_literal.ax's
   exit-2 both-tiers is the SAME machine the nn N3 literal-dim backward uses (one op decl per shape),
   and that the fixpoint is safe under E4a/E4b (the selfhost unit declares no nat-generic effect op
   — the empty-natset identity, the E1/E3 anchor). Re-probe: an op declared generic (`TR[N]`) but
   only ever PERFORMED at literal instances — does E4b leave its native IR byte-identical to the
   literal-declared form, or does threading the natb perturb the monomorphic path?

**Probes to re-fire or extend:** every RUN probe forced interp via `gr[*]` (routes to the embedded
interpreter, ADR-0085) — confirm the native AOT tier for a NON-multishot generic clause once E4b
lands emits 0-`ax_eff` and matches the interp value (the tier-equality the AD surface pins); and
the Dense[I,O] two-layer backward wants the gradient-vs-hand-control bit-identity check the nn
critic named (nn-options §9.1), not just a "checks and runs" pin.

---

## CRITIQUE FOLD (2026-08-29, the adversarial critic — probes re-fired in /tmp/e4-critic/; THE FOLD BINDS)

The floor measurements, the root diagnosis (clause_tenv lacks natb — anchors exact),
the E4a→E4b ladder, and F1-a's DIRECTION all survived. Two load-bearing corrections:

- **The b1 hole is WORSE than briefed: four deterministic silent-wrong faces and NO
  crash face.** The fabricated ctor is a stable interned word, not an ASLR pointer:
  `resume(N % 256)` → **exit 152, stable across runs** (the brief's "inconclusive" is
  corrected); a comparison silently takes a plausible branch (exit 7); containers leak
  opaquely; and the forced-SIGFPE probe (`100/(N-N)`) RUNS EXIT 0 (N−N ≠ 0 — the ctor
  is a non-integer). roq9's fn path at least crashed on face 3; **the clause tier
  never crashes — strictly silent**. E4a's floor-first priority is reinforced. Root
  confirmed: nat_fix is natset-restricted (parse.ax:1845); no clause natset → N stays
  ACtor("N",[]).
- **F1-a's cost claim REFUTED: "runtime N from the payload's field, one source
  suffices, exactly as the fn path" misdescribes the machinery.** E3's evidence is a
  COMPILE-TIME CONSTANT: ev_args→dt_ae (typeck.ax:2952-2962, ast.ax:809) renders a
  symbolic dim as an AVar reference bound from the call site's STATIC type — there is
  no runtime-length materialization anywhere in X3 (a bare array literal refuses:
  "no argument carries its dim"). A generic clause is emitted ONCE, module-wide
  (dc_wrapper, llvm.ax:3119-3131 — no payload shape, no nat param, no call-site
  static type), so type-level natb alone makes the clause TYPECHECK while the emitted
  evidence references an unbound nat → the b1 fabrication returns on both tiers.
  PROOF the field's presence doesn't help: mixed_clause (payload MC[N] WITH
  xs: Vec[f32,N]) still refuses at :4:36 while the identical mixed_fn runs exit 3 —
  the binding point does not exist at the clause. For the multi-shape nn customer
  (one clause serving Dense[2,2] AND Dense[2,1]) a compile-time constant is
  IMPOSSIBLE — the evidence MUST be runtime.
- **E4b's real content, therefore: the language's FIRST RUNTIME EVIDENCE SOURCE** —
  materialize the binder's nats from the payload's Array-field runtime length
  (an ax_len-class read emitted at the clause binder + the matching eval-env seed),
  scoped to clause binders whose payload carries a dimensioned field; shapes with NO
  such field keep the E4a refusal (the F1-b stack channel stays rejected-unless-
  forced). The "zero new runtime machinery / tier-equal for free" phrasing must not
  be signed.
- Scope edges: the monomorphic bridge CONFIRMED (literal-dim clauses need nothing
  from E4 — a real kernel ran exit 30); resume-typed nats a distinct declaration
  floor (doesn't block nn); the fn[N]/closure disjointness consistent-but-unprobed
  (lower confidence, no contradiction). Minor anchor staleness only (eval.ax cites
  ~8-12 lines off; no inversions).

---

## DECIDED (owner walkthrough, 2026-08-30 — ADR-0145)

**Both slices signed at the corrected cost.** E4a first (the clause-binder refusal
floor — the 4-face strictly-silent hole dies named; the E1 pattern). Then E4b: natb
threading onto clause_tenv PLUS the language's FIRST RUNTIME EVIDENCE SOURCE —
the binder's nats materialized from the payload field's runtime length (native
emission + interp seed); shapes with no dimensioned field keep E4a's refusal; F1-b
(the effect-stack channel) stays rejected. Acceptance: the nn Dense[I,O]-generic
reverse clause built once, gradient bit-identical to the per-shape control.
