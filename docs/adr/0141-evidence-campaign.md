<!-- fable-5 · 2026-08-28 · context: the owner-decided COMPILER-FIRST campaign (beads
     artex-ukcj + artex-vti6 clause 2 + artex-roq9) preceding both library campaigns
     (std/nn, quantum S5). Produced by the options brief
     docs/design/evidence-campaign-options.md (probe-backed, /tmp/ev-probes) and one
     adversarial probe critic (/tmp/ev-critic; the fold binds): the roq9 root LOCATED
     (nat_dimvars scans only Array: param texts — struct-header nats never enter the
     fn nat set; the body's nat is a dangling nullary ctor with THREE garbage faces:
     an ASLR-varying pointer word via print, a bare-return leaking the ctor name at
     exit 0, SIGFPE on modulo); E1's hazard NAMED (the nat-vs-type-param header
     classification — naive collection breaks Pair[T]; the fix is a decl-time
     nat-slot mask); E2's v1 line BROADENED (literal + symbolic-in-enclosing-nat-
     when-captured) and its cost corrected (the ALam AST widening); E3 verified
     structurally (cures roq9 AND the c1b generic-ctor poison); the p3h comments
     proven STALE (dim-generic effect declarations check OK at HEAD; the clause path
     degrades honestly — E4 is "E3 for clause binders"); the census PURE (the only
     struct-only-nat shapes in the tree are the two bugs). The four forks signed
     as recommended 2026-08-28. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-28
bead: artex-roq9 (E1's bug); artex-ukcj (E2); artex-vti6 clause 2 (E3); the customers:
  std/nn (nn-options.md — the backward gate), quantum S5 (quantum-s5-options.md —
  the typed-carrier option)
---

# ADR-0141 — The evidence campaign: typed lambda params, struct evidence, and the honest floor

## Context

The X3 evidence law (ADR-0137): nats materialize runtime evidence only through Array
params at typed call sites. Two independent critics measured what everything else
costs: lambda params are Dyn (the types parse and are DISCARDED — parse_lambda), so
every adjoint wrapper exists and the entire reverse-AD surface is monomorphic per
shape; struct-typed params bind nats at CHECK but materialize no evidence — and
instead of refusing, the compiler FABRICATES (roq9: the body's nat is a dangling
nullary ctor — a pointer word, a leaked ctor name at exit 0, or SIGFPE, depending on
use); the same fabrication reaches through generic ctor returns (the c1b poison).
The owner signed compiler-first (2026-08-28): fix the root before either library
campaign builds on it.

## Decision (the four signed forks)

1. **E1 — the refusal floor.** dgt_walk persists a per-struct NAT-SLOT MASK at decl
   time (it already computes the dim/type dual-use classification and drops it);
   nat_dimvars consults the mask, so struct-header nats enter the fn nat set and the
   existing N3 gate refuses struct-only-nat fns NAMED. The hazard is the
   classification itself: type-param headers (Pair[T]) must stay untouched — the
   mask, not a naive capitalized-header scan. Census: pure floor (the only
   struct-only-nat shapes in existence are the two bugs; every carrier in-tree is
   literal-instantiated; the mixed carrier P2[N]+Vec[f32,N] proven green — one
   evidence source suffices).
2. **E2 — typed lambda params, the corrected v1 line.** The ALam node widens to
   carry param texts (~7 match sites — the types stop being discarded); three
   typeck sites seed from them (tc_lam, ev_walk's ALam arm, dperf_walk's ALam arm —
   the X1 clause_tenv pattern, minus its persisted side-table). The v1 line:
   literal-dim params work outright; symbolic dims bound by the ENCLOSING fn's nats
   work when that nat is captured (the capture-set cost is real but light). A lambda
   generic in its OWN nat (fn[N]) stays v2 — not syntax today. The wrapper tax
   (mm22/sc22/neg22-class) dies at the body level.
3. **E3 — struct-param @dim binding.** infer_args binds struct-header nats from
   struct-typed args' TYPES at call sites (the X3 ctor-inference reversed; the
   tyx_bind_arr atoms + ret_ty's static substitution are the existing mechanism; NO
   layout change — runtime struct headers stay rejected). Cures roq9 (correct
   evidence instead of the E1 refusal, where the type is known) AND the c1b poison
   (literal-static returns substitute and bind). The Dyn hole refuses consistently
   with the N3 posture. Strictly AFTER E1 (the binding is inert until the natset
   sees struct nats). E2/E3 orthogonal.
4. **E4 — the recorded stretch, not this campaign**: "E3 for clause binders" —
   dim-generic effect payloads already DECLARE fine (the p3h comments are stale,
   corrected here); a symbolic payload's field read refuses honestly at the clause;
   threading the payload's header nats through clause_tenv makes generic adjoint
   clauses real. The nn campaign's fully-generic backward waits on it; the v1
   acceptance is the wrapperless MONOMORPHIC clause.

## The ladder (each slice gated; stop-per-slice; Opus gate-holders)

- **E1** the nat-slot mask + the refusal floor (roq9 flips to named; c1b flips to
  named; Pair[T]/the mixed carrier/all literal uses byte-identical) — parse + the
  natset seam.
- **E2** the ALam widening + the three seed sites (the wrapper-tax kill; the L2
  rw_arr lambda edge closes for typed params) — parse + typeck.
- **E3** the @dim binding from struct-typed args (roq9's shapes flip to CORRECT;
  the S5 carrier probe correct; c1b computes) — typeck's evidence seams.
- **The campaign acceptance**: (a) a WRAPPERLESS monomorphic adjoint clause (the
  X4 mm22-family dies in a probe rewritten without wrappers); (b) the S5 carrier
  flip pinned both ways (E1→refused, E3→correct).

## Consequences

- The X3 law's holes become named refusals, then features: no path fabricates.
- std/nn's ladder becomes cheap (the wrapper tax dead; the backward's full
  generality waits only on E4); quantum S5's typed-carrier option reopens (its
  signed explicit-arity spine does not depend on it).
- The stale p3h comments (typeck.ax:432, parse.ax:1439) are corrected in E1's
  slice; the roq9 three-face characterization recorded here supersedes the bead's.
- NOT done here: E4; runtime struct headers (rejected unless forced); the typed-let
  rescue spelling (unnecessary once E3 threads projection); vti6 clauses 1/3 (no
  customer); lambda-own-nat generics (fn[N] syntax + closure-call evidence).

## Execution ledger

- E1 (the nat-slot mask + floor; roq9): 179833d — the @nm: mask derived by REUSING
  the fn-path classifier over @s: field encodings (the dgt_walk-persist plan was the
  wrong phase — one primitive, one verdict; the stop-hatch reported and cleared);
  ftable threaded through nat_set's 8 call sites (the evidence-order invariant held);
  all three roq9 faces + the c1b poison flip to positioned refusals naming the
  struct + citing E3; precision held (Pair[T] unchanged, the mixed carrier green,
  literal IR byte-identical); the census confirmed by the suite (1011/0, nothing
  newly refuses); the stale p3h comments corrected. Ordering note recorded: masks
  read from the ftable-under-construction — the same declare-before-use discipline
  @s:/@tp: carry. natdim 70/70; fixpoint, re-blessed.
- E2 (typed lambda params; ukcj): dcbf4db — ALam widened (names, ptypes, body); THE
  CORRECTED COST recorded: ~68 occurrences across 10 passes (~7 substantive;
  exact-arity patterns force the cascade — the stop-hatch tripped at the ~7 estimate,
  the coordinator authorized GO: quantitative overrun, design unchanged). The three
  seed sites + rw_arr's arm; THE CAPTURE VERDICT: symbolic-in-enclosing-nat WORKS
  with zero new closure machinery (the nat captures like any local, escaping
  closures included — pinned). The wrapper-tax kill PROVEN (the mm22-class adjoint
  wrapperless: native 111506 exact, interp equal, compiles away). The one sanctioned
  flip: the L2 lambda edge, typed params only. fn[N] stays AX0017; spz lifting
  type-erased (pre-E2, probed safe — the E4/v2 note). natdim 74/74, ad_tests 70/70;
  fixpoint twice, re-blessed.
- E3 (struct @dim binding; vti6.2): 1574b4a — three type-level seams in typeck.ax, no
  layout change: (1) struct_ev_mirror at infer_args' base case reflects tyx_bind's
  TyEnum nat atoms into the @dim: channel (only-if-absent — an Array sibling stays
  authoritative; one mirror flips BOTH nat_missing's refusal and ev_args' emission);
  (2) subst_dim_atoms in ret_ty's applied arm — literal-static generic-ctor returns
  substitute (mk→Dense[2,2]), THE C1B CURE; (3) nat-aware param_tenv/def_tenv under a
  self-atom natb — a nat-header struct param carries its header nats as atoms, so the
  SYMBOLIC arm threads (rows(d), s.re; the one sanctioned extension, reported via the
  stop-hatch: pure type-level, byte-identical for every non-nat-generic fn). The Dyn
  hole keeps E1's refusal verbatim. roq9's three faces flip refused→CORRECT (2/2/102);
  precision held (Pair[T], mixed carrier, all-literal byte-identical). natdim 78/78
  (5 new E3 pins; the two sanctioned refusal tests re-pointed), ad_tests 70/70;
  fixpoint twice, re-blessed.
- Acceptance (the two customer pins): BOTH GREEN at 1574b4a — (a) the wrapperless
  MONOMORPHIC adjoint (typed-lambda + real matmul/transpose over a struct carrier
  TR[2,2]) composes at 111506 matching the wrapper version (inherited from E2,
  unregressed under E3); (b) the S5 carrier flip pinned both ways (E1→refused on the
  Dyn hole, E3→correct on field composition: vlen=3, vdot=140). The E4 boundary
  re-confirmed: a nat-generic op DECLARATION checks OK; the clause body is where E4
  bites. THE CAMPAIGN IS IMPLEMENTED — artex-roq9 closes; the nn ladder inherits a
  real forward over nat-generic layers (E3) + the dead wrapper tax (E2); full backward
  generality waits only on E4 (artex-vti6, its own design session).
