<!-- fable-5 · 2026-08-31 · context: THE COMPLETENESS CENSUS (epic artex-msvc, owner directive
     verbatim: "diving deeper down more full and complete and polished language"). Probe-backed at
     HEAD 34f9be0, every probe /tmp/cc-probes/, run via scripts/ax (built axc current, small
     compiles only). House pattern: measured floor -> forks with recommendations -> ladder ->
     §-for-the-critic (docs/design/source-maps-options.md is the shape).

     HEADLINE PROBE RESULTS (all verbatim in §1):
     (1) THE FRONT END SIGSEGVS SILENTLY on three everyday shapes: `a < b < c` (comparison
         chaining), `if let S(x) = ..`, `while let ..` — each `ax check` exits 139 with ZERO
         output (chain.ax, iflet.ax, whilelet.ax). This joins filed artex-3lrk as a FAMILY:
         unknown syntax near patterns/comparators crashes instead of erroring.
     (2) NON-SCALAR `==` IS UNDOCUMENTED IDENTITY EQUALITY: `A == A` on an enum prints 0
         (two fresh cells), `P(x:1) == P(x:1)` 0, `[1,2] == [1,2]` 0 — but `let b = a` then
         `a == b` prints 1 (eqprint.ax, eqident.ax). check ACCEPTS all silently — cell
         identity where every peer gives structural truth, documented nowhere. int/str fine.
     (3) THE BINDING SURFACE IS THIN: no tuples (`(1,2)` = parse error), no `let (a,b) =`,
         no typed `let x: i64 = 3` (parse error), no `type` aliases — and CONTEXT.md:119
         CLAIMS the row alias `type Parse = <peek, fail>` which does NOT parse (rowalias.ax).
     (4) ERROR MESSAGES: check-time positions are uniformly excellent post-0148; exactly ONE
         of 16 sampled errors suggests a fix (AX0005 "did you mean" on a struct field).
         Exhaustiveness says only "ill-typed match" — never names the missing variant.
     (5) THE STD FLOOR IS DEEPER THAN THE EPIC FEARED: sqrt/pow/trig/abs/min/max/clamp,
         str_to_int, read_file/write_file/getenv/system are builtins (eval.ax:423-937);
         str/list/dict modules are rich. The real holes: Option/Result idiom, O(1) dict,
         time, rand, sets, tuples, json-as-user-lib.
     (6) TOOLING: REPL cannot bind `let` (leaks the internal sentinel `@perr:9:...` and
         `$abort(-1, 0)`); ax doc drops all type signatures; LSP is diagnostics-only
         (lsp.ax:175); fmt normalizes inconsistently (`x + 1` fixed, `let x=1` not);
         CLI help/build-loop (~0.12s warm) are genuinely good.
     (7) The tour teaches `%` does not exist (05_numbers.ax:17) — it does (modulo.ax runs,
         7 % 3 == 1). Whole shipped subsystems are untaught: nursery, net/proc/wire, the
         linalg pack, trace, the witness, positioned deaths. -->

# The completeness census (the options brief, artex-msvc)

*A pre-ADR census brief. The owner's priority (2026-08-30, verbatim): "diving deeper down more
full and complete and polished language." This brief measures what a professional user finds
missing or rough across six axes — surface/syntax, semantics/types, std coverage, tooling,
error quality, docs — each claim probe-backed at HEAD 34f9be0 (/tmp/cc-probes/), maps the
already-filed backlog onto the findings rather than rediscovering it, and recommends a ladder
of campaigns. NOT: a redesign of anything signed (the effect row, the grade system, the
die-named doctrine, loops-as-statements are doctrine); this census names what is ABSENT,
BROKEN, or UNPOLISHED around the signed core.*

**Motivation, one sentence.** The language's deep pillars (effects, grades, refinements,
self-hosting, positioned deaths) are ahead of its shallow floor — a user's third line of
everyday code hits a missing tuple, a silently-false `==`, or a zero-output segfault, and the
polish debt is concentrated exactly where first impressions live.

---

## 0. On the table, already made, deferred

**On the table:** C1 crash-proofing the front end; C2 structural equality; C3 the binding
forms (typed let, destructuring, tuples, if-let); C4 the error-fix sweep; C5 std rounding
(Option/Result, O(1) dict, time/rand); C6 tooling polish (REPL/doc/LSP/fmt); C7 the docs wave.

**Already made, and this census conforms to it:**

- **The jv9 charter is 10/10 landed — absorb, don't reopen.** The OLDER completeness epic
  (artex-jv9: product types, generics, richer patterns, module visibility) closed all
  children. Probed status of each ask at HEAD:
  | jv9 ask | status today (probe) |
  |---|---|
  | structs/records (jv9.1/.5) | LANDED — named construction, field typing, native codegen (structnamed.ax ok; tour ch03) |
  | generics (jv9.2/.7, d43o bounds) | LANDED for fns + generic structs/enums (`Box[T]`, `Opt[T]` both check — genstruct/genenum.ax) |
  | patterns (jv9.3/.6) | LANDED — nested, literal, or-patterns, guards, string match (tour ch02/03; strmatch.ax ok) |
  | module visibility (jv9.4/.8) | LANDED AND ENFORCED — `AX0007: `secret` is not pub in `lib`` fires on both selector import and qualified access (vis/main.ax, vis/main2.ax). The msvc epic text calls visibility "unwired" — that is STALE; visibility.ax feeds resolve.ax:15-29 and the code stamps at llvm.ax:5408. The residue is only artex-p6my (the bare-`use` import rule) — and my probe (vis/main3.ax: bare `use lib` + unqualified `open()` = ok) suggests even that needs re-triage, not building |
  What jv9 did NOT charter and remains open: **tuples/product types as anonymous values**
  (jv9.1 delivered *named* structs only), **destructuring binds**, **type aliases**.
- **The signed refusals stay refused.** fn[N] lambda own-nats (ADR-0141: "NOT done here: ...
  lambda-own-nat generics (fn[N])"; ADR-0145: "NOT done here: F1-b; resume-typed nats; fn[N]")
  — probed: `fn[N](x: Array[i64, N]) => ..` refuses `AX0017: cannot bind capitalized name
  `N`` (fnN.ax). ADR-0147's "NOT done here: F-rep-a; shape words on the handle; the
  direct-path arith rung; list/dict-of-f32 floors (census L5)". These are no-customer clauses
  with ADRs of record; the census MAPS them (§1.2) and does not re-litigate.
- **The known backlog is mapped, not rediscovered.** Findings below that corroborate a filed
  bead cite it: artex-ezm0 (latent interp segfault, P1), artex-xsl7 (build-tier exit-poison),
  artex-vtas (interp trust-arm / interprocedural witnessing), artex-hyyi (direct-path arith
  silent inline-add), artex-io5y (native death JSON), artex-17n0/y219 (silent-0 perform
  escapes), artex-wnuk, artex-3lrk (front-end SIGSEGV — this census adds three sibling
  triggers), artex-ct6w (call-site refinement discharge), artex-a27q (`ax explain`),
  artex-0tb.6 (LSP hover/goto), artex-0tb.2 (duplicate definitions — probed: two `fn f`
  check `ok`, em_e16.ax, still silent), artex-rvd8, artex-ski9, the epics artex-v4dh
  (surface ergonomics), artex-0znw (polymorphism), artex-30d9 (concurrency).
- **Doctrine this census does not fight:** loops are statements (ADR-0116); no iterator
  protocol; the pipe not UFCS (ADR-0118); no currying (ADR-0015); the row, not exceptions;
  fmt has zero options (ADR-0114); no implicit int/float coercion.

**Deferred, explicitly:** operator overloading / user-defined operators (no customer named;
the hackability ladder's notation rung is the future home); Unicode-aware strings (std/str is
documented ASCII-honest); comparison chaining *as a feature* (Python-style `a < b < c` —
fixing the segfault is in scope, the chained semantics is a fork nobody asked for); variadic
fns (no customer; `list(..)` covers the honest cases).

---

## 1. THE FLOOR — six axes measured (probes verbatim, /tmp/cc-probes/)

### 1.1 Surface/syntax

| # | probe | verbatim result | verdict |
|---|-------|-----------------|---------|
| a | `if a < b < c` (chain.ax) | **`ax check` rc=139, ZERO output** (silent SIGSEGV) | CRASH |
| b | `if let S(x) = S(3) { x }` (iflet.ax) | **rc=139, ZERO output**; `ax run` of the print variant: `Segmentation fault (core dumped)` | CRASH |
| c | `while let S(x) = ..` (whilelet.ax) | **rc=139, ZERO output** | CRASH |
| d | `let t = (1, 2)` (tuple.ax) | `error[AX0002]: expected expression, got ')'` | ABSENT (tuples) |
| e | `let x: i64 = 3` (typedlet.ax) | `error[AX0002]: expected expression, got '='` | ABSENT (typed let) |
| f | `type Int = i64` (tyalias.ax) | `error[AX0002]: unexpected token 'type'` | ABSENT (aliases) |
| g | `type Parse = <peek, fail>` (rowalias.ax) | `error[AX0002]: unexpected token 'type'` | **CONTEXT.md:119 claims this form ships — it does not** |
| h | `6 & 3` / `6 \| 1` / `1 << 4` (bitand/bitor/shift.ax) | `unexpected character '&'` / `expected expression, got '\|'` / `..got '<'` | ABSENT (bitwise; std/wire.ax header confirms "there is no surface `&`/`>>`") |
| i | `0b1010` (binlit.ax) | `error[AX0003]: unbound variable `b1010`` | **WART — the lexer silently splits `0`+`b1010`; the message misdiagnoses** |
| j | `'a'` (charlit.ax) | `unexpected character '''` | ABSENT (char literals; `"a"`/`ord` is the idiom) |
| k | `f(y: 1, x: 1)` on a fn (namedarg.ax) | `expected expression, got ':'` | ABSENT (named args are struct-construction-only, ADR-0112) |
| l | `fn f(x: i64, y: i64 = 5)` (defarg.ax) | `bad call to `f` (wrong argument count or types)` | ABSENT (default args) |
| m | `for (i, x) in xs` (enumerate.ax) | `error[AX0019]: a loop is a statement, not an expression — results flow out through the rebound `var`s..` | ABSENT (enumerate) + **misdiagnosed** — the message is about loop-as-expression, the sin was the tuple pattern |
| n | `7 % 3` (modulo.ax) | check ok; run rc=1 (== 1) | **SHIPS — the tour says it doesn't (§1.6)** |
| o | `for k in d` over a dict (fordict.ax) | ok (iterates keys) | ships |
| p | closures + typed lambda params + fn-name-as-value (closure/lamtyped/fnval.ax) | all check ok; fnval runs rc=0 natively | ships (artex-wnuk's failing shape is narrower) |
| q | hex + underscores + floats + string interp/slices | tour ch04/05 sweep green in CI | ships |

**The load-bearing readings.**

- **(a-c) is the census's sharpest finding: the front end crashes with no diagnostic on
  everyday syntax.** A user typing the Python/Rust idiom they know (`a < b < c`, `if let`)
  gets exit 139 and an empty screen. Verbatim, the ENTIRE output of
  `scripts/ax check /tmp/cc-probes/chain.ax`:
  ```
  rc=139
  ```
  Nothing else. artex-3lrk filed one trigger (negative-literal block tail); these three are
  siblings — the class is "unrecognized shape near a comparator/pattern position", and the
  fix bar is: **no input may ever segfault the front end** (a fuzz gate, not three patches).
- **(d-f) is the jv9 residue in one sentence:** the language has named products (structs)
  but no anonymous products (tuples), no destructuring, and no type-level naming — so
  multi-return is spelled `[x, y]` in a Dyn list (std/list's own `find` returns the
  "tagged pair `[found: Bool, value]`" — the stdlib is already paying this tax).
- **(g) is a docs-integrity item:** CONTEXT.md presents the row alias as "the only surviving
  angle-bracket row form" in the present tense; it does not parse. Either ship it or re-word.

### 1.2 Semantics / type system

| # | probe | verbatim result | verdict |
|---|-------|-----------------|---------|
| a | `A == A` (enum), `P(x:1) == P(x:1)`, `[1,2] == [1,2]` (eqprint.ax); `let b = a` then `a == b` (eqident.ax) | `enumAA 0` / `enumAB 0` / `struct 0` / `list 0` / `int 1` / `str 1`; same-cell `same-cell 1` — check accepts ALL silently | **UNDOCUMENTED IDENTITY EQUALITY: `==` on non-scalars compares cell addresses; fresh equal values answer false; never refused, documented nowhere** |
| b | `"a" < "b"` (ordstr.ax) | rc=0 (true) | ships; std/list sort docs: non-numeric ordering "unspecified" |
| c | `1 == "a"` (eqmix.ax) | `error[AX0005]: type error in `main`: Int == Str` | refused named (good) |
| d | missing match arm (em_e6.ax) | `error[AX0005]: type error in `f`: ill-typed match` — caret on the FN NAME, missing variant unnamed | enforced but **message names neither problem nor fix** |
| e | `pos(x where x > 0)` called with `-5` (em_e15.ax) | check `ok`; verify `ok · refine 0 fn refinement(s) proved` | corroborates filed **artex-ct6w**: call-site refinement discharge does not exist |
| f | duplicate `fn f` twice (em_e16.ax) | check `ok` | corroborates filed **artex-0tb.2**: silent last-wins collision |
| g | private import + qualified private access (vis/) | `error[AX0007]: visibility error in `main`: `secret` is not pub in `lib`` — both paths | **enforcement LIVE** (the epic's "unwired" claim is stale) |
| h | `[1,2,3] as Array[i64,3]` (em_e9.ax) | `error[AX0000]: the v1 coercion is `as Vec[f32, N]` — other element shapes are not yet castable (ADR-0129)` | typed i64 arrays exist as param types (tour ch03) but are not constructible by cast — an asymmetry a user WILL hit |
| i | `get(list("hi"), 0) + 1` native (em_e13.ax) | `error: arithmetic on a non-numeric value .. (artex-s580; ADR-0128 loud-death)` — **no position, rc=0** | the DOCUMENTED ADR-0148 L3 gap (shared-runtime deaths wait on DWARF) + the exit-posture inconsistency the source-maps brief flagged |
| j | the filed no-customers | fn[N] refuses AX0017 (fnN.ax); enum-header nats / compound nat args / resume-typed nats per ADR-0141/0145 "NOT done here"; direct-path arith + list/dict-of-f32 floors per ADR-0147 | mapped, ADRs of record; artex-hyyi / artex-vtas carry the runtime twins |

**The load-bearing reading: (a) is the second headline.** `==` on non-scalars is CELL
IDENTITY (eqident.ax proves same-cell → 1), so the semantics is coherent — but it is
documented nowhere, check accepts it silently, and every peer answers `A == A` with true
(Rust derives it, Python defaults identity-then-eq, OCaml is structural), so a user's
fresh-construction comparison is silently false. std/list's `contains` is honest that `==`
covers "ints, floats and strings" — the stdlib knows — and every dict-of-enum /
memoization / assert-eq idiom over compound values is quietly wrong. The fork (§F2) is
implement-structural vs refuse-vs-document; shipping the current silent identity is the
one indefensible state.

### 1.3 Std coverage (vs the Python-builtins / Rust-std baseline)

**Present and deeper than expected:** `lib/std/` = list (map/filter/fold/fold_until/each/
find/any/all/zip/sort/take/drop/flatten/flat_map/index_map/range_list), dict (from_list/
get_or/delete/update/values/fold/to_list), str (split/join/trim*/pad*/find/rfind/count/
replace/repeat/lines/split_whitespace/chars/bytes/is_*×6/reverse/slice), vec/mat/t3 (the
f32 linalg pack, native-only), net (real TCP + poll), proc (fork/waitpid/kill supervision),
wire (binary serialization), quantum, ad, trace. **Builtins** (probed, mathb/sqrtb/parseint/
fileio.ax all check ok): sqrt/cbrt/exp/log/log2/log10/pow/sin/cos/tan/asin/acos (eval.ax:
446-447), abs/min/max/clamp (:454), str_to_int (:423), read_file/write_file/system/getenv
(:914-915).

**The honest holes, ranked by everyday pain:**

| rank | hole | evidence / cite |
|------|------|-----------------|
| 1 | **Option/Result idiom** — fallible code today is the row (heavyweight for a lookup) or the tagged pair `[found, value]` (std/list:find — stringly-shaped, uncheckable) | no Option/Result anywhere; optres.ax/result.ax refuse (though at the typed-let wall first) |
| 2 | **dict is O(n)** — assoc list; the module header itself: "a real hash table (the GC-internal `ax_ht_*` machinery, exposed) is the follow-up bead" | lib/std/dict.ax:3-6 |
| 3 | **no time** — no clock, no timing, no sleep surface | absent from lib/std + builtins |
| 4 | **no rand** — std/quantum embeds a private seeded LCG; nothing user-facing | lib/std/quantum.ax (seed field) |
| 5 | **json not user-facing** — compiler/selfhost/json.ax exists (284 lines) but is not in lib/std | compiler/selfhost/json.ax |
| 6 | **no set** — membership rides O(n) `contains` | lib/std/list.ax |
| 7 | **no comparator sort / no sort_by** — `sort` is `<`-only, O(n²), non-numeric "unspecified" | lib/std/list.ax sort docs |
| 8 | **no fs beyond read_file/write_file** — no exists/list-dir/delete | eval.ax:914 |
| 9 | **no string format/printf** — interpolation + pad_start cover most; no width/precision on floats | lib/std/str.ax |

### 1.4 Tooling polish

| tool | verdict | verbatim evidence |
|------|---------|-------------------|
| REPL | **rough** — expressions and `fn` defs work and persist (`sq(9)` → 81); **`let x = 5` fails and leaks an INTERNAL SENTINEL**: `error: interpreter: unknown fn `@perr:9:expected expression, got '}'``; the follow-up `x * 2` then prints `error: interpreter: `x` is unbound here (a wrong-arity fn value leaves its extra params unbound — artex-j8g4; ..)` + **`$abort(-1, 0)`** — two internal artifacts shown for one typo | repl session, §probe log |
| ax doc | works; renders /// contracts cleanly — **but drops every type**: `fn map(xs, f)` (no param types, no return, no `[E]`, no `performs` row) — the signature IS the contract in this language and doc erases it | `ax doc lib/std/list.ax` |
| ax fmt | idempotent (pinned), collapses blank lines, fixes `->i64`→`-> i64` and `x     +     1`→`x + 1` — **but leaves `let x=1` unspaced and `fn   main( )` untouched**: normalization is per-construct, not uniform | messy.ax before/after diff |
| ax lsp | **diagnostics-only, by design** — the S4 capability JSON is exactly `positionEncoding` + `textDocumentSync` (lsp.ax:175); "textDocument/* family are silently ignored in S4 — S5 hooks" (lsp.ax:25). Hover/goto = filed artex-0tb.6 | lsp.ax:25,175,502-505 |
| CLI | **good** — real help text with per-command explanations; `ax: unknown command `frobnicate` — try: ax help`; `error: no such file: ..` | `scripts/ax`, bad-cmd, missing-file |
| build loop | **good** — warm `ax build` of a small file ≈ 0.12s (rt.o cache, ADR-0144); the ceiling is the filed artex-1fn5 (compiler-sized units at ~97% of the 16GB vmem cap), not the small loop | timed twice |

### 1.5 Error-message quality (16 failures graded)

Grading: **P** names the problem, **L** gives the location, **F** suggests the fix.

| # | trigger | code | P | L | F | note |
|---|---------|------|---|---|---|------|
| e1 | unclosed brace | AX0002 | ✓ | ✓ | – | points at the opening `{` (rustc-style, fine) |
| e2 | `let 3 = x` | AX0002 | ✗ | ✗ | – | "expected expression, got '}'" **at column 30** — the sin is the `3` at column 24 |
| e3 | unbound variable | AX0003 | ✓ | ✓ | – | no "did you mean" for close names |
| e4 | wrong arg count | AX0005 | ~ | ✓ | ✗ | "wrong argument count or types" — **which? expected N, got M is absent** |
| e5 | return mismatch | AX0006 | ✓ | ✓ | – | "returns Int, expected Str" — good |
| e6 | non-exhaustive match | AX0005 | ✗ | ~ | ✗ | "ill-typed match" — **missing variant unnamed; caret on the fn, not the match** |
| e7 | field on i64 | AX0005 | ✓ | ✓ | – | "no field `foo` on an i64" — good |
| e8 | unknown struct field | AX0005 | ✓ | ✓ | **✓** | `help: struct `P` has a field `x` — did you mean that?` — **the ONE fix-suggesting error; the bar the rest should meet** |
| e9 | `as Array[i64,3]` | AX0000 | ✓ | ✓ | ~ | names the v1 rule + the ADR — honest refusal |
| e10 | linear used twice | AX0013 | ✓ | ✓ | – | "linear `x` used more than once" — good |
| e11 | undeclared failure | AX0010 | ✓ | ✓ | ✗ | names `raise` + the row; the fix ("add to `performs` or wrap in try/handle") unsaid |
| e12 | unbound fn | AX0004 | ✓ | ✓ | – | "no module in this unit defines it" — good |
| e13 | native arith die | — | ✓ | **✗** | ✗ | bare headline, rc=0 — the documented 0148-L3 gap + exit posture |
| e14 | runtime OOB (i64) | AX0000 | – | – | – | never reaches the runtime probe — dies at the e9 cast wall first |
| e15 | refinement violated at call | — | **✗** | – | – | check ok AND verify ok — silent-pass (artex-ct6w) |
| e16 | duplicate fn | — | **✗** | – | – | check ok — silent last-wins (artex-0tb.2) |
| — | `0b1010` | AX0003 | **✗** | ✓ | ✗ | "unbound variable `b1010`" — misdiagnosis (no binary literals is the truth) |
| — | `for (i, x) in xs` | AX0019 | **✗** | ✓ | ✗ | loop-as-expression message for a tuple-pattern sin |
| — | `a < b < c` | — | **✗** | **✗** | **✗** | rc=139, zero bytes |

**Reading:** positions are solved (ADR-0111→0148 delivered); the polish bar the epic sets —
"every common error suggests its remedy" — is met by exactly one message (e8). Three probes
found silent-pass/crash squares (e15, e16, the segfaults), which outrank wording work.

### 1.6 Docs / tour

- **Stale, probe-caught:** docs/tour/05_numbers.ax:17 — "`%` is not an operator (compute a
  remainder with `n - (n / d) * d`)". It is: `7 % 3` checks ok and runs to 1 (modulo.ax).
  The tour's CI sweep keeps chapters *running*, not *claims about absences* true.
- **Unshipped-but-documented:** CONTEXT.md:119's row alias (§1.1g).
- **Ships-but-untaught** (no tour chapter, ranked by centrality): the **nursery**
  (`with n = Crib` — CONTEXT.md:205 calls it shipped surface; zero tour presence), the
  **distributed story** (std/net + std/proc + std/wire — a real TCP echo server ships in the
  stdlib and no doc teaches it), the **linalg pack** (vec/mat/t3 — check-time shape errors
  are a flagship and untaught), **verify beyond a taste** (ch07 shows `where`; the L1/Z3/
  kernel/model-checking ladder is ADR-only), **capabilities as values** (`with h = H`,
  sealing, grades — ch06 touches handlers only), **positioned deaths / the error contract**
  (ADR-0148 + CONTEXT.md:216 — user-facing behavior, undocumented for users), **ad/trace**,
  **quantum**, **repl/lsp/doc** themselves.
- **Missing doc kinds:** no language reference (the tour is the only prose; style-guide.md
  covers naming); no per-error explanations (`ax explain AXnnnn` = filed artex-a27q); no
  cheatsheet. docs/editors/neovim.md exists for the LSP.

---

## THE FORK SPACE

### F1 — the front-end crash family: patch the triggers, or gate on "no input segfaults"?

Three new triggers (chain/if-let/while-let) + filed artex-3lrk. Options: (a) fix the four
known shapes; (b) fix them AND add a fuzz/property gate (every byte-mangled tour file must
exit 0/1 with a diagnostic, never 139) to ax-test.sh.

**Recommendation: (b).** The shapes share a family (pattern/comparator positions) but the
class is "the recursive-descent parser trusts shape invariants it never checks". A gate is
cheap (the corpus exists — tour + examples + probes) and converts an open-ended bug class
into a pinned invariant. This is the campaign's first slice: **a parser must refuse, never
die** — it is the same doctrine the runtime's die-named work already signed, applied to the
compiler itself.

### F2 — structural equality: implement, refuse-named, or document identity?

Today `==` on enum/struct/list type-checks and compares CELL IDENTITY (§1.2a) — fresh
equal values answer false, silently. Options: (a) **implement structural equality** —
recursive value equality at both tiers for enum/struct/list/dict (cycle-safe or
depth-honest), `==` on closures/capabilities refused named; (b) **refuse at check** —
`==` on non-scalar types becomes a positioned AX error naming the rule, with `eq`-style
stdlib fns for opt-in walks; (c) **document identity** as the semantics (the cheapest
honest state — but it contradicts every peer's default and keeps the trap loaded).

**Recommendation: (a), with (b) as the immediate stopgap if (a)'s slice is large.** The
language already renders these values structurally (`print` walks them — one total renderer,
ADR-0128), so a structural `==` twin has precedent and a wording anchor. (c) alone leaves
the trap loaded (check-accepted + surprising). Cost honestly: an eval arm + an emitted
runtime walker + typeck's blessing — medium, both tiers, format-locked by pins like 0148's.
The interim refusal (b) is a small typeck slice and could ship in days.

### F3 — the binding forms: tuples + destructuring + typed let + if-let (the jv9 residue)

One campaign, four rungs sharing the parser's pattern machinery: (i) typed `let x: T = e`
(parse + typeck — smallest, unblocks stdlib signatures in docs); (ii) `let (a, b) = e` +
tuple values `(a, b)` (the anonymous product — decide the runtime carrier: a 2..n-slot cell
like the existing list, distinct tag for typeck); (iii) `if let` / `while let` (sugar over
match, AFTER F1 un-crashes the syntax space); (iv) `type` aliases (parse-time substitution;
also either ships CONTEXT.md's row alias or amends CONTEXT.md).

**Recommendation: ladder in that order.** (i) and (iv) are small and independent; (ii) is
the substantive design (it should also fix `for (i, x) in` — enumerate falls out of tuple
patterns + an indexed-iteration desugar); (iii) is cheap once patterns-in-condition parse.
This is walkthrough-fork-worthy: the tuple carrier and whether tuples get types
(`(i64, Str)`) or stay Dyn-pairs needs the owner.

### F4 — Option/Result: value-level types, or the row is the answer?

The thesis says errors live in the effect row (mult-0 labels). But everyday fallible lookups
(dict get, find, str_to_int on bad input) want a VALUE-level answer, and today's idiom is
the uncheckable tagged pair `[found, value]` (std/list:find). Options: (a) stdlib
`enum Option[T] { None, Some(T) }` / `Result[T, E]` — generic enums already work (§ jv9
table), so this is a LIBRARY, not a language change; (b) double down on the row (every
fallible fn `performs`); (c) both, documented as the two ends of one gradient (the row for
propagation, Option for data).

**Recommendation: (c), and it is nearly free.** Probe-backed: generic enums parse, check,
and match today (genenum.ax) — `Option` is ~10 lines of lib/std/option.ax plus stdlib
adoption (find/get_or grow Option-returning twins; the pair protocol deprecates). The
DESIGN question for the walkthrough is only the adoption story (rewrite std/list's find or
add find_opt) and whether `match` ergonomics (F3's if-let) land first.

### F5 — the std rounding wave

In everyday-pain order (§1.3): (1) Option/Result (=F4); (2) the O(1) dict — expose the
existing GC-internal `ax_ht_*` machinery per dict.ax's own header (a runtime + stdlib
slice); (3) std/time (clock_gettime rides the proven dlsym/call3 seam — the std/net
template, pure Artex); (4) std/rand (lift quantum's LCG, seeded, deterministic-by-default
in tests); (5) json into lib/std (the selfhost module exists — port/re-home + doc);
(6) sort_by with a comparator closure; (7) std/set over the new dict.

**Recommendation: wave-able, mostly pure lib, no walkthrough needed except dict (the
ax_ht_* exposure touches the runtime and both tiers).** Each item is a bead-sized slice
with tests; the seam patterns (dlsym/call3, module honesty headers) are established.

### F6 — the error-fix sweep (the polish bar)

The epic's bar: "every death named AND helpful." Findings: one fix-suggesting message in 16
(§1.5). The sweep: (i) exhaustiveness names the missing variants ("match on `C` is missing
`D` — add an arm or `_`"); (ii) arity errors say expected/got; (iii) AX0010 suggests the two
remedies; (iv) e2-class parse errors point at the offending token, not the line end;
(v) the 0b-literal misdiagnosis becomes "binary literals are not supported (hex: 0x..)";
(vi) the AX0019 tuple-pattern misdiagnosis routes to the real message; (vii) artex-a27q's
`ax explain AXnnnn` ships the long form. Plus the two silent-pass squares: artex-0tb.2
(duplicate defs — a small resolver check) and artex-ct6w (call-site refinement discharge —
NOT small; its own bead stands).

**Recommendation: (i)-(vi) are one wave of small typeck/parse message slices, each pinned
by a diag test; a27q rides it. ct6w stays its own campaign (it is semantics, not wording).**

### F7 — tooling: REPL lets, doc types, fmt uniformity, LSP hover

(i) REPL: make `let` a REPL statement (persist bindings the way fns persist) and NEVER show
`@perr:`/`$abort` sentinels — render through diag_render like everything else; (ii) ax doc:
print the declared signature (types + row) above the contract — the info is in the AST the
doc pass already walks; (iii) fmt: normalize `=`/`:=` spacing and fn-header spacing (still
zero-config — this is uniformity, not options); (iv) LSP hover/goto = artex-0tb.6, its own
ladder (needs a symbol index, not census work).

**Recommendation: (i) and (ii) are the highest polish-per-line in the whole census — the
REPL sentinel leak is the single most amateur-looking surface probed. (iii) small.
(iv) filed, sequenced after.**

### F8 — the docs wave

(i) Fix the two integrity items now (tour ch05 `%`; CONTEXT.md row alias — ship or amend);
(ii) new tour chapters in centrality order: 11-concurrency (nursery), 12-net/proc/wire (the
echo server + supervised worker — the material is the stdlib headers, already written),
13-linalg (vec/mat + a shape error caught at check), 14-verify (the ladder past `where`);
(iii) a reference manual seed — one page per construct, generated skeleton from the parser's
own grammar knowledge if cheap, hand-written if not.

**Recommendation: (i) immediately (docs-integrity is trust); (ii) as chapters land with
their features' polish waves (a chapter per campaign is the 0148 pattern); (iii) after F3
settles the binding forms (a reference written before tuples land re-rots).**

---

## THE LADDER (recommended)

Compiler-touching rungs run the full gate (`scripts/rebuild-native.sh` + `scripts/ax-test.sh`
+ re-bless); pure-lib and docs rungs do not perturb the seed.

1. **W0 — stop the bleeding (small, days):** F1's four crash shapes fixed + the no-segfault
   fuzz gate in ax-test.sh; F2's stopgap refusal for non-scalar `==` (or straight to F2a if
   sized small); the two docs-integrity fixes (F8i); the 0b/AX0019 misdiagnoses (F6 v-vi).
   *Everything here converts a silent-wrong or crash into a named refusal.*
2. **W1 — the binding forms (medium, the walkthrough fork):** F3's ladder — typed let →
   type aliases → tuples + destructuring (+ enumerate) → if-let/while-let. Owner signs the
   tuple carrier + typing question first.
3. **W2 — Option/Result + the error-fix sweep (small×many, wave-able):** F4c (the lib + the
   stdlib adoption story) and F6's seven message slices + a27q. Independent of W1 except
   if-let ergonomics; can interleave.
4. **W3 — std rounding (mostly pure lib):** F5's order — O(1) dict (the one runtime slice) →
   time → rand → json → sort_by → set.
5. **W4 — tooling polish:** F7i REPL lets + sentinel hygiene, F7ii doc signatures, F7iii fmt
   uniformity. Then artex-0tb.6 (hover/goto) as its own ladder.
6. **W5 — the docs wave:** F8ii chapters riding each landed wave; F8iii the reference after
   W1.
7. **Standing campaigns this census feeds but does not own:** structural equality's full
   implementation if W0 shipped the stopgap (F2a); artex-ct6w (call-site refinement);
   artex-ezm0/xsl7/hyyi/vtas/io5y (the runtime-correctness backlog — P1/P2 already);
   ADR-0148 L3 DWARF (positions for shared-runtime deaths, e13's row); artex-30d9/0znw
   (the concurrency and polymorphism epics — their own briefs).

**Walkthrough-fork-worthy (owner time needed):** the tuple carrier + typing (W1); the
structural-equality implement-vs-refuse choice and its cycle posture (F2); the Option
adoption story in the stdlib (F4). **Obvious (no walkthrough):** the crash fixes + fuzz
gate, every F6 message slice, the F5 pure-lib modules, the REPL/doc/fmt polish, the docs
fixes.

**File, don't build (v1):** user-defined operators; comparison-chaining semantics; variadic
fns; Unicode strings; named/default fn args (revisit after W1 — tuple patterns may change
the calculus); bitwise operators (no customer probed — wire.ax deliberately lives without
them; file a bead so the next bit-twiddling customer finds the decision).

---

## §-for-the-critic — what to fire at

1. **The segfaults are the bare front end — CONFIRMED, one shape.** Bare
   `compiler/target/native/axc check chain.ax` exits 139 (not a scripts/ax artifact).
   Re-fire iflet/whilelet on the bare binary too, and minimize each trigger (is `a < b <`
   alone enough? is it the pattern-in-condition or the second comparator?) — the minimal
   shapes decide whether F1 is one parser site or several.
2. **Identity equality — CONFIRMED native, unprobed interp.** eqident.ax proves same-cell
   → 1 natively; the interp twin must agree (a tier divergence here would be its own bug).
   Also probe `==` on two structurally-equal STRINGS built at runtime (concat) — str
   printed 1, but that may be interning; if runtime-built equal strings answer false the
   scalar/non-scalar boundary in §1.2a is drawn wrong.
3. **The jv9 "landed" verdicts are one-probe-deep.** genstruct/genenum are toys; the critic
   should fire a generic enum with TWO type params and a bounded generic fn at the same
   time. If either refuses, the jv9 table's "LANDED" weakens and W1 grows a generics rung.
4. **The visibility "enforcement LIVE" claim contradicts the epic text.** I probed selector
   import + qualified access (both AX0007). The epic says "the unwired visibility system".
   Read what visibility.ax's LINT half does beyond resolve's checks (resolve.ax:4 calls the
   lint "a distinct pass" — there may be an unwired body-reference half I did not probe;
   artex-p6my's bare-use rule also probed opposite to its filing — re-probe with a module
   dialect unit, mine may have hit the flat fallback).
5. **The std-holes ranking is judgment, not measurement.** Option/Result at #1 and O(n)
   dict at #2 are argued from peer baselines. If the owner's next customers are the DL/
   distributed campaigns (trace/net beads), time and rand may outrank Option. The ladder
   survives reordering; the walkthrough should re-rank.
6. **e14 never reached the runtime.** The i64-array OOB probe died at the cast wall, so the
   census has no fresh evidence on i64-array runtime OOB positioning (the 0148 suite covers
   arrf_oob for f32 — confirm the i64 path shares it or note the hole).
7. **REPL/doc/fmt probes were single-session.** The `@perr:` leak and the doc signature
   drop are one-file observations; confirm doc on a module with typed/graded signatures
   (lib/std/vec.ax) drops those too before sizing F7ii.
8. **The fuzz-gate cost is asserted cheap, unmeasured.** A byte-mangling sweep over the
   corpus × ~0.1s/check is minutes of CI, but the corpus size × mutation count needs one
   real measurement before W0 signs it into ax-test.sh.

**Probes to re-fire or extend:** the minimal segfault triggers (1); interp-tier identity
equality + runtime-built string equality (2); the two-param bounded generic (3); the
module-dialect bare-use (4); `ax doc lib/std/vec.ax` (7); the fuzz sweep timing (8).

---

## CRITIQUE FOLD (2026-08-30, the adversarial critic — probes re-fired + widened in /tmp/cc-critic/; THE FOLD BINDS)

Everything survived except one root characterization; three load-bearing corrections:

1. **THE CRASH ROOT RE-CHARACTERIZED (F1/W0).** Not a comparator/pattern family:
   **unguarded `get(toks, i)` reads** — the recursive-descent parser over-advances
   past a malformed shape and segfaults ONLY when the over-read runs off the token
   array near EOF (the same body crashes as the last fn, errors cleanly with trailing
   tokens — mechanism proven). Sites: parse_block (parse.ax:94 — no `{` check),
   parse_if (:1123 — parse_else called UNCONDITIONALLY), the decl parsers (truncated
   fn/enum/struct slip the bracket precheck). **The headline trigger is plain
   `if`-without-`else`** — everyday guard code — plus else-if-no-terminal,
   if-then-more-code, and truncated decls: ≥11 shapes (the census's 3 were the tip).
   Chained comparison crashes only in condition position; `let` is not a keyword
   (if-let crashes via the `=` desync + no-else, not a pattern path). Deep nesting
   does NOT overflow — OOB reads, not recursion. The W0 fix is BOTH the fuzz gate
   (sub-10ms per check — thousands of mutations in seconds) AND a few targeted
   bounds/`{`/optional-else guards that kill most of the surface cheaply.
2. **THE EQUALITY STATE IS WORSE: TIER-INCONSISTENT identity (new bug).** Native
   ax_eq (rt.ax:62) is cell-identity (aliased list/enum == → 1); interp av_eq
   (eval.ax:274) returns CONSTANT 0 for all compound tags — `let c=a; a==c` is
   1 native / 0 interp. Strings genuinely by-content both tiers (runtime-built
   concat equal — the scalar boundary is drawn correctly). Structural == would
   break NOTHING in-tree (swept: no test compares non-scalar cells; cse_tests
   asserts len(a)==2, not cell-eq). F2's argument sharpens: the current state is
   indefensible on two axes, and the fix is de-risked.
3. **VISIBILITY IS STRONGER THAN THE BRIEF CLAIMS**: enum-TYPE and enum-CTOR
   visibility both enforce (AX0007, both directions, both tiers — the seal probe's
   "enum visibility deferred" was stale); indirect reach through a pub fn correctly
   allowed.

Confirmed as-written: both silent-pass squares (0tb.2 duplicate defs; ct6w's
refinement-violating call passing check AND verify — "proved 0 refinements", green);
the error-quality grading (fair, positions present, e8 the lone fix-suggester);
dict O(n) (self-documented); the REPL's two sentinels per `let`; ax doc dropping
every signature; tour ch05's stale `%`; W1's Option/Result nearly-free CONFIRMED
end-to-end both tiers including two-param generics. **W0–W5 ordering survives.**

---

## DECIDED (owner walkthrough, 2026-08-30 — ADR-0149)

Tuples = A REAL TUPLE TYPE (first-class, Ty-level). Option/Result = ADOPT + MIGRATE
std. Equality = INTERIM COMPOUND-== REFUSAL in W0 (breaks nothing, kills the tier
divergence) + a DEDICATED DESIGN SESSION for structural semantics AND user
overloading (the owner flagged the protocol question). Both ladders signed
(W0→W5 here; the frontier in ADR-0150), interleaved by the lane discipline.
