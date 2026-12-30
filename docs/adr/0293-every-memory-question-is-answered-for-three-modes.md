# ADR-0293: Every memory question is answered for three modes; shared text is the first

- Status: Accepted (owner, 2026-12-30); not built
- Date: 2026-12-30
- Tags: memory, ownership, ADR-0168, ADR-0241, ADR-0258, ADR-0261
- Beads: artex-820, artex-820.30

## Context

ADR-0168 names three memory modes: Owned (as in Rust), Collected, and Manual (as in C and Zig). Design questions were still put as if one answer had to serve all of them.
The case that showed it: a text kept in two places.

```
let name = "user-${id}"
let a = User(name)
let b = LogLine(name)
```

Who frees `name`? The first proposal was that the compiler counts the users of every such text. The owner chose otherwise, and made the way of answering a rule.

## Decision

1. **A question about memory, or one of a similar shape, is answered at least for Owned, Collected and Manual, each in its own style.** A design that has an answer for one mode only is not finished.
   A new design document has a table with a row for each mode.
2. **Shared text:**

| Mode | Two places keep the same text | Who frees it |
|---|---|---|
| Owned | The programmer chooses: a copy, or a count. The compiler never counts unasked | the compiler, where the owner or the last counted user ends |
| Collected | nothing to write | the collector |
| Manual | both hold the same address. Nothing is counted, copied or freed unasked | the program, once |

3. **Owned, when nothing was chosen:** a warning that names the place and shows both ways to settle it, and the text stays until the program ends. A strict setting makes it an error.
   Only a second *owner* is reported. Reading a text, passing it to a function that reads it, and handing it over for good need no mark.
4. **Manual is checked as in Zig.** A checked build stops at a second free and at a use after the free, and lists what was never freed. A release build has none of these checks.
   A library function that makes a text takes it from the allocator the program chose, and its documentation says that the caller frees the result.

## Open

- How the choice is written, and what a counted text means in the Manual mode. The same source should build in all three modes, so that a library is written once.
- ADR-0258 gives a value that is not proved to the collector. This ADR lets a shared text stay until the end, so a program does not get a collector for it. Whether other values follow is not decided.
- Counts between threads (ADR-0256).

## Alternatives for Owned

| Way | Why not |
|---|---|
| the compiler counts every shared text | a cost that nobody sees in the source; proposed first, and not chosen |
| the compiler copies every shared text | the same, and a body of 10 MB is copied for each place that keeps it |
| always refuse, as Rust | every small script would need marks; it is what the strict setting does |
