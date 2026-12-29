# Owned memory as the default: what it takes

Date: 2026-12-29. Bead: artex-820. Status: numbers, a first piece of code, and a plan for the owner to decide on.
The decision itself is ADR-0258. The language design is `ownership-2026-12-19/design.md`, and it stands; section 2 says what the decision changes in it.

## 1. Summary

- **In the ledger application the analysis can follow every value it allocates.** Among the stores and returns that ran, 6 of 43 take a value out of a list or a struct and
  keep it; there an owner check would ask for a mark or a copy.
- **The compiler is the other end.** 694 such places ran, and 49 % of its bytes go through something the analysis cannot follow.
- **Most bytes are not in values that stay in their function.** These are 4 % of the ledger's bytes in one report and 32 % in the other. Most values are returned, or end up inside a
  larger value. So the gain comes from *freeing a whole structure with its owner*, and not from the easy case.
- **The easy case is built** (`AX_DROPS=1`, ADR-0261, off by default). No check that was run found a wrong free. **It pays in the compiler: 37 % less
  peak memory (1,944 to 1,231 MB) and 12 % less time.** In the ledger it saves 4 to 25 % of memory for 2 to 5 % more time. Where everything is one big tree it saves nothing and costs
  10 to 16 % time. So it is worth keeping and not ready to be the default.
- **Recommended for a value that cannot be proved:** warn, and leave it to the collector; a strict setting refuses. The numbers support it: refusing would stop
  the compiler at hundreds of places and the ledger at 6.

## 2. What the decision changes in the design of 2026-12-19

| There | Now |
|---|---|
| Owned is a mode one asks for; code without marks is *shared* and lives in an arena that is never freed | Code without marks is the normal case. So the compiler must *work out* owners first, and marks (`ref`, `mut`, `aff`, `lin`) are for the places where it cannot |
| Stage 6 (drops in the tree) comes after owned containers and regions | It is the critical path. Regions stay useful and wait |
| The first users are new programs, the runtime and hardware code | The first users are all programs, so a program that builds today must still build |
| "The compiler will not run in Owned strict any time soon" | Still true, and now it matters: ADR-0258 wants the compiler built this way before the switch. Without the collector for the rest, that waits for a rewrite of its shared tables |
| `off`, `check`, `strict` per build | The default is `check` with inference. `strict` is asked for, and per module, as the design already advised |
| Owned with `off` is refused | The same |

Borrow words, second-class borrows, `shared T` and replay with drops at the end of a repeated stretch stay as designed.

## 3. Measurements

### 3.1 How

A program's IR was read by a flow analysis (which names can hold which value, across calls, fields and containers), and the program was built with a counter at every allocation site.
So each number is weighted by the bytes that were really allocated in one run.

- **a** never leaves the function that makes it
- **b** is returned, or moved to one owner
- **c** becomes part of something that the caller has
- **d** goes where the analysis cannot follow: a closure called through a value, an effect, a global, raw memory

`Dyn` is not a class of its own: at this level a `Dyn` value is an ordinary tagged word and can be followed.

### 3.2 Where values go

Each cell: share of sites / share of bytes, in percent.

| Program | Sites | MB | a | b | c | d |
|---|---|---|---|---|---|---|
| ledger, `balance` (35,000 transactions) | 624 | 38.7 | 36.9 / 4.4 | 20.8 / 69.0 | 40.2 / 26.6 | 2.1 / 0.0 |
| ledger, `register` | 624 | 99.5 | 36.9 / 32.3 | 20.8 / 30.7 | 40.2 / 37.0 | 2.1 / 0.0 |
| examples, 32 programs | 1156 | 2.8 | 46.4 / 1.8 | 21.7 / 56.9 | 25.1 / 25.5 | 6.8 / 15.8 |
| tests of `lib/std`, 28 programs | 3952 | 70.8 | 59.0 / 7.2 | 23.0 / 56.2 | 14.9 / 34.7 | 3.1 / 1.8 |
| compiler, writing the ledger's IR | 24051 | 73.1 | 37.3 / 22.1 | 12.1 / 33.7 | 45.2 / 41.7 | 5.3 / 2.4 |
| bench `binary_trees` | 18 | 32.4 | 72.2 / 0.0 | 22.2 / 100 | 5.6 / 0 | 0 / 0 |
| bench `dict_str` | 13 | 14.9 | 69.2 / 78.5 | 15.4 / 0 | 15.4 / 21.5 | 0 / 0 |
| bench `list_sum` | 9 | 8.4 | 55.6 / 0 | 33.3 / 100 | 11.1 / 0 | 0 / 0 |

### 3.3 Who could free it, without a mark

Share of bytes, in percent. *By itself*: the value's own function or a caller can free it as one piece. *With its owner*: only together with the list or struct it is in.
*At the end*: `main` holds it until the program ends.

| Program | By itself | With its owner | At the end | Not known |
|---|---|---|---|---|
| ledger, `balance` | 21.1 | 78.9 | 0 | 0 |
| ledger, `register` | 66.0 | 34.0 | 0 | 0 |
| tests of `lib/std` | 76.4 | 7.2 | 0 | 16.4 |
| examples | 4.5 | 0.7 | 0.7 | 94.1 |
| compiler | 48.4 | 2.6 | 0 | 49.0 |
| `binary_trees` | 0 | 100 | 0 | 0 |
| `dict_str` | 78.5 | 0 | 21.5 | 0 |
| `list_sum` | 0 | 0 | 100 | 0 |

The examples allocate little, and most of it in programs that show effects and closures. Their 94 % says that those features need rules, not that ordinary programs do.
"Not known" in 3.3 is larger than class d in 3.2: a returned value is unknown here too when some caller loses track of it.

### 3.4 Where a mark or a copy would be needed

Every store into a container or a field, and every return, was sorted by where the value comes from. A new value is simply moved. A parameter must be *moved in* by the caller, which can
be worked out or written. **A value read out of a container has an owner already**: Rust refuses this without `clone`, `Rc` or a borrow.

| Program | New | Parameter | Read out of a container |
|---|---|---|---|
| ledger, `balance` | 33 places, 69 % of the runs | 4, 8 % | **6, 21 %** |
| ledger, `register` | 32, 71 % | 4, 13 % | **6, 15 %** |
| examples | 507, 66 % | 24, 7 % | **60, 25 %** |
| tests of `lib/std` | 1338, 67 % | 82, 5 % | **166, 27 %** |
| compiler | 2135, 37 % | 332, 17 % | **694, 44 %** |

Of the ledger's 6 places 4 are stores and 2 are returns; of the compiler's 694, 551 and 143. So the answer to "how much would be refused" is: 1 place in 7 in an application, 1 in 5 in the
compiler, by static places that ran. Many are strings, and a string that nobody can change can be shared cheaply (section 4).

### 3.5 What these numbers cannot say

- The analysis joins names that may hold the same value and has no direction. It overstates sharing, so the true shares of a and b are at least these.
- Two names for one list where one of them changes it were not counted apart. An owner check would find more places than 3.4 lists.
- Only code that ran is counted in 3.4. Code that did not run has more places.
- Float cells made inside expressions are not counted.
- Not measured: one example, four of the library's test files, `check` of the compiler (the probe crashed there), and three benchmark programs that did not build.

## 4. The rule for each hard case

| Case | Recommended rule |
|---|---|
| **`Dyn`** | A `Dyn` value is owned like any other. Its cell says at run time what it is, so the drop looks at the tag. No refusal because of `Dyn` alone |
| **Two names for one list or dict** (`let b = a`) | If `a` is not used afterwards, it is a move. If both are only read, `b` is a borrow. If one of them changes the list while the other is used later, today's meaning (both see it) is kept and the value is *not proved*: warn, or refuse under strict, and offer `copy(a)`. The meaning must never change silently |
| **Lists and structs with parts** | The container owns its parts and frees them. Reading a part is a borrow. Keeping it elsewhere needs `copy`, `take`, or `shared` |
| **Strings** | They never change, so sharing is harmless and only the freeing is hard. A part (`s[2:5]`) borrows the whole. When it is stored or outlives the whole, it is copied if short (up to 64 bytes) and otherwise keeps the whole alive by a count. A count on strings alone answers most of the "read out" places |
| **Closures** | A closure owns what it captures by its last use, and borrows the rest when it does not leave the function. A closure that leaves and captures a borrow is not proved |
| **Handlers that resume at most once** | A drop is an ordinary statement; an abort runs the drops of what it leaves. This holds in native code now, where both are branches |
| **Handlers that resume more than once** | A value made inside the repeated stretch is dropped in each run. A value from before it may be borrowed inside, but its drop waits until the stretch is over. Moving it inside is not proved |
| **Cycles** | A tree of owners cannot have one. Only `shared` or a changed list inside itself can. Under *warn* the collector takes such values; under *strict* `shared` cycles leak, as in Rust, and the debug allocator names them |
| **Threads, later** | A value with one owner is handed over by a move, without a copy; the old name is dead. Borrowed values may be read by threads that end inside the scope. `shared` values need counts that are safe between threads. A value that is not proved may not cross; it is copied |
| **Global constants** | Never freed |

## 5. When the compiler cannot prove it

| | Warn, and the collector takes it (recommended) | Refuse always |
|---|---|---|
| Programs that build today | all still build | the ledger stops at 6 places or more, the compiler at 694 or more |
| Memory | freed, later | freed at once |
| Binary | has a collector if at least one value needs it; else none | never has one |
| Danger | nobody reads warnings, and the collector becomes normal | people write `copy` everywhere to get rid of errors |
| Price | the collector must look through owned memory for pointers into its own, and both must agree who frees a block | the inference must be very good on the first day |

Two rules make the first way honest. The build prints **one line** with the count ("3 values are left to the collector; `ax memory` lists them"), and a program without such values
contains no collector. `strict` in `artex.pkg` turns the line into errors.

There is a third way that costs nothing and can come first: **warn, and never free that value**, as today. The new code does this now, without the warning.

## 6. What was built

`AX_DROPS=1 ax build` (`compiler/selfhost/drops.ax`, ADR-0261). It follows each new value through the IR, works out for every function what it does with its arguments, and frees the
value where the last name for it is read for the last time. A value returned by a function is freed by the caller. A drop frees the cell and its own bytes or items, not the parts.
Not freed: parts of containers, closures, floats, and values that travel from turn to turn of a loop.

### 6.1 Effect

Least processor time of 5 to 25 runs, peak memory, file size. Own backend, then LLVM.

| Program | Time off | on | Memory off | on | Size off | on |
|---|---|---|---|---|---|---|
| ledger `balance` | 74.2 ms | 78.2 (+5 %) | 44.8 MB | 42.9 (-4 %) | 296 KB | 307 KB |
| ledger `register` | 99.5 | 103.9 (+4 %) | 103.3 | 77.3 (-25 %) | 296 | 307 |
| `dict_str` | 280 | 248 (-11 %) | 139.1 | 108.8 (-22 %) | 97.3 | 97.5 |
| **compiler**, writing its own IR | 4.22 s | 3.72 (-12 %) | 1944 | 1231 (-37 %) | 8056 | 8465 |
| `binary_trees` | 42.9 | 47.3 (+10 %) | 149.4 | 149.5 | 98.4 | 98.8 |
| `strbuild` | 111 | 112 (+1 %) | 22.6 | 23.1 | | |
| `enum_interp` | 61.7 | 61.0 | 5.8 | 5.8 | | |
| LLVM: `balance` | 44.5 | 45.6 (+2 %) | 45.3 | 43.1 (-5 %) | 312 | 322 |
| LLVM: `register` | 71.6 | 74.3 (+4 %) | 103.4 | 77.5 (-25 %) | 312 | 322 |
| LLVM: `dict_str` | 193 | 186 (-4 %) | 140.8 | 108.6 (-23 %) | 96.8 | 97.0 |
| LLVM: **compiler** | 3.68 s | 3.25 (-12 %) | 1946 | 1233 (-37 %) | 9216 | 9530 |
| LLVM: `binary_trees` | 28.1 | 32.6 (+16 %) | 149.3 | 149.5 | 98.0 | 98.3 |

The compiler gains time because reused memory is in the cache and fewer new pages are asked for. `binary_trees` shows the limit: every byte is a tree node inside another, so nothing is freed, and the slower allocator costs time. The allocator with free lists is a call; the one
without is a few instructions in line.

The pass itself is slow: writing the IR of the compiler takes 5.9 s with it and 3.8 s without.

### 6.2 How it was checked

`AX_DROPS=check` fills freed memory with a pattern, never uses it again, and stops at a second free. With it on:

| What | Result |
|---|---|
| All 215 test files | 213 pass. The other 2 build programs with the collector, which `AX_DROPS` refuses; they pass with drops off. A few files run on the interpreter, where drops do nothing |
| Examples and benchmarks, both backends | same output as without drops; 3 do not build either way. An echo server prints its two clients in either order |
| Programs in the reference | same output, own backend only |
| Handlers that run a body again (`ax-replay-fuzz.py`) | 270 programs, no difference; half of them on LLVM too |
| `ax-split-fuzz.py`, `ax-algebra-fuzz.py` | 200 and 70 programs, no difference |
| Native against the interpreter (`ax-tier-fuzz.sh`) | 647 programs, no difference |
| Wrong drops put in on purpose (LLVM backend) | in a small program 7 of 8 were noticed. In `dict_str` 2 of 5; it was run without an argument, so its loops did not run |
| The compiler builds itself | byte for byte, drops off |
| The compiler built *with* drops, both backends, with and without the pattern | writes the same IR for the ledger and for itself, byte for byte |

The fuzzers were run without their collector and VM parts, since those builds refuse the setting.

## 7. Path, with a stop rule for each stage

| # | Stage | Done when | Stop when |
|---|---|---|---|
| 1 | Built: free what never leaves, off by default | section 6 | reached: it pays in large programs, and not in all |
| 2 | An allocator in line, and drops for values that travel through a loop | no program over 3 % slower with drops on; `register` at least 40 % less memory | `binary_trees` stays over 5 % slower after the allocator is in line: then drops are written only where the program frees more than it keeps |
| 3 | Drops in the typed tree, and containers that own their parts, for values that never have two owners | the ledger's `balance` frees over 80 % of its bytes; `binary_trees` runs in constant memory | the checker gets over 25 % slower, or a program must be changed to stay correct |
| 4 | Strings: the count, and views that keep the whole alive | the "read out" places of the ledger are gone without a change in it | the count costs over 3 % on `strscan` and `dict_str` |
| 5 | The line in the build and `ax memory`, which names each value that is not proved, and what would settle it | on the examples, someone new to a program can act on each line | over 1 value in 10 of the library is not proved: go back to the inference |
| 6 | The collector for these values, in the same program | the collector tests pass with drops on; programs without such values contain no collector | the two heaps cannot be kept apart safely: then such a program runs entirely on the collector |
| 7 | `strict`, per module, with `ref` and `mut` from the design | the ledger builds with `strict` and at most 10 marks | |
| 8 | The switch (ADR-0258 point 3) | suite, examples, fuzzers and the compiler itself correct and not over 5 % slower | |

Stage 3 is where most of the memory is. It needs artex-820.3 (fields and moves) and artex-820.4 (each value dropped once) for code *without* marks, and is the next thing to build.

## 8. Decisions for the owner

| # | Question | Recommended | Other way | Price of the recommendation |
|---|---|---|---|---|
| 1 | A value that cannot be proved | warn once per build, collector for that value; `strict` refuses | refuse always, as Rust | the collector stays in the project, and two ways of freeing must work in one program (stage 6) |
| 2 | Until stage 6 | such a value is never freed, as today, and is counted in the build line | wait with everything until the collector fits | a server can still grow, but it says so |
| 3 | `let b = a` on a list, both used later, one changed | keep today's meaning; not proved | make `b` a copy, or refuse | such code gets no benefit until it is changed |
| 4 | Strings read out of a container and kept | a count, on strings only | copy each time; or refuse | one word more per string, and a count at each such place |
| 5 | Is the compiler itself a condition for the switch? | yes for *warn*, no for *strict* | require strict, which means rewriting its shared tables first | the compiler keeps a collector for part of its memory |
| 6 | `AX_DROPS` as it is | keep it off, as a base and a test tool | build `axc` with it now, for 37 % less memory; then the collector that is linked into `axc` must go, since the two exclude each other; or remove it | about 750 lines of compiler to maintain |
