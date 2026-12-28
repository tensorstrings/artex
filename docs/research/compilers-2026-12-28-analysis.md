# What the other compilers mean for Artex

Written 2026-12-28, after `compilers-2026-12-28.md`. Sources for facts about other compilers are linked there; only new or decisive ones are linked again here. (M) = from memory. Artex facts were checked in the repository at commit `7c7a3a7`. Nothing was built or run except small scripts that read text files.

## 1. The short version

1. **The back end is not the problem.** Our own back end turns the compiler's 33 MB of IR into an object in 0.27 s (ADR-0212). Making that IR takes 4.33 s (ADR-0232). A back end that took no time at all would save 6%. So the ideas FTLC, TPDE and buster are famous for do not buy us much *yet*. What we want is what Zig, rustc and Unison do: not doing the front-end work again.
2. **Remembering functions would work here. This was tested.** Over eleven neighbouring pairs of seeds in git, the median real change was 1.2% of the emitted code. Today a median of 47% *looks* changed, because line positions and running statement numbers are written into each function. Section 4.
3. **We split blocks for every check.** WebKit found that this slows LLVM and weakens its passes, and made a check one instruction. We have about 15,400 type-check deaths in the compiler's own code, and at least a fair share are repeats.
4. **Two ideas we expected to pay were killed by counting:** removing unreachable functions, and merging equal functions. Section 6.
5. **Progressive compiling** is well-trodden, except for one part: a compiler that keeps, between runs, *which effect handler* a function met. No system in the inventory was seen to do that. Section 5.

## 2. Feature matrix

Y yes, P partly, - no, ? not found. Many cells for other compilers are (M).

| | FTLC | GCC | Clang | tcc | rustc | Go | Zig | OCaml | MLton | Virgil | MIR | V8 | HotSpot | **Artex** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Self-hosting | Y | Y | Y | Y | Y | Y | Y | Y | Y | Y | - | - | - | **Y** |
| Own back end, no LLVM | Y | Y | own | Y | P | Y | Y | Y | Y | Y | Y | Y | Y | **Y** |
| No outside linker | Y | - | - | Y | - | Y | Y | - | - | Y | Y | Y | Y | **Y** (x86-64 Linux, arm64 Mac) |
| Whole program at once | Y | LTO | LTO | - | per crate | - | Y | - | Y | Y | - | - | P | **Y** |
| Skips unchanged *checks* | - | - | - | - | Y | Y (package) | Y | Y (module) | - | - | - | - | - | **-** (artex-2go) |
| Skips unchanged *code* | Y (memo) | P | P | - | Y | Y | Y | Y | - | - | - | Y | P | **-** (only the prelinked runtime) |
| Parallel front end | P | - | - | - | Y | Y | P | - | - | - | - | - | - | **-** |
| Parallel back end | Y | LTO | LTO | - | Y | Y | Y | - | - | - | - | Y | Y | **-** |
| Inliner | Y | Y | Y | - | Y | Y | LLVM | Y | Y | Y | Y | Y | Y | **P** (only through LLVM) |
| Value numbering, loop motion | Y | Y | Y | - | Y | Y | LLVM | P | Y | P | Y | Y | Y | **P** (only through LLVM) |
| Vectoriser | Y | Y | Y | - | Y | - | LLVM | - | - | - | - | - | Y | **P** (only through LLVM) |
| Live-range splitting | Y | Y | Y | - | Y | Y | P | P | Y | ? | Y | Y | Y | **-** |
| Profile-guided | Y | Y | Y | - | Y | Y | - | - | - | - | - | Y | Y | **-** |
| JIT or tiers | - | lib | ORC | run | - | - | - | - | - | interp | Y | Y | Y | **P** (interpreter; JIT off by default) |
| Memory | manual | manual | manual | manual | owned | GC | manual | GC | GC | GC | - | GC | GC | **GC, regions, raw memory** |
| Overflow stops the program | UBSan | UBSan | UBSan | - | debug | - | safe modes | - | Y | - | ops | - | - | **Y** |
| Contracts and proofs | - | - | - | - | tools | - | - | - | - | - | - | - | - | **Y** (`ax verify`) |
| Effects in types | - | - | - | - | - | - | - | - | - | - | - | - | - | **Y** |
| Debug line tables | P | Y | Y | Y | Y | Y | Y | Y | P | ? | - | n/a | n/a | **-** |
| Cross-compiling | P | build | Y | build | Y | Y | Y | - | P | Y | - | n/a | n/a | **-** |
| Errors as data, with fixes | Y | Y | Y | - | Y | P | - | - | - | - | - | n/a | n/a | **P** (JSON; one error per run) |

Where Artex already stands level or ahead: a small self-made tool chain with no linker, traps on overflow, proofs, effects, and tests that compare two back ends and an interpreter. Its executable is a copy of a prelinked base plus our code, which is FTLC's "precompiled runtime" idea by another road.

## 3. Where Artex's time goes

| Work | Time | Source |
|---|---|---|
| small `ax build` | 9 to 10 ms, of which check 4.4 | ADR-0212 |
| `check apps/ledger` | 0.184 s | ADR-0232 |
| `verify apps/ledger` | 0.98 s | ADR-0232 |
| check a unit that imports the compiler | about 2.2 s | ADR-0206 |
| emit the compiler as IR (74.5k lines) | 4.33 s; 6.28 s when our back end built `axc` | ADR-0232 |
| that IR to object | 0.27 s | ADR-0212 |

That is about 17k lines a second. Very rough neighbours, on other machines and languages: Roc debug 25 to 76k, V with Clang 100k, V with its own back end 700k, tcc 1.2M, Carbon's checker about 1M. The gap is in the front end. Small programs are already fast, so this matters for large units, for the compiler's own edit cycle and for tests.

Shape of the emitted code (counted in `gen2.ll`): 8,120 functions, 1.04M lines, 142k blocks, 78,799 `alloca`, 183k loads, 101k stores. Average 3.8 KB of text for each function.

Speed of programs (bench of 2026-12-27, against C -O2): ledger 6.5x, closures 3.5x, strscan 2.3x, binary_trees 2.2x, intloop 2.0x; the rest 1.0 to 1.9x.

## 4. The experiment that was possible by reading: does a function memo hit?

`compiler/seed/axc.ll.gz` is the emitted IR of the compiler, and git has it for each change. Twelve neighbouring seeds were compared, function by function. String constants were compared by content, not by number.

| Seed (against the one before it) | Changed as emitted | Changed when positions and statement numbers are left out |
|---|---|---|
| `a503a99`, one line added to `llvm.ax` | 1,673 functions, 38% of bytes | **3 functions, 0.2%** |
| `d95de5f`, typed raw memory | 3,898, 70% | 432, 8.0% |
| `624c6b2`, paged collector | 1,117, 27% | 8, 1.2% |
| `1ff5caa`, views of texts | 1,116, 27% | 4, 0.5% |
| `2e01ef0`, return inside a loop | 2,233, 47% | 34, 0.9% |
| `d644092`, reads in place | 2,883, 60% | 392, 6.9% |
| `40db300`, direct branches (new code shape everywhere) | 6,134, 93% | 5,844, 89% |
| `a59ace8`, one lookup | 1,180, 28% | 16, 1.4% |
| `4883d1e`, unknown name in a pattern | 535, 11% | 15, 0.3% |
| `876879c`, loop invariants | 3,008, 62% | 97, 2.5% |
| `b277f34`, library reach | 3,348, 66% | 64, 0.7% |

Median: 47% of the bytes change as emitted, 1.2% when normalised. In `40db300` the emitter itself changed what it writes, so nothing could be kept.

Of the 3 functions in the first row only one, `dg_code`, is the function that was edited. The other two differ by two more running numbers, `$rgv$N` and `$rgx$N`, which the script did not remove.

Two causes: the text of a source place is a constant that each check's failure call points at, so one new line shifts all places after it; and `$stmt$<token index>` names (`parse.ax:364`) count tokens from the start of the unit.

**Limits of the test.** All string constants were blanked in the last column, so a function in which only a literal changed counts as unchanged. The true figure is a little higher. It says that the *output* is stable. It does not say how cheaply we can know that *before* emitting, which is where the time is.

## 5. How this bears on "programs that compile themselves as they run" (artex-85h4)

Yes, it is related, and the survey gives both warnings and one open space.

What others have done:
- **Counting and tiers**: HotSpot (thresholds that rise when the compile queue is long), OpenJ9 (five levels, sampling), V8 (four tiers), Julia (compile per argument types at first call).
- **Remembering between runs**: HotSpot's AOT cache keeps profiles, and JEP 544 adds code: 280 ms down to 132 ms at start in one outside test. OpenJ9's shared cache. V8's code cache (M). Julia's package images. FTLC's memo on disk.
- **Compiling for what was seen**: SpiderMonkey's Warp compiles the inline caches themselves; YJIT and MIR work a basic block at a time.

What was not seen in any of them: **the handler of an effect as the thing a function is specialised for and remembered by.** Koka and Effekt pass handlers as arguments ahead of time. JITs specialise on types and call targets. Joining the two is a possible novelty. This is "not found in the inventory", not proof that nobody did it.

Warnings:
- ADR-0212 measured that a JIT under the default interpreter would save at most 0.1% on existing scalar programs and 5% on wide ones, since 93% of the time was reading, checking and preparing. For most of our programs the tier to add is therefore "remember the check and the code", not "find hot loops". **Idea 2 below is the base of both.** On the one hand-made loop program the gain is real: 222 ms to 56 ms (artex-85h4).
- A cached answer must include everything it rested on. `docs/research/sota-interpreters.md` already notes that the old JIT cache key was a 40-bit hash that left out the emitter. FTLC uses 128 bits and includes facts about callees and the options.
- Keep the interpreter as the judge: a guard that fails returns to it.

A natural order: (a) one store of functions by content key, filled by `ax build` and by the running program alike; (b) the running program records hot functions and the handlers met; (c) the next run or `ax build` starts from that record.

## 6. Ranked ideas

Gains marked *est.* are estimates by the writer. Ranks weigh gain, cost and how sure we are.

### 1. Make emitted functions independent of where they stand in the file
- **From**: Go 1.27 (stable closure names), Zig (positions relative to the declaration) (M), Unison (names are not part of the hash).
- **What**: put source places in one side table per unit, or as an offset from the start of the function; number `$stmt$`, `$rgv$`, `$rgx$` and `$rgn$` from the start of the function.
- **Gain**: none by itself. It turns a median 47% apparent change into 1.2%, and is needed for ideas 2 and 9. Seed diffs in git also shrink.
- **Cost**: small; it touches `ll_pf_pos`, `parse.ax:364` and every use of `$stmt$`. Needs a re-bless.
- **First experiment**: change only the `$stmt$` numbering, emit the compiler before and after adding a blank line, and count the functions that differ. Kill it if positions cannot be separated without slowing the failure path or changing messages.

### 2. Remember checked and emitted functions
- **From**: FTLC (memo with 128-bit key), Zig (exact dependency graph), rustc (red-green queries), forge.
- **What**: key = hash of the function's syntax, the signatures and other facts it used from callees, and the compiler's own version. Value = "checks passed" and the emitted IR (later, machine code). **The key must be taken before emission**, because the back end is only 6% of the time.
- **Gain**: *est.* a second build of the compiler from about 4.6 s to 1 to 1.5 s, limited by reading and by whole-unit passes. Nothing for a first build. Little for small programs, which take 10 ms already.
- **Cost**: large. We have whole-unit walks, and facts that flow between functions (layouts, known containers, purity). Overlaps artex-2go.3; ADR-0206 turned down a disk cache then because it must be made invalid correctly.
- **First experiment**: no cache yet. Log, for each function, every fact emission reads about another one. Then replay the eleven changes of section 4 and count how many functions a key made of those facts would redo. Kill it if the median is over 20%, or if a function's output ever changes while its key does not.

### 3. `match` as a jump on a number
- **From**: OCaml, GHC, MLton, every C compiler's `switch` (M).
- **What**: give each constructor a small number, test it with a jump table or a binary search. Our back end needs a `switch` (it accepts none today).
- **Gain**: the arm tests were about 12% of `ax check` of a large unit (artex-teu9, profile of 2026-12-25), so at most about that; also run time of programs with wide matches, and smaller code (5,292 calls of `ax_is_variant_r` in the compiler).
- **Cost**: medium. Dyn values, open unions and the interpreter must agree on the numbers.
- **First experiment**: hand-write one hot walk of the checker with a number test on a private copy, and time `ax check` on a unit that imports the compiler. Kill it under 4%.

### 4. A check is one instruction, and is made once
- **From**: B3 ([WebKit](https://webkit.org/blog/5852/introducing-the-b3-jit-compiler/): splitting blocks for checks slowed the compiler and hid optimisations), LuaJIT and V8 (redundant guard removal).
- **What**: write a type check as one IR operation that names its failure; do not test again a variable already tested on every path before.
- **Evidence**: 15,414 `ax_cast_die` calls in the compiler; 3,573 (23%) repeat a check with the same message on a variable that is stored only once. That is an upper bound for this kind: it did not test that the first check always comes first. Lines naming casts are 4.1 of 31 MB.
- **Gain**: *est.* 5 to 10% fewer IR lines and a smaller `axc`; some run time in Dyn-heavy code.
- **Cost**: small for the repeats (a set of "already checked" names in `ll_cast`, dropped at joins and assignments); medium for the one-operation form, as LLVM's text must still be written for `--backend=llvm`.
- **First experiment**: the repeats only, within straight-line code. Compare `gen2.ll` size, `axc` size and emit time. Kill it if the IR shrinks by less than 2%.

### 5. Count instructions, not seconds, for every commit
- **From**: LLVM's compile-time tracker (M); LLVM 23 gained 6.75% by many steps of 0.3 to 1.3% that a clock would not show.
- **What**: `perf stat -e instructions:u` over five fixed compiles, with peak memory and binary size, kept in a table in the repository.
- **Gain**: none directly. It makes gains under 3% visible on a busy machine, where our bench reports call their own numbers noisy.
- **Cost**: very small. **First experiment**: run it twenty times on one commit; kill it if the spread is over 0.5%.

### 6. Our own back end: divide by a constant, and keep loop values in registers
- **From**: GCC, Clang, Go (division by multiplication); FTLC, MIR, Go (splitting live ranges).
- **What**: multiply-and-shift for division by any constant; split a value that is live across a loop but not used in it. Today a value gets one place for its whole life, and floats that cross a call always go to memory.
- **Gain**: *est.* up to 2x on loops full of divisions, 5 to 15% on call-heavy loops. Run time only. No gain in compile time.
- **Cost**: division about 100 lines; splitting several hundred. MIR shows the ceiling: 24k lines of C reach 81% of gcc -O2.
- **First experiment**: division alone (artex-afz0.4), on intloop and one digit-printing loop. Kill splitting if a count shows few spilled loads inside loops.

### 7. A small middle step before our back end, with gates
- **From**: FTLC (each pass first asks "does this function have any?"), QBE and MIR (short list of passes).
- **What**: value numbering, moving repeated loads and checks out of loops, inlining the fast path of `ax_get`, `ax_field` and `ax_len`. *Not* a general inliner: only 2,668 of 144,629 calls (1.8%) go to small functions of our own.
- **Gain**: *est.* 10 to 30% on code from our back end, which is 1.0 to 2.1x slower than Clang's. It also speeds `axc` where LLVM is absent (6.28 s against 4.33 s).
- **Cost**: 1,000 to 2,000 lines, and about 10 to 20% more back-end time, which is small in the total.
- **First experiment**: open-code only the fast path of `ax_get` on a known list, when our back end is in use. Kill it if ledger and emit time move under 3%.

### 8. Say what the optimiser did, as data
- **From**: FTLC `--facts`, SBCL's notes, GCC and Clang remarks.
- **What**: per function: compiled or interpreted, why not; loops fused; allocations left; checks removed and kept. Feeds `ax explain` and the tests.
- **Gain**: no speed. Shows regressions, and tells users why a function is slow. Step 5 of artex-85h4 wants the same.
- **Cost**: small. **First experiment**: allocations left per function for ledger; see whether the top five explain its 6.5x.

### 9. Remember what ran hot, and under which handler
- **From**: HotSpot's AOT cache, OpenJ9's shared cache, SpiderMonkey's Warp.
- **What and why**: section 5. **Gain**: up to 4x on loop-heavy programs that fall back to the interpreter; near nothing on others by our own measurement. **Cost**: large; needs 1 and 2.
- **First experiment**: record only. Over the demos and tests that fall back, how many functions run more than 32 times, and how many ever see a second handler? If one handler covers over 95%, a guard is cheap and the idea stands.

### 10. Give our back end the IR without the text
- **From**: FTLC, Zig, Go, forge: one process, flat arrays, no text between the stages.
- **Gain**: *bounded*. Reading and compiling the text is 0.27 s in all, so the reading side saves less than 6%. The writing side may be larger, but **nobody has measured what share of the 4.33 s is making strings**. ADR-0212 names this as a later option.
- **Cost**: large; two outputs to keep alike, since the text is also the seed and our check against LLVM.
- **First experiment**: a profile of `emit` split into type work, `push` and string building, and the rest. Go on only if string work is over 25%.

### 11. Compile functions side by side
- **From**: FTLC, Go, Zig, Binaryen: largest first, and only as many threads as the work pays for.
- **Gain**: at most 0.2 s of 4.6 on the back end today. Worth it after 2 and 10, or for `ax test`. rustc's parallel front end gains 22% with two threads after years of work.
- **Cost**: large in a language without threads. **First experiment**: fork two processes, each compiling half the functions, and join the bytes.

### 12. Line tables, and Linux on arm64
- **From**: Go, Zig, FTLC. `a64.ax` and `owa.ax` already exist for the Mac, so arm64 Linux is mostly an ELF writer and system calls. Line tables let `perf` and `gdb` name our code, which ideas 3, 7 and 10 need for profiling. **First experiment**: a symbol table only; see if `perf report` names functions. *Est.* no speed gain; a size cost of about 5%, optional.

## 7. Ideas turned down, and why

| Idea | From | Why not |
|---|---|---|
| Remove unreachable functions from `axc` | Go, MLton, FTLC | **Counted**: 9 functions, 3 KB of 31 MB are unreachable. ADR-0233 already cut the library. artex-nog6 may still help odd units, but not the compiler |
| Merge equal functions | forge, FTLC, linkers | **Counted**: 161 copies, 54 KB of 31 MB, 0.2% of the text |
| Copy-and-patch | CPython 3.15 | Needs Clang to make the templates; code 2.3x slower and 4.3x larger than LLVM -O0. Our JIT already takes 0.3 to 0.9 ms a region |
| One-pass back end | TPDE | Saves part of 0.27 s and gives slower code. Look again if the front end gets five times faster |
| Vector-instruction front end | buster | The lexer is not our cost; ties us to AVX-512 |
| E-graphs | egg, Cranelift | eggcc needs 9.5 s where LLVM needs 0.83 s, with slower code; Cranelift gains 2% |
| Sea of nodes | C2, Cuik, old Turbofan | V8 left it and halved its compile time |
| Online superoptimiser | Souper, STOKE | Slow; earlier note reached the same answer |
| Trace JIT | LuaJIT, PyPy | Large runtime, sudden slow cases, poor fit with handlers that resume |
| Use QBE, MIR, Cranelift or TPDE | many | Written in C, C++ or Rust; the project wants none. MIR and QBE are good books to read |
| A faster linker | mold, wild | We have no linker step |
| Drop foreign libraries and shared objects | FTLC | It would close the door on calling C libraries, which the catalogue already lists as broken and which we should want fixed |
| Reference counting in place of the collector | Koka, Lean, Roc | Changes the whole runtime. The part worth having is *reuse* of a cell known to be unique; that belongs with ADR-0240, not here |

## 8. What to believe about FTLC

It is real, and its design is sound. The outside result is about 41x faster than GCC -O3 on one core, not 405x. Its speed comes from never re-reading a header, from streaming functions through one process, and from its memo. C++ has far more repeated header work than Artex, so the same tricks would give us far less. Our unit is read once already. The two things to take are the memo (idea 2) and the gated passes (idea 7).

## 9. Order of work suggested

5 and 1 first: small, and everything else needs them. Then the experiments of 3, 4 and 10, because they decide where the 4.33 s goes. Then 2, which is the large prize. 6 and 8 can go beside. 9 after 2.
