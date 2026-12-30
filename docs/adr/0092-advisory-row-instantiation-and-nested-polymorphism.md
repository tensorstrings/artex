<!-- opus-4.8 · 2026-07-12T23:20-0400 (EDT) · context: the ADR-0090 follow-up thread (artex-rh1a),
     picked up directly from the effect-keystone-arcs-1-to-4 handoff. -->
---
status: accepted; the advisory walk replaced by ADR-0296
---

# Advisory row instantiation + nested row polymorphism

Closes the two follow-ups ADR-0090 filed under "not yet covered": the slice-(a) **advisory** deep
walk did not instantiate a row-polymorphic callee, and **nested** row polymorphism (a row variable
whose argument is itself a polymorphic call) was unverified. Both are now resolved — one with a
one-line code change, the other with the finding that it needed **no** code change at all.

## Decision

**The advisory walk instantiates too (`irow_call`).** Enforcement (`ug_call_leaf`) already replaced a
polymorphic callee's declared row variables with the argument rows (ADR-0090). The slice-(a) advisory
walk (`irow_walk`/`irow_call`, ADR-0089) did not — it returned the callee's raw declared row, so a
*surfaced* deep row through `twice`/`compose` leaked the bare row **variable** `E` alongside the real
op. `irow_call` now takes the call's `args` and, when the callee has `@prow`, calls the same
`ug_row_inst` the enforcement path uses. The advisory walk and the enforcement walk now agree on how a
polymorphic call contributes to a row. Advisory-only surface (`fn_inferred_row`) — this is a
**precision** fix, not a gate change; the enforcement grade is byte-identical.

**Nested polymorphism needs no enforcement change — it already holds by construction.** A polymorphic
call is always instantiated by its *own immediate argument*, and a fn forwards a row variable by
*re-declaring* it, not by deep resolution. So in

```
fn twice[E](f: () -> i64 performs E) -> i64 performs E { f() + f() }
fn quad[E](g: () -> i64 performs E) -> i64 performs E { twice(g) + twice(g) }
```

checking `quad`'s body sees `twice(g)` instantiate `E_twice := row(g)`; `g` is a fn-typed *parameter*,
not a resolvable fn, so `ug_arg_row(g)` is empty and `twice(g)` contributes `{}` to `quad`'s
enforcement row — which is correct, because `quad` re-declares `{E}` and *its* callers instantiate that
at `quad`'s call site from `quad`'s argument. No false accept (a concrete op in the argument is still
instantiated and checked) and no false reject. The only place nesting was imprecise was the advisory
walk, and the `irow_call` fix handles it recursively: `ug_row_inst → ug_arg_row → irow_walk →
irow_call` instantiates a polymorphic call nested inside an argument.

## Consequences

- `fn_inferred_row` through a polymorphic call now surfaces the argument's real ops and never the bare
  variable. Verified by `self_hosted_row_polymorphism_advisory_instantiation_rh1a_b`: a caller of
  `twice(fn() => ask())` surfaces `ask` (was `E,ask` pre-fix); a pure argument surfaces nothing; a
  polymorphic call nested in an argument to `compose` surfaces `ask`; a handled forward is removed.
- **Fixpoint-neutral**: the selfhost unit has no `@prow`, so the new `irow_call` branch is never taken
  compiling the compiler — `scripts/rebuild-native.sh` holds byte-for-byte (seed re-blessed). Gates:
  lib 362/0, integration green.
- Genuinely still future (unchanged from ADR-0090): directional row **unification/subsumption** beyond
  forward union. The covered shape remains single-/shared-variable forwarding and its nesting — the
  common `map`/`compose`/`twice` case.

Cross-references: ADR-0090 (row polymorphism — the enforcement instantiation this mirrors and the
follow-ups this closes), ADR-0089 (slice (a) — the advisory walk edited here), `artex-rh1a`.
