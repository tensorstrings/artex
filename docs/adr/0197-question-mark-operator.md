# ADR-0197: The `?` operator

- Status: Proposed (the meaning was signed in ADR-0154, F3 option (b))
- Date: 2026-12-25
- Tags: surface, effects, ADR-0149, ADR-0154
- Beads: artex-msvc.73

## Context

ADR-0154 signed `?` as the lift from an `Option`/`Result` value into the effect row, "what `unwrap`
inside `try` already is, given a postfix spelling". It was not built.

## Decision

1. `e?` parses as `unwrap(e)`, in the postfix chain with `.field`, `[i]` and calls.
2. It adds no new name, tree node or run-time code. `unwrap` must be in scope, normally from
   `std::option`; if it is not, the error says which import to add.
3. It performs `opt_fail`. A function that declares its row must list it, and a `pure fn` cannot use `?`.

## Consequences

- Unlike Rust, `?` does not return the `None` or `Err` from the enclosing function. The nearest
  `handle OptFail` receives the code; the value inside `Err` is not passed on.
- The result is `Dyn`, because `unwrap` serves both types. Giving `e?` the type inside
  `Option[T]`, and refusing it on a value that can never be either type, is follow-up work.
- A unit with its own function named `unwrap` uses that function for `?`.
- `return` stays open. This ADR does not depend on it (ADR-0154 section 5).
