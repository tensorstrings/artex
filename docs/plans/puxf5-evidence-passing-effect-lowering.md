# Plan: retire the effect runtime via evidence-passing (puxf.5 / artex-pck4)

**Status:** in progress (2026-07-09). Strategy fixed by ADR-0077; semantics by ADR-0006; multiplicity
grade by ADR-0002/0008; effect-row typing by ADR-0073. This plan turns the strategy into concrete,
sequenced increments against the current codebase. It is a working doc — each increment that lands
gets its own bead close + (for the model) an ADR.

**Progress:** Increment 0 (pck4.1) ✅ classification seam. Increment 1 (pck4.2) ✅ one-shot compiles
away (ADR-0079). Increment 2 (pck4.3) ✅ try/abort compiles away (ADR-0080). Increment 3 (pck4.4) —
multi-shot — **blocked on ADR-0045** (reified resumptions). One-shot + abort now emit zero `ax_eff`;
the C runtime is reachable only from multi-shot programs and non-lexical fallbacks.

## Goal, in one line

Make `runtime.c` layer 3 — the `g_eff[256]` + `setjmp`/`longjmp` replay engine, the last *algorithmic*
C in the floor — **cease to exist**, by lowering effects to ordinary calls at compile time
(evidence-passing, ADR-0006) instead of emitting calls into a runtime engine. Effects stay a
first-class source feature; the engine becomes a compiler transformation.

## What the ground already gives us (why this is tractable now)

- **The self-hosted compiler is effect-free.** No `selfhost/*.ax` unit function has a `performs`
  clause (`@row:`-free). So the effect lowering emits *identically* for the whole compiler → the
  **bootstrap fixpoint is unaffected by construction**. The verification surface is only the effect
  *test* programs (jit.rs: `fibers_tracer_*`, the `with`/`try`/`resume` cases). This is the single
  biggest de-risker: we cannot break self-compilation by changing effect codegen.
- **The multiplicity grade is already computed and in the ftable at lowering time:**
  - `@m:<op> == "*"` → **multi-shot** (`gr[*]`); absent → one-shot-or-fewer.
  - `@mz:<op>` present → **abort** (`op(..) -> Never`, resume-type `Never` — `try`/exception shape).
  - neither → **one-shot / affine**, tail-resumptive (the common case).
  - `@oa:<op>` arity, `@op:<op>` decl, `@h:<H>:<op>` = `[binders, body]` clause, `@row:<fn>` = the
    function's declared effect row (ADR-0073).
  So the compiler can classify every `perform`/handler *statically* — exactly ADR-0077's sequencing axis.
- **`fn_escaping` (typeck.ax)** already computes which effects a function/closure escapes with — the
  data an evidence-threading pass needs to decide which functions take an evidence parameter.

## Current lowering (what we are replacing)

`selfhost/llvm.ax`:
- `ll_with` / `ll_with_cap`: `ax_eff_push(1)` (multishot prompt) → register clauses (`ax_eff_clause`,
  clause fns synthesized module-level) → run body as a **separate re-runnable fn** via
  `ax_eff_with_run`.
- `ll_try`: `ax_eff_push(3)` (ABORT prompt) → register ops to the shared handler body → `ax_eff_try_run`.
- `ll_perform` / `ll_perform_directed`: `ax_eff_perform[_directed](op, argc, a0..a2)` — dynamic scan.
- `ll_resume`: `ax_eff_resume(v)` — replay one step deeper.

`selfhost/runtime.c`: `g_eff[EFF_MAXDEPTH]` prompt stack; `eff_run` (setjmp; body replay); `longjmp`
frontier/abort; `eff_perform_on`, `eff_trace_extend`, `eff_call`. **This is the residue to delete.**

## Target model (evidence-passing, ADR-0006)

A handler is a **value** — an *evidence record* of its clauses (op → clause fn + captured locals).
`with H { body }` binds fresh evidence for E in scope; a function whose row contains E takes that
evidence as an extra parameter (threaded at call sites); `perform op(x)` loads op's clause from the
in-scope evidence at a static offset and **calls it**. No prompt stack, no `longjmp`.

- **Tail-resumptive one-shot** (`resume` in tail position, or a pure transform): `perform op(x)` ≡
  `call clause(x)`, and `resume(v)` ≡ `ret v`. The value flows straight back to the perform site.
  **Zero runtime.** This is the bulk of real effect code.
- **Abort** (`@mz`, `-> Never`): the clause value replaces the enclosing `try`; the body remainder is
  discarded. Compile away via a **result-carrying return convention** (a frame returns either a normal
  value or an abort-tagged value; callers on the effect's row check-and-early-return) — an unwind
  without `longjmp`, threaded on the same row info. (LLVM `invoke`/landingpad is the alternative;
  rejected as EH-coupled, wasm-hostile — same reasoning as ADR-0077 rejects `sjlj`.)
- **Multi-shot** (`@m == "*"`): needs a first-class, re-enterable resumption (the replay trace as a
  value). Evidence-passing does **not** give this for free — **gated on ADR-0045** (reified
  resumptions). Until that rung, multi-shot ops keep a native mechanism.

## Increments

### Increment 0 — audit + classification scaffolding (small, no behavior change)
- Enumerate every effect use in the oracle/tests; tag each op one-shot / abort / multi-shot from
  `@m`/`@mz`. Record which tests are multi-shot (they stay on the runtime through this port).
- Add `is_multishot_op` / `is_abort_op` reads to `llvm.ax` (from `@m`/`@mz`) and a `perform`-dispatch
  fork that *currently* routes everything to the existing runtime path (identity refactor; fixpoint
  byte-for-byte). This is the seam the next increments switch on.
- **Exit:** all tests + fixpoint unchanged; classification seam in place.

### Increment 1 — evidence-passing for one-shot tail-resumptive `with` (the core win)
- Represent handler evidence as a value (reuse the closure/list cell shape: a record of clause
  fn-values + captures). Build it at `with H` instead of `ax_eff_push`+`ax_eff_clause`.
- Thread evidence through functions on E's row (`@row`/`fn_escaping`): add an evidence parameter,
  pass the in-scope evidence at call sites. The region body already threads captures via
  `ll_region_call`; evidence rides the same channel.
- Lower one-shot `perform op(x)` → load clause from evidence, `call`; tail `resume(v)` → `ret v`.
- Delete the one-shot path's C: `ax_eff_perform` (one-shot arm), the multishot `ax_eff_with_run`
  replay for one-shot handlers, `ax_eff_resume` (tail case). Keep abort + multi-shot on the runtime.
- **Exit:** one-shot `with` tests pass with **no `ax_eff_*` call emitted**; fixpoint byte-for-byte;
  ADR recording the evidence representation + threading.

### Increment 2 — `try`/abort via a result-carrying convention (no `longjmp`)
- Lower `@mz` (abort) ops: the clause runs and its value becomes the region result; body remainder
  discarded via the result convention threaded on the row. `try { } handle E(e) => h` builds the
  handler as evidence whose clause aborts.
- Delete `ax_eff_try_run` + the ABORT `longjmp` path in `runtime.c`.
- **Exit:** `try`/abort tests pass with no runtime; fixpoint byte-for-byte.

### Increment 3 — multi-shot via reified resumptions (GATED on ADR-0045; not in this port)
- `@m == "*"` ops lower to an explicit reified continuation (the trace becomes a first-class value),
  no C. Blocked until the ADR-0045 reifiable-resumption rung exists.
- **Until then:** the residual C is *only* the multi-shot replay engine, and it is **dead unless a
  program uses a `gr[*]` effect**. Feature-gate: a native build that meets a multi-shot op with the
  rung unbuilt reports "multi-shot effects: not yet native" rather than silently linking C. Document
  the residue honestly (ADR-0068's floor gains a single, named, gated exception).

## C deletion tally

| after | deleted from runtime.c | remains |
|---|---|---|
| Increment 1 | one-shot perform/with_run/resume arms | abort + multi-shot engine |
| Increment 2 | `ax_eff_try_run` + ABORT `longjmp` | multi-shot replay engine only |
| Increment 3 (ADR-0045) | the multi-shot engine — **layer 3 gone** | — |

So **1+2 delete the majority of layer-3 C**; only the `gr[*]` replay engine survives, gated, until
ADR-0045. That is the honest endpoint reachable now.

## Verification (every increment)
- The effect *test* programs (jit.rs `fibers_tracer_*`, `with`/`try`/`resume`, directed `c.op()`).
- `scripts/bootstrap.sh` fixpoint **byte-for-byte** (guaranteed by the effect-free self-host, but
  checked each step — it is the canary that the lowering change didn't perturb non-effect codegen).
- Full `cargo test --release` incl. `--ignored`.
- For each deleted C symbol: assert no emitted IR references it (grep the emitted `.ll`).

## Risks / open questions
- **Evidence threading completeness.** Correctness leans on `@row`/`fn_escaping` being exact for every
  function that reaches a `perform`. ADR-0073 gives declared rows; the pass must handle *inferred*
  rows for row-free functions that still perform via a called effectful fn. Increment 0's audit sizes
  this; if inference gaps appear, tighten typeck first.
- **Directed capabilities** (`with c = H`, `c.op()`): evidence must carry instance identity so a
  directed perform selects the right handler. The current `pi` (prompt id) becomes the evidence value;
  `c` binds it. Mechanically simpler than ambient (no scan) but must be designed with Increment 1.
- **Escaping handlers** (a closure stored under `with` and called after it exits): pure
  evidence-passing requires the escape to carry its evidence. `fn_escaping` flags these; if the oracle
  has none, defer; if it does, the evidence must be captured into the closure.
- **Partial floor.** After 1+2 the floor is C-free *except* the gated multi-shot engine. This is a
  real, documented exception to ADR-0068 until ADR-0045 — not a silent one.

## Audit (Increment 0 result, 2026-07-09)

**The native effect surface — the only path that reaches the C `ax_eff_*` runtime — is the
`run_native` table in `jit.rs` (`ax_drives_native_compile_and_run`, ~L2104–2126).** The multishot /
try / directed effect tests elsewhere run via `run_on_vm` / `run_compiled` / `run_program`, which
implement effects in `vm.ax` / `eval.ax` (explicit-stack trail), *not* via `runtime.c` — so they are
out of scope for the C deletion. Classification of the native surface:

| program | grade key | class | increment |
|---|---|---|---|
| `Choice.pick` `gr[*]`, resume ≥2× (5 cases incl. `First` and directed `c.pick`) | `@m="*"` | multi-shot | 3 (gated) |
| **`Cost.ask` (no `gr[*]`), `ask() => resume(7)` → 8** | (none) | **one-shot tail-resumptive** | **1** |
| `Fail.oops` `ghost`, `try { } handle Fail(e) => 7` | `@mz` | abort | 2 |

Two simplifications for the current surface:
- **Every native perform is lexical** — performed directly in the with/try body, never across a
  runtime function call. (Cross-function performs — `fn caller() performs raise { risky(3) }` — exist
  only in *typecheck* tests, not `run_native`.) So Increment 1 needs **no evidence threading** for the
  surface that exists; lexical one-shot lowers to a direct clause call. Evidence threading is
  designed-ahead for when a cross-function effect program is run natively.
- **Exactly one grade-one-shot native case** (`Cost.ask`). Increment 1's proof obligation is: that
  case compiles away to a direct call (emits no `ax_eff_*`), the multi-shot + abort cases still route
  to the runtime, and the fixpoint stays byte-for-byte.

The classification data is reachable in `llvm.ax` from the ftable: `@m:<op>` (multi-shot), `@mz:<op>`
(abort). Increment 0 adds `ll_op_multishot` / `ll_op_abort` and forks `ll_perform`/`ll_with`/`ll_try`
on them, with every arm currently routing to the existing runtime emission (byte-for-byte identity).

## Sequencing note
Do **not** build the `llvm.eh.sjlj` bridge (ADR-0077 option a). Increment 1 is directly buildable —
the effect-free self-host makes it fixpoint-safe, and the classification data already exists — so the
bridge would be pure throwaway. Reach for it only if Increment 1 stalls and C-removal becomes
independently urgent.
