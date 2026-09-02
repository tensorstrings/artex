<!-- W1c design brief — if-let / while-let (bead artex-msvc.3, ADR-0149 W1 rung 4).
     Survey + forks for an owner walkthrough. NOT an implementation. A MINI-brief:
     the feature is small (a parse-time desugar onto match), but its seams — the W0
     else stance, exhaustiveness on the `_` arm, and the JIT loop gate — are not.
     Every mechanism claim is cited file:line; every "does X parse today" is probed
     and the verbatim `scripts/ax check` output recorded. HEAD af62961 (real tuples
     + typed-let + type aliases landed). -->

# W1c — if-let / while-let: the survey and the forks

## 0. TL;DR for the walkthrough

The substrate is **maximally friendly**: if-let is a *pure parse-time desugar* onto the
`match` machinery, which already exists whole. The probed desugar targets all check and
run identically on both tiers today:

- `if let PAT = e { then } else { alt }`  →  `match e { PAT => then, _ => alt }`
- The target `match x { Some(n) => n, _ => 0 }` **checks ok** (p5), values agree
  native=`5` / interp=`5` (p5b).

So there is **no new AST node, no new eval arm, no new emit arm, no typeck variant** —
if-let rides `PCtor`/`match_data`/`tc_match`/`exhaustive` exactly as `match` does today.
This mirrors the W1b tuple fold's winning move (desugar to existing nodes, no `AE`/`APat`
growth). The genuine seams are three, and they are the four forks in §4:

1. The **W0 else stance** — a value-position `if` already *requires* `else` (probed
   error, §2). if-let inherits that; the fork is whether to keep it required.
2. **Exhaustiveness on the `_` arm** — the desugar leans on `_` being a legal catch-all
   with the arms' value-types unified; both hold today (§1.3, §1.4).
3. **The JIT loop gate** — while-let, however lowered, produces a `$loop$` helper whose
   body contains `AMatch` (or `@brk`), and **both classify OUT of J(a)** (eval.ax:1161;
   ADR-0150 ledger). A hot while-let stays on the interpreter. This is the one honest
   cost, and it drives the scope fork (§4d).

Recommended defaults, one line each, are in §5.

---

## 1. The match machinery (what if-let desugars ONTO)

### 1.1 The pattern grammar — five refutable forms, all reused

`enum APat { PWild, PVar(Str), PCtor(Str, Dyn), PInt(i64), POr(Dyn) }` — **ast.ax:55**
(`_`, binding, `Tag(subpats)`, int-literal, `A|B`). Tuples are **not** a new form: W1b
desugars `(a, b)` at parse time to `PCtor("$tuple$N", subs)` (parse.ax:1245-1247), and
`$`-names are unwritable in source. So the *refutable* patterns available to if-let are:
ctor `Some(n)`, tuple `(a, b)`, int-literal `5`, and or-patterns `1 | 2` — with `PVar`/
`PWild` as the *irrefutable* ones (the refutability question is Fork b).

Parse entry: `parse_pat` (parse.ax:1214) → `parse_pat_primary` (:1224) → or-chain
`parse_pat_or` (:1218). An if-let reuses `parse_pat` verbatim for its `PAT`.

### 1.2 Match binding + both-tier execution

- **Interp**: `eval_match` (eval.ax:201) → `try_arm`, which per arm does
  `benv = dict_copy(env)` then `match_pat(pat, v, benv)` (**eval.ax:940-941**);
  `match_pat` (:956) routes `PCtor` → `match_data` (:975, tag+arity+positional field
  bind) and binds names via `bind_one` (:970). **The if-let then-branch bindings ride
  this dict_copy scope with zero new machinery.**
- **Native**: `ll_match` / `ax_is_variant` (llvm.ax:1494/1571, per the W1b survey) do the
  same tag-test + positional bind. Agreement is by construction — both tiers already run
  the exact desugar target (p5b: native=interp=5).

### 1.3 Exhaustiveness — the `_` arm is a legal, checked catch-all

`tc_match` (typeck.ax:1839) → `exhaustive(st, arms, ftable)` (**typeck.ax:1929**).
Exhaustiveness is **only obligated for a known enum with no catch-all**; a `_`/`PVar`/
bare-non-variant arm satisfies it (`has_catchall`, typeck.ax:1948). The desugar's trailing
`_ => alt` is therefore always a valid catch-all — probed: `match x { Some(n) => n, _ => 0
}` checks **ok** (p5). Tuple and int scrutinees are exhaustive-by-shape (`TyTuple => true`
typeck.ax:1935; `TyInt => true` :1936), so `if let (a,b) =` / `if let 5 =` also satisfy
the checker with the `_` arm present.

### 1.4 Arm value-typing — both arms must unify (like `if`)

`tc_arms` (typeck.ax:1847) unifies every arm body type via `ty_compat`/`unify`
(:1856-1857). So `then` and `alt` must have compatible types — **identical to an
if-expression's two arms**. This is what makes the `match`-desugar and a hand-written
if-expression indistinguishable to the type checker, and it settles Fork a's typing
question for free.

---

## 2. The W0 else stance (probed)

A value-position `if` **already requires `else`** — this is the W0 floor
(ADR-0149), `parse_if` at **parse.ax:1264**, the ELSE GUARD at **:1267-1281**:

> `if` used for a value needs an `else` — an if-expression must yield in both arms; a
> bare guard is not yet a statement form (ADR-0116; artex-x7d9)

Probed (`scripts/ax check`, verbatim):

| input | result |
|---|---|
| `let x = if 1 { 3 } else { 0 }` (p2) | **ok** |
| `if 1 { y := 5 } else { 0 }` in a block (p3) | **ok** — statement-position if WITH else works; arms unify (`y := 5` vs `0`) |
| `if let Some(n) = x { n } else { 0 }` (p4) | **error[AX0000]** `if used for a value needs an else …` at **4:12**, caret under **`let`** |

Two load-bearing readings of p4: (1) **there is no `if let` form today** — `parse_if`
calls `parse_expr` for the condition, `let` is not an expression, so the parse degrades
and the else-guard fires *at the `let` token*. (2) The single hook is `parse_if`
(dispatched from `parse_factor`, **parse.ax:890**); if-let branches there by peeking
`id:let` after `if`. A statement-position bare `if` (no else) does **not** exist — p3
shows `if … else …` in statement position is fine because it still has both arms.

**Consequence for Fork a:** requiring `else` on if-let is not a new rule — it is the
existing W0 stance. Making `else` optional would be a *deliberate divergence* from `if`.

---

## 3. The while lowering (what while-let must slot into)

`while cond { body }` parses to a marker ctor `ACtor("@whl", [cond, body(, inv)])` under
an unspellable `$lw$<tok>` binder (**parse.ax:255-269**). The **hoist pass** (`hz_*`, run
at parse time) rewrites it into a synthesized tail-recursive `$loop$` ftable helper —
`kind = 0` for `@whl` (**parse.ax:2883**) — so downstream passes see only ordinary
call/if nodes. `break`/`continue` are the markers `@brk`/`@cnt` (parse.ax:1095/1102),
lowered by the hoist (`hz_break`, :2625).

**The JIT interaction (measured + cited).** The hoist computes `usebc = hz_bc(body)`
(**parse.ax:2920**); a body containing `@brk`/`@cnt` sets `usebc` and tags `@loopbc:`
(:2978). Independently, J(a) (ADR-0150) admits a `$loop$` helper only if its body passes
`jsl_nostr` (eval.ax:1134) — which returns **false for `AMatch` (eval.ax:1161)**,
**`ACtor` (:1160)**, **`AField` (:1162)**. And the ADR-0150 J(a) ledger records
break/continue (`@op`) loops **"classify OUT and interpret to the same answer"**. So:

> **Either while-let lowering — a `match` in the loop body OR a `break` on the else —
> produces a `$loop$` helper the JIT refuses. A hot while-let stays on the interpreter.**

Probe (pure-interpreter reference tier, `axc interp-run`, 3M iterations, `ulimit -v`):
a match-in-loop body and a plain int loop **both ~22s** — i.e. on the tree-walker there
is *no divergence* between them; the divergence appears only on the JIT tier, where the
plain int loop tiers up (ADR-0150: 1M 13.81s→0.103s) and the while-let body does **not**.
This is inherited, not introduced by W1c — but it means while-let is never a hot-loop
win until the JIT learns `match`.

---

## 4. The forks

### Fork a — Surface + else stance

- Surface: `if let PAT = e { then } else { alt }`. The typing is settled — `then`/`alt`
  unify like any `if` (tc_arms, §1.4), no new rule.
- **Options:** (i) `else` **required** (consistent with W0's value-`if`, parse.ax:1280);
  (ii) `else` optional, missing-else ⇒ `then` is discarded / value is unit.
- (ii) reopens exactly the "bare statement-if" grammar question W0 deliberately closed,
  and would make if-let looser than `if` (asymmetry the owner just paid to remove). (i)
  costs nothing — the desugar's `_ => alt` needs an `alt`, and if `else` is present the
  arms already unify.
- → **Recommend (i): `else` required, same as every value-`if`.** A value-yielding
  if-let with a missing else is a NAMED refusal reusing the W0 message shape (positioned
  at the `{` where `else` was expected).

### Fork b — Pattern scope + refutability

- **Options:** (i) **any refutable pattern** — ctor / tuple / int-literal / or-pattern
  (everything `parse_pat` produces); (ii) **ctor + tuple only**.
- (i) is *free*: if-let reuses `parse_pat` (parse.ax:1214) wholesale; `match x { 5 => …,
  _ => … }` and or-patterns already check and bind. Restricting to (ii) would need a new
  post-parse rejection pass for `PInt`/`POr` — *more* code for *less* power.
- **Irrefutable if-let** (`if let x = e` / `if let _ = e`): the `_` desugar arm becomes
  dead, and the construct is just `let` with a redundant else. Options: allow silently,
  or a **named lint/refusal** ("this pattern always matches; use `let`"). Detecting it is
  cheap — an irrefutable pattern is `PVar`/`PWild`, or a `PCtor` naming the *sole* variant
  of its enum (the exhaustiveness machinery, typeck.ax:1974, already knows single-variant
  coverage).
- → **Recommend (i) any refutable pattern; refuse the irrefutable case NAMED** (`PVar`/
  `PWild` at minimum — the sole-variant case can ride W2 with Option/Result). Cost: the
  parse desugar plus one small refutability check.

### Fork c — Desugar strategy

- **if-let** → `match e { PAT => then, _ => alt }`. Rides everything in §1 free; the `_`
  arm is a checked catch-all (§1.3) and the arms unify (§1.4). **No open cost.**
- **while-let** → two candidate lowerings, both landing on existing nodes:
  - (α) **pre-hoist desugar to `while true { match e { PAT => body, _ => break } }`** —
    reuses the W0-era `@brk` machinery (parse.ax:1095, hz_break :2625). Zero new hoist
    code. **JIT: refused twice over** — the body has both an `AMatch` and an `@brk`
    (`usebc`), each of which fails jsl_nostr / classifies out (§3).
  - (β) **a dedicated `hz` loop kind** that binds the pattern in the loop header. Costlier
    (a new `kind`, new carrier/φ plumbing in the ~parse.ax:2883-2978 hoist), and *still*
    JIT-blind today because the header match is an `AMatch` — no near-term JIT payoff for
    the extra code.
- → **Recommend (α) for while-let: pre-hoist `while true + match + break`.** It is the
  minimal, both-tier-correct lowering with no new hoist code. State the JIT cost honestly:
  a hot while-let stays interpreted regardless of α vs β, so β's extra machinery buys
  nothing until J(a) learns `match`/`ctor` — file that as the follow-on, don't pre-pay it.

### Fork d — Scope of this slice

- **Options:** (i) **if-let only** now; while-let deferred to ride W2's Option/Result
  adoption (where refutable binding becomes *idiomatic* — today, with only user enums and
  no Option, if-let's dominant consumer doesn't exist yet); (ii) **both now**.
- if-let is essentially free (§1, all-probed). while-let adds the lowering fork (c) and
  carries the standing JIT-refusal caveat — its *value* is low until Option/Result land
  in W2, since the archetypal `while let Some(x) = next()` needs Option.
- → **Recommend (i): ship if-let this slice; defer while-let to W2** where Option makes it
  idiomatic and where the loop-JIT follow-on can be weighed with a real consumer. If the
  owner wants symmetry now, (ii) via lowering (α) is cheap to add — the caveat is JIT, not
  correctness.

---

## 5. The four walkthrough questions (recommended defaults)

1. **Else stance (a).** `else` **required**, identical to value-`if` (W0 floor,
   parse.ax:1280); missing-else is a NAMED refusal. Arms unify like `if` (tc_arms,
   typeck.ax:1856). → *Recommended: required.*
2. **Pattern scope (b).** **Any refutable pattern** — ctor / tuple / int / or — reusing
   `parse_pat` (parse.ax:1214) free; **irrefutable if-let refused NAMED** (`PVar`/`PWild`).
   → *Recommended: any refutable + irrefutable-lint.*
3. **Desugar (c).** if-let → `match e { PAT => then, _ => alt }` (rides §1 whole);
   while-let → pre-hoist `while true + match + break` (reuses `@brk`). **JIT honesty:**
   any while-let stays interpreted (AMatch/@brk fail jsl_nostr, eval.ax:1160-1162; ADR-0150
   ledger). → *Recommended: match-desugar both; α for while-let.*
4. **Slice scope (d).** **if-let now; while-let deferred to W2** (Option/Result is its
   idiomatic consumer and doesn't exist yet). → *Recommended: if-let this slice.*

### Cost-changing findings

- **DOWN (materially):** if-let is a **parse-time desugar onto `match` with no new AST /
  eval / emit / typeck nodes** — every probed target (§1) already checks, runs, and agrees
  cross-tier. The whole feature is one branch in `parse_if` (parse.ax:1264, peek `id:let`)
  emitting an `AMatch`, plus a refutability check. This is a **small** slice.
- **UP / attention:** the **JIT loop gate** — while-let never JIT-admits (AMatch and
  `@brk` both classify OUT, eval.ax:1160-1162 / ADR-0150). Inherited, not introduced, but
  it means while-let carries the interpreter cost in hot loops until J(a) learns `match`.
  This is the reason to defer while-let to W2 (Fork d) rather than a reason to build the
  costlier dedicated hz kind (Fork c-β).
- **Seam to pin:** the desugar must position the synthetic `_ => alt` arm's span and the
  missing-else refusal at the *source* `if`/`{`, not at synthesized nodes — otherwise a
  missing-else if-let would mis-point (as p4 already mis-points the raw `if let` at the
  `let` token). One cross-tier pin: `if let PAT = e { then } else { alt }` must yield the
  same value as its hand-written `match` on both tiers (p5b confirms the target does).

---

## Appendix — probe corpus (verbatim, HEAD af62961)

| # | input (elided) | `scripts/ax check` |
|---|---|---|
| p1 | `enum Opt {None,Some(i64)}` + `match x {Some(n)=>n,None=>0}` | ok |
| p2 | `let x = if 1 { 3 } else { 0 }` | ok |
| p3 | `if 1 { y := 5 } else { 0 }` (stmt position) | ok |
| p4 | `if let Some(n) = x { n } else { 0 }` | error[AX0000] "`if` used for a value needs an `else`…" @ 4:12, caret under `let` |
| p5 | `match x { Some(n) => n, _ => 0 }` (the if-let desugar target) | ok |
| p6 | `while true { if i>=5 { break } else { 0 } … }` (the while-let desugar target) | ok |
| p7 | `match t { (a, b) => a + b }` | ok |
| p8 | `let (a, b) = (3, 4)` | ok |

Both-tier value agreement: p5b (`match x {Some(n)=>n,_=>0}`, x=`Some(5)`) → native `5`,
interp `5`. JIT-tier note (interp-run reference, 3M iters): match-in-loop and plain int
loop both ~22s on the tree-walker — no divergence there; divergence is JIT-tier only,
where the int loop tiers up and the match/break loop does not (§3).

## SIGNED (owner walkthrough, 2026-09-02)
- **Else: OPTIONAL for if-let** (owner override of the recommendation): a bare
  `if let PAT = e { then }` is legal — the no-match (and value) story is the zero-else form
  (desugar with a synthesized `_ => 0` arm; the implementation defines the then-arm's value
  discipline consistently with the codebase's statement idiom and documents it). Plain `if`
  KEEPS the W0 else-required refusal — the divergence is deliberate and recorded.
- **Patterns: any refutable** (ctor/tuple/int/or via parse_pat); an IRREFUTABLE if-let
  (`PVar`/`PWild`) refuses NAMED pointing at plain `let`.
- **Scope: BOTH now** (owner override): while-let ships this slice — pre-hoist desugar to
  `while true + match + break` (reuses `@brk`); the JIT-tier honesty note (match bodies
  classify out of J(a) — hot while-lets stay interp) rides the ledger, not a dedicated hz kind.
- Desugar: if-let → `match e { PAT => then, _ => alt|0 }`; spans pinned at the source `if`/`{`
  (the p4 mis-point fixed), per the brief's seam note.
