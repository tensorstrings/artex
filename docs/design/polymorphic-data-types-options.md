# Polymorphic data types (rung a) — the options brief

*A pre-ADR decision brief for epic `artex-0znw`, staircase rung (a): `struct Pair[T]` /
`enum Option[T]`. Sibling of `ergonomics-v1-options.md` and `multiplicity-v1-decisions.md`;
input to the adversarial critic pass and then the owner's 1-by-1 walkthrough. Facts come from
the 2026-08-07 research dossier (on the epic bead), re-verified against source at HEAD
(post-`cfff49c`); every claim is anchored file:line at that state. This is a source-reading
draft — the probe-based critic pass runs after the toolchain settles.*

**Motivation, two sentences.** Containers cannot carry element types today — `lib/std/vec.ax`
holds `Dyn` elements and says so (its header: "today's generics have no type-level [element]
variables"), and `lib/std/quantum.ax:14-15` names this rung as its own unblocking dependency:
"complex amplitudes (phase gates) arrive at S4 via structs (0znw rung a)". Landing `Pair[T]`
and friends gives Complex (the 2-field struct that carries quantum S4), the linalg pack's
parameterized containers (`artex-tizg`), and the element-generic arrays the AD campaign's
Julia lesson requires — and it is the load-bearing floor under rungs (b)–(d).

---

## 0. What is on the table, what is already made, what is deferred

**On the table (this brief):** the Ty representation / encoding shape for instantiated
polymorphic data types — the one genuinely open design axis — plus its check-tier semantics
(construction, field flow, pattern binding, instantiation inference).

**Already made, and this brief conforms to it:**
- The generic *header* surface and its discipline: `[T, U: Bound]` on the shared slot-7
  header, capitalized names, a name in a dim position is a nat (ADR-0129; `parse.ax:1393-1423`).
- Erasure over the uniform tagged value model; **monomorphization stays rejected**
  (ADR-0129: "first instance machinery; the cr8r mangle is name-textual and arity-blind").
- Nat evidence = ordinary appended i64 params (ADR-0129 N3) — for *fn* nat params. Type
  params carry **no** evidence (check-time only), landed behavior at `typeck.ax:439-457`.
- Bare-buffer trust dies at construction; typed birth primitives are the pattern
  (ADR-0129 N4, `vec_new`/`mat_new`).

**Deferred to later rungs (scope fences — not this decision):**
- **Static-vs-runtime dispatch is rung (c)**, one design with ergonomics campaign D. Nothing
  here decides how `T: Ord` calls resolve; this rung only keeps the door open.
- **Higher kinds (`F[_]`) and law-bearing categories** are rungs (d)–(e). Forward-compat is a
  weighing criterion below, not a requirement to implement.
- `Vec[T,N]` generalization of the f32 word-array floor is rung (b1); dual-of-array SoA is a
  library design riding `artex-v9ch` (b2).
- Nat parameters **on data-type headers** (`struct Buf[N] { data: Array[f32,N] }`): the dim
  gate today refuses symbolic dims in struct/enum contexts by design ("Struct/enum contexts
  have no header", `parse.ax:3227-3228`; `dgt_walk` resets the header set on `id:struct`/
  `id:enum`, `parse.ax:3274-3275`). The natural extension point is seeding `dgt_walk`'s `hdr`
  from the data decl's header — named here as the designed follow-on, not landed by this slice.

---

## 1. The landed-facts inventory (verified at HEAD)

**1a. The generic header already parses — and is dropped, recorded nowhere.**
`struct Name[T] { .. }` hits `parse.ax:1021-1022`: the scanner runs
`scan_struct(toks, skip_to_brace(toks, i + 2, n) + 1, ..)` and `skip_to_brace`
(`parse.ax:3354-3356`) scans forward to `{`, silently consuming any `[T, ..]` between the
name and the body. Same for `enum` at `parse.ax:1016-1017`, and typeck's own enum re-scan
says it out loud: "skip_to_brace locates the body's '{' robustly — past an optional
`[T, ..]` generic header" (`typeck.ax:63`). The dim gate also passes it silently (only
`Array`/`Vec`/`Mat` bracket-heads are inspected, `parse.ax:3278`). **Confirmed: parse-and-drop,
no error, no record.** Fields typed by a dropped param (`a: T`) are recorded as the bare
name "T" (`scan_struct`, `parse.ax:1365-1379`) and `ty_of_name` maps any unknown name to the
permissive `TyAny` (`typeck.ax:108`) — so a generic struct today runs end-to-end at the
dynamic pole: construction checks fields against `TyAny` (anything passes), reads yield
`TyAny`, no consistency between two `T` fields, no `T` flow through fn signatures.

**1b. The Ty representation is nominal-only — the real work, as the dossier said.**
`typeck.ax:58`: `enum Ty { TyInt, TyStr, TyEnum(Str), TyArray(Str, Str), TyAny, TyErr, TyF32 }`.
`TyEnum(Str)` carries a head name only — there is no applied-type form; `Pair[i64]` and
`Pair[Str]` are indistinguishable (both would be `TyEnum("Pair")`, and today the `[i64]` is
skipped by `skip_type` before it even gets that far: `type_name_at` returns the bare head
for every non-`Array`/`Vec`/`Mat`/`Field` type, `parse.ax:3212-3221`). The **one**
parameterized type that exists, `TyArray(elem, dims)`, is the worked precedent: elem is a
type-*name string*, dims is the **canonical dim-term section** ("3", "N", "2*N+1", multi-axis
"M:N") — ADR-0129 N1's shared encoding. Ty is confined to `typeck.ax` (verified: no other
selfhost file mentions `TyEnum`/`TyArray`) — the representation change has a one-file blast
radius at the check tier, ~30 `TyEnum` + ~42 `TyArray` mention-lines to walk.

**1c. Erasure: the dossier's "~90% built" is accurate — with a precise split.**
The runtime/emit half is effectively **100%** erased already: the interpreter's
`AVData(tag, fields)` is unbounded and resolves fields by runtime tag
(`eval.ax:164`, `eval.ax:178`); the native ctor lowers to `ax_ctor` + `ax_ctor_set` cells of
tagged words that hold any value (`llvm.ax:996-1018`; `rt.ax:579-604` — variable-size cells,
see 1e); field reads are positional slot loads (`ax_field`, `rt.ax:611-613`;
`llvm.ax:2552-2557`); **no engine reads an element type anywhere**. Generic *fns* already
erase completely: slot-7 params are check-time inference only (`infer_args`/`bind_tp`,
`typeck.ax:626-644`), no evidence, no mono, all tiers see one body. What is **0% built** is
the check tier's ability to *represent and propagate* an instantiation — which is the
dossier's own headline ("the Ty representation is the real work"). No contradiction found;
the 90% figure just averages a finished runtime against an unstarted checker.

**1d. The check-tier machinery that transfers.** The jv9.7/d43o/0129 fn-generics stack is
the template: header capture (`type_params_at`/`collect_tparams`, `parse.ax:1416-1423`),
bounds under sparse `@bounds:` keys (`parse.ax:1400-1402`), call-site inference with
conflict detection (`bind_tp`, `typeck.ax:641-644`: a `TyAny` arg never constrains — the
gradual Boundary), return resolution (`ret_ty`, `typeck.ax:673-677`), and the dim-obligation
channel riding the tc walk inline (`typeck.ax:506-517`). Construction/field checking today:
`tc_ctor` positional against `@s:`/`@t:` records (`typeck.ax:697-707`), `tc_field` with the
**designed** refusal of statically-unresolvable receivers (`typeck.ax:231-235`: `TyAny =>
TyErr` — artex-il1r's fix, because the backends resolve field slots *statically* in
`elaborate_fields`, `parse.ax:2335-2374`). Precision on the dossier's "generic code cannot
use field syntax at all": the hard error is for **bare-`T`/`TyAny` receivers**; a receiver
whose declared head names a known struct resolves fine (head-name lookup). The cliff is
real but narrower than the phrasing — and it persists under every option below, because a
bare `T` has no fields without bounds, which is rung (c)'s territory.

**1e. Variable-size ctor cells just landed (artex-acik, commit `cfff49c`) — the >3-field
native ceiling is gone.** `ax_ctor` allocates `24 + max(arity,3)*8`; `ax_ctor_set` fills
slots 3.. (`rt.ax:579-604`); `ll_ctor_rest` emits the fills (`llvm.ax:1002-1018`); pins in
`tests/widector_tests.ax` + `widectordyn_tests.ax`. **What this changes for the options:**
nothing needs mono or a field-count gate for layout reasons — wide generic structs (linalg
containers, records) lower natively today, so *every* erasure-shaped option below is
emit-complete on day one. Known residue to carry into pins: tier display divergence on
enums (interpreter renders tag-only, native renders `V(fields…)` — artex-hz3h), which
struct-heavy new tests will keep tripping over.

**1f. How rung (a) rides the ADR-0129 N1 serializer — concretely.** The sequencing (a after
N1) pays off in four specific reuses:
1. **The shared header:** struct/enum headers reuse `type_params_at`/`collect_tparams`
   verbatim — same bracket grammar, same AX0017 capitalization discipline, same
   "capitalized name in a dim position is a nat" rule when data-header nats later unlock.
2. **The canonical-encoding precedent:** `type_name_at`'s `Array`/`Vec`/`Mat` arm
   (`parse.ax:3212-3221`) is the worked example of *parameterized surface → canonical
   encoded string* in the ftable's type-name channels (slots 4/5); rung (a) generalizes
   exactly this arm rather than inventing a second encoding. Had (a) landed before N1, it
   would have baked an encoding against the old fixed-offset readers and re-migrated.
3. **`dt_subst` is the instantiation engine for the nat half:** the (de)serializer
   (`ast.ax:500-719`: `dt_parse`/`dt_render`/`dt_ae`/`ae_dt`/`dt_subst`/`dims_split`) already
   substitutes name→term bindings canonically — a future `Buf[3]` grounds its
   `Array[f32,N]` field through `dt_subst("N", {N↦"3"})` unchanged.
4. **`Vec[T,N]` needs both halves in one header:** rung (b1)'s element-generic word arrays
   express a type param and a nat in the same `[T, N]` header only because the dim-binding
   domain (ADR-0129) and the type-binding domain (this rung) share the slot-7 channel and
   the inference walk (`typeck.ax:447-455` already runs both domains for fns).

**1g. Census baseline.** Zero tracked files declare a generic data header (grepped: no
`struct X[`/`enum X[` anywhere in the repo), so *recording* the header flips nothing that
exists. The selfhost compiler unit itself declares **no** `struct` at all (grepped) — new
`@s:`-adjacent ftable keys are additive and fixpoint-neutral for the compiler's own build.
The struct-using corpus is: `docs/tour/03_data.ax`, `tests/structlit_tests.ax`,
`tests/widector_tests.ax`/`widectordyn_tests.ax`, `tests/stmt_tests.ax`, `tests/diag_tests.ax`,
`tests/interp_tests.ax`, `tests/natdim_tests.ax`, `compiler/examples/notation.ax`,
`compiler/examples/elaboration.ax` — the freeze set.

---

## 2. The decision: the encoding shape / Ty representation

Four genuinely distinct shapes. All four keep the runtime erased (1c/1e) — they differ only
in what the **checker** knows and how it stores it.

### Option A — record the header, keep Ty nominal ("checked construction, dynamic reads")

Capture `[T,..]` into the `@s:`/`@e:` records; check construction site-locally (each `T`
field consistent within one ctor call via a `bind_tp` twin); `Ty` unchanged — an
instantiated type is still `TyEnum("Pair")`, reads still `TyAny`.

- **Checker complexity:** minimal — no Ty change, one new consistency walk in `tc_ctor`.
- **Serializer fit:** none needed (nothing new is encoded).
- **Erasure/tier fit:** perfect (nothing changes below check).
- **The fatal flaw:** `fn first[T](p: Pair[T]) -> T` cannot type — the argument's
  `TyEnum("Pair")` carries no instantiation to bind `T` against, so the return degrades to
  `TyAny` and **the element type still does not flow**. This is a construction-linting
  patch, not polymorphic data types: vec.ax's `Dyn` elements, Complex arithmetic helpers,
  and the tizg containers all stay dynamically typed. Fails the rung's charter.

### Option B — generalize the TyArray string pattern: applied types as canonical encoded strings

`TyEnum(Str)` grows an args payload of *encoded type-name strings* —
`TyEnum("Pair", ["i64"])`, `TyEnum("Pair", ["Array:f32:3"])` — exactly the
`TyArray(elem: Str, dims: Str)` pattern generalized (elem is already an encoded-string type
arg, used twice more by `Field:<p>`). `type_name_at` generalizes to emit the canonical text
for any `Name[args]`; instantiation/substitution is string surgery in the `dt_subst` style.

- **Checker complexity:** moderate — `bind_tp`/`ret_ty` extend naturally; field typing
  substitutes header params into field-type *strings* before `ty_of_name`.
- **Serializer fit:** direct — it *is* the N1 discipline (canonical string + real
  reader), and the ftable channels are strings anyway.
- **Erasure/tier fit:** perfect (check-only).
- **The honest weakness:** type arguments are **trees**, not flat linear forms. Dims got
  away with canonical strings because the dim language is a flat linear combination with a
  normal form; `Option[Pair[T, Array[f32,N]]]` nests as a matter of course, and the naive
  colon-join is ambiguous ("Pair:Array:f32:3" — one arg or two?), forcing a bracketed text
  form that must be re-parsed at every checker touch. N1's own lesson — "the fixed-offset
  literal encoding dies; dims are TERMS" — cuts *against* extending string surgery to a
  recursive domain. B works, but re-learns that lesson later.
- **Forward-compat:** rung (c) instance keys (`@instance:S:Carrier`, `parse.ax:1036-1040`)
  key on rendered names, which B has by construction. Higher kinds strain it: a partially
  applied `F[_]` as a string is a convention, not a structure.

### Option C — one recursive applied-type variant: `TyApp(head, args)` over real Ty values (recommended)

Add `TyApp(Str, Dyn)` — head name + list of `Ty` — to the Ty enum (`TyEnum(name)` stays as
the nullary case; **`TyArray` and its dim-term strings stay untouched** — dims remain the
flat Index domain the LIA floor consumes, per ADR-0129). The canonical *text* form (B's
serializer) still exists, but only at the boundaries: `type_name_at`'s generalization
parses surface `Name[args]` into the encoded slot-4/5 string once (ADR-0129 N4 already
started "a real type-expression grammar, not `skip_type`"), and a `ty_parse`/`ty_render`
pair — the dt_parse/dt_render twin, one level up — converts at ftable-record read and at
diagnostics. Inside the checker, instantiation is structural: `field_ty` substitutes the
header binding dict into field types; `bind_tp` recurses through `TyApp` args;
exhaustiveness/pattern-binding read payload types under the same substitution.

- **Checker complexity:** the highest one-time churn — every `Ty` match site grows an arm —
  but the blast radius is **one file** (1b: Ty is typeck.ax-private), and the ~15-site
  TyArray migration of N1 is the measured precedent for exactly this kind of walk.
- **Serializer fit:** contains B's serializer as its boundary layer; the internal form
  stops re-parsing strings. The dim-term serializer keeps its exact current role (the args
  of a `TyApp` that happen to be dims stay in `TyArray`'s dims string — no domain merge).
- **Erasure/tier fit:** identical to B — check-only, zero emit/interpreter change.
- **Forward-compat:** the best of the four. Rung (c) dispatch keys = `ty_render` of a real
  tree (canonical by construction); bounds over applied types (`T: Num` where `T = Complex`)
  check structurally; higher kinds are an extension of an application node that already
  exists rather than a second representation.

### Option D — monomorphization / instantiation-time specialization (rejected, for the record)

Copy fn/struct per concrete instantiation, C++/Rust-style.
- Already rejected by ADR-0129 for nats ("the cr8r mangle is name-textual and arity-blind —
  verified"); nothing in rung (a) changes that arithmetic.
- Buys **nothing** at this rung: there are no unboxed generic layouts to specialize for —
  the value model is uniform tagged words (1c), and the dossier's Julia split says layout
  specialization is foreclosed while parametric *typing* is cheap on a tag substrate.
- Costs everywhere: a third engine-visible transformation, an interpreter instantiation
  story, fixpoint churn, and a fork of the one-body-all-tiers property that makes the
  gradient coherent.

### Costs by tier, side by side

| | check tier | emit tier | interpreter |
|---|---|---|---|
| A | small (ctor walk) | zero | zero |
| B | moderate + recurring string re-parses | zero | zero |
| C | moderate-high, once, one file | zero | zero |
| D | high | high (mangling, copies) | high (instantiation) |

---

## 3. Recommendation

**Option C**, with B's canonical-text grammar built as its boundary serializer (they are not
rivals; C = B's external contract + a structural internal form). Reasoning: (1) the check
tier is the *only* place this rung costs anything (the emit and interpreter columns are
zero for every erasure option — 1c/1e), so optimizing the checker's long-term shape is
optimizing the whole feature; (2) type application is recursive, and N1's own migration
teaches that string encodings are for flat canonical domains — paying B first and C later
means walking the same ~70 Ty mention-lines twice; (3) Ty's typeck.ax-privacy makes C's
churn a bounded, one-file, one-slice event with the N1 TyArray walk as its measured
precedent; (4) rungs (c) and (d) both want a canonical, structural type representation —
dispatch keys and `F[_]` — and C is the only option that hands them one. Slice shape
mirrors N1: land `TyApp` + the type-expression reader + header recording behind a
freeze (every existing behavior byte-identical, 1g's corpus as the pin set), then the
inference/field-flow semantics as the next slice.

---

## 4. Open questions for the critic

1. **Gradual instantiation:** is bare `Pair` (args implicitly `TyAny`) legal surface
   forever — the no-cliffs reading — or must uses instantiate? (Draft position: bare stays
   legal; `TyAny` args absorb pointwise, exactly `bind_tp`'s current posture at
   `typeck.ax:641-644`.) Probe the unsoundness this admits and whether it needs a Cast at
   the Boundary or is the same accepted leak as fn generics today.
2. **Pointwise compat:** does `ty_compat(Pair[i64], Pair[TyAny])` hold both directions
   (the `TyAny`-absorbs rule extended under `TyApp`)? What does that do to `unify`
   (`typeck.ax:169`) at match-arm joins?
3. **Ctor inference direction:** does `Pair(1, 2)` *infer* `Pair[i64]` (a `bind_tp` twin
   over field types), or type as `Pair[TyAny]` until ascribed? Draft: infer — the fn-call
   walk already does this shape. Probe conflict cases (`Pair(1, "x")` with both fields `T`).
4. **Patterns and exhaustiveness:** `bind_pat`/`pctor_ok` must substitute the scrutinee's
   instantiation into payload types (`typeck.ax:754-790` territory). Where does the
   substitution live so guards and nested patterns see instantiated types?
5. **Recursive data:** `enum List[T] { Nil, Cons(T, List[T]) }` — does the type-expression
   reader + nominal-head laziness terminate cleanly, and does `ty_render` of the recursive
   field stay canonical?
6. **Named construction ordering:** `named_fix` resolves ADR-0112 markers before `tc_ctor`
   recurses (`typeck.ax:691-696`) — verify instantiation inference runs post-resolution,
   and that the `@named:` marker's field-name payload never needs type args of its own.
7. **The il1r message:** bare-`T` receivers keep the field refusal (2's fence) — should the
   AX0005 diagnostic learn to say "a bound on `T` (rung c) is how fields arrive on type
   parameters" instead of the generic unresolvable-receiver text?
8. **`skip_type`'s statement-position behavior:** ADR-0129's critic caught `skip_type`
   swallowing blocks in statement position (the guv4 finding). The generalized
   type-expression grammar replaces `skip_type` in *type* positions — enumerate the
   positions that still use the skipper and re-probe.
9. **Does anything untracked flip?** Parse-and-drop means any user code already writing
   `struct X[T]` silently runs dynamic today; recording + checking it may newly reject
   silently-wrong programs. Accept as the honest outcome, or stage a warning cycle?

---

## 5. The census obligation

**Could flip (must be pinned before the slice):**
- The `@s:`/`@t:`/`@e:` reader set: `tc_ctor`/`tc_field`/`field_ty`
  (`typeck.ax:697-724`, `231-244`), pattern soundness + exhaustiveness readers
  (`typeck.ax:754-790`, `893-899`), eval's tag-resolved field/ctor path
  (`eval.ax:43`, `164`, `178`), `elaborate_fields`/`struct_param_env`
  (`parse.ax:2344-2374`), `named_fix` (ADR-0112), the jv9.8 visibility metadata, and
  `scan_struct`/`scan_enum` themselves (`parse.ax:1340-1379`) — any record-shape change
  (header capture) must be additive or every reader is a migration site.
- The ~30 `TyEnum` + ~42 `TyArray` mention-lines in `typeck.ax` (Option C's walk).
- The struct corpus freeze set (1g): every existing verdict and rendered diagnostic
  byte-identical — tour 03, structlit/widector/stmt/diag/interp/natdim tests, notation and
  elaboration examples.

**New pins the slice needs (both tiers, per the widector precedent):**
instantiated construction (right/wrong/conflicting args); field flow (`Pair[i64].a : i64`
arithmetic accepted, `Pair[Str].a + 1` refused); `T` flow through fn signatures
(`first[T](p: Pair[T]) -> T` — the rung's acceptance headline); wrong-instantiation call
rejection with a positioned error naming the arg; nested instantiation
(`Option[Pair[i64, Str]]`); the dynamic-pole freeze (out-of-scope ctors stay `TyAny`; Dyn
args never constrain); wide generic structs (ride the acik pins); a dyn-twin per native
pin (the hz3h display divergence stays quarantined to its own bug, not re-litigated here);
and the fixpoint gate per slice with the re-bless rule.

*Decision needed: the encoding shape — A, B, C (recommended), or D — walked with the critic's
probe results once the toolchain settles.*

---

## 6. The critic's findings (2026-08-07, probes /tmp/crit0znw/p1–p14 at HEAD 9dcfbb9) — VERDICT: accept-with-amendments

Where this section contradicts §§0–5, this section wins.

**Settled by evidence (no walkthrough time needed):**
- **Encoding = C.** A measured worse than §2 says (probe p9: `first[T](p: Pair[T]) -> T` over a
  Str pair returns silent tagged-pointer garbage natively, 1 interpreted — A's ctor walk passes
  it and fixes nothing); B's flat form is unreadable against the *existing* reader
  (`array_of_name` splits at the first colon — `Array[Pair[i64,Str], 3]` is undecidable
  without brackets); C's representation shape was probed WORKING on both tiers (recursive enum
  with a (Str, Dyn-list-of-same-enum) payload constructs/matches/renders identically; 2 fields
  → stays in the 48-byte cell; the compiler's own `ACall(Str, Dyn, i64)` is the self-compile
  precedent).
- **Q1/Q2/Q3 closed:** bare `Pair` stays legal (a tracked fixture pins it — see census fix);
  `ty_compat` is already TyAny-symmetric, but **`unify` is left-biased per-constructor and
  needs a recursive pointwise arm in the C spec** (typeck.ax:168-170 — an implementation
  requirement, not a fork); ctor inference infers (there is no let-ascription surface to lean
  on — probe: `let x: Pair[i64] =` is AX0002 today; the annotation surface is exactly params,
  returns, fields, cast targets).
- **Q6 closed:** `named_fix` resolves before `tc_ctor` recurses (typeck.ax:689-696) and the
  `@named:` marker carries field names only.
- **Q8 closed (the skip_type enumeration):** remaining users parse.ax:535 (general `as` tail —
  the ONE live hazard: statement-position `let y = e as Pair[i64]` swallows to a wrong-cause
  wrong-position AX0002; expression-tail `e as Pair[Str]` is the silent no-op), 1376 (struct
  fields, safe), 3305 (params, safe), 3332 (frow, bounded), typeck.ax:96 (`scan_ptypes` — see
  bug artex-ba1f). Whether `as <DataHead>[args]` joins the real type grammar in this slice is
  owner fork 5.

**Corrections to the facts (§§1, 5):**
- §Motivation misquote: vec.ax:12 says "no type-level **nat** variables" (about N, stale since
  ADR-0129), not "[element]"; vec's elements are f32 — the Dyn-element evidence is the
  `-> Dyn` wrapper values and list.ax. Motivation stands; citation corrected.
- §1f.3 precision: grounding `Buf[3]` is `dims_split` first, then per-axis `dt_subst` (dt_subst
  parses a dim term, not the whole encoded string).
- Header capture is a TWO-site change: parse.ax `parse_defs` AND typeck.ax's independent
  re-scan (`scan_enums`/`scan_variants`/`scan_ptypes`, typeck.ax:63-97) — the latter missing
  from §5's could-flip list; `scan_ptypes` records bare heads today (bug artex-ba1f) and must
  adopt the type-expression reader in this slice.
- Blast radius restated honestly: the *Ty walk* is one file (mention counts verified exact:
  TyEnum=30, TyArray=42); the *encoding* half is not — `struct_param_env` exact-matches
  `"@s:" + ptype` on raw slot-4 (parse.ax:2368-2374), the elementwise-rewrite readers key on
  `Array:`/`Array:f32:` prefixes (parse.ax:2385-2458), verify.ax:118 keys on `Field:`. New
  encoded forms must keep head-extraction working and **never collide with the reserved
  `Array:`/`Field:` prefixes**.
- **Reserved heads (new fact, probe p10):** a generic data decl named `Vec`/`Mat`/`Array`
  trips `dgt_walk`'s bracket-head arm today (refused with a fn-flavored diagnostic); `Field`
  is prefix-special in verify.ax. Owner fork 2 below.
- Census: add `compiler/selfhost/demos/typeck_demo.ax:74` (`p_gen_enum` pins bare-`Box`-legal
  as "ok" — the Q1 hostage) to the freeze set; freeze-set test paths are
  `compiler/selfhost/tests/…`.
- Pin planning: two live bugs found by the critique — artex-wr0n (P2: native Str/list·int
  mixed arithmetic is raw pointer arithmetic, tier-divergent, INCLUDING through rt.ax's own
  dispatcher fall-through; the rung's flagship demo trips it on Str instantiations) and
  artex-aw1k (P3: ~152 rt.ax-derived reserved user fn names break the native link raw). The
  slice's Str-element dyn-twin pins must route around or land after wr0n.

**The owner forks (genuinely open):** (1) the Q9 flip posture — `Pair(1,"x")`-class programs
check clean today and will be newly rejected; evidence favors the hard flip (what they do
today is silent garbage) but staging is a taste call; (2) reserved heads — formalize
`Array`/`Vec`/`Mat`/`Field` as un-declarable generic data heads with a real diagnostic, or
document the accidental refusal; (3) wr0n sequencing — fix the native mixed-arith divergence
before / parallel to / quarantined-under the rung (a) slice; (4) the il1r teaching text
(taste); (5) `as <DataHead>[args]` in this slice's type grammar or deferred with general-`as`.

---

## DECIDED (2026-08-07, owner 1-by-1 walkthrough) → ADR-0130

The five owner forks above are closed; the decisions are recorded on bead `artex-0znw` and
ratified in **`docs/adr/0130-polymorphic-data-types.md`** (encoding = Option C per §6's
probe evidence, with B's canonical text as the boundary serializer and the recursive
pointwise `unify` arm part of the C spec):

1. **HARD FLIP** — `Pair(1,"x")`-class programs (check-clean today, silent garbage natively)
   are newly rejected at check with a positioned error; no warning cycle.
2. **Reserved heads FORMALIZED** — `Array`/`Vec`/`Mat`/`Field` become un-declarable
   generic-data heads with a real positioned diagnostic (not the accidental fn-flavored one).
3. **artex-wr0n FIXED FIRST** — the native mixed-arith divergence lands before the rung (a)
   slice (fix in flight); the Str-element dyn-twin pins sequence after it.
4. **il1r teaching text ADOPTED** — the bare-`T` field refusal learns "a bound on `T`
   (rung c) is how fields arrive on type parameters."
5. **`as <DataHead>[args]` IN THIS SLICE** — cast position joins the real type-expression
   grammar now; general `as` stays artex-guv4.

Slice shape, acceptance, and the freeze live in ADR-0130 (a1: representation + surface
behind a total freeze; a2: instantiation semantics with the `first[T]` headline).
