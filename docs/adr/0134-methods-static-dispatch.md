<!-- fable-5 · 2026-08-17 · context: epics artex-v4dh (surface ergonomics campaign D) +
     artex-0znw rung (c) — ONE design, recorded on both beads, because a method call
     p.norm() and a bounded generic fn f[T: Ord] calling less on T are the same resolution
     question. Produced by the options brief docs/design/methods-dispatch-options.md (whose
     §9 critique-findings section supersedes §§0–8 where they conflict) and one adversarial
     critic (probes /tmp/critmeth at 52259ab, verdict ARCHITECTURE SURVIVES, TWO
     RECOMMENDATIONS BROKEN AS WRITTEN): confirmed the F1-B seam + post-inference resolution
     (generic-return receivers resolve), @sops: genuinely additive, F6's never-typechecked
     fact + the poison-path mechanism, the parens rule across every collision-matrix cell,
     and fixpoint invisibility (zero method-shaped receivers in selfhost); BROKE F2-B's
     Dyn-refusal rail (capability-ness is type-invisible — AWithCap binds TyAny — and
     diag_tests PINS the Dyn-param leniency) and F6's "garbage-only flip" census (scalar f32
     arithmetic is a check error today, artex-s6rm, so typed carrier-substituted signatures
     would detonate 18+ pinned lawful f32 instances incl. the ADR-0131 byte-pinned ε chain);
     filed artex-4fuz (applied carriers silently head-truncate, last-wins) + artex-1x3e
     (interp perform-death exits 0); named artex-wnuk + typeck.ax:1833 as the F5 blockers.
     The §9 forks were walked with the owner on 2026-08-17 and synthesized as the brief's
     §10. Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-17, M0–M3 all landed — M0 (7839c05): TyF64 scalar
  float typing, artex-s6rm closed, zero unsanctioned flips; M1 (91cf27a): @sops signatures
  + carrier-conditional body-checking wired before law discharge (the beeline cashed: the
  ε-chain's bodies CHECKED with report bytes identical), applied-carrier refusal
  (artex-4fuz closed), interp perform-death exits nonzero (artex-1x3e closed); M2
  (65aa3d9): the method rewrite — instance ops → subject-first fns → the builtin map,
  \$im\$ synthesized fns on the ev_walk seam, all four engines see plain calls, AX0025
  narrowed to TyAny receivers, the collision matrix fully pinned (+ the scan_sig
  multi-signature parser fix); M3: bounds license ops on bare-T receivers, call-site
  membership discharge pinned, dispatch via cached rewrite-tier \$sp\$ specialization —
  the two-carrier proof (i64 42 / f32 3.75 through one generic body), il1r's teaching
  text cashed. Named limits: native \$sp\$/\$im\$ execution awaits F5 (artex-wnuk +
  typeck.ax:1833); let-aliased bare-T receivers stay gradual; float carrier keys exact
  (f64 literal ↛ f32 instance). Rung (c)'s static half recorded on artex-0znw. Campaign
  complete.
---

# Methods on core types + static dispatch: one resolution engine, typeck-rewritten to `$`-keyed fns

`s.substr(0,3)` / `p.norm()` (the ergonomics epic's opening directive) and
`fn fold[T: Monoid](..)` calling `combine` on `T` (staircase rung (c)'s charter — ops
become callable, instances resolve at call sites) are answered by ONE mechanism: typecheck
resolves the receiver/carrier's static type, selects the instance by its key, and rewrites
the site to a synthesized `$`-keyed fn call every backend sees as an ordinary `ACall` —
zero lowering in any engine, which is exactly what the inventory demands (zero exists).
Per the ADR-0128 header note this ADR **cites and scopes ADR-0118's UFCS rejection**:
every resolution here runs on *static* evidence only; `->` stays the universal Dyn-safe
spelling; nothing reintroduces type-blind name-keyed rewriting (the brief's option D
exists in the record only as rejected). The syntax slot is sanctioned new surface:
`x.f(args)` on a non-capability receiver is check-AX0025 or runtime death today — nothing
that *works* spells it — while directed performs on real capabilities keep their meaning.

## Decision

### The four owner decisions (2026-08-17, §10 verbatim, synthesized from the §9 forks)

> 1. **Dyn residue: the amended rule NOW + capability types LATER, sequenced.** Provably-
>    non-capability receivers refuse with the teaching rail; the TyAny residue keeps
>    gradual perform semantics (the pinned leniency protected). Capability-ness becomes
>    type-visible on the already-named tail-capability-object rung (evidence-passing §8.4's
>    grade-carried escape annotation) — the residue shrinks monotonically as it lands.
> 2. **F6 = the beeline: artex-s6rm is a PREREQUISITE SLICE (scalar float typing — the
>    root defect), with carrier-conditional checking as the MECHANISM** — where the
>    carrier's types resolve, bodies typecheck; post-s6rm that is full checking everywhere,
>    automatically, no exemption clause ever written. The methods rung gates on the s6rm
>    slice.
> 3. **Builtin signatures: a typeck-INTERNAL name→signature map lands in-rung** (no new
>    user surface — builtins are compiler-known); s.substr-class resolves directly; std
>    wrappers only where renames are wanted; list methods explicitly deferred until lists
>    are typed.
> 4. **Applied-carrier refusal (4fuz) lands in-rung** — instance identity trustworthy
>    before dispatch keys on it; real applied-carrier keys via ty_render stay the named
>    follow-on. F5 sequencing settled by probe: F6-first + the typeck.ax:1833 refusal
>    extension are prerequisites for fn-reference evidence args.

### F1-B — the resolution locus: typeck-resolved rewrite on the `ev_walk` seam

Parse keeps a neutral marker; typecheck resolves the receiver's `Ty`, selects the
instance by its key, and a typeck-owned rewrite pass (the `elaborate_evidence`/`ev_walk`
seat, typeck.ax:2197/2124 — the ADR-0129 N3 precedent that type-needing resolution can
land as an elaboration-seated rewrite) rewrites the site to a synthesized `$`-keyed fn
call (`$im$S$Carrier$op`, the established `$`-delimited convention a user program cannot
spell). ONE resolution engine — typeck already infers receiver types, `TyApp` binds, and
bound substs (tc_call:578-586); diagnostics ride the positioned `tc_diag` machinery;
eval/vm/llvm/jit see ordinary calls of ordinary fns, so grades/VC/verify treat them as
the plain fns they are. **The §9 caveats are normative:** the empty-evmap early-exit must
NOT skip the method pass (the rewrite fires even when no nat evidence exists); lambda
params type `TyAny` (a lambda-param receiver is Dyn residue, decision 1's gradual arm);
and N3's pre-rewrite-typing ordering discipline extends to this pass — resolution runs
after inference (post-inference resolution is what makes generic-return receivers
resolve, critic-confirmed), before the grade-walk consumers that need callee names.
Options A (a second, weaker resolution engine at elaboration — the ADR-0129 N2
two-shadow-systems failure) and C (four engines learn a side-table lowering) are recorded
rejected.

### F2 as amended — the callee set, the parens rule, the Dyn residue

One ordered callee set for `x.f(args)` on a receiver with data-type static evidence:
(1) **instance ops** for the receiver's carrier key; (2) **in-scope fns whose declared
first param type matches** the receiver's static type (the subject-first ADR-0117 stdlib
convention — `substr(s: Str, ..)` reachable from a `Str` receiver and nothing else),
extended per decision 3 by the **typeck-internal builtin name→signature map** so the
`s.substr(0,3)`-class resolves directly with no new user surface. **`xs.map(f)` is
explicitly NOT served** until lists are typed (Dyn lists, Dyn-first-param std fns — the
critic's A4: stop citing it). The §9 amendment replaces the unimplementable Dyn-refusal
rail: **dp_nocap-PROVABLE non-capability receivers refuse with the teaching rail; the
TyAny residue keeps gradual perform semantics** — capability-ness is type-invisible today
(AWithCap binds TyAny) and diag_tests pins the Dyn-param leniency, so the rail on the
residue would contradict a pinned test and a live example. The residue shrinks
monotonically when the tail-capability-object rung (ADR-0133 decision 4's grade-carried
escape annotation) makes capability-ness type-visible.

**The parens rule:** `p.f` is `AField` (parse.ax:556) and stays pure field access —
method values (`let f = p.norm`) are OUT; `p.f(args)` is the method-or-perform slot
(:550-555). Grammatically collision-free in every /tmp/critmeth matrix cell
(critic-confirmed). At check: a field-vs-op name collision is **refused at the
instance/method declaration** ("op `norm` collides with a field of carrier `P`") — a
refusal, not a precedence rule, because precedence is where this rots; there is no
working `p.f(x)`-calls-a-fn-valued-field corpus to protect. Capability receivers
(`with c = H` bindings, dp_mark0-class names) keep perform semantics — methods resolve
only on data-type static evidence; the two sets are disjoint by construction.

### F3 — bounds cashing: `@sops:S` typed signatures license op calls

Structure bodies grow `op(a: T, b: T) -> Bool`-shaped signature clauses (today
signatures are skipped, parse.ax:1097-1098 — op signatures exist nowhere), recorded
under a **sparse** `@sops:S` key with `T` the implicit carrier variable — sparsity
mandatory (the ADR-0129 measured +45% self-compile tax on per-fn keys; the ldefect e1
discipline: no clause ⇒ no key ⇒ byte-identical paths). Signatures are **typed**
(sub-fork i): inside `fn f[T: Ord](a: T, b: T)`, the bound's op names become callable —
`ub_defined` learns bound-scoped op names on the `bound` param it already threads, and
`tc_call` types `less(a, b)` from the `@sops:` signature with `T` substituted (the
tyx_bind engine). **The discharge is the existing membership gate, nothing new**: the
bound is the *license* to call ops, `@instance:S:ck` existence at the concrete call site
is the *discharge* (typeck.ax:586/1258-1270), the laws are the *evidence* the instance
carried in; rung (c) adds only *selection*, riding F1-B off the same subst. The il1r
teaching text amends **fields→operations** ("a bound on `T` (rung c) is how *operations*
arrive on type parameters") — a sanctioned diagnostic change; polydata_tests' il1r pins
move with it, named and re-pinned.

### F6 — instance bodies typecheck, carrier-conditionally; the f32 census

Today `@iops:` bodies are only LNF-inlined into laws — never typechecked as code
("poison never witnesses", critic-confirmed: ill-typed, undefined-fn, and perform-shaped
op bodies are all silently accepted). Synthesizing them into `$`-keyed fns makes them
checked fns for free — a flip in the Q9 hard-flip moral class, named and pinned. But the
critique proved the "garbage-only" census FALSE: **scalar f32 arithmetic is a check error
today (artex-s6rm — float operator expressions type as int), so naive typed
carrier-substituted checking would detonate 18+ pinned LAWFUL f32 instances, including
the ADR-0131 byte-pinned ε chain and trait_tests' pinned Str instance (`unit() = a`,
unbound).** Decision 2's mechanism protects them: **carrier-conditional checking** —
where the carrier's types resolve, bodies typecheck; where they do not (pre-s6rm f32),
bodies keep today's behavior. s6rm is the prerequisite slice (M0), and post-s6rm the
conditional becomes full checking everywhere *automatically* — no exemption clause is
ever written into the checker.

### F5 — fn-reference evidence args, gated F6-first (artex-wnuk named)

Shared generic bodies dispatch without monomorphization (ADR-0129/0130's standing
rejection) via **fn-reference evidence args**: the F1-B rewrite appends the selected
instance's `$`-fns as hidden function-reference arguments at each concrete call site and
rewrites the body's op calls to calls through those params — dictionary-passing on the
N3 real-params precedent plus the CONTEXT.md function-reference guarantee (captures
nothing, plain code pointer, identical on every tier). The §9 blockers gate it:
**artex-wnuk is live** (rowed fn-refs die at clang — bare fn-name-as-value is
check-accepted but not natively lowerable), so F5 works only if `$im$` fns are provably
effect-free, which requires F6's checking FIRST; and **typeck.ax:1833's dim-generic
fn-ref refusal must extend to bounded fns**. Both are M3 prerequisites per decision 4.
The permissive floor is preserved: an un-inferred `TyAny` param imposes no obligation and
passes no evidence (trait_tests' pinned permissive case). Runtime tag dispatch (option b)
is refused — it drifts into the deferred runtime rung.

### The fences

- **Runtime/Dyn dispatch: OUT** (the epic letter: static now, "L runtime later") — the
  Dyn residue behaves per decision 1, never a silent tag-dispatch.
- **HKT: OUT** (rung (d), after the DL first wave).
- **Operator overloading via structures: OUT, named follow-on** — `cadd` → `a + b` needs
  its own census on the hottest operator in the corpus (the `ax_arith_*` fall-throughs
  were the artex-wr0n silent-divergence bug); rung 1 gives Complex `a.add(b)`; the `+`
  retarget rides exactly this F1-B machinery when its bead opens — nothing forecloses.
- **Applied carriers: refused in-rung (artex-4fuz)** — today `instance S[Pair[i64]]`
  silently head-truncates to `@instance:S:Pair` and contradictory applied instances
  last-wins overwrite (wrong law-discharge identity today, wrong DISPATCH identity the
  moment rung (c) keys on it). The positioned refusal is a new sanctioned flip; real
  applied-carrier keys via `ty_render` (the dispatch-key format is `ty_render` text
  precisely so they can land compatibly) stay the named follow-on. `carrier_key` stays
  head-keyed; the two keys cannot disagree at this rung (both head-keyed, Q5).
- **Method values: OUT** — `p.norm` stays field-only.
- **The selfhost unit spells no methods** (the ADR-0112 fixpoint posture,
  critic-confirmed zero method-shaped receivers) — the marker/rewrite never fires
  compiling the compiler.

## Slices

Each gated: `rebuild-native.sh` fixpoint gen2 == gen3 + `ax-test.sh` + the re-bless rule
(parse.ax/typeck.ax are gen2-perturbing); per-slice commits; a dyn-twin per native pin
(the slicingdyn/tostrdyn shape).

- **M0 — the s6rm prerequisite (artex-s6rm):** scalar float typing — float-aware operator
  typing under evidence (ASub-and-siblings over float literals stop typing as int;
  `vsqrt(0.0-1.0)` stops being AX0005). Its own gate-holder slice, with a census against
  shapes relying on the error (any pin that asserts the AX0005/AX0006 refusal on float
  operator expressions is a sanctioned move, named and re-pinned; ADR-0131's "f32
  CUSTOMER is rung-(c)-gated" note cashes here).
- **M1 — records + honesty (artex-4fuz, artex-1x3e):** the `@sops:S` sparse signature
  parse (additive — no clause, no key, byte-identical paths); carrier-conditional F6
  body-checking of synthesized `$im$` fns; the applied-carrier positioned refusal (4fuz);
  the 1x3e fix (interp runtime perform-death exits nonzero) so runtime-death pins are
  shell-visible. Pins: the F6 flip class (an ill-typed resolvable-carrier body newly
  dies positioned; the pre-existing lawful corpus survives byte-identical), the 4fuz
  refusal, the 1x3e exit code.
- **M2 — the method rewrite:** the parse-tier marker + the typeck-resolved rewrite
  (F1-B with the §9 caveats), the F2 callee set including the builtin-signature map
  (`s.substr(0,3)` the headline), the parens rule, the declaration-site collision
  refusal, the teaching rails (dp_msg re-worded per Q4 — the method spelling becomes
  right; each moved diag_tests pin named), and the /tmp/critmeth collision-matrix cells
  as seed pins.
- **M3 — bounds cashing (gated per decision 4; artex-wnuk):** op calls under `[T: S]`
  licensed from `@sops:` signatures; fn-reference evidence args at concrete call sites,
  gated on F6-first (landed in M1) + the typeck.ax:1833 refusal extension to bounded
  fns + the wnuk story (lower fn-name-as-value or refuse positioned — never a clang
  link error). The il1r text's promise is cashed here: "a bound on `T` is how operations
  arrive on type parameters" becomes literally true, with the amended wording pinned.

## Acceptance

The brief §8's census obligation as amended by §9, per slice; three freeze disciplines
active simultaneously:

- **The struct-corpus freeze** (the ADR-0130 a1 set): tour 03, structlit/widector/
  widectordyn/stmt/diag/interp/natdim tests, polydata_tests' 20 pins, `typeck_demo`
  output byte-identical — field access, ctor inference, and the il1r diagnostics move
  only via the sanctioned wording amendment, each moved diagnostic named and re-pinned.
- **The law-machinery byte-pins:** trait_tests' law pins green unmoved (bounds
  wellformedness, membership dispatch including the permissive un-inferred case, exact +
  approx discharge verdicts with their exact diagnostic substrings); the ADR-0131 chain —
  **ldefect_tests 10 fns + epslaw_tests 11 fns, report BYTES pinned — byte-identical**,
  since scan_iops and the eps.ax inliner both read the records this rung extends;
  `@sops:` sparse and additive by the e1 discipline.
- **Zero verdict flips outside the sanctioned classes**, enumerated: (i) `x.f(args)` on
  data-type-evidenced receivers (today AX0025 or runtime death) newly resolves or newly
  refuses with the method-aware message; (ii) bare op calls in bounded bodies (today
  resolver-unbound) newly resolve; (iii) instance op bodies newly typechecked where the
  carrier resolves (F6, the named flip, carrier-conditional); (iv) the dp_msg/il1r
  wording amendments; (v) the 4fuz applied-carrier refusal; (vi) M0's float-typing
  moves; (vii) the 1x3e exit-code fix. The diag_tests Dyn-param-capability leniency pin
  is PROTECTED — decision 1's residue rule holds it green unmoved. Everything else —
  every verdict, rendered diagnostic, and runtime output — byte-identical, probed by the
  a1 method (verdict+diagnostic diff over the freeze corpus).
- **Process:** fixpoint gen2 == gen3 + the re-bless rule per slice; `ax fmt --verify`
  round-trips the new structure signature clauses; tree-sitter grows the method-call
  form under corpus-check; a dyn-twin per native pin for every new method-call behavior;
  suite green throughout.
