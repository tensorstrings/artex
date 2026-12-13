<!-- claude-opus-5.5 · 2026-12-12 · context: `true + 3` passed `ax check` and printed 4; `Bool` was
     an integer in disguise at check time. This ADR records the rule the lane implemented.
     Proposed until the owner signs it. -->

# ADR-0160: Bool Is a Type

- Status: proposed — implemented in the working tree
- Date: 2026-12-12
- Refines: ADR-0014 (`true`/`false` literals), ADR-0106 (prefix `!`), artex-msvc.43 (Bool
  patterns), ADR-0159 (the boundary Cast: a `Bool` declaration still casts to a fixnum)

## Context

The parser turned `true` and `false` into the integers `1` and `0`, and the checker had no Bool
type: `ty_of_name("Bool")` answered `TyInt`, comparisons and `&& || !` yielded `TyInt`, and a
condition only had to be an integer. So `true + 3` checked and printed `4`, `if 5 { .. }` was a
valid condition, `let b: Bool = 5` was accepted, and a `Bool` parameter took any `i64`. The
reference listed it as a pitfall. The runtime representation (fixnum `1`/`0` on both tiers) was
never the problem; the checker's blindness was.

## Decision

1. **Bool is a static type, and only a static type.** typeck.ax gains `TyBool`; `Bool` maps to
   it. At run time a Bool is still the fixnum `1` or `0`: no new runtime tag, no codegen
   change, `print` still renders `1`/`0`.
2. **The rule.** Comparisons (`== != < > <= >=`) yield Bool. `&&`, `||`, `!` require Bool
   operands and yield Bool. `if`/`while` conditions and match guards require Bool. Arithmetic
   on a Bool and ordering on a Bool are the ordinary operand mismatch (`AX0005`, worded like
   `"a" - 1`: `Bool + Int`). A Bool where `i64` is declared, or an integer where `Bool` is
   declared (parameters, typed lets, returns, fields, payloads), is a mismatch. A `true`/`false`
   pattern needs a Bool scrutinee, an integer pattern cannot match one. `Dyn` stays compatible
   with both, as it is with everything.
3. **Literals: a marker, not a new AST node.** `true`/`false` stay `ANum(1|0, span)`; the span
   slot carries the type: a Bool literal at token `i` is `ANum(k, -3 - i)` (always `<= -2`,
   `-2` being a synthetic Bool), while ordinary literals keep `i >= 0` or the synthetic `-1`
   (ast.ax `bool_sp`/`is_bool_sp`). `ae_span` decodes it and `ae_respan` preserves it, so
   positions are unchanged. This was chosen over a new `ABool` node because every pass that
   matches literal values (eval, llvm, emit, vm, verify, lia, smt, grade, the loop hoist)
   keeps working untouched and cannot silently fall into a `_` default with a new variant; only
   the checker reads the marker. It is sound because only the parser (`true`, `false`, the `!`
   desugar, the `while let` desugar) produces marked spans. `ax fmt` works on tokens, so its
   output is unchanged.
4. **`while`.** The loop hoist turns `while c { .. }` into a `$loop$` helper whose parameters
   are typed `Dyn`, so inside the helper the condition is only checked at the dynamic pole.
   The checker re-types the helper's condition at the entry call (the join, where state and
   free variables still have their real types), so `while n` with `n: i64` is refused at the
   source position.
5. **Builtins.** `has`, `flt`, `fle`, `feq` answer Bool. The raw-floor word tests (`isfix`,
   `is_null`, `tag`) stay `Dyn`: rt.ax/gc.ax compare them to fixnums and they are not user
   conditions.
6. **Conversions.** `n != 0` (i64 to Bool) needs nothing new. `bool_to_int(b)` (Bool to i64) is
   a parse desugar to `if b { 1 } else { 0 }` with plain integer literals: no runtime builtin on
   either tier, and the condition rule makes it require a Bool.

Both tiers share the front end, so the check errors are identical; the interpreter and the
native emitter never see the marker except as a literal's (negative, decoded) position.

## Consequences

- The churn was small: about 40 changed lines outside typeck. The compiler's own source needed
  edits in eval.ax (`av_fstr` compared `feq`/`flt` results to `1`/`0`; `js_call_ok` compared
  `has(..) == 0`), llvm.ax (`ll_funcs_go`, the same) and laws.ax (`flt(..) > 0`); no `-> Bool`
  function returned an integer. Elsewhere: `feq(..) > 0` in two examples and three test units,
  `if 1` in iflet_tests, an integer list negated in negation_tests, 1/0-valued `eq` instances in
  eq_tests/tuple_tests, and one real wrong declaration: compiler/examples/defect_grade.ax's
  `refine_or(c: i64, ..)` used `c` as a condition (its tour twin already said `Bool`).
- Four test units (trace, graph_capture, eq, ad) had been failing the native front check only
  because of `feq(..) > 0`, demoting silently to the interpreter (where trace and graph_capture
  then segfaulted); with the sources fixed they compile natively again.
- Instance `eq` bodies must now return a `Bool` (was: an int-shaped value).
- Cost: self-compile 7.33s to 7.42s wall (about 1%), peak RSS 8.41 to 8.45GB.

## Not decided here (open)

- **Loop bodies stay gradual.** Variables reaching a `$loop$` helper are `Dyn` inside it, so a
  Bool used arithmetically inside a loop body (or an integer used as an inner `if` condition
  there) is not caught. This is the existing loop-helper weakness (artex-i40t), not specific to
  Bool; only the `while` condition itself is re-checked at the source.
- **Containers are not walked.** A `List[Bool]` element read through `get` is whatever the
  element join says; ADR-0159's shallow-Cast caveat applies.
- **Rendering.** `print(true)` still prints `1`. Printing `true`/`false` would need the runtime
  to know the type (a tag or a typed print), which this decision deliberately avoids.
- **String predicates in `std::str`** are ordinary library functions; whether each one is
  declared `-> Bool` is a per-function library question.
