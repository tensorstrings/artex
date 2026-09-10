# 06 — Quality engineering: test suite, gates, CI, bug inventory, trust

Audit probe at HEAD `1fe8ef9` (2026-09-08). Read-only plus small probes under `/tmp/artex-audit/qe/`.
Nothing tracked was modified; no beads created.

## Key numbers

| metric | value | source |
|---|---|---|
| test units | **112** `*_tests.ax` (+ `prelude.ax`, `difftier_quarantine.txt`, `fuzz/`) | `compiler/selfhost/tests/` |
| `test_*` fns / assertions | **1,312 / 4,096** (`chk` 1207, `chk_i` 1710, `chk_s` 691, `chk_has` 488) | grep of the 4-word prelude vocabulary |
| test source lines | 17,896 | `wc -l` |
| interp-twin units (`*dyn_tests`) | 17 | ls |
| fuzz corpus | 88 crash shapes + 264 token-truncations = **352** check-path inputs, + 17 interp-run shapes | `fuzz/*.txt`, `ax-test.sh` |
| difftier at last census (977d2c4, 09-05) | 76 diffed / 73 clean / 0 red; 19 quarantine lines (16 `interp-timeout`, 2 divergent, 1 flaky) | commit body + quarantine file |
| full local gate wall | rebuild ~56 s (artifact mtimes 14:51:28→14:52:24) + suite **~20 min at AX_TEST_J=4** (5:18 unit sweep → 20:12 with the difftier arm; 39:59 under `AX_DIFFTIER_FULL=1`) | ADR-0152 ledger |
| memory needed for the gate | one unit peaks ~7.8 GB (`ad_tests`); J=8 default worst case ~62 GB; 26 GB vmem cap per unit | `ax-test.sh` header |
| CI | **131 runs, 0 successes ever**; every run dies at step 2 (`build-demos.sh`) with exit 143 "runner received a shutdown signal" at ~3 min | `gh run list`, `gh api .../jobs/.../logs` |
| open issues / open bugs | 132 / **22** (P1 2, P2 3, P3 14, P4 3); 128 bugs closed historically (15% of all bugs open) | `bd list` |
| new bugs filed 2026-09-01..05 | 10 (2/day), 4 crash-class | `bd list --json` |
| commits reporting an unmasked pre-existing defect | **8 of 60** (13%) in the 5-day window Sep 1–5 | git log bodies |
| compiler size | 36,731 lines `compiler/selfhost/*.ax`; llvm.ax 7,302 / parse.ax 5,766 / typeck.ax 4,401 / eval.ax 2,527 / rt.ax 2,007 | `wc -l` |
| TODO/FIXME/XXX/HACK | 27 (19 in `*_demo.ax`); `ponytail:` markers: 0 | grep |
| fixpoint + seed state at HEAD | gen2 == gen3 byte-identical; `seed/axc.ll.gz` == gen2.ll and `seed/rt.ll.gz` == rt.ll (BLESSED) | `cmp` |

---

## (a) Feature → test-unit coverage matrix

Legend: **D** = dedicated unit(s); **I** = covered incidentally inside other units / example pins; **—** = no automated coverage.

| feature / module | coverage | unit(s) / pin |
|---|---|---|
| lexer, numeric literals | D | `numlit_tests`, `fstr_tests` (interpolation) |
| parse errors, diagnostics, `ax explain` text | D | `diag_tests` (70 tests / 209 chks), `ax-test.sh` explain driver pins |
| typed let / type aliases | D | `typedlet_tests`, `typing_tests` |
| tuples | D | `tuple_tests` |
| if-let / while-let | D | `iflet_tests` |
| else-if chains | D | `elseif_tests` |
| match / patterns / literal patterns / or-patterns | D | `pattern_tests`, `strpat_tests`, `negation_tests` |
| structs / struct literals / fields | D | `structlit_tests`, `field_tests`, `polydata(dyn)_tests` |
| enums / polymorphic data | D | `polydata_tests`, `widector(dyn)_tests` (wide ctors) |
| traits | D | `trait_tests` |
| methods on core types / UFCS | D | `methods(dyn)_tests`, `pipe_tests` |
| loops (while/for/break, loop flatness, invariants) | D | `loop_tests`, `loopdyn`, `loopflat`, `loopinv_tests` |
| closures / lambdas | **I** | 29 units use lambdas; `examples/closures.ax` pinned exit 17; no dedicated unit |
| string ops / std::str | D | `std_str_tests`, `tostr(dyn)_tests`, `strseam_tests`, `slicing(dyn)_tests` |
| std::list / vec / dict / set / option / rand / time / json / mat / t3 | D | `std_*_tests` (one each; `std_json` 16 tests/91 chks) |
| json (compiler `json.ax`) | D | `json_tests` |
| net | D | `net_tests` (3 tests, 13 chks — thin) |
| proc / process spawn | D | `proc_tests`, `readn_poll_tests` |
| effects / handlers / rows / multiplicity | D | `effect_tests`, `effectfloor_tests` (79), `row_tests`, `mult_tests`, `callsite_tests`, `instbody_tests`, `ldefect_tests` |
| regions / memory doctrine | D | `region_tests`, `regiondyn_tests`, `regionres_tests`, `memtok_tests` |
| grades / unified grade | D | `grade_tests`, `unified_tests`, `untaglaw_tests`, `eq_tests` |
| verify (refinements, LIA, SMT, epsilon laws, callsite contracts) | D | `verifybare`, `adr0125`, `smt`, `epslaw`, `loopinv`, `boundsm(dyn)`, `mathfloor`, `floatty(dyn)` |
| autodiff | D | `ad_tests` (70 tests), `ad3dyn_tests`, `graph_capture_tests` |
| nat dims / linalg / f32 boundary | D | `natdim_tests` (92 tests / 262 chks), `std_mat_tests`, `listarray_ew_tests` |
| ZK/proof stack (field, poseidon, merkle, NTT, FRI, STARK, ACIR) | D | 11 units |
| quantum | D | `quantum(dyn)_tests` |
| bytecode VM / emit | D | `vmops_tests`, `interp_tests` |
| JIT tiers | D | `jit_tests`, `jit_tier_tests` (quarantined: bxnr.12) |
| LSP | D | `lsp_tests`, `lspdiag_tests` (serial class) |
| `ax fmt` | D + gate | `fmt_tests` + idempotence/lex-equality sweep over the whole corpus |
| modules / visibility / `pub` | I + pins | `libunit_tests`, `ax-test.sh` modules-corpus pins (AX0007, coexistence=42) |
| source positions in diagnostics | I | `diag_tests`/`lspdiag_tests` pin `line:col` |
| tour chapters | gate | 11 chapters `ax run` must exit 0 |
| examples | gate | 28 examples with pinned exit codes; all `ax check` |
| `ax doc` | **—** | only the "no file → usage" line is pinned |
| `ax spec` | **—** | only the usage line |
| `ax repl` | **—** | nothing (`repl` grep hits are "replay") |
| top-level `*_demo.ax` drivers (7 files) | **—** | bead artex-xewr (P4) |
| integer overflow semantics (i64 wrap/trap) | **—** | only json's parse-overflow refusal is tested |
| bit operations | — (feature absent, artex-v4dh.2) | |
| bignum | — (feature absent, artex-v4dh.1) | |
| unicode identifiers / char posture | — (refused AX0001; artex-msvc.36) | |
| concurrency | — (feature absent, artex-30d9) | |
| regex / fs | — (absent, msvc.34/.35) | |
| deep-recursion / stack-depth limit | — | artex-s7u2 open (bare `axc` dies at 8 MB stack; `scripts/ax` lifts it) |
| large inputs (big literals, many fns) | — | see probe finding below |

Coverage verdict: every *shipped language feature* and every `lib/std` module has a dedicated unit; the holes are the CLI surfaces (`doc`/`spec`/`repl`), closures-as-a-topic, overflow semantics, and size/robustness limits. Note that 20 units are "covered-by-construction" — they run interp-only inside `ax test` because their effect shape is not AOT-native (e.g. `std_list_tests` runs 35/35 in 0.3 s on the dynamic tier, never touching native).

## (b) Gate inventory

| gate | what it checks | where it runs | wall | green? |
|---|---|---|---|---|
| `scripts/rebuild-native.sh` | seed → gen1 → gen2 → gen3 (gen3 under AX_GC=1) byte-identical; rt/gc re-emitted; interp.o; fib(10)=55 smoke | local + CI step 1 | ~56 s local; ~2 min CI | YES (local artifacts + seed blessed at HEAD; CI step passes) |
| `scripts/build-demos.sh` | every `demos/*.ax` links natively (build-only, no run) | local + CI step 2 | ? (killed at ~3 min on CI) | local unknown this session; **CI: killed every run** |
| `scripts/ax-test.sh` unit sweep | 112 units via `axc test`, AX_GC=0, J=8, 26 GB cap, per-unit log replay | local; CI never reaches it | 5:18 at J=4 | last local report: exit 0 (977d2c4) |
| difftier arm (ADR-0152) | native output vs fresh `interp-test` (AX_GC=1) diff + rc pair; two-way quarantine ratchet; 300 s/unit; `interp-timeout` entries skipped by default; `flaky:` entries reported never red | inside ax-test.sh | +15 min at J=4 (+35 min full) | 76 diffed / 73 clean / 0 red |
| loopdyn GC smoke | default-on collector on the dynamic tier | ax-test.sh | s | yes |
| examples check + RUN sweep | 28 examples, pinned exit codes, 4 GB cap, 120 s | ax-test.sh | ~min | yes |
| tour run sweep | 11 chapters exit 0 | ax-test.sh | ~min | yes |
| modules corpus pins | AX0007 visibility + coexistence | ax-test.sh | s | yes |
| loud-death pins | get-on-Str both tiers, perform-death exit≠0, nursery laundered handle, missing file, empty arg, dir-as-file, explain codes | ax-test.sh | s | yes |
| `ax fmt --verify` sweep | idempotence + lex equality on selfhost/tests/demos/examples/std/tour | ax-test.sh | ~min | yes |
| AX_GC=1 AOT smoke | opt-in collector link + forced collections | ax-test.sh (`AX_GC_SMOKE=1`) | s | yes |
| fuzz gate (7r03) | 352 malformed inputs `ax check` rc ∈ {0,1} | ax-test.sh | ~40 s (my 88-shape replica: 10 s, 0 crashes) | yes |
| interp-run fuzz arm (msvc.12) | 17 shapes rc ∉ 132..139 + 2 wording pins | ax-test.sh | <1 s | yes |
| tree-sitter corpus-check | all tracked .ax parse without ERROR nodes | CI step 4 only | ? | **never executed in CI** (step unreached) |
| **NOT gated** | bench/ (perf + memory regressions); `lib/std` single-file `ax check` (passes for list/dict/str/json/option/set when I ran it, but nothing pins it — and single-file check on any tests/ unit REFUSES, artex-qngj); `ax doc`/`ax spec`/`ax repl` behaviour; docs/*.md snippet drift; the 7 top-level demo drivers; LSP protocol beyond the two units; bare-`axc` behaviour without `scripts/ax` (ski9/msvc.38/s7u2) | | | |

**CI reality.** `.github/workflows/ci.yml` runs one job on `ubuntu-latest` (4 vCPU / 16 GB). Steps: install clang → rebuild-native (passes) → build-demos → ax-test.sh (`AX_GC_SMOKE=1`) → tree-sitter corpus. Of 131 recorded runs, **zero have succeeded**; the last 100 (back to 2026-08-28) all die in `build-demos.sh` after ~3 min with exit 143 and "The runner has received a shutdown signal" — the signature of the hosted runner being torn down under memory exhaustion (whole-unit native emit of compiler-importing demos under the no-free compile path). The suite and the tree-sitter check have therefore never run in CI. The "CI-gated" claims in `CLAUDE.md`, `ARCHITECTURE.md` §2 and ADR-0152 ("enforced by CI rather than asserted by doctrine") describe the owner's 122 GB workstation, not the repository's CI. The `ax-test.sh` header's own sizing law ("J=8 worst-case ~62 GB « the 122 GB machine") confirms the gate is designed for that single machine.

**ADR-0152 knob semantics** (verified in `ax-test.sh`): (1) the arm may take a scope knob but may not become opt-in; (2) quarantine reasons starting `interp-timeout` are skipped by default (each would burn the 300 s cap; ~25 wall-min at census) and counted "quarantined-skipped" — their clean-return ratchet fires only under `AX_DIFFTIER_FULL=1`; (3) reasons starting `flaky:` run the diff and report either outcome, never red, burning down only by line removal; (4) a non-quarantined divergence is red; a quarantined unit coming back clean is red; a quarantine entry with no diff signal is red. Every line must carry a bead ref.

## (c) Open-bug table (22)

| bead | P | class | user-reachable? | age (days) | note |
|---|---|---|---|---|---|
| artex-ezm0 | P1 | crash (SIGSEGV, interp tier AX_GC=0) | compiler-importing interp programs; `interp-run` defaults GC-off (msvc.38) so yes | 9 | masked by AX_GC=1; 11 quarantine lines trace here |
| artex-bxnr.12 | P1 | silent-wrong (got 0 want 78) **+** SIGSEGV | JIT loop tier under interp tower | 6 | pre-existing, unmasked by bxnr.11 |
| artex-cvgn | P2 | silent-wrong (side-effect count under trail replay) | ordinary handler programs with stateful tail clauses | 32 | tier-divergent 3x vs 2x |
| artex-qngj | P2 | missing-refusal/false-refusal (tooling) | every tests/ unit under `ax check` | 5 | single-file check useless on tests |
| artex-xsl7 | P2 | **silent-wrong exit code**: `ax build` binary prints fatal effect death and exits 0 | yes — any embedded-interp build | 10 | CI/shell-invisible failure class |
| artex-17n0 | P3 | tier-divergence + silent 0 / raw clang error | `fn main() performs op` | 31 | pinned AS-IS in ad_tests |
| artex-3ps7 | P3 | missing-refusal → raw clang error | with-cap + trailing stmt in main | 39 | oldest |
| artex-7h44 | P3 | silent misclassification (visibility lint) | qualified refs inside `${...}` | 39 | |
| artex-bxnr.13 | P3 | crash (likely SIGSEGV native) / interp answers 0 | Dyn-only `get(<int>,k)` | 5 | |
| artex-bxnr.14 | P3 | silent-wrong (raw f64 bits as int, interp) | Dyn-only field read | 5 | |
| artex-ljsx | P3 | crash (SIGSEGV ax_substr under memory pressure) | test-arm only so far | 3 | found while fixing ml7n |
| artex-msvc.11 | P3 | missing feature / false refusal (Option vs Result arms) | yes, ordinary code | 6 | workaround in lib/std/option.ax |
| artex-msvc.16 | P3 | missing-refusal (`use 123` parses clean) | yes | 6 | |
| artex-msvc.29 | P3 | silent-wrong (address-compare of Str in clause body) — mostly folded | handler clause bodies | 6 | residual |
| artex-msvc.38 | P3 | perf/memory (33 GB vs 60 MB) + CLI routing | direct `axc interp-run` | 3 | |
| artex-oaku | P3 | silent-wrong (usage lo miscount across perform aborts) | linear-grade programs | 32 | |
| artex-ski9 | P3 | false diagnostics from bare `axc` (no AX_STD_DIR) | editors/CI spawning axc | 38 | |
| artex-u101 | P3 | flaky-test (interp-timeout at cap knife edge) | test infra | 4 | |
| artex-wnuk | P3 | missing-refusal → clang link error | fn-name-as-value with declared row | 37 | |
| artex-s7u2 | P4 | crash (stack overflow, bare axc 8 MB stack) | adversarial/mid-edit input to LSP | 38 | |
| artex-s7vf | P4 | cosmetic (verify report double count) | | 37 | |
| artex-wl0f | P4 | silent-wrong (coincidental length misread on bare buffer) | rare | 32 | documented hole |

Classes: crash 5 (ezm0, bxnr.12, bxnr.13, ljsx, s7u2), silent-wrong 7, tier-divergence 3, missing-refusal 5, perf 1, flaky-test 1. User-reachable from ordinary programs (not Dyn-only, not test infra): cvgn, xsl7, 17n0, 3ps7, msvc.11, msvc.16, wnuk, ski9, ezm0-via-interp-run, s7u2-via-LSP ≈ 10 of 22. Two P1s are both crash-class and both in the interpreter tier.

**Probe-found, not yet beaded (NEW):**
- **String-literal lexing is quadratic under the no-free compile path.** `scan_string` (`lexer.ax:381`) accumulates one `concat(acc, char_at(src,i))` per character; `ax_concat` allocates a fresh cell each time. A 32 KB literal costs **6.4 GB peak RSS and 2.4 s** to `ax check`; at ≥36 KB under an 8 GB vmem cap the process dies **SIGSEGV in memcpy inside ax_concat** (rc 139, no message) rather than a named out-of-memory refusal. Uncapped or with `AX_GC=1` it passes. A 100 KB embedded template will kill any machine. Backtrace: `ax_concat ← ax_scan_string ← ax_lex_string ← ax_unbound_err ← ax_unit_resolve_err ← ax_unit_check_raw`.
- **`match 3 { }` (zero arms) checks `ok` and runs to 0** on both tiers — a silent accept in the silent-0 family ADR-0152 is burning down.
- Unicode identifiers (`größe`, `名前`) and a UTF-8 BOM are refused with `error[AX0001]: unexpected character '�'` — honest and positioned, but the replacement-glyph message and the BOM refusal are unfriendly (relates to msvc.36).
- Passed cleanly: 200- and 2000-deep parens (via `scripts/ax`), 300-param fn (exit 299 mod 256 = 43, correct), 5000-fn file (build 3.5 s, correct result — my first reading of rc 136 as SIGFPE was wrong: 5000 mod 256 = 136), unterminated string (AX0002 named), duplicate/unknown match arms (accepted — `C` binds as a variable pattern, the documented PVar behaviour).

## (d) Pre-existing crash discovery rate

Window: the last 60 commits span **five days** (2026-09-01 → 09-05; 336 commits total). Eight of them (13%) explicitly report *unmasking a pre-existing defect while doing something else*:

| commit | what was unmasked |
|---|---|
| 977d2c4 (ml7n fix) | ax_gc_mark_cell over-walk SIGSEGV, pressure-gated; while fixing it, **artex-ljsx** (ax_substr SIGSEGV) surfaced |
| d561ce4 (jzbq.11.4) | floatty_tests interp arm rc 139 attributed to ml7n by kernel signature |
| 3fb22f1 (jzbq.11.3) | smt_tests SIGSEGV "PROVEN pre-existing by a base-tree suite run at 5402d11" → **artex-ml7n** filed + flaky quarantine |
| 565fe67 (jzbq.10) | effectfloor interp-timeout at the cap knife edge → **artex-u101** |
| 54bd4e1 (jzbq.4) | pre-existing residue named |
| b142399 (ilb3) | import gap unmasked → **artex-qngj** the next day |
| a5091be (bxnr.11) | loader-window fix unmasked **artex-bxnr.12** (wrong answer + SIGSEGV, P1) |
| 7feb255 (msvc.21) | msvc.23 silent-0 filed from the dict lane |

Bead ledger for the same window: **10 bugs filed in 5 days (2.0/day), 4 crash-class** (bxnr.12, bxnr.13, ljsx, ml7n-closed). My own 10-shape probe added 1 memory-amplified crash + 1 silent accept in under an hour. The census machinery (difftier, fuzz, silent-0 lane) is *designed* to surface these and it does — the rate is a signal of a runtime whose safety floor (conservative GC over untyped raw cells, no-free default) still has open crash mechanisms, not of a careless test culture.

## (e) Compiler code-health table

| file | lines | fns | longest fn (lines) | note |
|---|---|---|---|---|
| llvm.ax | 7,302 | 475 | `ll_mem` 510, `ll_gc_floor_defs` 344, `ll_declares` 196, `ll_call` 112, `ll_arms` 110 | native backend + ALL CLI drivers + explain registry in one file |
| parse.ax | 5,766 | 481 | `parse_postfix_tail` 124, `hz_loop` 117, `parse_defs` 111 | parser + elaborate/desugar passes (tuples, if-let, regions, fields, arrays, boundary) |
| typeck.ax | 4,401 | 428 | `tc_call` 141 | |
| eval.ax | 2,527 | 252 | `eval_mem` 152 | |
| rt.ax / gc.ax | 2,007 / 532 | 213 / 42 | | value model + collector, in Artex, emitted as IR |
| verify / grade / ugrade / lia / eps / smt | 1,493 / 1,305 / 575 / 680 / 656 / 126 | | | proof stack |
| lexer / ast / resolve / visibility / emit / vm | 510 / 970 / 946 / 244 / 907 / 483 | | | |
| **history at top level** | lang.ax 505, tc.ax 256, parser.ax 125 (886 lines) | | | only `tc.ax` imports `lang`; nothing live imports them (verified) |
| **top-level demos** | admit_demo, hack_elab_demo, legible_demo, units_demo, laws_demo, staging_demo (+ admit/legible/units) ≈ 600 lines | | | 19 of the 27 TODO markers live here; zero automated coverage (artex-xewr) |
| total | 36,731 | ~3,700 | | 27 TODO/FIXME/XXX/HACK; 0 `ponytail:` |

Duplicated front ends: `parse.ax` vs `parser.ax` and `typeck.ax` vs `tc.ax` are live-vs-history, correctly labelled in `compiler/selfhost/README.md` and ARCHITECTURE.md §1; `lang.ax` is the Stage-2 toy. `docs/module-migration-map.md` is self-marked HISTORICAL. No dead *live* modules found: every file in `artex.ax`'s `use` list is reachable.

ARCHITECTURE.md spot-check (5 claims):
1. "`lang.ax`, `tc.ax`, `parser.ax` … kept as history" — **VERIFIED** (not in the use graph).
2. "`listops.ax` … the stdlib stays out of the fixpoint" — **VERIFIED** (no `use std` in `compiler/selfhost/*.ax`).
3. "`ax test` compiles each unit and runs it natively; un-native effect shapes fall back to the interpreter" — **VERIFIED** (std_list_tests demotion note observed).
4. "One unit split into modules … sharing one flat namespace" — **STALE**: selector imports, `pub`, AX0007/AX0008 enforcement are live (ADR-0064/0098; `artex.ax:35-42`).
5. "`scripts/build-demos.sh` — every demo unit builds + runs natively" — **INACCURATE**: the script is build-only (its own header says so).
Also: `CLAUDE.md` says `.beads/issues.jsonl` is a passive export — the file does not exist (artex-d1k8).

Navigability verdict: a newcomer can find the pipeline in 10 minutes (README table + ARCHITECTURE + `artex.ax` use list are accurate at the module level); the difficulty is *inside* files — `llvm.ax` is a 7.3k-line backend+driver+registry, and commit messages/ADRs are the real documentation (forensic, dense, 150+ ADRs).

## (f) Ranked gap list

| # | sev | gap | evidence | recommendation | size | bead |
|---|---|---|---|---|---|---|
| 1 | **BLOCKER** | CI has never been green: 0/131 runs; dies at `build-demos.sh` (exit 143, runner shutdown ≈ OOM on 16 GB hosted runner); suite + tree-sitter steps never executed in CI. Docs/ADRs claim "CI-gated". | `gh run list`, job log | Either a self-hosted runner (the 122 GB box) or a `ci` profile: `AX_TEST_J=2`, skip compiler-importing demos/units on hosted runners, and make the workflow honest about what it proves. Until then delete "CI-gated" from CLAUDE.md/ARCHITECTURE.md. | M | NEW |
| 2 | **BLOCKER** | The gate is single-machine: ~21 min at J=4, ~7.8 GB per unit, 26 GB cap, 62 GB worst case at J=8 — no contributor laptop can run it. Root: the no-free compile path (`ax check` of a 32 KB literal = 6.4 GB). | ax-test.sh header, ADR-0152 ledger, probe | Land the jzbq memory work on the *compiler's own* allocation (AX_GC=1 for `axc` itself, or regions around per-fn passes — rung B started this); publish a "contributor tier" (`AX_TEST_J=2` + skip list) with a documented wall. | L | artex-jzbq / artex-hsa6 (partial) |
| 3 | MAJOR | Memory-safety class still open in the interpreter tier: ezm0 (P1 SIGSEGV GC=0), bxnr.12 (P1 wrong answer + SIGSEGV), bxnr.13, ljsx, s7u2; 4 crash-class bugs/5 days; conservative GC over raw cells. | bug table, (d) | Finish the ezm0 root; consider a debug-build cell-tag validation mode (`AX_GC_CHECK=1`) that turns over-reads into named deaths; add ASan-style poison to the fuzz gate. | L | ezm0, bxnr.12, bxnr.13, ljsx |
| 4 | MAJOR | Quadratic string-literal lexing → SIGSEGV under any memory cap at ≥36 KB (no named OOM refusal anywhere in the toolchain). | probe, gdb bt | Accumulate into a slice/builder (`substr(src, start, i)` once at the closing quote); pin a 100 KB literal in `crash_shapes` semantics (a size-shape corpus); and make `ax_str_alloc`/malloc failure a named death instead of a memcpy fault. | S | NEW |
| 5 | MAJOR | Parity gate covers ~68% of units: 16 units (14%) skipped as `interp-timeout` by default, 20 interp-only "covered-by-construction"; compiler-importing units cannot be diffed within 300 s. | quarantine file, census line | bxnr.7 policy decision + a nightly `AX_DIFFTIER_FULL=1` run once CI exists; convert the 20 demoted units to native-shape where the effect is incidental (avyu did this for std_str). | M | bxnr.7, ezm0, u101 |
| 6 | MAJOR | Exit-code honesty holes: `ax build` binaries print a fatal effect death and exit 0 (xsl7); `performs` on main → silent 0 on interp (17n0); fn-name-as-value / with-cap shapes die at clang not at check (wnuk, 3ps7). | beads | xsl7 is a one-site fix in the embedded-interp entry; the others need front-end refusals. | S each | xsl7, 17n0, wnuk, 3ps7 |
| 7 | MAJOR | Bare `axc` (editors, CI, LSP hosts) misbehaves: false AX0004 without AX_STD_DIR (ski9), GC-off interp-run at 33 GB (msvc.38), 8 MB-stack SIGSEGV on deep input (s7u2). `scripts/ax` masks all three. | beads, probe (`bare axc` needed `ulimit -s unlimited` only for parens) | Discover `lib/std` from argv[0]; default AX_GC=1 on interp entries; depth cap → AX error. | S | ski9, msvc.38, s7u2 |
| 8 | MINOR | Silent accepts: `match x { }` → 0 (NEW), `use 123` (msvc.16), Option/Result arms refused (msvc.11). | probe, beads | Named refusals in parse/typeck; extend `crash_shapes` semantics to a "must-refuse" corpus (rc must be 1, not 0). | S | msvc.16, msvc.11, NEW |
| 9 | MINOR | Zero coverage for `ax doc`, `ax spec`, `ax repl`; 7 top-level demo drivers untested; no overflow-semantics unit; no closures unit. | matrix | One unit each (doc/spec are text pins; repl can be driven by stdin); fold demos into build-demos. | S–M | xewr; NEW |
| 10 | MINOR | No perf/memory regression gate: bench/ exists (foye.1) but is not in any gate; the GC=1 wall/peak numbers live only in commit messages. | ci.yml, bench/README | A nightly bench with ledger diff (±10%) once CI is alive; even a single `ad_tests` peak-RSS pin in ax-test.sh would catch the next 10 GB regression. | M | foye.4 |
| 11 | MINOR | Doc drift: ARCHITECTURE.md 2/5 claims stale; CLAUDE.md issues.jsonl; `ax fmt` docs fine. No gate for prose. | (e) | Fix the two lines; add a `docs/*.md` fenced-block `ax check` sweep. | S | d1k8 + NEW |
| 12 | POLISH | Unicode identifiers/BOM refused with '�' glyph; tests still bare-import the prelude (qngj makes `ax check` on tests refuse); tour `.ll` artifacts litter (ignored); scripts are bash-only. | probe | Message says "non-ASCII identifier not supported (msvc.36)"; strip BOM; convert remaining bare prelude imports. | S | msvc.36, qngj |

## (g) Genuinely good

- **The fixpoint gate is real and current**: gen2 == gen3 byte-for-byte, gen3 emitted *under the collector*, and both seeds are blessed at HEAD (`cmp` clean). A ~1-minute rebuild from a checked-in IR seed with clang alone is a strong reproducibility story.
- **The difftier design** (ADR-0152) is unusually honest: a two-way ratchet (unquarantined divergence red, quarantined-clean red, stale entry red), every quarantine line carries a bead and a reason, the flaky class is explicit rather than retried-to-green, and the census numbers are recorded in commit bodies so the burn-down is auditable (26 → 19 lines; divergent 6 → 2).
- **The fuzz gate** expands 10 seeds into 264 truncations plus 88 hand-pinned shapes and asserts *signal-free* exits — and it passed my replica at 0/88. Every historical crash shape becomes a permanent pin.
- **Loud-failure discipline**: the 1fn5 lesson (header before run, buffered replay), example exit-code pins after a shipped segfault (eqc5), missing-file/empty-arg/dir-as-file/explain refusals all pinned, `ax fmt --verify` idempotence over the entire corpus, tour chapters must run.
- **Bug hygiene**: 128 bugs closed; beads carry repro paths, gdb root causes, A/B evidence and "pre-existing proven by base-tree run"; commit messages are forensic ("REFUSED with mechanisms named", "TRIED AND REVERTED"). Nothing found in this audit was hidden — the suite's own header documents its 122 GB assumption.
- **Assertion density**: 4,096 typed checks across 1,312 tests with got/want printing; interp twins for 17 units; `diag_tests` pins 209 diagnostic strings; `natdim_tests` 262 checks.
- **Robustness where it was designed**: 2000-deep nesting, 300 params, 5000 fns (3.5 s build), unterminated strings, truncated decls — all named or correct.

## Trustworthiness verdict

The *local* quality machinery is well above hobby grade — fixpoint under GC, differential two-tier parity, fuzz, exit-code pins, a beaded quarantine ratchet — and it is honest about its own gaps. But it lives on one 122 GB workstation: the repository's CI has never passed (0/131), the gate needs ~21 minutes and tens of GB, and the no-free compile path turns ordinary large inputs into signal deaths. Combined with two open P1 crash bugs in the interpreter tier and a measured rate of ~2 new bugs/day (4 crash-class per 5 days, plus 1 new crash and 1 silent accept from a 10-shape probe), the honest classification is: **trustworthy for its owner's workflow, not yet trustworthy for a third party** — a contributor cannot run the gate, and a user embedding a 64 KB string literal gets a segfault. Fixing gaps 1, 2 and 4 would move this from "research compiler with excellent forensics" to "a toolchain someone else can rely on".
