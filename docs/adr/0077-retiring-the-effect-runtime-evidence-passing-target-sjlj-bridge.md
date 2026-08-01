---
status: proposed
---

# Retiring the effect runtime: evidence-passing is the target, `llvm.eh.sjlj` is the bridge

**Status: Proposed** — the strategy decision `artex-puxf` flagged as needed before the effect-runtime
port (`artex-pck4` / puxf.5). Part of the substrate endgame (ADR-0068: no Rust, no C). Coordinates
with ADR-0006 (generalized evidence-passing is the ONE canonical effect semantics), ADR-0045 (the
effect runtime semantics + the multi-shot cliff), and ADR-0002/0008 (continuation multiplicity as a
grade).

## The residue to retire

`selfhost/runtime.c` layer 3 — the last genuinely *algorithmic* C in the floor (str/floats/IO are
shims; this is a control-flow mechanism). It is a **replay-based multi-shot** effect runtime built on
`setjmp`/`longjmp`:

- `g_eff[256]` — a global stack of `EffPrompt`s (kind, op→clause-fn table, `jmp_buf`, trace, counter).
- A `perform` at the *frontier* `longjmp`s back to `eff_run`, which calls the prompt's clause; inside
  the clause, `resume(v)` = `eff_run(p, trace ++ [v])` — a **fresh run of the body one step deeper**,
  replaying the settled-choice prefix. No stack copying — control is recovered by `longjmp` and the
  body is *re-executed*.
- `try` is the simpler ABORT path: `perform` runs the clause and `longjmp`s its value to the installer,
  discarding the body remainder.

So the C floor owns: `setjmp`/`longjmp` (control capture) + the `g_eff` prompt state + the replay
loop. That is what must leave C.

## The options

**(a) `llvm.eh.sjlj` intrinsics — a direct port.** LLVM exposes `@llvm.eh.sjlj.setjmp` /
`@llvm.eh.sjlj.longjmp`. `llvm.ax` emits these instead of calling libc `setjmp`/`longjmp`; the
`g_eff` prompt array becomes Artex data in `rt.ax` (a list of prompt records over the systems layer);
the replay loop is transliterated to Artex. **Same mechanism, no C.**

- *Pros:* smallest semantic delta — the proven replay model is preserved byte-for-byte in behavior;
  incremental; keeps the fixpoint reachable one step at a time.
- *Cons:* `llvm.eh.sjlj` is platform-sensitive and coupled to LLVM's EH machinery (fragile across
  targets, awkward for the wasm floor); it *keeps a runtime effect machinery* — the opposite of the
  compile-away thesis; the `jmp_buf`-in-Artex-data plumbing is unpleasant.

**(b) Evidence-passing / CPS — compile the effects AWAY (ADR-0006).** ADR-0006 already committed to
**generalized evidence-passing (Koka, Xie & Leijen ICFP 2021)** as the *one canonical* effect
semantics, with Effekt-style capability-passing specialization as a grade-selected optimization. Under
it, a handler is passed as an **evidence value**; `perform` is a call through evidence at a static
offset; tail-resumptive clauses run in place. There is **no runtime prompt stack and no `longjmp`** —
the effect machinery is gone, translated to plain lambda calculus.

- *Pros:* the *principled endgame* — effects genuinely compile away, so layer 3 of the C floor
  **ceases to exist** rather than moving to Artex; aligns with the thesis ("effects intended to
  COMPILE AWAY, not a runtime monad"), with ADR-0006's already-decided semantics, and with the
  no-runtime substrate goal; target-agnostic (no EH intrinsics).
- *Cons:* a large `llvm.ax` change (an evidence-passing lowering / partial CPS); and it hits the
  **multi-shot cliff** (below) — the one place evidence-passing needs help.

## The multi-shot cliff (why this isn't a clean either/or)

ADR-0045/0002: **one-shot / affine** resumptions (grade `0..1`, the common case) compile away cleanly
under evidence-passing — tail-resumptive, in-place, no capture. **Multi-shot** (`gr[*]`, ω — PPL,
backtracking) needs a first-class, re-enterable resumption, which evidence-passing does *not* give for
free; Koka pays for it with stack-segment copying, and Artex's current runtime pays for it with the
**replay** model. So:

- The **one-shot / abort** fragment (which is *almost all* real code, and all of `try`) is exactly
  what evidence-passing eliminates — no C, no runtime.
- The **multi-shot replay** fragment is the residue that genuinely needs a control mechanism, and is
  gated on the first-class-resumption reification rung (ADR-0045) regardless of the lowering.

## Decision

**Target: evidence-passing (b).** It is the only option consistent with ADR-0006 and the compile-away
substrate endgame; it makes layer 3 *vanish* for the common case rather than porting it. Sequence it
by the **continuation-multiplicity grade** (ADR-0002/0008), which the checker already tracks:

1. **One-shot / affine + `try`/abort first.** Lower grade-`≤1` operations and all `try` handlers via
   evidence-passing in `llvm.ax` — no prompt stack, no `longjmp`. This deletes the *majority* of layer
   3's traffic and needs no new runtime. Grade-`ω` operations keep hitting the existing path meanwhile.
2. **Multi-shot via reified resumptions (ADR-0045), not `longjmp`.** When first-class storable
   resumptions land, multi-shot lowers to an explicit reified continuation (the replay trace becomes a
   first-class value), still with no C. Until then, multi-shot is the *only* thing that may keep a
   native control mechanism.

**Bridge (optional, only if step 1 is deferred): `llvm.eh.sjlj` (a).** If the evidence-passing
lowering is not ready but retiring the C *is* wanted sooner, move the *existing* replay runtime off
libc `setjmp`/`longjmp` onto `@llvm.eh.sjlj.*` with `g_eff` in `rt.ax`. This is a same-behavior interim
that gets C out without waiting for the full lowering — explicitly transitional, to be deleted when
step 1 subsumes it. **Do not build the bridge if step 1 can be done directly** — it is throwaway.

## Consequences

- `artex-pck4` (puxf.5) proceeds as: implement evidence-passing for grade-`≤1` + `try` in `llvm.ax`
  (deleting that traffic's C), and gate multi-shot on ADR-0045. Only take the sjlj bridge if step 1
  slips and C-removal is independently urgent.
- Confirms ADR-0006 as the effect lowering of record and ties the substrate endgame to it: "effects
  compile away" is not just an ergonomics claim, it is *why the effect C floor can be deleted*.
- Honest floor: `extern` libc for str/floats/IO remains (ADR-0068 — linking, not source); the effect
  runtime is the one algorithmic piece, and this is how it leaves.
- **Risk / non-goal:** the evidence-passing lowering is a substantial `llvm.ax` change and is *not*
  attempted here — this ADR only fixes the direction so the port isn't blocked on the sjlj-vs-CPS
  question. If evidence-passing proves infeasible in `llvm.ax` within reason, the sjlj bridge is the
  documented fallback that still gets C out.
