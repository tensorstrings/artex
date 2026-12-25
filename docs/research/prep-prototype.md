# A closure-generating evaluator over native values: prototype and measurements

*The owner ruled for it: [ADR-0198](../adr/0198-a-prepared-evaluator-over-native-values.md). The prototype described
here has been replaced.*

Date: 2026-12-25. Worktree at `5a14e19`, nothing committed. This is evidence for a ruling (proposal 1 of
[sota-interpreters.md](sota-interpreters.md)). It is connected to no command, and `eval.ax` is unchanged.

## Answer

On the covered subset, yes. Loops run about 60 times faster than the current interpreter and `fib(27)` about 31
times, against a pass mark of 20. A list is shared with compiled code without copying, in both directions.
Two qualifications:

- `fib(27)` passes only with frame reuse. The plain version is 7.5 times faster and fails the mark.
- Effects, enums, `match`, lambdas and dicts are not covered. They are most of the work and may cost speed.

## Design

`compiler/selfhost/prep.ax` (about 400 lines). `prep(e, scope, ..)` walks an `AE` body once and returns a native
closure `fn(frame) -> value`.

- **Values** are the native tagged words. An Artex list in a prepared program is an ordinary native list.
- **Frames** are lists of slots. Names become slot numbers at preparation.
- **Calls.** A callee is resolved once, to a record `[body, slots, depth, frame pool, arity, name]`. The record
  exists before its body is prepared, so recursion works. Builtins become one closure each.
- **Self tail calls** write the new arguments into the frame and return the null word, which no program value is.
  `ppf_run` loops while it sees it. As elsewhere in this compiler, that loop needs `clang -O2`.
- **Arithmetic** copies `eval.ax`'s overflow tests. Deaths use `eval.ax`'s renderer and `ast.ax`'s wording, with
  the position captured per node, then end the process as native code does.
- **Refusal.** Anything else is refused at preparation with a source position and a reason, including in functions
  reached through calls.

Two optimizations can be switched separately: *fused* nodes (`x + const`, `x < y` over slots, and `if x < y`), and
*pooled* frames (a function's frames are reused by call depth; safe while nothing can capture a frame).

## Numbers

Ryzen 9 7950X, shared with other heavy jobs (load 15 to 30), so each cell is the **minimum**, with the median in
brackets. There were 7 interleaved rounds, but 3 for the interpreter on the 10M loop and the list program.
Times are milliseconds. Prepared times are run time only. Interpreter and native times are whole-process, from
`/usr/bin/time`, except native minima, which are the best of 40 runs including about 0.35 ms of process start.
The interpreter and the prepared build here both have the collector linked.

| Program | Interpreter | Plain | Fused | Pooled | Both | Speedup | Native |
|---|---|---|---|---|---|---|---|
| 1M loop | 1,820 (2,730) | 36.7 (69) | 30.7 (53) | 38.1 (62) | **28.9 (53)** | **63x** | 1.4 |
| 10M loop | 18,290 (26,130) | 398 (558) | 304 (493) | 414 (603) | **319 (439)** | **57x** | 10.1 |
| `fib(27)` | 570 (880) | 75.9 (125) | 72.6 (121) | 24.0 (26) | **18.3 (20)** | **31x** | 1.1 |
| push 1M, then sum by index | 19,960 (21,240) | 106 (140) | 69 (117) | 91 (118) | **77 (90)** | see below | 6.9 |

| Peak memory, MB | Interpreter | Plain | Both | Native |
|---|---|---|---|---|
| 1M and 10M loops | 23 | 7 | 7 | 2 |
| `fib(27)` | 23 | 16 (65 without the collector) | 7 | 2 |
| list program | 380 | 15 | 15 | 10 |

- **Preparation** took 18 to 60 microseconds in nearly every run. Parsing and elaboration took 0.4 to 0.9 ms.
- **What each change gained** (from the minima): fused nodes, 16 to 24% on loops and 4% on `fib` alone, 24% on `fib`
  after pooling. Pooling, 3.2x on `fib` and nothing on loops, which reuse their one frame already.
- **The list program** varied most: an earlier, quieter set of 3 interpreter runs took 11.5 to 12.1 s. Read it as
  150x or more.
- **Against the interpreter without a collector** (`prep_bench eval`, the same `eval.ax` built with this driver):
  1M loop 1,224 ms and 1.27 GB, `fib(27)` 406 ms and 383 MB. Against those times the speedups are 42x and 22x.
- **Against native**, prepared code is about 30 times slower on the 10M loop.

Two claims in the earlier report need correcting:

- The interpreter now takes about 1.8 microseconds per loop iteration, not 14 to 16. That report predicted 40 to
  150x from the old figure; the result here is against the faster interpreter.
- Reading a closure's code pointer and captures is not a runtime call in the linked program. In the disassembly it
  is inlined, but keeps its bounds, tag and arity checks. Removing those checks is untried.

`perf` is not permitted on this machine (`perf_event_paranoid` = 4) and the mark was met, so there is no profile.

### Commands

```bash
export AX_ALGEBRA=0          # the borrowed compiler otherwise turns simple loops into closed forms
ulimit -s unlimited; ulimit -v 16000000
AX_GC=1 scripts/ax build compiler/selfhost/tests/prep_bench.ax          # drop AX_GC=1 for no collector
/usr/bin/time -v compiler/selfhost/tests/prep_bench prep loop1m.ax      # prep0 | prepf | prepp | prep | eval
AX_STD_DIR=$PWD/lib/std /usr/bin/time -v compiler/target/native/axc interp-run loop1m.ax
scripts/ax build loop1m.ax && /usr/bin/time -v ./loop1m
scripts/ax test compiler/selfhost/tests/prep_tests.ax
compiler/selfhost/tests/prep/diff.sh compiler/selfhost/tests/prep_bench prep0 prepf prepp prep
```

The recorded runs used `/usr/bin/time -f "%e %M"`, the same counters. The programs:

```artex
fn main() -> i64 { var i := 0 var s := 0 while i < 1000000 { s := s + i % 7 i := i + 1 } print(s) 0 }
```

```artex
fn fib(n: i64) -> i64 { if n < 2 { n } else { fib(n - 1) + fib(n - 2) } }
fn main() -> i64 { print(fib(27)) 0 }
```

```artex
fn fill(xs: List[i64], i: i64, n: i64) -> List[i64] { if i < n { push(xs, i * 3) fill(xs, i + 1, n) } else { xs } }
fn sum(xs: List[i64], i: i64, s: i64) -> i64 { if i < len(xs) { sum(xs, i + 1, s + xs[i]) } else { s } }
fn main() -> i64 { print(sum(fill(list(), 0, 1000000), 0, 0)) 0 }
```

`axc` came from a sibling tree, apparently `artex-magic` (the one with the algebra pass), whose `eval.ax` is
identical to this one today. The `prep_bench eval` figures above use this tree's `eval.ax` and are independent of it.

## Agreement with the interpreter

`tests/prep/diff.sh` compares standard output and exit status. All 31 programs agree in all four modes: 10 that
finish and 21 that die (overflow, division by zero, index, key, ordering, arithmetic kind, boundary cast), with the
same message and position. Five more programs must be refused, and are.

## Sharing a list

In `prep_tests.ax`, a prepared program makes a list and passes it to a function compiled by `jit_compile`, which
pushes to it. The prepared side sees the new element, pushes another, and the compiled side sees that one. In the
other direction, compiled code calls a prepared function through an ordinary closure, and that function pushes to
the caller's list. ADR-0166 names this boundary as the obstacle to per-function fallback; for these values it is gone.

## Not covered

Enums, structs, tuples, `match`, field reads, lambdas and function values, dicts, floats, effects (`with`, `try`,
`perform`, `resume`), regions, `break`/`continue` (they are a `try`), `assert`/`panic`/`exit`, input and output other
than `print`, casts to nominal, narrow or function types, and native functions of more than 3 arguments.

## Risks

- **Coverage may cost speed.** Effects need a signal check after each evaluation. Lambdas that capture a frame, and
  handlers that replay a body, need frame copies, and frame pooling is unsafe for those functions. Pooling is what
  makes calls pass the mark, so it needs an escape rule.
- **A death ends the process.** `ax test` relies on the interpreter unwinding and going on to the next test.
- **A third semantics to keep equal.** Arithmetic and death logic are duplicated from `eval.ax`. A real version
  should share them and join the tier fuzzer. One known gap: `==` on a cyclic list should die without a position here
  (it uses the native comparison); this was not tested.
- **The interpreted interpreter.** `prep.ax` reads cell tags directly, so it does not run under `eval`.
- **Non-tail recursion** uses the native stack. Depth 50,000 works with 8 MB; the limit was not searched for.

## Question for the owner

ADR-0150 says the JIT, not interpreter work, is the answer to interpreter speed. May the interpreter be replaced, in
stages, by one that shares the native value representation, given that this also removes the obstacle ADR-0166 names
to running only the unsupported functions outside native code?

If yes, the next step should be the part that could overturn this result: one replaying handler and one capturing
lambda, with the same 20x mark. `eval.ax` would stay as the reference. If no, the JIT remains the only route
to speed, and fallback stays per program.
