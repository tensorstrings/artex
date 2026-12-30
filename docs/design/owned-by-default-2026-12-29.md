# Owned memory as the default: what it takes

Date: 2026-12-29. Bead: artex-820. Status: numbers, a first piece of code, and a plan for the owner to decide on.
The decision itself is ADR-0258. The language design is `ownership-2026-12-19/design.md`, and it stands; section 2 says what the decision changes in it.

## 1. Summary

- **In the ledger application the analysis can follow every value it allocates.** Among the stores and returns that ran, 6 of 43 take a value out of a list or a struct and
  keep it; there an owner check would ask for a mark or a copy.
- **The compiler is the other end.** 694 such places ran, and 49 % of its bytes go through something the analysis cannot follow.
- **Most bytes are not in values that stay in their function.** These are 4 % of the ledger's bytes in one report and 32 % in the other. Most values are returned, or end up inside a
  larger value. So the gain comes from *freeing a whole structure with its owner*, and not from the easy case.
- **Three stages are built** (`AX_DROPS=1`, off by default: ADR-0261, ADR-0271, ADR-0272): values that never leave, values that a loop carries, and containers with all their parts.
  No check that was run found a wrong free. `binary_trees` runs in 16 MB, not 690. The compiler needs 59 % less memory for itself, `register` 36 % less. `balance` gains 5 %,
  because most of what it reads is shared (section 7.1).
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
value where the last name for it is read for the last time. A value returned by a function is freed by the caller. A loop frees what the turn before carried. A container is freed with
its parts when nobody else knows them. In a small program:

```
let t = full(16, "x")          // a tree of new nodes: freed with all its parts after the next line
print(size(t))
s := s + "ab"                  // in a loop: the old text is freed here
let p = P(n: name, k: 1)       // `name` is read again below: the struct is freed, the text is not
let q = make(i)  q.n           // a part is returned: the struct is freed, its parts are not, not even the others
g(fn(x: i64) => len(xs))       // a closure and what it holds: not freed
```

### 6.1 Effect

Least processor time of 15 runs that took turns without and with drops, peak memory, file size. Own backend, then LLVM. The machine was busy, so differences under about 5 % say little.

| Program | Time off | on | Memory off | on | Size off | on |
|---|---|---|---|---|---|---|
| `binary_trees` | 277 ms | 276 | 690 MB | **16** | 96.1 KB | 96.4 KB |
| `dict_str` | 135 | 115 (-15 %) | 59.2 | **22.8** | 95.1 | 95.3 |
| ledger `register` | 90.9 | 98.4 (+8 %) | 68.4 | **43.6** | 289 | 310 |
| ledger `balance` | 84.1 | 86.6 (+3 %) | 46.3 | 43.9 | 289 | 310 |
| `closures` | 3102 | 3034 (-2 %) | 1.9 | 1.9 | 98.4 | 98.6 |
| `strbuild`, `enum_interp`, `floatloop` | | -3 to -2 % | same | same | | |
| `list_sum` | 12.0 | 12.3 (+3 %) | 9.7 | 9.4 | 94.6 | 94.8 |
| **compiler**, writing its own IR | 7.8 s | 9.4 | 2340 | **969** | 6058 | 6727 |
| LLVM: `binary_trees` | 177 ms | 147 (-17 %) | 690 | **16** | 95.6 | 95.9 |
| LLVM: `dict_str` | 108 | 85 (-22 %) | 58.8 | **22.8** | 94.5 | 94.8 |
| LLVM: `register` | 68.5 | 75.9 (+11 %) | 68.4 | **43.6** | 304 | 320 |
| LLVM: `balance` | 68.1 | 57.7 (-15 %) | 46.3 | 43.6 | 304 | 320 |

`s := s + "ab"` 20,000 times: 395 MB without, 1.7 MB with. The time of `binary_trees` without drops depends on whether the kernel has huge pages at hand: from 175 to 880 ms in different runs,
with drops from 187 to 306. In a quiet run with huge pages drops cost it 7 %; without them they save up to 65 %. `register` was 4 to 8 % slower in all runs of the own backend,
over the 3 % that stage 2 asked for, and has 36 % less memory where 40 % was the goal. The compiler's time went both ways in different runs (at stage 2 it was faster with drops).

These numbers are from before the merge with the 32-bit words of `main`. After it: `register` 67.9 and 41.7 MB (-39 %), the compiler 2,191 and 937 MB, `binary_trees` 687 and 14 MB.

The SQLite shell, 1 million rows (94 MB), own backend. LLVM's memory is the same.

| Query | Time off | on | Memory off | on |
|---|---|---|---|---|
| `count(*)`; sum of two columns | 0.05 s; 0.30 | 0.04; 0.32 | 2.7 MB | 2.7 |
| longest text | 0.74 | 0.74 | 247 | 171 |
| filter with `LIKE` | 0.67 | 0.84 | 148 | 125 |
| all rows written out | 6.37 | 6.59 | 2775 | 1718 |
| `GROUP BY`, 1000 groups | 0.70 | 0.73 | 312 | 279 |
| `ORDER BY`, all rows | 1.75 | 1.53 | 616 | 560 |
| 20,000 lookups by rowid; by index | 0.71; 0.91 | 0.70; 0.98 | 185; 241 | 116; 145 |

The sum of two columns needs no memory with drops *off* either: ADR-0270 took away the box for each float. The rest is far from the 10 MB that the collector needs; section 7.1, step 4c, says why.

The pass itself costs time and memory while compiling: the IR of the compiler takes 4.5 s and 2.3 GB without it and 9 s and 5.2 GB with it. It was 14.4 s and 6.1 GB before each function was
read once for all its values. With drops off nothing changes: `axc` is as fast as before and 87 KB (2 %) larger.

### 6.2 How it was checked

`AX_DROPS=check` fills freed memory with a pattern, never uses it again, and stops at a second free. With it on:

| What | Result |
|---|---|
| All test files, both backends | all pass but two, which build programs with the collector; `AX_DROPS` refuses those. With drops off all pass on both |
| Programs written for this (`scripts/ax-own-fuzz.py`): values shared, stored, caught, returned early, carried, passed through handlers and resumed | 7,100 programs after the last fix, no difference; 400 of them on LLVM too |
| The other fuzzers (`mix`, `split`, `replay`, `fnval`, `loopexit`, `array`, `algebra`) with `check` | no difference |
| The compiler built *with* drops, plain and `check` | writes the same IR for itself and for the ledger, byte for byte, as the compiler without |
| The SQLite shell, 13 queries over 1 million rows | same output with and without |
| 35 rules of the pass broken on purpose, one at a time | each was noticed in at least one round of 150 to 300 programs; several of them only by 1 or 2 programs. Two (an unknown call shares nothing; a word loaded from a cell is no part) were not noticed in the last round: other rules catch most of the same cases |

**Two wrong frees were found late**, by about 1 random program in 300, after the unit tests, the suite and the compiler itself had passed: two results of a loop that were one text (both
freed), and a text that a handler's body read from its frame in memory and put into a struct (freed with the struct). Both are fixed and have a test. They show what to expect of the next
stage: **the suite does not find such mistakes, only volume does.** After the fixes 7,100 programs ran without a difference.

What these checks cannot see: a shape of program that the generator never writes; a wrong free in code that a test does not run; a value that is *not* freed (the unit tests count
the drops, and the tables above show the memory). Programs that use raw memory are covered by the SQLite and library tests only.

## 7. Path, with a stop rule for each stage

| # | Stage | Done when | Stop when |
|---|---|---|---|
| 1 | Built: free what never leaves, off by default | section 6 | reached: it pays in large programs, and not in all |
| 2 | **Built** (ADR-0271): an allocator in line, and drops for values that travel through a loop | no program over 3 % slower with drops on; `register` at least 40 % less memory | `binary_trees` stays over 5 % slower after the allocator is in line: then drops are written only where the program frees more than it keeps |
| 3 | **Built in part** (ADR-0272, on the IR): containers that own their parts, for values that never have two owners | the ledger's `balance` frees over 80 % of its bytes; `binary_trees` runs in constant memory | the checker gets over 25 % slower, or a program must be changed to stay correct |
| 4 | Strings: the count, and views that keep the whole alive | the "read out" places of the ledger are gone without a change in it | the count costs over 3 % on `strscan` and `dict_str` |
| 5 | The line in the build and `ax memory`, which names each value that is not proved, and what would settle it | on the examples, someone new to a program can act on each line | over 1 value in 10 of the library is not proved: go back to the inference |
| 6 | The collector for these values, in the same program | the collector tests pass with drops on; programs without such values contain no collector | the two heaps cannot be kept apart safely: then such a program runs entirely on the collector |
| 7 | `strict`, per module, with `ref` and `mut` from the design | the ledger builds with `strict` and at most 10 marks | |
| 8 | The switch (ADR-0258 point 3) | suite, examples, fuzzers and the compiler itself correct and not over 5 % slower | |

### 7.1 Where stage 3 stands, and what is left

`binary_trees` runs in constant memory: done. The ledger's `balance` does not free 80 % of its bytes: with freed memory never used again its peak is 47.8 MB, with drops 44.7, so little is
freed before the end. No program had to be changed, and the checker is untouched (the pass runs behind it and only with drops on).

It is not one more rule for owned parts that is missing. The ledger, the SQLite shell and the compiler all *share* parts, mostly texts. So this order:

| Step | What | How | Correct when | Price |
|---|---|---|---|---|
| 3a | Integers in programs that use raw memory | `ll_raw_words` switches the hints off for the whole program. Decide it for each function: a function that calls none of the raw builtins and gets no `Ptr` keeps its hints; the result of one that does counts as a machine word | `ax-own-fuzz.py` with functions that use `mem_alloc`; the SQLite suite with `AX_DROPS=check` | small. The shell's structs hold integers that now count as machine words |
| 3b | An element that `set` or `insert` replaces | `@ax_set_drop` frees the old element before the new one goes in. Only where the container owns its parts (`dr_deep`) and no name for a part is alive behind the line (`dr_alive`) | the mutant that leaves out the second condition is red | small |
| 3c | One owner for each field, not for the whole container | the second half of the summary gets a letter for each field of a struct. A shared `name` then no longer keeps the list beside it. A drop then needs a mask of the fields it may enter | as above, with structs that share one field | the pass gets slower; it reads the types of fields from the emitter |
| 4a | A text that is read out of a container and kept | **needs decision 4 of section 8.** With a count: the first word of a text holds its kind in 3 bits; the rest can hold the count, so a text does not grow. `V` for a text that has another owner becomes "count up", and `ax_rt_drop_cell` counts down. Constants and views are never counted | a text in two lists, freed in either order; the count mutant red | every place that compares the first word of a text with 1 must mask it: in rt.ax, gc.ax and the casts of llvm.ax |
| 4b | Views (`s[2:5]`) | a view of up to 64 bytes is copied; a longer one counts up the text it points into, which needs its address: 8 bytes more in a view | `strscan` within 3 % | the copy costs time where today nothing is copied |
| 4c | A result that is new in one branch and a part in the other (`eval` of a constant or of a sum) | with 4a the part is counted up, so that every result is one the caller may drop. For lists and structs a copy, or not proved | the SQLite scans run in constant memory | this is what the shell's scans need |
| 3d | Closures | a closure that does not leave the function owns what only it captured: letter `V` for `ax_closure_set`, and tag 5 in `ax_rt_drop_deep` | the fuzzer's closures, called after the function that made them is gone | small |
| 3e | Two variables that swap in a loop | `dr_one` has one slot for each group. Give each name of the group that is alive at the head of the loop its own slot, and move the slots with the names | the loops of the fuzzer (`carry`), which have this already | medium; gain only in such loops |

**2026-12-30, ADR-0293:** step 4a is built the way the owner chose it: nothing is counted unasked. The program writes `copy(t)` or `shared(t)`, and a place that needs one of them is a warning. The count is a word of
its own behind the head of a text, only in programs that say `shared`, so no place that reads a text had to change. Closures (3d) own what they capture and are freed with it. 4b and 4c are not built.

Steps 3a and 3b are small and safe. The large gain is 4a with 4c, and it waits for the owner. Moving the work into the typed tree, as this document proposed first, is not needed for any of
these. It is needed for `strict` (stage 7), which must name a line of source for each value.

## 8. Decisions for the owner

| # | Question | Recommended | Other way | Price of the recommendation |
|---|---|---|---|---|
| 1 | A value that cannot be proved | warn once per build, collector for that value; `strict` refuses | refuse always, as Rust | the collector stays in the project, and two ways of freeing must work in one program (stage 6) |
| 2 | Until stage 6 | such a value is never freed, as today, and is counted in the build line | wait with everything until the collector fits | a server can still grow, but it says so |
| 3 | `let b = a` on a list, both used later, one changed | keep today's meaning; not proved | make `b` a copy, or refuse | such code gets no benefit until it is changed |
| 4 | Strings read out of a container and kept | a count, on strings only | copy each time; or refuse | one word more per string, and a count at each such place |
| 5 | Is the compiler itself a condition for the switch? | yes for *warn*, no for *strict* | require strict, which means rewriting its shared tables first | the compiler keeps a collector for part of its memory |
| 6 | `AX_DROPS` as it is | keep it off, as a base and a test tool | build `axc` with it now, for 59 % less memory; then the collector that is linked into `axc` must go, since the two exclude each other; or remove it | about 1,300 lines of compiler to maintain |
