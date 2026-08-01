# ADR-0079: One-shot effects compile away (evidence-passing, first increment)

- Status: Accepted
- Date: 2026-07-09
- Tags: effects, codegen, substrate-endgame, ADR-0006, ADR-0077, ADR-0045
- Beads: artex-pck4.2 (puxf.5.1), artex-pck4 (puxf.5), artex-puxf (epic)

## Context

ADR-0077 fixed the strategy for retiring the C effect runtime (`runtime.c` layer 3 — the
`g_eff` prompt stack + setjmp/longjmp replay): **evidence-passing** (ADR-0006), which makes
effects *compile away* rather than dispatch through a runtime, sequenced by the
continuation-multiplicity grade. This ADR records the model for the first increment — the
one-shot, tail-resumptive fragment, which is the bulk of real effect code and the part that
vanishes with no residual mechanism.

The audit (puxf.5.0) established that the native effect surface — the only path reaching the C
`ax_eff_*` runtime — has every `perform` **lexical** (in the with-body, never across a runtime
function call), and that the multiplicity grade is available at lowering time (`@m:<op>="*"`
multi-shot, `@mz:<op>` abort, else one-shot). So the first increment can be lexical and needs no
cross-function evidence threading yet.

## Decision

A `with H { body }` where **no op is multi-shot** and **every clause is provably
tail-resumptive** (`is_tail_resume`: every tail position is a `resume(..)`) lowers with no prompt
and no runtime call:

1. **`resume(v)` is the identity.** In a tail-resumptive one-shot clause, `resume(v)` means "yield
   `v` to the perform site and let the body continue"; since the clause does nothing after the
   tail resume, the clause's value *is* the resumed value. So `resume(e)` is rewritten to `e` at
   the AST level (`strip_resume_tail`) before the clause is emitted — the clause fn simply returns
   the resumed value. No `ax_eff_resume`.

2. **`perform op(args)` is a direct clause call.** The handler is lexically known, so each op's
   clause is synthesized as a module-level fn `@ax_clause$H$op$K` and the mapping `op -> clause` is
   recorded in the shared emit context (`$ft` under `"@osh:<op>"`). A `perform op(args)` under the
   region emits `call @ax_clause$H$op$K(args)` — no prompt scan, no `ax_eff_perform`. The mapping
   is **save/restore-scoped** around the body so a nested handler shadows then un-shadows cleanly.

3. **The body is emitted inline.** No separate re-runnable body fn and no capture marshaling — the
   body runs in the current scope, so enclosing locals are directly in reach. The region value is
   the body's value (the tail resume made `perform` yield `v` and the body flowed on).

Anything else falls to a different lowering: a multi-shot op (`@m`) or a **non-tail / absent resume**
now routes to the Artex **replay driver** (ADR-0081 — a one-shot is a driver that resumes once; the
driver gate `ll_ms_ok` admits any resumptive handler), and an abort op (`@mz`) to `try` (ADR-0080).
Only genuinely un-drivable shapes (a lambda body, > 3 captures) reach the retired replay runtime. The
dispatch is the `ll_perform` fork from puxf.5.0.

## Consequences

- One-shot effect programs emit **zero `call @ax_eff*`**: the effect is gone at compile time,
  replaced by an ordinary call. Proven by `self_hosted_oneshot_effect_compiles_away_puxf51` (0-arg
  and 1-arg-with-capture handlers → no runtime calls, correct values 8 and 13 through the native
  clang-linked path; a `gr[*]` handler still emits the runtime calls).
- **The C runtime is not yet deleted.** Multi-shot still needs it, and it is one shared set of
  functions — this increment deletes the one-shot *traffic*, not the C. Layer 3 leaves fully only
  after abort (5.2) and multi-shot (5.3, gated on ADR-0045) also compile away / port.
- **Fixpoint-safe by construction.** The self-hosted compiler is effect-free, so this lowering
  never fires during bootstrap; the byte-for-byte fixpoint is untouched (verified).
- **Resolved (puxf.5.4c-oneshot):** *cross-function performs* now compile away. A `perform` of a
  one-shot op in a helper fn called by a one-shot `with H { .. helper() .. }` body is made native by
  **specialization**, not a threaded parameter: the one-shot evidence is the *clause* (a statically
  known call target), so the helper is re-emitted as a variant `@ax_<f>$osh$K(same params)` while H's
  `@osh:op → clause` mappings are live (`ll_with_oneshot` installs them around the inline body), so its
  performs resolve to direct clause calls via `ll_perform_oneshot`. The call site inside the body routes
  to the variant (`ll_call`'s osh branch, gated on an `@osh_on` marker in the shared `$ft` so it also
  reaches into a variant's own emission — nested cross-fn — and never scans effect-free input). A
  top-level fn that performs any effect op has **no standalone form** and is skipped from normal
  emission (unhandled-effect, not a runtime call). Proven by
  `self_hosted_oneshot_effect_compiles_away_puxf51` (cross-fn `helper(100)` → 107; nested
  `helper→mid→ask` → 114; both zero `ax_eff`, native through clang). Threaded-parameter evidence
  (ADR-0006) is still the shape the *multi-shot* driver needs (ADR-0081 5.4c), where the frame is the
  evidence; one-shot needs only the clause symbol, hence specialization.
- **Nested handlers of the same op** rely on the save/restore of `@osh:<op>`; single-level and
  distinct-op nesting are handled, same-op nesting is untested (not on the surface).

## Alternatives considered

- **Keep the separate re-runnable body fn + evidence as a parameter.** Rejected for the first
  increment: inline emission is simpler and, for the lexical case, strictly better (no capture
  marshaling). Evidence-as-parameter is the right shape for the *cross-function* case and is the
  designed extension when that surface appears.
- **Lower `resume` via a runtime flag (`@osr`) instead of an AST rewrite.** Rejected: the shared
  mutable emit context has no key removal, so a flag leaks to sibling regions; the AST rewrite
  (`strip_resume_tail`) is local and leak-free.
