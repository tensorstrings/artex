# ADR-0293: Every memory question is answered for three modes; shared text is the first

- Status: Accepted (owner, 2026-12-30); built for texts, with the gaps listed below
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

## How the choice is written

Two words, `copy(t)` and `shared(t)`, and `free(t)` for the manual mode. They are builtins like `free(p)` of ADR-0241 and no new syntax.
Each takes a `Str`; a `Dyn` needs `as Str`. A function, an operation or a local of that name in the program goes first.

| Mode | `copy(t)` | `shared(t)` | `free(t)` |
|---|---|---|---|
| Owned (`AX_DROPS`) | a new text with one owner | the same text with one more owner; the last one frees it | nothing |
| Collected, the default, the interpreters | the text itself, no code | the text itself, no code | nothing |
| Manual | a new text | the same text with one more owner | one owner less; the last one frees the text |

- **Both words give a new handle that has one owner.** So the pass that frees values (ADR-0261) needs no rule for them but "made here", and what it proves about structs, lists,
  dicts and closures holds for a counted text too. A drop counts down, and frees at zero.
- **Manual: a counted text is counted.** The other choice was that `shared` does nothing there and the program frees once. Then a library that says `shared` for two owners would be wrong in one of
  the modes: whoever ends an owner cannot know whether it was the last one. With the count the rule is the same as without: every owner frees once. A text without a mark has one owner, whoever holds its address.
- **A part of a text** points into the whole. `shared(s[2:5])` makes a text of its own, since a count on a part would not keep the whole.
- **Constants** and texts born in a region have no owner to count; both words and `free` leave them alone (`copy` still copies).
- **The count costs only who asks.** A program that never says `shared` has no field for it: the compiler sees the word and tells the runtime once, at the start, how large the head of a text is.

## Warnings

A warning for each place where a text gets a second owner: it is put into two containers or closures, or into one in a loop; it is put somewhere and returned; it is read out of a container and kept in another;
or a part of a text that is no constant is kept. The place, the other place, and both ways out are shown. After five there is one line with the number; `AX_DROPS_SHOW=all` shows each.
Places in the library are counted and not shown. `AX_DROPS=strict` makes them errors.

The report reads the same facts as the drops, and changes none of them: with and without it the same values are freed.

## Manual, checked

`AX_MEMORY=manual-debug` stops at a second free and at a read after the free, and says where the text was used, freed and made. At the end it lists each text that was never freed.
That list does not change the exit status: a text in a list or a dict cannot be freed by hand yet. A manual release build has none of these checks; the code for them is not in it.

The compiler frees texts that have no name: the pieces of a text with holes, and what a `print` statement makes only to show it. No program could free those.

## What it costs

Median of nine runs, our own backend, processor time and peak memory. "Server loop": a million requests, each with a session, a log line and a dict that keep the same user name.

| Program | without drops | with drops |
|---|---|---|
| server loop, as written (warned) | 0.20 s, 597 MB | 0.19 s, 110 MB |
| server loop with `shared` | 0.20 s, 597 MB | 0.20 s, 1.6 MB |
| server loop with `copy` | 0.21 s, 597 MB | 0.22 s, 1.9 MB |
| ledger `register`, 35,000 transactions | 0.12 s, 140 MB | 0.14 s, 45 MB |
| ledger `balance` | 0.06 s, 46 MB | 0.07 s, 44 MB |
| `dict_str` | 0.65 s, 279 MB | 0.63 s, 95 MB |
| `binary_trees` | 0.10 s, 298 MB | 0.07 s, 7.6 MB |

The last four are not marked, and are as they were before this ADR. The ledger has 17 places to mark, and 5 are in the library.
Without drops the code of a program is the same as before, and a program with `shared` in it is as large as one without. The small programs above have the same size as before; the ledger is 576 bytes (0.2 %)
larger, from the runtime. `axc` grew from 4,515,776 to 4,556,096 bytes (0.9 %).

`scripts/ax-own-fuzz.py` writes programs with both words and with closures that keep texts. It found one wrong free: a closure with one captured value has a block of 8 bytes, and freeing took 16.

## Not covered

- **A text that is read again after it was kept** has one owner, so there is no warning, but it is not freed either (artex-820.32).
- **An element that `set` or `insert` replaces** is not freed (artex-820.29). A variable that is written again is.
- Programs that use raw memory free less, because the compiler does not say there which words are integers (artex-820.28).
- Manual: a text of exactly two pieces leaves the shown number behind (artex-820.31). Loops, regions and constants with `free` have no tests yet (artex-820.34).
- Manual: `free` of a list, a dict or a struct, and allocators as values (ADR-0241 section 3), so point 4's "from the allocator the program chose" is not built (artex-820.35).
- Values other than texts. The rule of this ADR holds for them; the words do not take them yet.
- A count is not atomic. Between threads (ADR-0256) a text must be copied.

## Open

- ADR-0258 gives a value that is not proved to the collector. This ADR lets a shared text stay until the end, so a program does not get a collector for it. Whether other values follow is not decided.

## Alternatives for Owned

| Way | Why not |
|---|---|
| the compiler counts every shared text | a cost that nobody sees in the source; proposed first, and not chosen |
| the compiler copies every shared text | the same, and a body of 10 MB is copied for each place that keeps it |
| always refuse, as Rust | every small script would need marks; it is what the strict setting does |
