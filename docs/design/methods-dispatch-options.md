# Methods on core types × static dispatch — the options brief (ergonomics campaign D + epic `artex-0znw` rung (c))

*A pre-ADR decision brief for the ONE design the queue mandates: the methods half of
ergonomics epic `artex-v4dh` (campaign D, the fork sheet ADR-0128 deferred) unified with
the static-dispatch half of polymorphism epic `artex-0znw` (staircase rung (c)) — recorded
on both beads as one design because the same resolution machinery serves both. Sibling of
`ergonomics-v1-options.md`, `polymorphic-data-types-options.md`, `autodiff-options.md`,
and `epsilon-artifact-options.md`; input to the adversarial critic pass and then the
owner's 1-by-1 fork walkthrough. Facts verified against source at HEAD `980eb3f` (tree
clean); every claim below is a SOURCE-READING claim anchored file:line at that state —
**no probes were run for this brief** (the toolchain is held by a gate-holder); the
probe-based critic pass is the next step and §7 tells it exactly what to fire at. The
research dossiers live on beads `artex-v4dh` and `artex-0znw` (NOTES).*

**Motivation, two sentences.** `lib/std/vec.ax` and `lib/std/quantum.ax` read as
free-function-everything today (`vdot(a, b)`, `cadd(a, b)` over the `Complex` struct at
`quantum.ax:25/41`) and the tour's ceremony (`describe_i(substr(src_str,0,3),0)`) is the
owner directive that opened epic `artex-v4dh` — `xs.map(f)` / `p.norm()` is the surface
both want. A method call `p.norm()` and a bounded generic `fn f[T: Ord](..)` calling
`less` on `T` are the *same* resolution question — "which concrete operation does this
name mean, given the receiver/carrier's static type?" — which is exactly rung (c)'s
charter (ops become callable, instances resolve at call sites), so one design answers
both or the two surfaces fork the mechanism.

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 — the resolution locus (where static instance
selection happens in the pipeline); F2 — the method surface (which callee sets
`x.f(args)` reaches, and the field/perform collision rules); F3 — bounds cashing (what
`[T: Ord]` buys inside the body, and the op-signature surface that must start existing);
F4 — the scope fences; F5 (discovered) — the shared-generic-body dispatch shape under
the no-monomorphization law; F6 (discovered) — instance op bodies are never typechecked
as code today.

**Already made, and this brief conforms to it:**
- **ADR-0118: pipe over UFCS.** UFCS was rejected on the Dyn-receiver ambiguity — `x.f(a)`
  unresolvable-in-principle between field-of-x, perform-against-x, and `f(x, a)` — and
  that ADR carries a revisit-must-cite clause. This brief cites it: every option below
  resolves on *static* evidence only and keeps `->` the universal Dyn-safe spelling; none
  reintroduces type-blind name-keyed rewriting (§3 option D exists only to be rejected on
  the record).
- **ADR-0128 header note:** methods (campaign D) are explicitly OUT of ergonomics v1,
  "deferred to their own ADR, which must cite and scope ADR-0118's UFCS rejection." The
  fork sheet named there — *type-evidence desugar vs name-keyed vs structures-backed* —
  is §3's spine.
- **ADR-0130 rung (a) is IMPLEMENTED:** `TyApp` is real, `ty_render` produces canonical
  `Name[args]` text (typeck.ax:196–202; the boundary pair at :127–176), and the il1r
  teaching text (typeck.ax:1777) *promises* "a bound on `T` (rung c) is how fields arrive
  on type parameters" — rung (c) must now cash that promise (§4, with a wording caveat).
- **ADR-0072 landed the declaration half:** `structure`/`instance`/laws, the `@instance:`
  existence gate, and check-tier law discharge. §1 inventories the exact record shapes;
  "ops become callable" must preserve all of it byte-identically.
- **The epic letter fixes the dispatch posture:** staircase (c) = "M static dispatch (ONE
  design with ergonomics D) + L runtime later." Runtime/Dyn dispatch is a *later rung*,
  not a fork here.
- **ADR-0129 rejects monomorphization** (re-affirmed by ADR-0130). Whatever dispatches a
  shared generic body must not specialize copies per carrier (§6 F5).

**Deferred (not this design):** runtime dispatch at the Dyn edge; HKT (rung d);
operator overloading via structures (§5 names it and recommends the fence); named/bound
method values (`p.norm` as a closure); `std::str` prelude-izing (ADR-0128's open
sub-question, unchanged).

---

## 1. The landed-facts inventory (verified at HEAD `980eb3f`)

### 1a. The record shapes (parse.ax)

- `@structure:Name` — name-only registration (parse.ax:1044).
- `@slaws:Sname` = `[[lawname, equation-AE], ..]` (scan_slaws, parse.ax:1099–1106).
  **The dossier's headline fact confirmed at source:** "Non-law clauses (bare operation
  signatures) are skipped" (comment, parse.ax:1097–1098) — **op signatures exist
  NOWHERE, not even parsed.** A structure body can only declare laws.
- `@instance:S:Carrier` = `[S, Carrier]` (parse.ax:1051–1054). The carrier is **one bare
  name token** after `[` (`name_of(get(toks, i + 3))`, :1053) — an applied carrier text
  (`instance S[Pair[i64]]`) is not readable today.
- `@iops:S:Carrier` = `[[opname, [param..], body-AE], ..]` (scan_iops, parse.ax:1118–1135)
  — op *bodies* with **untyped param name lists**, `op(a, b) = expr` shaped.
- `@ldefect:S:Carrier` — the ADR-0131 ε clauses (sparse; scan_iops:1121, ldc_at:1142–1146).
  eps.ax's report-tier inliner reads `@iops:` — any new key must leave these paths
  byte-identical.
- `@bounds:NAME` = `[[param, bound], ..]` on a *fn* header (parse.ax:1440–1442, sparse).

### 1b. What check does with them (typeck.ax) — and what nothing does

- Bounds wellformedness: a bound must name a declared structure (typeck.ax:1228–1244).
- Call-site membership: `tc_call` infers the subst (infer_args at :580, the tyx_bind
  engine :806–841), then the membership gate at :586 (`membership_reason` :1272, diag at
  :1693): `missing_instance` (:1258–1270) requires `@instance:S:ck` to exist, where
  `ck = carrier_key(t)` (:1251–1257). **`carrier_key` keys a `TyApp` by HEAD only**
  (:1254, "instances name bare carriers"). An un-inferred (`TyAny`) param imposes no
  obligation — the permissive floor, pinned in trait_tests.
- Law discharge at instance declaration: the lk_* LNF orbit + the rational sampler
  (typeck.ax:1276 ff.), plus the ADR-0131 ε floor at report tier (eps.ax).
- **Nothing makes ops callable.** Op names are not ftable keys; `ub_defined`
  (verify.ax:745–761) resolves ftable fns, `@op:` effect ops, `@macro:`, locals, and
  builtins — a bare `combine(a, b)` inside `fn f[T: Monoid]` is an **unbound-fn error at
  the resolver**, before typeck. Zero lowering exists in any engine (eval/vm/llvm/jit).
- **Op bodies are never typechecked as code** (§6 F6): they are only LNF-inlined into law
  equations. There is no path on which `instance Monoid[i64] { combine(a,b) = a + "x" }`
  is checked as a function body.

### 1c. The dispatch-key candidate

`ty_render` (typeck.ax:196–202) renders any `Ty` — including nested `TyApp` — to the
canonical `Name[args]` text, round-tripping through `ty_parse` (:127–176). This was
option C's forward-compat argument in the rung (a) critique: instance selection can key
on `ty_render(receiver_ty)` exactly, so `instance S[Pair[i64]]` vs `S[Pair[Str]]` is
*expressible later* without re-plumbing. Today's `carrier_key` is the coarser head-only
key and matches today's bare-name instance surface (1a) — the two are consistent at rung
1 and §5 recommends keeping them so.

### 1d. The receiver grammar today — what `.` parses as (parse.ax:488–557)

`parse_postfix_tail`, arm by arm:

| Surface | Parses to | Where |
|---|---|---|
| `e[..]` / `e[a:b]` etc. | `index_at`/`slice_of`/`slice_from` calls (type-blind, ADR-0128 B) | :489–491 → parse_index :458–486 |
| `e as Vec[f32,N]` / `as Mat[..]` | `as_vec`/`as_mat` (ADR-0129) | :501–532 |
| `e as Head[args]` | check-only marker `as_data(e, "text")`, erased at rw_call (ADR-0130 a2) | :539–540 |
| `e..` | postfix chain STOPS (range, ADR-0116) | :549 |
| `e.name(args)` | **`APerform(e, name, args)` — a DIRECTED perform** | :550–555 |
| `e.name` | `AField(e, name)` | :556 |

So **`x.f(args)` already parses — as a directed perform**, and the reservation of that
slot is *two-grade*, not uniformly hard:

- Check tier: `APerform` types `TyAny` when the receiver checks (typeck.ax:329). The
  artex-vkj8 receiver gate (`dperf_walk` typeck.ax:1990–2032) errors **only on
  provably-non-capability receivers** — literals, arithmetic/comparison results, ctors,
  lambdas, list/dict-builtin call results, and let-bound names carrying such evidence
  (`dp_nocap` :1933–1959, `dp_nocap_call` :1927–1929). The error is AX0025
  (llvm.ax:4067) with a teaching message that names the free-fn and pipe spellings
  (`dp_msg`, typeck.ax:1968–1970).
- A **fn-param receiver stays gradual**: `dperf_reason` starts from an empty env
  (:2033), `dp_nocap(AVar)` on an unknown name is `false` (:1937), so
  `fn f(p: Complex) { p.norm() }` typechecks today and dies **loudly at runtime**
  (eval.ax `perform_directed`). `Complex(1.0, 2.0).norm()` (ctor-result receiver) is a
  check-time AX0025.
- Field access: `tc_field` (typeck.ax:352–361) types only struct receivers
  (`TyEnum`-with-`@s:` or `TyApp`-with-binds); everything else is a hard error, with the
  il1r teaching text for bare-`T` receivers (:1770–1777). Elaboration rewrites the field
  name to a positional slot on the compile path only (`elab_field` parse.ax:2924–2928
  over `struct_of_expr` :2935–2948; `elaborate_run` deliberately omits the field pass,
  :2853–2860).

Consequence for the census: making `x.f(args)` mean a method call **flips two behavior
classes** — check-refused ctor-receiver performs, and runtime-death param-receiver
performs — both of which are the sanctioned new-surface class (nothing that *works*
today spells `.f(args)` on a non-capability receiver). Directed performs on real
capabilities (`with c = H { c.op(x) }`) are live surface and must keep their meaning.

### 1e. The elaboration machinery available

- The unified driver (parse.ax:2845–2851): user macro rules → `elaborate_arrays` →
  `elaborate_evidence` → rat prelude → `elaborate_fields`; the eval-path variant
  `elaborate_run` (:2856–2860) skips the field pass — the existing precedent that a pass
  can be tier-split.
- **`elaborate_evidence` is a typeck-OWNED AST rewrite** (typeck.ax:2197, `ev_walk`
  :2124) invoked from the driver — the live precedent that resolution *needing type
  information* can still land as an elaboration-seated rewrite: ADR-0129 N3 appends nat
  evidence as real i64 params/args. This is the seam F1 option B rides.
- Marker precedents: ADR-0112's `@named:` ctor marker resolved by `named_fix`
  (parse.ax:3043) at the three ftable-complete consumers; ADR-0130 a2's `as_data`
  check-only marker, pre-declared to the resolver and erased at `rw_call`
  (verify.ax:757–760, parse.ax:2566).
- `$`-delimited synthesized names are the established convention for compiler-made fns:
  the statement/loop helpers `$as$<i>`/`$stmt$<i>`/`$lw$<i>`/`$lf$<i>`
  (parse.ax:133/150/182/207) — a user program cannot spell them.

### 1f. The consumers waiting

`lib/std/vec.ax` (free-fn kernels `vdot`/`vaxpy`/`vscale`/…); `lib/std/quantum.ax`
(`Complex` struct :25, `cadd`/`csub`/`cmul` :41–48 — quantum S4 landed on the rung (a)
struct floor); `lib/std/str.ax`'s 21 fns; the AD campaign's `Dual[T]` (autodiff-options
brief F2 — a 2-field generic struct whose ergonomics are field/method access on a
type-parameterized receiver); the tour's ceremony (`s.substr(0,3)` is the epic's opening
directive).

---

## 2. F1 — the resolution locus: WHERE static instance selection happens

Rung (c)'s charter fixes the *semantics*: instance selection is **static, at check, by
the carrier's key** (runtime dispatch deferred per the epic letter). The fork is where
the selection is *performed and materialized* in the pipeline.

**Option A — elaboration-tier desugar on syntactic evidence.** Resolve the receiver via
a `struct_of_expr`-class walk at elaboration (the `elab_field` twin) and rewrite
`p.norm()` → `$im$S$Carrier$norm(p)` against fns synthesized from `@iops:`.
- For: no typeck change; the dossier's "cheapest route" (synthesized `$`-keyed fns make
  grades/VCs free — they are ordinary fns walked by the existing machinery).
- Against: `struct_of_expr` is *bounded by design* (pattern-bound vars untracked,
  parse.ax:2906–2907; arithmetic/literals untracked, :2933–2934) and knows nothing of
  `TyApp` binds or bounds — a second, weaker resolution engine shadowing typeck's is the
  exact "two-shadow-systems" failure ADR-0129 N2 spent a slice repairing. Verdicts
  ("no such method on Carrier") would be emitted from a pass with no diagnostic
  positioning discipline.

**Option B — typeck-resolved rewrite, backends see plain calls (RECOMMENDED).** Parse
keeps a neutral marker; typecheck resolves the receiver's `Ty`, selects the instance by
its key, and a typeck-owned rewrite pass (the `elaborate_evidence`/`ev_walk` seat,
typeck.ax:2197/2124) rewrites the site to the synthesized `$`-keyed fn call before any
backend runs. Bounded-generic op calls rewrite to evidence-passed calls (§6 F5).
- For: ONE resolution engine (typeck already infers receiver types, `TyApp` binds, and
  bound substs — tc_call:578–586); diagnostics ride the positioned `tc_diag` machinery;
  every engine (eval/vm/llvm/jit) sees ordinary `ACall`s of ordinary fns — zero lowering
  work, which is precisely what the dossier's enumeration demands (zero lowering exists);
  grades/VC/verify treat synthesized fns as the plain fns they are.
- Against: typeck grows a rewrite responsibility beyond N3's (which reads syntactic dim
  terms; this reads inferred types) — the pass ordering (resolve after inference, before
  grade walk consumers that need callee names) needs one careful slice.

**Option C — a resolved-call marker the backends read.** Typeck records per-site
resolutions in a side table / marker args; each backend consults it at lowering.
- For: no AST rewrite; the AST stays what was written.
- Against: FOUR engines learn a new lowering (the exact cost the dossier's "zero
  lowering in any engine" fact makes maximal); the side-channel is a new invariant every
  future engine must honor. Strictly dominated by B.

**Recommendation: B.** It is the dossier's cheapest-route desugar (option A's output)
with typeck as the selector (option A's fatal flaw removed), on a seam that already
exists (N3's evidence pass).

---

## 3. F2 — the method surface: which callee sets `x.f(args)` reaches

The ADR-0128 fork sheet's three families, plus the rejected baseline:

**Option A — instance ops only (structures-backed).** `p.norm()` resolves iff some
`instance S[Complex]` in scope declares `norm`. Bounds and methods are literally one
mechanism; laws ride along (a method surface that only reaches law-bearing ops is a
uniquely Artex story).
- Against, honestly: the ergonomics epic's motivating examples (`s.substr(0,3)`,
  `xs.map(f)`) are **not served** until `Str`/`List` grow structures + instances
  wrapping the std breadth — real ceremony, and the laws for `substr` are not obvious.
  Campaign D's opening directive goes unfixed in rung 1.

**Option B — instance ops, then typed-receiver free-fn resolution (RECOMMENDED).** One
ordered callee set: (1) instance ops for the receiver's carrier key; (2) in-scope fns
(unit + imported std) whose declared **first param type matches** the receiver's static
type (subject-first stdlib convention, ADR-0117 — the match is by declared type, so
`substr(s: Str, ..)` is reachable from a `Str` receiver and nothing else). Resolution
requires **non-Dyn static evidence**; a Dyn receiver is a positioned error whose
teaching text names the pipe (`x -> f(a)`) — the AX0025/dp_msg precedent, upgraded.
- For: serves both epics in one rung; the ADR-0118 ambiguity is dissolved, not dodged —
  the Dyn case that made UFCS "unresolvable-in-principle" is *refused with a rail*, and
  capability receivers keep perform semantics (rule below). The pipe remains the
  gradient-total spelling; methods are its typed-region refinement.
- Against: two spellings for every std call (`substr(s,..)` / `s.substr(..)`) — accepted
  by the epic's premise; and "matching first param" needs fn signatures, which std has.

**Option C — declared `methods for T { }` blocks.** Explicit opt-in inherent-method
declarations; nothing resolves that wasn't declared method-shaped.
- For: smallest collision surface, censusable by grep.
- Against: a third declaration family next to `structure`/`instance` that *duplicates*
  the free fns it fronts (every std method restated); does not unify with bounds — rung
  (c) would still need its own op-call machinery. The unification mandate argues
  directly against it.

**Option D — name-keyed UFCS (`x.f(a)` ⇒ `f(x, a)` type-blind).** Rejected — this is
verbatim the ADR-0118 rejection (Dyn receiver unresolvable between field/perform/call);
recorded here only to keep the decision log linear.

**The collision rules (needed under any option; census in §7):**
1. **Parens split field from method.** `p.norm` is `AField` (parse.ax:556) and stays
   pure field access; `p.norm(args)` is the method/perform slot (:550–555). No
   ambiguity *at parse* — the rule is about name spaces at check:
2. **Field-vs-method name collision** (`struct P { norm: f32 }` + an op/fn `norm`):
   recommend **refuse at the instance/method declaration** ("op `norm` collides with a
   field of carrier `P`") rather than a precedence rule — precedence is where this rots.
   Note there is no working `p.f(x)`-calls-a-fn-valued-field corpus to protect: that
   shape parses as a perform today (1d) and `ACall` callees are names, not expressions.
3. **Capability receivers keep perform semantics.** A receiver that is (or may be) a
   capability — the `with c = H { }` binding, `dp_mark0`-class names — is a directed
   perform, never a method call. Methods resolve only on receivers with *data-type*
   static evidence (struct/enum/`TyApp`/`Str`/`i64`/`f32`/array). The two sets are
   disjoint by construction; the residue (Dyn) refuses with the teaching rail.
4. **Bare-`T` receivers** resolve against the *bound's* ops only (§4) — the il1r cash-out.

---

## 4. F3 — bounds cashing: what `[T: Ord]` buys inside the body

**The surface change that must start existing: op signatures on the structure decl.**
Today a structure body admits only laws (parse.ax:1097–1098 — signatures skipped). The
rung adds `op(a: T, b: T) -> Bool`-shaped signature clauses, recorded under a **sparse**
`@sops:S` key (`[[opname, [param-ty-texts], ret-ty-text], ..]` — `T` is the structure's
implicit carrier variable). Sparsity is mandatory (the ADR-0129 measured +45%
self-compile tax on per-fn keys); a signature-free structure records no key and every
existing path is byte-identical (the ldefect e1 discipline).

**What the bound buys at check:** inside `fn f[T: Ord](a: T, b: T)`, the op names of
`T`'s bounds become callable: `ub_defined` (verify.ax:745) learns bound-scoped op names
(the `bound` param it already threads is the natural carrier), and `tc_call` types
`less(a, b)` from the `@sops:` signature with `T` substituted — the same tyx_bind
substitution engine the rung (a) work built. Sub-fork on signature strictness:
- (i) **typed signatures required** (RECOMMENDED) — op calls in bounded bodies are fully
  typed; a wrong-typed use dies positioned at check;
- (ii) untyped `op(a, b)` name-lists permitted, typing `TyAny` — cheaper to parse,
  but it makes the bound buy *name resolution only*, and instance-body checking (§6 F6)
  loses its reference signature. Refused signatures teach toward (i).

**What the call-site obligation discharges:** nothing new — the existing membership gate
IS the discharge: `tc_call`'s subst → `membership_reason` → `@instance:S:ck` existence
(typeck.ax:586/1258–1270), with law discharge already performed at the instance
declaration. This is the ADR-0129 obligation-channel posture (a facet of the walk
already paid for, not a new walk): the bound is the *license* to call ops; the instance
existence check at the concrete call site is the *discharge*; the laws are the
*evidence* the instance carried in. What rung (c) adds at the call site is selection
(which instance body), and that rides F1's machinery off the same subst.

**The il1r wording caveat (flag for the ADR):** the landed teaching text promises "a
bound on `T` (rung c) is how **fields** arrive on type parameters" (typeck.ax:1777).
Structures declare *ops*, not fields — rung 1 cashes the promise as **op calls (method-
or free-spelled) on bounded `T`**, not literal `x.f` field syntax (which would need
structure-declared accessors — not in ADR-0072's vocabulary). Either the teaching text
amends to "…is how *operations* arrive…" (sanctioned diagnostic change, pinned), or the
ADR records field-style accessor ops as a named follow-on. Recommend the wording
amendment; the critic should probe whether any pin hangs on the current bytes
(polydata_tests' il1r pins do — a sanctioned update).

---

## 5. F4 — the scope fences

- **Runtime/Dyn dispatch: OUT.** The epic letter says static now, runtime later ("L
  runtime later"). A Dyn receiver at a method site is a positioned refusal with the pipe
  rail — never a silent tag-dispatch (that is the later rung's design, with its own
  Boundary story).
- **HKT: OUT** (rung (d), after the DL first wave).
- **Operator overloading via structures: OUT of rung 1, named follow-on.** The Complex
  example wants `cadd` to become `a + b` eventually (an `instance Add[Complex]`-class
  story). Recommend the fence because: the arith operators lower through the tag-total
  `ax_arith_*` dispatchers whose mixed-type fall-throughs were the artex-wr0n silent-
  divergence bug — retargeting `+` by static type needs its own census on the hottest
  operator in the corpus, its own tier-parity proof, and its own interaction with the
  float-evidence emit path. Rung 1 gives Complex `a.add(b)` (an ordinary instance-op
  method); the `+` retarget is one bead, cleanly separable, and this brief's F1-B
  machinery (typeck-resolved rewrite) is exactly what it would ride — nothing forecloses.
- **Instance carriers stay bare names in rung 1.** `instance S[Pair[i64]]` (an applied
  carrier text) stays unparseable (parse.ax:1053) and `carrier_key` stays head-keyed
  (typeck.ax:1254). The dispatch *key format* is `ty_render` text so per-instantiation
  instances can land compatibly later; the reserved heads `Array`/`Vec`/`Mat`/`Field`
  (ADR-0130 owner decision 2) are legal carriers only as the bare names they already are.
- **Named method values (`let f = p.norm`): OUT** — `p.norm` stays field-only (§3 rule 1).
- **The selfhost unit spells no methods** (the ADR-0112 fixpoint posture): rung 1's
  compiler source stays method-free, so the marker/rewrite never fires compiling the
  compiler and the fixpoint anchor is undisturbed until the surface is proven.

---

## 6. Discovered forks

**F5 — shared generic bodies: dispatch without monomorphization.** Inside
`fn fold[T: Monoid](xs: ..) { .. combine(acc, x) .. }` the carrier is bound per *call of
fold*, but the body is ONE shared lowering (ADR-0129/0130 reject mono). Options:
- (a) **Evidence-passing (RECOMMENDED):** the F1-B rewrite appends the selected
  instance's synthesized `$`-fns as hidden **function-reference** arguments at each
  concrete call site, and rewrites the body's op calls to calls through those params.
  This is dictionary-passing riding two landed facts: the ADR-0129 N3 evidence precedent
  (real params appended at elaboration — tier parity by construction) and the CONTEXT.md
  function-reference guarantee (captures nothing, lowers to a plain code pointer, zero
  machinery — works identically on eval/vm/native/jit). The permissive floor is
  preserved: an un-inferred `T` imposes no obligation and passes no evidence (the call
  is refused only if the body's ops are actually reachable — mirror of today's
  membership gate).
- (b) Runtime tag dispatch inside one synthesized `$dispatch` fn per op — drifts into
  the deferred runtime rung and couples check verdicts to runtime tags; refuse for rung 1.
- (c) Restrict rung 1 to concrete-receiver method calls only (no op calls in bounded
  bodies) — abandons the F3 half of the mandate; only acceptable as a slice boundary
  *inside* the rung (methods first, evidence second), not as the design.

Note the fn-ref ABI question for the critic: called-through-param fns are ALam/closure
territory on some tiers — the N3 pins say real params thread everywhere, but fn-refs as
args have their own arity/JIT-gate story (the `ar < 7` install gate, call6 ceiling) to
probe.

**F6 — instance op bodies become typechecked, a flip class to sanction.** Today
`@iops:` bodies are only LNF-inlined into laws (1b) — nothing typechecks them as code,
so a well-lawed-but-ill-typed body is representable. Synthesizing them into `$`-keyed
fns (F1) makes them ordinary checked fns *for free*: with `@sops:` signatures (F3-i)
each `$im$S$Carrier$op` gets real param/return types (carrier substituted). Consequence:
previously-accepted garbage instances newly die at check — a flip in the same moral
class as ADR-0130's Q9 hard flip (what they do today is not behavior worth preserving),
but it must be *named in the ADR and pinned*, and the critic must measure whether any
existing test/tour instance trips it.

---

## 7. Open questions for the critic (probe list)

The gate-holder holds the toolchain; these are the probes to fire when it frees.

1. **The field-vs-method grammar collisions (mandated).** Probe today's exact behavior,
   per tier, of: `Complex(1.0,2.0).norm()` (expect check AX0025); `fn f(p: Complex) {
   p.norm() }` (expect check-clean, runtime death — confirm the eval `perform_directed`
   spelling and exit); `p.norm` where `norm` is a real field (works) and where it is not
   (tc_field error bytes); a struct whose field name equals a declared instance op name
   (build the §3 rule-2 collision minimally); `with c = H { c.op(x) }` where `op` also
   names an in-scope fn with a matching first param (rule 3's disjointness — is the
   capability evidence actually decisive in dperf/typeck order?); `xs.filter(f)` on a
   list literal (the vkj8 pin — dp_nocap_call covers `list`/`push`, confirm).
2. **The @iops: check-tier story (mandated).** Probe `instance Monoid[i64] {
   combine(a,b) = a + "x"  unit() = 0 }` today: accepted? what does lk_lnf do with an
   AStr operand? Then probe a body calling an undefined fn, and a body performing an
   effect op — what would F6's synthesized-fn checking flip, and do trait_tests /
   epslaw_tests / ldefect_tests pins survive byte-identical when `@sops:` is absent?
3. **The AD/quantum consumers as method users (mandated).** Rewrite a `quantum.ax`
   excerpt under F2-B (`a.add(b)`, `q.norm()`, `psi.measure(seed)` — does the
   first-param-match rule reach the S4 free fns as written, or do their `Dyn`-typed
   accessors (`cre(a: Complex) -> Dyn`, quantum.ax:35) fall outside typed resolution?);
   sketch the AD handler loop (autodiff brief F1's nested `with` regions) mixing
   directed performs and method calls in one body — is §3 rule 3 statable as a one-line
   judgment there, or does handler-heavy code create receivers whose capability-ness is
   undecidable at check?
4. **dp_msg staleness.** Under any accepted option the AX0025 teaching text
   (typeck.ax:1968–1970) becomes partially wrong ("to call the function `op`, write
   `op(<receiver>, ..)`" — the method spelling becomes right). Sanctioned re-wording +
   pin updates; enumerate which diag_tests pins move.
5. **Key coherence.** Probe that F1-B's selection key and the membership gate's
   `carrier_key` can never disagree at rung 1 (both head-keyed) — and construct the
   first program that would force the ty_render upgrade (a `Pair[i64]`-vs-`Pair[Str]`
   instance pair), to be refused with a positioned "instances name bare carriers" error,
   not silently first-match.
6. **F5's fn-ref evidence ABI.** A bounded fn whose evidence pushes it past the JIT's
   arity gates; recursion threading evidence args; the VM tier's fn-ref call path.
7. **Fixpoint exposure.** Confirm the selfhost unit contains zero `.name(args)`
   receivers that are not real directed performs (grep-census), so the parse-tier
   marker is fixpoint-invisible until typeck rewrites fire on user code only.

---

## 8. The census obligation

The rung inherits three freeze disciplines, all active simultaneously:

- **The struct corpus freeze** (polymorphic-data-types-options.md §5 / ADR-0130 a1
  freeze set): tour 03, structlit/widector/widectordyn/stmt/diag/interp/natdim tests,
  polydata_tests' 20 pins, `typeck_demo` output **byte-identical** — field access, ctor
  inference, and the il1r diagnostics must not move except the §4 sanctioned wording
  amendment (each moved diagnostic named in the ADR and re-pinned).
- **The trait_tests law pins** (bounds wellformedness, membership dispatch incl. the
  permissive un-inferred case, exact + approx law discharge verdicts and their exact
  diagnostic substrings) stay green unmoved; the ADR-0131 chain (ldefect_tests 10 fns,
  epslaw_tests 11 fns — report BYTES pinned) byte-identical, since scan_iops and the
  eps.ax inliner both read the records this rung extends. `@sops:` must be sparse and
  additive: no clause ⇒ no key ⇒ byte-identical paths (the e1 discipline).
- **Zero verdict flips outside the sanctioned new-surface class**, enumerated: (i)
  `x.f(args)` on receivers with data-type static evidence — today check-AX0025 or
  runtime death — newly resolves (or newly refuses with the method-aware message); (ii)
  bare op calls in bounded bodies — today resolver-unbound — newly resolve; (iii)
  instance op bodies newly typechecked (F6, the named flip); (iv) the dp_msg/il1r
  wording amendments. Everything else — every existing verdict, every rendered
  diagnostic, every runtime output — byte-identical, probed per the a1 method
  (verdict+diagnostic diff over the freeze corpus).
- **Process:** fixpoint gen2 == gen3 per slice + the re-bless rule (parse.ax/typeck.ax
  are both touched — gen2-perturbing); `ax fmt --verify` round-trips the new structure
  signature clauses; tree-sitter grows the method-call form under corpus-check; a
  dyn-twin per native pin (the slicingdyn/tostrdyn shape) for every new method-call
  behavior.

---

## 9. Recommendation summary

| Fork | Recommendation |
|---|---|
| F1 resolution locus | **B** — typeck-resolved rewrite on the ev_walk seam; backends see plain `$`-keyed fn calls |
| F2 method surface | **B** — instance ops first, typed-receiver first-param free-fn resolution second; Dyn refuses with the pipe rail; collisions refused at declaration; capabilities keep perform semantics |
| F3 bounds cashing | typed op signatures on `structure` (sparse `@sops:`); bound ⇒ ops callable in body; discharge stays the existing membership gate; il1r text amended fields→operations |
| F4 fences | runtime dispatch / HKT / operator overloading / applied-carrier instances / method values all OUT; each named with its follow-on seam |
| F5 shared bodies | evidence-passing via fn-reference args (the N3 precedent); no mono, no tag dispatch |
| F6 instance-body checking | accept the flip, name it in the ADR, pin it (the Q9 hard-flip precedent) |

*When the owner decides, the decisions become an ADR (citing and scoping ADR-0118 per
the ADR-0128 header note) and this brief is superseded.*

---

## 9. The critic's findings (2026-08-17, probes /tmp/critmeth at 52259ab) — VERDICT: architecture survives, two recommendations broken as written

Where this section contradicts §§0–8, this section wins. Probe artifacts /tmp/critmeth/.

**Confirmed:** F1-B's seam + post-inference resolution (generic-return receivers resolve);
@sops: genuinely additive (op signatures parse-and-ignore today); F6's never-typechecked
fact + the poison-path mechanism (ill-typed/undefined-fn/perform-shaped op bodies all
silently accepted — "poison never witnesses"); the parens rule survives every collision-
matrix cell grammatically; fixpoint invisibility (zero method-shaped receivers in
selfhost).

**Broken as written:**
- **F2-B's Dyn-refusal rail is unimplementable**: capability-ness is type-invisible
  (AWithCap binds TyAny), and diag_tests PINS the Dyn-param capability as lenient — the
  rail contradicts a pinned test and a live example. Amended rule: dp_nocap-PROVABLE
  receivers refuse; the TyAny residue keeps gradual perform semantics.
- **F6's "garbage-only flip" census is FALSE**: scalar f32 arithmetic is a check ERROR
  today (artex-s6rm), so typed carrier-substituted signatures detonate 18+ pinned lawful
  f32 instances incl. the ADR-0131 byte-pinned ε chain, plus trait_tests' pinned Str
  instance (unit() = a, unbound). The F6 decision must pick: scalar-f32 typing first /
  carrier-conditional checking / an explicit exemption.
- **F5's blockers unnamed**: artex-wnuk is live (rowed fn-refs die at clang) — F5 works
  only if $im$ fns are provably effect-free, which requires F6's checking FIRST; and
  typeck.ax:1833's dim-generic fn-ref refusal must extend to bounded fns.
- **A4**: substr has NO declared signature anywhere (builtins are name-sets) — the
  s.substr promise needs a builtin-signature surface or std wrappers, a new surface; and
  xs.map is UNSERVABLE (Dyn lists, Dyn-first-param std fns) — stop citing it.
- **A5**: applied carriers are NOT unparseable — they silently head-truncate and
  overwrite (**artex-4fuz** filed). The refusal is a new sanctioned flip for the census.
- Also filed: **artex-1x3e** (interp perform-death exits 0).

**Owner forks:** (1) Dyn-residue semantics (gradual-perform, pin-protecting, vs a
capability-type rung); (2) F6 scope vs the f32 corpus (the three-way); (3) the builtin-
signature surface / list-methods deferral; (4) applied-carrier refusal in-rung vs
deferred; (5) F5 sequencing (F6-first + the :1833 extension).

---

## 10. DECIDED (2026-08-17, owner walkthrough — the §9 forks, synthesized)

1. **Dyn residue: the amended rule NOW + capability types LATER, sequenced.** Provably-
   non-capability receivers refuse with the teaching rail; the TyAny residue keeps
   gradual perform semantics (the pinned leniency protected). Capability-ness becomes
   type-visible on the already-named tail-capability-object rung (evidence-passing §8.4's
   grade-carried escape annotation) — the residue shrinks monotonically as it lands.
2. **F6 = the beeline: artex-s6rm is a PREREQUISITE SLICE (scalar float typing — the
   root defect), with carrier-conditional checking as the MECHANISM** — where the
   carrier's types resolve, bodies typecheck; post-s6rm that is full checking everywhere,
   automatically, no exemption clause ever written. The methods rung gates on the s6rm
   slice.
3. **Builtin signatures: a typeck-INTERNAL name→signature map lands in-rung** (no new
   user surface — builtins are compiler-known); s.substr-class resolves directly; std
   wrappers only where renames are wanted; list methods explicitly deferred until lists
   are typed.
4. **Applied-carrier refusal (4fuz) lands in-rung** — instance identity trustworthy
   before dispatch keys on it; real applied-carrier keys via ty_render stay the named
   follow-on. F5 sequencing settled by probe: F6-first + the typeck.ax:1833 refusal
   extension are prerequisites for fn-reference evidence args.

ADR follows. Slice order across both campaigns: byaf gate slice + s6rm slice (the two
prerequisites) → evidence-passing rung 1 → the methods rung.
