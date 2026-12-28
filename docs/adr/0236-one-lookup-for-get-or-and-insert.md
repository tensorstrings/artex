# ADR-0236: `insert(d, k, get_or(d, k, z) + e)` looks the key up once

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, code generation, ADR-0235, ADR-0188
- Beads: artex-quas

## Context

Counting and adding up per key is written `insert(d, k, get_or(d, k, 0) + 1)`. It hashed `k` and searched the
dict twice. ADR-0235 measured a dict that remembers its last entry; loops that ask for another key each time
paid for it.

## Decision

The code generator sees the form and searches once.

1. `d` is a local. `k` is a local, a field of one, or a string literal.
2. The `get_or` names the same `d` and `k`, and it is the first thing the new value evaluates: the left operand
   of `+`, `-` or `*`, or the first argument of `push` or `concat`, also through a Cast. So nothing can assign
   `d` or `k` between the two readings.
3. `ax_rt_find` gives the place of the key, `ax_rt_getor_at` reads it and `ax_rt_insert_at` writes it.

An entry of a dict never moves within its tables and is never removed. A place that was found therefore stays
right, whatever the rest of the value does, also when the dict grows. When the key was not there, the insert
searches again, because the value may have inserted it.

Any other form compiles as before. The interpreter is unchanged.

## Consequences

- Processor time against ADR-0235 alone: ledger 4 to 5% less, `dict_str` (string keys, half of them new) 8 to 16%
  less. `dict_str` is 64 bytes larger; ledger has the same size.
- A dict that could remove an entry in place would break this. It would have to move no other entry, or this
  form would have to look again.
