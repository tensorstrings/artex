# bench/ — the Artex benchmark suite

The same small programs written in Artex and in C, Rust, Python and JavaScript, run by one
harness that measures Artex at each point of its compilation gradient (typed or `Dyn` source,
native or interpreter tier, collector on or off) next to the other languages.

**The other-language programs are comparison material, not toolchain.** The rule "there is no
Rust (or C) in this repository" (ADR-0068) is about the compiler's substrate. The reference
programs live only under `bench/<workload>/ref/` (`main.c`, `main.rs`, `main.py`, `main.js`),
are compiled only by `bench/run.sh` into the ignored `bench/target/`, and no build, test or
CI path reads them.

## Running

```bash
scripts/rebuild-native.sh            # axc must exist
bench/run.sh --quick                 # smoke check: smallest sizes, one run each (~3 min, mostly builds)
bench/run.sh                         # the full suite (~15-20 min on a 7950X)
bench/run.sh --workloads fib,ledger --configs c-O2,ax-typed --runs 3
bench/run.sh --append --workloads ...   # add rows to today's results file (split a long run)
```

The full run writes `bench/results/<date>-<commit>.tsv` (one row per workload x configuration)
and renders `bench/results/<date>-<commit>.md` with `render.py`. `--quick` writes to
`bench/target/` instead, so a smoke check never touches the checked-in results. Builds and
generated inputs live in `bench/target/` (ignored).

Requirements: clang, rustc, python3, node and bun on `PATH` (missing ones show up as build
failures in the table). No network, no packages: every reference program uses its language's
standard library only.

## Configurations

| config | what it is |
|---|---|
| `c-O2`, `c-O0` | `clang -O2` / `clang -O0` |
| `rust-O`, `rust-debug` | `rustc --edition 2021 -C opt-level=3` (what `cargo --release` uses) / `-C opt-level=0 -C debug-assertions=on` (cargo's debug profile: overflow checks on) |
| `node`, `bun` | the same `main.js` (plain JavaScript; there is no `tsc` here). node gets `--max-old-space-size=4096` |
| `python` | `python3 -I main.py` (CPython 3.14) |
| `ax-typed` | `scripts/ax build typed.ax`: native, fully typed source, no collector (a plain native build never frees memory) |
| `ax-typed-gc` | the same source built and run with `AX_GC=1` (the collector linked in) |
| `ax-dyn`, `ax-dyn-gc` | `dyn.ax`: the same program with the annotations stripped, built both ways |
| `ax-region-gc` | `region.ax` where a workload has one (binary_trees: short-lived trees inside `with Region`) |
| `ax-interp` | `axc interp-run typed.ax`, the tree-walking interpreter, without `AX_GC` (raw `interp-run` does not collect unless asked) |
| `ax-interp-gc` | the same with `AX_GC=1` |
| `ax-jit` | `AX_JIT=1 AX_GC=1 axc interp-run`: the interpreter's opt-in JIT. The first (untimed) run fills a fresh JIT cache and its time is reported as the build time; the timed runs use the warm cache |

There is no `dyn.ax` for the ledger: stripping the annotations from a struct-using program
does not compile, because a field read on an unannotated value is refused (`p.a` with `p`
unannotated: AX0005 "the receiver's struct type is statically unknown"; the same for `r.0` on
an unannotated tuple, which is why `strscan/dyn.ax` destructures instead). The ledger's
interpreter configurations run a copy whose `main.ax` shifts `argv` by two (the interpreter
leaks its own command line into `argv`; `apps/ledger/repros/interp_argv_offset.ax`).

Checked arithmetic (overflow and division-by-zero traps) is always on in Artex and cannot be
turned off; the C and release-Rust columns do not check, `rust-debug` does.

## Workloads

Each program is small and deterministic, takes its size as the first argument, and prints a
short result (one line, or the report for the ledger). The harness checks every run's output
byte for byte against the C `-O2` reference at the same size; a wrong answer, a crash, a
timeout or hitting the memory cap is recorded as such in the `status` column, never as a time.

| workload | isolates | unit of work |
|---|---|---|
| `ledger` | the real application: `apps/ledger balance` on a generated journal (35 000 transactions, ~112k postings, 4.3 MB): parse and validate every line into structs, split postings, balances, rollup, sorted report | transaction |
| `intloop` | a tight integer loop (a 31-bit LCG; the serial dependency keeps LLVM from closing the loop) | iteration |
| `fib` | recursive calls (naive `fib(N)`) | call |
| `floatloop` | a float loop (the Basel sum in a fixed order, printed as an integer so no float formatting is involved) | iteration |
| `strscan` | byte-by-byte string scanning with `ord(s[i])`, the ledger parser's idiom, over the journal | byte |
| `strbuild` | string building: `std::sb` in Artex, `String`/`write!`, a realloc'd buffer, `join`, `+=` | number appended |
| `list_sum` | `List[i64]` push then indexed sum | element |
| `dict_str` | `Dict` insert and lookup with string keys (keys built with int-to-string everywhere) | insert + lookup |
| `binary_trees` | struct/enum allocation and pattern matching (CLBG binary-trees) | tree node |
| `enum_interp` | a small enum/`match` interpreter: a 17-node expression tree evaluated N times | evaluation |
| `closures` | closure calls through map/filter/fold over a 1000-element list, each stage materialised | element |
| `effect_resume` | an effect performed in a loop under a tail-resumptive handler (others: a callback) | perform |
| `effect_abort` | a `try`/abort per iteration, every third one aborting (others: `Result`, error code, exception) | try |

Inputs: the only input file is the ledger journal, generated by the ledger's own seeded
generator (`apps/ledger/main gen N 7`), so every language reads the same bytes. The other
workloads compute their data from the size argument with the same integer formulas.

Sizes. There are four size classes, recorded in every row: `full` (compiled languages, node,
bun, native Artex; chosen so the fastest program takes roughly 0.01-1 s and a never-freeing
native Artex build stays under the 6 GB cap where it can), `slow` (Python), `interp` (the
Artex interpreter and JIT, which are about 1000 times slower than Python on loops, so their
inputs are tiny: the ledger runs on 20 transactions there) and `quick` (`--quick`). Because
of this, comparisons across configurations use **ns per unit of work** computed from the best
wall time: a linear extrapolation that includes each program's start-up time (start-up
weighs more at small sizes, which flatters the small-size configurations least of all). Say
so whenever you quote a cross-size ratio.

## Fairness rules

- **Idiomatic, not tuned.** Each reference program is what an ordinary programmer in that
  language would write first: standard library containers, no `unsafe`, no hand-rolled
  allocators, no SIMD, no tricks. Where a language has no standard facility (C has no hash
  map), the program uses the obvious textbook one (open addressing with FNV-1a).
- **Same algorithm, same work.** Every implementation does the same steps (the ledger
  implementations build the same in-memory transactions and validate the same rules;
  `closures` materialises every stage in every language). Deviations are named in the
  program's header comment (for example, JS uses `Math.imul` for the 32-bit multiply).
- **Same input bytes, answer checked.** Every run's stdout is compared with the C reference.
- **Every run capped.** `ulimit -v` (6 GB; 12 GB for node and bun, whose engines reserve
  large address ranges up front) and a 60 s timeout per run; no core dumps.
- **Sequential.** One run at a time, never in parallel. All numbers are single-threaded.
- **Best and median.** Each cell is run 5 times (Python and the interpreter 3); the tables
  show best and median wall time and median user+sys CPU. The machine is shared, so prefer
  the best-of-N and look at the recorded load (`env.txt` block at the top of the results).

## Adding a workload

1. `mkdir -p bench/<name>/ref` and write `typed.ax` (fully annotated) and `dyn.ax` (the same
   program with the annotations stripped), plus `ref/main.c`, `ref/main.rs`, `ref/main.py`,
   `ref/main.js`. Read arguments through the `arg(k)` helper the other programs use (the
   interpreter leaks its own command line into `argv`).
2. Print a short, exact answer (integers; no float formatting) that every language agrees on.
3. Add a line `"<name>|<full>|<slow>|<interp>|<quick>"` to the `workloads` array in `run.sh`
   and, if the unit of work is not the first argument, teach `units()` in `render.py`.
4. `bench/run.sh --quick --workloads <name>` and check every status is `ok`.

## Latest results

Full tables: `results/2026-12-13-a0ef940.md` (raw rows: `.tsv` next to it). These numbers
describe commit `a0ef940` only, on a shared machine (load average 5.5-7.9 during the run; 32
threads, so single-threaded runs were not starved, but treat differences under ~10% as noise).
`/usr/bin/time` resolves 10 ms, so sub-0.05 s cells are coarse. `results/ledger.tsv` is the
older tracer-bullet ledger (binary_trees at depth 17), kept as history.

Ratios are of ns per unit of work; above 1x means Artex native typed is slower.

| workload | Artex typed ns/unit | vs C -O2 | vs Rust -O | vs node | vs Python | Dyn / typed | GC on: time | peak RSS GC off → on |
|---|---|---|---|---|---|---|---|---|
| ledger | 46,857 | 82x | 55x | 8.6x | **3.6x** | (no Dyn variant possible) | 5.7x | 2,428 → 335 MB |
| intloop | 2.3 | 4.6x | 4.6x | 1.4x | 0.024x | 1.0x | 1.0x | 8 → 8 MB |
| fib | 0.95 | 2.0x | 1.7x | 0.4x | 0.048x | 0.9x | 0.9x | 8 → 8 MB |
| floatloop | 0.90 | 1.0x | 1.0x | 0.6x | 0.022x | 2.6x | 1.0x | 8 → 8 MB |
| strscan | CAP; with GC 235 | 344x | 344x | 61x | 9.1x | — | (gc0 exceeds 6 GB) | — |
| strbuild | 60 | 2.4x | 4.0x | 0.4x | 0.6x | 0.9x | 1.9x | 687 → 487 MB |
| list_sum | 6.0 | 1.7x | 1.7x | 0.3x | 0.1x | 1.0x | 1.2x | 154 → 155 MB |
| dict_str | 705 | 1.4x | 1.3x | 0.7x | 1.3x | 1.0x | 2.5x | 765 → 874 MB |
| binary_trees | 256 | 17x | 6.6x | 11x | 3.8x | 1.0x | 3.9x (region: 0.64x) | 2,369 → 178 MB (region 58 MB) |
| enum_interp | 1,760 | 59x | 59x | 20x | 0.9x | 1.0x | 2.1x | 5,250 → 26 MB |
| closures | 20 | 40x | 40x | 4.4x | 0.3x | 1.0x | 0.8x | 1,165 → 8 MB |
| effect_resume | 4.6 | 6.6x | 6.6x | 2.9x | 0.14x | 1.0x | 1.0x | 8 → 8 MB |
| effect_abort | 2.0 | (C/Rust fold it away) | — | 0.0016x | 0.02x | 1.0x | 1.0x | 8 → 8 MB |

The interpreter (`ax-interp-gc`) is 100-44,000x slower than native typed Artex and 90-13,000x
slower than CPython per unit of work (about 30 µs and, without `AX_GC`, ~30 KB of allocation
per loop iteration). The JIT (`AX_JIT=1`) helped only `intloop` and `fib` (to native speed);
on every other workload it compiled nothing or changed nothing.

### Where the time goes (native, `a0ef940`)

`perf` is not usable on this machine (`perf_event_paranoid=4`) and valgrind is absent, so the
evidence comes from gdb stack sampling (`timeout -s INT` at spread offsets), call counts from a
`clang -fprofile-generate` rebuild of the emitted `main.ll` + `main.rt.ll`, the emitted IR, and
source-level experiments that remove one cost at a time. In order of weight:

1. **A conditional update in a loop builds a heap list.** When an `if` statement assigns
   `var`s, each branch packs the live variables into a fresh list (`ax_list` + one `ax_push`
   per variable, growing the array twice) and the join unpacks them with `ax_get_p`. Every
   `if b == 10 { lines := lines + 1 } else if ...` in a scanning loop pays 3-4 mallocs and ~10
   runtime calls per iteration. Ledger on the 4.3 MB journal: 10.3M lists, 31M pushes, 31.6M
   `ax_get_p`. strscan: rewriting the loop body without statement-`if` updates alone takes
   1.19 s → 0.33 s and 1.8 GB → 0.55 GB. Fix: merge assigned variables through stack slots /
   SSA phis in `llvm.ax`, like any other local.
2. **`s[i]` allocates a fresh one-byte string** (`ax_char_at` → `ax_str_alloc`: a 24-byte cell
   plus a 1-byte buffer, two mallocs), so `ord(s[i])` costs two mallocs per byte; `std::str`'s
   `lines`, `trim` and friends use `char_at` the same way. Ledger: 17.4M `ax_char_at`. strscan
   with a raw byte read: 1.19 s → 0.84 s; with fixes 1 and 2 together **1.19 s → 0.03 s, 8 MB,
   which is C's speed**. Fix: 256 interned one-byte `Str` cells in `rt.ax` (strings are
   immutable, sharing is safe), and/or lower `ord(s[i])` to a bounds-checked byte load.
3. **String literals are allocated every time they are evaluated** (`ax_str_new` copies the
   bytes into a new cell), and enum variants are identified by name: every constructor call
   allocates its name, every `match` arm test allocates the arm's name and compares bytes.
   Ledger: 5.3M literal allocations (`char_at(s, i) == "\n"` in `lines`). enum_interp: 3.3
   string allocations per node visited, 5.25 GB peak for 2M evaluations. binary_trees: 5
   mallocs per node where C does 1. Fix: emit literals as constant global `Str` cells; give
   variants integer tags (or compare interned name pointers).
4. **Nothing is freed by default, and the collector is expensive.** Fixes 1-3 remove most of
   the allocation volume: on the ledger, applying them by hand to three hot functions
   (`byte`, `lines`, `strip_comment`) took **1.64 s / 2.49 GB → 0.28 s / 308 MB**, same output.
   That also shrinks what the collector must trace (GC=1 is 5.7x slower on the ledger today).
5. **Tagged integers.** Every arithmetic op untags, checks for 63-bit overflow and retags.
   intloop is 4.6x C; Rust with `-C overflow-checks=on` measures the check alone at 1.6-1.8x on
   intloop/fib, so tagging accounts for the rest. Fix: keep statically typed `i64` untagged in
   registers inside a function and tag only at boundaries.
6. **Runtime primitives are not inlinable.** `rt.o` is a separately compiled object (no LTO),
   so `len`, `get`, `push`, `ord`, field reads and closure entry are out-of-line calls in the
   hottest loops (closures: 2.3M `ax_closure_fn` + `ax_closure_chk` + `ax_eqd` per 1000
   rounds). Fix: LTO the runtime, or emit the small primitives into the program module.
7. Smaller: `==` on two statically known `Str`s goes through the dynamic `ax_eq` → `ax_eqd`
   → `ax_str_eq` chain (11.7M calls in the ledger); ADR-0159 boundary checks
   (`ax_field_chk` 1.2M, `ax_cast_nom` 0.5M) are minor.

Typing buys almost nothing today (Dyn / typed is 1.0x everywhere except `floatloop`, where
typed floats are unboxed: 2.6x), because the costs above sit in the runtime and the lowering,
not in dynamic dispatch.
