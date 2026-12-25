# ADR-0196: Named and default arguments

- Status: Proposed
- Date: 2026-12-25
- Tags: surface, ADR-0112, ADR-0113
- Beads: artex-msvc.89

## Context

`f(x: 1)` and `fn f(x: i64, y: i64 = 0)` were parse errors. Struct literals already had named fields
(ADR-0112), so readers expected the same of calls.

## Decision

1. `name: value` is allowed as a call argument, after the positional ones, in any order.
2. A parameter may declare a default, `y: i64 = 2`, after its `where`. Any parameter may have one.
3. **Both are resolved to the plain positional call as soon as the unit is parsed** (`namedargs.ax`).
   The checker, the verifier and all tiers see only that call. There is no run-time cost, and a default
   is checked against its parameter's refinement like a written argument.
4. Arguments are evaluated in declaration order, as ADR-0112 does for named fields.
5. A default is a closed value: literals, constructors, lists, dicts and operators. It is evaluated
   anew at each call, so a list default is never shared between calls. Its type is checked at the
   declaration, even if no call uses it.
6. Only a function defined with `fn` has parameter names. A named argument to a builtin, an effect
   operation or a local function value is an error. Lambdas cannot declare defaults.

## Rejected

- *One function per arity.* It multiplies functions in the binary and cannot express `f(1, z: 5)`.
- *Defaults that name earlier parameters or call functions.* They would need the callee's scope at the
  call site. This can be added later without breaking a program.

## Consequences

- Parameter names of a `pub fn` become part of its interface.
- Written order and evaluation order can differ, which shows when arguments have effects.
- A function used as a value takes every parameter; defaults do not apply through it.
- Not included: variadic parameters, and named arguments for effect operations.
