<!-- fable-5 · 2026-09-09 · context: EARLY `return` — the one F3 fork the owner left OPEN at the
     2026-09-09 walkthrough (language-audit-2026-09-08.md §4c: "torn between (a) jump and (b)
     control effect; wants a deeper exploration ... broader implications and the flavor/smell of
     the language"). Docs-only research lane at HEAD df31c70; five sub-second probes under
     /tmp/artex-audit/ret/ (p1–p5, logs beside them), NO suite/rebuild/bench, nothing tracked
     modified. House pattern (source-maps-options.md): measured floor → prior art → the semantic
     core → cost → flavor → fork map + recommendation → ladder → §-for-the-critic.

     HEADLINE FINDINGS (each verbatim in §1):
     (1) `return` is ABSENT today: `error[AX0003]: unbound variable `return`` (p1). Every guard is
         `if c { v } else { ...deep... }`; every early exit is `var found + break` (tour ch09).
     (2) `break`/`continue` ARE ALREADY CONTROL EFFECTS under the hood: parse.ax hoists each loop to
         a `$loop$` helper fn and lowers break/continue as a per-loop mult-0 op `$lx$<fn>$<k>`
         performed with `[state.., flag]` and handled by a `try` INSIDE the helper (parse.ax:2382,
         ADR-0116/0120). Natively the `$`-prefixed try ALWAYS compiles away: `store + br label
         %tryx` (p4: `tryx6` inside `@ax_$loop$first_over$1`, ZERO `ax_eff_push` calls). The
         interpreter carries the same op as the `$abort` signal. So the "(a) jump vs (b) effect"
         fork is ALREADY DECIDED IN THE CODEBASE for the one non-local exit Artex has: it is (b) in
         semantics and (a) in machine code — the same artifact.
     (3) A lexical mult-0 `raise` under `try/handle` lowers to exactly that shape too (p3:
         `store i64 %t7, i64* %tryr0 ; br label %tryx0`, a dead `abdead8:` block, no runtime).
     (4) LIVE HAZARD, both tiers, shipped today: a mult-0 abort crossing `with Region { }` SKIPS
         `region_exit` — p5's IR branches to `%abhit0` at line 263 BEFORE `@ax_region_exit` at 276;
         the interpreter's `$abort` signal propagates through the desugar's let-chain
         (`let $rgv = body; let $rgx = region_exit(); $rgv`, parse.ax:1117) without evaluating the
         exit. ADR-0153 names only break/continue as the row-15 residual ("no shipped shape does");
         `raise` inside the bracket IS a shipped shape. The bracket is a let-chain, NOT a handler —
         so NEITHER option gets unwinding for free; the fix is one bracket-aware exit for ALL
         abort paths (break/continue/raise/return), filed once.
     (5) `break` inside a lambda is refused NAMED: `error[AX0019]: `break` cannot cross a lambda —
         a lambda body is its own function; return a value and act on it` (p2) — the exact refusal
         a non-local `return` would need, already worded. -->

# Early `return`: jump, control effect, or neither (the options brief, F3-return)

*A pre-ADR research brief. The audit (01-surface-semantics.md #6) ranks the missing `return` +
bare-`if` pair as the thing "users will hit in the first 10 minutes"; bare-`if` is signed (no fork).
This brief settles what `return` IS before anyone writes the parser slice.*

## 0. The question under the thesis lens

VISION §2 asks of every construct: does it add a second mechanism, does it make a cliff, is the
remainder named. Three candidates: **(a)** a statement-level JUMP lowered like `break`, refused
named where continuation semantics are thorny; **(b)** a CONTROL EFFECT — `return v` performs
`Return(v)`, handled at the fn boundary, pure, one mechanism; **(c)** none — stay expression-shaped
(OCaml/Haskell). The finding that reorganizes the fork: in this codebase (a) and (b) are not two
options. `break` is spelled as a jump, typed as a mult-0 op, checked by grade.ax as a handled
effect, evaluated as the `$abort` signal, and emitted as a `br`. The real forks are narrower:
what `return` means in the four thorny positions, whether its effect is user-nameable, and what
it does to how Artex reads.

## 1. THE FLOOR — measured (probes verbatim, /tmp/artex-audit/ret/, HEAD df31c70)

| probe | shape | result |
|---|---|---|
| p1_return.ax | `if x < 0 { return 0 } else { 0 }  x * 2` | `error[AX0003]: type error in `guard`: unbound variable `return`` — absent, not reserved |
| p2_break_lam.ax | `for x in xs { let g = fn(y) => if y > 5 { break } else { y } .. }` | `error[AX0019]: `break` cannot cross a lambda — a lambda body is its own function; return a value and act on it in the loop body` |
| p3_abort.ax | `try { if y == 0 { raise(1) } else { x / y } } handle Fail(e) => -1` | 323-line IR, **0** `ax_eff_push` calls; the perform is `store i64 %t7, i64* %tryr0` + `br label %tryx0`, then a dead `abdead8:`; the try's exit is `%t17 = load .. %tryr0 ; ret i64 %t17` |
| p4_break_loop.ax | `while i < len(xs) { .. if x > limit { found := x  break } .. }` | the loop is `define i64 @ax_$loop$first_over$1(..)`; break = three `br label %tryx6` sites into one `tryx6:` join; 0 runtime calls |
| p5_region_raise.ax | `try { with Region { let xs = [1,2,3]  if y == 0 { raise(1) } else { len(xs) } } } handle Fail(e) => -1` | `@ax_region_enter` at IR line 237; the abort `br label %abhit0` at 263; `@ax_region_exit` at 276 — **region_exit is on the fall-through path only** (the cross-fn abort-cell path, since the body calls `len`) |

Three machine facts the rest of the brief stands on: `ll_try` (llvm.ax:3997) routes a
`$`-prefixed effect UNCONDITIONALLY to `ll_try_oneshot` (alloca/store/br/load — after mem2reg a
φ), a user effect with a lexical body to the same, a drivable non-lexical body to the abort-cell
variant (`ll_try_abort_xfn`, `@abv:` threaded helpers, "first abort wins" on both tiers), and only
unknown shapes to the runtime prompt. `eval_try` (eval.ax:2398) catches `$abort` by frame id and
every structural position propagates the signal (eval.ax:91). `tc_try` (typeck.ax:529) unifies
the body's type with the handler's — the typing an early `return v` needs is already the try's.

## 2. Prior art, precisely (what `return` means in a lambda / a handler clause / a multi-shot resume)

| language | `return` is | in a lambda passed to a HOF | in a handler clause | under multi-shot | bug record |
|---|---|---|---|---|---|
| **Koka** | keyword, **desugared away in Core** (`Core/UnReturn.hs`: "Transform core with return statements into pure core. This is necessary for transformations like Monadic that introduce new lambda abstractions ... if those would still contain return statements, these would now return from the inner function instead of the outer one") | local to the nearest `fn`; the pass exists precisely so compiler-introduced lambdas can't capture one | clauses are `fun`s: local | moot — no residual control transfer; a multi-shot `resume` just re-runs the branch structure | the header IS the bug record: return-inside-introduced-lambda was the hazard, fixed by erasing return before CPS |
| **Effekt** | `return e` is the VALUE-LIFT statement (pure injection), not an exit; early exit = a non-resuming op ("the handler for throw does not call resume") | n/a | n/a | handlers are lexically scoped — an abort op's handler is statically known | none: no jump exists |
| **OCaml 5** | none; `raise Exit` / `Stdlib.Exit` is the idiom | exception unwinds through the lambda | `raise` inside a handler propagates outward; `discontinue k` injects into the continuation | one-shot only — `Continuation_already_resumed` names the second resume | linear-continuation errors are runtime, named |
| **Unison / Frank / Eff / Links** | none; abilities/effects (`Abort`/`Exception`) | the op propagates | the clause decides | first-class continuations | none of this class |
| **Scala 3** | `return` in a lambda was NON-LOCAL (an exception under the hood) for a decade — deprecated, replaced by the library `boundary`/`break` (an exception without a stack trace, one-shot, downward) | non-local → deprecated; `boundary.break` explicit | n/a | n/a | the canonical footgun: non-local return through an escaped lambda (after the boundary exited) |
| **Kotlin** | `return` in a lambda to an `inline` fn is NON-LOCAL; in a non-inline lambda forbidden; `return@label` local | the `forEach { return }` footgun — famous | n/a | n/a | `crossinline` exists only to forbid it |
| **Rust** | a CFG jump; `?` desugars to `match .. Err(e) => return Err(e.into())` — the same jump; `break 'label value` in `loop` | local to the closure — never non-local | n/a | n/a | clean; two exits (`return`, `?`) of ONE nature (jump) |
| **Swift** | statement; `guard c else { return/throw/break }` — the `else` MUST exit scope (compiler-checked); `defer` runs on every exit | local to the closure | n/a | n/a | clean; `defer` is what makes early exit resource-safe |
| **Racket/Scheme** | `let/ec` — an escape continuation: one-shot, downward, dynamic extent; `dynamic-wind` unwinds | escapes through the lambda while the extent is live | n/a | `call/cc` re-entry is where the footguns live, not `let/ec` | the theory: early return IS an escape continuation |
| **Common Lisp** | `block name .. (return-from name v)`: LEXICAL scope, DYNAMIC extent; `unwind-protect`; use after the block exited is an error | escapes through the lambda while live | n/a | n/a | the cleanest classical model — exactly ADR-0146's one-shot world |
| **Lean 4** | do-notation `return` = the monadic early exit; desugared ExceptT-style ("do unchained") | local to the `do` | n/a | n/a | clean, and instructive: their `return` is literally an effect handled at the `do` boundary |
| **Haskell** | none; `ExceptT`/`callCC` | n/a | n/a | n/a | — |

The pattern across the table: every language that lets `return` be NON-LOCAL through a lambda
regretted it (Scala, Kotlin, Ruby procs); every language that made it local-or-erased (Koka, Rust,
Swift, Lean) has no bug class here; and the honest theory (Lisp `block`, Racket `let/ec`) is a
one-shot downward escape continuation with dynamic extent — which is precisely an unhandled
mult-0 op caught at the fn boundary. Koka's lesson is the sharpest for Artex: `return` must be
gone before any pass that introduces lambdas over pieces of the body (Artex has such passes — the
loop hoist, the `with` driver body, the `@abv` variants).

## 3. The semantic core — where (a) and (b) coincide, and where they diverge

**Coincidence.** With the continuation one-shot and downward, "jump to the fn's exit with v" and
"perform `Return(v)`, handled by the fn boundary whose clause drops the resumption and yields v"
are the same denotation (Lisp `block`/`return-from`; ADR-0146 signs one-shot as the ruling).
That is also the machine artifact at HEAD: `ll_try_oneshot` = `br`. The divergence is entirely in
the positions where the continuation is NOT plainly one-shot-downward-lexical:

| position | (a) jump must decide | (b) effect gives | recommendation |
|---|---|---|---|
| **1. fn body, any depth of if/match/let** | br to exit; `tc` must unify `v`'s type with the body's | `$ret$<fn>` performed, the boundary try's `tc_try` unifies — identical | allowed; the boundary try is installed ONLY if the body contains `return` (the `usebc` presence-gate precedent, parse.ax:3106 — return-free fns pay nothing, the selfhost fixpoint is byte-identical since no selfhost source spells `return`) |
| **2. tail position** (`return f(x)` last) | must special-case or lose TCO: store/br/load puts the `ret` after a φ — LLVM's TRE is not owed a self-tail through that | same problem — the handler is identity at tail | parse-time law: `return e` in TAIL position ⇒ `e` (Koka's erasure, the one-line case). Only non-tail `return` performs. `return f(x)` stays a tail call by construction on both tiers |
| **3. inside `while`/`for`** | NOT lexical — the loop body is a separate `$loop$` fn (p4); a br cannot cross it; (a) needs the `@abv` abort-cell variant or a rethrow | the loop's own carrier already threads `[state.., flag]`; flag 2 = "return with value" and the loop JOIN re-performs `$ret$` in the enclosing (lexical) scope — nested loops chain naturally, O(1) stack preserved, no cell | the hoist pass grows one flag value; the interpreter's `$abort` signal already propagates through the helper call untouched |
| **4. inside a lambda** | Scala/Kotlin fork: non-local (exception-shaped) vs local | the nearest `fn`/lambda installs the boundary — LOCAL by construction (Rust/Koka/Swift) | LOCAL. A lambda body "is its own function" (AX0019's own words). Non-local return refused by the same sentence. Zero new refusal text |
| **5. inside a `try { } handle E(e) => h` arm** | the arm is emitted INLINE in the enclosing fn (`ll_perform_abort`, `ll_try_abort_xfn`) — lexical | the perform reaches the outer `$ret$` try; `eval_try` propagates a foreign abort id (eval.ax:2404) | allowed, means "return from the enclosing fn" — the Rust `match e { Err(_) => return .. }` shape, exactly what `?` lowers to |
| **6. inside a `handler H for E { op() => .. }` clause** | ambiguous target (installing fn? clause?) — the Scala footgun in miniature | handlers are TOP-LEVEL declarations in Artex: there is no enclosing fn; `dc_wrapper` emits the clause once module-wide (ADR-0145) | refused NAMED: "`return` outside a fn body — a handler clause is not a function; use `resume(v)` to answer or drop the resumption to abort the region". Same class as "`break` outside a loop" |
| **7. inside a `gr[*]` multi-shot extent** | "returning twice"? | Artex multi-shot is REPLAY on both tiers (ADR-0153 fork 1, spike-decided): the first `return` is an abort that kills the driver — first abort wins (ll_try_abort_xfn's remainder-kill = the interpreter's rule); the fn returns ONCE, the region's value is never produced. Lisp dynamic-extent semantics. When ADR-0146 route B (VM parking) lands, a parked continuation resuming after the fn exited hits the signed consumed-flag/V3 close death — "block exited", named | (b)'s semantics, nothing to invent; document the rule in the ADR |
| **8. crossing `with Region { }`** | skips `region_exit` (the row-15 residual) | ALSO skips it — the bracket is a let-chain, not a handler (p5 proves `raise` already leaks the arena today) | one fix for four constructs: the bracket's desugar gains an exit on the abort path (a `$rgn$`-aware `try` whose clause runs `region_exit` and re-performs — the bracket becomes what 0153 calls it, a handler frame). Until it lands, `return` inside the bracket refuses named like break/continue SHOULD (they don't today — that is a finding for jzbq, not this ADR) |
| **9. tier parity** (ADR-0152) | eval.ax needs a new signal kind | `$abort` with the fn frame's id — `eval_tce`/`eval_user` catch their own id, propagate others: the try's code path, no new kind | parity by construction; the JIT tier sees a `$`-effect it already lowers |

The refusal set for the recommended shape is therefore two sentences (rows 4 and 6), plus one
interim (row 8) that belongs to the region bracket's own bead. Everything else is a meaning, not
a refusal.

## 4. Cost — can (b) be implemented AS (a)?

Yes, and the codebase already did it once. The chain: `return v` ⇒ parse emits
`ACall("$rx$<fn>", [v])` inside a body-wide `ATry(body, ["$re$<fn>", "$rv"], AVar("$rv"))`
installed only when `hz_ret(body)` (the `hz_bc` twin, parse.ax:2616) is true ⇒ `ll_try` takes the
`$` branch ⇒ `ll_try_oneshot` ⇒ `ll_perform_abort` per site: `store %v, %tryr; br label %tryx`.
That is (a)'s IR. After `-O2`'s mem2reg the slot is a φ and the exit is `ret φ` — what a hand-
written jump would be. The `$` gate's justification transfers verbatim from the loop case (llvm.ax
comment above `ll_try`): the op name is unspellable, lambdas are their own boundary, so every
perform is lexical in THIS body. Row 3 (loops) is the one place a perform is not lexical, and the
flag-2 carrier keeps it lexical hop by hop. The abort-cell machinery (`@abv`, cross-fn) is NOT
needed for `return` at all — a design win over (a)-as-jump, which would have reached for it.

What (b) costs beyond (a): nothing at runtime; one AST wrapper per fn that spells `return`; the
grade walk sees one more handled `$`-op (the loop precedent shows the row stays clean — `$lx$` never
appears in a user's `performs`). What (b) buys beyond (a): the meaning in rows 5/7/9 is derived,
not legislated; `?` (F3, signed: the lift into the row) and `return` become the SAME kind of thing
— two mult-0 performs differing only in where the handler sits (the caller's `try` vs the fn's own
boundary) — so "a fn with both `?` and `return` has two exits of different natures" (the smell the
brief was asked about) dissolves: one nature, two handler placements. Rust ships two jumps; Artex
would ship two performs; both are one nature. The interpreter cost is one `is_abort` check at the
fn-return seam for fns that spell `return` — the price every `try` body already pays.

Is `Return` user-nameable (`handle Return(v) => ..`, `performs return`)? **No — intrinsic and
closed**, the ADR-0153 posture for `Alloc`. The moment a handler can sit anywhere but the fn
boundary, the lexical collapse is gone (the cell path returns) and Scala's `boundary` library is
back with its extent bugs. If a customer ever wants labeled non-local exit, that is `break 'label
value` on a `loop` form (the parser already reserves break-with-value for it, parse.ax:1171), not
an opened `Return`.

## 5. Flavor and smell — how idiomatic Artex reads under each option

Today, ch02 reads cleanly because its fns are small; ch09's `first_over` is the honest picture of
the floor: `if x < 0 { continue } else { 0 }` — the `else { 0 }` is noise (bare-`if` fixes it), and
`var found := 0 - 1 .. found := x  break .. found` is a `return x` written longhand around a
carrier. That is (c)'s cost in practice: not an OCaml-shaped body but a Go-shaped one with the
`return` spelled as `var`+`break`. The audit's newcomer cliff (VISION §2.1) is real: the Python/Go/
Rust arrival writes a guard clause on day one and gets `unbound variable`.

The OCaml argument — `return` invites C-style bodies and undercuts the expression flavor — is
answered by three Artex facts. (i) `if`/`match` remain expressions and the fn's tail remains its
value; `return` is a STATEMENT (like loops) that exits early, so an expression-shaped body is
never worse for its existence — Rust proves the styles coexist without the language degrading.
(ii) `return`'s type unifies with the body's (tc_try): a `return 0` above a `Str` tail is a type
error, the same discipline `match` arms have. (iii) The effect reading gives it a NAME the
language already teaches in ch06: "`return` is `raise` aimed at your own boundary". A newcomer who
learns `return` on day one has, without knowing it, learned a mult-0 op with a dropped resumption;
ch06's "that abort shape IS `try`/`handle`" sentence gains a third instance for free.

The middles. **Swift `guard c else { return v }`**: falls out of bare-`if` (signed) + `return` with
zero syntax — `if x < 0 { return 0 }` is the guard; a dedicated keyword would be a second spelling
of the same perform (refuse). **`return` only as the last expression of an `if` arm at body
level**: a grammar cliff with no semantic gain — under the effect reading every position is sound,
and a restriction users can't predict is exactly the "why here and not there" the Kotlin rules are
hated for (refuse). **Statement-if + `?` only, no `return` (c-lite)**: covers the Option/Result
guard but not the `found := x  break` shape, which is the majority case in the corpus (ADR-0116's
survey: 605 state-threading fns) — the cliff stays.

## 6. The fork map and the recommendation

**RECOMMENDATION: (b) as the meaning, (a) as the machine — `return v` IS `perform $rx$<fn>(v)`,
handled by a synthesized boundary `try` the parser installs only where `return` is spelled;
lowered by the existing `$`-effect compile-away to a `br`; local to the nearest fn/lambda; erased
in tail position.** In the house vocabulary: one graded binder (a mult-0 op like `raise`, like
`$lx$`), one gradient (the same op in the interpreter's signal and the native `br`), no second
mechanism (no jump IR, no cell, no runtime), no cliff (the day-one guard clause works; ch09's
carrier idiom becomes optional), honest floor (the two refusals are named sentences; the region
bracket hazard is named and owned by jzbq).

**The decisive argument**: `break` already settled this fork in the same codebase — it is spelled
as a jump, graded as a mult-0 op, evaluated as `$abort`, emitted as `br`. Choosing "(a) jump" for
`return` would mean building a SECOND non-local-exit mechanism next to the one loops use; choosing
"(b) but expensive" ignores that the expensive path is only taken when the handler is not
statically the boundary — which for a closed `$`-effect is never. The fork was "one thing, many
facets" all along.

**The strongest counter-argument** (the OCaml/expression camp, and the audit's own §4 lean toward
(a) "as sugar over the block result"): every construct Artex adds to the imperative floor is a
construct the effect story must later explain, and `return` is the one whose SPELLING is
indistinguishable from C's — nothing in `return 0` tells the reader an effect happened, so the
"third instance of the abort shape" pedagogy is invisible unless the docs work at it; meanwhile the
selfhost corpus (zero `return`s, 605 threaded fns) is proof the language is writable without it.
Answer: the corpus was written when `return` did not exist; ADR-0116's survey measured what that
cost (860 manual advances). And Koka — the most effect-pure production language in the table —
ships `return` and erases it; purity is a property of the core, not of the surface's spelling.

**Also possible, not recommended**: a user-nameable `Return` effect (§4: reopens the extent bugs);
`return` non-local through lambdas (the Scala/Kotlin decade); `guard` keyword (a second spelling);
(c) with `?` only (leaves the majority shape on the cliff).

## 7. The ladder

- **R0 (one ADR, short — with the signed `?`):** the meaning table of §3 as the law: local to
  nearest fn/lambda; tail-erased; closed `$`-effect; two refusals (clause, non-local); row 7's
  first-abort-wins rule written; row 8 named as jzbq's (bracket exit on ALL abort paths — break/
  continue/raise/return, one fix). `?` stated as the sibling perform (`opt_fail`/Fail into the
  row) so the ADR teaches the "one nature, two handler placements" sentence once.
- **R1 (parse + hoist, S):** `return` keyword → `ACall("$rx$..")`; `hz_ret` presence gate; the
  boundary `ATry` wrapper; tail erasure; flag-2 in the loop carrier + join re-perform; the two
  named refusals riding `@perr:`. Fixpoint: byte-identical (no selfhost `return`).
- **R2 (typeck/grade, S):** nothing new if R1's wrapper is an ordinary `ATry` — verify `tc_try`
  unification gives the right positioned error for a mistyped `return v`; grade walk sees a handled
  `$`-op (pin: `performs` rows unchanged on a `return`-using fn).
- **R3 (emit + interp, S):** expected ZERO new lowering — pin the p3 IR shape on a `return` probe
  (no `ax_eff_push`, one `tryx`), pin interp/native parity (ADR-0152), pin `return f(x)` at tail
  emits the same IR as `f(x)`.
- **R4 (docs):** tour ch02 gains the guard clause; ch09's `first_over` loses its carrier; ch06 gains
  the "third instance" sentence; the reference manual (F8) states the meaning table.
- **Bench guard:** none needed — return-free fns are byte-identical; a `return`-using hot fn
  measures as its φ.

## §-for-the-critic — what to fire at

1. **The tail-erasure law vs statement-if.** `if c { return a }  b` — after bare-`if` the `return`
   is NOT in tail position (the if is a statement, `b` follows). Fine. But `if c { return a } else {
   b }` as the LAST expression: both arms are tail — erase to `if c { a } else { b }`? Yes, the
   erasure must be arm-wise (Koka's UnReturn does exactly this). Probe that the parser's tail
   notion is arm-aware, or the φ-shape returns and TCO is lost silently.
2. **Row 3's flag-2 carrier under the scalarized lowering (ADR-0120).** The scalar convention
   (`m==1`) returns the state VALUE, not a carrier; a `return` inside such a loop needs the carrier
   back or a second slot. Measure the p4 shape with a `return` inserted: does `@loopsc:` degrade to
   the carrier form, and what does that cost per iteration for a loop that never returns early?
   (Expected: nothing on the iteration path — the carrier is per-exit — but pin it.)
3. **Row 8 is a finding, not a feature.** p5 shows `raise` leaks the arena TODAY on both tiers.
   Confirm on the interpreter (run p5 under `AX_TIER=interp` or the difftier harness) and file it
   on jzbq before R0 signs, so the ADR can cite the bracket fix rather than promise it.
4. **The interp seam.** `eval_tce`'s self-tail frame — does a `$abort` carrying the ENCLOSING fn's
   frame id propagate out of a TCO'd self-call correctly, or does the frame-id scheme (install-time
   stack depth) collide when the same fn is re-entered? The loop helper's try is inside the helper,
   so this case has never been exercised at fn granularity.
5. **Does `return` inside a `with H { }` one-shot body stay lexical?** 5.1 inlines the body; the
   5.3b driver does not. A `return` inside a driver body is cross-fn — row 7's rule says the driver
   dies on first abort. Pin the IR: it must take `ll_try_abort_xfn`'s kill, never the runtime prompt.
6. **The pedagogy claim in §5(iii)** is unmeasurable here; the critic should at least check the
   tour rewrite reads as claimed by writing ch02's guard and ch09's `first_over` both ways.
7. **Is `hz_ret`'s presence gate fixpoint-safe with `$`-name uniqueness?** `$rx$<fn>` per fn is
   unique; a lambda inside `f` needs `$rx$<fn>$<lam-k>` — verify nested lambdas get distinct ops or
   an inner `return` would abort the outer.
