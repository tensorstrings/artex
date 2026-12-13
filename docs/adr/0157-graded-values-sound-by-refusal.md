<!-- fable-5.2 · 2026-12-12 · context: the whole-language sweep found five routes by which a
     `lin` value was consumed more than once while `ax check` said ok. This ADR records the
     refusal rules the fix lane implemented and the two holes it left. Proposed until the
     owner signs it. -->

# ADR-0157: Graded values are sound by refusal until they can be tracked

- Status: accepted (owner, 2026-12-12) — implemented
- Date: 2026-12-12
- Refines: ADR-0126/0127 (multiplicity), ADR-0069 (multiplicity does not cross a Cast)

## Context

Usage grades (`lin`, `aff`, `gr[n]`) are checked by counting occurrences of a named
parameter. Counting a name is not tracking a value: the value left the count whenever it
flowed somewhere the checker did not follow. Each of these passed `ax check` and ran with
the value used twice:

1. passed to an ungraded parameter (`fn dup(x: i64) { x + x }`, then `dup(t)`);
2. stored in a list and read twice;
3. packed in a tuple and rebound by a pattern;
4. passed to a local lambda;
5. used once after a multi-shot operation whose handler resumes twice.

The language has no linear fields, linear returns, or `let lin`, so these flows cannot yet
be *tracked*. Until they can, they are *refused*.

## Decision

All refusals are positioned `error[AX0013]` with a help line.

1. **Arguments.** A graded value passed to a function counts as used as often as the
   callee's parameter grade allows. A parameter with no grade — including `Dyn`-typed and
   unannotated ones — allows any number of uses, so the call is refused. An effect
   operation counts as one use. A builtin counts as one use only if it is on the fixed
   consume-once list (`print`, arithmetic, `get`, `len`, …); storing builtins and anything
   unlisted are refused.
2. **Storage and rebinding.** Packing a graded value into a tuple, an enum payload, or a
   struct field is refused, as is matching it with a pattern that binds a name, and a
   `let` whose compound initializer may be the value. A bare move `let y = t` is allowed.
3. **Multi-shot.** If a function body can reach an unhandled multi-shot operation —
   through declared rows or undeclared helpers — every graded parameter that is used at
   all in that body is refused. This is stricter than "not used after the op" on purpose:
   multi-shot rides the replay driver (ADR-0045), which re-runs the body from the top, so
   a use *before* the op is also repeated (measured: `print(t); fork()` under a
   twice-resuming handler printed three times).

`ghost`, lambda captures, and the existing count diagnostics are unchanged. No existing
program in the tour, examples, stdlib, or test corpus was rejected; the quantum library's
parameter-routing shape still checks.

## Known holes (open)

- **Returned graded values.** `fn pass(x: lin i64) -> i64 { x }`, then
  `let u = pass(t)` and `u + u`, still checks: the caller's binding is unrestricted.
  Refusing returns outright would reject the both-branches-return shape in the freeze
  corpus. This needs the grade in the function's signature.
- **Replay under one-shot non-tail handlers.** The replay driver also re-runs the body
  prefix for a one-shot handler that is not tail-resumptive, so a graded value used before
  such an op is consumed twice. It is not refused because the handler is unknown inside
  the function. This is a property of the replay lowering, not of the grade checker, and
  it is observable without grades: side effects before the op happen twice. Native
  delimited capture (ADR-0087) removes it at the root.
- **Rows through closures.** A multi-shot op reached only through a closure or a
  function-typed parameter carries no row and is not seen.

## What tracking would take

The usage walk becomes a resource environment: grades on binders introduced by `let lin`,
patterns, and returns, moved along paths rather than counted per parameter. Linear returns
put the grade in the signature and make the caller's `let` a graded binder. Linear fields
make a struct graded if any field is, with a match on it an exact-once move into graded
pattern binders and no projection while it is live. Handler-clause binders take the
operation parameter's declared grade.

## Owner direction (2026-12-12)

Accepted. The holes close as follows: returned graded values by grades in return types (the
linear returns and fields work); operations reached through closures by effect rows on function
types (alongside that work); replay under non-tail handlers only by native capture (ADR-0087),
which is deferred. No stopgap refusal for the replay hole was ordered.
