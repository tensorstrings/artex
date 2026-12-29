# One gradient: tiers, Dyn, surface, proofs

Date: 2026-12-29. Bead: artex-oqcc. Status: a plan for the owner to decide on. No compiler code was changed.
Read against commit `2524184`. **[M]** measured for this note, **[R]** read in the source, **[I]** inferred,
**[D]** taken from an ADR or earlier note and not checked again, **[S]** seen in a search excerpt of the source only.

Proving the whole compiler has its own document, `proved-compiler-2026-12-29.md`. Section 5 here is short on purpose.

## 1. Summary

**The interpreter is no longer what makes small programs start fast. Process starts are what makes `ax run` slow.**
A prototype that checks, compiles into memory and jumps there, in one process, ran a one-line program in 1.8 ms of
processor time. The interpreter needs 2.2 ms for the same program and `ax run` needs 5.2 ms [M]. A loop program (Collatz
steps up to 100,000) took 33 ms that way and 979 ms on the interpreter [M].

So the gradient does not need several engines. It needs one compiler whose work is done **later, less often, and better
when it pays**.

| Topic | Recommendation |
|---|---|
| Tiers | One typed, lowered form of the program ("Core"). One way to run it: our own backend, in the process, function by function, remembered between runs. LLVM later, for functions that stay hot. No interpreter in the product. `eval.ax` stays as a test tool only. |
| Dyn | Do not start by adding annotations: that was tried here and moved the checks instead of removing them. First make containers remember their element type, then type the compiler's tables as structs, then let a module say "no Dyn". |
| Surface | Retire the flat dialect, the bytecode VM, the old JIT and the old demos. Keep handlers, contracts, grades and macros. Move rare features behind a page called "advanced", not out of the language. |
| Proofs | One definition of meaning is worth more than any single proof. Use proved facts to drop overflow checks. Do not expect proof to remove Dyn checks: types and plain data flow do that. |

**Surprises**

1. 1,733 parameters of the compiler were given real types by a script. The checker found **no** mistake, and the number of
   run-time type checks fell by **0.6%** (12,329 to 12,258) [M]. Reads out of a `List[Str]` are checked again at every
   read, so 853 new checks replaced the old ones.
2. The type checks at Dyn boundaries are **34% of the size of `axc`** as our own backend makes it (5.47 MB with, 3.63 MB without) but only
   **2 to 12% of its time**, depending on the round [M]. Dyn is a size and mistake problem, not a speed problem.
3. Of 354 programs in the repository that are accepted, **11** still need the interpreter, and 8 of those are its own tests [M].

**Owner decisions** are in section 7. Numbers 1 and 3 matter most: may the interpreter leave the product, and may a wrong
`push` stop the program at the `push` instead of at a later read?

### What prompted this, tested

| Observation | Verdict |
|---|---|
| Two ways of running are two places to be wrong | True, and it is more than two: section 2. |
| `ax run`'s interpreter is `prep.ax` | True only for programs with no native form. `ax run` compiles and runs a native program (`llvm.ax`, `axc_run`) [R]. |
| Passes look names up without scope | True. `shadow.ax` renames colliding locals so that the walks do not need scope; it is called at 7 places in four modules [R]. artex-b0ks was one place where the call was missing. |
| The compiler leans on Dyn, so mistakes appear at run time | Half true. 47% of its parameters are Dyn [M]. But typing 1,733 of them found nothing. The mistakes typing would find are in *what is inside* the tables, not in which argument is a table. |
| A Julia-style JIT would help | Not on this evidence. Compiling for the types seen could win 1.2 to 1.4 times on integer, list and field code [M]. |

## 2. Tiers

### 2.1 Every way code runs today

| Way | Where | For | Values | Cannot do |
|---|---|---|---|---|
| Native, own backend | `llvm.ax` to IR text, `own.ax` | `run`, `build`, `test` | tagged words | 11 programs, below |
| Native, LLVM | the same IR, `opt` and `llc` | `--release` | the same | the same |
| Prepared evaluator | `prep.ax`, 1,689 lines | fallback, prompt, constants, `interp-test` | tagged words, plus two cells of its own (`prep.ax`, kinds 7 and 8) | what it refuses goes to `eval.ax` |
| Tree walker | `eval.ax`, 3,042 lines | the reference; messages for `prep.ax` | `AV`, a second value model | slow: 20 to 200 times slower than `prep.ax` [D] |
| JIT | `jit.ax`, 143 lines, and about 350 in `eval.ax` | `AX_JIT=1`, off by default | both, converted at each call | only functions over integers and strings, at most 6 parameters |
| Bytecode VM | `emit.ax` and `vm.ax`, 1,421 lines | the tier fuzzer and a few tests | a third model: Bool is 0 or 1 | effects beyond a small set |
| Typed core evaluator | `core.ax`, `core_lower.ax`, 546 lines | two test units | its own | calls, loops, heap; nothing uses it to compile |

That is **seven ways to run and four value models** (tagged words, `AV`, the VM's, the core's). The native backends share one emitter, so their
meaning is written once. The meaning of `+`, `get`, a match or a handler is written in `rt.ax` with `llvm.ax`, in `eval.ax`, in `prep.ax`
(the successful cases only) and in `emit.ax` with `vm.ax`.

Two more places hold meaning twice, and are easy to miss:

- **Types are worked out twice.** `typeck.ax` infers a type for each expression and stores none (`tc` returns it, no table keeps it) [R].
  `llvm.ax` then finds evidence again with walks of its own: `fs_int`, `fs_str`, `fs_dyn` and others, 19 functions [R]. artex-b0ks was a wrong answer of this second,
  weaker type checker. The interpreter was right because it does not have one.
- **Builtins are known by name in many files.** `push` is named in 18 modules, `get` in 17, `str_to_int` in 10 [M]. 97 functions have their own case for
  at least 20 of the 27 forms of the syntax tree [M].

### 2.2 Which programs still need the interpreter

`axc check --native` over every program with a `main` in the examples, tour, reference, benches, apps, library and tests [M]:

| Result | Programs |
|---|---|
| native | 343 |
| falls back | 11 |
| refused by the check | 111 (many are examples of errors; they were not looked at one by one) |

The 11: eight in `tests/prep` (they store to raw memory in a body that runs again, ADR-0252), `tooling_3` (the same cause, written to show the fallback),
`pitfalls_9` (an operation nobody handles, written to show that) and `autodiff_nested`. So the fallback serves **one** program that is not about the fallback.

### 2.3 Where the time goes

Least processor time in milliseconds, 9 to 31 runs each, load average 16, `PATH` limited to the system directories [M].

| | one line | tak(18,12,6) | Collatz to 100,000 | 3M typed additions |
|---|---|---|---|---|
| `check` | 1.2 | 1.2 | 1.4 | 1.3 |
| `emit` (parse and write IR, no check) | 1.0 | 1.1 | 1.4 | 1.2 |
| `build` | 4.3 | 4.5 | 5.1 | 4.9 |
| `run` | 5.2 | 5.5 | 31.6 | 10.3 |
| interpreter (`interp-run`) | 2.2 | 5.6 | 979 | 254 |
| **in one process, in memory (prototype)** | **1.8** | **2.1** | **32.5** | **6.7** |
| the built program alone | 0.4 | 0.4 | 25.4 | 4.9 |

Inside the prototype, on the one-line program: check about 1.4 to 2.1 ms, emit 0.2 to 0.3, machine code 0.3 to 0.5 (wall time, noisier than the table).

`build` costs 4.3 ms although check, IR and machine code need under 2. A trace shows why: it starts a shell that starts `axc` again for the
check, then a shell that starts `rm` and `mv` [M]. The prototype is 25 lines over `compile_ll_applib` and `ow_mem`, which exist for the JIT.
On a machine that is less clean the gap is larger: with a wrapper around `rm` in the `PATH`, `build -o` took 14 to 18 ms.

**The limit of this result: larger programs.** The ledger app with its library, called without arguments so that it stops at once [M]:

| | `axc` made by LLVM (the installed one) | made by our own backend |
|---|---|---|
| `check` alone | 81 ms | 136 ms |
| interpreter, with its check | 77 ms | 139 ms |
| in one process, everything compiled | about 130 ms [I] | 219 ms |
| `build` | 270 ms | - |

The prototype was made by our own backend, so only the right column compares like with like. The 130 ms is scaled from it.

Writing the IR (950 KB) is the cost here; turning it into machine code took about 31 ms of wall time. The interpreter wins because it prepares only the functions the
entry can reach, when it can reach them. **So "no interpreter" needs compiling on demand or remembering; without one of the two, a 2,000-line program starts 50 to 80 ms later.**

Large units: `ax test` of a unit that imports the compiler takes 9.1 s, its interpreter side 3.4 s [M].

### 2.4 Three architectures

**A. One lowered form, a small interpreter for it, and the native backend.** What JavaScript and Java engines do.
For: starts at once at any size; works where there is no backend. Against: still two executions to keep equal; needs a new interpreter and a
way to move between the tiers. Deegen makes both from one description of each bytecode ([paper](https://arxiv.org/abs/2411.11469)) [S], but that is
a tool as large as our backend.

**B. No interpreter. A fast backend in the process, on demand, remembered.** What Julia does at first call, and what V8 does for WebAssembly, where both
tiers were compilers in 2022 ([Titzer](https://arxiv.org/pdf/2205.01183)) [S].
For: one execution, one value model, one set of messages. Against: each platform needs a backend before anything runs (true today already, since `axc` is
native); the emitter must become able to work function by function. Julia shows the danger: without stored machine code every session paid again. Storing it in 1.9 is
reported to have cut a first CSV read from 11.66 s to 0.08 s ([release notes](https://julialang.org/blog/2023/04/julia-1.9-highlights/); the figures are from a second source) [S].

**C. An interpreter only as the judge in tests.** Not a rival to B but the other half of it. Cost: the judge must cover the language, so a new feature is still written
twice, once in the product and once in the judge. Users never meet a difference.

| | A | B | B with C |
|---|---|---|---|
| Executions a user can meet | 2 | 1 | 1 |
| Independent check of the compiler | yes | no | yes |
| Start, small program | about as today | 1.8 ms | 1.8 ms |
| Start, 2,000 lines, first time | about 80 ms | about 130 ms [I], less when on demand | the same |
| New code to write | interpreter, tier switch | on-demand emission, store | the same |
| Lines that leave `axc` | about 4,500 | about 6,500 | about 6,500; 3,000 of them move to the tests |

**Recommendation: B with C.** The gradient then has one mechanism and four positions, and a program moves along it without being told:

1. **First run:** a function is compiled when it is first called.
2. **Next runs:** its machine code is taken from a store. The key is its Core, the facts it used about other functions, and the compiler's version.
3. **Hot over several runs:** LLVM, where it is installed, compiles that function in the background. `--release` does it for all at once.
4. **`ax build`:** the same store, written into a file.

Position 3 is worth less than it sounds: LLVM's code is usually 1.3 to 2.5 times faster than ours [D], 1.8 times on Collatz here [M]. It comes last.

### 2.5 What happens to the rest

| | |
|---|---|
| **Prompt** | An entry becomes a function compiled in memory. Its values are already native words (ADR-0248), so the session's list of values stays as it is. An entry takes 3 ms today, mostly parsing [D]; compiling adds under 1 ms for a small one [I]. |
| **Constants worked out at compile time** | They need a step limit and must not end the compiler (`comptime.ax`, `pm_new`: 2,000,000 steps). The emitter adds a counter at each function entry and loop, and the constant runs in a child process. The count must not depend on optimization, so it belongs in Core. |
| **Handlers that resume more than once** | Native since ADR-0252. The replay driver becomes ordinary Core, so there is one version. The raw-memory cases need a run-time test: each run of the body gets a number, and a store to a block born under an older number stops the program with the interpreter's message. |
| **Operations nobody handles** | A check error where the check can see it, else a named death in native code. artex-v8dk asks for the rule already. |
| **`ax test`** | Compile the unit in memory once, run each test in a child process. The child keeps today's protection against crashes. |
| **The dead program** | A program run in memory must not take `axc` down with it, nor inherit its files. Run it in a forked child, or let `axc` become the program. |
| **`ax restricted`** | Compiling in memory needs executable pages. The sandbox must allow that before the program starts, and not after. To be checked by whoever does this step. |
| **Apple Silicon** | Code in memory is not built there; the JIT goes through a signed library [R]. Until that is solved, `run` stays as it is on that platform. |

### 2.6 Does it fit a fully proved compiler?

Helps:
- One lowered form with a small evaluator **is** the statement a proof needs: "native code of Core `c` behaves as `core_eval(c)`".
- Without fallback, tier switch and `AV` conversion there is less to prove, and no "unless it fell back" in the theorem.
- Resolved names and stored types remove facts that a proof would otherwise have to find again.

Hinders:
- Code from a store and from LLVM lies outside the proof. The store must keep a hash of the code, and a proved build must be able to ignore it. LLVM must stay optional.
- A counter in constants, replay of bodies, and pages made executable at run time are all part of the semantics or the trusted base, and must be written down.
- Core shares its lowering with native code. **A mistake in the lowering would be invisible to a judge that runs Core.** This is the reason to keep
  `eval.ax`, which reads the source tree, until the lowering itself is proved or checked per compile.

Three rules keep the door open: *one* definition of meaning; types stored on every node of Core; no decision by name (names become numbers of definitions,
builtins become constructors of an enum).

ADR-0178 proposed such a core and built its first piece. This plan makes it the centre. It needs calls, loops, heap cells, floats and closures, and one change ADR-0178
already noted: a guard may be missing if the instruction says which fact replaces it.

## 3. Dyn

### 3.1 How much

Counted by a script over the text, without comments and strings [M].

| | functions | with a Dyn | parameters | of them Dyn |
|---|---|---|---|---|
| compiler | 9,059 | 6,356 (70%) | 24,904 | 11,716 (47%) |
| standard library | 594 | 330 (56%) | 1,127 | 326 (29%) |
| compiler tests | 4,766 | 515 (11%) | 3,189 | 561 (18%) |
| examples | 221 | 49 (22%) | 276 | 47 (17%) |
| apps | 388 | 36 (9%) | 513 | 17 (3%) |
| tour, bench | 167 | 1 | 160 | 0 |

**User programs are fine. Dyn is a problem of the compiler and of the library.** In the ledger app 40 of the 54 uses are in one test file.

Why, in the compiler. Sorted by parameter name, so approximate:

| Why | Parameters | Share |
|---|---|---|
| state of a walk, kept in a dict or list (`ctr`, `st`, `cx`) | 1,911 | 16% |
| lists of plain values (`xs`, `acc`, `ks`) | 1,818 | 16% |
| environments and sets with text keys | 1,671 | 14% |
| the symbol table (`ft`, `ftable`) | 1,371 | 12% |
| lists of syntax nodes | 759 | 6% |
| terms and formulas of the verifier | 468 | 4% |
| buffers of text | 442 | 4% |
| tokens | 431 | 4% |
| not sorted | 2,845 | 24% |

Nearly all of it is **habit from before the language had the type**: structs with named fields, `Dict[Str, T]`, `List[AE]` all work now, and `core.ax` uses them. One group has a real reason. The symbol
table is one dict with **more than 500 kinds of key** (`"@op:"`, `"@row:"`, `"$loop"`; 520 different prefixes in literals), each with its own type of value [M].

### 3.2 What it costs

| | typed | Dyn |
|---|---|---|
| 3M integer additions through a call | 3.4 ms | 4.7 ms |
| 3M reads of a list | 5.3 ms | 6.1 ms |
| 3M reads of two struct fields | 12.5 ms | 16.4 ms |
| 3M float steps through a call | **262 ms** | 266 ms |

(Least of 25 runs, whole process [M].)

- Integer, list and field code: Dyn costs 15 to 40%.
- **Floats gain nothing from a type.** Both versions allocate a cell for each step: 185 to 232 MB for 3M steps [M]. A type that reaches the calling convention would help
  far more here than anything done about Dyn. Not looked into further.
- In the compiler, with the boundary checks left out: 5,473,088 to 3,634,752 bytes, 1.18M to 0.92M lines of IR, and 7.15 to 6.56 s to compile itself (least of nine runs each;
  the three rounds gave 11%, 12% and 2%, so the machine's noise is as large as the effect). Both compilers wrote the same output [M].

### 3.3 Why annotations alone do not help

Two trials on a private copy, each checked and emitted [M]:

| Trial | Checker | Checks at run time |
|---|---|---|
| before | ok | 12,329 |
| `ft`, `ftable`: `Dict[Str, Dyn]`; `toks`: `List[Str]` (1,733 places) | ok | 12,258 |
| the child lists of the syntax tree typed (`List[AE]`, `List[AArm]`, `List[APat]`) | ok | 12,463 |

(This is `axc emit artex.ax`, 6,111 functions. The full compiler has 19,313.)

The reason is a rule. A `List[Str]` may also be known elsewhere as a Dyn, and someone may push a number through that name. So a `List[T]` is a claim that is **tested at each read** (ADR-0159),
and a value that comes from a Dyn table is tested when it enters. A struct field is not tested when it is read, because its type was tested when it was made.

This is known from the literature. With checks at each use ("transient"), fully typed code is the slowest case, since each annotation adds checks
([Nom, OOPSLA 2017](https://www.cs.cornell.edu/~fabianm/papers/nomalive-oopsla17-tr.pdf)) [S]. With proxies instead, partly typed programs were up to about 100 times slower
([Takikawa and others, POPL 2016](https://www2.ccs.neu.edu/racket/pubs/popl16-tfgnvf.pdf)) [S]. The third way is **monotonic references**: a container remembers the most precise type it was given, and
writes are tested, not reads. Typed code then pays nothing for a read ([Siek and others, ESOP 2015](https://link.springer.com/content/pdf/10.1007/978-3-662-46669-8_18.pdf)) [S].

### 3.4 What to change in the language

1. **Containers remember their element type.** A list or dict cell carries the number of its element type (types have numbers since ADR-0246).
   - `let xs: List[Str] = list()` is born with it. A Dyn list that enters a `List[Str]` is walked once, then marked.
   - A write through a Dyn name compares one number. The wrong `push` stops there, with the place of the push. Reads in typed code are not tested.
   - It answers artex-w8oo: the wrong push is refused where it happens.
   - Costs: a program that puts mixed values into a list it also passes as `List[i64]` stops earlier than today. A first crossing is linear in the length. The mark needs a place in the cell (ADR-0240 is
     redesigning the cell anyway). Every raw write of the runtime into a list must keep the mark right; that is the risky part.
2. **Raw words get their own type** (artex-l6u5). Dyn today also means "machine word" in `rt.ax`, `gc.ax` and foreign calls, and every rule about Dyn has an exception for it.
3. **Typed library signatures.** `map[T, U](xs: List[T], f: (T) -> U)` instead of `(Dyn) -> Dyn`. `std::list` has 121 uses of Dyn, `std::prop` 160. Interfaces work now (ADR-0245), so nothing blocks this. It also types the user's lambdas.

### 3.5 Behaviour where Dyn stays

- **A module can say "no Dyn"**: `dyn = "deny"` in `artex.pkg`, or a line at the top of a file. An unannotated parameter or a value of type Dyn is then an error with the place. New projects get it by default; `ax -c`, the prompt and files outside a project do not.
- **A repeated check is dropped** where the same name was tested before on every path. An earlier count found 23% of the checks repeat one with the same message on a name that is stored once; an upper bound [D].
- **`ax explain --dyn f.ax`** lists each place where a Dyn enters typed code and where that Dyn came from. The message at run time says the same: "it was put in at `x.ax:12`" when the container is marked.
- **The editor** shows the type of a name, and Dyn in a warning colour. Needs the stored types of step 3 below.
- **Lint:** a rule that says a Dyn parameter is always called with one type. The checker knows all call sites of a unit.

### 3.6 Moving the compiler

Order by what finds mistakes, not by count:

1. **The function record.** Today a list with nine slots read by number: `get(rec, 4)`. The compiler has 6,161 reads of a fixed slot in all [M]. A struct `Fn { params, body, .. }` turns a wrong slot into a check error, and its fields are not tested at reads.
2. **The symbol table** becomes a struct `Unit` with a typed dict for each kind of fact: `rows: Dict[Str, List[Str]]`, `fns: Dict[Str, Fn]`. A misspelt `"@rwo:"` answers "absent" today; a misspelt field is an error. This is the prize, and it can go one key family at a time while the old dict remains.
3. **Walk states** (`ctr`, `st`, `cx`) become structs, one module at a time. `macro.ax` and `lint.ax` have such structs already, though many of their fields are still Dyn.
4. **Lists** after marked containers exist, by script, as in the trial above.
5. When a module has no Dyn left it gets `deny`, so it cannot come back.

**Numbers to watch:** Dyn parameters in the compiler (11,716), boundary checks in `gen2.ll` (19,313), size of `axc` made by our own backend (5.47 MB; the installed one, made by LLVM, is 3.96 MB). Goal after 1 to 4: under 3,000, under 6,000, under 4.2 MB. The goals are estimates, bounded by the 3.63 MB measured without checks.

## 4. Surface

### 4.1 What is used

Uses / files, counted by pattern, so approximate [M].

| Feature | std | apps | examples, tour | tests | Compiler code |
|---|---|---|---|---|---|
| `handler`, `with` | 10/2 | 32 uses | 97 uses | 644 uses | about 1,000 lines of emitter for replay and abort alone |
| `try .. handle` | 0 | 11/9 | 10/7 | 107/25 | shared with the above |
| `gr[..]` on an operation or parameter | 0 | 0 | 11/7 | 52/36 | `grade.ax`, `ugrade.ax`: 3,367 with all grades |
| named handler (`with c = H`) | 0 | 0 | 30/8 | 99/16 | part of the emitter |
| `lin`, `aff` | 0 | 3/1 | 11/6 | 9/4 | in `grade.ax` |
| `defect` | 0 | 0 | 10/3 | 5/1 | `eps.ax`, 659 |
| contracts (`where`) | 0 | 102/12 | 22/7 | 342/21 | verifier 10,411 with solver, certificates, laws |
| `lemma` | 0 | 16/6 | 0 | 25/3 | in the above |
| `pure fn` | 335/23 | 19/6 | 0 | 3/1 | small |
| `structure`, `instance` | 22/1 | 0 | 0 | 18/11 | `iface.ax`, 890 |
| `macro` | 0 | 0 | 3/1 | 1/1 | `macro.ax`, 890 |
| `implement .. by`, `carry` | 0 | 0 | 0 | 0 | one reference snippet |
| `infix` and other notation | 0 | 0 | 2/1 | 0 | in `parse.ax` |
| `type X = ..` | 0 | 0 | 0 | 2/1 | small |
| `?` | 0 | 0 | 2/1 | 5/1 | small |
| bare `use m`, flat dialect | 0 | 0 | 2 files | 1 file | branches in `resolve.ax`, `visibility.ax`, `methvis.ax` |

Three remarks. Macros and interfaces are days old, so low use says nothing about them yet. The library declares almost no contracts, though the language is about them. And `lemma`, `where` and effects are used by the one real program, the ledger.

### 4.2 Proposals

| What | Do | The user sees |
|---|---|---|
| **Flat dialect** | **Retire.** Only 9 files in the repository depend on it: five compiler files outside `axc` (`lang`, `tc`, `parser`, `laws`, `laws_demo`), two example files, one test helper and one snippet that shows it. `use m` then always means `m::name`, and `pub` always counts. A file without `use` does not change. | One rule for names. An error with a fix for `use m` followed by a bare name. |
| **Bytecode VM** | **Delete.** 1,421 lines in `axc` that only the fuzzer and a few tests run. Nine helpers that `llvm.ax`, `typeck.ax` and `verify.ax` take from `emit.ax` move first. | Nothing. |
| **Old JIT** (`AX_JIT`) | **Delete** when running in memory is in. The backend it calls is kept and becomes the main path. | Five fewer variables. |
| **Old demos** (`lang`, `tc`, `parser`, `units`, `admit`, `legible`, their demos) | **Move out of `compiler/selfhost`** or delete; 1,601 lines, not in `axc`. | Nothing. |
| **Environment variables** | 27 are documented, 40 read. Make the ones about tiers go away with the tiers; the rest become options or stay internal. | A short table. |
| **Memory: unset, `collected`, `manual`, `manual-debug`, `owned` (reserved)** | **Merge into one choice with a good default**, not five settings: `collected` for programs, `manual` for those that ask in `artex.pkg`, and `--debug-memory` as an option on either. Today's default never frees, which is the wrong one for a server. | A program that runs for a week does not grow. Needs the collector to be cheap: it cost the ledger 130 ms [D]. |
| **`implement`, `carry`, notation, `defect`** | **Keep, and move to an "advanced" page.** No new work until a program needs them. | A shorter first read. |
| **The zero-knowledge stack** (about 1,500 lines outside `axc`) | **Move to a package** when packages by path exist. `acir.ax` (197 lines) leaves `axc` with it. | `use zk::..` from a package. |

**Things you asked for that this touches, said plainly:**
- *Memory without a collector and a borrow check* (ADR-0168). Not removed. The proposal changes the default and the names, and leaves `owned` reserved.
- *Remembering functions and progressive compilation* are the centre of the plan. *Remembering which handler a function met* (artex-85h4.1) is **put off**: 343 of 354 accepted programs are native, and there the handler is known already.
- *The JIT under the interpreter* (ADR-0100, your choice to port it) **is proposed for removal**. Its purpose, a program that compiles itself as it runs, is kept in a simpler form.
- *Proofs, grades, multi-shot handlers and macros* are not proposed for removal.
- *The zero-knowledge stack* moves. If it is part of the language's identity for you, say so and it stays.

## 5. Proofs, briefly

**What proved facts can remove**
- **Overflow checks.** `axc` has 7,224 (4,115 for `+`, 2,523 for `-`, 586 for `*`) [M]. Many are counters under a tested bound. A checked certificate may remove the check (ADR-0167, proposed). Core must name the fact on the instruction, so that a checker can see why the guard is gone.
- **Bounds and "key is present" checks** where a contract or loop condition says so. Lists are shared and may be changed elsewhere, so only lengths of lists nobody else holds qualify.
- **Repeated Dyn checks**: by data flow over Core. No solver needed.

**What they should not do**
- **Choose the tier.** Hotness is a fact about runs, not about programs. Purity is useful there: a `pure fn` can be run at compile time or in parallel. Position on the gradient must never change meaning.
- **Remove the first Dyn check.** Where a Dyn comes from input or a mixed table, there is nothing to prove. The remedy is a type.

**Failure classes**

| Class | Best remedy | Proof? |
|---|---|---|
| Two tiers disagree | Delete a tier | Not needed after that |
| Wrong name or type in a later pass (artex-b0ks) | Resolved names, types stored once | A small checker of Core on each compile (`core_check`), not a proof |
| Wrong lowering | `eval.ax` as judge, generated programs, all small programs up to a size | Yes, the other document; the most valuable proof there |
| Wrong register or jump in `own.ax` | Comparison with LLVM (exists) | Checking each allocation is cheap; CompCert does that for register allocation [S] |
| Tagged arithmetic, comparison, casts | Prove once: small and closed, and every program uses them | Yes, first target |
| Collector and marks | Stress mode, a model of the marks | Hard: raw memory is outside `ax verify` today |
| Wrong expectation (does a replayed body print twice?) | A decision, written down | No |

**Proof will not help with** speed, compile time, bad messages, missing library functions, wrong specifications, the operating system, LLVM when it is used, or a feature nobody understands.
For scale: Alive2 checks single compiles rather than the compiler, and found 47 new faults in LLVM from LLVM's own tests ([paper](https://users.cs.utah.edu/~regehr/alive2-pldi21.pdf)) [S]. CakeML's newer verified backend is about 100,000 lines of proof
([paper](https://cakeml.org/icfp16.pdf)) [S]. The first is the model for the next steps here, the second for the end goal.

## 6. One plan

Each step is useful alone and leaves the compiler passing its gates. "Files" is a guess at how many are touched, tests not counted.

| # | Step | Needs | Deletes | Known to work when | Files | Main risk |
|---|---|---|---|---|---|---|
| 1 | **Clear out**: VM, old demos, flat dialect | decision 4 | about 3,000 lines, one value model, one dialect | gates green; four value models are three | 15, and imports in about 57 tests | the fuzzer loses its third opinion |
| 2 | **`run`, `-c`, `test` in one process, in memory** (x86-64 Linux). Units above a size keep the separate check process, which exists to give memory back | - | three shells for each run | one-line `ax run` from 5.2 to under 2.5 ms | 4: `llvm`, `own`, `jit`, `elf` | crash and exit status must stay the same; stack and signals |
| 3 | **Types and names decided once**: each name resolved to a definition, builtins an enum, the checker stores the type of each node, the emitter reads it | - | the 19 `fs_*` walks, `shadow.ax` (358 lines) | IR of the compiler equal, or each difference explained; no look-up by callee name in `llvm.ax` | 12 | the largest change to the emitter; do it one fact at a time and compare both answers before dropping the old |
| 4 | **Function record and symbol table as structs** | goes with 3 | slot numbers and most `"@..."` keys | Dyn parameters under 8,000; slot reads by number under 2,000 | 25 | wide but mechanical |
| 5 | **Close the last fallbacks**: raw stores tested at run time, unhandled operation an error, `autodiff_nested` | decision 6 | fallback in `run`, `build`, `test`; the 6 MB program base with the interpreter inside; `--native-only` | 11 programs become 0 | 5 | the run-time test must see every raw store |
| 6 | **Prompt and constants in memory** | 2, 5 | **`prep.ax` (1,689)**, JIT in `eval.ax` (350); `eval.ax` (3,042) moves to the tests | one execution in `axc`; prompt entry under 5 ms | 6 | step counts of constants must be fixed; decision 1 |
| 7 | **Marked containers, raw word type** | decision 3 | checks at reads; exceptions for raw words | checks in `gen2.ll` from 19,313 to under 12,000; ledger not slower | 8: `rt`, `gc`, `typeck`, `llvm`, `eval`, .. | a runtime write that forgets the mark is a silent wrong type; needs a stress mode that tests every mark |
| 8 | **Core for whole functions**: calls, loops, heap, closures, replay. Emit from Core where it covers, count the rest | 3 | the matching parts of `llvm.ax` as they are replaced | share of the compiler's functions that go through Core, printed by the build; goal 100% | 6 | two emitters for a while; each function goes one way only, never both |
| 9 | **On demand and remembered**: function by function, then a store | 3, better after 8 | whole-unit emission for `run` | ledger's first run under 100 ms; second under 40 ms, which needs the check remembered too; one-line edit of the compiler under 1.5 s | 6 | a key that misses a fact gives wrong code: test by replaying old changes and comparing with a clean build |
| 10 | **Typed library, `dyn = "deny"`, lists of the compiler typed** | 7 | most Dyn in `std` | `std` parameters from 326 to under 60; checks under 6,000; `axc` under 4.2 MB | 40, mostly by script | user programs that relied on Dyn signatures |
| 11 | **Proved facts on Core instructions; LLVM for hot functions** | 8, 9 | overflow checks | checks removed, each with a certificate; Collatz second run under 25 ms | 5 | only certificates count, never "z3 only" |

Order: 1 and 2 at once, independent. 3 with 4 is the root of the rest. 5 and 6 finish the tiers. 7 can run beside them. 8 to 11 follow.

**Stop rules**
- Step 2: if crash behaviour cannot be kept in a child process, keep the file and only remove the shells. That alone is most of the gain for `build`.
- Step 6: do not delete `prep.ax` before step 9 starts the ledger in under 100 ms, or accept the loss in decision 1.
- Step 7: stop if the ledger gets more than 3% slower.
- Step 9: earlier seeds showed 1.2% of the emitted code really changing in the median [D]. If the key of a function redoes more than 20%, the facts it uses are too coarse; go back to 3.

**What gets worse meanwhile.** During 8 there are two ways to emit. During 4 the symbol table exists twice. Both should be short.

## 7. Decisions for the owner

1. **May the interpreter leave the product?**
   *Recommended:* yes, after step 9. *Alternative:* keep `prep.ax` as the first position of the gradient. It starts a 2,000-line program 50 to 80 ms sooner than compiling everything, today. It costs
   1,689 lines, a second meaning for each feature, and the exception "unless it was interpreted" in any later proof.
2. **Is `eval.ax` kept as the judge in the tests?**
   *Recommended:* yes, outside `axc`, until the lowering is proved or checked. *Alternative:* delete it and judge with the Core evaluator only. Saves 3,042 lines, and loses the only check that does not share the lowering.
3. **Does a wrong write into a typed list stop at the write?** (artex-w8oo)
   *Recommended:* yes, with marked containers. *Alternative:* leave reads tested. No new risk in the runtime, but typing the compiler then removes almost no checks (0.6% in the trial). A third way, refusing only what the checker can see, does not make reads safe.
4. **May the flat dialect, the VM, the old JIT and the old demos go?**
   *Recommended:* yes. *Alternative:* keep the VM for the fuzzer: 1,421 lines, a value model without Bool, and no effects beyond a small set.
5. **Should programs collect garbage by default?**
   *Recommended:* yes, once the collector costs the ledger under 20%. *Alternative:* the present default, which never frees. It is faster for short programs and wrong for servers, which the next libraries (http, sockets, database) are about.
6. **Do the side effects of a body that is resumed twice happen twice?** Open since ADR-0087 and ADR-0252.
   *Recommended:* yes, as today, and written into Core as the definition. *Alternative:* once, by turning the rest of the body into closures. That is what most people expect. It changes the meaning of existing programs, makes a second form of each function on the way, and has to be settled before any proof of handlers.

## 8. How the numbers were made, and what is missing

- One x86-64 Linux machine with other jobs (load 12 to 31). Processor time of the process and its children, least of the runs. Differences under 5% mean nothing here. The `axc` in the tables is the installed one, made by LLVM. The prototype and both compilers of the "without checks" comparison were made by our own backend, which makes them 1.3 to 1.7 times slower [M]. So the small-program figures of the prototype are on the cautious side. Collatz with `--backend=llvm` was measured in an earlier series under a higher load: 16.6 ms against 30.0 ms.
- Instruction counts would be better. The system does not allow them for normal users.
- The prototype calls `unit_check_err`, `compile_ll_applib`, `ow_mem` and jumps to `ax_main`. It parses twice. It was run on five small programs and the ledger's usage message. **It is not evidence that all programs run this way**: arguments, exit status, collector and deaths were not tested.
- The two typing trials were checked and emitted. The compilers they give were not built or run.
- The compiler without boundary checks was run only on its own source.
- The effect of marked containers is an argument from the counts, not a measurement.
- Not done: the 111 refused programs were not sorted, and small programs that mix Dyn and wrong types were not run on both tiers, because the commands were not permitted. So whether artex-hyyi and artex-bxnr.14 still show is open.
- Sources marked [S] were read as search excerpts. The figures should be checked in the papers before they are quoted elsewhere.
