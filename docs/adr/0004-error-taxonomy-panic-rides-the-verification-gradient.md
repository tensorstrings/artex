---
status: accepted
---

# Error taxonomy: Failure / Panic / Interruption — and panic-freedom rides the verification gradient

Artex has three distinct error-ish kinds, deliberately kept apart:

- **Failure** — *recoverable*; a multiplicity-`0` effect **in** the effect row (tracked, catchable). The row filtered to multiplicity 0 is a function's error surface (ADR-0003).
- **Panic** — *unrecoverable* abort (named after Rust `panic!`); **not** in the row, **not** a separate grade.
- **Interruption** — structured-concurrency cancellation; not an error; its own resource-safe pathway.

Crucially, **`Panic` is not given a dedicated "may-panic" tracking mechanism. Freedom from partial-operation panics is delivered by the verification gradient itself.**

## Context

ZIO/Effect-TS split recoverable failures from unrecoverable "defects"/`Die` from interruptions — a sound taxonomy. But "defect" collides with Artex's **Defect** (coherence-ε), and, more importantly, in those systems an unrecoverable panic is a flat *untracked* escape hatch with no path to a static guarantee — which sits badly with Artex's verify-everything ambition.

## Decision and rationale

- **Name `Panic`** (not `Fault`/`Defect`): the Rust idiom (one of Artex's four odes), unambiguous, frees `Defect` for the coherence quantity.
- **Panic is out of the effect row.** A panic is not an algebraic effect — handlers do not catch it; that is what "unrecoverable" means. Putting it in the row would either pollute nearly every signature (almost any code can panic) or make the error surface lie.
- **No separate "may-panic" grade.** The panic sources that matter at the language level — array bounds, integer overflow, division by zero, empty-option unwrap, non-exhaustive match — are *exactly* what the L1 refinement layer discharges (`arr[i]` is panic-free iff `i < len(arr)` is dischargeable). So **panic-freedom is a consequence of climbing the verification gradient, not a fourth tracking axis.** Unverified code may panic (the cheap, dynamic end); a refinement-verified region is provably free of partial-operation panics. "Can this panic?" gets the same answer shape as everything else in Artex: *it depends how far up the gradient you are.* This is strictly more coherent than Rust/ZIO, where panics have no route to a guarantee.

## Consequences

- The gradient covers panics through the **verification pillar**, not the effect row — one fewer mechanism, and the verify-everything ambition is preserved (the guarantee is available, opt-in).
- **Honest scope limit:** this covers *language-level partial-operation* panics only. **Resource-exhaustion** (OOM, stack overflow) and an **explicit `panic!()`/assertion** remain genuine untracked aborts — the former is arguably a future *cost/resource* grade, the latter is the programmer deliberately opting out. Artex makes no static panic-freedom promise for those.
- Tooling should still surface "this region is proven panic-free (for tracked sources)" as a verification outcome, analogous to the multiplicity-0 error-surface view (ADR-0003).
- `Interruption` semantics (cancellation, resource-safe unwinding, interaction with multi-shot resumptions) are deferred to the concurrency/handler-soundness work. See `memory/artex-effects.md`.
