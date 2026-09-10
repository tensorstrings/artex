# Artex audit — axis 03: tooling, developer experience, the reusable/shippable story

Probe agent report. HEAD 1fe8ef9, 2026-09-08. All probes under `timeout 60` + `ulimit -v 8000000`;
logs in `/tmp/artex-audit/dx/` (`err/` = the check scorecard, `rt/` = runtime-death probes,
`probe*.sh` = the exact commands). Nothing tracked was modified; no beads created.

Prior census (docs/design/completeness-census-options.md, 2026-08-30) claims re-checked at this HEAD
are marked **[census: same]** / **[census: fixed]**. Beads already tracking an item are cited inline.

---

## (a) Per-tool status table

| Tool / area | Status at HEAD | Evidence |
|---|---|---|
| Install / prereqs | clang only (local: clang 21; CI: `apt install clang`, unpinned). No z3 (`ax verify` still passes 07_grades on the L1 floor; z3 not mentioned in README as optional). No llvm tools. `npx` (node) needed for tree-sitter corpus-check — undocumented. | `which z3` absent; verify07.log `ok`; ci.yml |
| Seed build | `rebuild-native.sh` = 4 clang `-O2` links of a 9.8 MB `.ll` (seed/gen1/gen2/gen3) + a 10.4 MB `interp.ll` compile; wall **not measured** (forbidden) and **not recorded anywhere** in docs/CI. Seed is 1.6 MB gz. Script is well-commented and fails loudly. | rebuild-native.sh; `ls compiler/target/native` |
| Single binary / install target | None. `scripts/ax` wrapper is mandatory — it injects `AX_STD_DIR`, `AX_RT_SRC`, `AX_GC_SRC`, `AX_INTERP_SRC`, `ulimit -s unlimited`. Bare `axc` silently drops std (artex-ski9). No `make install`, no `install.sh`, no static build (artex-0tb.10 open). | scripts/ax |
| Versioning / releases | `ax --version` and `ax version` → `unknown command`, exit 2. **0 git tags** over 336 commits. No CHANGELOG, no VERSION. Stability statement: README "pre-1.0, no stability promises" — that is the whole compat story. | version.log; `git tag -l` |
| `ax check` | Works; rustc-shaped render (`error[AXnnnn]`, `-->`, caret, `help:`); `--json` = one object/diagnostic with code/severity/message/file/line/col/help. Stops at the FIRST error. Exit 1 on error, 0 on `ok`. No `--help` (`error: no such file: --help`). | check_json.log, check_help.log |
| `ax explain` | 34 codes AX0000–AX0033, every emitted code has a paragraph; bare `ax explain` lists them; bad code → exit 1 with range. But AX0005 is a catch-all (arity, arg types, fields, exhaustiveness, ops, typed-let all AX0005) so the paragraph is generic. **[census: fixed]** (artex-a27q landed) | explain_*.log |
| `ax build` / `ax run` | Works; artifacts land NEXT TO THE SOURCE: `<stem>`, `<stem>.ll`, `<stem>.rt.ll` (373 KB, re-written every build). No `-o` (extra arg silently ignored). No build dir, no cache beyond rt.o. Every build/run/test prints clang's `warning: overriding the module target triple … 1 warning generated.` | hello_build*.log, build_o.log |
| `ax emit` | IR to stdout. Fine. | emit_hello.log |
| `ax verify` | Works without z3 on the tour file; report lines are clear. Label says `(lia/z3)` even when z3 is absent. | verify07.log |
| `ax spec` | Works (`(no where-refinements to export)`). | spec_hello.log |
| `ax fmt` | Idempotent (`--verify` passes on lib/std + docs/tour), preserves comments, 0.1 s for 19 files, `--check` exit 1. **Repo is not fmt-clean**: `lib/std/json.ax`, `lib/std/trace.ax`, `docs/tour/11_options.ax` would reformat — fmt dedents `&&`/`else if` continuation lines to the statement's indent, which the hand-written sources (and CONTRIBUTING's "formatted code is expected") disagree with. | fmt_*.log, fmtd_* diffs |
| `ax repl` | Expressions + `fn` defs persist (`sq(7)` → 49). **`let`/`var` do NOT persist** and leak internal sentinels: `unknown fn `@perr:24:expected expression, got '}'`` then `$abort(-1, 0)`. No multi-line (`1 +` → error). `:help` → "`help` is unbound". `:quit` works. Error wording blames "wrong-arity fn value … artex-j8g4" for a plain unbound name. **[census: same]** — W4 REPL let-binding has NOT landed. | repl.log |
| `ax lsp` | Speaks LSP correctly (initialize/shutdown/exit handshake OK). Capabilities: `textDocumentSync` only (lsp.ax:175). Diagnostics one-at-a-time, unsaved-buffer overlay works by design. No hover/goto/completion/symbols/formatting/semantic tokens (artex-0tb.6, .15 open). **[census: same]** | lsp.log, lsp.ax:175 |
| Editors | Neovim only: ftdetect/ftplugin/regex syntax + tree-sitter queries (highlights/locals/indents). Tree-sitter grammar + corpus-check in CI. `editors/tree-sitter-artex/README.md` says `src/` is vendored; `.gitignore` says it is never vendored (0 tracked files) — contradiction. No VS Code (0tb.8), Helix, Zed, Emacs, Linguist (0tb.16). | editors/, docs/editors/neovim.md |
| `ax doc` | Plain text on stdout. **Drops every type** (`fn area(w, h)`), no `performs` row. Walks the use-graph, so `ax doc lib/std/list.ax` prints std/option's 11 fns FIRST (39 printed vs 28 defined) and leaks the mangled name `std__option__map`. `(undocumented)` placeholder for bare fns. No HTML/site/index. **[census: same]** — W4 doc signatures NOT landed. | doc_list.log, doc_shapes.log |
| `ax test` | Discovers `test_*` fns in ONE file; prints `PASS name` lines + `N passed, M failed`; exit 0/1. No filter, no timing, no `--json`, no directory mode (that is `scripts/ax-test.sh`, compiler-tests only). Assertion vocabulary `chk/chk_i/chk_s/chk_has/str_has` lives in `compiler/selfhost/tests/prelude.ax` — **not a std module; a user project has no assertion library**. Artifacts `<unit>__ntest.*` next to source (cleaned after run). 5-test unit: 0.3 s. | test_*.log, prelude.ax |
| Debugging | No debugger, no stack trace on any death, no `dbg`/`trace` builtin (`std/trace` is autodiff graph capture). Print-debugging = `print("${expr}")` — decent. `AX_DEATH_JSON=1` (interp only). No profiler; `AX_GC_STATS`/`AX_PHASE_MEM`/`AX_DFE_STATS` are compiler-internal counters. Runaway recursion under the wrapper's `ulimit -s unlimited` = 60 s hang + memory growth, not a death. | r04 rc=124 |
| Runtime deaths (ADR-0148) | Source maps WORK where wired: `Array[f32,N]` OOB and tuple `.N` OOB die named + positioned on both tiers. But most partial ops are **silent-wrong**, see (b2). | rd3_f32.log, rd1.interp.log |
| Multi-file / packages | Unit root = nearest ancestor with a NON-EMPTY `artex.pkg` (content ignored; the repo's says `unit`); `use a::b` resolves `<root>/a.ax`; `std/` falls back to `$AX_STD_DIR` (project shadow wins). Documented in CONTEXT.md:185 and style-guide only — not README/tour. A "library" = a directory of `.ax` you copy or symlink under the root. **No external deps, versions, lockfile, registry, or `ax add`** — ADR-0061 is `status: proposed`; artex-0tb.3 (manifest + local-path deps) open. An absent `use nothere` module is `ok` by design. | llvm.ax:6444-6510, ADR-0061 |
| Artifact hygiene | `docs/tour/*` and `compiler/examples/*` build outputs are gitignored. **`bench/binary_trees` (93 KB ELF), `bench/binary_trees.ll`, `bench/binary_trees.rt.ll` are TRACKED in git** (bench/.gitignore only covers target/ and results/*.out). | `git ls-files bench` |

---

## (b) Error-message scorecard

Columns: **Loc** = location precision (exact token / near / wrong / none); **Prob** = names the actual
problem; **Fix** = names a remedy; **Code** = stable code and how specific it is; **Explain** = `ax
explain` paragraph applies. Grade A–F. Files: `/tmp/artex-audit/dx/err/`.

| # | Mistake | Result | Loc | Prob | Fix | Code | Explain | Grade |
|---|---|---|---|---|---|---|---|---|
| e01 | typo'd fn name `ad(1,2)` | `unbound fn 'ad' … help: a function 'add' exists — did you mean that?` | exact | yes | yes | AX0004 specific | yes | **A** |
| e02 | wrong arity `add(1)` | `'add' expects 2 argument(s), got 1` | call site | yes | no | AX0005 catch-all | generic | B |
| e03 | wrong arg type `add(1,"two")` | `bad call to 'add': the argument types do not match its parameters` | call, not the arg | vague (which arg? which types?) | no | AX0005 | generic | C |
| e04 | missing field `p.z` | `no field 'z' on struct 'P' … help: struct 'P' has a field 'x' — did you mean that?` | exact | yes | yes (suggestion is arbitrary, not a full field list) | AX0005 | generic | B+ |
| e05 | wrong ctor field `P(x:1, q:2)` | `no field 'q' in struct 'P'` | exact | yes | no (does not list fields) | AX0015 specific | yes | B |
| e06 | wrong import path `use std::lst::{reverse}` | `visibility error: 'reverse' is not pub in 'std/lst'` | exact | **WRONG** — module does not exist; diagnosed as a `pub` problem | no | AX0007 (wrong class) | misleading | **D** |
| e07 | unused `let` | `ok` | — | — | — | — | — | **F** (no warning class exists at all: 0 `warning[` in selfhost) |
| e08 | non-exhaustive match | `this match is not exhaustive — variant 'Rect' is unhandled; add an arm 'Rect => ..' or '_ => ..'` | match kw | yes | yes | AX0005 | generic | **A** (**[census: fixed]** — variant now named) |
| e09 | `"abc" + 1` | `type error in 'main': Str + Int` | exact | terse | no | AX0005 | generic | C+ |
| e10 | linear used twice | `grade error: linear 't' used more than once` | exact | yes | no | AX0013 specific | yes | B |
| e11 | effect op outside declared row | `unhandled effect 'ask' not in declared effect row … help: add 'ask' to this fn's performs row, or install a handler with 'with H { .. }'` | exact | yes | yes | AX0010 specific | yes | **A** |
| e12 | missing `}` | `unclosed delimiter, expected '}'` at the OPENING brace | good | yes | implicit | AX0002 | yes | B+ |
| e13 | body type ≠ return type | `returns Str, expected Int` | body start | yes (note `Int` vs the surface `i64`) | no | AX0006 | yes | B |
| e14 | `fn main() -> Str` | `ok` | — | — | — | — | — | D (no main-signature rule enforced) |
| e15 | undefined variable `b` | `unbound variable 'b' … help: a variable 'a' is in scope — did you mean that?` | exact | yes | yes (suggestion weak) | AX0003 specific | yes | A- |
| e16 | `x := 2` on a `let` | `cannot rebind 'x': it was bound with 'let' … declare it 'var x := ...'` | exact | yes | yes | AX0018 specific | yes | **A** |
| e17 | `if` without `else` as value | good text, but positioned at the later USE of `y` (col 55), not the `if`; cites `ADR-0116; artex-x7d9` | wrong token | yes | yes | AX0000 (the "misc" bucket) | generic | B- |
| e18 | importing a private fn from a sibling module | `'scale' is not pub in 'helper'` | exact | yes | no ("mark it pub") | AX0007 | yes | B |
| e19 | `let n: i64 = parse_int(..)` (Option) | `annotated 'i64' but its initializer has type 'Option' … (ADR-0149 W1)` | exact | yes | implicit | AX0005 | generic | B+ (leaks ADR ref) |
| e20 | duplicate `fn f` | `ok` (last wins silently) | — | — | — | — | — | **F** (artex-0tb.2 open) |
| e21 | no `main` | check `ok`; `ax run` → `'main' has no native form — it performs an effect op with no enclosing handler … artex-17n0 … artex-j8g4` | none | **WRONG** | no | none | — | **D** |
| e22 | stray `@`: `let x = 1 @ 2` | check `ok`; builds; runs and returns 1 with no output | none | silent | — | — | — | **F** (silent-wrong) |
| e23 | `.x` on an i64 | `no field 'x' on an i64` | exact | yes | no | AX0005 | generic | B |
| e24 | unhandled `raise` in `main` | `unhandled failure 'raise' not in declared effect row … help: add 'raise' … or handle it in a 'try { .. } handle raise(..) => ..' region` | exact | yes | yes | AX0010 | yes | **A** |
| e25 | `use nothere::{thing}` | `'thing' is not pub in 'nothere'` | exact | **WRONG** (module absent) | no | AX0007 | misleading | D |
| e26 | `use nothere` (bare) | `ok` | — | — | — | — | — | F (by design: "absent modules tolerated" — a stale-seed convenience leaking into user UX) |

Tally: 6 A, 10 B, 2 C, 4 D, 5 F. Positions are solved (as the census said); the remedy rate rose
from 1/16 to ~9/27 (**[census: improved]**, W2 landed). Two structural defects remain: **no
warning class at all**, and **two misdiagnoses in the import path** (e06/e25 — the single most
common newcomer mistake gives the wrong reason). Every diagnostic that cites `ADR-nnnn` or
`artex-xxxx` (e17, e19, e21, plus the interp's field-read death citing four bead IDs) is leaking
project-internal bookkeeping into a user's terminal.

### (b2) Runtime deaths — do they die NAMED, with an exit code and a location?

| Case | Native (`ax run`) | Interp (`axc interp-run`) | Verdict |
|---|---|---|---|
| list `get(a, 10)` | **silent 0**, rc 0 | silent 0 | **F** |
| `Array[i64,3]` `a[7]` | **silent 0** | silent 0 | **F** |
| `Array[f32,3]` `a[9]` | `error: index 9 out of bounds for the dim-carried length 3 … --> rd3_f32.ax:1:45` + caret, rc 1 | same, positioned | **A** — ADR-0148 works where wired |
| `10 / 0`, `10 % 0` (i64) | prints `<value>` (garbage), rc 0 | **SIGFPE core dump**, rc 136 | **F** both tiers |
| `unwrap(None)` bare in `main` | refused at BUILD: `'main' reaches an effect op with no enclosing handler — the fn has no native form … See artex-5ccu, artex-17n0` | `unhandled effect op 'opt_fail'` — named, NOT positioned (artex-msvc.20) | C (named; handler-speak; no position on interp) |
| runaway recursion | **60 s timeout**, no death (wrapper sets `ulimit -s unlimited`, so the stack eats RAM until the vmem cap) | not probed | **F** — no stack-overflow death, no trace |
| integer overflow, literal | `AX0030 integer literal … exceeds the fixnum ceiling 4611686018427387903 (2^62-1)` at check | — | A (and an honest disclosure: ints are 63-bit) |
| integer overflow, runtime (`(2^62-1)+1`, `*4`) | prints `-,` and `-4` — **tag corruption, silent** | — | **F** |
| `"abc"[9]`, `substr("abc",5,10)` | `""` silently | — | D |
| `str_to_int("zz")` | 0 silently | — | D |
| `dict()` missing key; `get(list, "k")` | 0 silently | 0 | D (artex-bxnr.9 tracks the `set` twin) |
| tuple `.5` on a 2-tuple via Dyn | caught at check (AX0005) | `field/tuple index out of range … (ADR-0152) --> …:1:23` positioned | A |
| `gr[1]` handler resumed twice | **exit 14, zero output** | exit 14, zero output | **F** — a silent exit code on both tiers |
| stack trace on any death | none | none | — |

---

## (c) Environment-knob inventory

| Knob | Where read | Documented? |
|---|---|---|
| `AX_GC` | gc.ax, llvm.ax; set by scripts/ax for lsp/repl | yes — `ax help`, docs/memory-modes.md |
| `AX_GC_THRESHOLD` | gc.ax | yes — `ax help`, memory-modes.md |
| `AX_GC_STATS` | gc.ax | yes — memory-modes.md |
| `AX_PHASE_MEM` | llvm.ax | mention only — memory-modes.md |
| `AX_JIT` | eval.ax | ARCHITECTURE.md only |
| `AX_JIT_DIR` | jit.ax | **no** (ax-test.sh comment) |
| `AX_DEATH_JSON` | eval.ax (interp tier only) | **no** user doc (ADR-0148 only) |
| `AX_DFE_STATS` | llvm.ax | **no** |
| `AX_STD_DIR` | llvm.ax (module_src); scripts/ax provides | `ax help`, neovim.md |
| `AX_RT_SRC`, `AX_RT_LIB`, `AX_RT_CACHE` | llvm.ax; scripts/ax + rebuild-native.sh provide | **no** (script comments) — internal wiring |
| `AX_GC_SRC`, `AX_GC_LIB` | llvm.ax; scripts/ax provides | **no** — internal wiring |
| `AX_INTERP_SRC`, `AX_INTERP_LIB` | llvm.ax; scripts/ax provides | **no** — internal wiring |
| `AX_LSP_OVERLAY_PATH`, `AX_LSP_OVERLAY_FILE` | llvm.ax (ov_read); set by the LSP spawner | **no** (ADR-0123) — internal |
| `AX_TEST_J`, `AX_GC_SMOKE`, `AX_DIFFTIER_FULL` | scripts/ax-test.sh | script comments only; not in CONTRIBUTING |
| `AX_GC_DEFAULT_OFF` | nowhere (dead reference in rebuild-native.sh comment) | stale |

21 knobs; 4 user-documented; 7 are wiring a user should never see (argues for a single
`AX_HOME`/baked-in root so the wrapper script stops being load-bearing).

---

## (d) Ranked gap list

Severity: BLOCKER = a user cannot ship/debug a real program; MAJOR; MINOR; POLISH. Size S/M/L.

### BLOCKER
1. **Silent-wrong partial operations on the native tier** — list/`Array[i64]` OOB → 0, `i64` div/mod by
   zero → garbage `<value>`, fixnum overflow → tag corruption (`-,`), string index/substr OOB → `""`,
   dict miss → 0, `str_to_int` junk → 0; interp `/0` core-dumps. A program's output cannot be
   trusted and the bug is invisible. The die-named+positioned machinery exists (Array[f32] proves
   it: `rt/rd3_f32.log`). **Rec:** route every partial builtin through the ADR-0148 death path;
   overflow → die or document wrap; one parity test per op on both tiers. **M** (S per op; partly
   tracked: artex-bxnr.9, msvc.6 closed for tuples only).
2. **No stack-overflow death and no stack trace.** Runaway recursion = hang + RAM growth under the
   wrapper's `ulimit -s unlimited`. **Rec:** finite default stack + guard-page SIGSEGV handler that
   dies named ("stack overflow in `deep`"), or a depth counter; a minimal frame-name trace on death.
   **M**.
3. **No dependency story.** `artex.pkg` is a content-free marker; a library is a directory you
   copy into the unit root; no versions/lockfile/registry/`ax add` (ADR-0061 `proposed`,
   artex-0tb.3 open); absent modules are silently `ok`. **Rec:** land 0tb.3 (manifest with
   local-path deps + a real `use`-not-found error) before any registry. **L**.

### MAJOR
4. **No version, no releases, no install.** `ax --version` → unknown command; 0 tags; no changelog;
   no install target; the wrapper script is load-bearing (bare `axc` silently loses std,
   artex-ski9). **Rec:** `ax --version` + `git describe` baked at rebuild (S); CHANGELOG (S);
   `ax install`/single-bin with baked std path (0tb.10, M).
5. **No warning class exists** (0 `warning[` in the front end): unused vars, duplicate fns
   (0tb.2), no `main`, `main -> Str`, `use` of a nonexistent module, stray `@` all pass `check`.
   **Rec:** a `warning[AXWnnn]` channel + the five obvious lints; `--deny-warnings`. **M**.
6. **Import-path misdiagnosis**: `use std::lst::{reverse}` / `use nothere::{thing}` → "not pub in
   …" (AX0007) — wrong reason for the commonest newcomer mistake; `use nothere` → `ok`. **Rec:**
   distinguish module-not-found (new code) from not-pub. **S**.
7. **REPL cannot bind `let`/`var`**, leaks `@perr:`/`$abort` sentinels, no multi-line, no `:help`.
   The W4 claim is not landed. **Rec:** accumulate bindings as a `defs` prelude the way `fn` already
   is; strip sentinels; brace-balance continuation prompt. **M**.
8. **`gr[n]` ceiling breach = exit 14 with no message on either tier** (`rt/rd2_cap.log`). Also
   not refused at check. **Rec:** the cap_dead path must print its name + position. **S**.
9. **Diagnostics leak internals**: `(ADR-0149 W1)`, `(ADR-0116; artex-x7d9)`, `artex-17n0`,
   `artex-j8g4`, `artex-wr0n` in user-facing messages; `Int` vs `i64` naming; AX0005 is a
   catch-all so `explain AX0005` is near-useless for 8 of the 27 probed errors. **Rec:** strip
   refs (one grep sweep, S); split AX0005 into arity/arg-type/field/exhaustiveness codes (M).
10. **`ax test` has no user-facing assertion library**, no filter, no timing, no JSON, no directory
    mode. `chk*` live in `compiler/selfhost/tests/prelude.ax`. **Rec:** `std/test` with
    `assert_eq` & co.; `ax test <file> [name-filter]`; per-test ms. **M**.
11. **LSP is diagnostics-only, one at a time** (lsp.ax:175); no hover/goto/completion (0tb.6).
    **L**.
12. **`ax doc` drops all types**, prints imported modules' docs first, leaks `std__option__map`,
    no HTML. **Rec:** print the signature verbatim from source; restrict to the entry module;
    demangle. **S** for the three fixes; HTML **M**.

### MINOR
13. Build artifacts (`<stem>`, `.ll`, 373 KB `.rt.ll`) are dropped next to the source on every
    build; no `-o`, no build dir; no gitignore guidance for users. A compiled binary + its IR are
    committed at `bench/binary_trees{,.ll,.rt.ll}`. **S**.
14. clang `warning: overriding the module target triple` on every build/run/test — noise that
    trains users to ignore stderr. **S** (emit the triple or pass `-Wno-override-module`).
15. Repo not fmt-clean (`lib/std/json.ax`, `lib/std/trace.ax`, `docs/tour/11_options.ax`) despite
    CONTRIBUTING; fmt's continuation rule (`&&` chains dedented to statement indent) is what the
    hand-written sources reject. **Rec:** decide the rule, add `fmt --check` to CI. **S**.
16. tree-sitter README says `src/` is vendored, `.gitignore` says never; `npx`/node is an
    undocumented prerequisite for `corpus-check.sh` (which CI runs). **S**.
17. Env knobs: 9 of 21 undocumented, 7 are wrapper-wiring, `AX_GC_DEFAULT_OFF` is a dead ref.
    **Rec:** one `docs/env.md` + bake the wiring defaults into axc. **S**.
18. No per-subcommand `--help` (`ax check --help` → `no such file: --help`); `ax help` is a
    single 40-line block. **S**.
19. `ax verify` reports `(lia/z3)` with no z3 installed; README never says z3 is optional/when it
    is needed. **S**.
20. Interp `unwrap(None)` death is named but unpositioned (msvc.20); `ax run`'s interp fallback
    (`interp-run`) is not routed by `scripts/ax` (msvc.38). **S**.

### POLISH
21. Seed-build wall never recorded (README/CI) — a newcomer has no expectation. **S** (print it).
22. `ax run` echoes a bare `1` on a nonzero exit (e22 log) with no "exited with 1" wording.
23. Editor coverage: Neovim only; no VS Code (0tb.8), Helix/Zed configs, or Linguist (0tb.16).
24. `ax check` stops at the first error — fine for the LSP loop, tedious for a batch fix.

---

## (e) Genuinely good

- **The inner loop is fast**: `check` 0.10 s, hello `build` 0.20 s, a 311-line program `build`
  0.60 s / `run` 0.50 s, `fmt` of 19 std files 0.10 s, a 5-test unit 0.30 s. Compiler binary
  1.7 MB. This is the "0.12 s warm loop" the census praised, still true.
- **Tiny, fast output**: hello = 93 KB dynamic ELF (libc + libm only), 0.58 ms startup, 1.7 MB
  RSS. Effects program (06_effects) also 93.9 KB, 0.20 s build — the native effect lowering does
  not drag in the interpreter.
- **Diagnostic format**: rustc-shaped render with caret + `help:` + stable codes, `--json` shape
  is clean and LSP-ready, `ax explain` covers every one of the 34 codes, several messages (e01,
  e08, e11, e16, e24) are exemplary — they name the fix in the language's own words.
- **ADR-0148 source maps are real** where wired: `Array[f32]` OOB and tuple OOB die with
  `file:line:col` + caret on BOTH tiers with one format shared with `check` and the LSP.
- **fmt** is idempotent (verified), comment-preserving, zero-config, and fast.
- **LSP** handshake is protocol-correct; the unsaved-buffer overlay is a thoughtful design and
  the neovim doc is honest about limits and the wrapper requirement.
- **Bootstrap story**: clang-only, seed + byte-for-byte fixpoint in CI, well-commented scripts
  that fail loudly; the tour is compiled in CI so it cannot rot.
- **Module resolution** is simple and predictable (unit root marker, project `std/` shadowing
  wins), and private-by-default with `pub` is enforced (AX0007).
- Tree-sitter grammar with a whole-corpus parse gate in CI.

---

## (f) Measured numbers (this machine, warm, clang 21)

| Measurement | Value |
|---|---|
| `ax check` hello (4 lines) | 0.10 s, 27 MB RSS |
| `ax build` hello (warm, rt.o cached) | 0.20 s, 123 MB RSS |
| `ax run` hello | 0.20 s |
| hello binary | 93,280 B, dynamic (libc, libm), not stripped |
| hello startup (100-run mean, incl. fork/exec) | 0.58 ms; 1.7 MB RSS |
| `ax check` 311-line `compiler/examples/autodiff.ax` | 0.20 s, 231 MB RSS |
| `ax build` / `run` autodiff.ax | 0.60 s / 0.50 s; binary 126 KB |
| `ax check` 414-line `lib/std/str.ax` | 0.20 s, 158 MB RSS |
| `ax build` docs/tour/06_effects.ax | 0.20 s; 93.9 KB |
| `ax run` docs/tour/10_collections.ax | 0.60 s |
| `ax fmt --check lib/std` (19 files) | 0.10 s |
| `ax test` 5-test unit / 2-test unit | 0.30 s / ~0.2 s |
| `ax repl` scripted 10-line session | 0.10 s |
| per-build side artifacts | `<stem>.ll` 8.7 KB + `<stem>.rt.ll` 373 KB |
| compiler `axc` | 1.70 MB; seed `axc.ll.gz` 1.62 MB (9.8 MB IR) + `rt.ll.gz` 55 KB |
| seed rebuild wall | NOT measured (forbidden), NOT recorded anywhere; = 4× clang -O2 of 9.8 MB IR + 10.4 MB interp.ll |
| runaway recursion | >60 s, no death (rc 124 = timeout) |
| repo | 336 commits, 0 tags, no changelog, no version string |
