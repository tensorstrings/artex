# ADR-0228: Patterns in a loop header, lists built by a loop, dict literals

- Status: Accepted
- Date: 2026-12-27
- Tags: syntax, loops, typing, ADR-0116, ADR-0149, ADR-0163, ADR-0217

## Context

Three things that people write without thinking were syntax errors:

- `for (key, value) in pairs { .. }`. The element had to be named and taken apart in the body.
- `[x * x for x in xs if x > 0]`. The choice was a loop with `push`, or `map` and `filter` with
  two functions.
- `{"a": 1, "b": 2}`. A dict was built by `insert` calls.

## Decision

1. **A loop header takes the patterns that `let` takes:** a tuple's, `for (a, b) in ps`, and a struct's,
   `for P(x, y) in ps`. The loop variable gets a name no program can write, and the body takes it apart as `let` does. The
   rules are those of `let`: a struct pattern must cover every value, and a tuple of another shape ends the program with a named error.
2. **An enum's variant is refused in a loop header**, as in `let`. `for Some(x) in xs` could mean "skip the
   others" or "die on the others". The body says it with `match` or `if let`.
3. **`[e for x in xs if c]`** builds a list. More `for` and `if` parts may follow, each inside the ones to its
   left. Every form of a loop header works. It becomes the loop one would write by hand: an empty list, the
   loops, a `push`. Over a million elements it takes as long as that loop, and as long as `map` over `filter`,
   which the compiler already merges into one loop.
4. **The list knows its element type.** The pass that types loop bodies (ADR-0163) notes the type at the `push`, and
   its next round gives it to the empty list. A list from a loop written by hand still has no element type
   unless one is declared.
5. **`{"key": value, ..}`** builds a dict by one `insert` after another; a later entry with the same key wins. A key
   is a string literal, with `${..}` if you like. A bare name is refused: `{k: 1}` could mean the value of `k` or the text "k".
6. `{}` is not an empty dict. It is an empty block, as before; write `dict()`.

All three are taken apart while parsing, so the checks, the prover, both tiers and both back ends see only
what they already knew.

## Consequences

- The three forms were syntax errors before, so no program changes its meaning.
- A dict literal at the start of a statement is a value, not a block.
- Lists nested more than about five levels deep in one expression can lose their element type: each level
  takes one round of the typing pass, and it gives up after seven.

## Alternatives

- **`xs.map(..).filter(..)` only.** It exists and stays, but two nested loops are hard to read in it.
- **`{for ..}` for dicts.** Rare; a loop with `insert` does it.
- **Any expression as a key.** `{k: 1}` would then differ from what JavaScript readers expect, silently.
