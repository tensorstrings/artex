# Spike artex-ere — Ode to Lisp

**Result: Artex already independently re-derived Lisp's two crown jewels in stronger, typed/graded form** — conditions/restarts → algebraic effects, special variables → ambient capabilities. The genuine rips are concentrated in the **macro system** (where the Julia-style choice silently inherits Julia's *weak hygiene*) plus a handful of thesis-reinforcing nuggets. One real expressiveness gap vs CL conditions.

## The two crown jewels are already ours (and stronger)

- **Condition/restart system ≅ effects + handlers.** `define-condition`→`effect`, `signal`→perform, `handler-bind`(resume)→**mult-1**, `handler-case`(abort)→**mult-0**, `invoke-restart 'use-value v`→`resume(v)`. Artex **merged CL's two handler macros into one handler form discriminated by the grade** — a strict improvement (typed, the row says what can be signalled, abort/resume lives on the operation's declared ceiling, `Never`⇒mult-0). Pitman's insight — *"an error is just a condition whose handler chose not to resume"* — is precisely **why one row unifies errors + effects** (ADR-0003). Worth crediting in the effects spec.
- **Special/dynamic variables ≅ ambient capabilities.** A dynamic variable *is* a **data-only, ungraded, ambient Capability** — a 2-op `State` effect (`get`/`set`) with a stateful handler; `(let ((*x* v)) …)` = `with x = …{ }`. So **dynamic variables are the concrete dynamic-pole inhabitant of ADR-0009's ambient↔ocap gradient.** A `ghost` dynvar = a compile-time-erased ambient config (a *static* dynamic variable — impossible in Lisp). Per-fiber threading falls out of delimited control + structured concurrency for free (Clojure's `^:dynamic` semantics, no footgun).

## The one genuine expressiveness gap

CL's **`compute-restarts`** — a *late-bound, stack-dependent set of recovery strategies* offered by a **mid-stack** frame to the **top** handler (the three-party signaller / restart-offerer / chooser separation). Effect handlers natively have only **two** parties (perform-site, handler). The static effect row carries *operations performed*, not *recovery strategies on offer*. **Encodable** (a `Recover.offer(List[Restart])` negotiation effect; a `Restart` is a reified mult-1 resumption strategy), but not native — worth documenting as the supported idiom, since users *will* ask "where are my restarts?"

## Macros: the real trade-off (rip without s-expressions)

Artex locked Julia-style `@macro` over a regular AST (no s-exprs, one formatter). Honest accounting:
- **Hygiene is the trap.** Hygiene is *orthogonal* to s-expr-vs-regular-AST (it lives in the binding resolver, not the surface). "Julia-style" silently imports Julia's mediocre `esc`-based partial hygiene. **Top action item: a dedicated scope-set hygiene ADR (Flatt 2016, "Binding as Sets of Scopes") — AST nodes carry scope sets, macro-introduced binders get fresh scopes, hygiene by default + explicit `escape` for anaphoric macros.**
- **Macros = `ghost`-graded compile-time `Ast -> Ast` functions.** Elegant unification: compile-time computation (CL `eval-when`) is *not a new feature* — it's `ghost`-graded ordinary code run during elaboration. The grade selects compile-time vs runtime, the same selector pattern used everywhere.
- **Rip also:** quasiquotation (`quote`/`$`-splice over an `Ast` value type); **string-literal/prefix macros** (`@sql "…"`, `re"…"`) — the formatter-safe path to custom-syntax DSLs (~80% of the value).
- **Accepted losses:** reader macros, Racket `#lang`/language-oriented programming (fights one-formatter/one-surface — DEFER as a manifest/tooling feature, not a reader hack), runtime first-class macros.

## Thesis-reinforcing nuggets

- **Exact/inexact ≡ a defect grade.** Scheme's exact↔inexact is the *same gradient* as the defect-ε story: `exact ≡ defect == 0`; exactness contagion = defect propagation through the quantale. Don't add an `exact`/`inexact` tag — rip **rationals as the `defect=0` field** at the dynamic pole. The dynamic↔typed numeric gradient *is* the exact↔inexact gradient *is* the defect-ε gradient — one mechanism.
- **Condition-system-in-the-debugger (restart-at-the-REPL):** the marquee CL live-dev loop (suspend at the error, pick a restart, resume from the signalling site) is *free* once the restart-set idiom exists — the debugger is just a top-level handler; the grade/region picks interactive-resume (dynamic pole) vs abort (sealed/AOT pole).
- **CLOS:** rip the MOP's *reflectiveness* (structures describing structures = ADR-0005's first-class V-structures), reject its *globality* (global generic-function coherence conflicts with "many V coexist"). Method combinations (`:around`/`:before`/`:after`) are expressible as effects (`:around` = a handler wrapping `resume`).

## Confirmed rejections (Lisp evidence supports the existing call)

- **Delimited control over `call/cc`** (ADR-0002/0006) — vindicated; the Scheme community itself drifted from undelimited `call/cc` toward `shift`/`reset` + multi-prompt. Artex's evidence-passing multi-prompt is the mature endpoint.
- **No s-expressions / one formatter** (ADR-0007) — confirmed, eyes open about the `#lang` loss.

## Recommended ADRs / amendments (filed as beads)

- **New ADR** — macro hygiene model (scope-sets over the regular AST). *Non-negotiable.*
- **New ADR** — metaprogramming surface: macros as `ghost`-graded `Ast->Ast` + quasiquotation + string-literal macros (records the reader-macro/`#lang` rejection).
- **Amend ADR-0009** — dynamic variables as the data-only ambient inhabitant; `dynvar` sugar; per-fiber threading.
- **Effects spec** — credit the CL-condition lineage + the mult-0/mult-1 unification claim; document the three-party recovery idiom + `Recover.offer` for late-bound restart sets (the one gap).
- **Value-model/verification** — exact↔inexact ≡ `defect=0`; rationals as the `defect=0` field.

## Key sources

- Pitman, *Condition Handling in the Lisp Language Family* (1988/2001); CLHS ch. 9; Seibel, *PCL* ch. 19.
- Kohlbecker et al., *Hygienic Macro Expansion* (LFP 1986); Dybvig et al., `syntax-case` (1992); **Flatt, *Binding as Sets of Scopes* (POPL 2016)**.
- Julia Manual — Metaprogramming (`@macro`, `quote`/`$`, `esc`, non-standard string literals).
- Felleisen et al., *A Programmable Programming Language* (CACM 2018) — `#lang`.
- Kiczales et al., *The Art of the Metaobject Protocol* (1991). R7RS §6.2 (numeric tower). Felleisen, *First-Class Prompts* (POPL 1988) — delimited control.
- Clojure — Vars / `binding` / transducers; Findler & Felleisen, *Contracts for Higher-Order Functions* (ICFP 2002, blame).
