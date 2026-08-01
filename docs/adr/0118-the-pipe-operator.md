<!-- fable-5 · 2026-07-29 · context: artex-vglz.5 (slice 6, the pipeline mini-ADR the epic
     and ADR-0116/0117 both gate on). The slice-6 evidence memo compared |> vs UFCS vs
     neither over the post-0117 corpus; the owner picked a third spelling: `->`. -->
---
status: accepted
---

# The pipe operator: `x -> f(a)` desugars to `f(x, a)`

## Context

ADR-0117 shipped a **subject-first** stdlib (`map(xs, f)`, `sort(xs)`, `take(xs, n)`)
deliberately keeping both pipeline futures open; ADR-0116 sequenced corpus propagation
(slice 7) behind this decision. The slice-6 evidence:

- **`|>` rejected — keyboard ergonomics.** The token pair was verified free (no `| >`
  adjacency in the grammar or corpus), but the owner ruled it out as keyboard-hostile:
  pipe-then-greater is a two-shifted-key chord in an operator the whole corpus would soon
  spell hundreds of times.
- **UFCS rejected — the Dyn-receiver ambiguity.** `.` already means two things (field
  access, and `e.op(args)` as a DIRECTED perform against a capability); adding
  method-call-as-free-fn made a `Dyn` receiver's `x.f(a)` unresolvable-in-principle
  between field-of-x, perform-against-x, and `f(x, a)`. The survey also surfaced that the
  postfix chain's `AVInt(0)` fallthrough silently swallows some malformed `.`-chains —
  filed as **artex-vkj8**, not fixed here.
- **A single `>` is impossible** — it is the comparison operator.
- **`>>` passed over deliberately** — banked for future bitwise operators, where the
  numeric corpus (field.ax, poseidon.ax, ntt.ax) will want it.
- **`->` is free in expression position.** `a -> b` was a parse error before this ADR
  (binary minus, then `>` fails to start a factor). The glyph already means "flows to" in
  type position (`fn f(x: i64) -> i64`); reusing it in expression position is recorded as
  a **harmonious overload** — the value flows to the function exactly as the argument
  flows to the return type. Precedent: Clojure's thread-first `->` macro, with the same
  first-argument insertion semantics.

## Decision

`x -> f(a, b)` desugars **at parse time** to `f(x, a, b)` — first-argument insertion over
the subject-first stdlib. The rules, all locked:

- **`x -> f`** (a bare fn name) is `f(x)`.
- **One `_` hole** overrides the insertion position: `x -> f(a, _)` is `f(a, x)`. Exactly
  one hole; two or more is a positioned error. `_` anywhere else in an expression stays
  what it always was — an unbound variable (AX0003).
- **Left-associative chains**: `x -> f -> g(a)` is `g(f(x), a)`.
- **The RHS restriction**: the right-hand side must be a call or a bare fn name. A
  literal, lambda, constructor, or operator expression there is a positioned error —
  `x -> f(a) || y` and `x -> d > 7` are rejected, not reinterpreted; parenthesize the
  pipe instead (`(x -> d) > 7`). This restriction is what keeps the precedence story
  trivial: the pipe tier sits looser than `||` (parse_expr → parse_pipe → parse_or), the
  RHS parses at the `||` tier, and anything that isn't a call shape errors rather than
  competing for operands.
- **No new AST node**: `pipe_desugar` (parse.ax) builds the plain `ACall` inline, so
  typeck/grade/eval/emit/verify see calls they already know. Spans anchor at the RHS
  callee token (ADR-0113), so an arity or type error on a desugared call carets the pipe's
  RHS, not the subject.
- **Token form**: `->` is the token pair `punct:-` `punct:>` recombined by TOKEN-STREAM
  adjacency — the `<=`/`=>`/`||` gluing idiom. `parse_add_tail` declines a `-` whose next
  token is `>`, which is the entire footprint on the existing grammar: binary minus
  (`a - b`), unary minus (`a - -1`), and the signature arrow (a separate parse path that
  never enters `parse_expr`) are untouched.
- **Pipes are legal in loop headers and match scrutinees** (`for x in xs -> take(2) {`,
  `match xs -> sort {`) — the RHS restriction disambiguates, and the for-header's bounds
  now parse at the pipe tier (a range's `..` can never follow a complete bound into the
  pipe pair).
- **Diagnostics**: both pipe faults are **AX0024** (registered in ADR-0115's table) —
  markers `must be a call or a function name` (RHS restriction, anchored at the RHS) and
  ``at most one `_` hole`` (anchored at the second hole).

## Consequences

- **Slice 7 (corpus propagation) may use it where chains read better** — `xs -> sort ->
  map(f) -> filter(p)` reads top-down; single calls should stay direct calls. The tour
  (chapter 10) shows both spellings side by side.
- The `->` glyph now means "flows to" in **both** type and expression position — recorded
  as a harmonious overload, not an accident. Any future proposal that forks the two
  meanings must revisit this ADR.
- `_` is one step closer to being a reserved token; today it is only special inside a
  pipe's RHS call. If a future lambda-shorthand wants `_`, it must reconcile with the
  hole (same insertion-position semantics recommended).
- `>>` remains banked for bitwise; `|>` remains unclaimed and should stay that way.
- Tests: `tests/pipe_tests.ax` (desugar, holes, chains, stdlib consumer, grammar
  positions, minus/signature regressions, interp+native parity, AX0024 pins);
  `tests/fmt_tests.ax::test_pipe_spacing` pins that the ADR-0114 arrow rule covers the
  expression-position `->` with no formatter change.
