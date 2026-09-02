<!-- fable-5 · 2026-08-30 · context: the owner's depth-and-polish directive ("more full
     and complete and polished language"), epic artex-msvc (absorbing artex-jv9 — whose
     charter the census found 10/10 landed; visibility enforces BOTH enum-type and
     enum-ctor, stronger than believed). Produced by the census brief
     docs/design/completeness-census-options.md (112 probes) and one adversarial critic
     (the fold binds): the crash ROOT re-characterized — unguarded token-array reads
     (parse_block parse.ax:94 no-{-check; parse_if :1123 unconditional parse_else;
     truncated decls), headline trigger plain if-without-else, ≥11 shapes, OOB-not-
     recursion, artex-x7d9 re-tiered into the same family; the equality state is
     TIER-INCONSISTENT identity (1 native / 0 interp on aliased compounds — the bug
     filed) and structural == proven to break nothing in-tree; Option/Result proven
     nearly free both tiers incl. two-param generics; the silent-pass squares confirmed
     (0tb.2 duplicate defs; ct6w refinement-violating call passing check AND verify).
     Forks owner-signed 2026-08-30: REAL TUPLE TYPE; Option/Result ADOPT+MIGRATE;
     equality = interim refusal now + a dedicated design session (structural + user
     overloading — the owner flagged the protocol question); ladders signed. -->
---
status: accepted
date: 2026-08-30
bead: artex-msvc (epic); artex-3lrk + artex-x7d9 (the crash family, W0);
  the equality bug + session beads; artex-0tb.2 + artex-ct6w (the squares);
  the wave beads filed per wave
---

# ADR-0149 — The completeness waves: the crash floor, then binding forms, idioms, std, tooling, docs

## Context

The census measured the polish gap across six axes: a parser that segfaults on
everyday malformed code (≥11 shapes, one mechanism), equality that is silently
tier-inconsistent identity, missing binding forms (tuples/typed-let/aliases/
destructuring), no value-level fallibility idiom, errors that name problems but not
fixes (1 of 16), a REPL that can't bind let, docs that drop signatures, an O(n)
dict, and tour drift. The critic hardened the floor and de-risked the fixes.

## Decision (the signed forks)

1. **The tuple carrier: A REAL TUPLE TYPE** — first-class fixed-arity products at
   the Ty level ((i64, Str), per-position types, `let (a, b) =` destructuring,
   positional access), not struct sugar, not list-backed. The W1 slice designs the
   syntax/Ty/emit shape within this signature.
2. **Equality: INTERIM REFUSAL NOW, the semantics its own session.** W0 makes `==`
   on compound operands REFUSE at check (die named from Dyn, both tiers) — proven
   to break nothing in-tree; the tier-divergence silent-wrong dies today. The
   dedicated design session (brief → critic → walkthrough) decides structural
   equality + USER OVERLOADING (the owner flagged the protocol/overload question —
   it touches the language's interface story and must not be signed from a
   walkthrough option box). Refusal widens to the signed semantics without
   breakage.
3. **Option/Result: ADOPT + MIGRATE** — Option[T]/Result[T,E] enter lib/std; std's
   fallible APIs (find-class, parse-class, net's {ok,error} dicts) migrate; the
   tour teaches it. The effect row remains the ERROR channel; Option/Result is the
   VALUE-level absence/outcome idiom — both documented, the boundary stated.
4. **The waves, signed as folded** (each wave = gated slices/lanes per the standing
   discipline):
   - **W0 — stop the bleeding (FIRST, main):** the parser guards (bounds-check the
     token reads; require `{` in parse_block; optional-else or a named error;
     truncated-decl guards) killing the ≥11-shape family (3lrk + x7d9); the
     no-segfault FUZZ GATE in ax-test.sh (a corpus × mutations × exit-139 check —
     sub-10ms per check); the compound-== interim refusal; the two docs-integrity
     fixes (CONTEXT.md:119's non-parsing alias row; tour ch05's stale `%`).
     The squares ride W0 or the first debt wave after: 0tb.2 (duplicate defs
     refuse) and ct6w (param where-refinements actually checked — the verify
     promise).
   - **W1 — binding forms:** typed `let x: T =` → `type` aliases → TUPLES +
     destructuring + enumerate/zip → if-let/while-let (unblocked by W0's parser
     work).
   - **W2 — idioms:** Option/Result + the 7-slice error-fix sweep (every common
     error names its remedy; expected/got in arity; the missing variant named in
     exhaustiveness; 0b1010 lexed) + ax explain (a27q).
   - **W3 — std rounding:** O(1) dict → time → rand → json user-facing → sort_by →
     set.
   - **W4 — tooling:** REPL let-binding + sentinel hygiene; ax doc signatures
     (+performs rows); fmt uniformity; then hover/goto (0tb.6).
   - **W5 — docs:** chapters ride each landed wave; the reference manual after W1.
5. **Interleaving with ADR-0150 (the frontier)**: parallel lanes where surfaces are
   disjoint (W0 is parse.ax/main; S(a) is pure lib/worktree; J(a) is eval.ax/main
   after W0) — the standing lane discipline; one gate-holder on main at a time.

## Consequences

- The everyday-pain top-10 all have homes; the crash class dies structurally with a
  permanent fuzz gate guarding the grammar's edges forever.
- The equality session is the language's first PROTOCOL question — its outcome
  (overloadable ==) likely seeds the interface/trait story; it must be designed,
  not defaulted.
- jv9 closes into this ADR (its charter landed; its residue is W1).
- NOT done here: the equality semantics (the session); DWARF-tier error work;
  protocol/traits beyond what the equality session forces.

## Execution ledger

- W0 (the floor): LANDED (artex-7r03; closes artex-3lrk + artex-x7d9). The ≥11-shape OOB crash
  family is dead — the mechanism was `get(toks,i)` at EOF returning fixnum 0 and the next `substr`
  segfaulting; fixed at the choke points (parse_factor's leaf backstop; parse_block requires `{`;
  parse_if requires `else` — a bare statement-if is a named refusal, not the crash; scan_variants/
  scan_struct OOB base cases + `tok_name` guards; a `decl_trunc_err` gate short-circuits truncated
  decls before the crashy parse). Every former-139 shape now names a positioned error. The
  no-segfault FUZZ GATE (compiler/selfhost/tests/fuzz/ + ax-test.sh) pins 151 malformed inputs at
  ZERO front-end crashes. Compound `==`/`!=` is the INTERIM REFUSAL: refused at CHECK on a
  statically compound operand (typeck tc_eq), and at RUNTIME on two same-kind compound cells (BOTH
  tiers die named — rt.ax ax_eq_die + eval.ax av_eq_g), killing the native-1/interp-0 divergence;
  scalars/strings and same-address reflexivity (raw FFI handles, the jit cache) are preserved, and
  a compound-vs-scalar sentinel (`cap == 0`) still answers. Docs-integrity: tour ch05 `%`;
  CONTEXT.md's row alias marked planned. One suite pin flipped with its argument
  (structlit_tests: enum `==` now refused). Not fixed here (W2 wording): the `a < b < c`-in-
  condition shape names the else-refusal rather than a chaining message.
- W1 (binding forms) — rungs 1-2 LANDED (artex-msvc.1): **typed `let x: T = e`** + **`type Name = T`
  aliases**, both design-free and no-runtime-shape.
  - *Typed let.* The annotation rides a `@ty:<T>` wrapper on the initializer (no new AE variant —
    an ACall marker, like `@vd`/`@perr`). CHECKED in `typeck` (tc_call's `@ty:` arm: the
    initializer's type must `ty_compat` the declared `T`, and the binding TAKES `T` — the inference
    anchor, so a Dyn initializer pins to the annotation; a mismatch poisons TyErr and `ann_diag`
    names it positioned). Transparent at runtime: `eval_call`/`ll_call` pass through to the
    initializer, and `ll_let` STRIPS the wrapper (ann_unwrap) BEFORE value-shape analysis so a
    `let x: f64 = 1.5` keeps its float slot — both tiers behave exactly as an unannotated let
    (verified native == interp-run). `verify`'s unbound-fn resolver (ub_defined) knows `@ty:`
    always resolves. `let_ty_end` bounds the annotation precisely (head + optional `[..]`) so the
    required `=` is located — `skip_type` would run past it.
  - *Aliases.* `parse_alias_def` records `@alias:Name` = T's canonical text (type_name_at); an alias
    IS its target everywhere a type is read because `ty_of_name` derefs the `@alias:` chain
    (`alias_deref`, depth-capped, bare-name chain — applied-alias heads are the named follow-on).
    `alias_err` (run by tc_ok/tc_err after parse_defs) refuses NAMED: a malformed shape (`type` with
    no name/`=` → parse's `@aliaserr:`), a CYCLE (`type X = X`, mutual — a visited-set walk that
    TERMINATES, never hangs), and an unknown target. No fn/struct/enum row is added, so eval/llvm are
    wholly unaffected (the fixpoint held; seed re-blessed). `type` is a keyword only at top-level
    decl position (`let type = 0` in a body is untouched).
  - *Tests/pins.* `typedlet_tests.ax` (7 units, both tiers); the malformed shapes pinned crash-free
    in the fuzz corpus. Not done here (separate rungs, beads filed): typed `var x: T := e` (var-decls
    are a distinct `@vd`/hoist path, not the let path); the PRE-EXISTING `let x = }` /
    `let x: T = }` empty-initializer-before-`}` over-read (the W0 crash family — the untyped form
    crashes identically), left unpinned in the corpus until fixed.
- W1b (REAL TUPLES) — LANDED (artex-msvc.2; the brief docs/design/tuples-w1-options.md SIGNED section +
  its critique F1-F10). First-class fixed-arity products: type `(i64, Str)`, literal `(a, b)` (arity >= 2,
  `(e)` grouping, trailing comma OK, unit `()` deferred), positional access `t.0` (nested `t.0.1` DIRECT
  via a lexer fix), `let (a, b) =` destructuring + `match` arms, structural `==` (inherited), and a
  `(a, b)` renderer. **The desugar (the fold's binding fix):** literal → `ACtor("$tuple$N", ..)`, pattern
  → `PCtor("$tuple$N", ..)` at PARSE time — NO new AE/APat node, so the runtime is free (GC/`==`/`match`/
  ctor emit all inherited from the tag-4 cell) and both JIT classifiers stay untouched. `$` is unwritable
  in source (F8 — forgery closed at the lexer).
  - *Ty layer.* A dedicated `TyTuple(Dyn)` variant (the first structural, headless product) — the honest
    display `(Int, Str)` via ty_name, canonical `(i64,Str)` round-trip via ty_render. The 34 checker-flagged
    `TyErr =>` arms + the ~41 `_ =>` wildcard hand-audit (F3): the explicit-arm sites got a `TyTuple` arm
    (compat/unify pointwise, tc_field positional, pctor/bind/exhaustive/carrier_key/is_carrier/…); the
    wildcard sites are correct-by-construction (a tuple is a compound, never int/str/float — `_ => false/TyErr`).
  - *Access (F1, owner override).* The LEXER was fixed: a digit run immediately after a single field-access
    `.` never merges a following `.digit` into a float, so `t.0.1` lexes as five tokens. Float literals in
    every other position lex EXACTLY as before (regression pins: `let x: f64 = 0.1`, `f(1.5)`, `0.1 + t.0`,
    nested `t.0.1`). The interp `do_field` got a real numeric path (F7 — it read index 0 for every index);
    native `ll_field` was already positional. Typed-path OOB `.N` refuses NAMED at check; the Dyn-path
    silent-0 is filed (artex-msvc.6), not solved.
  - *The `(`-disambiguation (F5).* `( .. )` followed by `->` is a FUNCTION type, else a tuple — applied at
    EVERY type-reader entry: param (`"fn"`), return + alias + generic-arg (type_name_at, which returned
    garbage `ct:(`→TyAny before), and let-annotation (let_ty_end). `type F = (i64) -> i64` still means fn;
    the whole `lib/std/list.ax` HOF surface (map/fold/filter, two-arg fn params) still checks — the canary.
  - *Death (both tiers).* A STATIC non-tuple / wrong-arity destructure is a CHECK error (the tuple pattern
    is unsound on the scrutinee type); a gradual Dyn RHS that isn't a matching-arity tuple dies NAMED at
    runtime (`@tupfail` → `ax_cap_dead`/`$abort`, no garbage bind). Equality inherits the ADR-0151 DISPATCH
    LAW: a tuple with an eq-overriding COMPONENT dies named through Dyn (F4, pinned).
  - *std.* `enumerate` added — the first std producer of real tuples (`(i, x)` pairs). `zip` PREDATES
    tuples and stays `[x, y]`-list-shaped (its pin + consumers unchanged); the tuple upgrade is filed
    (artex-msvc.7).
  - *Tests/pins.* `tuple_tests.ax` (14 units, native + interp-agreement via run_program): construction/
    access/nested/destructure/match/equality/render, the typed OOB refusal, annotation+alias composition,
    the fn/tuple disambiguation (std HOF canary), the component-override + Dyn wrong-shape deaths, the
    float-lexing regression pins. Fuzz corpus +20 tuple shapes (182 inputs, ZERO front-end crashes).
    Fixpoint byte-for-byte; both seeds re-blessed (rt.ll — the renderer arm).
- W1c (if-let / while-let) — LANDED (artex-msvc.3; the brief docs/design/iflet-w1c-options.md SIGNED
  section). Refutable binding as a PURE PARSE-TIME DESUGAR onto `match` — NO new AST/eval/emit/typeck
  node (the W1b move again): `if let PAT = e { then } [else { alt }]` → `match e { PAT => then, _ =>
  alt|0 }` (one branch in `parse_if` peeking `id:let`, plus `parse_if_let`/`iflet_finish`); `while let
  PAT = e { body }` → the pre-hoist `while true { match e { PAT => body, _ => break } }` shape — a plain
  `@whl` ctor with a constant-true cond and a `@brk`-carrying match body, so the existing loop hoist
  lowers it as any usebc `while` with NO new hz kind (fork c-α).
  - *Else OPTIONAL for if-let (owner override).* A bare `if let PAT = e { then }` is legal — the
    missing-else synthesizes a `_ => 0` arm and DISCARDS the then value via a `$stmt$<tok>` 0-tail so
    both arms yield i64 0 (the codebase's expression-statement idiom, hz_dead-recognized). The
    bare form's VALUE is therefore always 0; its then-block SIDE EFFECTS (var rebinds) still run
    (pinned both ways). PLAIN `if` KEEPS the W0 else-required refusal — the divergence is DELIBERATE
    (parse_if peeks `let` and forks BEFORE the else-guard; a bare plain-if still refuses NAMED, fuzz-pinned).
  - *Patterns.* Any REFUTABLE pattern rides `parse_pat` wholesale — ctor / tuple `(a,b)` (W1b's
    `$tuple$N` PCtor) / int literal / or-pattern — for free. An IRREFUTABLE `x`/`_` refuses NAMED
    (`pat_irrefutable`), pointing at plain `let`, via the `@perr` sentinel channel (surfaced by
    perr_scan / parse_sentinel_err — the same channel `ax check` reports on). The refusal consumes the
    whole form (incl. any else) BEFORE refusing, so the chain resumes with no cascade.
  - *Spans (p4 fix).* The synthesized match carries the scrutinee's real source span and the arms their
    own; the missing-else refusal that plain `if` fires NEVER runs on the if-let path, so the old
    mis-point at the `let` token is gone (a type error in an if-let no longer blames `let`).
  - *JIT honesty (ledger, not fixed).* A while-let's match body classifies OUT of J(a) (AMatch/@brk
    fail jsl_nostr, eval.ax; ADR-0150) — a HOT while-let stays interpreter-tier, and a bare if-let
    inside a hot loop de-JITs that loop. Expected, both-tier-correct (probed: a 1M-iteration hot loop
    with a bare if-let terminates and agrees native == interp), not a dedicated hz kind.
  - *Tests/pins.* `iflet_tests.ax` (8 units): accepts (ctor/tuple/int/or/bare/else-if-let), the
    irrefutable + plain-if-divergence refusals via parse_sentinel_err, and the runtime tier
    (ctor both cases, tuple/or/int destructure, the bare-form value discipline + side effect,
    while-let countdown termination, nested while-lets) — native, interp-agreement verified out-of-band.
    Fuzz corpus +16 if-let/while-let shapes (198 inputs, ZERO front-end crashes). Fixpoint
    byte-for-byte; the axc seed re-blessed (rt.ll untouched — no runtime shape).
- **W1 COMPLETE** (rungs 1-4): typed let + aliases (msvc.1), real tuples (msvc.2), if-let/while-let
  (msvc.3). The binding-forms wave closed with ZERO new runtime nodes past W1b's `TyTuple` — every
  rung a parse-time desugar onto machinery that already existed.
- W2 (idioms):
  - LITERAL PATTERNS — LANDED (artex-jltv; the W2 opening item). The equality critic's bug: a string
    pattern `match v { "hi" => .. }` parsed as a **PVar** — a silent irrefutable ANY-match BIND (the
    silent-wrong class) — AND emitted invalid native IR (`%:hi.m3 = alloca`); a float `1.5 =>` the same
    (`%at:1.5.m3`). The `if let "hi" = s` path INHERITED it inverted — mis-refused as "always matches"
    (PVar = irrefutable). Fix: a proper **PStr** pattern kind — parsed in `parse_pat_primary`, matched
    by CONTENTS in the interp (`eval.ax match_pat`, Str `==`), via `@ax_eq` natively (`llvm.ax` arm /
    nested-sub / or-alt), and `PushStr`+`Bin Eq` in the VM tier (`emit.ax`, mirroring PInt). Float
    literal patterns are **REFUSED NAMED** (boxed `AVData("F64")`, IEEE: NaN never matches, 0.0 == -0.0)
    — a positioned `@perr` at match / if-let / while-let / tuple-let (parse-time; gates check AND run).
    A new APat variant hits every match on the tree: `PStr`+`PFloat` arms added at **26 existing
    APat-match sites** across ast / parse / eval / resolve / verify / typeck / llvm / emit — plus a new
    `pat_has_float` walker, the `parse_pat_primary` token dispatch, and 4 `@perr` refusal injections (the
    `_`-wildcard sites in verify `sw_go_arms` / ugrade need no arm — the W1b audit lesson). Exhaustiveness stance: a literal-only `Str` match typechecks (TyStr
    exhaustive, like an int scrutinee); a fall-through yields 0. Tests: `strpat_tests.ax` (7 groups —
    native + interp parity, or-patterns, nested string subs, the if-let composition, the exhaustiveness
    stance, the float-refusal wording). Fuzz +18 literal-pattern shapes (352 inputs, ZERO crashes).
    Fixpoint byte-for-byte; the axc seed re-blessed (rt.ll untouched — no runtime shape).
  - OPTION/RESULT ADOPT + MIGRATE — LANDED (artex-msvc.9; decision 3). **Adopt:** new `lib/std/option.ax`
    holds BOTH `enum Option[T] { Some(T), None }` and `enum Result[T, E] { Ok(T), Err(E) }` (the
    generic-enum probe: both check + run BOTH tiers at HEAD, verbatim — a two-param Result with
    distinct T/E and a string `Err` payload compiles native, exit-code-verified). The combinators are
    **polymorphic over both** — one `unwrap`/`unwrap_or`/`map`/`and_then` `match`es every constructor
    (`Some`/`Ok` carry, `None`/`Err` absent) — plus `is_some`/`is_none`/`is_ok`/`is_err`, `map_err`,
    and `ok`/`err` (Result→Option bridges). **Death:** `unwrap` on `None`/`Err` performs the `ghost`
    op `opt_fail` (effect `OptFail`, the vec-floor `math_fail` idiom) — aborting to a `try/handle`
    region, or dying NAMED at top level (unhandled = the artex-17n0 named build-refusal natively, a
    named abort in the interp). Two checker frictions found + worked around in pure `.ax`: (a) a match
    can't mix a bare-`Dyn` arm with bare enum-ctor arms (and_then passes `o` through on the absent
    case); (b) `Option` and `Result` do not auto-widen to `Dyn` as a match/if result — `map` widens
    each branch through a typed `let a: Dyn = ..`. **Migrate (add-alongside — every sentinel form has
    in-tree/tour/example consumers, so breakage discipline held; the sentinel forms STAY, the Option
    form is the documented primary):** `str::find_opt`/`str::parse_int` (Option, vs `index_of`'s -1 /
    `str_to_int`'s silent 0); `list::find_opt` (Option, vs `find`'s `[found,value]` pair /
    `find_index`'s -1); `net::net_connect_res` (Result, vs `net_connect`'s `{ok,error}` dict). str/list/net
    import ONLY Option's constructors, so their own `map`/`find` never clash (verified: tour ch10 —
    which imports `list::map` — plus echo_server stay green, transitive union does not force the AX0023).
    **Docs:** the boundary (effect row = ERROR channel; Option/Result = value-level absence/outcome) is
    stated in `docs/style-guide.md` (new "Absence & outcome" section) and taught in the new tour chapter
    `11_options.ax` (if-let, unwrap_or/map/and_then, string-`Err` dispatch, the unwrap→error-channel
    bridge). Tests: `std_option_tests.ax` (6 groups: predicates/default, unwrap + named death, the
    transformers, ok/err bridges, if-let + two-param Result match, the migrated surfaces). PURE lib+docs
    — no compiler edit, no seed re-bless. Suite green (std_option 6/6, std_str 18/18, std_list 20/20,
    net_tests, tour 11 chapters, fmt 238 files, fuzz 352). Follow-up filed: richer combinators
    (`filter`/`or_else`/`unwrap_err`) deferred (YAGNI — beyond the migration's needs).
  - THE ERROR-FIX SWEEP — LANDED (artex-msvc.17; absorbs artex-msvc.14 + artex-msvc.15). The census
    graded 1-of-16 common errors as remedy-suggesting; this wave lifts the everyday ones, each PROBED
    verbatim before/after and pinned by a diag test. **Wording (typeck):** (1) ARITY — `bad call to `f`
    (wrong argument count or types)` splits into `` `f` expects N argument(s), got M `` when the counts
    differ, else `` bad call to `f`: the argument types do not match its parameters `` (fdef slot-0
    arity). (2) EXHAUSTIVENESS — `ill-typed match` (caret on the fn, missing variant unnamed) becomes
    `` this match is not exhaustive — variant `Blue` is unhandled; add an arm `Blue => ..` or a
    catch-all `_ => ..` ``, positioned at the SCRUTINEE, via a `match_missing` helper reusing the
    exhaustiveness machinery (has_catchall/covered_by) so the message can never disagree with the check.
    (3) THE EFFECT-ROW LEAK (AX0010) — both arms append the two remedies (`add `op` to `performs``, or
    handle it: `try/handle` for a Failure, `with H { .. }` for an ordinary effect). **Two behavior adds
    (census-signed):** (4) `0b1010` BINARY LITERALS lexed (the `0x` mirror: is_bin_digit/scan_binrun/
    bin_val/bin_over, `_` separators, bare `0b` keeps the old reading) — was the misdiagnosis `unbound
    variable `b1010``. (5) `a < b < c` in a condition names a CHAINING message (`comparisons do not
    chain — `a < b < c` is two comparisons; write `a < b && b < c` instead`) — the W0 ledger's deferred
    item; parse_cmp_op detects a trailing comparator (cmp_starts) and CONSUMES the rest of the chain so
    the caller's block-open failure cannot mask it. **The two absorbed P3 bugs:** (6) artex-msvc.14 —
    the import help rendered the internal `/` module id (`use std/str::{find_opt}`, which fails to
    parse); a `res_use_path` renderer spells it `use std::str::{find_opt}` (grep confirmed this was the
    ONLY `/`-spelled suggestion). (7) artex-msvc.15 — a bare `unwrap(None)` died natively wearing the
    artex-j8g4 fn-value wording; when the ENTRY is @sup5-suppressed, emit_ll_program now plants a 5ccu
    marker naming the entry, and the @ax_main-absent driver branch routes through marker_err/ccu_err —
    the death names the effect-op PROBLEM + remedy, dropping the j8g4 conflation (the interp tier
    already named the op `opt_fail`; native op-name parity filed as follow-up). **Not built (boundary —
    wording+small-lexer, no new subsystems):** `ax explain` (artex-a27q); a did-you-mean ENGINE (one
    already ships — dym_help_var/dym_help_fn). **Pins flipped (with argument):** pipe_tests (a 2-vs-1
    arity through a pipe now reads expected/got, not `bad call`); adr0125_tests + diag_tests
    (the effect-row observable gained its `\nhelp:` remedy line). Tests: numlit_tests +test_binary_basic
    (6 shapes), diag_tests +6 (arity/exhaustiveness/effect-row/import-`::`/chain/effect-op-death). Suite
    green (all units), fuzz 352 check + 17 interp-run ZERO. Fixpoint byte-for-byte; axc seed re-blessed
    (rt.ll untouched — no runtime shape). Residue filed: e2-class parse-token position (F6 iv),
    `for (i,x) in xs` AX0019 misdiagnosis (census row m), native op-name parity.
  - `ax explain AXnnnn` — LANDED (artex-a27q; the W2 closing item). A `rustc --explain`-shaped
    subcommand: `ax explain AX0010` prints a one-paragraph explanation of the error class — what it
    MEANS, the common cause, and the remedy shape (the sweep's voice; the AX0010 text teaches the same
    performs/`with` remedy the sweep standardized, pinned against it). The registry is the ADR-0115
    `dg_code` table — all 32 codes AX0000..AX0031 carry a paragraph, held IN THE BINARY
    (`llvm.ax::explain_text`; no external files, no doc-loading — the sanctioned design). **Wiring:**
    a new `axc explain` driver arm (outside `axc_takes_file` — it reads no source, so the src gate
    seeds probe=1) + `scripts/ax` routing; `ex_norm` canonicalizes a bare number (`ax explain 10` →
    AX0010, zero-padded) as well as the `AXnnnn` form. **Refusals:** an unknown code is a NAMED
    refusal listing the valid range (`AX0000..AX0031`, exit 1); no argument prints usage + the compact
    code list (exit 1) — the `ex_codes` list is DERIVED from `explain_text` so it can't drift. SYNC
    note in-source: a new class takes a new text arm AND bumps `ex_code_max`. Tests: diag_tests +2
    (registry completeness sweep + the normalization/remedy-voice pins), ax-test.sh +1 CLI section
    (kkz8 style — two codes non-empty exit 0, the bare-number resolve, the unknown-code refusal, the
    no-arg usage). Suite green (all units), fuzz 352 + 17 ZERO, fmt 238 files. Fixpoint byte-for-byte;
    axc seed re-blessed (rt.ll untouched — no runtime shape).
- **W2 COMPLETE:** literal patterns (jltv), Option/Result adopt+migrate (msvc.9), the error-fix sweep
  (msvc.17), and `ax explain` (a27q). The idioms wave closed — every common error names its remedy,
  the value-level absence/outcome idiom ships, and the error registry is self-explaining from the CLI.
- W3 (std): **O(1) dict landed** (artex-msvc.21, `7feb255`) — hash index inside the Map cell
    (idx@40/icap@48; the {tag,len,cap,keys,vals} prefix byte-identical, so equality/keys()/GC readers
    unchanged). Hybrid: linear scan ≤8 keys (empty dicts stay one cheap 56-byte cell — parse.ax
    allocates thousands), open-addressed FNV-class add-mul index past the threshold (no XOR in the
    systems layer), slot words = parallel-array index+1 (survive ax_grow_map's realloc), no tombstones
    (no delete builtin exists), rebuild at load >0.75 with the superseded array mem_free'd. Read path
    never mutates (llvm.ax's `memory(read)` on ax_has holds). 50k insert+get 3.60s→0.10s, 200k
    53.03s→0.10s (was quadratic). Review pass: adversarial probe (shared-40-char-prefix ×3000,
    early-byte-only diffs ×3000, present empty-string key, 10k hot-key overwrites) 7/7 native; dict
    unit 15/15 on the interp tier. Surfaced + fixed a pre-existing interp/native divergence (map-miss
    get leaked raw 0 into AV position, now boxes AVInt(0)); the AVList OOB latent twin is msvc.23.
    Both seeds re-blessed. **std/time landed** (artex-msvc.22, `66fbf9e`) — `now_ns`/`mono_ns` +
    ms derivatives over the net/proc dlsym seam (clock_gettime, mem_alloc(16) timespec, transient
    scratch freed), i64-nanos fixnums (overflow horizon ~2116, documented), effect-free ambient IO
    per ADR-0011 with the wall-clock-effect fork deferred to artex-0vlh; die-named 79/80 on seam
    breakage (dlsym-unchecked matches proc.ax:78). No selfhost file touched — no re-bless; fixpoint
    sanity + suite green. Review pass: values cross-checked against `date +%s%N` (32ms across
    launches), interp-tier probe (gr[*]-forced) surfaced the seam-wide intrinsic gap — the
    interpreter lacks load64/mem_free, so seam modules yield printed-error+0 there (msvc.28 filed;
    proc.ax:25's "native by construction" law now restated in time.ax's header). **std/rand
    landed** (artex-msvc.24, `d4db172`) — L'Ecuyer combined MLCG (CACM 1988; period ~2.3e18,
    all products < 2^47 inside the 63-bit wrap fence, mul/add/mod only — no bitwise ops exist),
    dict-cell generator state (the quantum.ax idiom), new/next/range/float01/seeded; range
    rejection-samples (no modulo bias) and refuses named (81/82); golden sequences pin cross-tier
    determinism (a dedicated gr[*]-forced interp twin unit re-pins them on the dynamic tier).
    `seeded()` is the tree's FIRST entropy source — the doctrine trail (eps.ax's no-wall-clock-
    entropy law governs compiler-internal samplers only; explicit user opt-in; new(seed) primary)
    is recorded in the module header. Review pass: goldens independently recomputed from the
    published algorithm (exact match incl. buckets), empty-range refusal probed end-to-end
    (exit 81, named). **std/json landed** (artex-msvc.25, `f2eeffc`) — parse+emit, fresh lib/std
    implementation (the compiler-side LSP parser untouched); `enum Json` with an f64 arm proved on
    both tiers; JObj = the O(1) dict (duplicate keys last-wins, sorted-key deterministic emission);
    the number law refuses named (fixnum-overflow via exact negative-accumulation guard; nonfinite
    float parse refused, nonfinite emit → null, the one carve-out); js_esc-mirror escaper (U+FFFD
    on invalid UTF-8); round-trip law pinned incl. float goldens (fstr's 17-digit render — the
    2.5e-300 wobble recorded as the honest edge). SPINE FINDING: sb.ax is silently NATIVE-ONLY
    (the msvc.28 intrinsic gap — store64 unknown to the interp), so the emitter ships on the
    tier-portable D&C-join; msvc.28 scope grown accordingly. Review pass: module read in full
    (overflow-guard arithmetic verified exact), adversarial probe 8/8 (escaper boundary mixes,
    lone-surrogate refusals, surrogate-pair 4-byte decode, 32768-escape recursion, long-key sorted
    emission). **sort_by + the string-ordering fix landed** (artex-msvc.26, `3aa807d` + review fix
    `6cb670c`, FIXES artex-chea) — stable comparator sort (fold shape, performs-E) + max_by/min_by
    in std/list; the chea bug proved a THREE-way divergence (native address-compare in two paths —
    the ax_ord_lt fallthrough AND the emitter's inline icmp for Str-evidenced operands — plus the
    interp's always-false string `<`), all closed to one byte-lex order (ax_key_less, the keys()
    sorter, now shared); fixnum fast arm first (52 dispatcher sites in gen2 before AND after — zero
    compiler-binary shift). The review probe caught the shipping-blocker the gates missed: lambda
    bodies carried NO shape evidence (ll_build_define dropped $fsh), so sort_by with a string
    comparator address-sorted natively — fixed by fs_lam_marks (ordering-dyn on every lambda param
    + capture), regression-pinned both tiers. Review also surfaced two PRE-EXISTING finds
    (counterfactual-proven at a3f480b): sort() on floats SIGSEGVs + loop-binder float compares
    answer wrong (msvc.30, the artex-i40t family), and the lane named the clause/region-binder
    evidence residue (msvc.29). **std/set landed** (artex-msvc.27, `ff93dc4`) — pure veneer over
    the O(1) dict (the compiler's own set-map idiom, named for users): empty/add/contains/size/
    from_list/to_list/remove/union/intersect/difference/subset; add in-place, algebra ops fresh
    (non-mutation pinned); to_list sorted = deterministic; honest cost header (size is O(n log n)
    via the sorted key walk — no portable cheaper path). Constructor is `empty()` not `set()` —
    forced: `set` lowers to the reserved runtime symbol @ax_set (msvc.32 filed for the missing
    front-end refusal). The lane also made the unenforced dict key law concrete (non-Str key:
    native SIGSEGV vs interp ""-coerce — msvc.31, the bxnr census family). Review pass: module
    read in full; wave-closing cross-module probe 2/2 (set difference → sort_by string comparator
    → json emit → round-trip).
- **W3 COMPLETE:** O(1) dict (msvc.21), std/time (msvc.22), std/rand (msvc.24), std/json
  (msvc.25), sort_by + the string-ordering fix (msvc.26, closed artex-chea), std/set (msvc.27).
  The std-rounding wave closed — every everyday-stdlib gap named in the W3 queue has a landed,
  gated, both-tiers home; the wave's review passes seeded the next queue (msvc.28 seam-intrinsic
  interp gap, msvc.29 clause-binder evidence, msvc.30 loop-helper float blindness, msvc.31 dict
  key law, msvc.32 reserved-symbol refusal).
- W4 (tooling): —
- W5 (docs): —
