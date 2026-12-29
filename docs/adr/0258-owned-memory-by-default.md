# ADR-0258: Owned memory is the default

- Status: Accepted as a direction (owner, 2026-12-29); not built, one question open
- Date: 2026-12-29
- Tags: memory, ownership, ADR-0154, ADR-0167, ADR-0168, ADR-0249
- Changes: the plan to switch the collector on by default once it costs less than 20 % (ADR-0154)
- Beads: artex-820

## Context

A program built today never frees memory unless it asks for the collector. That is fast for short programs and wrong for servers. ADR-0168 names three modes:
Collected, Owned and Manual. It did not say which one a program gets that says nothing.

## Decision

1. **Owned is the default:** the compiler works out where a value's life ends and frees it there, as in Rust.
2. **A project changes it in `artex.pkg`, a single run with an environment variable.** The variable wins. The names are chosen when it is built.
3. **The switch is made by measurement.** Until Owned builds the test suite, the examples and the compiler itself correctly, it stays behind a setting and today's
   default stays.

## Open

**What happens to a value the compiler cannot prove safe to free?** Decided by the owner on 2026-12-29: a warning that names the value and what would settle it, and the
collector for that value. A strict setting refuses, as Rust does. `let b = a` on a list keeps its meaning, both see a change, and such a value counts as not proved.

## Alternatives

| Way | Why not |
|---|---|
| the collector by default | the earlier plan; costs time in every program that allocates much, and puts a collector into every binary |
| never free, as today | servers grow until they die |

## Consequences

- Freeing by proof is worth most where nobody has to write anything, so how much can be worked out without marks in the source decides how this feels.
- A block that a handler runs twice must not free twice. ADR-0168 puts such frees at the end of the repeated stretch.
