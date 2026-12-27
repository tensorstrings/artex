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
| `ax-typed` | `scripts/ax build --backend=llvm typed.ax`: native, optimized by LLVM, fully typed source, no collector (a plain native build never frees memory) |
| `ax-typed-gc` | the same source built and run with `AX_GC=1` (the collector linked in) |
| `ax-dyn`, `ax-dyn-gc` | `dyn.ax`: the same program with the annotations stripped, built both ways |
| `ax-region-gc` | `region.ax` where a workload has one (binary_trees: short-lived trees inside `with Region`) |
| `ax-own`, `ax-own-gc` | `typed.ax` built by the default backend, which is written in Artex and does not optimize (ADR-0212), without and with the collector. All other native Artex rows use `--backend=llvm` |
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

Full tables: `results/2026-12-13-ed9cd34-adr0169.md` (raw rows: `.tsv` next to it): commit
`ed9cd34` plus the ADR-0169 changes (native code does not allocate for control flow), run on a
shared machine (load average 3.5-4.4; 32 threads, so single-threaded runs were not starved, but
treat differences under ~10% as noise). `/usr/bin/time` resolves 10 ms, so sub-0.05 s cells are
coarse. The previous full run, before ADR-0169, is `results/2026-12-13-a0ef940.md`;
`results/ledger.tsv` is the older tracer-bullet ledger (binary_trees at depth 17), kept as
history.

Ratios are of ns per unit of work; above 1x means Artex native typed is slower. The last
column is the same ratio against C before ADR-0169 (`a0ef940`).

| workload | Artex typed ns/unit | vs C -O2 | vs Rust -O | vs node | vs Python | Dyn / typed | GC on: time | peak RSS GC off → on | vs C before |
|---|---|---|---|---|---|---|---|---|---|
| ledger | 3,143 | 5.5x | 3.7x | 0.6x | **0.3x** | (no Dyn variant possible) | 2.8x | 89 → 129 MB | 82x |
| intloop | 0.90 | 1.8x | 1.8x | 0.6x | 0.009x | 2.2x | 1.0x | 8 → 8 MB | 4.6x |
| fib | 0.95 | 2.0x | 1.7x | 0.4x | 0.05x | 1.0x | 0.9x | 8 → 8 MB | 2.0x |
| floatloop | 0.90 | 1.0x | 1.1x | 0.6x | 0.02x | 1.0x | 0.9x | 8 → 8 MB | 1.0x |
| strscan | 1.60 | 2.3x | 2.3x | 0.4x | 0.06x | 0.9x | 0.9x | 8 → 8 MB | 344x (GC on; off: over the 6 GB cap) |
| strbuild | 21 | 0.9x | 1.4x | 0.2x | 0.2x | 1.0x | 1.0x | 77 → 77 MB | 2.4x |
| list_sum | 5.0 | 1.4x | 1.2x | 0.3x | 0.1x | 1.0x | 1.1x | 154 → 155 MB | 1.7x |
| dict_str | 500 | 1.2x | 1.2x | 0.8x | 1.3x | 1.0x | 2.1x | 521 → 829 MB | 1.4x |
| binary_trees | 34 | 2.0x | 0.9x | 1.6x | 0.5x | 1.2x | 3.1x (region: 0.6x) | 395 → 35 MB (region 10 MB) | 17x |
| enum_interp | 30 | 1.2x | 1.0x | 0.3x | 0.015x | 0.8x | 0.8x | 8 → 8 MB | 59x |
| closures | 10 | 20x | 20x | 2.3x | 0.1x | 1.1x | 0.6x | 1,165 → 8 MB | 40x |
| effect_resume | 3.4 | 4.9x | 4.9x | 2.1x | 0.1x | 1.2x | 1.2x | 8 → 8 MB | 6.6x |
| effect_abort | 1.0 | (C/Rust fold it away) | — | 0.0008x | 0.01x | 1.0x | 1.0x | 8 → 8 MB | — |

The interpreter (`ax-interp-gc`) is 36-12,000x slower than native typed Artex per unit of work
(it got about 3-7x faster in this run than in `a0ef940`, because the compiler binary that runs
it no longer allocates for literals and one-byte strings). `ax-interp` (no `AX_GC`) answers
wrong on this commit, with or without ADR-0169 (checked against the unchanged `ed9cd34`
binary); read `ax-interp-gc`.

### Where the time goes (native, after ADR-0169)

The diagnosis below (made on `a0ef940`) ranked seven causes. ADR-0169 removed the first three
and the sixth in the compiler and runtime, and the ledger went from 1.64 s / 2.4 GB to
0.11 s / 89 MB (the hand-edited experiment had reached 0.28 s / 308 MB):

1. *Fixed.* An `if`/`match` statement that assigns `var`s merges them through stack slots; a
   loop's state leaves it through a per-helper return area, and a `break`/`continue` loop with
   several state variables no longer builds a carrier per iteration.
2. *Fixed.* One-byte strings are 256 preallocated constants; `ord(s[i])`, `ord(char_at(s, i))`
   and `s[i] == "x"` read the byte in place, with `s[i]`'s bounds death unchanged.
3. *Fixed.* String literals and fieldless constructors are constants. Variant names are still
   compared as bytes (no integer tags; the match test already allocated nothing).
4. Not changed: nothing is freed without `AX_GC=1`, and the collector costs 2-3x on
   allocation-heavy work (ledger 2.8x, binary_trees 3.1x, dict_str 2.1x); `region` is the cheap
   path (binary_trees 0.6x).
5. Not changed: tagged integers. intloop is 1.8x C and fib 2.0x (the overflow checks alone are
   1.6-1.8x in `rust-debug`); ADR-0169 records the design for untagged typed locals.
6. *Fixed.* 25 small runtime functions are emitted into the program as `available_externally`
   copies from `rt.ax` (one source), so LLVM inlines `len`, `get`, `push`, `ord`, field reads,
   `==` on fixnums and closure entry. Cost: about +0.05 s per small build, +0.2 s for the ledger.
7. Partly: `==` on two `Str`s still enters `ax_eq`, now through an inlined fixnum fast path.

What remains between Artex and C, per slow workload:

- **ledger (5.5x)**: the rest is spread out: dict hashing byte by byte (`ax_hash_go`, 3.8M
  calls), ADR-0159 nominal casts at typed boundaries (0.5M `ax_cast_nom`, 2.9M name-byte
  compares), string compares through `ax_eqd`, `substr`/slices that copy, and one heap cell per
  struct. It is now about 3x faster than CPython and 1.7x faster than node.
- **closures (20x)**: every stage builds a 1000-element list through `push` (amortised
  `realloc`, never freed without the collector: 1.2 GB) and every element costs an indirect
  call through a closure cell plus an arity check; C inlines and vectorises the whole loop.
- **effect_resume (4.9x)**: the handler call per perform is not inlined.
- **binary_trees (2.0x)**: one 48-byte cell from `malloc` per node (C: 16 bytes), plus the
  tagged recursion.
- **intloop, fib, strscan (1.8-2.3x)**: tagging and overflow checks (item 5).

Typing still buys little (Dyn / typed is about 1.0x except intloop, where the typed build is
2.2x faster because its loop state is proven integer), because what remains sits in the
runtime and the value model.

### Where the time went (native, `a0ef940`, before ADR-0169)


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
