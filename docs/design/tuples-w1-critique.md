<!-- Adversarial critique of docs/design/tuples-w1-options.md (bead artex-msvc.2).
     Job: break the brief. Each finding is CONFIRMED (verbatim probe / file:line) or
     PLAUSIBLE (with what would confirm). Signature is owner-locked and NOT attacked;
     this attacks the brief's DESIGN and COST claims within that signature. -->

# W1b tuple brief — adversarial critique

## 0. Provenance caveat (READ FIRST)

The working tree went **dirty mid-critique**: the parallel W1a slice began writing
`eval.ax`, `llvm.ax`, `parse.ax`, `typeck.ax` between my first and second probe batches.

```
$ git status --short
 M compiler/selfhost/eval.ax
 M compiler/selfhost/llvm.ax
 M compiler/selfhost/parse.ax
 M compiler/selfhost/typeck.ax
?? docs/design/tuples-w1-options.md
```

Consequence: **the brief's line citations are already drifting** (e.g. `param_type_at`
moved 4741→4792 and its `"fn"` line 4744→4794 during my session). Behavioural probes
below (lexer, `ax check` output) are stable regardless; code-read findings are pinned to
`git show HEAD:` where it mattered and flagged if read from the mid-slice tree. This drift
is itself a finding: **F5 / F11 — the disambiguation edit lands in the exact four files
W1a is rewriting right now.**

---

## 1. Findings, ranked by severity

### F1 — [HIGH, CONFIRMED] Nested positional access `t.0.1` is broken at the LEXER, and Fork b cannot fix it

The brief's Fork b proves `t.0` parses and recommends "add an `is_int_tok` branch after
`.`" (a **parser** edit). But the natural nested-tuple projection `t.0.1` never reaches
the parser as two field accesses — the lexer eats `0.1` as one float token:

```
$ scripts/ax check /tmp/tup/p1.ax   # body: x.0.1
error[AX0005]: type error in `main`: no field `at:0.1` on an i64
```

`at:0.1` is `name_of("float:0.1")` (`substr(t,3)` off a `float:`-prefixed token,
ast.ax:923). So `x.0.1` lexed as `x` `.` `float:0.1`. Parenthesising forces re-tokenisation
and works:

```
$ scripts/ax check /tmp/tup/p4.ax   # body: (x.0).1  →  fails on x.0 (the .0, as expected), NOT on a float
error[AX0005]: ... no field `:0` on an i64
```

The brief's §3.1 probe table only tested single `x.0`. **`((a,b),c)` and every
tuple-in-tuple reach `t.0.1`.** Fork b's parser branch does not touch the lexer; nested
`.N.M` needs either lexer surgery (don't float-merge a digit run that follows `.<int>.`)
or a documented "use `(t.0).1`" restriction. As written Fork b silently ships a hole.

### F2 — [HIGH, CONFIRMED] The literal-node choice contradicts the cost thesis; a new `ATuple` node hits both JIT classifiers

§3.2's edit table proposes **"new `ATuple(Dyn)` in `AE`"** for the `(a,b)` literal. But
§5.1 / Fork d / Fork f's entire "runtime is free — reuse the ctor path" thesis assumes the
literal is an `ACtor`. These are mutually exclusive, and the brief never resolves it.

A new `AE` variant forces a new arm in **every exhaustive, wildcard-free `AE` match**. The
two JIT classifiers are exactly such — confirmed no `_ =>` at HEAD:

```
$ git show HEAD:compiler/selfhost/eval.ax | awk 'NR>=1058 && NR<=1160 && /_ =>/'
(blank — js_expr and jsl_nostr enumerate all 12 AE variants, no wildcard)
```

`js_expr` (eval.ax:1058) and `jsl_nostr` (eval.ax:1123) both end their match with
`APerform(...) => ...` and no catch-all; the same holds for `eval`, `emit_ll`, `ug_walk`,
grade's walkers, and `verify`. A new `ATuple` node therefore adds arms across
eval/llvm/ugrade/grade/verify **plus** the JIT gate — a cost the brief's "medium,
front-loaded on the parser" estimate never counts. The thesis-consistent choice is to
**desugar the literal to `ACtor("$tuple$N", args)` in the parser** (exactly as Fork e
desugars `let`-destructure), adding **zero** `AE` nodes. The brief must pick that and delete
the `ATuple`-node row; as written §3.2 and §5 disagree on the single most cost-driving
decision in the slice.

### F3 — [HIGH, CONFIRMED] "Each Ty match is checker-flagged — a work-list, not a hidden risk" is FALSE

The brief measures "34 arms end in `TyErr =>`" and concludes the exhaustiveness checker
enumerates the whole work-list. Confirmed count:

```
$ grep -c "TyErr =>" compiler/selfhost/typeck.ax   → 34
$ grep -c "_ =>"      compiler/selfhost/typeck.ax   → 41
```

The 41 **wildcard** arms are the problem. A `match` over a `Ty` scrutinee that ends in
`_ =>` is **invisible to the exhaustiveness checker** — `TyTuple` silently takes the
wildcard branch, no flag. Wildcard matches over a `Ty` value today include:

- `is_fnum` typeck.ax:286 `match t { TyF32=>true, TyF64=>true, _ => false }`
- `fjoin` typeck.ax:293 (arithmetic float join)
- `eq_ret_ok` typeck.ax:972 `match t { TyInt => true, _ => false }`
- arith fallthroughs typeck.ax:894, :933; coercion :1032; dim check :1305

Several are correct-by-luck for a tuple (it is a compound, not int/str/float/array). But
**the owner is told the compiler produces the complete edit list; it does not.** A manual
audit of every wildcard `Ty`-match is mandatory and uncounted in the estimate. The honest
cost is "34 checker-flagged **plus** a hand audit of ~7+ wildcard `Ty`-matches."

### F4 — [MED-HIGH, CONFIRMED (code path)] Comparing tuples with an eq-overriding COMPONENT dies named — both tiers, unmentioned

Fork d's only equality caveat is "as long as the name isn't `$buf` and no `@eqinst` is
registered" — guarding the **tuple's own** name. But structural `==` recurses into fields,
and the ADR-0151 DISPATCH LAW fires on the **components**:

- native: `ax_eq_ctor` (rt.ax) → `ax_eqc_go` recurses field-wise → `ax_eqd` → `ax_eq_ctor`,
  which first checks `if ax_eq_ovr(load64(a,8)) { ax_eq_over_die() }`.
- interp: `av_seq` (eval.ax) → `av_seq_fields` → `av_seq`, which checks
  `else if has(ft, "@eqinst:${t}") || has(ft, "@eqinst:${u}") { av_eq_over_die(...) }`.

So `(m1, x) == (m2, y)` where the component type overrides `==` (a declared `eq` instance,
e.g. the ADR-0151 mod-10 type): the tuple name `$tuple$N` passes the top-level guard, then
the recursion into field 0 reaches the component's `@eqinst` and **dies named**. Tuples
containing eq-overriding values are therefore **un-comparable at runtime** — a named death,
not element-wise use of the override. This may be the *correct* dispatch-law outcome, but it
is an **owner decision the brief never surfaces**: it means `==` is partial over tuples in a
way that depends on component types.
Verdict CONFIRMED by both walkers' code; would upgrade to probe-confirmed by building an
`eq` instance `E` and running `(E(1), 0) == (E(1), 0)` on both tiers (expect the named
override-die, not `true`).

### F5 — [MED, CONFIRMED] There are (at least) TWO divergent `(`-type readers; the brief maps one

§3.3 names only `param_type_at` and its `(`→`"fn"` reading as THE hazard. But return types
take a **different** path and behave differently:

```
$ scripts/ax check /tmp/tup/p5.ax   # fn f() -> (i64, Str) { 5 }
ok
```

`ret_type_name` (parse.ax:4701) routes to `type_name_at`, whose arms match only
`Array`/`Vec`/`Field`/`id[`/`int` — a `(`-leading token falls through to
`else { name_of(get(toks,h)) }` = `name_of("punct:(")` = **`"ct:("`**, an unknown name that
`ty_of_name` degrades to `TyAny`. So return `(i64,Str)` checks OK as *garbage/TyAny*, NOT via
`"fn"`. Param position maps to `"fn"`; return position maps to `"ct:("`. Additional
`(`-type consumers the brief omits: generic type-args (`targs_at`/`type_name_at` on
`Name[(i64,Str)]`) and — landing now — the W1a `type F = (i64) -> i64` alias reader. **Every
type-reader entry needs the `->`-lookahead disambiguation, and they are already
inconsistent.** The brief's "the disambiguator is `param_type_at`" understates the surface.

### F6 — [MED, CONFIRMED] `elaborate_fields` is INERT for tuples; the Fork-b citation doesn't support the claim

Fork b: "`elaborate_fields` already rewrites named struct fields to numeric-string indices —
the exact representation a tuple `.N` wants." But `elab_defs` (parse.ax) only rewrites
`AField` on params whose declared type resolves to a **known struct** via
`struct_param_env` (needs an `@s:<name>` table row). A `$tuple$N` value has **no struct
table entry**, so `elaborate_fields` never touches tuple field reads. The genuinely
load-bearing mechanism is: the parser must emit the field name as a **decimal string**
(`"0"`, not today's `:0`), which native `ll_field` reads via `str_to_int(f)`
(llvm.ax `AField(b,f) => ll_field(..., str_to_int(f), ...)`). The elaboration pass is a red
herring for tuples — not a blocker, but the cited evidence is wrong and inflates the
"nearly free" claim.

### F7 — [MED, CONFIRMED] OOB `.N` is a SILENT 0 (not a crash, not a named error) when arity is statically unknown

Fork f requires "positional OOB (`t.9` on a 2-tuple) must be a **named** error, not a crash."
Two corrections from measurement:

- **No crash exists to prevent.** `ax_field` is already bounds-guarded (rt.ax:769):
  `if i < 0 { 0 } else if i < tag(load64(h,16)) { load64(...) } else { 0 }`. OOB returns 0.
- **The real failure is a silent 0.** The named-error requirement is only reachable when the
  checker knows the tuple's arity (a `TyTuple` with statically-known length). On the gradual
  `Dyn` path (a tuple flowing through `Dyn`, which the whole HOF stdlib produces) the checker
  has no arity, cannot bounds-check, and native `t.9` returns 0 — the c14 silent-zero class
  the codebase has repeatedly fought. Fork f's guarantee is **unachievable for gradually-typed
  tuples**; the brief should state OOB-on-`Dyn`-tuple is silent-0, and only statically-typed
  tuple indices get the named error.

Related: the interp `do_field` (eval.ax) has no numeric path today —
`struct_field_idx(ftable,"$tuple$N",":0")` finds no `@s:` row and returns **0 for every
index** (`field_idx` default). Until the numeric path lands, `t.0` and `t.1` both read
field 0 in the interp — a silent tier hazard the brief flags at Fork f but under-weights.

### F8 — [LOW, CONFIRMED-SAFE] Forgeable-ctor is DEFEATED — the brief's reserved-name convention holds

Attempting to forge the reserved name from source is rejected at the lexer:

```
$ scripts/ax check /tmp/tup/p9.ax   # enum E { $tuple$2(i64, i64) }
error[AX0001]: unexpected character '$'
```

`$` is not a legal identifier character, so user code can never declare a `$tuple$N` ctor,
register an `@eqinst` on it, or match it by name. The reserved-sigil convention (§2.3) is
genuinely unforgeable — a rare case where the brief's safety claim is **stronger** than it
argued. (Corollary: a tuple can never itself be an eq-overriding type — the DISPATCH LAW
only bites via components, F4.)

### F9 — [LOW, CONFIRMED] `print` on a tag-4 value emits `name(a, b)`; the `$tuple$N` renderer leak is real

```
$ scripts/ax run /tmp/tup/p10.ax   # print(A(1,2))
A(1, 2)
```

Without the name-suppression arm the brief flags, a tuple prints `$tuple$2(1, 2)`. The brief
acknowledges this (one renderer arm). Confirmed as the single genuine value-model edit.

### F10 — [LOW, PLAUSIBLE] `PTuple` vs `PCtor` — §3.2 and Fork e give opposite recommendations

§3.2's table says "new `PTuple(Dyn)` in `APat`"; Fork e recommends "reuse `PCtor` with the
reserved tuple tag ... no new eval/emit arm." A new `PTuple` forces arms in `ll_bind`
(llvm.ax), `match_pat`, and the match-exhaustiveness machinery; `PCtor`-reuse forces none.
The brief should commit to `PCtor`-reuse (consistent with F2's ctor-desugar) and strike the
`PTuple` row. Would confirm by counting `APat` match sites once the direction is chosen.

---

## 2. The fold — what the brief's recommendations should CHANGE

1. **Kill the `ATuple`/`PTuple` new-node proposal (§3.2 table).** Desugar the `(a,b)`
   literal to `ACtor("$tuple$N", args)` and tuple patterns to `PCtor` at parse time — this
   is what makes Fork d/f's "runtime is free" thesis actually true and keeps the two
   wildcard-free JIT classifiers (and eval/llvm/ugrade/grade/verify) untouched. As written
   the brief's cost estimate is internally inconsistent (F2, F10).
2. **Re-price Fork c honestly:** "34 checker-flagged **+ a manual audit of the ~41 wildcard
   arms** (subset over `Ty`)." Drop the "not a hidden risk" language — the wildcards are
   exactly the hidden risk (F3).
3. **Add a nested-access decision to Fork b:** `t.0.1` is lexer-broken; either fix the
   lexer's float-merge after `.<int>.` or document `(t.0).1`. Don't ship Fork b claiming
   `.N` is "nearly free" without this (F1).
4. **Widen §3.3 to every type-reader entry** (param → `"fn"`, return → `type_name_at`
   garbage, generic-args, W1a `type` alias) and note they behave inconsistently today; the
   `->`-lookahead must be applied uniformly, and the edit collides with the four files W1a is
   rewriting right now (F5, provenance caveat).
5. **Surface the component-override equality death (F4) as a walkthrough fork**, not a
   silent inheritance — `(x,y) == (a,b)` is a named runtime death whenever a component
   overrides `==`. Owner must sign that this is the intended partiality.
6. **Correct Fork f:** OOB `.N` is already crash-safe (bounds-guarded `ax_field`); the real
   requirement is that OOB be a *named error* only where arity is static, and a documented
   *silent 0* on the gradual `Dyn`-tuple path. Strike the `elaborate_fields` citation from
   Fork b — it is inert for tuples (F6, F7).
