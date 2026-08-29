<!-- opus-4.8 · 2026-08-28 · context: the EVIDENCE CAMPAIGN — the owner's compiler-first campaign
     (sequenced 2026-08-28, before std/nn and quantum S5) unifying three faces of ONE root: typed
     lambda parameters (artex-ukcj), nat evidence through struct-typed values (artex-vti6 clause 2),
     and the roq9 refusal floor (artex-roq9). Standing on ADR-0137 (the X3 evidence law: nats
     materialize runtime evidence ONLY through Array params at typed call sites; X1's @opt: clause-
     binder typing — the precedent for retrofitting types onto an untyped binder class). Produced at
     HEAD bc0f44a (tree clean) WITH probes in /tmp/ev-probes/ (roq9*, f1*, f3*, f4, lamgen, effgen),
     run via `scripts/ax <check|run>` under `( ulimit -v 16777216; timeout 300 ... )`. HEADLINE PROBE
     RESULTS: (1) roq9 REPRODUCED — a struct nat-param fn checks clean, zero ax_eff, and its A is
     garbage at runtime (A%256=0 where 2; `A%256` SIGFPEs). ROOT LOCATED: nat_dimvars (parse.ax:1826)
     scans ONLY `Array:` param texts, so a struct-header nat is never in the fn's nat set → no
     evidence param, and the body's `A` is a dangling nullary ctor (parse.ax:1889). (2) Typed lambda
     params ALREADY PARSE (types consumed then discarded, parse_lambda parse.ax:928) — the body just
     sees Dyn, so a kernel call inside refuses "type error in lambda" (f1c/lamlit, AX0005). (3) A
     LITERAL-instance struct field read THREADS EVIDENCE CORRECTLY today (`vlen(s.re)` on
     QState([..] as Vec[f32,2]) runs, exit 2); the fn-NAT-bound one refuses honestly (AX0005 cannot
     infer N) — same root as roq9, one fabricates and one refuses. (4) `let re: Vec[f32,A] = s.re` is
     a PARSE error (AX0002 — the type is read as an index). (5) A generic lambda header `fn[N](..)`
     is NOT syntax (AX0017); a dim-generic EFFECT op payload declaration checks ok (effgen). -->

# The Evidence Campaign — the options brief (artex-ukcj + artex-vti6·2 + artex-roq9)

*A pre-ADR decision brief. Sibling of `nn-options.md` and `quantum-s5-options.md`; input to the
probe critic pass and the owner's 1-by-1 fork walkthrough. The charter — make the X3 evidence law
reach past Array params: make **typed lambda params real** (so an adjoint's `d` carries its dims),
make **struct-typed values thread nat evidence** (so a `Dense`/`QState` carrier is usable by a
generic), and make **every remaining hole a named refusal** in the interim (so roq9's garbage
becomes an honest error). NOT: general row-polymorphism, runtime field reflection, a new effect
surface.*

**Motivation, one sentence.** Two critics across two campaigns measured the same wall — every
mm22-class adjoint wrapper exists because the incoming `d` is Dyn (nn CORRECTION-2: the reverse
surface is monomorphic-per-shape, autodiff_tensor.ax:63-70/100-119), struct carriers are unusable
for a generic forward and *segfault* behind the check fence (nn F1-safety; S5 F1-reopened), and a
struct nat-param fabricates garbage evidence (roq9) — and all three trace to one seam: **nat
evidence is born only at `Array:` param texts** (nat_dimvars, parse.ax:1826; dim_bind,
typeck.ax:1035), so a nat that lives inside a lambda's skipped type or a struct's header is invisible
to the evidence machinery.

---

## 0. On the table, already made, deferred

**On the table:** F1 typed lambda params (the surface + the two half-wins); F2 struct-param evidence
(the roq9 floor + the vti6-2 feature); F3 field reads that thread dims; F4 the typed-let rescue
spelling; F5 vti6's other clauses (enum-header nats, compound nat args); F6 the ladder + the two
downstream acceptance pins.

**Already made, and this brief conforms to it:**
- The X3 evidence law (ADR-0137): nats materialize runtime evidence through Array params at typed
  call sites (dim_bind → `@dim:` keys, typeck.ax:1035-1052; ev_args appends the words,
  typeck.ax:2863-2873). CHECK-only for struct-header nats was the pinned v1 (ADR-0137 X3 ledger).
- The X1 @opt: precedent — retrofitting DECLARED types onto an untyped binder class (handler clause
  binders): parse records payload types under `@opt:<op>` (parse.ax:1376), clause_tenv seeds the
  clause body's tenv from them (typeck.ax:433-441). **This is the exact move F1 makes for lambdas.**
- The check-tier projection that already threads dims through a struct field: `ty_of_name_b`'s X3
  arm substitutes bound nat atoms into a field's dims (arr_name_subst, typeck.ax:175-215); the
  `%st:` field-type machinery grounds a field read (parse.ax:2725-2744, 2964-2969).
- Closures are a fixed heap ABI — `[fnptr + ≤3 caps]`, called via ll_callclosure with a wrong-arity
  guard (llvm.ax:366-408). Any evidence *through a closure call* is NEW machinery on this ABI.

**Deferred, explicitly (the "the campaign does NOT do" list):** dim-generic closures / a `fn[N](..)`
header (F1-v2 — named, gated on the closure-ABI evidence work); runtime headers on struct cells (the
layout change X3 explicitly rejected — F2, rejected-unless-forced); the typed-let rescue spelling
(F4, ergonomics-only once projection threads); enum-header nats and compound nat args in applied
heads (F5, vti6 clauses 1/3 — no customer); runtime field reflection (nn F2's `@fields`, a separate
fork); general row-polymorphism.

---

## F1 — typed lambda params: the surface, and the two half-wins

**The surface is free.** `fn(x: Vec[f32, 2]) => ..` PARSES today — parse_lambda reads the params and
*discards the types* ("types skipped", parse.ax:926-933), and lam_params binds every lambda param to
`TyAny` (typeck.ax:423-424). So the cost is not parse; it is that the body sees Dyn: probe f1c/lamlit
— `fn(x: Vec[f32,2]) => vlen(x)` fails "type error in lambda" (AX0005) because `x` is Dyn and the
kernel can't infer `N`. This IS the mm22 wrapper tax at the body level: the adjoint clause writes
`fn(d) => gjoin(fa(mm22(d, transpose(bp2))), ..)` (autodiff_tensor.ax:100) — `mm22`/`sc22`/`neg22`
are literal-2×2 wrappers that exist ONLY because `d` is Dyn inside the lambda (ad.ax:22-25 names the
boundary; the nn critic's CORRECTION-2 makes it the reverse surface's biggest gap).

The fork has **two separable half-wins**, and conflating them is the trap:

- **v1 — typed body (the X1-for-lambdas move).** Stop discarding the declared types: seed the lambda
  body's tenv AND its arrset/`%st:` map from the param texts — the same `struct_param_env` /
  `arr_struct_set` the fn path already runs (parse.ax:2696-2744), reused at the lambda site. Then
  `fn(d: Mat[f32,2,2]) => matmul(d, transpose(bp2))` types with the REAL kernel — **the mm22/sc22/
  neg22 family dies**, and the L2-documented `rw_arr` gradual edge (lambda-param arrays never
  rewrite) closes in the same motion. **Crucially this needs NO evidence through the closure call**:
  the dims are literal (or captured) and bake into the body's arrset at the lambda's own site, exactly
  as a fn's do. This is the ~90% win and it is what the mm22-class use case actually needs.
- **v2 — dim-generic closures (the harder half).** A lambda that is itself dim-polymorphic —
  `fn[N](x: Vec[f32,N])` — is NOT syntax today (probe lamgen: AX0017, `N` refused as a capitalized
  binder). Making the clause itself work at *any* `[M,N]` needs THREE things stacked: a generic-lambda
  header (parse), evidence words appended at the indirect closure call (new machinery on the
  ll_callclosure ABI, llvm.ax:398-408 — the closure must carry or receive `N`), AND dim-generic
  effect-op payloads (a perform passes the payload through a closure; the clause_tenv literal-payload
  assumption, typeck.ax:431-432, is where "p3h" actually bites — note the DECLARATION alone checks,
  probe effgen). This is the monomorphic-per-shape cure, and it is a campaign of its own.

**Recommendation: v1 IN, v2 OUT (named as the escalation).** Typed lambda params that seed the body
tenv+arrset kill the visible wrapper tax and close the rw_arr edge — the measured pain both critics
named — with zero closure-ABI risk. State plainly that the reverse surface stays *monomorphic per
shape* until v2 (generic closures + closure-call evidence + generic effect payloads) lands; a fully
dim-generic adjoint clause (F6 pin a) is v2's payoff, surfaced here, not assumed. Acceptance for v1:
an adjoint `fn(d: Mat[f32,2,2]) => matmul(d, ..)` typechecks and the mm22 family is deleted from
autodiff_tensor.ax.

## F2 — struct-param evidence: the roq9 floor, then the vti6-2 feature

**The floor (roq9), root located.** `fn ksize[A](s: QState[A]) -> i64 { A }` checks clean, emits
zero ax_eff, and returns garbage — probe roq9: `A%256 = 0` where 2, and `A%256` SIGFPEs. The
fabrication site is exact: **nat_dimvars scans only param texts that begin `"Array:"`
(parse.ax:1825-1829)**, so `A` inside `QState[A]` is never collected into the fn's nat set
(nat_set, parse.ax:1849-1853). Consequences cascade: nat_set is empty → no evidence param is
generated (ev_collect gates on a non-empty natset, typeck.ax:2855-2857) → the check-side N3 gate
never fires (nat_missing has an empty order, typeck.ax:868) → and `A` referenced in the body, being a
capitalized name NOT in the natset, stays a nullary ctor `ACtor("A",[])` (nat_fix's ALam/generic
arms rewrite to AVar ONLY for natset names, parse.ax:1863-1889) — a dangling constructor that
codegen fills with garbage. The call site compounds it: infer_args routes a struct arg through
tyx_bind, which binds the header name as a *type param* (`subst["A"]`, typeck.ax:1096-1104), never as
a `@dim:A` evidence key — so even a would-be evidence pass has nothing.

**The feature (vti6-2), and it is narrower than feared.** A LITERAL-instance struct field read
ALREADY threads evidence correctly — probe f3lit: `vlen(s.re)` on `QState([..] as Vec[f32,2])` runs,
exit 2 (the X3 projection arm arr_name_subst does its job). So the gap is only two shapes: (i)
referencing a struct-header nat directly as a value / nat-arg (roq9), and (ii) a *symbolic* fn-nat
struct param whose field read can't recover the nat (probe f3fn: AX0005). Both are cured by ONE
design — **design (a): bind struct-header nats into the evidence `@dim:` channel at the call site.**
Extend infer_args' struct-arg arm (the tyx_bind path, typeck.ax:1072/1096) to ALSO emit `@dim:<nat>`
for each header dim slot, mirroring dim_bind's Array logic (typeck.ax:1035): a LITERAL instance
threads a constant word free; a SYMBOLIC instance (`s: QState[A]` under a fn's own nat `A`) threads
the caller's nat — this is exactly the X3 ctor-inference direction (typeck.ax:1111 tyx_bind_arr,
which already binds header nats as TyEnum atoms) *reversed into the evidence pass*. NO layout change.
The alternative — **design (b): runtime headers on struct cells** — is the layout change X3
explicitly avoided (ADR-0137 X3 ledger); name it rejected-unless-forced (it buys symbolic-nat
threading for structs constructed dynamically, which no v1 customer needs).

**Recommendation: the floor FIRST, then feature (a).** Slice E1 = the refusal floor: where a nat's
only source is a struct type that threads no evidence, REFUSE named at the boundary (the honest fix
is to make nat_dimvars/nat_set SEE struct-header nats — then the N3 gate at typeck.ax:868 fires and
names the missing evidence, instead of the silent nullary-ctor fabrication). This unblocks both
library campaigns, which already plan to design around it (nn F1, S5 F1-reopened). Slice E3 = feature
(a): the `@dim:` binding through struct args, so roq9 flips garbage→correct (A=2) and the symbolic
field read (F3) recovers its dim. Reject (b).

## F3 — field reads that thread dims

The split is measured: the LITERAL-instance field read works (f3lit, exit 2 — arr_name_subst,
typeck.ax:204, substitutes the bound atom into the field dims); the fn-NAT-bound one refuses,
honestly — `fn use[A](s: QState[A]) { vlen(s.re) }` gives AX0005 "cannot infer nat N ... no argument
carries its dim" (f3fn). So s.re does not silently degrade to a wrong value; it degrades to a
*refusal*, because `A` was never threaded INTO `use` (the same root as F2 — a struct param carries no
evidence for its header nat). The check-tier projection is correct; the gap is upstream, at the
struct param's evidence.

**Recommendation: fold into F2's feature (a) — do not scope F3 separately.** The literal case needs
nothing. The symbolic case is cured exactly when a fn-nat struct param threads its header nat as
evidence (E3); the field projection then has a real `A` in scope and the kernel call binds `N` from
`s.re`'s now-grounded dims. State that F3's honest AX0005 today is the *correct interim behavior*
under the E1 floor — no new silent-wrong surface, unlike roq9's value-position fabrication.

## F4 — the typed-let rescue spelling

`let re: Vec[f32, A] = s.re` is a PARSE error (probe f4: AX0002 "expected `]` or `:` in index" — the
annotation `Vec[f32, A]` is read as an index expression; typed lets on dim-carrying types aren't
grammar). It was proposed as a rescue for the F3 degradation.

**Recommendation: OUT of the campaign.** Once F3/E3 threads the dim through the projection itself,
the rescue spelling is unnecessary — there is nothing to rescue. It is a pure-ergonomics parse
addition (let-type annotations over dim-carrying types) with no evidence content; file it as a
follow-on, do not build it. If E3 slips, the rescue is a poor substitute anyway (it re-asserts a dim
the compiler still can't materialize).

## F5 — vti6's other clauses (enum-header nats; compound nat args)

Clause (1): enum headers taking nat params. Clause (3): compound nat args in applied heads
(`P2[N+1]` — the X4 rider fixed literals only, so compounds still refuse). Neither the std/nn campaign
nor the quantum S5 campaign pulls for either (nn's layers are structs; S5's carrier is `QState[A]`,
bare-A) — the S5 brief's own F1 settled on bare-A precisely because `2*A` inference is
one-directional (quantum-s5-options.md F1; typeck.ax:1021 documents the compound-axis defer).

**Recommendation: OUT.** Keep both refusing named (they do today). Revisit only if a customer lands;
this campaign is scoped by what the two downstream libraries need, and they need neither.

## F6 — the ladder and the two customers' acceptance

The campaign earns its "compiler-first" sequencing only if it unblocks the two libraries it precedes.
Two downstream pins, named as the ladder's final slices:

- **(a) a dim-GENERIC adjoint clause** — an rt_matvec-class op whose clause works at any `[M,N]` (the
  nn CORRECTION-2 cure). This needs F1-**v2** (generic closures + closure-call evidence + generic
  effect payloads), so it is the STRETCH pin. The v1-achievable version is a *wrapperless monomorphic*
  clause (mm22 deleted, still `[2,2]`-declared) — pin THAT for the v1 campaign, and pin the fully
  generic clause as v2's acceptance.
- **(b) the S5 typed-carrier re-run** — `QState[A]` with the CORRECT runtime `A` (the roq9 shape
  flipping from garbage to correct-or-refused). E1 delivers "refused" (honest); E3 delivers "correct"
  (A=2 on the f3lit-class shape). Pin both states.

---

## Proposed ladder (each compiler slice gated: rebuild-native + ax-test + re-bless)

1. **E1 — the refusal floor (roq9, artex-roq9).** Make nat_dimvars/nat_set SEE struct-header nats
   (parse.ax:1826, 1849) so the N3 gate (typeck.ax:868) names the missing evidence instead of the
   nullary-ctor fabrication (parse.ax:1889). No feature yet — a struct-only-inferable nat REFUSES
   named. Unblocks both libraries. Pin: roq9 goes check-error (was garbage-run); f3lit stays green.
2. **E2 — typed lambda params, body-seeding (F1-v1, artex-ukcj).** parse_lambda stops discarding
   (parse.ax:928); the lambda body tenv + arrset/`%st:` seed from the declared param texts (reuse
   struct_param_env/arr_struct_set). Kills the mm22/sc22/neg22 wrapper tax; closes the rw_arr L2
   edge. Pin: `fn(d: Mat[f32,2,2]) => matmul(d,..)` types, wrappers deleted (F1 pin a-v1).
3. **E3 — struct-param evidence, the `@dim:` binding (F2-a + F3, artex-vti6·2).** infer_args' struct
   arg arm (typeck.ax:1072/1096) emits `@dim:<nat>` for header dim slots, mirroring dim_bind. Pin:
   roq9 flips to correct (A=2); the fn-nat field read (f3fn) works (F6 pin b = correct).
4. **E4 (stretch / possible follow-on) — dim-generic closures (F1-v2).** generic-lambda header parse
   + evidence through ll_callclosure (llvm.ax:398) + dim-generic effect payloads (lift the clause_tenv
   literal-payload assumption, typeck.ax:431). Enables F6 pin (a) fully generic. Recommend deciding at
   the walkthrough whether this is in-campaign or the next one.
5. **File, don't build:** the typed-let rescue (F4); vti6 clauses 1/3 (F5); runtime struct-cell
   headers (F2-b); runtime field reflection (nn F2); general row-polymorphism.

## §-for-the-critic — what to fire at

**[source] claims (load-bearing, probe or read to confirm):**
1. **The roq9 root is nat_dimvars' `Array:`-only scan** (parse.ax:1826) — confirm by reading that a
   struct-applied-head dim slot is never collected, and that E1's fix (teaching nat_set to see it)
   makes typeck.ax:868 fire WITHOUT breaking the fixpoint (the whole selfhost unit has no symbolic
   dims — the fixpoint anchor, ev_collect identity). Re-probe: does any OTHER value-position nat
   reference fabricate the same way (a nat in a return type? a match-bound payload)?
2. **F1-v1 needs no closure-call evidence** — the claim is that literal/captured dims bake into the
   lambda body's arrset at the lambda site. Confirm against a REAL mm22-class clause: seed
   `fn(d: Mat[f32,2,2])`'s body and check the adjoint `matmul(d, transpose(bp2))` types AND emits the
   same IR the mm22 wrapper did (no evidence appended at the `fn(d)=>` call in gjoin). If the closure
   is called from a DIFFERENT nat context, does the baked dim still hold?
3. **E3's `@dim:` binding is sound for SYMBOLIC struct params** — the literal case is probed (f3lit);
   the symbolic case (`use[A](s: QState[A])`) threads the caller's own `A`. Confirm tyx_bind_arr's
   header-nat atoms (typeck.ax:1111-1137) carry into the evidence subst correctly, and that a struct
   with TWO differently-nat'd fields (`Dense[I,O]`, nn F1) threads both — not just single-nat QState.
4. **The dim-generic effect payload discrepancy** — probe effgen shows the DECLARATION
   `op[M,N](a: TR[M,N])` checks ok, contradicting the ADR-0137 "refused at the effect scan (p3h)"
   comment (typeck.ax:431-432). Locate where p3h ACTUALLY bites (the handler clause? the perform?) —
   this decides how much of E4's "generic effect payload" is already latent.
5. **F6 pin (a) may be unreachable in v1** — the fully dim-generic adjoint clause needs E4, which the
   ladder marks stretch/follow-on. Confirm the v1-achievable pin (wrapperless monomorphic clause) is
   the honest acceptance, and that the nn/S5 campaigns can proceed on E1+E2+E3 alone (they plan to).

**Probes to re-fire or extend:** every probe ran native; the roq9 garbage (`A%256` SIGFPE) wants a
raw-value read (return `A` un-mod'd via a two-digit exit or a print bridge) to pin the exact garbage
word the critics cited (51713282044648); and E2's rw_arr-edge close wants a lambda-param ARRAY
rewrite probe (an elementwise `a + b` on lambda-param Vecs) confirmed dead today and live after.

## CRITIQUE FOLD (probe critic, at bc0f44a — probes /tmp/ev-critic/; corrections bind)

Every fork direction SUSTAINED; the cost accounting corrected in three places:

**E1 is a design task, not a scan edit (NEW-2 — the headline hazard).** nat_dimvars is
a pure string fn with no ftable: to see that P2[N]'s N is a nat but Pair[T]'s T is a
TYPE param, it must consult the struct declaration (dgt_walk already computes the
dual-use classification at parse but never persists it as a mask). A naive
collect-capitalized-headers breaks `first[T](Pair[T])` — which works today (probed,
exit 3). E1's entire precision hinges on the classification; the fix shape is
persisting a per-struct nat-slot mask at decl time. CENSUS otherwise pure: the ONLY
struct-only-nat shapes in the tree are the two bugs (roq9, c1b) — every X4/trace/demo
carrier is literal-instantiated; the one mixed carrier (P2[N]+Vec[f32,N]) proven to
stay green (exit 140/50 — nat_missing needs only one source).

**E2's honest v1 line (NEW-6 + NEW-5)**: BROADER than literal-only — typed lambda
params work at literal dims AND at symbolic dims bound by the enclosing fn's nats
WHEN that nat is captured (the fn-path proxy proves both, exit 3/3; the capture-set
cost is real but light). What stays v2: a lambda generic in its OWN nat (fn[N] isn't
syntax — AX0017). COST CORRECTED: parse_lambda discards the types, so E2 first widens
the ALam node to carry param texts (~7 match sites) then seeds THREE typeck sites
(tc_lam, ev_walk's ALam, dperf_walk's ALam) — the @opt: precedent's tenv-seed half is
known risk; the AST-widening half is new surface, named.

**E3 verified structurally**: the mechanism exists (tyx_bind_arr's TyEnum atoms;
ret_ty→ty_of_name_b static substitution); it cures BOTH roq9 and c1b (the generic-
ctor poison — probed leaking `O` to stdout exit 0, the same fabrication with two
nats; the literal-static return substitutes and binds); the Dyn hole flips to the
refusal CONSISTENTLY with the existing N3 posture (not a new gradual tension);
two-nat Dense[I,O] rides the per-axis walk. E1 strictly BEFORE E3 (the @dim: binding
is inert until the natset sees struct nats); E2/E3 orthogonal (disjoint code).

**The p3h contradiction resolved (NEW-3)**: the typeck.ax:432/parse.ax:1439 comments
claiming declaration-time refusal are STALE — dim-generic effect-op declarations
check OK at HEAD; p3h actually bites at the CLAUSE (a symbolic payload's field read
refuses named "struct type statically unknown" — honest, unlike the fn path's
fabrication). E4 is therefore "E3 for clause binders", not an unlock of a refused
surface; correctly stretch.

**NEW-1 (anchor drift)**: the roq9 garbage has THREE faces (an ASLR-varying pointer
word via print; a bare-return leaking the ctor name at exit 0; SIGFPE on A%256) —
uglier than the brief's single characterization; strengthens E1. Both stale-comment
sites and this characterization to be corrected in the ADR. Low-priority follow-up
flagged, not probed: spz clones × struct-arg @dim preservation.

**The acceptance pins re-scoped**: (a) the nn proof at v1 = a WRAPPERLESS MONOMORPHIC
adjoint clause (fully-generic needs E4); (b) the S5 carrier flip: E1→refused,
E3→correct — both empirically pinnable.

## DECIDED (owner walkthrough, 2026-08-28 — all four forks signed as recommended)

- **E1 confirmed**: the refusal floor via the decl-time nat-slot mask (dgt_walk
  persists the classification; nat_dimvars consults it) — struct-only-nat fns refuse
  named; Pair[T]-class untouched; the mixed carrier stays green.
- **E2 confirmed at the critic-corrected v1 line**: typed lambda params at literal
  dims + symbolic-in-enclosing-nat-when-captured; the ALam widening (~7 sites) +
  three typeck seed sites owned; lambda-own-nat generics stay v2.
- **E3 confirmed**: struct-param @dim binding (infer_args from arg types; the X3
  ctor-inference reversed; no layout change) — cures roq9 AND the ctor poison;
  the Dyn hole refuses consistently; ordered after E1.
- **The ladder confirmed**: E1 → E2 → E3, E4 ("E3 for clause binders") the recorded
  stretch; the campaign acceptance = the two customer pins (a wrapperless
  monomorphic adjoint clause; the S5 carrier flip E1→refused / E3→correct); the
  stale p3h comments + the roq9 three-face characterization corrected in the ADR.

Design ACCEPTED → ADR-0141.
