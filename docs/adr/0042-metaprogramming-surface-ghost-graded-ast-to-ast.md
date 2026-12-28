---
status: accepted
---

# Metaprogramming surface: macros as ghost-graded Ast→Ast, quasiquotation, string-literal macros

> **Changed by ADR-0244 (2026-12-27).** A template macro is a named expression with holes, called as
> `name(..)` and replaced in the source before every check. The function from code to code stays the plan for
> macros that compute, over a public description instead of the compiler's own tree.

A macro is a **compile-time function `Ast → Ast`** whose effect is **`ghost`-graded** — it runs
during compilation and is **erased** from the runtime (artex-bxz). Macros are written in Artex over
the *same AST the self-hosted compiler already manipulates* (`ast.ax`'s `AE`/`APat`/`AArm`), with
**quasiquotation** for constructing/destructuring that AST ergonomically, and **string-literal
macros** for embedded DSLs. Hygiene is a separate concern (ADR-0043).

## Context

Artex already has the two prerequisites for first-class metaprogramming:

1. **A reified AST in the language.** The self-hosted compiler (`compiler/selfhost/*.ax`) builds and
   transforms `AE` values; a macro is just another such transform. We don't need a *new* macro AST —
   macros operate on the existing one.
2. **Grades as the erasure mechanism.** `ghost` (≡ `gr[0]`, ADR-0002/0008) already means
   "static, compiled away, no runtime residue." A macro is exactly a `ghost`-graded, compile-time
   computation — the same grade-as-selector that erases ghost capabilities erases macro expansion.

What's missing is the *surface*: how a macro is declared, invoked, and how it names AST fragments.

## Decision

**1. A macro is a `ghost fn` from AST to AST, run at compile time.** Declared like a function but
graded `ghost` and operating on the AST type:

```
ghost fn unless(cond: AE, body: AE) -> AE { quote( if !$cond { $body } ) }
```

It runs during a dedicated **expansion phase** (after parse, before typecheck), is **erased**
(no runtime residue — the grade guarantees it), and is itself ordinary Artex (so the full language,
incl. the self-hosted AST library, is available at compile time — "the compiler's evaluator is the
macro evaluator", reusing `eval.ax`).

**2. Quasiquotation builds and matches AST.** `quote( … )` is an `AE`-valued literal; `$e` splices an
`AE` in, `$pat` (in a `match`/pattern position) destructures one. Quasiquote desugars to `AE`
constructor calls (`AAdd(...)`, `AIf(...)`, …) — it is sugar over the existing enum, not new core.
So `quote(a + b)` ≡ `AAdd(quote(a), quote(b))`, and `$x` is a hole filled by the `AE`-typed `x`.

**3. Invocation: `@macro(args)` (already parsed) for item/expr macros; string-literal macros for
DSLs.** `@unless(c, e)` expands at the call site. A **string-literal macro** `name"…raw…"` hands the
*raw, unparsed string* to a `ghost fn name(src: Str) -> AE`, so an embedded DSL (SQL, a regex, a
shader) parses itself into Artex AST — leveraging that parsing-a-string-to-AST is exactly what the
self-hosted parser already does. (`@macro` is in the parser today as a driver construct.)

**4. The phase distinction is a grade, not a new modality.** Compile-time (`ghost`) vs run-time is
the *same* gradient axis as everywhere else; a macro can call any `ghost`-or-below function, and the
result must be `ghost`-erasable. This keeps metaprogramming inside the one grade discipline rather
than a bolted-on macro language (the Lisp/Rust-`macro_rules` split is avoided — macros are *Artex*).

## Consequences

- **Macros are Artex, over Artex's AST, run by Artex's evaluator.** No second language; the
  self-hosted `parse.ax`/`eval.ax`/`ast.ax` are the macro substrate. This is a payoff of self-hosting.
- **Erasure is grade-guaranteed.** A macro leaving runtime residue is a grade error, not a footgun.
- **Hygiene is required and is its own decision** — naive `quote`/splice captures variables; ADR-0043
  fixes this with scope-sets. This ADR's surface is unsound *without* ADR-0043.

### Honest limits / open

- **Phase separation & staging.** A clean compile-time/run-time split (what may a macro observe?
  only syntax, or also types?) needs pinning — start syntax-only (`AE → AE`), defer type-aware
  (typed/elaborator) macros.
- **Termination/effects of expansion.** Macro evaluation can diverge or perform effects; the
  expansion phase needs an effect/fuel discipline (a macro is `ghost` but may still loop).
- This ADR is a **surface decision**, not an implementation; expansion-phase wiring + quasiquote
  desugaring are follow-ups.

See ADR-0043 (hygiene), ADR-0002/0008 (grades/`ghost`), ADR-0013 (the self-hosted AST as enums).
