<!-- fable-5 · 2026-07-29 · context: artex-y0yw.14 (developer ergonomics epic), on ADR-0111/0113's
     foundation — lex/parse/type/resolution errors had the rustc anatomy, but effect-row/grade
     violations still careted the fn NAME, qualified `m::name` errors were file-only, and there
     was no stable machine surface (codes noted since ADR-0111). -->
---
status: accepted
---

# Diagnostics rung 3: op-site positions, stable error codes, `ax check --json`

ADR-0113 anchored fn-level reasons (effect rows, strict rows, failure preconditions, grades)
at the fn name token (record slot 8) — correct-ish, but the caret belongs on the *offending
op site*. And every diagnostic was human-prose only: no stable codes, no machine stream for
editors/LSP.

## Decision

**Op-site positions.** Two site-scan walks in `ast.ax` (`call_site_span` over a callee-name
SET, `var_site_span` for a variable use) locate the first source token of the offense:

- **Effect-row violations** (`typeck.ax::row_reason`) caret the performing call — the op
  itself (`ask(1)`) *or* the declared-row callee that contributes it (`risky(3)`), via a
  blame set of {op} ∪ {callees whose `@row:` carries it}. Fallback: the fn-name anchor.
- **Strict param rows** (`ugrade.ax::sc_call_at`) caret the violating call's own token
  (the span was already in scope on the `ACall` arm).
- **Failure preconditions** (`verify.ax::pre_scan`) caret the op's first raise site — best
  effort: the VC sites carry paths, not tokens, so a multi-site fn blames the first site.
- **Usage grades** (`grade.ax::grade_param_err`) caret the offending parameter's first use
  site (an over-use blames the first use, not the second); a *dropped* linear has no use
  site and anchors at the fn name via `gd_wrap` (the `def_wrap` mirror — grade errors are
  never positionless prose anymore). Defect-bound violations take the fn-name anchor.
- **Qualified `m::name` visibility** (`resolve.ax::res_quals`) positions at the member
  token via a token re-scan for the `q :: :: r` shape (`res_qual_tok` — the pair list
  ADR-0113 left index-free), and gains the did-you-mean over the target's pub exports.

**Stable error codes — one registry, classified at the render funnel.** Emission sites stay
string-typed (no sentinel protocol change); `llvm.ax::dg_code` classifies the raw message by
its distinguishing marker at the ONE place every diagnostic funnels through (`dg_format`,
which now stamps `error[AXnnnn]:` rustc-style). Specific markers are checked before the
class-prefix catch-alls (`"grade error "`, `"type error "`). The registry:

| Code   | Class                                   | Marker                          | Emitting site |
|--------|-----------------------------------------|---------------------------------|---------------|
| AX0000 | unclassified (fallback)                 | —                               | — |
| AX0001 | lex error                               | `unexpected character`          | `lexer.ax` |
| AX0002 | parse error                             | `expected `/`unclosed delimiter`/`unexpected token` | `parse.ax`, sentinel gates, `@perr:` |
| AX0003 | unbound variable                        | `unbound variable`              | `typeck.ax`, `verify.ax::ub_vars` |
| AX0003 | unknown capitalised name (ADR-0229)     | ``unknown name ` ``             | `verify.ax::ub_ctors` |
| AX0004 | unbound / unknown function              | `unbound fn`/`unknown function` | `verify.ax::unbound_err`, `typeck.ax` |
| AX0005 | type mismatch (class catch-all)         | `type error ` prefix            | `typeck.ax` |
| AX0006 | return-type mismatch                    | `returns `                      | `typeck.ax::def_reason`, `reach.ax::never_reason` |
| AX0007 | visibility (not pub)                    | `visibility error`              | `resolve.ax` |
| AX0008 | not imported                            | `not imported from`             | `resolve.ax::res_refs` |
| AX0009 | duplicate definition                    | `duplicate definition`          | `resolve.ax::res_dup_name` |
| AX0010 | effect-row violation                    | `not in declared effect row` / `` `main` has no caller to install one `` | `typeck.ax::row_reason`, `reach.ax::main_reach_reason` |
| AX0011 | strict param-row violation              | `outside its strict param row`  | `ugrade.ax::sc_call` |
| AX0012 | failure-precondition violation          | `failure precondition`          | `verify.ax::pre_scan` |
| AX0013 | usage-grade violation                   | `grade error ` prefix           | `grade.ax` |
| AX0014 | defect-bound exceeded                   | `defect bound exceeded`         | `grade.ax::defect_reason` |
| AX0015 | named-literal fault                     | `named fields need a struct`/`duplicate field`/`missing field`/`in struct `/`fields cannot mix` | `parse.ax::named_fix` |
| AX0016 | structure/instance fault                | `unknown structure bound`/`no instance of`/`violates law` | `typeck.ax` |
| AX0017 | capitalized binder                      | `cannot bind capitalized name`  | `verify.ax` |
| AX0018 | rebinding fault (`var`/`:=`, ADR-0116)  | ``declares with `:=` `` / ``binds once with `=` `` / ``in scope for `:=` `` / `cannot rebind ` / `` `:=` is a statement`` / `lift the rebind` / `cannot shadow the rebindable` | `parse.ax` (grammar + hoist sentinels) |
| AX0019 | loop-control fault (ADR-0116)           | `outside a loop` / `cannot cross a lambda` / ``reserved for `loop` `` / `a loop is a statement` | `parse.ax` |
| AX0020 | range placement (ADR-0116)              | `loop-header syntax`            | `parse.ax::parse_expr_guard` |
| AX0021 | escape ban — a lambda capturing a `var` | `cannot capture the rebindable` | `parse.ax::hz_lam` |
| AX0022 | loop-invariant fault (ADR-0116 slice 3) | `loop invariant` (`not established on entry` / `not preserved by the iteration` / `names \`x\`, which is not in the loop's state set`) | `verify.ax::loopinv_reason` |
| AX0023 | cross-module name ambiguity (artex-a1t3) | `ambiguous name` (a reference meaning a LOSING module's definition of a name the flat unit binds elsewhere; a bare name imported twice / colliding with a local) | `resolve.ax::res_ref_one`, `res_quals` |
| AX0024 | pipe misuse (ADR-0118)                  | `must be a call or a function name` (the RHS restriction) / ``at most one `_` hole`` | `parse.ax::pipe_desugar` |
| AX0025 | directed-perform receiver (artex-vkj8)  | `must be a capability` (a `recv.op(..)` whose receiver has definite non-capability evidence — literal/arith/lambda/ctor/list-builtin/let-bound thereof; Dyn receivers stay gradual and fail loudly at the interpreter instead of the former silent 0) / `must be a static handler name` (`with` on an undeclared handler) / `builtin IO cannot be intercepted` (`handler H for IO`, ADR-0011) | `typeck.ax::dperf_reason`, `grade.ax::cap_region_walk`, `reach.ax::handler_err` |
| AX0026 | cross-module TYPE collision (artex-zhok, ADR-0122 slice 1) | `is defined in both` (a struct/enum/ctor/effect/effect-op/handler name declared in two DIFFERENT modules of one unit — the flat parse's last decl wins and field elaboration bakes the winner's positional slot order into every module's reads, a memory-level misbind) | `resolve.ax::res_ty_mods` |
| AX0027 | realized-resume ceiling violation (ADR-0126 S2) | `exceeds the multiplicity ceiling` (a clause's realized resume interval above the op's `@mc:`) / `may drop the resumption` (realized lo below a floor >= 1 — gr[1]/lin/strict-bare) | `grade.ax::resume_reason` |
| AX0028 | ceiling/resume-type incoherence (ADR-0126) | `a mult-0 op never resumes` (gr[0]/ghost with a non-`Never` resume type) / ``a `Never` op cannot resume`` (`-> Never` with ceiling hi > 0) | `grade.ax::mc_reason` |
| AX0029 | driver-path op-argument ceiling (artex-caql) | `marshals at most 3 op arguments` (a >3-arity op the replay driver can reach — multi-shot, or handled by a non-tail-resumptive clause) | `grade.ax::ms_arity_reason` |
| AX0030 | integer-literal fixnum ceiling (artex-0fe0, ADR-0138) | `exceeds the fixnum ceiling 4611686018427387903` (a decimal or hex literal above 2^62-1 — ints are tagged 63-bit fixnums; was a silent wrap in both bases) | `lexer.ax` (`dec_over`/`hex_over` → `interr:` → `scan_punct_err`) |
| AX0034 | proof authoring (ADR-0161) | `(ADR-0161)` — a `pure fn` that performs, does I/O, mutates an argument or calls a non-`pure fn`; an impure call in a `where`/`decreases`/`assert` predicate or a lemma argument; a lemma called for a value, used as a value, looping, mutating, sharing a fn's name, recursing without `decreases`, or mutually recursive; a ghost statement inside a loop body | `verify.ax::proof_err_ft` (resolver gate, after `unbound_err`), `parse.ax::ghost_pass` sentinels |
| AX0035 | `ax check --restricted` (ADR-0176) | `a restricted program` — a refused or unclassified builtin that `main` or a test reaches, with its call path | `restrict.ax::rst_errs`, `llvm.ax::axc_check_restricted` |
| AX0036 | a constant that breaks a rule (ADR-0226) | ``the constant ` `` / `the name of a constant` — a value that is not a literal, an operator, another constant or a call of a `pure fn`; a call that dies or takes too long; a wrong type; a name that is taken; a definition by itself | `consts.ax::cn_err` |
| AX0037 | a macro that breaks a rule (ADR-0244) | `the macro` / `of a macro` — a wrong number of arguments; a macro as a value, behind a pipe or outside an expression; a macro that reaches itself; a parameter where no expression stands; too much code | `macro.ax::mc_err` |
| AX0038 | an `artex.pkg` that breaks a rule (ADR-0249) | the sentinel `@ppos:` — an unknown or repeated key, a source that is no directory with a package, a name that shadows, a circle, a missing `lib` or `public` file, a `std` in a dependency; as a warning, the program's own `std` serves its dependencies | `pkg.ax::pk_world`, `project.ax::pj_manifest` |
| AX0031 | runtime-export name collision (artex-aw1k) | `collides with a runtime export` (a user fn whose `@ax_<name>` clashes with the rt/gc/floor symbol set — was a raw ld multiple-definition; the reserved set is DERIVED per check from rt.ax/gc.ax scans + empty-ftable emitter define-scans) | `llvm.ax::reserved_collision_err` (positioned at the fn name token) |

**`ax check --json <file>`.** One JSON object per diagnostic on stdout, newline-delimited
(today's front end reports the first error, so at most one line), replacing the human
rendering; a clean unit prints nothing; exit codes match `check`. Fields: `code`,
`severity` (always `"error"` today), `message` (the headline), `file`, `line`, `col`
(1-based; 0/0 when unpositioned), `help` (the did-you-mean text, `""` when absent). Built
from the SAME data as the human path: `unit_check_err` split into `unit_check_raw` (the
gate chain) + two serializations; the module/offset resolution is the shared
`dg_pos_locate`/`dg_mpos_locate` records both renderers consume — one diagnostic path.
String escaping is minimal-correct: backslash, quote, `\n`, `\t`, `\r`.

```
$ ax check bad.ax
error[AX0010]: type error in `f`: unhandled effect `ask` not in declared effect row
 --> bad.ax:3:5
  |
3 |     ask(1)
  |     ^
$ ax check --json bad.ax
{"code":"AX0010","severity":"error","message":"type error in `f`: unhandled effect `ask` not in declared effect row","file":"bad.ax","line":3,"col":5,"help":""}
```

Fixpoint-disciplined rollout: seed re-blessed, `rebuild-native.sh` byte-for-byte,
`ax-test.sh` green (incl. the 132-file fmt sweep); `tests/diag_tests.ax` pins the op-site
`@pos:` indices (direct op leak, callee-carried failure, grade use-site + fn-name fallback,
qualified member token), code presence in human output, and the exact `--json` field shape.
(Found by the gate: a capitalized `let L =` binder in the new driver code — a nullary-ctor
collision, artex-nnsg — segfaulted every error path; the front end now rejects it as AX0017.)

## Consequences

- Every diagnostic carries a stable code; editors can consume `ax check --json` without
  scraping the human anatomy. Codes are append-only: new classes take new codes, existing
  numbers never change meaning.
- The registry lives in two places by design — this table and `dg_code` — keep them in sync
  when adding a class. Classification is by message marker, so reworded messages must keep
  (or move) their marker.
- Effect-row/strict/failure-precondition/grade violations caret the offending op/use site;
  the fn-name anchor remains the fallback for site-less reasons (dropped linears, defect
  bounds, synthetic subtrees).
- Deferred (beads filed): `ax explain AXnnnn`; positions in the `ax verify` report lines
  (refinement/failure-surface — a report, not the diagnostic funnel); per-site anchors when
  a failure-precondition fn has multiple raise sites (first-site blame today); multi-
  diagnostic streams (the front end still stops at the first error).
