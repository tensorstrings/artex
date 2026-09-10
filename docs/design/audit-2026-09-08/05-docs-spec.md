# Audit axis 05 — documentation, specification, learnability (HEAD 1fe8ef9, 2026-09-08)

Probe logs: `/tmp/artex-audit/docs/` (tour_results.tsv, snip_results.tsv, errprobes.log, explain_all.log,
stddoc.tsv, repl.log, fmt_tour.log, snips/*.ax + *.log). Every axc call ran under `timeout 60` +
`ulimit -v 8000000`. Nothing tracked was modified; no beads created.

## (a) Doc inventory — one-line grade each

| Doc | Lines | Audience | Grade | One line |
|---|---|---|---|---|
| README.md | 141 | outsider | B+ | Honest pitch + status + build + verbs. Drift: says "ten" tour chapters (there are eleven); `explain` missing from the verb list; advertises a REPL that cannot bind `let`. |
| VISION.md | 212 | insider | C (outsider) / B (insider) | North-star prose; 27 bead ids + 27 ADR refs; opens with an HTML provenance comment naming AI models. Not a learning doc. |
| CONTEXT.md | 276 | insider glossary presented as "the language glossary" | C+ | 63 ADR refs, 4 bead ids, 10 rung/slice/wave uses. Describes UNSHIPPED surface as present (Cast `x as T` / `via` / `schema_of[T]`, row alias `<..>`) and its :119 note is now stale in the opposite direction ("`type` aliases do not parse today" — they do). Defines vocabulary (Quantale, Defect, Enriching category V) no user doc uses. |
| ARCHITECTURE.md | 104 | contributor | B | Clear compiler map; 15 bead ids; fine for its audience. |
| CONTRIBUTING.md | 88 | contributor | B | Good gate/re-bless recipe; points to GitHub issues while the repo tracks work in `bd` (CLAUDE.md), never mentions `bd`. |
| docs/style-guide.md | 222 | contributor | B | The best user-semantics prose in the repo (equality law, Option-vs-row, `std::sb`) hides in a contributor doc. Drift: test recipe `use tests/prelude` does not parse (real form `tests::prelude`, and only inside the unit root); claims `<..>` is legal in a row alias (nothing accepts it). |
| docs/tour/README.md + 11 chapters | 711 | outsider | A- | All 11 check+run, ch07 verifies, CI sweeps. Well-sequenced. 33 jargon lines (25 ADR cites, `artex-x243`, "rung-0", "mult-0", "coherence defect"); ch11 fails `ax fmt --check`. |
| docs/memory-modes.md | 47 | user | B- | Real knob doc (AX_GC/THRESHOLD/STATS) but written as a lab note (bead ids, "jzbq.11 program", HEAD hashes). |
| docs/editors/neovim.md | 75 | user | B+ | Practical, correct; two bead ids in prose. Neovim only (VS Code = open artex-0tb.8). |
| docs/agents/*.md | 144 | AI agents | n/a | Internal; not user docs. |
| compiler/selfhost/README.md | 79 | contributor | B | Accurate module taxonomy. |
| lib/std doc comments (`ax doc`) | 19 modules | user | C+ | Every module has an honest header; `ax doc` renders 109 "(undocumented)" of ~510 signatures (json 27/45, trace 14/92, wire 13/17, ad 10/81, quantum 10/27, mat 7/14, net 7/30, str 4/48, vec 4/23, t3 3/5). **`ax doc` still drops every type and `performs` row** (`fn map(xs, f)` for `pub fn map[E](xs: Dyn, f: (Dyn) -> Dyn performs E) -> Dyn performs E`). |
| `ax explain` | 34 codes | user | A | AX0000..AX0033 all explained (34/34, rc=0); every code emitted in selfhost is in range. No-arg list has no one-line titles. |
| docs/adr/ (the de-facto spec) | 152 files, 16,164 lines | insider | C as a spec | No index/README; 18 ADRs still "status: proposed" (0054-0066, 0072-0077, 0087 — several long shipped); only ONE status line says "superseded"; 13 bodies mention reversal/amendment ad hoc; ADR-0083 does not exist. No reader can find "the current rule" without reading the whole record. docs/design adds 12,717 lines of options briefs. |
| compiler/examples/*.ax | 36 files | user-ish | B- | The only home of nursery/capability/ocap/autodiff/quantum/linalg/echo_server/notation/elaboration; no README/index; elaboration.ax still says "NOT `ax run` (the host parser has no `macro`)" — it runs under `ax run` today. |

Missing kinds entirely: language reference (grammar, precedence, type/effect rules), FAQ, comparison-to-X,
cheatsheet, "10 minutes to first program", integer/string semantics page, env-var reference (22 `AX_*`
variables exist in selfhost/scripts; 7 appear in any user doc).

## (b) Drift table

Tour (check + run, ch07 also verify):

| Chapter | check | run | note |
|---|---|---|---|
| 01_hello .. 07_grades, 09, 10, 11, 08_modules/main | 0 | 0 | 11/11 green; `verify 07` = 1/1 callsite + 1 refinement proved |
| 05_numbers `%` (census item) | — | — | FIXED: now teaches `%` |
| 11_options | — | — | `ax fmt --check docs/tour` → "would reformat: 11_options.ax" (continuation indent) |

Extracted/derived snippets (`/tmp/artex-audit/docs/snips/snip_NN.ax`):

| Snippet | Source | Result |
|---|---|---|
| 01 effects block | README | check 0 / run 0 |
| 02 grades block | README | check 0 / run 0 |
| 03 `type Parse = <peek, fail, choice>` | CONTEXT.md:119, style-guide:219 | **FAIL** `AX0002: unexpected token 'peek'` (still; census item NOT resolved — only re-worded, and the re-wording is now wrong) |
| 04 `fn map[E](xs: Dyn, f: (Dyn) -> Dyn performs E) -> Dyn performs E` | CONTEXT Stdlib | 0 / 0 |
| 05 `var x := e` + pipe `x -> f(a)` | CONTEXT | 0 / 0 |
| 06 `d as i64` | CONTEXT Cast entry | **FAIL** `AX0000: as <T> has no cast semantics for this target yet — the implemented casts are as Vec/Mat/T3[f32, ..]` |
| 07 `x as T via schema_of[i64]` | CONTEXT Cast/Schema | **FAIL** same; `schema_of` does not exist |
| 08 `with h = Cpu { h.ask() }` | CONTEXT Capability | 0 / 0 |
| 09 `with n = Crib { n.spawn.. }` | CONTEXT Fiber ("shipped surface") | **FAIL** `AX0025: Crib is not a declared handler` — user must paste the effect+handler from examples/nursery.ax; nothing in std |
| 10 `std::sb` block | style-guide | 0 / 0 |
| 11 test recipe `use tests/prelude` | style-guide | **FAIL** `AX0001 unexpected character` at the `/`; with `::` it still needs the repo unit root (clang link fails from /tmp) |
| 12 `structure Eqm { eq(a,b) }` / `instance Eqm[V]` | style-guide | 0 / 0 |
| 13 nullary `pub fn` constant | style-guide | 0 / 0 |
| 14 `type Int = i64` | CONTEXT claims "does not parse" | 0 / 0 — **prose drift** (W1a landed) |
| 15 tuples + `let (a,b)` + typed let + `t.0` | W1 | 0 / 0 (untaught) |
| 16 `while let` | W1c | 0 / 0 (untaught) |
| 17 `with Region { .. }` | ADR-0153 | 0 / 0 (untaught) |
| 18 `6 & 3` | census "deferred" | refused (as documented) |
| 19 `performs !Alloc` | ADR-0153 | 0 / 0 (untaught) |
| 23 `1 < 2 < 3` | W0 crash family | now a NAMED refusal (AX0000, suggests `&&`) — fixed |
| 24 structural `==` on enum/struct/list | ADR-0151 | 0 / 0 — fixed, taught only in style-guide |
| 25 method call `p.norm1()` | ADR-0134 | 0 / 0 (untaught anywhere user-facing) |
| 33 `0b1010` | census "absent, misdiagnosed" | runs, exit 10 — binary literals SHIP, tour ch05 teaches only hex |
| 35 `4611686018427387903 + 1` | — | check ok, run: silent wrap to negative (63-bit fixnum) — documented nowhere for users (ADR-0138 covers literals only) |
| 36 `macro inc(x) = x + 1`, 37 `notation pow = ipow` | ADR-0063 | 0 / 0 under `ax run` (examples say the opposite) |
| 38 std::ad duals | — | 0 / 0 (untaught) |

**Counts:** 26 documented snippets tested (11 tour + 2 README + 8 CONTEXT + 5 style-guide); **5 fail** (03, 06, 07, 09, 11) plus **4 prose drifts** (CONTEXT:119 alias claim inverted; README "ten"; style-guide `<..>` legality; examples/elaboration.ax "host parser" note) and 1 fmt drift. Both census items: ch05 `%` fixed; CONTEXT:119 NOT fixed (re-worded, now wrong the other way).

REPL re-probe (`printf 'let x = 5\nx * 2\n' | ax repl`): still `error: interpreter: unknown fn \`@perr:9:expected expression, got '}'\`` then `` `x` is unbound here (... artex-j8g4 ...)`` + `$abort(-1, 0)`. W4 F7i has not landed; no bead found (`bd search sentinel|perr|repl` → nothing relevant).

## (c) Taught-nowhere matrix

Legend: T = tour chapter, C = CONTEXT.md, S = style-guide, A = ADR only, E = compiler/examples only, H = std module header only, — = nowhere.

| Feature / module | Ships? | Where taught |
|---|---|---|
| tuples, `let (a,b)`, `.0`, typed `let x: T` | yes (W1) | — (A: 0149; tests) |
| `type` aliases | yes (W1a) | C says NOT shipped (wrong) |
| `if let` | yes | T11 |
| `while let` | yes | — |
| Option/Result | yes | T11, S |
| dict / O(1) dict | yes | T10 (partial) |
| set, time, rand, json, sort_by, sb | yes (W3) | H only (sb: S) |
| methods `x.f()` (ADR-0134) | yes | A |
| effects + handlers + `performs` + `try/handle` + `gr[n]` + `strict effect` | yes | T06 |
| first-class capabilities `with h = H`, `h.op()`, ocap sealing | yes | C, E (capability.ax, ocap.ax) |
| usage grades, `where`, `defect` | yes | T07 |
| `ax verify` ladder (L1 lia → Z3 → proofck kernel → mc) | yes | A (0039/0054/0055/0094/0099) |
| regions / `with Region` / `region_result` / `performs !Alloc` (ADR-0153) | yes | A, H (region.ax); memory-modes covers only env knobs |
| structural `==` + `instance Eqm` | yes | S only |
| nursery / concurrency (`Crib`) | example-only surface | E (nursery.ax); C claims "shipped surface" |
| net / proc / wire | yes | H, E (echo_server.ax) |
| linalg Vec/Mat/T3 + `as Vec[f32,N]` casts | yes | E (linalg.ax), A |
| autodiff (std/ad, `grad`, Forward/Backprop handlers) | yes | E (autodiff*.ax), H |
| quantum pack | yes | E (quantum.ax), H |
| ZK/STARK modules (field/poseidon/fri/stark/cstark) | yes | ARCHITECTURE one paragraph; demos only |
| macro / notation (hackability ladder) | yes | E (elaboration.ax, notation.ax), A 0063 |
| closures vs fn refs, typed lambda params | yes | C, E (closures.ax); tour uses lambdas without teaching capture rules |
| generics `Box[T]`, `fn f[T]`, bounds | yes | A (0130), tests |
| binary literals `0b` | yes | — |
| integer model (63-bit fixnum, silent wrap, AX0030 literal ceiling) | — | A (0138, literals only) |
| string model (bytes, ASCII-honest, `s[i]` = one-char Str) | — | T04 partial, H (str.ax); unicode posture = open artex-msvc.36 |
| JIT (`AX_JIT`) | yes | C, A (0100) |
| `extern` / linking to libc | yes | — |
| `ax spec`, `ax emit`, `ax test` fallback tier, `--json` | yes | README one line; `spec` explained nowhere |
| env vars (22 exist) | — | 7 documented |

**Untaught count:** of 30 rows, 12 have no user-facing home at all (—/A only), 10 live only in examples or std headers, 8 are in the tour.

## (d) Ranked gap list

| # | Sev | Gap | Evidence | Recommendation | Size | Tracked |
|---|---|---|---|---|---|---|
| 1 | BLOCKER | **No language reference.** The de-facto spec is 152 ADRs (16k lines, 18 stale "proposed", 1 marked superseded, no index) + 12.7k lines of design briefs. No grammar, precedence table (only inside ADR-0014/0106/0118), type/effect rules, `==` law (style-guide only), integer/string semantics. | ADR survey above; `grep precedence docs/*.md` → none | Write `docs/reference/` — one page per construct (lexical, literals+int model, types, bindings, exprs+precedence, patterns, fns/closures, effects/handlers/rows, grades/refinements, modules, regions/memory, tooling+env vars). Seed from the tour + style-guide + CONTEXT; every page carries one runnable snippet swept by ax-test.sh (the tour's law). ADR-0149 W5 said "the manual after W1"; W1 closed, manual not started. | L | NEW (no bead; msvc has no W5 child) |
| 2 | BLOCKER | **CONTEXT.md misdescribes the shipped surface** and is billed by README as "the language glossary". Cast entry (`x as T`, `via`, `schema_of[T]`) — nothing but `as Vec/Mat/T3` exists; row alias `<..>` still refuses; :119 now says aliases don't parse (they do); Fiber entry calls `with n = Crib` "shipped surface" (user must paste the handler). | snips 03/06/07/09/14 | Mark every glossary entry SHIPPED / PLANNED with the exact shipped spelling; fix :43, :119, :205; move ADR-only theory (Quantale, Defect, V) under a "design vocabulary" heading. | S | NEW (census F8i re-opened) |
| 3 | MAJOR | **W1–W3 features landed with no chapters** (tuples, typed let, aliases, while-let, methods, set/time/rand/json/sort_by, regions, verify ladder, concurrency, net/proc/wire, linalg, AD). | matrix (c): 22/30 untaught | Chapters 12–16: 12 bindings+tuples+aliases+methods; 13 std batteries (set/time/rand/json/sort_by/sb); 14 memory (regions, AX_GC); 15 verify beyond `where`; 16 concurrency+net (nursery + echo server). Each ≤80 lines, self-checking. | M | NEW |
| 4 | MAJOR | **`ax doc` erases signatures** (`fn map(xs, f)`), 109 undocumented std fns. In a language whose contract IS the row, the doc tool hides it. | stddoc.tsv, doc_list.log | Print the declared header (generics, param types, return, `performs`, `where`) above the contract; doc-sweep json/wire/trace/ad/quantum. | S (tool) + M (docs) | NEW (census F7ii; W4 "—") |
| 5 | MAJOR | **REPL cannot bind `let` and leaks `@perr:` / `$abort(-1, 0)`.** README advertises the REPL. | repl.log | Make `let` a REPL statement; route all REPL errors through `diag_render`. | S | NEW (census F7i; no bead) |
| 6 | MAJOR | **Diagnostics cite internal ids.** 68 distinct error/help strings reference `ADR-0nnn` or `artex-xxxx` (55 ADR, 24 bead); 18 `@perr` sentinel strings. A user sees "artex-j8g4", "ADR-0153 row 9, artex-jzbq.4". | jargon.sh output; samples in probe log | Strip ids from message text; keep provenance in a code comment; `ax explain` is the place for the long story. | M | NEW |
| 7 | MAJOR | **No getting-started path.** README → `rebuild-native.sh` → tour is the whole onboarding; no "first program in 10 minutes", no FAQ, no comparison-to-X, no cheatsheet, no time/disk expectation for the seed rebuild. | grep faq/comparison → none | A `docs/getting-started.md` (install, hello, check/run/test, the three ideas: rows, grades, gradient) + a one-page cheatsheet. | S | NEW |
| 8 | MAJOR | **Integer & string semantics undocumented for users.** `4611686018427387903 + 1` silently wraps negative; 63-bit range only in ADR-0138 (literals). String = byte model, unicode posture undecided. | snip_35 | One reference page (item 1) + a sentence in tour ch05/ch04. | S | msvc.36 (unicode) / NEW (ints) |
| 9 | MINOR | style-guide drift: `use tests/prelude` (wrong separator, needs unit root); `<..>` "legal in a row alias". | snip_11, snip_03 | Fix both lines; note the unit-root requirement. | S | NEW |
| 10 | MINOR | ADR record hygiene: 18 "proposed" never flipped, one "superseded", 0083 missing, no index. | status survey | Add `docs/adr/README.md` index (number, title, status, superseded-by); flip statuses in one sweep. | M | NEW |
| 11 | MINOR | Env-var surface: 22 `AX_*` vars, 7 documented (AX_JIT/AX_JIT_DIR, AX_RUNTIME, AX_DFE_STATS, AX_LSP_OVERLAY_* undocumented). | grep | Reference page section; mark measurement-only vars. | S | NEW |
| 12 | MINOR | CONTRIBUTING points to GitHub issues; project tracks in `bd`; `.beads/issues.jsonl` is the export. | CONTRIBUTING.md:70 | Say which is authoritative for outsiders. | S | NEW |
| 13 | MINOR | Error quality residue: argument type mismatch does not name the two types ("argument types do not match its parameters"); `for (i, x) in` still misdiagnosed as AX0019. | errprobes.log | Name expected/got types; route tuple-pattern-in-for to a real message. | S | msvc.19 (tuple-for) / NEW (arg types) |
| 14 | POLISH | README "ten" chapters (eleven); `explain` absent from verb list; `ax explain` list lacks titles; ch11 fails `ax fmt --check`; clang `-Woverride-module` warning on every `ax build/run`; examples/elaboration.ax "host parser has no macro" note; VISION HTML provenance naming AI models; no compiler/examples index. | logs | One sweep. | S | NEW |

## (e) Genuinely good

- The tour is real: 11/11 chapters check, run, and self-verify (ch07 `ax verify`: refinement + callsite discharged), CI sweeps them, and prose quality is high — each chapter teaches exactly one idea with the failure message quoted inline (AX0027, AX0013, AX0023).
- `ax explain` is complete: 34/34 codes explained in rustc `--explain` shape; every emitted code is covered.
- Diagnostics improved markedly since the census: "did you mean" on unbound names, exhaustiveness names the missing variant with the fix, AX0010 gives both remedies, arity says expected/got, comparison chaining is a named refusal with the rewrite; `ax check --json` is clean and stable.
- style-guide's equality law, Option-vs-row rule, and `std::sb` section are precise, honest semantics prose — the seed of the reference manual already exists.
- Std modules carry honesty headers (cost model, tier restrictions, seams) and per-fn `///` contracts where present (option/dict/set/region at 100%).
- The ADR record is unusually rich and dated; the problem is navigation, not content.
- `ax help` is a real help page; the neovim doc gets a user to diagnostics in five lines.

## (f) Counts

- Documented snippets tested: 26 (11 tour, 2 README, 8 CONTEXT-derived, 5 style-guide). Failing: 5 (19%). Prose drifts: 4. fmt drift: 1. Census items: ch05 `%` fixed; CONTEXT:119 still wrong.
- Feature probes beyond the docs: 14 (all shipped forms ran; bitwise refused as documented).
- Features/modules taught nowhere user-facing: 12 of 30; example-or-header only: 10; in the tour: 8.
- `ax explain`: 34/34. `ax doc`: 109 undocumented signatures, 0 signatures with types.
- Jargon leaks: 68 diagnostic strings cite ADR/bead ids; 18 `@perr` strings; REPL leaks 2 sentinels per typo; tour 33 jargon lines; CONTEXT 63 ADR refs + 4 beads; VISION 27 beads.
- ADRs: 152 (0083 absent), 18 "proposed", 1 "superseded", 0 index. Env vars: 22 exist / 7 documented.
