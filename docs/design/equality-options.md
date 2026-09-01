# Equality: structural `==` + the overload mechanism (the options brief, artex-1ros)

*A pre-ADR decision brief for the language's FIRST protocol question. The owner's charter
(ADR-0149 decision 2, verbatim): structural equality is "likely the answer or more towards it,
but it might get more complicated, and we might also want a way to overload it." This session
designs the DESTINATION for the `==` W0 interim refusal: (1) structural `==` on compounds
(recursive, both tiers, the cycle posture, the closure posture); (2) THE OVERLOAD MECHANISM —
how a user type customizes `==` (this seeds the interface/trait story); (3) the migration from
W0's refusal (a pure widening — nothing regresses). Pipeline: brief → adversarial critic →
owner 1-by-1 walkthrough → the ADR. Sibling of `completeness-census-options.md` (which filed
this session) and `methods-dispatch-options.md` (whose instance-op machinery this brief RIDES).*

Facts verified against source at HEAD `a4966d5` (tree clean). Every claim is a source-reading
claim anchored `file:line` or a probe in `/tmp/eq-probes/` (verbatim in §1). The built `axc`
(`compiler/target/native/axc`) was current; probes ran through `scripts/ax`.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the DEFAULT structural semantics (deep recursion; dict
order-sensitivity; IEEE-NaN inside a compound; the cycle posture). F2 — THE OVERLOAD MECHANISM
(which existing machinery a user `==` rides). F3 — the closure / `$buf` / sentinel postures.
F4 — the EMIT strategy (a generic rt walker vs per-type emitted eq fns). F5 — the `!=` and
`<`-on-compounds relationship. F6 — the migration ladder from the W0 refusal.

**Already made, and this brief conforms:**
- **ADR-0149 W0 (this bead's parent).** `==`/`!=` on a compound is REFUSED — at CHECK for a
  statically-typed operand (`tc_eq` → `TyErr` → `eq_diag`, §1.1), at RUNTIME for a Dyn operand
  (`av_eq_g` / `ax_eq_die`, §1.2). Same-address reflexivity, the compound-vs-scalar sentinel,
  and Str-by-content are PRESERVED (§1.3). This session is the widening; W0 is the floor.
- **ADR-0134 / ADR-0072 / ADR-0136 L7: the instance-op mechanism.** Operators ALREADY dispatch
  to user-declared instance ops (`+` on a struct with a declared `add` — §1.5). This is the
  machinery F2 rides; the equality overload is not a new subsystem.
- **ADR-0118: pipe over UFCS** (revisit-must-cite). Not reopened — the overload is operator-
  routed, not `x.eq(y)`-surfaced.
- **ADR-0147: the sealed `$buf` witness.** Unspellable in user source; F3 decides its `==`.

**Deferred / not here:** a full `Ord` protocol (lexicographic `<` on compounds) — F5 recommends
it stays refused. Hashing / an O(1) hashed dict (ADR-0149 W3) — noted where it interacts (§1.4),
not designed here.

---

## 1. THE FLOOR — measured (probes verbatim, `/tmp/eq-probes/`)

### 1.1 The static refusal — `tc_eq` → `TyErr` → `eq_diag`

`typeck.ax:962` types `==`/`!=`; a compound operand poisons it to `TyErr`:

```
fn tc_eq(a, b, ..) -> Ty {
    let ta = tc(a, ..)  let tb = tc(b, ..)
    if ty_is_compound(ta) || ty_is_compound(tb) { TyErr }   // typeck.ax:965
    else if fmix(ta, tb) { TyInt } else if ty_compat(ta, tb) { TyInt } else { TyErr }
}
```

`ty_is_compound` (`typeck.ax:277`) is `TyEnum | TyArray | TyApp` → true; `TyInt/TyStr/TyF32/
TyF64/TyAny/TyErr` → false. The reject re-walk names it via `eq_diag` (`typeck.ax:2503`, message
at `:2513`). **Probe p1** (`enum Color { Red, Green }`, `Red == Red`):

```
error[AX0005]: type error in `main`: `==` on a compound value (Color) is not yet defined —
equality on enum/struct/list/dict is refused pending the equality design session (ADR-0149 W0;
artex-1ros): the semantics (structural + overloadable) is being designed, and cell-identity was
silently tier-divergent. Match on the value, or compare its scalar fields.
 --> /tmp/eq-probes/p1_compound_eq.ax:5:8
```

Note `TyAny` (Dyn) is NOT compound → a Dyn operand flows past the check to the runtime death.

### 1.2 The runtime refusal — the Dyn path, both tiers

**Interp** (`eval.ax:291` `av_eq_g`): `av_kind` (`eval.ax:278`) buckets values — 0 scalar
(int/str/**F64 box**), 2 list, 3 map, 4 enum/struct, 5 closure. Two operands of the SAME
non-scalar kind die named + positioned (returns the `$abort` the tree-walk propagates); anything
else falls to `av_eq` (`eval.ax:301`). **Native** (`rt.ax:62` `ax_eq`): tag dispatch — unlike
tags unequal; **Float (tag 6) by IEEE `feq`** (`rt.ax:79`); Str (tag 1) by contents; any OTHER
same-tag pair on DISTINCT cells calls `ax_eq_die` (`rt.ax:74`, `:165`). **Probe p7** (`mk() ->
Dyn { list(1,2) }`, `a == b`):

```
error: `==`/`!=` on a compound value (list/enum/struct/dict) is refused pending the equality
design session (ADR-0149 W0; artex-1ros)
```

### 1.3 The PRESERVED carve-outs (a replacement must keep these working or argue past them)

- **Same-address reflexivity → 1** (`rt.ax:75`): a SAME cell/address compare short-circuits to
  equal *before* the death arm. Load-bearing: "raw FFI handles + the jit content-addressed cache
  compare raw addresses with `==` and DEPEND on same-address → 1" (`rt.ax:76-78`).
- **The compound-vs-scalar sentinel** (`eval.ax:276`, `av_kind` guard `kx > 0 && kx == kind(y)`):
  `cap == 0`, a raw-handle/null test, is WELL-DEFINED as unequal on both tiers — only two
  *same-non-scalar-kind* operands are refused. `cap == 0` must keep working.
- **Str by content, both tiers** (`rt.ax:74` → `ax_str_eq`; `eval.ax:304`). Strings are already
  structural; they are the precedent that "by content" is the house default for a compound cell.
- **F64 by IEEE**: `rt.ax:79` `feq` (fcmp oeq); `eval.ax:306` `AVInt(feq(...))`. NaN ≠ NaN even
  against the same box. **Probe p6** (`let nan = 0.0/0.0`, `nan == nan`) → `neq`.

### 1.4 The consumers — where equality is actually spent

- **DICT KEYS DO NOT ROUTE THROUGH `ax_eq`.** `ax_map_find` (`rt.ax:271`) scans keys with
  `ax_str_eq` (`rt.ax:266-268`) — keys are compared as STRINGS. Dicts are string-keyed; there is
  no compound-keyed dict to break, and the equality overload does NOT touch dict lookup. (W3's
  O(1) rebuild is a hashing story over the same string keys — orthogonal.) **Probe p3**
  (`insert(dict(), "k", 42)` then `get(·, "k")`) → `1` (rc). This kills a whole class of "what
  about compound dict keys" worry — there aren't any.
- **MATCH IS STRUCTURAL EQUALITY ALREADY, ONE SPELLING OVER.** `match_pat` (`eval.ax:897`) →
  `match_data` (`eval.ax:916`): `AVData` matches iff `vtag == tag && len(subs)==len(fields)`,
  then `match_all` (`eval.ax:927`) recurses field-by-field; `PInt` matches by VALUE (`:902`).
  A `match` arm `Foo(1, x)` is a recursive tag+field compare with binding. Structural `==` is
  `match` with both sides values and no binder. **Probe p2** (a hand-written recursive `match`
  eq over `Color`) → `1`. The design should STATE that `==` and `match` share one recursive
  compare (ideally one code path), so they can never diverge.
- **assert/test idioms**: the suite hand-writes field compares today (the census §1.2 pain).
  Structural `==` is the payoff consumer.

### 1.5 The overload machinery that ALREADY EXISTS (F2's substrate)

Operators dispatch to instance ops TODAY. `tc_add` (`typeck.ax:919`) after its int/Str/float
arms calls `tc_op_inst(ta, tb, "add", ..)` (`typeck.ax:900`, ADR-0136 L7); `op_iname`
(`typeck.ax:3341`) maps `0→add 1→mul 2→sub 3→div`; `op_inst_res` (`typeck.ax:3342`) requires
both operands the same nominal carrier and scans `@instance:` keys (`mres_scan`,
`typeck.ax:2918`) for a `structure S` with an `instance S[Carrier]` declaring the op
(`@iops:S:Carrier`, `typeck.ax:2924`). The `structure`/`instance`/`law` surface is live
(ADR-0072; `epslaw_tests.ax:31` `structure Monoid { combine(a,b) unit() law assoc: ... }`).

**Probe p4d** — `struct V { x: i64 }`, `structure Add { add(a,b) }`,
`instance Add[V] { add(a,b) = a.x + b.x }`, then `V(3) + V(4)` → prints `7`. **Operator overload
via instance ops works end-to-end today.** (Struct construction is POSITIONAL: `V(3)`, not
`V { x: 3 }` — probed.)

**The naming trap, mapped.** A TOP-LEVEL `fn eq` is REFUSED: `reserved_collision_err`
(`llvm.ax:5993`, set built by `rt_reserved_set` `llvm.ax:5976`) flags every `ax_*` rt export;
`ax_eq` exists, so **probe p2 first hit** `error[AX0031]: fn 'eq' collides with the runtime
export 'ax_eq'`. BUT an instance-op NAMED `eq` is fine — instance ops are `@iops` entries, not
`@ax_*` symbols. **Probe p8** (`structure Eqq { eq(a,b) }`, `instance Eqq[V] { eq(a,b)=.. }`,
`V(3).eq(V(4))`) → prints `7`, no collision. So the overload can be spelled `eq` inside a
structure; only a *bare top-level* `fn eq` is blocked.

### 1.6 Cycles ARE constructable (the cycle posture is NOT vacuous)

Lists are mutable in place: `set` is a surface builtin (`llvm.ax:166`) → `ax_set`
(`rt.ax:522`) stores into `items[i]`. **Probe p5b**: `let l = list(0)  set(l, 0, l)
get(l, 0)` returns `l` itself (`len` = 1, rc 1) — a self-referential list, built with no crash.
A naive recursive structural `==` on such a value INFINITE-LOOPS. The cycle posture must be a
real decision (F1), not "unconstructable by construction."

### 1.7 `$buf` (ADR-0147): a sealed tag-4 ctor cell

`$buf(ptr, count, elemtag)` is "an ordinary tag-4 ctor cell whose NAME is `$`-reserved"
(0147-witnessed-handle.md:35) — unspellable in user source, Dyn-typed at the boundary. Under
`ax_eq` two `$buf` cells are tag-4 → today they hit the compound death arm (`rt.ax:74`). Because
it's Dyn, `==` on it is never refused at CHECK; it reaches the runtime death. Structural eq over
`(ptr, count, elemtag)` would compare a RAW pointer — meaningless across wrappings. F3 decides.

---

## 2. PRECEDENTS (weighed, not imported)

- **OCaml polymorphic `=`**: one deep structural compare for all types + a per-type custom
  `compare` escape; loops on cycles, raises on functions/abstract values. Closest to our
  default-structural + instance-op-escape shape — and its failure modes (cyclic loop, function
  compare) are exactly our F1/F3 questions.
- **Rust `PartialEq` + `#[derive]`**: structural is OPT-IN per type via a derive; `f64` is
  `PartialEq` (NaN ≠ NaN) not `Eq`. Argues for derive-by-default-when-declarable and for keeping
  IEEE inside.
- **Python `__eq__`**: a dunder the operator desugars to; identity fallback if undefined. Our
  instance-op *is* the `__eq__` slot; but our default should be STRUCTURAL, not identity (W0
  killed identity for being tier-divergent).

**The Artex-native fit:** the language already has `structure`/`instance`/`law` + operator→
instance-op routing (§1.5). Equality rides that — no traits imported wholesale. The `law`
clause is a bonus: an `Eq` structure can carry `law refl: eq(a,a) == true` etc. (the ε-law
engine already checks instance laws — `epslaw_tests.ax`).

---

## 3. THE FORKS

### F1 — the default structural semantics

The default (no instance declared): **deep, recursive, by-value.** Two same-kind compounds are
equal iff same tag/shape and all fields recursively equal; Str by content; F64 by IEEE; a
compound never equals a scalar. This is `match`'s compare (§1.4) generalized. Sub-forks:

- **F1a — IEEE NaN INSIDE a compound.** `[nan] == [nan]`: follow IEEE (unequal, because the F64
  field is unequal) or bitwise (equal)? **Recommend follow IEEE** — the scalar `==` already does
  (§1.3, probe p6), and a list's equality should not contradict its element's. Cost: structural
  `==` is then NOT reflexive on NaN-containing values (`x == x` false) — the SAME non-reflexivity
  scalar floats already have; state it, don't hide it. (This does not touch the *address*
  reflexivity carve-out §1.3, which the jit cache reads via raw-pointer `==`, a different path.)
- **F1b — dict order-sensitivity.** Two dicts, same pairs, different insertion order: equal?
  Dicts are assoc-lists today (`rt.ax` Map: parallel keys/vals arrays). **Recommend
  order-INSENSITIVE** (set-of-pairs) — insertion order is not semantically meaningful to a map,
  and W3's O(1) rebuild will reorder physically; an order-sensitive `==` would then silently
  change under an unrelated perf change. Cost: O(n·m) or a sort; acceptable (tables are small,
  `rt.ax:265`). Keys are strings (§1.4), so key compare is cheap `ax_str_eq`.
- **F1c — the cycle posture.** Cycles ARE constructable (§1.6). Options: (i) **ignore** — accept
  a possible infinite loop on the pathological aliased-`set` case (OCaml's posture); (ii) a
  **depth/visited guard** in the rt walker (a seen-set of cell addresses → treat a re-visit as
  equal, i.e. bisimulation-lite); (iii) **bound** the recursion depth and die named past it.
  **Recommend (i) for W-first, (ii) filed** — cycles require deliberate in-place `set` aliasing
  (no ctor builds one; immutable trees are the 99% case), so a guarded walker is a nicety, not a
  W0-blocker. The `§-for-the-critic` flags this as the softest recommendation.

### F2 — THE OVERLOAD MECHANISM (the load-bearing fork)

**Recommend: `==`/`!=` route to a user-declared `eq` instance op via the EXISTING operator→
instance-op machinery (§1.5) — derive-structural by default, override by declaring.** Concretely:

1. Add `eq` to the operator-instance kinds: extend `op_iname` (`typeck.ax:3341`) and wire
   `tc_eq` (`typeck.ax:962`) to call `tc_op_inst(ta, tb, "eq", ..)` on same-carrier compounds
   BEFORE the `TyErr` refusal — the exact shape `tc_add` already has (`typeck.ax:932`). This is
   a ~5-line mirror, not a new subsystem.
2. When NO instance is declared, the compound gets the DERIVED structural compare (F1) — the
   default the charter names.
3. The op is spelled `eq` inside `structure Eq { eq(a, b) }` / `instance Eq[MyType] { eq(a,b) =
   ... }`. No collision (probe p8) — the AX0031 trap is top-level-`fn eq` only (§1.5); document
   that so users don't reach for the bare fn.
4. The `Eq` structure MAY carry laws (`law refl: eq(a,a)`, `law sym`, `law trans`) — the ε-law
   engine checks instance laws already (`epslaw_tests.ax`). Optional, not W0.

Emit side: a declared `eq` op is a normal fn call (native tier already emits instance-op
dispatch for `+`); the derived case is F4.

Rejected alternatives (state for the critic): an **`Eq` effect / handler** — wrong, `==` is a
pure total predicate, not an effect (no handler scoping, no resume); a **bare `eq(a,b)` named-fn
convention** — blocked by AX0031 (§1.5) and doesn't fit the operator; a **new trait subsystem** —
the charter says fit existing machinery, and §1.5 shows it already exists.

### F3 — closure / `$buf` / sentinel postures

- **Closures (kind 5 / cell tag 5): refuse, named.** No decidable structural equality on a
  function value (env + body); OCaml raises, Rust has no `PartialEq`. `av_kind` already buckets
  closures as kind 5 → the same-kind death fires. **Recommend keep the refusal** (it's the
  honest posture) — but re-word from "pending the design session" to a PERMANENT "equality on a
  function value is undecidable — compare what it computes."
- **`$buf`: keep the runtime death (refuse).** It's a foreign-buffer handle (raw ptr); structural
  eq over its fields compares a pointer, meaningless. User code can't name it (ADR-0147 seal), so
  this is an internal-safety posture, not a surface feature. **Recommend refuse** (status quo via
  the tag-4 death arm) over by-ptr; if identity is ever needed internally, that's the address
  reflexivity carve-out (§1.3), not structural eq.
- **Sentinels: PRESERVE.** `cap == 0` (compound-vs-scalar) and same-address reflexivity stay
  (§1.3) — F1's structural default is disjoint from both (scalar-vs-compound is unequal by shape;
  address reflexivity is a pre-structural short-circuit the jit cache reads).

### F4 — the emit strategy for the DERIVED structural compare

- **F4a — one generic rt walker** (`ax_structural_eq(a, b)`): a recursive tag-dispatch in
  `rt.ax` mirroring `ax_eq`'s shape — lists element-wise, maps as set-of-pairs, ctors field-wise,
  Str/F64 by their existing rules. ONE place to put the cycle guard (F1c). Both tiers get it
  (native calls the rt fn; interp's `av_eq` recurses the same way). Simple, small, matches the
  polymorphic `ax_eq` already there.
- **F4b — per-type emitted `@eq$Carrier` fns** (the j8g4 row-specialization precedent,
  `llvm.ax:5167`): the compiler specializes eq per row. Faster (no tag dispatch per node), but N
  functions, and the cycle guard must be threaded through each.

**Recommend F4a (generic walker) as the default**, with F4b arriving FOR FREE where a user
declares an `eq` instance op (that IS hand-written per-type specialized code — the escape hatch
doubles as the fast path). A deep-list eq micro-benchmark to compare the two is filed for the
critic (§7), not run here (OOM-sensitive host). This keeps W0→structural a small, one-walker
change and lets perf-sensitive types opt into specialization via the F2 mechanism.

### F5 — `!=` and ordering on compounds

- **`!=`**: stays the negation of `==` — already so on both tiers (`eval.ax:62` `ANe`;
  `rt.ax:82` `ax_ne`). It rides F2/F4 automatically. No separate work.
- **`<`/`<=`/`>`/`>=` on compounds: keep REFUSED.** Structural EQUALITY is decidable and wanted;
  a TOTAL ORDER on compounds (lexicographic? by what field order? enums by declaration order?) is
  a separate protocol (`Ord`) with its own fork sheet. `ax_ord_*` (`rt.ax:97`) today falls back
  to raw address order for non-float cells — the SAME silent tier-divergence W0 just killed for
  `==`. **Recommend a sibling W-item: refuse `<` on compounds now** (name it, mirror `tc_eq`),
  design `Ord` later. Flag for the critic: this is scope-adjacent and the owner may fold it in.

### F6 — the migration ladder from the W0 refusal (a pure widening)

Every step only ACCEPTS more; nothing that compiles today changes result (W0 refuses all
compound `==`, so there is no compound-`==` behavior to regress):

- **E1 — the derived structural default (F1 + F4a).** `tc_eq` stops returning `TyErr` for
  same-shape compounds; emits/interp the structural walker. `rt.ax:74` compound arm and
  `eval.ax:293` av_eq_g death become the walker call. Scalars/Str/F64/sentinels/reflexivity
  UNCHANGED. This alone satisfies the charter's "structural is the answer."
- **E2 — the overload hook (F2).** `tc_eq` calls `tc_op_inst(.., "eq", ..)` before the derived
  default; `op_iname` gains `eq`. A declared `instance Eq[T]` now wins over the derived compare.
- **E3 — the cycle guard (F1c) and/or per-type specialization (F4b)** — niceties, filed.
- **E4 — refuse `<` on compounds + the `Ord` fork sheet (F5)** — sibling session.

W0's refusal messages get RE-WORDED at E1 (drop "pending the design session"; the closure/`$buf`
arms become permanent-refusal wording).

---

## 4. THE LADDER (recommended)

1. **E1 — derived structural `==`/`!=`, one rt walker (F4a), IEEE-inside (F1a),
   dict-order-insensitive (F1b), cycles unguarded (F1c-i).** The charter's core; smallest change;
   pure widening. Highest value.
2. **E2 — the `eq` instance-op overload (F2)** via the existing operator→instance-op machinery
   (§1.5). Seeds the interface/trait story at near-zero new surface.
3. **E4 — refuse `<` on compounds (F5)** — closes the last silent tier-divergence (`ax_ord_*`
   address order), cheap, mirrors `tc_eq`. (Order can precede E2 if the owner prefers closing
   divergences first.)
4. **E3 — cycle guard (F1c-ii) + per-type eq specialization (F4b)** — filed niceties.

---

## 5. THE PROBE LEDGER (`/tmp/eq-probes/`)

| # | file | probes | result |
|---|------|--------|--------|
| p1 | p1_compound_eq.ax | `Red == Red` static | `AX0005` named refusal (§1.1) |
| p2 | p2_match.ax | hand-written recursive `match` eq; bare `fn eq` | `AX0031` collision on `eq`; renamed → rc 1 (§1.4/1.5) |
| p3 | p3_dict.ax | `insert(dict(),"k",42)`, `get` | rc 1 — string keys, no `ax_eq` (§1.4) |
| p4d | p4d.ax | `instance Add[V]{add}`, `V(3)+V(4)` | prints `7` — operator overload works (§1.5) |
| p5b | p5_cycle.ax | `set(l,0,l)`, `get(l,0)` | returns `l`, len 1 — cycle built (§1.6) |
| p6 | p6_nan.ax | `(0.0/0.0) == (0.0/0.0)` | `neq` — IEEE NaN (§1.3) |
| p7 | p7_dyn.ax | Dyn `list==list` | runtime death (§1.2) |
| p8 | p8_eqop.ax | `instance Eqq{eq}`, `V(3).eq(V(4))` | prints `7` — `eq` op name OK (§1.5) |

---

## 6. §-FOR-THE-CRITIC — what to fire at

1. **F1b dict order-insensitivity is the biggest semantic claim.** Probe: build two dicts with
   the same pairs inserted in opposite order; the derived `==` must call them equal. Also confirm
   duplicate-key / last-write-wins semantics don't leak a spurious inequality. If order-sensitive
   is chosen instead, W3's O(1) rebuild silently changes `==` — flag that coupling.
2. **F1c cycle posture is the SOFTEST recommendation.** Re-fire p5b and then actually run a
   derived `==` on `l == l` where `l` is the self-referential list — does E1's walker loop, and
   is that acceptable for W-first? If the owner wants safety, cost the visited-set guard (F1c-ii).
3. **F1a NaN non-reflexivity.** Confirm `[nan] == [nan]` is unequal under the chosen walker and
   that this does NOT disturb the address-reflexivity carve-out the jit cache depends on
   (`rt.ax:76-78`) — those are different code paths; the critic should PROVE they don't cross.
4. **F2 is claimed to be a ~5-line mirror of `tc_add`.** Verify `op_inst_res`/`mres_scan` handle
   a `Bool`/`i64`-returning op (all existing ops return the carrier); an `eq` op returns `i64`
   (0/1), a return-type shape the operator-instance path may not have exercised — check
   `mth_iop_ret` / `sops_ty` (`typeck.ax:906-908`).
5. **F4 perf.** Build a deep-list (or deep-ctor) eq micro-benchmark and measure the generic
   walker (F4a) vs a hand-written `instance` eq (F4b-equivalent) — the number decides whether the
   specialization nicety (E3) is worth filing higher. Not run here (OOM-sensitive host).
6. **The reserved-name UX (AX0031).** The trap (§1.5) is subtle: `fn eq` is refused but
   `instance Eq { eq }` is fine. Confirm the error text points users to the instance form, or
   they'll be stuck.
7. **The tier-parity pin.** E1 must make `av_eq` (interp, `eval.ax:301`) and the native walker
   compute BYTE-IDENTICAL results on every compound shape — the SAME parity the census filed a
   tier-divergence bug for. Fire a cross-tier probe on each of list / nested-ctor / dict /
   mixed-scalar-field once E1 exists.
8. **`<` scope (F5).** Is refusing `<` on compounds in THIS session, or a sibling? `ax_ord_*`'s
   address-order fallback (`rt.ax:97-102`) is the same class of silent divergence W0 killed —
   leaving it is arguably inconsistent with this session's whole thesis.

---

## CRITIQUE FOLD (2026-08-31, the adversarial critic — /tmp/eq-critic/; THE FOLD BINDS)

Survived: the structural-default thesis; the instance-op substrate (Bool-returning
ops work TODAY — mth_iop_ret infers from the body, probe B ran a comparison-shaped
op; the "all ops return the carrier" risk retired); IEEE-inside coherent (match has
no float compare to contradict); the generic walker CHEAP (10M element-compares in
0.03s, ~3ns/element — F4b stays a nicety); F3's refusals; the tc_add-mirror estimate
corrected to ~2-3 sites (~10-15 lines — AEq/ANe need a NEW ev_walk rewrite arm; the
mres_scan/op_inst_res machinery is reused).

THE FOUR BINDING CORRECTIONS:
1. **THE DYN-VS-STATIC DISPATCH SPLIT IS REAL AND WAS UNADDRESSED — the owner
   question.** op_inst_res fires only on nominal static types; TyAny falls to the
   runtime walker which CANNOT see instances (probed on the existing `+`: a V
   through Dyn yields a raw pointer — the instance invisible). Once the eq hook
   lands, the same pair could compare user-eq (typed) vs derived-structural (Dyn) —
   the divergence class this whole session exists to kill, silently reintroduced
   for overriding types. The `+` overload already carries this split as precedent,
   but equality's charter forbids inheriting it silently.
2. **THE CYCLE GUARD IS THE E1 FLOOR, NOT AN E3 NICETY.** Unguarded recursive eq on
   set(l,0,l) = SIGSEGV 139 (probed) — the exact crash class W0 killed, one week
   later. Same-address reflexivity catches only direct self-identity, not
   distinct-copy cycles. Depth-cap → named death ships WITH E1.
3. **MATCH-EQ UNIFICATION IS SPINE-ONLY.** Match has NO PStr/PFloat: a string
   pattern parses as PVar (a silent irrefutable any-match bind!) and float/string
   literal patterns emit INVALID IR (a new bug, filed). == is a strict SUPERSET at
   the leaves (Str-by-content, F64-IEEE, $buf/closure refusals). Share the
   ctor-recursion spine; the delta table is the law.
4. **`<` ON COMPOUNDS IS A LIVE TIER DIVERGENCE TODAY** (probed: native address-
   compare says lt; the interp says nlt) — not a future risk. The `<`-refusal pulls
   FORWARD into E1's slice, not a sibling session's someday.

---

## DECIDED (owner walkthrough, 2026-08-31 — ADR-0151)

THE DISPATCH LAW: DIE NAMED ON DYN — the walker carries the overriding-type name
set; a Dyn == on an instance-carrying type refuses named; silent path-dependence
impossible by construction (the + precedent deliberately rejected for equality).
THE LADDER signed as amended: E1 = derived structural both tiers (IEEE-inside,
dict order-insensitive, match-spine shared, carve-outs preserved) + THE CYCLE
DEPTH-CAP named death + THE COMPOUND-< REFUSAL (the live divergence dies); E2 = the
instance hook + the dispatch law; E3 = filed niceties. Pure widenings throughout.
