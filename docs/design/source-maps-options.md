<!-- opus-4.8 · 2026-08-30 · context: SOURCE MAPS — positioned runtime deaths (bd artex-2ixr,
     the fifth/final item of the owner's five-priority horizon). THE CHARTER: when a NATIVE Artex
     program dies (arith_die, get-on-Str, arrf_oob, bufwit, cap_dead, closure-arity — the die-named
     doctrine's rich error surface) the user should see WHERE in their .ax source it died — file:line,
     ideally a frame trace — not just a message. This brief is the mechanism floor: probe-backed
     (every path /tmp/sm-probes/, run via scripts/ax at HEAD 1f36722, the built axc current),
     produced for the critic pass -> ADR -> the ladder slices. House pattern: measured floor ->
     forks with recommendations -> ladder -> §-for-the-critic (docs/design/witnessed-handle-options.md).

     HEADLINE PROBE RESULTS (all verbatim in §1; every path /tmp/sm-probes/):
     (1) EVERY runtime death is NAMED but POSITION-FREE. arith_die prints
         `error: arithmetic on a non-numeric value ... (artex-s580; ADR-0128 loud-death)` and NOTHING
         else — no file, no line, no frame (p3_arith_die.ax). get-on-Str, arrf_oob, arity, cap_dead:
         same shape — a constant (or runtime-value-interpolated) message, zero source position.
     (2) CHECK-TIME errors ARE fully positioned: `error[AX0005]: ... --> p6_oob.ax:1:70` with a caret
         excerpt (p6_oob.ax, p7_mathfail.ax). The dependent-type checker even catches literal OOB/cast
         at CHECK (positioned); the runtime death is exactly the Dyn-laundered escape hatch — and it is
         the one surface that loses the position.
     (3) The EMITTED IR carries ZERO position: a 285-line small.ll has NO !dbg, NO DILocation/DIFile,
         NO source_filename, NO line/col, NOT ONE marker comment (small.ll). `grep -c ae_span llvm.ax`
         == 0 — the native emitter reads the AST's spans EXACTLY ZERO times in codegen. IR is
         span-INDEPENDENT today (the F1 fixpoint anchor: threading spans NEWLY couples IR bytes to
         source line numbers).
     (4) The SPAN EXISTS and is cheap to reach: every AST atom carries its start-token index
         (ast.ax:11-31); `ae_span(e)` recovers it from ANY node (ast.ax:218); the check path already
         maps tokidx -> byte offset (lex_pos, lexer.ax:457) -> `file:line:col` + caret via
         `diag_render` (llvm.ax:5228). The rendering machinery is BUILT — nothing runtime consults it.
     (5) The INTERP has the span IN HAND at every death: `eval(e, env, ftable)` receives the AE node
         (eval.ax:31); `ae_span(e)` is one call away — but av_arith_die(ft)/bufwit_oob_av/eval_arrf_at
         take the ftable/values, never the span (eval.ax:316,478,489). F4 is a thread-through, not a
         build. TIER PARITY of format is the same `diag_render` both sides.
     (6) A METADATA-IN-IR CHANNEL already exists: `; artex-5ccu:`/`; artex-j8g4:`/`; artex-oyr9:`
         comment lines planted in emitted IR (llvm.ax:1140,1647,3038), scanned by drivers via
         ir_scan_eff/substr (llvm.ax:5071+). A death side-table could ride the same channel. -->

# Source maps: positioned runtime deaths (the options brief, artex-2ixr)

*A pre-ADR mechanism brief. The owner's priority (2ixr, 2026-08-28): every runtime death (arrf_oob,
cap_dead, arith_die, the closure-arity floor, the interp deaths) is NAMED but carries no file:line —
the elaboration seams hold token spans but nothing threads them to runtime; professional-grade
diagnostics need positions. The charter — a native Artex program that dies should show WHERE in the
user's .ax it died (file:line, ideally a frame trace), not just a message. This brief measures the
floor, maps the fork space (constant position-strings / side-table / frame maps / DWARF / interp
parity / LSP), and recommends a ladder. NOT: a redesign of the die-named doctrine (the messages are
signed — ADR-0128/0136/0139/0140/0147); this adds a POSITION channel to the existing deaths.*

**Motivation, one sentence.** The AST atom `ANum(v, sp)`/`ACall(f, a, sp)` carries a token-span from
the lexer's parallel `pos` list (ast.ax:11-31, lexer.ax:145) and the CHECK path renders it into
`error[AX00xx]: ... --> file:line:col` + a caret (diag_render, llvm.ax:5228) — but the emitter reads
`ae_span` zero times in codegen (`grep -c ae_span llvm.ax` == 0), so the span is dropped at the emit
boundary and every runtime death prints a bare message; the fix is to thread the span the pipeline
already computes into the one place it currently dies dark.

---

## 0. On the table, already made, deferred

**On the table:** F1 full LLVM/DWARF debug metadata (gdb/lldb + native stack traces); F2 the
death-site side-table (positions on the die-named surface, no debugger); F3 frame traces
(return-address walk / shadow stack / DWARF unwind); F4 interp-tier parity (the span is already in
hand at every death); F5 the LSP/tooling position-format story.

**Already made, and this brief conforms to it:**
- **The die-named doctrine's messages are SIGNED (ADR-0128/0136/0139/0140/0147).** arith_die
  (rt.ax:147), get-on-Str (ax_idx_die, rt.ax:361), arrf_oob (@ax_arrf_oob, llvm.ax:718), bufwit
  (llvm.ax:581), cap_dead (rt.ax:683 / cg_die llvm.ax:3395), closure-arity (rt.ax:687) — the WORDING
  is fixed and cross-tier ("one wording with eval.ax"). This brief adds a `--> file:line` line; it
  does NOT touch the headline.
- **Positions are a driver/render concern (ADR-0111/0113/0122).** The lexer emits `@pos:<tokidx>:<msg>`
  sentinels (parse.ax:49); resolve emits `@mpos:<mod>:<tokidx>:<msg>` (llvm.ax:5285); the driver maps
  tokidx -> byte offset via `lex_pos` (lexer.ax:457) and renders `--> path:line:col` + caret via
  `diag_render(msg, path, msrc, off)` (llvm.ax:5228). **This is the render primitive every rung
  reuses** — a positioned death is a `diag_render` call with a runtime-supplied offset.
- **The empty-blast / span-independence fixpoint anchor.** Because `ae_span` is read zero times in
  codegen today, the emitted IR is INDEPENDENT of source byte positions — `gen2 == gen3` holds
  trivially. Any rung that bakes positions into IR (F1, and F2's string-baking variant) NEWLY couples
  IR bytes to line numbers; the fixpoint still holds (deterministic: same source in, same lines out)
  but the seed re-bless churns on every edit that shifts a line — §F1, §-for-the-critic 2.
- **The marker-comment channel precedent (artex-5ccu/oyr9/j8g4).** `; artex-5ccu: ...` comment lines
  are already planted in emitted IR (llvm.ax:1140) and scanned by the drivers (marker_err,
  llvm.ax:5136). A death->span side-table can ride the SAME channel — no new IR protocol.

**Deferred, explicitly:** a redesign of the death messages (signed); source-map JSON export à la
JS/TS (`.ax.map` files — a tooling nicety, no customer named); positioned deaths from FFI/dlsym
frames (the raw C floor has no Artex span — §F3); column-accurate spans on COMPOUND expressions (the
span is the leftmost atom's token via `ae_span2`, ast.ax:216 — a caret at the sub-expression's start,
not its operator, matching how check-time errors already point).

---

## 1. THE FLOOR — every death measured (probes verbatim, /tmp/sm-probes/)

Every row at HEAD 1f36722, built `axc` current, run via `scripts/ax`. `\${` in the .ax below is the
literal source. **Tier note:** rows decided by `ax check` gate both tiers; rows that RUN report the
native/interp exit. The `-Woverride-module` clang line is elided.

| # | death | how triggered | verbatim output | position? | exit | probe |
|---|-------|---------------|-----------------|-----------|------|-------|
| a | arith on non-numeric (ADR-0140 G0b) | `get(list("hi"),0) + 1` | `error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)` | **NONE** | 1 | p3_arith_die.ax |
| b | get on Str (ADR-0128) | `get(d,0)`, d=`"hello"` via Dyn | `error: get on Str: no index semantics (ADR-0128) - use s[i] / std::str` | **NONE** | 0 | p2_get_str.ax |
| c | array OOB (ADR-0136 L3) | `at(v,5)`, `v[i]` runtime i | `error: index 5 out of bounds for the dim-carried length 3 (runtime bounds guard, ADR-0136 L3)` | **NONE** | 0 | p6b_oob_rt.ax |
| d | closure arity (artex-j8g4) | `ap(f)`, f 1-arg, called `g(1,2)` | `error: a fn value called with the wrong arity (artex-j8g4)` | **NONE** | 0 | p4b_arity_rt.ax |
| e | native-lowering marker (17n0/j8g4) | `d as Vec[f32,3]` on Dyn source | `error: `main` has no native form — it performs an effect op with no enclosing handler ... or it passes a PERFORMING fn/lambda as a VALUE ...` | **NONE** | 0 | p7b_mathfail_rt.ax |
| f | arith through a DIRECT Dyn param | `f(d)=d+1`, `f("hi")` | `<value>` (SILENT — inline fixnum add on the cell address; the critique-fold finding) | n/a | 0 | p1_arith_die.ax |
| — | **CHECK-time contrast (positioned)** | literal `[1.0,2.0] as Vec[f32,3]` | `error[AX0005]: type error in `main`: cast from Vec[f32, 2] to Vec[f32, 3] ...` + `--> p7_mathfail.ax:1:39` + caret | **FULL** | 1 | p7_mathfail.ax |
| — | **CHECK-time contrast (positioned)** | literal `v[5]` on `Vec[f32,3]` | `error[AX0005]: ... dependent: index 5 out of bounds for Array[_, 3]` + `--> p6_oob.ax:1:70` + caret | **FULL** | 1 | p6_oob.ax |

**The load-bearing readings.**

- **(a-e) is the whole finding: every runtime death is a bare headline.** Not one carries a file, a
  line, or a frame. Where a runtime VALUE is known it is interpolated (c: `index 5`, `length 3`) — so
  the death path CAN interpolate — but the SOURCE POSITION is absent because it never reaches the
  death fn. Verbatim (p3_arith_die.ax), the entire user-visible output:
  ```
  error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)
  ```
  That is the complete death. A user with a 500-line program learns THAT an arith died, never WHERE.

- **The exit codes are inconsistent (orthogonal to source maps, but noted).** arith_die `sys_exit(1)`
  (rt.ax:150) -> rc 1; get-on-Str prints and CONTINUES (`let p = ax_print(ax_idx_die()) 0`,
  rt.ax:275) -> rc 0; arrf_oob/arity ran the interp poison-exit path -> rc 0 here. Source-map work
  does not depend on this, but a positioned death should not regress the exit posture.

- **(the CHECK contrast) is the proof that positioning is SOLVED — on the wrong side of the boundary.**
  The dependent-type checker catches the LITERAL OOB and the LITERAL cast at CHECK, fully positioned
  (`--> p6_oob.ax:1:70`, a caret under `v[5]`). The runtime death is EXACTLY the value the checker
  could not fold (a Dyn-laundered index/shape) — the escape hatch. So the position machinery
  (`diag_render`) is proven and shipping; it simply never runs at the one surface (runtime) that most
  needs it. **The gap is a thread-through, not a build.**

- **(f) reproduces the critique-fold caveat, honestly.** Arith through a DIRECT Dyn param compiles to
  inline fixnum add on the cell address and does NOT die (`<value>`, rc 0). Only the container-reader
  path (a, `get(...)+1`) reaches @ax_arith_add's named death. Source-map work rides whichever path
  DOES die; (f) is out of scope (it's a soundness gap, not a positioning gap — its own bead).

### cap_dead — cited from source (an effect-region standalone trigger is fiddly; the emit shape is read)

The region-scoped-capability death (ADR-0139 V3, artex-sal9) is emitter-INJECTED at the perform site:
`cg_die(op, h)` builds (llvm.ax:3395)
```
ACall("cap_dead", push(list(), AStr("error: directed perform `.${op}(..)` on a capability of handler `${h}` after its region closed — capabilities are region-scoped (artex-sal9; ...)", 0 - 1)), 0 - 1)
```
Note the two span args are **`0 - 1`** (-1, "no position") — even though `cg_die` is called at the
emit site with the AE in hand, it constructs the death with NO span. The interp twin (eval.ax:1557)
interpolates `op`+`h` into the same wording, also position-free. **cap_dead is the archetype of an
emitter-injected death that could carry position CHEAPLY** (§F2) — the site is already unique and the
AE (hence `ae_span`) is right there.

---

## 2. WHERE THE POSITION DATA LIVES — the pipeline traced

**Spans are token-start byte offsets, carried as token INDICES on AST atoms.**

| stage | representation | site |
|-------|----------------|------|
| lexer | a PARALLEL `pos` list — same indices as the token list, each entry the token's START byte offset in `src` (a second scan; only the diagnostic path pays) | lexer.ax:145, `lex_pos` lexer.ax:457 |
| AST | each ATOM variant carries a span = its start-token INDEX: `ANum(i64, i64)`, `AVar(Str, i64)`, `ACall(Str, Dyn, i64)`, `AStr(Str, i64)`, `ACtor(Str, Dyn, i64)` | ast.ax:11-31 |
| any node | `ae_span(e)` recovers the span from ANY AE — atoms return their own, compounds recurse to the leftmost spanned atom (`ae_span2`/`ae_span3`) | ast.ax:216-218 |
| CHECK render | sentinel `@pos:<tokidx>:<msg>` (parse.ax:49) / `@mpos:<mod>:<tokidx>:<msg>` (llvm.ax:5285) -> driver maps tokidx -> byte offset via `lex_pos` -> `diag_render(msg, path, msrc, off)` emits `error: ... --> path:line:col` + a caret excerpt | `diag_render` llvm.ax:5228; `dg_pos_render` 5257; `dg_mpos_render` 5307 |
| EMIT | **spans DROPPED.** `grep -c ae_span llvm.ax` == 0. Codegen fns match on AE (`AAdd(a,b) => emit_ll_d2("fadd", a, b, ...)`, llvm.ax:289) — the subtree with its span is IN HAND — but `ae_span` is never called | llvm.ax (absence) |
| emitted IR | **NO position of any kind.** 285-line small.ll: no `!dbg`, no `DILocation`/`DIFile`/`DISubprogram`, no `source_filename`, no `line`/`col`, no marker comment. Header is bare `declare`s then `define`s | /tmp/sm-probes/small.ll |
| INTERP | `eval(e, env, ftable)` receives the AE node `e` (eval.ax:31) — `ae_span(e)` is one call from every death — but the death fns take the ftable/values, never the span: `av_arith_die(ft)` (eval.ax:316), `bufwit_oob_av(off, n, ftable)` (eval.ax:478), `eval_arrf_at` (eval.ax:489) | eval.ax |

**Two facts decide the fork space:**

1. **The render primitive is BUILT and cross-tier.** `diag_render(msg, path, msrc, off)` already
   produces the exact `--> file:line:col` + caret a positioned death wants (llvm.ax:5228). Any rung
   that can hand it `(path, msrc, off)` at death time reuses it verbatim — the LSP/check/runtime
   surfaces converge on ONE format (§F5).

2. **The span is present at every death CONSTRUCTION site — it is dropped, not absent.** Native: the
   codegen fn holds the AE subtree (llvm.ax:289) and `cg_die`/`ll_index_at` are the emit sites
   themselves. Interp: `eval` holds `e`. Nothing needs to be RECOMPUTED; the span needs to be
   THREADED the last hop.

**The metadata channel already exists (for F2b/side-table):** `; artex-5ccu: ...` /
`; artex-j8g4: ...` / `; artex-oyr9: ...` comment lines are planted in emitted IR (llvm.ax:1140,
1647, 3038) and read back by the drivers via `ir_scan_eff` + `substr` (llvm.ax:5071-5136). A
death-site -> span table can be planted and consulted through the same mechanism with no new protocol.

---

## THE FORK SPACE

### F1 — full LLVM debug metadata (DWARF): gdb/lldb + native stack traces

The emitter threads `!dbg !N` on each instruction (or each statement), a `DIFile`/`DISubprogram`
skeleton per fn, a `DICompileUnit` per module; clang lowers to DWARF; `gdb`/`lldb` step the `.ax`
source and print native backtraces for free.

- **Cost — the emitter threads spans it currently ignores.** `ae_span` is read zero times today
  (§2); F1 makes EVERY emit fn attach a `!dbg` derived from `ae_span(e)` -> a `DILocation(line, col)`.
  That is net-new threading through the whole of llvm.ax's codegen, plus a metadata-node emitter
  (DILocation/DISubprogram/DIFile/DICompileUnit are structured `!{...}` nodes). Substantial —
  touches every codegen arm, not one site.
- **THE FIXPOINT/DETERMINISM RISK (name it plainly).** Today IR is span-INDEPENDENT (§0 anchor). F1
  couples every `!dbg` to a source LINE NUMBER. The self-compile then embeds the COMPILER'S OWN
  source line numbers into gen2.ll. Determinism HOLDS — `gen2 == gen3` because the same source
  produces the same line numbers — so the CI fixpoint gate still passes. BUT: (i) every seed re-bless
  now carries line-number churn, and (ii) any edit that INSERTS a line above a fn shifts every
  downstream `DILocation` -> the emitted IR diff for a one-line change balloons from "the changed fn"
  to "every fn below it". The seed (`compiler/seed/axc.ll.gz`) grows and churns. This is the real
  tax, and it is why F1 should be a DELIBERATE campaign, not the v1.
- **Size/time — MEASURE before committing (not measured here; small compiles only per charter).** A
  `!dbg` per instruction roughly doubles IR line count; DWARF sections inflate the binary. The honest
  number is a follow-up probe (emit a mid-size unit with a prototype `!dbg` pass, diff `.ll` bytes and
  binary size). Do not ship F1 on an unmeasured size claim.
- **Payoff:** the ONLY rung that gives interactive stepping and a REAL native backtrace via standard
  tooling. It also SUBSUMES F3 (DWARF unwind = frame traces for free) and the shared-runtime deaths
  (§F2's hard case: arith_die/idx_die positioning falls out of the return-address -> DILocation map,
  with no hot-path arg-passing).

**Recommendation: F1 is the debugger campaign, filed as its own ADR/epic — NOT v1.** It is the right
end state (the substrate endgame is full Artex over LLVM-IR/MLIR; DWARF is the native-debugger
citizen), but its cost (whole-emitter threading) and its churn (line-coupled seed) mean it should
land after the cheap positioned-death rungs prove the format and the demand.

### F2 — the death-site side-table: positions on the die-named surface, no debugger

Each named-death site carries its span (or an index into a planted table); the death prints
`--> file:line:col` via `diag_render`. Covers the doctrine's main ask (a positioned die-named death)
with no debugger integration. **This is the v1 candidate — but it SPLITS by death kind:**

- **F2-injected (CHEAP, recommend NOW): the emitter-INJECTED deaths.** `arrf_oob` (llvm.ax:718, the
  emitter writes `@ax_arrf_oob(iv, nv)` inline at the index site), `bufwit` (llvm.ax:581), `cap_dead`
  (cg_die, llvm.ax:3395 — currently builds the death with span `-1`). These sites are UNIQUE and hold
  the AE. The emitter already has `lex_pos` + the source at emit time, so it can render the
  `file:line:col` STRING at emit and either (a) bake it into the injected message
  (`@ax_arrf_oob(iv, nv, <pos-str>)`, the bead's option (a) — cheapest, IR cost = one interned string
  per injected site, and there are FEW such sites), or (b) plant a `; @deathpos:<id>:file:line`
  comment (the 5ccu channel) keyed by a site-id passed to the death (the bead's option (b) — smaller
  hot IR, one indirection at death). Either way the injected-death surface (OOB/bufwit/cap_dead) gets
  positions for a handful of edits. **Recommend option (a) for injected deaths: the site count is
  small, the string is cold, and it reuses `diag_render` at emit time.**
- **F2-shared (the HARD case, honest cost): the deaths inside SHARED runtime fns.** `arith_die` lives
  inside `@ax_arith_add` (reached from every `+` on Dyn/evidence, llvm.ax routes `+` -> `@ax_arith_add`);
  `idx_die` inside `@ax_get`; `closure_arity_die` inside `@ax_closure_chk`. The death is one shared
  body reached from MANY call sites. To position it you must get the CALL SITE's span to the shared
  fn, and the options all cost the hot path:
  - pass a position/site-id arg on EVERY arith/get/call (`@ax_arith_add(a, b, pos)`) — IR bloat + an
    extra register on the hottest ops, to serve a RARE death. Poor trade.
  - a global "current op position" cell stored before each risky op — a store on the hot path, and
    not multi-shot/continuation-safe (the effect tier reorders).
  - a return-address lookup — needs unwind metadata, i.e. RIDE F1.
  **Recommendation: do NOT pay the hot path. Position the SHARED-runtime deaths via F1's
  return-address -> DILocation map when the debugger campaign lands; until then they stay bare-headline
  (honest: v1 positions the injected surface — OOB/bufwit/cap_dead — not arith/get/arity).** This is
  the sharp, defensible v1 boundary: cheap positions where the site is unique; DWARF for the shared
  bodies.

**Recommendation: F2-injected (option a) is IN as v1 for arrf_oob/bufwit/cap_dead; F2-shared waits
for F1.**

### F3 — frame traces (even one caller frame transforms debuggability)

- **return-address walk** — needs frame pointers or DWARF unwind. Frame-pointer walking is cheap at
  death time but requires `-fno-omit-frame-pointer` discipline in the clang invocation and gives raw
  addresses (symbolication still needs a symbol table); DWARF unwind is the robust form — **rides F1**.
- **an Artex-maintained shadow stack** — push (fn-id, span) on entry, pop on return; the death walks
  it. Gives a clean `.ax` frame trace with NO DWARF. **Cost: a push/pop on EVERY call** — measure the
  fixnum hot path before recommending (a recursive-descent compiler unit calls constantly; a shadow
  push per call is a real tax). Not measured here (charter: small compiles only). If measured cheap
  (a single append to a preallocated array), it is an attractive DWARF-free backtrace; if it dents the
  hot path, it loses to F1.
- **DWARF-based** — the standard answer, rides F1, zero per-call cost (the unwinder reads static
  tables).

**Recommendation: F3 RIDES F1 (DWARF unwind) — do not build a bespoke shadow stack until its per-call
cost is measured and the demand for DWARF-free traces is real. A single positioned frame (the death
site) is delivered by F2/F4; a full trace is an F1 rider.**

### F4 — interp-tier parity (nearly free; the span is already in hand)

The interp reaches every death with the AE node in scope: `eval(e, env, ftable)` (eval.ax:31) ->
`ae_span(e)` (ast.ax:218) is one call. Thread the span into the death fns
(`av_arith_die(ft, sp)`, `bufwit_oob_av(off, n, ft, sp)`, `eval_arrf_at(..., sp)`) and render via the
SAME `diag_render` (the interp has the source + `lex_pos` on the diagnostic path already). The result:
the interp prints `error: ... --> file:line:col` for the SAME deaths, in the SAME format as check-time
errors and as the native F2 rung.

- **Cost:** a span parameter threaded from `eval`'s match arms to the death fns — a handful of
  signatures in eval.ax, no hot-path cost (the span is a fixnum already computed), no fixpoint risk
  (the interp is not the emitted-IR path; it does not perturb `gen2`).
- **Payoff:** tier PARITY of the death format for free, and `ax test`'s interp effect-shape fallback
  (ADR-0102) starts naming positions too. The interp becomes the reference renderer the native rung
  must match.

**Recommendation: F4 is IN as v1, alongside F2-injected. It is the cheapest rung and it pins the
cross-tier format.**

### F5 — the LSP/tooling position format

`ax lsp` (ADR-0123) already streams diagnostics through `diag_render` -> `file:line:col`. If runtime
deaths adopt the SAME `diag_render` output (F2/F4), then a death parsed from a program's stderr is
line/col-addressable by the same code the LSP uses for check diagnostics — one position format across
check, run, and edit. The `@pos:`/`@mpos:` sentinel convention (parse.ax:49, llvm.ax:5285) is the
existing carrier; a runtime death that emits `--> file:line:col` needs no new LSP protocol.

**Recommendation: F5 is a CONSTRAINT, not a rung — every positioned-death rung MUST emit the
`diag_render` format so the LSP and future tooling get runtime positions for free. Bake it into the
F2/F4 acceptance.**

---

## THE LADDER (recommended)

Each compiler-touching rung is gated: `scripts/rebuild-native.sh` + `scripts/ax-test.sh` + the
re-bless rule (charter: small compiles only in THIS brief; the ladder slices run the full gate).

1. **L0 — F4 interp parity (cheapest, zero fixpoint risk).** Thread `ae_span(e)` from `eval`'s death
   arms into `av_arith_die`/`bufwit_oob_av`/`eval_arrf_at`/the cap_dead + arity interp deaths; render
   via `diag_render`. Pin: every death in §1's table, run on the interp tier, prints
   `--> file:line:col` + caret. No `gen2` perturbation (interp is not the emitted-IR path).
2. **L1 — F2-injected native deaths (cheap; small, bounded fixpoint churn).** At the emitter-injected
   sites (`ll_index_at`'s `@ax_arrf_oob`, llvm.ax:718; the bufwit death, llvm.ax:581; `cg_die`'s
   cap_dead, llvm.ax:3395 — replace the `-1` span with `ae_span`), render `file:line:col` at EMIT via
   `diag_render` + `lex_pos` and bake it into the death (option a). Pin: arrf_oob/bufwit/cap_dead
   print positions natively, format-identical to L0; the fixpoint holds (deterministic) — measure and
   accept the death-site-only seed churn; re-bless. **This is the die-named surface the owner asked
   for, positioned, without touching the hot path.**
3. **L2 — F5 format lock.** Assert (a test) that check diagnostics, interp deaths, and native
   injected deaths all emit the identical `--> file:line:col` shape; wire the LSP to parse a runtime
   death's position. No new code if L0/L1 reuse `diag_render` — this rung is the acceptance guard.
4. **L3 — F1 DWARF (the debugger campaign, its own ADR/epic).** Emit `!dbg`/`DILocation`/
   `DISubprogram`/`DIFile` from `ae_span`; measure IR-size + binary-size + seed-churn cost FIRST;
   accept the line-coupled fixpoint tax deliberately. Delivers gdb/lldb stepping, native backtraces,
   AND the shared-runtime deaths (arith_die/idx_die/arity) positioned via return-address -> DILocation
   — the F2-shared hard case falls out here, no hot-path arg-passing.
5. **L4 — F3 frame traces, riding L3's DWARF unwind.** A full `.ax` backtrace at each death. Build a
   bespoke shadow stack ONLY if a DWARF-free trace is demanded AND its per-call cost is measured
   acceptable (not before).

**File, don't build (v1):** a `.ax.map` JSON source-map export; positioned deaths across FFI frames;
operator-column-accurate spans on compound expressions (v1 points at the leftmost atom, matching
check-time errors).

---

## §-for-the-critic — what to fire at

**[source] claims (load-bearing, probe or read to confirm):**

1. **Every runtime death is position-free; check-time errors are fully positioned.** I ran five
   distinct deaths (arith_die, get-on-Str, arrf_oob, arity, native-lowering marker — p2/p3/p4b/p6b/
   p7b) and got bare headlines; two check-time errors (p6_oob/p7_mathfail) with `--> file:line:col` +
   caret. Re-fire: trigger cap_dead STANDALONE (my p8 attempt was malformed — the effectfloor/ad
   tests, effectfloor_tests.ax:334, drive it) and confirm ITS runtime form is also bare; trigger the
   NATIVE arrf_oob (mine hit the interp poison path, rc 0 — force a pure-native OOB and read the
   `@ax_arrf_oob` message form, llvm.ax:718 emits it with (i, n) args, no position).

2. **The emitter reads spans zero times; IR is span-independent (the F1 fixpoint anchor).** I claim
   `grep -c ae_span llvm.ax` == 0 and small.ll has no `!dbg`/`source_filename`/marker. Re-fire: emit a
   MID-SIZE unit (not a 2-fn toy) and confirm no debug metadata; then prototype a single `!dbg` pass
   and MEASURE the `.ll` byte delta + the seed-churn on a one-line-insert edit — the F1 tax I assert
   but did not quantify (charter: small compiles only). If the churn is smaller than I claim (e.g.
   clang tolerates relative line deltas), F1 rises in the ladder.

3. **F2-shared (arith/get/arity) genuinely cannot be positioned cheaply.** I claim the death lives in
   a shared runtime body (`@ax_arith_add`/`@ax_get`/`@ax_closure_chk`) reached from many sites, so
   positioning costs the hot path (an extra arg on every `+`/`get`/call) and should wait for F1's
   return-address map. Confirm the routing: read that `+` on Dyn/evidence emits `@ax_arith_add(a, b)`
   (llvm.ax ~289/120) with NO site arg, and that no cheaper cold-path trampoline exists (e.g. could
   the emitter split the type-test to the call site and only the COLD non-numeric branch call
   `@ax_arith_die_at(pos)`? — that inlines the test @ax_arith_add exists to avoid; cost it honestly).

4. **F4 is nearly free and carries no fixpoint risk.** I claim threading `ae_span(e)` through eval's
   death arms is a handful of signatures with no `gen2` perturbation (the interp is not the emitted-IR
   path). Confirm `eval` holds `e` at each death (eval.ax:31, the match binds the node) and that
   `av_arith_die`/`bufwit_oob_av`/`eval_arrf_at` are the only interp death fns needing the new
   parameter; confirm no death is reached from a context that has LOST the AE (a builtin dispatched by
   name where only argv survives — eval_mem, eval.ax:499 — would need the span passed from its caller).

5. **`diag_render` is reusable at runtime as-is.** I claim `diag_render(msg, path, msrc, off)`
   (llvm.ax:5228) renders the exact positioned form a death wants, given a byte offset. Confirm it has
   no check-only dependency (it takes plain `(msg, path, msrc, off)` — the source string and a byte
   offset), so a runtime death that carries `(source, tokidx)` -> `lex_pos[tokidx]` -> `diag_render`
   reuses it; confirm the interp has the module source at death time (it lexed it) and the native
   injected death can bake the rendered string at EMIT (it has both).

6. **The marker channel can carry a death->span side-table (F2b).** I claim `; artex-5ccu:` comment
   lines are planted in IR (llvm.ax:1140) and scanned by drivers (llvm.ax:5071). Confirm a
   `; @deathpos:<id>:file:line` line would survive clang (comments are dropped by clang, so the TABLE
   must be data/a global, not a comment, if the DEATH consults it at RUNTIME — the 5ccu markers are
   read by the DRIVER pre-run, not by the running program). This distinction decides F2b: a
   driver-scanned comment table only helps if the DRIVER post-processes the death's stderr; a
   runtime-consulted table must be an emitted global. Name which — the brief assumes emit-time string
   baking (option a) precisely to sidestep this; F2b (side-table) needs this resolved.

**Probes to re-fire or extend:** force cap_dead and a pure-native arrf_oob to complete the §1 table
(mine fell to the interp/marker path); prototype L0 (F4 interp parity) on ONE death and confirm the
`diag_render` output matches a check-time error byte-for-byte in format; measure the F1 IR-size +
seed-churn tax (§-critic 2) before the debugger campaign is scheduled.

---

## CRITIQUE FOLD (2026-08-30, the adversarial critic — probes re-fired + the flagged gaps closed in /tmp/sm-critic/; THE FOLD BINDS)

Both author-flagged gaps CLOSED: the pure-native arrf_oob death triggered (native
exit 1 — the brief's rc-0 row was the interp fallback, corrected) and the native
cap_dead death triggered with its message located (a per-site baked 269-byte constant
from cg_die — the cheapest positioning target). All anchors held. The corrections:

- **"Bake at emit — it has both" REFUTED (the skated L1 cost #1).** ae_span yields a
  TOKEN INDEX; diag_render needs (path, module source, byte offset) — and all three
  live only in the DRIVER (llvm.ax:5380+). emit_ll_program receives no source/path;
  no ctr key carries them; the multi-module case additionally needs cx_locs +
  dg_pos_locate. Positioning at emit means THREADING THE RENDER INPUTS DOWN THE EMIT
  SPINE (or a driver-side post-mortem render keyed by a baked stable index — the
  deferred F2b path, now load-bearing).
- **The per-site table (the honest L1 classification):** cap_dead = per-site
  bakeable, span reachable (cg_rw's sp, today discarded as -1) — THE FIRST TARGET;
  arrf_oob = PARAMETERIZED (the branch is per-site but the message is built in the
  shared prelude fn — needs a position arg threaded, cold-block so hot-path-free);
  bufwit = per-site bakeable ONLY AFTER the span is threaded into a guard helper
  that today has no AE.
- **The seed-churn reality (the skated L1 cost #2):** the seed ALREADY contains ~6
  injected death sites (3× bufwit + cap_dead — the compiler's own load_f32/cap
  regions). Baking positions EMBEDS COMPILER PATHS + LINE NUMBERS into axc.ll.gz —
  deterministic (fixpoint holds) but every line-shifting selfhost edit re-blesses,
  and it grows with every new compiler bufwit/cap site. A mitigation MUST be signed:
  (i) positioned deaths gated to USER units only (the unit_has_f32 precedent — the
  compiler's own deaths stay position-free, zero churn), or (ii) a stable-index
  side-table (churn traded for indirection).
- **F4's cost corrected (still cheapest, still first):** the interp has the SAME
  shared-death shape natively owned — the arith span threads through evs_bin + five
  av_* + av_arith_die (7 fns, not 3); arity/arrf deaths lose the AE at
  value-dispatch; interp cap_dead has the span in hand. No fixpoint risk stands.
- **F5 CORRECTED:** ax lsp consumes check --json's dg_json (1-based line/byte-col
  JSON), NOT the human diag_render string, and never watches runtime stderr. The
  format-lock must cover the dg_json shape too, and check's error[AX00xx] code
  injection happens in the driver — "format-identical" is approximate unless the
  death path also classifies.

**The fold's ladder verdict: L0+L1 the right shape, not as costed. L1 does not sign
until (a) the render-input mechanism and (b) the selfhost churn gate are owner-
chosen. cap_dead first, then arrf_oob (parameterized), then bufwit (span-threading
prerequisite).**

---

## DECIDED (owner walkthrough, 2026-08-30 — ADR-0148)

All three forks signed: (1) BAKE FOR USER UNITS — the render inputs enter the emit
path; standalone binaries die with file:line (the selfhost index-only mode filed as
an optional future, nothing embeds today); (2) THE SELFHOST GATE — positioned deaths
OFF for the compiler's own unit (zero seed churn, the unit_has_f32 precedent);
(3) THE LADDER as folded — L0 interp parity → L1 native injected
(cap_dead→arrf_oob→bufwit) → L2 the format-lock incl. dg_json; L3 DWARF its own ADR.
