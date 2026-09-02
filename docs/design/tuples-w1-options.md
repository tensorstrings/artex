<!-- W1b design brief — REAL TUPLES (bead artex-msvc.2, ADR-0149 decision 1).
     Survey + options for an owner walkthrough. NOT an implementation. The signed
     signature (owner-decided, not re-litigated here): first-class fixed-arity products
     at the Ty level — (i64, Str)-style per-position types, let (a, b) = destructuring,
     positional access; NOT struct sugar, NOT list-backed. This brief designs the
     syntax/Ty/emit shape WITHIN that signature and presents the genuine forks.
     Every mechanism claim is cited file:line; every "does X parse today" is probed and
     the verbatim output recorded. -->

# W1b — Real tuples: the survey and the forks

## 0. TL;DR for the walkthrough

The signature is settled (real Ty-level products). The survey found the substrate is
**far friendlier than the census feared**, which materially lowers the cost estimate:

- **The runtime is free.** A tuple can reuse the existing tag-4 constructor cell with a
  reserved name; it then inherits GC marking, ADR-0151 structural `==`, `match`-spine
  binding, and (almost) the `print` renderer with **zero** edits to the value model, the
  collector, or the equality protocol.
- **`.0` positional access is nearly free.** `t.0` already *parses* (into a field access
  with a mangled name), the native backend's field load is *already positional*, and the
  `elaborate_fields` pass already rewrites named fields to numeric-string indices. The
  only genuine gap is the interpreter's field reader (name-only today).
- **The grade layer is untouched.** `grade.ax`/`ugrade.ax` never inspect the `Ty`
  representation, so tuples add nothing there.

The real work is concentrated in three mechanical places: the parser (a comma-collector +
a `PTuple` + a `let`-destructure desugar), the typechecker's `Ty` enum (one variant, then
~34 checker-flagged exhaustive-match edits), and **one genuine design hazard** —
`(i64, Str)` (tuple type) collides head-on with `(Dyn) -> Dyn` (function type), which
`std/list.ax` uses pervasively. The disambiguator is the `->` after the `)`.

The five walkthrough forks and their recommended defaults are in §5.

---

## 1. The Ty layer today

### 1.1 Types are strings at the edges, a structured enum in the checker

At the **parse/ftable boundary** a type is a canonical **string** — `"i64"`, `"Str"`,
`"Array:f32:N"`, `"Option[Pair[i64,Str]]"` — read from tokens by name-scanners, never
parsed into an AST (`type_name_at` parse.ax:4811; the applied-generic form is captured as
bracketed text `"Head[arg,..]"` at parse.ax:4821-4822). A param whose declared type-span
is skipped, not structured (`skip_type` parse.ax:5092, balances `(`/`[` as brackets).

Inside **`typeck.ax`** those strings are converted to a structured enum before any
reasoning:

- `enum Ty { TyInt, TyStr, TyEnum(Str), TyArray(Str, Str), TyAny, TyErr, TyF32, TyApp(Str, Dyn), TyF64 }` — **typeck.ax:62**.
- `ty_of_name` (typeck.ax:121) is the string→Ty boundary; unknown names degrade to `TyAny`
  (the gradual pole). `Bool` collapses to `TyInt` (typeck.ax:124) — there is no boolean type.
- Generics/applied types are `TyApp(head, args)` where `args` is a **list of `Ty`**
  (built in `ty_parse_b`, typeck.ax:166-174; type-param headers stored under `@tp:<Name>`,
  typeck.ax:75).

### 1.2 The machinery a tuple would reuse or extend

- **Compat / unify are already pointwise over `TyApp` args** — `ty_compat` (typeck.ax:330)
  and `unify` (typeck.ax:351) recurse element-by-element via `ty_app_compat`/`unify_args`.
  This is the exact seam a tuple needs.
- **Two renderers:** `ty_render` (typeck.ax:247, canonical round-trip) and `ty_name`
  (typeck.ax:2507, the human diagnostic form).
- **The compound classifier** `ty_is_compound` (typeck.ax:277) already groups the
  non-scalar types — a tuple joins this set.
- **Every `Ty`-facing predicate is a total `match` over all nine variants** (`ty_compat`,
  `unify`, `ty_render`, `ty_name`, `is_int`, `not_err`, …). Adding a `TyTuple` variant
  forces edits at **~34 exhaustive match sites** (measured: 34 arms end in `TyErr =>` in
  typeck.ax). This is mechanical: the compiler's own exhaustiveness checker flags each one
  — it is a work-list, not a hidden risk.

### 1.3 The grade layer does not see types

`grade.ax` reads only param names (slot 0), body (slot 1), and grade intervals (slot 6)
— its domain is the counted-use interval algebra (`grade_ok` grade.ax:245). `ugrade.ax`
walks the AST for effect rows / defect / refinement sites and reads only `@`-prefixed
effect keys (`ug_walk` ugrade.ax:302). Neither constructs, inspects, or renders `Ty`.
**Tuples require no changes to either.**

---

## 2. The value model today

### 2.1 Cell shapes and the tag layout

Heap cells are tagged-i64; the tag is the first word (`untag(N)`). The tag list (rt.ax:15,
583-585): `1`=Str, `2`=List, `3`=Map, `4`=Enum/data/ctor, `5`=Closure, `6`=Float. There is
**no named tag-constant table** — tags are inline integer literals used at `untag(N)`
construction and `tag(load64(cell,0))` dispatch. A new tag would just be the next integer.

A **constructor/data value** (tag 4) is `ax_ctor(name, arity, f0, f1, f2)` (rt.ax:745):
layout `{ tag@0; name(Str handle)@8; arity(raw)@16; f0@24, f1@32, … }`, variable-sized
(`max(arity,3)` slots; fields 3+ filled by `ax_ctor_set`, rt.ax:757). Field read is
`ax_field(cell, idx*2+1)` (rt.ax:769).

In the **interpreter**, the same value is `AVData(tag: Str, fields: Dyn-list)`
(ast.ax:43-53; built by `eval_ctor` eval.ax:190). There is no separate tuple value kind.

### 2.2 What a tag-4 tuple inherits for free

- **GC marking** — `ax_gc_mark_cell`'s Enum arm walks the name + field slots
  (rt.ax:1339); the conservative classifier `ax_gci_pin` routes tags 1–5 to a precise walk
  (gc.ax:236). A tag-4 tuple is walked correctly with no edit. *(A new tag 7 would fall
  through the `else` and be scanned as an opaque buffer — its children could be collected;
  it would need edits to both arms.)*
- **Structural `==` (ADR-0151)** — the depth-carrying walker `ax_eqd` (rt.ax:72) routes
  tag-4 to `ax_eq_ctor` (rt.ax:124): same name + same arity + recursive field compare. The
  interpreter twin `av_eq_g` (eval.ax:282) does the same on `AVData` (eval.ax:288-296).
  A tag-4 tuple inherits structural equality **provided** its name is not `$buf`
  (refused, rt.ax:127) and it registers no `@eqinst` override (eval.ax:295). Both are easy
  to satisfy. *(A new tag 7 would hit the closure-refusal branch of the `ax_eqd` chain and
  die.)*
- **`match`-spine binding** — `match_data` (eval.ax:966) tests tag+arity then binds fields
  positionally; native `ll_match`/`ax_is_variant` (llvm.ax:1494/1571) does the same. A
  tuple pattern reusing the ctor spine binds for free.
- **The structural renderer (ADR-0128)** — `ax_rd_enum` (rt.ax:978) already emits
  `name(a, b)`; `ax_render` dispatches tag-4 there (rt.ax:1004). A tuple wants `(a, b)`
  with **no leading name** — the one renderer tweak needed (suppress the name, or a
  dedicated tuple arm reusing `ax_rd_items`).

### 2.3 The reserved-name convention

Special tag-4 cells are distinguished by their **name string**, not a separate tag. The
documented example is `$buf` (rt.ax:117-118, 127 — packed bytes refused from `==`). A
tuple would follow this convention with a reserved name (e.g. `$tuple$2`, or an empty
name + arity). Names starting with `$` are the reserved-sigil convention.

### 2.4 The JIT cliff (note, do not solve)

The JIT classifier `js_expr` (eval.ax:1058) returns `false` for `ACtor` (1078), `AMatch`
(1079), and `AField` (1081). Because a tuple is an `ACtor` with `.N` field reads and
`match` destructuring, **any hot loop that builds, projects, or matches a tuple stays on
the interpreter tier and is never JIT-compiled.** This is inherited from the ctor path and
is out of scope for W1b — noted so the owner knows tuples in inner loops carry the interp
cost until the JIT learns ctors.

---

## 3. The parser surface

### 3.1 Probed behavior today (verbatim `scripts/ax check` output)

| input | result |
|---|---|
| `let t = (1, 2)` | `error[AX0002]: expected expression, got ')'` at `2:16` (the `)`) |
| `let t = (1 + 2)` | `ok` — parenthesized grouping works |
| `let (a, b) = e` | `error[AX0002]: expected expression, got ')'` |
| `let t = ()` | `error[AX0002]: expected expression, got ')'` |
| `fn f(x: (i64, Str)) -> i64` | **`ok`** — read as a function type (`"fn"`), contents ignored |
| `fn f(x: (i64, Zzz, Str))` | **`ok`** — the bogus type `Zzz` is *not* validated |
| `x.0` (on an i64) | `error[AX0005]: ... no field ` `` `:0` `` ` on an i64` — **`.0` parses**, name mangled to `:0` |
| `x.foo` | `error[AX0005]: ... no field `foo` on an i64` |

Two of these are load-bearing surprises:

1. **`(i64, Str)` in type position silently checks OK today** because `param_type_at`
   maps any `(`-leading type to the string `"fn"` (parse.ax:4743) and `skip_type` balances
   the parens without validating contents. Landing real tuple types **changes the meaning**
   of `(...)`-shaped param types — see the hazard in §3.3.
2. **`t.0` already parses** as `AField(base, ":0")` (the `:0` is `name_of("int:0")`,
   ast.ax:923 stripping a 3-char prefix off a 4-char `int:` token). The parse path is
   there; only the field-name extraction is wrong for the numeric case.

### 3.2 Where each surface hooks in

| feature | edit site | AST |
|---|---|---|
| `(a, b)` expr literal | `parse_factor` paren arm, parse.ax:838-839 (parses one expr, blindly consumes `j` as `)`) | new `ATuple(Dyn)` in `AE` (ast.ax:10-40) |
| `(i64, Str)` type | `param_type_at` parse.ax:4741 (disambiguate from `"fn"`), `type_name_at` :4811, `skip_type` :5092 | none (string-encoded) |
| `(a, b)` pattern | `parse_pat_primary` parse.ax:1149-1160 (no `(` arm; mirror `parse_subpats` :1162) | new `PTuple(Dyn)` in `APat` (ast.ax:55) |
| `let (a, b) = e` | `parse_stmts` let arm, parse.ax:140-153 (LHS is a single ident only) | reuse via desugar to nested `ALet` |
| `fn f((a, b))` | `parse_params` parse.ax:4714-4732 (name-only; ripples through the `PR` names list) | ripples widely |
| `t.0` | `parse_postfix_tail` parse.ax:759-766 (add an `is_int_tok` branch after `.`) | reuses `AField(AE, Str)` numeric-string convention |

Relevant AST: `AE` (ast.ax:10-40, incl. `ACtor` :29, `AField` :32, `AMatch` :30,
`ALet(Str,AE,AE)` :26); `APat { PWild, PVar, PCtor, PInt, POr }` (ast.ax:55); `AV` with
`AVData(Str, Dyn)` (ast.ax:43-53). Note the codebase prefixes nodes with `A` (there is no
`ETuple`/`EField`).

### 3.3 The one genuine hazard: tuple type vs function type

`(i64, Str)` (a tuple type) is lexically indistinguishable, up to the closing `)`, from
`(Dyn) -> Dyn` (a function type). And function-type params are **not hypothetical** — they
are pervasive in the shipped stdlib:

```
lib/std/list.ax:18  pub fn map[E](xs: Dyn, f: (Dyn) -> Dyn performs E) -> Dyn performs E
lib/std/list.ax:38  pub fn fold[E](xs: Dyn, init: Dyn, f: (Dyn, Dyn) -> Dyn performs E) -> ...
```
(also `filter`, `each`, `find`, `any`, `all`, `flat_map`, …). The `(`→`"fn"` reading in
`param_type_at` feeds `param_frow_at` (parse.ax:5109), which scans the row variable `E` for
row-polymorphism (ADR-0117). **This machinery must keep working.** The disambiguator is
mechanical and unambiguous: after the matching `)`, a `->` means function type; anything
else means tuple type. The type reader (`param_type_at`, `skip_type`, `type_name_at`) must
look past `tn_end`/`skip_type`'s close-paren for `->` before classifying. This is the
highest-attention edit in the slice.

### 3.4 The typed-let interaction (W1a)

Typed `let x: T =` (the parallel W1a slice) lands at the *same* three tokens as a
destructuring LHS — `parse_stmts` currently hard-assumes `let NAME =` (parse.ax:149-151)
and only inspects `i+2 == :` for the `:=` "binds once" error (parse.ax:144). Both features
mutate the same LHS lookahead. **Coordinate the LHS dispatch there**; W1b should not
assume the shape of W1a's branch, only that the `let`-arm becomes a small dispatcher.

---

## 4. The forks

### Fork a — Surface syntax

- **Literals** `(a, b)`, **types** `(i64, Str)`: signed, uncontroversial.
- **1-tuples.** `(e)` must stay grouping (it works today, parse.ax:838, and is relied on).
  Options: (i) **no 1-tuple** — `(e)` is always grouping (Python/Rust-ish only via a
  trailing comma; here: just no 1-tuple); (ii) `(e,)` trailing-comma 1-tuple. 1-tuples are
  near-useless and the `(e,)` form adds collector complexity.
  → **Recommend (i): no 1-tuple. Tuples are arity ≥ 2; `(e)` is grouping.**
- **Unit `()`.** Today `()` is a parse error as a value, but `()` already appears in
  *type* position inside function types (`() -> T`, parse.ax:5090). Adopting `()` as a
  value/type would collide with that and is orthogonal to products.
  → **Recommend: defer `()` unit out of W1b** (tuples are arity ≥ 2).
- **Trailing commas** `(a, b,)`: low cost (the collector already tolerates a trailing
  separator in `parse_arglist`, parse.ax:771). → **Recommend: allow.**

### Fork b — Positional access `.0`

- Options: (i) `.0` only; (ii) pattern-only; (iii) **both**.
- Cost is much lower than it looks: `.0` **already parses** (§3.1); the native field load
  is **already positional** (`ll_field` → `ax_field(v, idx*2+1)`, llvm.ax:1394-1400,
  `str_to_int(f)` at :3815); and `elaborate_fields` (parse.ax:2894) already rewrites named
  struct fields to **numeric-string** indices — the exact representation a tuple `.N`
  wants. The genuine gaps are two small ones: (1) the parser must read the int token after
  `.` (parse.ax:760, add `is_int_tok`) instead of mangling it to `:0`; (2) the interpreter
  field reader `do_field` resolves by name via the `@s:` table (eval.ax:210-233) and has
  **no numeric path** — it needs a numeric-index shortcut (native needs none).
- → **Recommend (iii): both.** `.0` is nearly free and is the ergonomic default users
  expect; patterns are the destructuring form. Ship them together.

### Fork c — The Ty representation

- Options: (i) a **new `TyTuple(Dyn)` variant** carrying a list of `Ty`; (ii) **reuse
  `TyApp`** with a reserved head like `$tuple`.
- (i) `TyTuple`: cleanest semantics (the first *structural, headless* compound) and honest
  display `(i64, Str)` via `ty_render`/`ty_name`. Cost: the ~34 exhaustive-match edits
  (§1.2) — mechanical, each flagged by the exhaustiveness checker.
- (ii) `TyApp("$tuple", args)`: inherits pointwise compat/unify/pad/render for free (no new
  match arms), but display leaks `$tuple[i64,Str]` unless special-cased, and it muddies the
  nominal-vs-structural line (`TyApp` heads are nominal names elsewhere).
- The **string encoding** at the ftable boundary must be chosen either way, and must not
  be read as `"fn"` (§3.3). A `(i64,Str)` literal encoding or a reserved prefix both work;
  the reader disambiguates on `->`.
- → **Recommend (i): a dedicated `TyTuple`.** Display honesty and semantic clarity are
  worth 34 checker-guided edits; the alternative's "free" plumbing is undercut by the
  display special-case it forces anyway.

### Fork d — The runtime cell

- Options: (i) **reuse the tag-4 ctor cell** with a reserved name (`$tuple$N`, or empty
  name + arity); (ii) a **new tag 7**.
- (i) inherits GC marking (rt.ax:1339), structural `==` (rt.ax:124 / eval.ax:288),
  `match`-spine binding (eval.ax:966 / llvm.ax:1571), construction (`ax_ctor` / `eval_ctor`
  / `ll_ctor`), and near-correct rendering — **zero edits** to the collector, the equality
  protocol, or the value model, except the one `(a, b)` name-suppression in the renderer
  (§2.2). One caveat to honor: the ADR-0149 W0 compound-`==` refusal and the ADR-0151
  override-die must treat a `$tuple$N` cell as an ordinary structural-eq data cell — it
  will, as long as the name isn't `$buf` and no `@eqinst` is registered.
- (ii) a new tag requires touching **every** tag-dispatch chain: `ax_gc_mark_cell`
  (rt.ax:1327), `ax_gci_pin` (gc.ax:236), `ax_eqd` (rt.ax:81), the ordering `ax_is_cpd`
  (rt.ax:157), and `ax_render` (rt.ax:990) — high cost, no benefit.
- → **Recommend (i): reuse tag-4 with a reserved name.** The value-model cost of tuples is
  then approximately *one renderer arm*.

### Fork e — Destructuring scope

- Options: `let (a, b) = e` only; also **match arms** `(a, b) =>`; also **fn params**
  `fn f((a, b))`.
- `let`: the LHS is a single ident (parse.ax:149), and `ALet` carries a `Str` binder
  (ast.ax:26) — **desugar `let (a, b) = e` to nested `ALet` over positional projections**
  (`let $t = e; let a = $t.0; let b = $t.1`) avoids any AST change and reuses `.N` (Fork b).
- **match arms**: add `PTuple(Dyn)` to `APat` (ast.ax:55) — or reuse `PCtor` with the
  reserved tuple tag, which lets `match_data` (eval.ax:966) and `ll_match` (llvm.ax:1571)
  bind with no new eval/emit arm. Natural and cheap once patterns-in-condition parse (W0
  un-crashed that space).
- **fn params**: `parse_params` is name-only and the names list `PR` is consumed widely
  (mk_clause/prow_pairs plumbing) — supporting `fn f((a, b))` ripples. Low marginal value
  (destructure in the body instead).
- **enumerate/zip**: do **not** exist today (searched `lib/std/` — absent). They *produce*
  tuples, so they belong in `lib/std/list.ax` once tuples land (pure library, no language
  change). The census's `for (i, x) in xs` desugar (indexed iteration → tuple pattern) is a
  follow-on that rides `enumerate` + the `let`-destructure desugar.
- → **Recommend: `let` (desugar) + `match` arms now; defer fn-param patterns; enumerate/zip
  as `lib/std` functions in this slice or W2.**

### Fork f — Emit and both-tier agreement

- **Construction** reuses the ctor path both tiers (`eval_ctor` eval.ax:190 → `AVData`;
  `ll_ctor` llvm.ax:1382 → `ax_ctor`) — agreement by construction.
- **Access**: native `ll_field` is already positional (llvm.ax:1394); the interpreter's
  `do_field` needs the numeric path (Fork b) — this is the **one place tier-divergence
  could sneak in**, so pin it: `t.0` on both tiers must yield the same value.
- **Fuzz corpus**: the no-segfault gate lives at `compiler/selfhost/tests/fuzz/`
  (`crash_shapes.txt`, `truncate_seeds.txt`). Add tuple edge shapes: `(1,`, `(,)`, `()`,
  `(1,2` (unclosed), `let (a, = e`, `let (a b) = e`, `t.`, `t.999` (OOB index), `(i64,`
  (truncated type). Positional OOB (`t.9` on a 2-tuple) must be a **named** error, not a
  crash — mirror the existing "no field" diagnostic (typeck.ax:2697).
- → **Recommend: reuse ctor emit + positional field for both tiers; pin the `t.0`
  cross-tier equality; extend the fuzz corpus with the shapes above.**

---

## 5. Cost/scope and the walkthrough forks

### 5.1 What the survey changed about the cost estimate

- **Down (materially):**
  - *Runtime cell reuse (Fork d)* → near-zero value-model work: GC, `==`, `match`, and
    construction all inherited from tag-4; only a renderer arm is new.
  - *`.0` positional access (Fork b)* → nearly free: parse already produces the field node,
    native load is already positional, `elaborate_fields` already yields numeric-string
    indices. Only a parse int-token branch + an interp numeric-field path.
  - *Grade layer* → **no changes** (`grade.ax`/`ugrade.ax` don't see types).
- **Up / attention:**
  - *Tuple type vs function type (§3.3)* → the highest-risk edit; `(i64, Str)` currently
    checks as `"fn"` and function-type params are pervasive in `lib/std/list.ax`. The `->`
    disambiguation must be correct and is the one place a regression could hit the stdlib.
  - *The 34 exhaustive `Ty` match sites* → mechanical but real churn (Fork c); each is
    checker-flagged.
- **Net:** a **medium** slice, front-loaded on the parser (comma-collector + `PTuple` +
  `let` desugar + the `->` disambiguation) and the typeck `Ty` variant, with the value
  model and grade layer essentially along for the ride. After any edit, the self-host gate
  (`rebuild-native.sh` + `ax-test.sh`) plus the re-bless rule apply, and the fuzz gate must
  stay green on the new shapes.

### 5.2 The five walkthrough questions (each with a recommended default)

1. **Degenerate forms.** Tuples are **arity ≥ 2**; `(e)` stays grouping (no 1-tuple), `()`
   unit is **deferred** (collides with function-type `()`), trailing comma **allowed**.
   → *Recommended as stated.*
2. **Positional access.** Ship **`.0` and patterns together** — `.0` is nearly free (parse
   already parses it; native already positional; interp needs one numeric-field path).
   → *Recommended: both.*
3. **Ty representation.** A **dedicated `TyTuple(Dyn)`** variant (honest `(i64, Str)`
   display; ~34 checker-guided match edits) over reusing `TyApp("$tuple", …)` (free
   plumbing but leaks `$tuple[..]` display and muddies nominal/structural).
   → *Recommended: `TyTuple`.*
4. **Runtime cell.** **Reuse the tag-4 ctor cell** with a reserved name (`$tuple$N`) —
   inherits GC/`==`/`match`/construction; only a `(a, b)` renderer arm is new — over a new
   tag 7 (touches every dispatch chain for no gain).
   → *Recommended: reuse tag-4.*
5. **Destructuring scope.** **`let (a, b) =` (desugar to nested `ALet`) + `match` arms
   (`PTuple`)** now; **defer fn-param patterns** (ripples through param plumbing);
   **`enumerate`/`zip` as `lib/std` functions**, with `for (i, x) in` as a follow-on.
   → *Recommended as stated.*

### 5.3 Load-bearing hazard to flag explicitly at the walkthrough

The tuple-type / function-type collision (§3.3) is the single design decision that can
break the shipped stdlib. It is not a fork with alternatives — the `->` disambiguation is
the only sane rule — but the owner should know that landing real tuple *types* silently
changes what `(...)`-shaped param types mean, and that `map`/`fold`/`filter`/… depend on
the current `(`→`"fn"` reading. The slice's acceptance must include: every
`lib/std/list.ax` higher-order signature still checks, and the fuzz gate stays at zero
front-end crashes on the new tuple shapes.

---

## THE FOLD (critique-bound, 2026-09-01 — docs/design/tuples-w1-critique.md; the fold BINDS over the sections above where they conflict)

1. **NO new AST nodes.** §3.2's `ATuple`/`PTuple` are struck: tuples desugar at PARSE time to
   `ACtor("$tuple$N", …)` / `PCtor("$tuple$N", …)`. This is the only choice that makes the
   "runtime is free" thesis true — a new AE/APat node hits every wildcard-free match including
   BOTH JIT classifiers (js_expr, jsl_nostr — confirmed no `_ =>` at HEAD). Forgeability is
   defeated at the lexer (`$`-names unwritable in source — F8 confirmed, stronger than argued).
2. **Fork c repriced:** TyTuple = 34 checker-flagged `TyErr =>` arms **plus a mandatory hand
   audit of ~41 `_ =>` wildcard arms** the exhaustiveness checker cannot see (F3).
3. **Fork b amended:** nested `t.0.1` is broken at the LEXER (`0.1` lexes as one float token —
   F1); the slice ships `.0` with `(t.0).1` as the nested form and a NAMED error naming that
   spelling for the `float:`-after-`.` shape; no lexer surgery this slice. The
   `elaborate_fields` citation is struck (inert without an `@s:` row — F6): the interp needs a
   real numeric `do_field` path; the native Dyn-path OOB `.N` today returns a SILENT 0
   (`ax_field` bounds-guard — F7): typed-path OOB refuses at check; the Dyn-path silent 0 is
   filed as a bead alongside the existing gradual-struct behavior, not solved here.
4. **§3.3 generalized:** the `(`-type disambiguation must cover EVERY type-reader entry, not
   param position alone — param (`"fn"` mapping), return (`type_name_at` garbage `ct:(` →
   TyAny today — F5), generic args, and W1a's incoming `type` alias reader. Each gets a probe
   + fuzz shape.
5. **Component-override equality is an OWNER FORK (F4):** `(x, y) == (a, b)` recursing into a
   component whose type overrides `==` hits the ADR-0151 DISPATCH LAW (die named on Dyn).
   Options: inherit the law (consistent, recommended) vs refuse `==` at check on tuples whose
   component types override. Presented in the walkthrough below, not silently inherited.

## SIGNED (owner walkthrough, 2026-09-01)
- **Access**: `.0` ships AND the lexer is FIXED NOW so `t.0.1` works directly (float-after-dot
  splitting — the owner overrode the parenthesized-workaround recommendation; the lexer surgery
  is priced into this slice with float-literal regression pins).
- **Ty rep**: the dedicated TyTuple variant (34 flagged arms + the ~41-wildcard hand audit).
- **Equality**: tuples INHERIT the ADR-0151 dispatch law (a component whose type overrides `==`
  dies named on Dyn — one consistent rule, pinned by a test).
- **Scope bundle**: arity ≥ 2; `(e)` grouping; unit `()` deferred; trailing comma OK; parse-time
  desugar to reserved `$tuple$N` ctor cells (NO new AST nodes); `let (a,b) =` + match arms now;
  fn-param patterns deferred; enumerate/zip in lib/std; disambiguation at EVERY type-reader
  entry with fuzz shapes.
