<!-- fable-5 · 2026-07-29 · context: epic artex-vglz. Produced by a research wave (corpus
     survey: 860 manual i+1 advances, 605 state-threading fns, ~40 reinvented fold kernels;
     prior art: Rust/Clojure/Koka/Gleam/Roc/Dafny/Whiley; ADR constraint sweep) followed by
     two adversarial design reviews (compiler feasibility; semantics). Owner calls recorded
     here: var/:= spelling, statement-class loops, FULL break/continue via the abort thread
     (no v1 restriction), slice order. ADR-0056's Q1 names "the region/heap ADR" as its
     blocker — this ADR is the first rung of that answer; shared/aliased heap state remains
     ADR-0053's deferred hard rung. -->
---
status: accepted
---

# Iteration: rebindable locals (`var`/`:=`) and loops as statements — the state gradient, rung 0

Artex had no loops: every iteration was a hand-written tail-recursive kernel (860 `i + 1`
advance sites; 26 fns threading 7+ params of simulated loop state; a 13-param verifier walk).
The three candidate models — Rust `mut`, Clojure rebinding, Koka state-effect — compile to
the same artifact (a stack slot; an SSA φ-node) and differ only in the account they give.
This ADR ships the rebinding account as **rung 0** of a state gradient and names precisely
what later rungs owe, so they arrive as unlocks, not redesigns.

## Decision — surface

- **`var x := e`** declares a REBINDABLE local. **`x := e`** rebinds it. `let` stays
  single-assignment forever. Glyph algebra: `=` is definition, `:=` is update, `var` is the
  rebindability marker — one meaning per mark, and "where can state change?" is answered by
  scanning for `var`.
  - `var x = e` and `let x := e` are positioned errors with fix-its (AX codes).
  - `x := e` with no `var x` in scope: positioned error + did-you-mean (`var x := e` /
    `let x = e`). `:=` targeting a `let` or a `for` cursor: error naming the fix.
  - **`:=` is a statement, not an expression** — no walrus, no `while x := next()`, and the
    `f(x := 1)` named-argument collision (ADR-0112) is unreachable in valid code. The
    `named_arg_at` guard still gains a `punct:=` lookahead clause so the misparse is a clean
    positioned rejection.
- **Scoping, pinned** (the φ semantics): `:=` targets the nearest enclosing `var`
  declaration of that name; the assigned value flows through joins (if/match arms) to the
  end of the declaring scope. The "fresh binding per `:=`" account holds per program point —
  which is exactly what makes grade-checking fall out (below) — but the join semantics is
  SSA φ, not block-scoped shadowing. `var x := 2` inside a nested block is a genuine shadow
  that dies at the block's end; `:=` always targets the innermost declaration.
- **Loops are a statement class**, joining `let` in block position. There is no Unit type in
  Artex and none is invented; `let y = while .. { }` is a grammar error (clearer than a type
  error). Results flow out through the rebound locals, which remain in scope after the loop.
  The tour's phrase becomes "expressions, plus declarations and loops."
  - `while cond { body }` and `while cond where inv { body }`.
  - `for x in a..b { body }` (half-open) / `for x in a..=b { body }` (inclusive; the `..=`
    spelling is deliberately loud per Rust's `...` regret). `for x in xs { body }` over an
    array-backed list (cursor = element; `get` is O(1)).
  - **Ranges are loop-header syntax only** in v1 — not values (Rust's range-as-struct regret;
    zero corpus demand; the free invariant below needs header-static bounds; syntax→value
    later is additive). `let r = 0..n` errors: "ranges are loop-header syntax". **Bounds are
    evaluated once, at loop entry** — observable (see honesty section), so pinned here.
  - The **`for` cursor is NOT a rebindable**: it is an immutable per-iteration binding.
    Lambda capture of the cursor is legal and is capture-by-value of that iteration's
    binding (the desugar is born on the right side of JS's var-in-for saga). `x := ..`
    targeting the cursor is an error.
  - v1 iterables are the closed set {range header, array-backed list}. The extension fork —
    structural `next() -> Option` protocol vs effect-based generation (yield as an
    Operation, the iterator as a Handler — the Artex-native direction) — is recorded and
    deferred; this ADR pre-commits to neither.
- **`break` / `continue` — full, from day one** (owner call: no tail-only v1). Legal at any
  statement/expression position inside the loop body; lowered through the existing
  effect-abort machinery (the `$ab` thread, ADR-0080/0087 lineage) as loop-scoped aborts:
  `continue` aborts the current iteration to the recur point with the current state;
  `break` aborts the loop to its join with the current state. They do NOT cross a lambda
  boundary (`fn(..) => .. break ..` is a positioned error) and do not cross into a nested
  loop (they bind to the innermost loop). Labels are reserved future surface.
  - **`break v` parses and errors** "break-with-value is reserved for `loop`" — the grammar
    reservation that makes the pre-commitment real: iterating forms (`while`/`for`) never
    yield values; the future value-yielding form is `loop { .. break v .. }`, every exit a
    `break v`. (`return` needs no rule: it does not exist in the grammar — fn bodies are a
    tail expression.)
- **Escape ban (rung 0)**: a lambda may not capture a `var`-declared name (positioned AX
  error at check time via `fv_collect` intersected with the in-scope `var` binders). The
  stated reason is meaning-reservation, not implementability: rung 0 would give value
  semantics, rung 2 gives cell semantics; shipping capture now would let programs change
  meaning later. Cursor capture (above) is exempt and legal.

## Decision — implementation shape

- **Desugar early, hoist to the ftable.** A dedicated pass after `parse_defs` (before
  typeck/ugrade/verify) rewrites each loop into a synthesized tail-recursive helper that is
  a REAL ftable fn (name via the `$stmt$`/`$mac$` unspellable scheme). Not a lifted closure:
  ADR-0038's TCE evidence covers only named self-tail-recursion; `ll_lam` closures call
  indirectly with no tail marker — a silent stack-overflow trap. Downstream passes see only
  existing nodes (`ACall`/`ALet`/`AIf`), confining the new-node blast radius (`ARange`,
  loop/var/assign forms) to parse + the hoist pass.
- **State-set and the tuple convention**: the helper's params are the loop's state set (the
  `var`s assigned in the body, via a `fv_collect`-based walk that distinguishes the cursor)
  plus the cursor/bounds; the helper returns the state tuple, and the join rebinds the
  surface `var`s from it (a synthesized per-loop carrier; its per-exit cost is accepted and
  noted). This convention is **feasibility gate 1** for the implementation slice.
- **Interpreter parity is feasibility gate 2**: `eval.ax` has no TCE (ADR-0038 is native-only
  observed behavior). The interpreter must execute the synthesized loop-helper shape in
  O(1) stack — otherwise the flagship combination (accumulating loop under a multi-shot
  region, which ADR-0088 already routes to the interpreter) both degrades tier AND overflows:
  a compound cliff in the anti-cliff feature. This gate lands before the grammar does.
- **Diagnostics through the desugar**: synthesized helpers carry surface spans (ADR-0113
  atoms) and report the enclosing fn's name; `where inv` failures speak loop-invariant
  vocabulary, not helper-contract vocabulary. Required, not aspirational — the feature
  cannot launch with the worst diagnostics in the language.
- **Row transparency needs nothing**: helpers carry no `performs` clause, so they are
  gradual; `body_row_deep` already recurses undeclared callees, so a loop body's operations
  surface in the enclosing fn's inferred row unchanged (ADR-0089–0093 compose).

## Decision — verification

`while cond where inv` attaches `inv` as the synthesized helper's **param and return
`where`-refinements** (there is no `ensures` keyword; "ensures" is the `-> T where P` return
refinement) — the standard loop-as-recursion soundness shape, discharged by the existing
per-fn machinery (ADR-0091/0094, L1/SMT). Names in scope in `inv` = the loop's state set at
the head. `for i in a..b` gets the free invariant `a <= i <= b` on the cursor (possible only
because ranges are header-static). Invariant inference remains open; the plumbing is free.

## Honesty section (what rung 0 does NOT claim)

- **Replay-correctness is scoped to bindings.** A rebound BINDING rides a resumption as a
  parameter and replays correctly. The VALUES it holds may not: collection handles are
  mutated in place by `push`/`insert` (the ADR-0088 carve-out, unchanged), so an
  accumulating loop inside a multi-shot region runs at the interpreter tier. Handle sharing
  is observable today even under `let` (`let ys = xs  push(xs, v)` — `ys` sees it; the
  ADR-0091 verifier bug was this). This ADR records that status quo; the region ADR
  (ADR-0053's deferred rung) and `lin var` (rung 2) are the lifts.
- **Rung 1 is a theorem, not a feature**: within the escape ban, the desugared program is
  pure — there is nothing to discharge; state-passing ≅ state-handler is the standard
  equivalence, and the State-effect reading is the refactoring target rung 2 may adopt.
  Rung 2's named debts: (i) instance/region-labelled operations (the row is labelled by
  global op names today; ADR-0010's scope tag is the intended label carrier), (ii) the
  capture value-vs-cell fork. artex-1yc's ambient dynvar (one global get/set pair) is
  coherent today and stays a separate, compatible feature.
- **Grades**: each `:=` closes the previous binding's grade ledger — `lin` must be at
  exactly one use, `aff` at ≤1, `ghost` erased — falling out of the existing use-count
  algebra with no new machinery. Spelling (rung 2 ships it): `var x: lin T := e` (grade
  prefixes the type, ADR-0007). `ghost var` is Hoare's auxiliary variable; erasure strips
  ghost state from helper params but keeps it in the refinements.

## Consequences

- Slices (epic artex-vglz, each behind the self-host gate + re-bless): ② feasibility gates
  then `var`/`:=` + `while` + `for`/ranges + full `break`/`continue`; ③ `where` invariants
  wired to verify; ④ stdlib (ADR-0117); ⑤ the GC fix (artex-8uye) BEFORE ⑦ makes
  allocate-per-iteration the idiom; ⑥ the pipeline mini-ADR (|> vs UFCS vs neither) GATES
  ⑦ corpus propagation — deciding it after rewriting 860 sites would be a mass migration.
- The 605 state-threading fns and the parser's `(toks, i)` convention become candidates for
  loop rewrites in ⑦; the ~40 duplicated fold kernels retire into ADR-0117's stdlib.
