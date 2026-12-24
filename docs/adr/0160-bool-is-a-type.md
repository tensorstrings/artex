<!-- claude-opus-5.5 · 2026-12-12 · context: `true + 3` passed `ax check` and printed 4; `Bool` was
     an integer in disguise at check time. This ADR records the rule the lane implemented.
     Proposed until the owner signs it. -->

# ADR-0160: Bool Is a Type

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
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

## Addendum (2026-12-13): a static Bool renders `true`/`false`

Status: proposed — implemented in the working tree (claude-opus-5.5).

**Decision.** `print(b)`, `to_str(b)` and every `${b}` hole (the parser desugars it to
`to_str`) render `true`/`false` when `b` is statically Bool. Still no runtime change: the shared
front end's Cast walk (typeck.ax `ck_w`, run by `elaborate` and `elaborate_run`, so both tiers
see the same tree) rewrites the argument to `if b { "true" } else { "false" }`. A local, unit fn
or effect op named `print`/`to_str` is left alone. "Statically Bool" is the walk's kind
judgement, which gained two Bool kinds: 9, a Bool the kinds prove (a `true`/`false` literal, a
comparison, `has`/`flt`/`fle`/`feq`, a declared `Bool` param, typed `let`, fn result, struct
field or enum payload), Cast-equivalent to the fixnum kind; and 10, a Bool only the checker
knows (a typed loop helper's Bool state or result, ADR-0163; `&&`/`||` over operands of unknown
kind), Cast-equivalent to unknown, so no check is dropped on checker trust. Kinds flow through
`let`, `if` and `match`. Cost: nothing measurable; the rewrite rides a walk that already runs
over every fn, and the emitted compiler is byte-identical.

**Cases that still print `1`/`0`.** Exactly the values whose Bool type is not visible at the
rendering site:

1. a Bool that flowed through `Dyn`: a `Dyn` parameter, a `-> Dyn` return, a `let x: Dyn`,
   an effect-op result, a lambda result called through a `Dyn` value;
2. a container element: `print([true])` shows `[1]`, `get(flags, i)` from a `List[Bool]`
   (element reads are not kind-known), dict values, tuple components read positionally;
3. a generic `T` instantiated at `Bool` (`fn id[T](x: T) -> T`), and an unannotated lambda
   parameter;
4. a value rendered inside a composite: an enum or struct holding a Bool printed whole
   (`print(Some(true))`), a Bool inside a printed list;
5. `int_to_str(b)` and `fstr(b)` (not rewritten; `int_to_str` is the numeric conversion).

**What a distinct runtime Bool would cost** (so that every Bool, including the cases above,
renders `true`/`false`). Every site that assumes a Bool is the fixnum 1/0 would change on both
tiers in lockstep:

- *Producers*: native comparisons tag an `i1` with `zext` + fixnum tag (6 sites in llvm.ax),
  `&&`/`||` produce fixnums, the rt.ax dispatchers (`ax_eq`, the `ax_ord_*` family, `has`,
  `feq`/`flt`/`fle`) return tagged 1/0 (~44 tagged-0/1 constants in rt.ax); the interpreter
  builds `AVInt(1)`/`AVInt(0)` for every comparison and logic result (70 sites in eval.ax).
- *Consumers*: every native condition is `icmp ne v, 1` (truthy = "not the fixnum 0"; 15 sites
  in llvm.ax: `if`, match guards, `&&`/`||`, the loop exits, eq-instance arms); Bool patterns
  (`true`/`false` arms, 17 `PBool` sites across llvm/eval/vm/emit); the ADR-0159 Cast's Bool
  check (a fixnum test, `ax_cast`/`cast_kind_txt`/`av_cast_kind`); hashing and `==` of Bools as
  dict keys; `bool_to_int` (an `if`, unaffected).
- *Representation choices*: a new immediate tag (cheapest — the condition test becomes a compare
  against a different constant, comparisons tag with a different constant; the renderer and
  the Cast learn one new kind) or boxed cells (allocation per comparison; ruled out). The
  immediate tag still needs every producer and consumer above changed together, the legacy VM
  and JIT updated, and rt.ax/gc.ax audited where they compare `isfix`/`tag`/`is_null` results
  (those stay raw words and must not become Bools). Estimate: a few hundred changed lines across
  llvm.ax, rt.ax, eval.ax, vm.ax, emit.ax and ast.ax, a re-blessed seed, and a full-suite run on
  both tiers; the interpreter's `as_i(v) == 0` truthiness tests are the largest single family.

The "loop bodies stay gradual" item above is decided by ADR-0163 (loop bodies are typed); the
`while`-condition re-check of Decision 4 (`loop_cond_ok`) is removed there, subsumed by the
helper's own typed condition check, with the same message.

## Addendum (2026-12-13): the run-time Bool is exactly 0 or 1, and a condition checks it

A Bool at run time is the fixnum `0` or `1` and nothing else; ADR-0159 round 3 makes the Bool
Cast test exactly that, and makes every condition position (`if`/`while`, a match guard, `!`,
`&&`, `||`) a Dyn-to-Bool boundary. There is no truthiness: a Dyn `5`, `"s"`, list or float as
a condition dies named and positioned on both tiers. The representation question above (a
distinct immediate tag) is unchanged; the check is a two-value test on the existing words.


## Addendum (2026-12-19): the run-time Bool is its own value (ADR-0172)

Owner ruling 2026-12-19 (ADR-0167): Bool gets its own run-time representation. Implemented by
ADR-0172 (proposed, in the working tree): natively `false`/`true` are the immediates `2`/`6`
(neither fixnums nor cell pointers), on the interpreter `AVBool`. Consequences for this ADR:
Decision 1's "only a static type" and the first addendum's static rendering rewrite are
superseded (the rewrite is removed — a Bool prints itself in every position, so the "cases that
still print `1`/`0`" list is empty); the second addendum's "exactly the fixnum 0 or 1" becomes
"exactly `true` or `false`", so a `Dyn` `0`/`1` no longer passes the Bool Cast and a `Dyn` Bool
no longer passes the `i64` Cast; Decision 5 changes for `isfix`/`is_null`, which now answer a
Bool in programs (the lib units rt.ax/gc.ax still see raw 0/1 truth words, ADR-0172 §"the raw
floor"). The cost list of the first addendum was accurate in shape; the measured change is in
ADR-0172.
