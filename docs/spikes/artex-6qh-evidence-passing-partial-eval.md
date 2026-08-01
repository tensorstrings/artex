# Spike artex-6qh — does partial-evaluating evidence-passing recover Effekt's wins?

**Result: ADR-0006's bet HOLDS, under tightened side-conditions.** One canonical
semantics (Koka generalized **evidence-passing**) + partial evaluation recovers Effekt's
capability-passing speedups. A second iterated-CPS translation (ADR-0006 "option c") is
**not** needed for the specialization path. Confidence ≈ 0.8.

## The numbers, demystified

Effekt's headline **150×–409×** (Schuster et al., ICFP 2020) are **against Koka**, not
hand-written code — and the paper's own table decomposes each into an *unstaged* (λCap)
vs *fully-staged* (λλCap) figure. The gap is **search + specialization**, not an
architectural moat. Three wins, all recoverable as PE of the evidence form when the row
is static:

1. **No handler search** ← canonical evidence vectors give a **constant-offset** `w[0]`
   lookup (Koka default) — Effekt's "capabilities-as-arguments" by another route.
2. **Inline the op / devirtualize** ← bind-inlining + join-point sharing; GHC over the
   evidence library (`Ev.Eff`) optimizes effects away and runs **4× faster than Koka**.
3. **Tail-resumptive in-place eval** ← no yield, no continuation capture, no resumption
   alloc; turning it off makes Koka 10× slower. The single biggest lever.

## The decisive evidence

Effekt's *own* paper (ICFP 2020, p.19): against Chez Scheme they see **no speedup of
unstaged λCap over staged λλCap because "after optimization, the code is indeed the
same."** The team that built capability-passing showed a generic optimizer recovers their
staging — exactly ADR-0006's claim. Reinforced from the other side by Karachalias et al.
(OOPSLA 2021): a **PE-only** Eff→OCaml compiler that *outperforms* capability-passing and
in cases closes the gap to hand-written.

## The one provable residual (and why it doesn't break the bet)

- **Per-bind `is_yielding` check** — the monadic/evidence form keeps a single branch per
  effectful bind that iterated-CPS hard-codes away. **Real, but tiny**: one
  well-predicted conditional, not an alloc/indirection/stack-search. Doesn't scale with
  nesting. Not worth a second translation.
- **General (non-tail / multi-shot) resumptions** cost the monad O(continuation points)
  to reify + a per-call resumption alloc — worst case ~5× vs native stacks (`mstate`).
  But this sits **outside** the specialization side-conditions, and PE over a static
  handler shrinks it by inlining bind points. A bounded constant factor, not 150×.
- **Non-residual debunked:** multi-prompt does **not** force a runtime stack search.
  Static evidence gives depth-independent `w[0]`; Koka's evidence form is **1.5× faster
  than Multicore OCaml's native segmented stacks** and stays flat across 10 nested
  handlers, where OCaml slows per handler.

## Action for ADR-0006

**Tighten the specialize-side-condition** from "multiplicity ≤ 1" to **"tail-resumptive
(multiplicity ≤ 1 ∧ resumption in tail position)."** A multiplicity-1-but-non-tail op
still pays the ~5× monadic-capture residual; route it to the *unspecialized evidence
path*, **not** to a second translation. The three side-conditions then read:
(1) effect row statically known at the perform site, (2) operation tail-resumptive,
(3) capabilities second-class / lexically scoped (PLDI 2022 shows static scoping lets you
drop the multi-prompt label machinery entirely).

Benchmark-later half of the spike (real numbers) remains blocked on the compiler.

## Key sources

- Xie & Leijen, *Generalized Evidence Passing for Effect Handlers*, ICFP 2021 — https://xnning.github.io/papers/multip.pdf
- Schuster, Brachthäuser & Ostermann, *Compiling Effect Handlers in Capability-Passing Style*, ICFP 2020 — https://ps.informatik.uni-tuebingen.de/publications/schuster20capability.pdf
- Karachalias, Koprivec, Pretnar & Schrijvers, *Efficient Compilation of Algebraic Effect Handlers*, OOPSLA 2021 — https://doi.org/10.1145/3485479
- Schuster, Brachthäuser, Müller & Ostermann, *A Typed CPS Translation for Lexical Effect Handlers*, PLDI 2022 — https://se.cs.uni-tuebingen.de/publications/schuster22typed.pdf
- Xie & Leijen, *Effect Handlers in Haskell, Evidently*, Haskell Symp. 2020 — https://doi.org/10.1145/3406088.3409022
