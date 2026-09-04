<!-- fable-5 · 2026-09-04 · bead artex-jzbq.5 (proved-manual memory, doctrine rung 3) —
     MECHANISM design within the signed row (ADR-0153; the ct6w transport landed at 92f3e0f).
     The jzbq.2 spike format: candidates + costs + anchors per need, prior art, one
     recommendation. Design only — no implementation. All code anchors verified read-only on
     main at HEAD 92f3e0f; probe logs under /tmp (standard caps). -->

# Spike: the proved-manual mechanism — how `mem_free` carries and discharges its obligations

**The question.** The doctrine row is signed: proved code can take `free`, safety by
DISCHARGE, undischargeable = honestly ADR-0050-unsafe (rows 13/17, ADR-0153). The ct6w slice
landed the TRANSPORT — per-call-site obligation collection on the ADR-0116 SSA spine walk
(`verify.ax::callsite_obls`), contract-into-caller substitution, lia/Z3 discharge, the
positioned report surface (`llvm.ax::cs_report`). What it did NOT provide is the ct6w hook's
three needs: a fact domain beyond L1 arithmetic, flow-sensitive fact retraction, and a
contract source for intrinsics. This spike designs each and recommends one coherent v1.

**The gap, pinned live (probe, 2026-09-04, HEAD 92f3e0f):** a program whose `main` reaches
both a double-free and a use-after-free (`mem_alloc`/`store64`/`mem_free`/`mem_free`;
`mem_free` then `load64`) passes `ax check` AND `ax verify` silently — `ok`, "no un-declared
Failure surface", exit 0. Today the only static guard on `mem_free` anywhere is AX0032 R3
(free-of-region-born, grade.ax:911), which speaks provenance, not liveness.

**The headline, up front:** the recommendation is a **linear-capability token discipline
discharged by the walk's own bookkeeping — no solver, no VC IR change, no Z3 dependency**
("the token facet"), riding the same SSA spine walk ct6w rode, gated by the presence of
`mem_free` in a body (the row-13 opt-in), with a seven-entry static intrinsic contract table
and the visible-alias-spine tracking the AX0032 born-set already proved cheap. Uninterpreted
predicates are the named v2 escalation lane (aliasing edges, interprocedural contracts), not
the v1 mechanism. The tokens are **affine, not linear** — consume-at-most-once — because the
stdlib's own adopt-into-GC idiom (wire.ax builds cells from `mem_alloc` and hands them to the
ambient heap via `cell_val`, never freeing) makes exactly-once the wrong law.

---

## §1 Need 1 — the fact domain: `live(p)` is not a `cmp` over i64 terms

### Candidate (a): uninterpreted predicates in the VC IR

Extend VPred (verify.ax:9–15) with `["pred", "live", t]`; hypotheses assert `live(p)` at
births, goals demand it at derefs/frees. Z3 handles uninterpreted predicates natively.

Costs, concrete:
- **The lia floor cannot say it.** `lia.ax` is FM elimination over linear arithmetic
  (`discharge_lia`); every `live` obligation escalates past it, making Z3 a **hard
  dependency** for the entire proved-manual class — against the grain of ADR-0094/0098's
  Z3-free decidable floor, and against the ct6w cost posture (lia discharges first, Z3 is
  the escalation).
- **Retraction does not fit a monotone hyp list.** A VC's hyps are a set; `free(p)` must
  make `live(p)` FALSE downstream. Encoding that in first-order hyps means indexing the
  heap by time (`live_1(p)`, `live_2(p)` — hand-rolled SSA over a heap predicate) or a full
  separation-logic embedding. That is the Prusti/Viper lane (see §5) — heavy encodings for
  a property the walk already knows syntactically.
- Generality is real: predicates handle aliasing edges (`live(p) ∧ p == q ⊢ live(q)`) that
  name-keyed sets cannot. That is exactly where the hybrid keeps them (v2, §6).

### Candidate (b): a linear capability token discipline — no SMT at all

`mem_alloc` MINTS a token fact for the bound name; `mem_free(p)` REQUIRES and CONSUMES it;
`load64`/`store64` REQUIRE it. Discharge is the walk's bookkeeping: flow-sensitive set
operations on a structure threaded exactly where `sw_go` already threads `env` and `path`
(verify.ax:551–579). No solver call on the token question; lia keeps its existing role
(path conditions). Undischargeable = a named, positioned report line, never a silent pass.

Cost: near zero. The walk is already path-sensitive (branch arms get `dict_copy`'d
environments); the token structure is one more threaded record — the ct6w "additive, no new
traversal" precedent (the Obs third slot, verify.ax:420–422). The opt-in gate (§4) makes it
free on every fn that never frees.

### The `lin ≡ gr[1]` investigation (does the grade already know?)

Investigated against ADR-0126/0127 as landed: **no — the multiplicity machinery cannot carry
this, for two structural reasons; steal its vocabulary, not its machinery.**

1. **The usage semiring is order-blind.** `⊗` (seq) is component ADD on `U(lo,hi)`
   intervals; it counts uses, it does not sequence them. `free(p); load64(p,0)` and
   `load64(p,0); free(p)` are the same count — and use-after-free is precisely an ORDER
   property. gr[1] on a token value gives "consumed at most/exactly once" (the double-free
   half in count form) but can never see the temporal half.
2. **The discipline is per-operation-KIND, not per-binder.** A pointer is legally deref'd
   many times and freed at most once — that is `requires` (unlimited) vs `consumes` (affine)
   split by which intrinsic touches it. One binder grade cannot say both; the split lives in
   the contract table (§3), which is exactly what a grade annotation cannot express today.

What the grade DOES offer: the surface vocabulary for v2 — `lin`/`aff` on a pointer-typed
PARAM as the spelling of "callee consumes this token" in the interprocedural contract, riding
the callsite_obls transport. That is the honest sense in which "the grade already knows": as
the future contract syntax, not the v1 discharge engine.

### Verdict on need 1

**(b), tokens, with the hybrid honestly named**: tokens for the common flow (all of v1);
uninterpreted predicates reserved as the v2 lane for the edges tokens refuse (aliasing
beyond visible spines, interprocedural summaries) — added only if the refusal list proves
too tight in practice. (a) as the primary mechanism is rejected: heavier, a hard Z3
dependency, and its one advantage (aliasing) is a class both existing tiers already skip
identically (the AX0032 laundered-fixnum posture, grade.ax:831–837).

## §2 Need 2 — flow-sensitive retraction: what the walk actually is

**Raw fact about the spine walk:** `sw_go`/`sw_val` is not a monotone dataflow fixpoint — it
is a **path-sensitive tree walk**. `path` grows down each branch, but every `if`/`match` arm
gets its own `vpath_copy`/`dict_copy` (verify.ax:557–558, 526–548); paths are enumerated by
branching, not joined into a lattice. So `free(p)` needs no retraction of an accumulated
hypothesis — it needs a **threaded state update** on a structure that rides beside `env`:

- **The token map** (`birth-id → state`, plus `name → birth-id` for alias spines) threads
  down let-chains exactly as `env` does. `free` flips the id to CONSUMED on this path;
  every later occurrence of any name bound to that id reports. The ct6w precedent holds:
  same records, same traversal, one more threaded structure.
- **One real delta vs `env`:** `env` deliberately never leaks out of value position
  ("no env leaks outward", sw_val's contract, verify.ax:367). Token EFFECTS must — a
  `let x = if c { mem_free(p) 1 } else { 0 }  ...rest` consumes on one arm inside value
  position, and `rest` must see it. So the token map is host-mutated (the `obs`/`ctr`
  idiom — dicts and lists mutate in place through the walk) with an explicit **join rule**
  at value-position branches:
- **The join law: freed-on-ANY-arm = dead after the join** (intersection of live sets — the
  conservative direction the doctrine names). A deref after the join needs the token live on
  all arms; a free after the join likewise (the arm that freed would double-free).
  Refinement available for free: the arm's path condition is already a lia-shaped fact, so a
  provably-dead branch (`discharge_lia` on the guard) can be excluded from the intersection
  — optional precision reusing the existing discharger, zero new machinery.
- **Loops (ADR-0116's own answer):** loops HOIST to `$loop$` helpers with state params; the
  walk sees the loop body as a fn body. Two laws fall out **by construction** rather than by
  a separately computed invariant:
  - a token minted AND consumed inside the body (alloc/free scratch per iteration — the
    lib/std/time.ax `clock_gettime` pattern, time.ax:37–46) is iteration-balanced: clean;
  - a free of a loop-STATE PARAM is a free of an un-minted name (params carry no token in
    v1) — reported. That is exactly the second-iteration double-free, caught as
    "free-of-foreign" without any loop-specific token logic. The implied token invariant
    ("token state at back-edge = at entry") never needs separate computation in v1.

**Answer to the need as posed:** retraction does NOT demand a different traversal; it
demands one more host-mutated threaded structure + a join rule at branches — a step beyond
the ct6w "one more slot," but the same walk, and structurally inert (empty map, no-op arms)
on any fn the opt-in gate skips.

## §3 Need 3 — the intrinsic contract table

`mem_free`/`mem_alloc`/`load64`/... are intrinsics (llvm.ax:561–575), not `where`-refined
fns — `cs_all`'s target gate (nonempty slot-2 prefs) never fires for them. The contract
source is a **static table in verify.ax**, data-shaped (a dict keyed by intrinsic name →
`[produces, consumes, requires-slots]`) so later growth is data, not code:

| intrinsic | contract |
|---|---|
| `mem_alloc(n)` | produces token(result) |
| `mem_realloc(p, n)` | consumes token(p), produces token(result) — realloc may move; the old name dies |
| `mem_free(p)` | consumes token(p) |
| `load64(p, off)` / `load8` | requires token(p) live |
| `store64(p, off, v)` / `store8` / `store_f32` | requires token(p) live |
| `memcopy(d, s, n)` | requires token(d), token(s) live |

**The one design question — scope — answered honestly: v1 is the mem floor only.** The
sb/wire seam fns (`sb_push`, `wire_frame`, `wire_read` — raw pointers crossing through Str
cells under the bxnr.10 machine-word law) are unit fns, not intrinsics; hardcoding std
internals into verify.ax's table is a layering smell, and their pointers cross exactly the
identity/aliasing seam v1 refuses. Their correct v2 shape is the general interprocedural
contract (consumes/requires spelled on the fn — the grade-vocabulary spelling of §1 —
carried into callers by the callsite_obls transport), at which point the static table stays
seven entries forever and everything else is declared, not tabulated. Named residual: a
`@memcontract:` ftable channel is the cheap intermediate if std wants to declare before the
surface spelling exists.

One boundary note: `cell_val` (the bxnr.10 adoption point) neither requires nor consumes in
v1 — adoption into the ambient heap is GC's business. Its argument keeps an unconsumed token
(legal — affine), and the adopted value's later life is out of the mem-floor class. A free
AFTER adoption still reports (the name is used post-consume only if the free came first —
covered by the any-use-after-consume law, §6).

## §4 The boundaries (from the signed rows)

**Row 17 — region-born must never acquire a free-token. Verify RE-DERIVES; no sharing.**
The AX0032 born-set (`rgb_born`'s `bs`, grade.ax:857–875) is check-tier state inside
grade.ax; verify.ax does not import grade.ax and should not (the check/verify layering, and
the two walks answer different questions on different traversals). The exclusion holds
without sharing because of three facts: (1) check runs first — any VISIBLE free-of-born was
already refused (AX0032 R3), so such programs never reach verify; (2) the token walk's
minting visibility (direct `mem_alloc` on a let spine) is the same syntactic class as
`rgb_born`'s birth visibility — a birth check cannot see, verify cannot see either, so no
false token is ever minted for a laundered region birth; (3) belt: one guard arm — **no
minting inside a detected `region(fn() => ..)` bracket** (reusing the rgn_std_region-shape
name-hijack guard, grade.ax:992–998) — closes the residual where a future widening of one
walk but not the other could skew them. Pin in the lane: a region-interior alloc+free
neither mints a token nor produces a false discharge. `region_result` needs no table entry:
its result is ambient-born but was never minted (only direct `mem_alloc` mints), so a free
of it is free-of-foreign — reported, which is correct (it is a GC-adopted copy).

**Row 13 — opt-in shape.** The mechanism triggers **per fn, on the presence of `mem_free`
in the body** — no new surface syntax, no annotation. A fn that never frees carries zero
obligations and zero walk cost (the report-freeze precedent: cs_report contributes nothing
on a unit with no refined-callee call, llvm.ax:6232–6233). Derefs alone do NOT trigger —
load/store over GC-owned or foreign memory is the standing ADR-0050 posture and obligating
every `load64` in rt.ax/wire.ax would explode the surface for zero doctrine gain (the
runtime is trusted by definition — ADR-0050's own consequence). Undischargeable = a named,
positioned report line; **exit stays 0** (the ct6w policy as recorded; the strict-mode
promotion is the same named P3 follow-up, one switch for both channels). Cost bound: the
ct6w +8.6% precedent is the ceiling; expected cost here is ~0 on free-free units (the
overwhelming majority — the compiler unit's `mem_free` census is a handful of fns) and
set-bookkeeping-only on the rest, with no solver in the loop.

**Aliasing posture — track the visible spine, name the rest uncovered (the AX0032 list
posture; NOT refuse-visible-aliases).** `let q = p` binds q to p's birth-id (the `rgb_bind`
precedent shows spine tracking is cheap); free through either name consumes the one token;
both names die. Everything else — laundered fixnum arithmetic (`let q = p + 0`),
container-mediated aliases (`get(d, k)`), pointers through Str cells, interprocedural
aliases — makes the value FOREIGN (no token), and every free/deref of a foreign value
reports undischargeable. **The soundness direction is preserved by construction:** tokens
mint only at distinct `mem_alloc` births, distinct births never alias, and unknowns never
acquire tokens — so laundering can only cause honest "cannot prove" reports, never a false
discharge. Refusing visible aliases outright was considered and rejected: it buys no
soundness (tracking already has it) and breaks the legal `let q = p  mem_free(q)` shape.
The uncovered list is documented verbatim in the law comment, mirroring grade.ax:831–837.

## §5 Prior art (one paragraph each)

**ATS — linear proofs of views.** ATS threads `addr@type` "at-views" as linear proof values:
`ptr_alloc` yields the view, `ptr_free` consumes it, every load/store demands it; the
praxi/primitive contracts are a table, and discharge is type-checking, not solving. *Steal:*
the whole shape — view-as-linear-token + a contract table for primitives + no solver — is
candidate (b); ATS is the existence proof that this class needs no SMT. *Avoid:* surfacing
the proof terms — ATS makes the programmer write and thread the views (its ergonomic cliff);
Artex's tokens are walk-internal facts the programmer never sees, in keeping with "proof is
one more thing a grade carries" (ADR-0125), not one more thing the programmer carries.

**Verus / Prusti — ghost permissions.** Verus pairs a raw pointer with a `PointsTo` ghost
permission token — a tracked value checked by linear typing and erased at runtime; the SMT
solver sees arithmetic, the type system sees linearity. Prusti (via Viper) instead encodes
capabilities as separation-logic predicates inside the solver. *Steal:* Verus's division of
labor — linearity by structural checking, arithmetic by the solver — which is precisely the
tokens-for-flow / lia-for-path-conditions split recommended here. *Avoid:* Prusti's
predicates-in-the-solver route for v1 — it is candidate (a)'s cost writ large (encoding
weight, solver dependence), adopted by that project because it had a solver-first substrate;
Artex's walk-first substrate points the other way.

**Rust — borrow-as-affine.** Ownership makes drop automatic and double-free unrepresentable;
borrows are affine capabilities scoped by lifetimes; the interprocedural story is entirely
signature-carried (a fn's type IS its memory contract). *Steal:* affine (at-most-once), not
linear — leaking into an ambient collector is legal, matching the wire.ax adopt idiom; and
the insight that fn signatures as contracts are where interprocedural goes (v2's
grade-vocabulary spelling + the callsite_obls transport). *Avoid:* the borrow checker as a
mandatory surface gate — the signed doctrine says "no borrow checker" (ADR-0153
consequences); the opt-in, report-tier posture keeps proved-manual a lane you take, not a
wall you hit.

## §6 RECOMMENDATION — the token facet (one coherent v1)

**The mechanism.** An affine free-token discipline on the SSA spine walk, verify-tier,
opt-in by `mem_free` presence:

1. **Mint at birth:** a direct `mem_alloc` in a let spine mints a token (birth-id keyed);
   `mem_realloc` consumes and re-mints. No minting inside a region bracket (row 17 guard).
2. **Alias spines share the token:** `let q = p` binds to the same birth-id (visible-spine
   tracking only; everything else is foreign).
3. **Consume kills the names:** `mem_free(p)` requires the token live on this path and
   consumes it; **any later occurrence of any name bound to that birth-id on the path
   reports** (any-use-after-consume — catches deref-after-free AND escape-of-freed in one
   law, no per-use-kind analysis at use sites).
4. **Require at the floor:** `load64`/`store64`/`load8`/`store8`/`store_f32`/`memcopy` on a
   TOKEN-CARRYING name require it live. (Foreign-pointer derefs stay ADR-0050 — see
   coverage.)
5. **Join law:** freed-on-any-arm = dead after the join (live-set intersection); optional
   lia pruning of provably-dead arms.
6. **Loop law:** by hoisting — iteration-local balance is clean; free-of-loop-state-param
   is free-of-foreign, reported (the second-iteration double-free, caught by construction).
7. **Contract source:** the seven-entry static table (§3), dict-shaped.
8. **Report surface:** the cs_report arrangement verbatim — a `manual` line class in
   `fail_report` between `callsite` and `refine`: named + positioned failures
   (`  manual     mem_free at L:C — cannot prove live(p): consumed at L':C'` /
   `— foreign pointer (no visible birth): honestly ADR-0050-unsafe here`), a closing
   `d/N proved-manual obligation(s) discharged (token discipline)` count, freeze on units
   with no `mem_free`, exit 0.

**Honest coverage list.**
- *Proves (discharged, zero runtime cost):* intra-fn alloc/deref/free flows with visible
  let-alias spines through if/match branching; no-double-free; no-use-after-free (as
  no-ANY-use-after-free); free-provenance (only locally-minted, non-region tokens
  discharge); iteration-balanced scratch (the time.ax pattern).
- *Reports undischargeable (conservative, never silently passes):* free of params, call
  results, or loaded pointers (interprocedural — the v2 contract class); laundered
  addresses and container-mediated aliases (the AX0032 uncovered list, verbatim posture);
  free after adoption seams it cannot see through.
- *Stays ADR-0050 (out of the walk's jurisdiction by design):* derefs of foreign pointers
  in free-free fns (never triggered); rt.ax's raw layer (trusted by definition); everything
  reported undischargeable that the author ships anyway — the row-13 honesty: the report
  said so.

**Cost model.** No solver on the token question (lia only for optional dead-arm pruning,
Z3 never required); the walk addition is structurally inert on non-triggering fns; the
freeze keeps clean units byte-identical. Gate: the ct6w <10% verify-wall ceiling, with the
expectation of ~0 measured (the trigger census in the compiler unit is a handful of fns).
Fixpoint must stay byte-for-byte; existing cs/loopinv pins unchanged (the inert-gate proof).

**Implementation-lane charter outline.**
- *Files:* `verify.ax` — the `mt_` section (contract table; token map threading on
  `sw_go`/`sw_val` as an inert-by-default facet, or a `tk_` walk reusing the `sw_` helpers
  if the facet threading destabilizes loopinv/ct6w pins — the lane measures, the ADR-0125
  no-new-traversal lesson is the tiebreak); `llvm.ax` — `mt_report` lines in `fail_report`;
  `tests/memtok_tests.ax` — the pin set; ADR + ledger row in the same session.
- *Laws (each a pinned test):* mint-at-birth; region-no-mint (row 17); alias-spine
  identity; consume-kills-names (double-free refused, UAF refused, escape-of-freed
  refused); join intersection (one-arm free kills); loop balance clean +
  free-of-state-param reported; foreign-free reported honestly; the probe program from
  this spike as the headline regression; freeze on a free-free unit (report byte-identical).
- *Gates:* rebuild-native fixpoint byte-for-byte + both seeds re-blessed (verify.ax is
  selfhost source); `ax-test.sh` green; difftier 0 red; verify wall <10% on the emit-sized
  unit; cs/loopinv/epslaw pins untouched.
- *Inherits open (not this lane):* the strict-mode exit promotion (shared P3 with ct6w);
  the interprocedural contract spelling (`lin`/`aff` on pointer params through
  callsite_obls — the v2 rung, and the point where sb/wire seam fns get contracts by
  declaration); the uninterpreted-predicate lane if the refusal list proves too tight;
  `performs Alloc` real semantics stays jzbq.6's (this mechanism is adjacent, not it).

## §7 What this spike could NOT settle (for the lane / the walkthrough)

- **Facet-on-sw_go vs tk_-walk-reusing-sw_-helpers:** the threading of a host-mutated token
  map through `sw_val` (which today leaks nothing outward) is the one place the additive
  precedent might destabilize existing pins; the lane should try the facet first and fall
  back with measurements, not argument.
- **The `manual` line's exact grammar** and whether the foreign-pointer report class should
  be count-only by default (a fn with twenty honest ADR-0050 derefs should not drown the
  one real double-free line) — report-tone, owner taste.
- **The trigger census at scale:** `mem_free`-bearing fns in lib/std + compiler at HEAD is
  small by grep, but the lane should measure the verify wall on wire/time/net units
  specifically (they are the triggering minority and the difftier's sharp units).
- **Whether `mem_realloc`'s consume-and-re-mint needs a same-name carve-out** for the
  `let p2 = mem_realloc(p, n)` idiom where the author keeps using `p` on the
  didn't-move assumption — as specified it reports (correctly, per the bxnr.11 realloc
  law), but the report wording should teach the `p2` rebind.
