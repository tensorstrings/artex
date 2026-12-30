# ADR-0294: A row in a function type is checked

- Status: Proposed (2026-12-30); built. Rows 1 to 3 of "What is not checked" and the last paragraph there are replaced by ADR-0296
- Date: 2026-12-30
- Tags: effects, types, diagnostics, ADR-0089, ADR-0090, ADR-0139, ADR-0265, ADR-0266
- Tests: `compiler/selfhost/tests/rows_tests.ax`

## Context

`() -> i64 performs Log` could be written in a type, and nothing looked at it. A function that performs `Log` went into a parameter, a field or
a list whose type says `performs` (nothing), and the program stopped at run time or did what its types deny (artex-ise9). `with H { .. }` counted what
the body performs less what `H` answers, but not what the clauses of `H` perform. A function with an empty row could log through its handler (artex-dqke).
A row that can be wrong is worse than none, since people and programs build on it.

## Decision

1. **A function goes to a function type only if it performs no more than the type states.** Places: arguments (by position, by name, of methods, of
   operations, of handlers with values), fields, payloads of an enum, elements of lists and dictionaries, `let`, results, `return`, and what `resume` gives. Parameters
   of functions are compared the other way round. A type without a row takes every function.
2. **A function without a row, and a lambda, have the one that their body gives**, through all functions they call. It is worked out once for the unit.
3. **`with H { body }` performs what the clauses of `H` perform**, less what the handlers around the `with` answer, for its function and for `main`. A handler
   cannot state its row, so it is always worked out.
4. **A call of a value whose type states a row performs that row**, as it did for parameters (ADR-0266).
5. **A name in the row of any type must exist**, and `performs` may stand in the type of a `let` and of an alias.
6. **Which handler answers at run time** is decided elsewhere: ADR-0265, and since ADR-0295 the one nearest to the call, always. So the handlers around the
   place where a lambda is written take nothing out of its row.

It is a pass of its own over the parsed unit, `rows.ax`: the types of the checker carry no rows, and to add them would touch every place that compares types. A unit
without effects does not run it, so the compiler does not pay for it.

## What is not checked

| Case | Why |
|---|---|
| a function that states a row calls one that states none | ADR-0089 decided that: a row on one function must not ask for rows on all below it. The rows are known now, so this can be changed; of about 1,000 files in this repository one would be refused, `apps/ledger/tests/host_tests.ax`, whose handler `Capture` has no clause for `append_text` |
| `main` calls a function that states none | the same |
| a function is given to a parameter whose type states no row | the parameter says nothing. A lambda counts where it is written, less what the callee handles |
| a value that has been `Dyn` | dynamic. `std::list` has `Dyn` elements, `std::generic` keeps the types |
| `let b: List[() -> i64 performs Log] = a` where `a` states less | a list is shared, so more can come into `a` through `b`. To refuse this also refuses lists that are only read |
| `c.op(..)` in a function without a row or in a clause, where `c` is a capability | `c` has its handler with it |
| a method that two structures have, called on a value of unknown type | it is not known which one it is |

Two things are counted that may never happen: an operation of a lambda counts where the lambda is written even if it is only stored (as before), and a Failure
that is proved unreachable counts in a row that is worked out.

## Alternatives

- **Rows inside the types of the checker.** The best end, and it would also serve hover and docs. Much larger: types are compared as text in many places.
- **Ask for a row on every function that is passed.** Simple, but each small helper would need one.
