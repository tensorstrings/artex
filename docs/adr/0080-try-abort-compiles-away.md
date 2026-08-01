# ADR-0080: try/abort compiles away (early-exit branch)

- Status: Accepted
- Date: 2026-07-09
- Tags: effects, codegen, substrate-endgame, ADR-0077, ADR-0079, ADR-0045
- Beads: artex-pck4.3 (puxf.5.2), artex-pck4 (puxf.5), artex-puxf (epic)

## Context

The second increment of the evidence-passing effect port (ADR-0077): retiring the C runtime for
`try`/abort. An abort operation (`ghost`/`-> Never`) never resumes — its clause value replaces the
enclosing `try` and the body remainder is discarded. The old lowering pushed an ABORT prompt and
`longjmp`ed the clause value to the installer (`ax_eff_try_run`). ADR-0079 handled the one-shot
*call* case; abort is different — it is a **divergent control transfer** (`Never`), which the C
runtime did with `longjmp`. This ADR records how it compiles away without one.

## Decision

A `try { body } handle E(e) => h` whose body performs its abort op(s) **lexically** compiles away to
an early-exit branch — the natural shape of exceptions in an alloca-based SSA model:

1. The try allocates a **result slot** (`%tryrK = alloca i64`) and names an **exit label** (`tryxK`).
2. A lexical abort `perform op(args)` (`ll_perform_abort`) binds the handler's binder to the raised
   value (arg0), emits the handler body `h`, stores its value into the result slot, and `br`s to the
   exit — discarding the body remainder. No `longjmp`, no `ax_eff_*`.
3. Because a `br` is a terminator, a **fresh dead block** (`abdeadK:`) is opened immediately after, so
   the enclosing emitter's subsequent stores/branches (which assume a live current block) stay
   well-formed. That block is unreachable — the real control already left via the `br`.
4. Normal body completion stores the body value into the slot and falls through to the exit; the
   region value is `load %tryrK` — whichever path reached the exit.

**Two safety guards keep the `br` in-function** (a cross-function `br` is illegal IR):

- The `@tryab:<op>` op→handler mapping lives in the **local** `ctr`, not the shared `$ft`. A
  nested-function emission (a lambda, a clause) gets a fresh `ctr` and never sees it, so it cannot
  emit a compile-away `br` to another function's exit — it falls back to the runtime.
- A conservative **lexical gate** (`try_lexical_ok`): the body may contain only literals, locals,
  arithmetic/comparison, `let`/`if`, and calls that are effect ops. A helper call — which could
  perform the op in a separately-emitted function — or a lambda forces the runtime path. Unknown
  shapes are rejected conservatively.

Anything not lexically compilable falls to `ll_try_runtime` (the ABORT-prompt `ax_eff_try_run` path,
unchanged).

## Consequences

- Lexical `try`/abort emits **zero `call @ax_eff*`**. Proven by
  `self_hosted_try_abort_compiles_away_puxf52`: a 0-arg abort (discards `x+100` → 7), a 1-arg abort
  (binds `e` to the raised value → 14), and normal completion (→ 42) each compile away and run
  correctly through the native clang-linked path.
- **With ADR-0079, one-shot AND abort now compile away.** Only multi-shot (`gr[*]`) keeps the C
  runtime, gated on ADR-0045. The C effect runtime is now reachable *only* from multi-shot programs
  (and non-lexical fallbacks); it can be deleted once puxf.5.3 lands.
- **Fixpoint-safe by construction** — the self-hosted compiler is effect-free, so this lowering never
  fires during bootstrap; byte-for-byte fixpoint verified.
- **Resolved (puxf.5.4c-abort):** cross-function abort now compiles away — but *not* via the
  per-operation result-carrying convention this ADR anticipated (which threads an abort check through
  every call). Because abort never resumes and the body is pure (ADR-0045), the lighter **cell +
  run-past-discard** shape suffices, mirroring the multi-shot frontier: the `try` owns a 2-word cell
  `[flag, value]`, threaded as an extra `$ab` param into any helper that (transitively) performs the
  op (`ll_try_abort_xfn`, `ab_variant`, routing in `ll_call` gated on an `@ab_on` marker in the shared
  `$ft`). An abort stores the raised value + raises the flag and returns a **placeholder**; the body
  runs on with garbage and the `try` discards it, reading the cell once — no intra-call checks, no
  `br` across the boundary, no unwind. The body's own lexical performs use the same cell (uniform via
  scope `$ab`), and nesting (`helper → inner`) falls out for free (one shared cell). Proven by
  `self_hosted_try_abort_compiles_away_puxf52` (cross-fn → 7, 1-arg → 14, nested → 99; all zero
  `ax_eff`, native through clang). A top-level fn that performs any effect op has no standalone form
  and is skipped from normal emission (`ll_funcs`).
- **Still on the runtime fallback:** a `try` body that is neither lexical nor drivable (a lambda, or a
  non-`ms_drivable` shape). Same-effect nested `try` relies on the `@abop`/`@ab_on` save/restore
  (distinct ops handled; same-op nesting untested).

## Alternatives considered

- **Result-carrying value convention (an "abort marker" propagated through every operation).**
  Rejected for the lexical case: it is the monadic-bind transform — it must thread a check through
  *every* expression and call, far heavier than an intra-function `br`. It is, however, the right
  tool for the *cross-function* abort case (deferred), where a `br` cannot cross the boundary.
- **LLVM `invoke`/landingpad EH.** Rejected for the same reason ADR-0077 rejects `sjlj`: it couples
  to LLVM's EH machinery and is wasm-hostile. The alloca-based early-exit needs none of it.
