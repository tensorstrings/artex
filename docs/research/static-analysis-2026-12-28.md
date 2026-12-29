# Static analysis for Artex: which analyses, and how to build the engine (2026-12-28)

For epic artex-dzto. The rule catalogue is in [linters-2026-12-28.md](linters-2026-12-28.md); this note is about the engine
and about analyses that need more than one line of code. File and line numbers are for commit a52d5c8.

"Measured" means run for this note. Marks on sources: **(S)** I saw the claim only in a search summary. **(K)** general knowledge, no source read.

## 1. The short version

1. **Put the engine inside `axc`**, as one new module that reads the parse the check already made. A working prototype with 10 rules
   added about 39 KB to the compiler and 0.35 s to the 2.2 s that `ax check` needs for the compiler itself (77,000 lines). On files of up to 500 lines
   the addition is below what the clock shows.
2. **One change in the compiler comes first.** `var`, `:=`, loops and `return` are rewritten while a function is parsed, so no later pass sees
   what the author wrote. The tree before the rewrite must be kept. This is a few lines and cost no measurable time or memory.
3. **Most of the value is in simple analyses**: ignored results, names never read, stores never read, code never reached. The best larger one is cheap here
   because the solver of `ax verify` exists: conditions that are already decided. It asked 2,601 questions about the compiler in about 0.08 s.
4. **No Datalog, no general alias analysis, no bi-abduction for now.** Artex has no aliased local variables and its programs are small; these solve problems it does not have yet.

## 2. What the compiler offers a rule today

Read in the code. This decides the design more than anything else.

### What can be reached

| Wanted | Today | Where |
|---|---|---|
| Tokens and their start | yes, two parallel lists | `lexer.ax:609` (`lex`), `:616` (`lex_pos`) |
| `///` comments | yes, as `doc:` tokens | `lexer.ax:426` |
| One shared parse for all checks | yes: raw tokens, tokens, end, table | `parse.ax:117` (`parse_once`), `llvm.ax:10453` (`u_parse`) |
| Function record: parameters, body, contracts, types, grades, name token | yes, 9 slots | `parse.ax:3611`, comment above `finish_def` |
| Declared effect rows | yes, `@row:<fn>` | read in `typeck.ax:3705` |
| Inferred effect rows | yes, a query by name | `typeck.ax:3658` (`inferred_row_of`), `ugrade.ax:435` (`body_row_deep`) |
| Children of any node | yes | `reach.ax:13` (`rch_kids`) |
| Names used and bound in a body | yes, without scopes | `ast.ax:177` (`rs_walk`) |
| A walk over calls that carries its path | yes, a model to copy | `restrict.ax:227` (`rst_run`) |
| Place in the user's file, also through macros and renames | yes | `llvm.ax:10372` (`dg_locate`), `:10124` (`dg_macro_notes`), `resolve.ax:988` (`cx_back`) |
| Warnings on the terminal, in JSON and in the editor | yes, since ADR-0251 | `llvm.ax:10502` (`unit_warns`), `lsp.ax:352` (`ls_warns`) |

### What is lost

| Lost | Where | What it means for a rule |
|---|---|---|
| `//` and `/* */` comments | `lexer.ax:586` (`lex_at`) skips them | Suppressions and comment rules need a scan of the source bytes. `fmt.ax:95`-`:117` already has scanners that skip strings and comments correctly |
| **`var`, `:=`, `while`, `for`, `return`** | `parse.ax:3628` (`finish_def`) calls `hoist_body` (`:4932`): a loop becomes a function `$loop$f$1`, a store becomes a shadowing `let` | "Store never read" cannot be asked. A rule on the rewritten tree would report the compiler's code |
| End of every node | only leaves and calls have a place, and only a start (`ast.ax:9`-`:39`); the rest is the leftmost leaf (`ast.ax:317`) | A caret works. A fix that replaces an expression does not know where it ends |
| Place of a `let` name, a pattern, `if`, `match`, `.field`, a lambda | no slot for it in `AE` and `APat` | Can be found again by looking back in the tokens from the value |
| Places inside `"${..}"` | `parse.ax:1439` (`parse_istr`) gives the whole hole the place of the string | A finding there points at the opening quote. No fixes inside |
| How it was written: `0x10`, `!e`, `-x`, brackets | `lexer.ax:223`; `!e` is an `if` from `parse.ax:1317` on | A rule about spelling must read tokens or bytes. A rule about `if` must know the `!` form |
| Constants | `consts.ax:273` puts the value in place of the name | `if LIMIT == 0` looks like `if 10 == 0`. The raw token must be asked before saying "constant condition" |
| Macro calls | replaced before the parse; the map back is kept (`macro.ax:859`, `mc_way`) | Report at the call or not at all; never fix inside |
| Unused library functions | `llvm.ax:11999` (`dep_modules_go`) loads only what the unit can reach | Lint only files that were named, never the library behind them |
| **Types of expressions** | `typeck.ax:708` (`tc`) returns a type and stores nothing; `tc_err_go` (after `:7030`) drops its table | A rule must ask `tc(e, env, table)` again, with an environment it builds itself. Asking at every node would repeat work at each level. Ask only at suspects |
| Everything after the first error | `llvm.ax:10461` (`unit_check_once`) stops | Lint only what `ax check` accepts, apart from rules on tokens |

Two more limits of the output: a diagnostic has no end, no rule name and no fix (`llvm.ax:10387`), and `dg_locate` lexes the whole unit again **for every diagnostic**.
That is fine for one error and wrong for a hundred findings. Positions must be made once per unit.

**Good news.** A lambda may not capture a `var` (AX0021). So the value of a local variable changes only where its name is written, and liveness over the
tree is exact without any alias analysis. In C or Python this is the expensive part. Lists, dicts and raw memory are still shared.

## 3. Engine designs

| | A. In `axc`, over tree and types | B. Separate program over a dumped tree | C. Tokens only |
|---|---|---|---|
| Can see | everything above | what the dump holds; types only if they are written into it | text, comments, spelling |
| Size of the compiler | **+29 KB** for 9 rules, **+10 KB** for the solver rule (measured, own backend; +46 KB with LLVM; `axc` is 3.79 MB) | a dump writer, plus a second program to ship | small |
| Speed | +0.35 s on 2.20 s (measured) | writing, reading and rebuilding a tree of 77,000 lines; not measured | about that of `ax fmt --check`, 0.03 s on 13,000 lines |
| `ax lsp` | the child it already starts gives the findings | a second child per edit | easy |
| Safety of fixes | can check the result before it is written | must start `axc` again | cannot know whether a fix changes meaning |
| New promise to users | none | a stable tree format, forever | none |
| Effort | one module, a few hooks | the most | the least |

**Recommendation: A, with the byte scanner of C for comments and suppressions.** Oxlint and Biome are fast because they parse once and store the tree well, and
even [Oxlint's type-aware rules](https://oxc.rs/docs/guide/usage/linter/type-aware.html) need a second program that knows the types. Artex has parser and types in one process
already. [Clippy](https://doc.rust-lang.org/clippy/development/lint_passes.html) has the split that fits here: early rules on the syntax tree, late rules with types, and the advice to use the early kind if types are not needed.
B becomes interesting only if outsiders want to build tools; [Dylint](https://github.com/trailofbits/dylint) shows the price of loading rules built against compiler internals: libraries are built per toolchain, with no promise that the internals stay.

### Where it hooks in

1. `parse.ax:4932` `hoist_body`: when the body has a marker, keep the tree it was given in the table as `@src:<key>`. Bodies without markers need nothing.
2. New `lint.ax`: `li_run(parse, tokens)` returns findings `[rule, token, message, fix]`. It uses `rch_kids`, `rs_walk`, `body_row_deep`, `discharge_lia`.
3. `llvm.ax`: a command beside `axc_check` (`:10530`): `u_open`, `unit_check_raw_im`, then `li_run(u_parse(u))`. Like every check it only reads the parse (ADR-0206).
4. `llvm.ax:12980`, `:12989`, `:13007` (command table), `project.ax:145` (flags), `project.ax:67` (a key in `artex.pkg`), `scripts/ax`.
5. `lsp.ax:379` `ls_check_doc`: start `lint --json` instead of `check --json`. `ls_warns` already shows warnings.
6. For rules with types: `tc_err_go` hands its finished table back beside the parse, the way the warnings of ADR-0251 already travel.

## 4. The prototype and what it measured

I copied `compiler/selfhost` to a temporary directory, added the hook in `hoist_body` and 233 lines of rules, and built it with `ax build --release`. It is not in the
repository. Each time is the least of 3 to 6 runs on a quiet machine (load 2); differences under 0.03 s mean nothing.

### Base cost of `ax check`

| Program | Lines in the file | Time | Memory |
|---|---|---|---|
| a 12-line program | 12 | 0.013 s | 7 MB |
| `lib/std/json.ax` | 490 | 0.02 s | 10 MB |
| `tests/std_json_tests.ax` | with imports | 0.027 s | 12 MB |
| `selfhost/parse.ax` | 7,582 and the rest of the compiler | 2.30 s | 1,061 MB |
| `selfhost/typeck.ax` | 7,075 and the rest | 2.32 s | 1,062 MB |
| `selfhost/llvm.ax` | 13,122 and the rest | 2.40 s | 1,114 MB |

Others: `ax verify` on `json.ax` 0.02 s, `ax fmt --check` on `llvm.ax` 0.03 s.

### Cost of linting, on `llvm.ax`

| Step | Time | Memory |
|---|---|---|
| read and parse only | 0.81 s | 640 MB |
| parse and 9 rules | 1.17 s | 778 MB |
| parse and 10 rules, with the solver | 1.25 s | 862 MB |
| check | 2.20 s | 1,116 MB |
| **check and all 10 rules** | **2.55 s (+16%)** | 1,340 MB (+20%) |

Keeping the source tree: 0.81 s and 640 MB with it, 0.83 s and 640 MB without.

### What it found in this repository

The compiler (77,000 lines), and 59 files of the library, tour, ledger app and skill examples:

| Rule | Compiler | Others | Judgement |
|---|---|---|---|
| `let` never read, value has no effect | 5 | 0 | I looked at all 5: the name does not occur again (one is `lineedit.ax:231`) |
| `let` never read, value has an effect | 2,312 | 69 | the old habit `let u = insert(..)`. Not a bug. Needs its own rule, off here, with a fix that drops the `let` |
| parameter never read | 32 | 2 | I looked at 10: none is read. Some are there because sibling functions share a shape |
| store never read | 3 | 0 | all real (`lineedit.ax:244`, `:246`, `:287`) |
| same code in both branches | 1 | 0 | real (`llvm.ax:11133`) |
| same operand on both sides | 1 | 2 | **3 of 3 wrong**: `x - x == 0.0`, `x == x` and `x != x` test for NaN. The rule must ask for the type and skip floats |
| result with several cases ignored | 1 | 0 | wrong (`fuse.ax:625` calls it to fill a list). Must accept a call that changes an argument |
| pure result ignored | 0 | 1 | real, in a file that is broken on purpose |
| code after `return` or `exit` | 0 | 0 | the first version gave over 400 false alarms: the parser adds a `0` after a final `return`. A test for that `0` removed all |
| condition already decided | 0 | 0 | 2,601 questions, no report |
| function never called | 238 | 2 | wrong roots: the compiler starts at `axc_main`, not `main`. Needs the project's entry points |

Two lessons. Rules must be run on the whole repository before they are switched on. And types are needed for few rules, but where they are needed nothing else helps.

## 5. Methods

| Method | Finds | Cost | False alarms | For Artex |
|---|---|---|---|---|
| Patterns on the syntax tree | wrong calls, odd shapes | one walk | depends on the pattern; without types often high | yes, stage 1 |
| Data flow in one function (liveness, reaching definitions, definite assignment) | dead stores, unused names | one or two walks, loops need a safe summary or repetition | near none, as locals are not aliased | yes. Definite assignment is not needed: `var` must have a value |
| Function summaries (pure, changes argument 1, never returns, reads input) | the same across calls | linear in calls: each edge once | few, if unknown calls count as "may do anything" | yes, stage 1 |
| Abstract interpretation, intervals | index out of range, division by zero, decided conditions | needs widening at loops; the [Astrée paper](https://arxiv.org/pdf/cs/0701193) shows how the choice of thresholds decides the false alarms **(S)** | many without relations between variables | use the linear solver we have, not a new domain |
| Nullness | missing values | [NullAway](https://github.com/uber/NullAway): usually under 10% of build time, by leaving out soundness | few | no null in Artex; only `Ptr` |
| Taint tracking | input that reaches a shell or a file name | with summaries, one pass over the call graph | medium; cleaning functions must be known | yes, small, stage 4 |
| Escape and alias analysis | shared mutable lists, use after free | grows fast with precision | high if cheap | only for `alloc`/`free` in one function. `grade.ax` has region escape |
| [IFDS](https://research.cs.wisc.edu/wpis/papers/popl95.pdf) | exact answers over calls, for finite sets of facts that distribute | polynomial, O(E·D³) **(S)** | as good as the facts | summaries are enough for now |
| [Bi-abduction](https://fbinfer.com/docs/separation-logic-and-bi-abduction) | memory errors, with contracts worked out per function | per function, so unchanged ones can be reused | medium | no: a new logic for a small part of the language |
| Incremental, on demand | nothing new, only faster | hard to add later; [rust-analyzer](https://rust-analyzer.github.io/blog/2023/07/24/durable-incrementality.html) needs positions kept out of shared results | - | not now: 0.03 s for normal files |
| Datalog | points-to and everything above, as rules | [Doop](https://dl.acm.org/doi/10.1145/1639949.1640108): over 15 times faster than the tool before it, with hand-chosen indexes **(S)** | as the rules | no: a second engine in the compiler |

## 6. What made tools succeed or fail

- **When the report comes matters more than the analysis.** At Facebook the same analysis with the same false alarms had a fix rate near zero as a nightly list and over 70% in code review
  ([paper](https://discovery.ucl.ac.uk/id/eprint/10084236/1/O'Hearn%20AAM%20scaling-static-analysis-at-facebook.pdf)). So: findings on the change, while it is written.
- **A finding nobody acts on is a false alarm**, even if it is right. [Google](https://abseil.io/resources/swe-book/html/ch20.html) allows under 10% of these in review, and none in the compiler. It gives no compiler
  warnings at all, because they are ignored: a check is an error or it is not in the compiler. [Error Prone](https://errorprone.info/docs/criteria) has the same two levels.
- **Hard explanations are read as false alarms.** Coverity kept checkers back because users could not follow the reports, and names about 30% false alarms as the point where people stop reading **(S)**
  ([paper](https://dl.acm.org/doi/fullHtml/10.1145/1646353.1646374)). So a report from the solver must name the condition that decides it.
- **Cheap beats complete.** NullAway is openly unsound and runs in every build. [Pyright](https://raw.githubusercontent.com/microsoft/pyright/main/docs/mypy-comparison.md) says 3 to 5 times mypy's speed by asking types only when needed;
  [ty](https://docs.astral.sh/ty/) claims 10 to 100 times; [mypy's daemon](https://mypy.readthedocs.io/en/stable/mypy_daemon.html) 10 times or more by keeping state.
- **Speed comes from few allocations and one parse.** [Oxc](https://oxc.rs/docs/learn/performance.html) credits an arena (20%), small nodes (10%) and no lock on names (30%). [Biome](https://biomejs.dev/internals/architecture/) keeps every space
  and comment in its tree, which is what makes its fixes safe.
- **Defaults are small and dismissals need a reason.** [Staticcheck](https://staticcheck.dev/docs/configuration/) requires one and reports a directive that matches nothing. Rust's [`expect`](https://doc.rust-lang.org/rustc/lints/levels.html) does the same.
- **Assertions help the analysis.** The [Clang analyzer](https://clang.llvm.org/docs/analyzer/user-docs/CommandLineUsage.html) uses them to drop impossible paths. Artex has `where`, which is better.
- **Build trouble kills adoption.** [CodeQL](https://codeql.github.com/docs/codeql-overview/about-codeql/) watches the normal build to fill its database; [SpotBugs](https://spotbugs.readthedocs.io/en/stable/introduction.html) reads compiled classes. Inside `axc` this problem is gone.
- **Running code finds other things.** [Miri](https://github.com/rust-lang/miri) sees only the paths that run. `AX_MEMORY=manual-debug` is Artex's version; the lint should name it in its help.
- **Effects.** [Unison](https://www.unison-lang.org/docs/language-reference/abilities-and-ability-handlers/) treats a missing effect as a type error **(S)**, and Koka also puts divergence and exceptions in the type **(K)**. Artex checks that a row is large enough. That it is not too large is a lint.

## 7. Rules by users

| Way | Fits? |
|---|---|
| Plugins (compiled) | no. A package would run code at build time with the rights of the compiler. This is ruled out |
| Patterns, as in [ast-grep](https://ast-grep.github.io/guide/pattern-syntax.html): code with `$X` holes | **yes, first.** Data, not code. The parser reads the pattern. Add what ast-grep does not describe: a type or an effect on a hole |
| Taint as data, as in [Semgrep](https://docs.semgrep.dev/writing-rules/data-flow/taint-mode/overview): sources, sinks, cleaners | later, as lists of function names. Semgrep sells the version across functions; here summaries give it |
| Queries over a database (CodeQL) | no: a second language and a stored database |
| A `pure fn` from tree to findings, run like a constant's value (ADR-0244: interpreter, step limit, no effects) | later. It is the only safe way to run a user's code, but needs a public type for the tree |

Rules come only from the project itself, never from a package it uses.

## 8. The analyses, ranked

By value for the code people and agents write, divided by cost. `ax check` prints `ok` for every example below (run). "Works" means the prototype reports it.

| # | Analysis | Method | Reuses | Cost |
|---|---|---|---|---|
| 1 | Result ignored | tree, summary "pure / changes something" | `rs_walk`, `@row:` | works, small |
| 2 | Name or parameter never read | uses in scope | `rs_walk`, record slots 0, 8 | works, small |
| 3 | Store never read | liveness backwards over the source tree | `@src:` | works, small |
| 4 | Condition already decided; division by zero | conditions on the path, asked to the solver | `vpred`, `discharge_lia` | works, 0.08 s on the compiler |
| 5 | Code never reached | ends of blocks, summary "never returns" | `reach.ax` `never_reason` | works, small |
| 6 | Effect declared, never performed | declared row minus inferred row | `inferred_row_of` | one query per function with `performs` |
| 7 | Function never called | reachability from all entries and tests | `restrict.ax` walk, `artex.pkg` | works for one entry |
| 8 | Index out of range | 4, with facts about `len` and loop bounds | `with_len_facts` in `lia.ax`, ADR-0163 loop types | medium; many answers will be "unknown" and stay silent |
| 9 | `free` twice, use after `free` | state of each pointer along a function | `mut_*` walks in `grade.ax` as a model | medium |
| 10 | Input reaches a shell | taint with summaries | `rst_refused` groups in `restrict.ax`, call paths | medium |
| 11 | Loop cannot end | nothing in the condition changes in the body | `@src:` | small |
| 12 | Wrong kind through `Dyn` | kinds of arguments against operations on the parameter | `ck_k` in `typeck.ax` | medium |

```artex
// 1. nobody looks at the outcome
enum Res { Fine(i64), Bad(Str) }
fn withdraw(balance: i64, n: i64) -> Res { if n > balance { Bad("too little") } else { Fine(balance - n) } }
fn main() -> i64 { withdraw(10, 50)  print("done")  0 }
```
```artex
// 2. `h` and `scaled` are never read (the answer is 9, not 12)
fn area(w: i64, h: i64) -> i64 { let scaled = w * 10  w * w }
fn main() -> i64 { print(area(3, 4))  0 }
```
```artex
// 3. the first store after the loop is lost, and so is the loop's
fn last_len(xs: List[i64]) -> i64 { var best := 0  for x in xs { best := x }  best := len(xs)  best := 7  best }
fn main() -> i64 { print(last_len([1, 2]))  0 }
```
```artex
// 4. "A+" is never given; and in `avg`, `n` is 0 where it divides
fn grade(n: i64) -> Str { if n > 90 { "A" } else if n > 95 { "A+" } else { "B" } }
fn avg(xs: List[i64]) -> i64 { let n = len(xs)  if n == 0 { 100 / n } else { n } }
fn main() -> i64 { print(grade(97))  print(avg([1]))  0 }
```
```artex
// 5. never printed
fn g(n: i64) -> i64 { exit(1)  print("never")  n }
fn main() -> i64 { print("ok")  0 }
```
```artex
// 6. `pure_work` never logs, but every caller must handle `log`
effect Log { gr[1] log(s: Str) -> i64 }
handler Quiet for Log { log(s) => resume(0) }
fn pure_work(n: i64) -> i64 performs log { n + 1 }
fn main() -> i64 { let r = with Quiet { pure_work(1) }  print(r)  0 }
```
```artex
// 7. `helper` calls only itself
fn helper(n: i64) -> i64 { if n > 0 { helper(n - 1) } else { 0 } }
fn main() -> i64 { print("hi")  0 }
```
```artex
// 8. stops at run time: index 3 out of bounds for a list of length 3. `ax verify` is silent too
fn main() -> i64 { let xs = [1, 2, 3]  var s := 0  for i in 0..len(xs) + 1 { s := s + get(xs, i) }  print(s)  0 }
```
```artex
// 9. prints a leftover number and is then aborted by the allocator ("double free")
fn main() -> i64 { let p = alloc[i64](4)  p[0] := 7  free(p)  print(p[0])  free(p)  0 }
```
```artex
// 10. the user's line becomes shell code
fn main() -> i64 { let name = read_line()  system("ls ${name}")  0 }
```
```artex
// 11. `i` never changes
fn wait(n: i64) -> i64 { var i := 0  var j := 0  while i < n { j := j + 1 }  i }
fn main() -> i64 { print("ok")  0 }
```
```artex
// 12. stops at run time: arithmetic on a non-numeric value
fn price(item: Dyn) -> i64 { item + 1 }
fn main() -> i64 { print(price("four"))  0 }
```

I ran `ax check` on these texts as printed, and the prototype on them: it reports 1, 2, 3, 4, 5 and 7 for the stated reason, and nothing about the point of 6 and 8 to 12.

Known gap in 1: `map(xs, f)` as a statement is not reported, because `map` pushes to a list and so counts as "changes something". A list made inside the function
must not count; `mut_fresh` (`grade.ax:1209`) answers that question.

Left out: a list shared by accident (`let b = a  push(b, 3)`), a list that grows while a loop reads it, text built by `concat` in a loop. All three pass `ax check`; all three
are often intended, so they need trial runs first.

## 9. How it is used

**Command.** `ax lint [--json] [--fix] [--since REV] [file]`, apart from `ax check`. The check answers "is it a program", must stay fast and must not change its verdict when a
rule is added. `ax lint` runs the check first and stops at its error. `scripts/full-gate.sh` and CI run it.

**Suppression.** As in the catalogue: `// ax:allow rule: reason` on the line above, reason required, unused ones reported. The scanner takes comments from the bytes of the
user's file, so text inside a string is never a suppression. It must not be read from the assembled unit, where macros have moved the lines.

**Output.** Text in the form of `ax check`. JSON: the fields of `check --json`, with `rule`, `end_line`, `end_col` and `fix` (a list of `{start, end, text}`) added; readers that do not know them are not
disturbed. The LSP gets warnings as now, and later an offer to apply the fix. SARIF only when someone needs it.

**Fixes.** A rule offers one only if it knows both ends in the user's file and no macro or rename lies between. `--fix` puts the new text in the overlay the LSP uses (`AX_LSP_OVERLAY_FILE`), runs the check on
it, and writes only if the verdict is still `ok`. Dropping an unread `let` is safe only if its value has no effect.

**Changed lines.** Analyse everything, then show what lies on lines of `git diff -U0 REV`. Whole-unit rules need the whole unit, and it is cheap. One thing slips through: deleting the last
use of a name makes a finding on an old line. So also show findings about a name that a changed line mentions, before or after. [golangci-lint](https://golangci-lint.run/docs/configuration/file/) has the same choice of revision or merge base.

**Budget.** Time: at most 25% on top of `ax check` for the compiler, and no visible change below 1,000 lines. Size: at most 100 KB (2.6% of `axc`). Memory: at most 25% more. The prototype uses 16%, 39 KB and 20%.

## 10. Stages

Each is useful alone. Sizes are lines of Artex, estimated from the prototype.

| Stage | Content | Size | Tests |
|---|---|---|---|
| 0 | Source tree kept in `hoist_body`; positions made once per unit; `rule` and end in the JSON | 100 | the fixpoint and `ax-test.sh`; `parseonce_tests.ax` extended: linting leaves the parse as it was |
| 1 | `lint.ax`, `ax lint`, suppressions, LSP; analyses 1, 2, 3, 5, 7 | 400 | for each rule a file that is reported and one that is not; a run over the whole repository whose findings are kept in a file and compared; the NaN and final `return` cases from section 4 |
| 2 | Conditions and division (4), effect rows (6), loops that cannot end (11), `--since` | 250 | every report of 4 checked against a run of the program with small inputs, as the fuzzers do; a git repository made by the test |
| 3 | `--fix` for 1, 2, 3 | 200 | after a fix: `ax check` says `ok`, `ax fmt` changes nothing, a second `--fix` does nothing, the program prints the same |
| 4 | Types handed back by the checker; index range (8), pointers (9), taint (10), `Dyn` (12) | 600 | as stage 2; for 9 compare with `AX_MEMORY=manual-debug` |
| 5 | Pattern rules of the project | 300 | patterns that do not parse, that match nothing, and that match themselves in a test file |

After stage 1 and 2: two weeks of use before anything becomes an error, counting how many findings were acted on.

## 11. Decisions for the owner

1. **Engine inside `axc`?** Recommended: yes.
2. **`ax lint` apart from `ax check`?** Recommended: apart. A rule with no false alarms after a trial can become an error of `ax check`.
3. **May the parser keep the source tree?** Recommended: yes. It is the one change to an existing pass that stage 1 needs.
4. **Errors or warnings?** Recommended: `ax lint` exits 1 on any finding that is not suppressed, so there is no pile of ignored warnings. In the editor they show as warnings.
5. **The 2,312 `let u = insert(..)` of the compiler.** Recommended: a rule that is off for `compiler/selfhost` and on elsewhere, and a fix in one go at stage 3.
6. **Budget** 25% of time and 100 KB? Recommended: yes, checked by a test.
7. **Silent when unsure?** Recommended: yes. 4, 8 and 9 report only what is certain. `ax verify` is the place for "not proved".
8. **Rules by users:** patterns only, from the project only, at stage 5? Recommended: yes.

## 12. What I did not measure

Asking `tc` for types at suspects; analyses 6 and 8 to 12 (the examples run, the analyses do not exist); design B; anything on macOS. Koka's book and three CACM pages could not be
read by my tools; Google's and Facebook's papers were read from other copies, Coverity's only through a search summary.
