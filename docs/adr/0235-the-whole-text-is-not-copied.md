# ADR-0235: A substring that is the whole text is not copied

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, runtime, ADR-0169, ADR-0218
- Beads: artex-quas

## Context

`substr(s, a, n)` and `s[a:b]` always built a new `Str`. Code that trims a line or cuts off a comment asks for
the whole line most of the time. In the ledger app `ax_substr` was the function with the most samples, 12%.

## Decision

When the part asked for is the whole text, `ax_substr` returns the text it was given. A `Str` never changes and
a program cannot see its address, so the result is the same value. `mem_free` takes raw memory and not a `Str`,
so nobody can free one through the other.

In a region the result now lives as long as the text did, which is at least as long as the copy would have.

## Consequences

- Ledger, 35,000 transactions: 57 MB instead of 65 MB, and 5 to 10% less processor time.
- The programs that carry the runtime's `substr` do not grow.

## Alternatives

- **A `Str` that points into another one**, so that no part is ever copied. A short part would keep a long text
  alive under the collector, and past the end of a region. Not done.
- **A dict that remembers the entry it found last**, so that `insert(d, k, get_or(d, k, 0) + 1)` hashes once.
  Tried and measured: up to 8% faster in ledger and `dict_str`, but a loop that asks for another key each time
  was 12 to 17% slower. Not done. Joining the two calls in the compiler would have no such cost.
