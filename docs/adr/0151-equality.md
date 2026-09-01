<!-- fable-5 · 2026-08-31 · context: the equality design session (bead artex-1ros —
     ADR-0149 decision 2 elevated it out of a walkthrough box; the owner flagged the
     overload/protocol question). Produced by docs/design/equality-options.md and one
     adversarial critic (the fold binds): the overload SUBSTRATE already exists (the
     structure/instance/law surface routes operators to user instance-ops today;
     Bool-returning ops confirmed — mth_iop_ret infers from the body; the wiring is
     ~2-3 sites incl. a NEW AEq/ANe ev_walk arm); dicts are STRING-KEYED (no
     compound-key interaction); match shares only the CTOR-RECURSION SPINE (no
     PStr/PFloat — string patterns silently bind-any + emit invalid IR, the bug
     filed); cycles are constructable (set(l,0,l)) and an unguarded walker SIGSEGVs
     (probed) — the guard is the E1 floor; compound `<` is a LIVE tier divergence
     TODAY (native address-compare vs interp false — probed); the walker is cheap
     (~3ns/element); the Dyn-vs-static dispatch split is REAL (instances invisible
     through Dyn — probed on `+`). Both forks owner-signed 2026-08-31. -->
---
status: accepted
date: 2026-08-31
bead: artex-1ros (the session — closes with this ADR); the equality tier-divergence
  bug (closed by E1); the match-literal-pattern bug (W1/W2 absorbs); artex-msvc (epic)
---

# ADR-0151 — Equality: derived structural, the instance hook, and no silent path anywhere

## Context

W0 (ADR-0149) made compound `==` an interim refusal, killing the tier-inconsistent
identity silently shipping before it. This session designs the destination: what
`==` means, how a user type customizes it, and how every path stays honest. The
critic's probes fixed the floor: the cycle guard and the `<` refusal are not
optional, and the dispatch split is the one real design fork.

## Decision (the two signed forks)

1. **THE DISPATCH LAW: DIE NAMED ON DYN for overriding types.** Instance `eq` fires
   on nominal static types (the op_inst_res route). The derived runtime walker
   carries the SET OF TYPE NAMES that declare an `eq` instance (an emitted global on
   the native tier; the ftable on the interp); a Dyn `==` touching such a type DIES
   NAMED ("this type overrides `==` — compare it typed"). The same pair can never
   compare two different ways silently — the divergence class this session exists
   to kill is impossible by construction. (The `+` overload's inherited split is
   noted as prior art this law deliberately rejects for equality; whether `+`
   adopts the same law is filed, not decided here.)
2. **THE LADDER, signed as amended by the fold:**
   - **E1 — derived structural `==`/`!=` (both tiers, one spelling of one compare):**
     deep structural on lists/dicts/enums/structs; leaves: ints by value, Str by
     content, F64 by IEEE (`[NaN] == [NaN]` is FALSE — the non-reflexivity
     documented); dict comparison ORDER-INSENSITIVE (same key-set, equal values);
     the ctor-recursion spine shared with match (the leaf delta table from the fold
     is the law — match stays leaf-poorer until the literal-pattern bug's fix);
     closures REFUSE named; `$buf` REFUSES named; the preserved carve-outs stand
     (same-address reflexivity short-circuit, compound-vs-scalar sentinels).
     **THE CYCLE GUARD SHIPS IN E1**: a depth cap → a named death (never a stack
     overflow). **THE COMPOUND-`<` REFUSAL SHIPS IN E1**: the live
     native-address-vs-interp-false divergence dies named (ordering semantics is a
     future session; refusal is the floor).
   - **E2 — the instance hook:** `eq` as an instance op (the tc_eq arm + op_iname
     "eq" + the new AEq/ANe ev_walk rewrite arm — the mres_scan/op_inst_res
     machinery reused); derived-structural remains the default for every type
     without an instance; the E1 walker gains the overriding-name set + the Dyn
     death (the dispatch law). A user `eq` must return Bool-shaped (i64 0/1) —
     checked.
   - **E3 — niceties, filed:** per-type specialized eq emission (the walker is
     ~3ns/element — no urgency); guard-message polish; the `+`-adopts-the-law
     question; ordering (`Ord`) as its own session.
   Every step is a pure widening from W0's refusal — nothing regresses.

## Acceptance

- The census's equality faces flip: aliased/fresh compounds compare STRUCTURALLY
  and identically on both tiers; the tier-divergence bug closes.
- A cyclic value's `==` dies named (probe-pinned); compound `<` dies named on both
  tiers (the live divergence closed).
- A user type with an `eq` instance: typed comparisons use it; the same type
  through Dyn dies named (the dispatch-law pin).
- The suite green; the W0 refusal tests updated to the new semantics with arguments.

## Consequences

- The instance-op surface becomes the language's protocol seed with a clean
  precedent: overloads never create silent path-dependence — the Dyn boundary
  refuses rather than guesses.
- Match-vs-`==` shares one spine; the literal-pattern bug's fix later inherits the
  leaf table.
- NOT done here: ordering semantics; the `+` law adoption; PStr/PFloat patterns;
  per-type eq specialization.

## Execution ledger

- E1 (derived structural + guards + `<` refusal): LANDED (see the feat commit) —
  ax_eqd/av_seq depth-carrying walkers (one semantics, both tiers; reflexivity
  first; dict order-insensitive via ax_map_find; ctor name+arity+fields; leaves
  int/Str-content/F64-IEEE); depth 10000 → the named cyclic death; the compound-<
  refusal at check (tc_cmp/ord_diag) AND runtime both tiers — which required a NEW
  ordering-only evidence path (fs_udyn marker 5, distinct from arithmetic's fs_dyn 4
  so the raw-pointer floor is never tag-probed): the Dyn-typed ordering guard was
  unreachable without it. BONUS FIXES: the latent W0 asymmetry (0 == list answered
  1 interp / 0 native — now unequal both tiers). FINDING preserved-not-changed:
  string < is ADDRESS-BASED today (Str is tag-1, the ord fallback is raw compare) —
  filed for the Ord session. eq_tests.ax new (7/7, both tiers); the structlit pin
  flipped with its argument; fixpoint twice; BOTH seeds re-blessed; suite green
  (fuzz gate 0 crashes).
- E2 (the instance hook + the dispatch law): —
