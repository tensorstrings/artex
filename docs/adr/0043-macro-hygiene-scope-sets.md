---
status: accepted
---

# Macro hygiene: scope-sets over the regular AST

> **Replaced by ADR-0244 (2026-12-27).** The promise stays, hygiene both ways and by default. It is kept with
> closures over the parser's scopes, not with scope sets, and there is no marked escape.

Macro expansion (ADR-0042) is made **hygienic** by the **scope-set** model (Flatt, *Binding as Sets
of Scopes*, POPL 2016): every identifier carries a set of **scopes**, binding resolves by
most-specific scope-set match, and each macro expansion stamps a **fresh scope** on the syntax it
introduces (artex-z54). This runs over Artex's *regular* AST — identifiers gain a scope-set field;
no separate "syntax object" tower.

## Context

ADR-0042 makes a macro a `ghost fn AE → AE` with `quote`/splice. Naively, that is **unhygienic**:

- a name a macro *introduces* (a temporary `let t = …`) can **capture** a user's `t` at the call
  site;
- a name from the *call site* spliced into the macro can be **captured** by a binder the macro
  introduces.

Both are the classic macro-capture bugs. Hygiene resolves identifiers by *where they were written*
(macro body vs. call site), not by raw spelling.

## Decision

**Adopt scope-sets (Flatt 2016) — the modern, composable hygiene algorithm — over the existing AST.**

1. **An identifier is `(symbol, scope-set)`.** `AVar`/binders carry a set of integer scope tags. (A
   small addition to `ast.ax`'s identifier representation; the rest of the AST is unchanged — this is
   *not* a parallel "syntax object" datatype, unlike Scheme's traditional `syntax-rules` impl.)

2. **Lexical scopes add a scope.** Entering a `let`/`fn`/block adds a fresh scope tag to the names
   bound and used there.

3. **Each expansion adds a fresh "macro scope".** When `@m(...)` expands, every piece of syntax the
   macro *introduces* gets a fresh macro-scope stamp; syntax *passed in* (the call-site args) does
   not. So introduced names and call-site names live in different scope-sets even when spelled alike.

4. **Binding resolves by the largest scope-set subset.** A use resolves to the binder whose scope-set
   is a subset of the use's and is maximal — so a use "sees" the binder written in the same scope
   (macro-body binder for macro-introduced uses; call-site binder for call-site uses). This is the
   single rule that delivers both directions of hygiene.

5. **`quote` stamps; explicit unhygienic escape is opt-in.** Quasiquoted syntax is born in the
   macro's scope (hygienic by default). Deliberate capture (e.g. an anaphoric `it`) is an explicit,
   marked operation (`datum->syntax`-style), never the default.

## Why scope-sets (over alternatives)

- **vs. `syntax-rules` renaming / mark-and-rename (Kohlbecker):** scope-sets compose cleanly under
  nested/recursive expansion and definition contexts, where mark-based schemes get fragile. It is the
  algorithm Racket converged on after decades.
- **vs. gensym-only:** gensym prevents macro→user capture but not user→macro; scope-sets handle both,
  uniformly.
- **vs. a separate syntax-object AST:** scope-sets are a *field on identifiers*, so Artex keeps one
  AST — macros, the compiler, and `eval.ax` all see the same `AE`. Fits the self-hosting story.

## Consequences

- **Hygienic by default, capture by explicit opt-in** — the safe default with an escape hatch.
- **One AST.** Identifiers grow a scope-set; `parse.ax`/`eval.ax`/`emit.ax` are otherwise unchanged
  (they ignore scope-sets outside resolution). A self-hosted hygienic expander is then plausible.
- **Resolution moves into name lookup.** Variable resolution becomes scope-set-aware (a change to how
  `scope`/`ftable` lookups key names) — the main implementation cost.

### Honest limits / open

- **Performance:** scope-sets can grow; Racket uses interning/pruning — needed if expansion is heavy.
- **Interaction with the grade/effect system:** a macro-introduced binder that is graded
  (`lin`/`ghost`) must carry its grade through expansion — unstudied here.
- **Implementation deferred:** this is the hygiene *model* decision; the scope-set field, the
  fresh-scope-per-expansion stamping, and scope-set-aware resolution are follow-ups (gated on the
  ADR-0042 expansion phase existing).

See ADR-0042 (the macro surface), ADR-0013 (the AST as enums).
