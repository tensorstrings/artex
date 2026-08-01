# Spike artex-boc — lowering fairness/liveness/divergence from the doubly-labelled L3 IR

**Result: soundly lowerable to BOTH mCRL2 and TLA+, but only under four IR invariants artex-0sk did not record — and the backends provably cannot agree in general.** The safety core (artex-0sk: KTS/L²TS + DNV embedding + Bunte–Willemse) is de-risked; this is the liveness axis. Biggest risk is **divergence-sensitivity** (a *meaning* choice with opposite native defaults on the two backends) — **ADR-worthy.**

## What the IR must record (the four invariants)

1. **Divergence-sensitivity flag** `{ DivBlind | DivSensitive | DivPreserving }`, pinned per obligation and **used to configure both backends identically**. Default **`DivSensitive`** — it is the *exact* equivalence the DNV embedding preserves (CTL*₋ₓ ≡ divergence-sensitive branching bisimulation, DNV 1990). **Auto-promote to `DivPreserving`** (van Glabbeek–Luttik–Trčka 2009 — the coarsest *congruence*) at any parallel-composition / module boundary, because divergence-sensitive branching bisim is *not* a congruence. If unpinned, every τ-loop is a latent split-verdict liveness bug.
2. **Fairness attaches to a named, τ-free, *visible* subaction** (never the raw transition relation, never a state predicate), carrying a first-class **blocking-action set `B`** (Spronck–Luttik–Willemse, CONCUR 2024). This is what lets it lower identically to an mCRL2 action-modality and a TLA+ `WF_v`/`SF_v` subaction.
3. **X-free invariant** — the property logic admits no next-time operator in a *projecting* obligation. The whole linear-projection argument depends on it (X causes exponential blowup in the DNV map and is meaningless under TLA+ stuttering-invariance). An X-flavoured operator is *fenced* `mCRL2-only / non-projecting`, set via a per-formula `Projecting: bool`.
4. **L²TS-consistency** (enforced by a validation pass): a non-`τ` action must change a state-label; `τ` must not. Violation *structurally* produces the `WF(x'=x)` pathology. Cheap repair: mint a witness state-label.

## The lowering

- **→ mCRL2:** erase state-labels; fairness becomes nested-fixpoint μ-calculus. Use the **machine-checked CONCUR-2024 templates**: weak fairness / justness are **linear** in the action set; **strong fairness is EXPONENTIAL** in the action count (their Thm 28) — and mCRL2 quantifies over data not actions, so the `⋀_{a∈Act}` is written out at lowering time.
- **→ TLA+:** `Spec ≜ Init ∧ □[Next]_v ∧ L`; fairness as `WF_v(A)`/`SF_v(A)` over `⟨A⟩_v ≜ A ∧ (v'≠v)` for the **named subaction `A`** and real program variables `v` — *not* the embedded relation with its inserted `⟨a,t⟩` stutter nodes. Keep `L` machine-closed (`A ⇒ Next`). The `⟨A⟩_v` angle-bracket form is exactly what excludes the inserted stutter steps, foreclosing the `WF(x'=x)` vacuity.

## Can the backends agree? Provably not in general

Agreement holds **iff all four invariants hold**. The genuine, named divergences:
- **Next-time / step-counting** → mCRL2-only (TLA+ is stuttering-invariant).
- **Strong fairness at scale** → exponential μ-calculus in mCRL2, but cheap `SF_v(A)` per-action in TLA+ — the one case where **TLA+ is the more practical backend** for the assumption.
- **Deadlock-vs-livelock across composition** → needs `DivPreserving` to make mCRL2 agree.
- **State-predicate liveness with no action witness** → TLA+-native unless a witness label is minted.

The recipe's job is to make each boundary *explicit* (a flag, a fence, a promotion), never silent.

## Recommendations

- **ADR (keystone):** divergence policy — default `DivSensitive`, auto-promote `DivPreserving` at composition boundaries, **both backends configured from the one flag.**
- **ADR:** the IR property logic is X-free; X-operators are `mCRL2-only / non-projecting`.
- **Impl discipline (no ADR):** fairness-lowering lint + `WF(x'=x)` regression test; L²TS-consistency validation pass with witness-label repair.
- **Tooling risk (record, not ADR):** symbolic TLA+ liveness (Apalache/Quint) is *experimental* (liveness-to-safety only); route liveness to **TLC** by default.

## Key sources

- De Nicola & Vaandrager, *Action versus State based Logics* (LNCS 469, 1990) / *Three Logics for Branching Bisimulation* (JACM 1995).
- Spronck, Luttik & Willemse, *Progress, Justness and Fairness in Modal μ-Calculus Formulae*, CONCUR 2024 (arXiv:2407.08060) — the machine-checked fairness templates; SFA-exponential result.
- van Glabbeek, Luttik & Trčka, *CTL with Deadlock Detection*, LMCS 2009 (arXiv:0912.2109) — divergence-sensitive ≠ congruence; explicit-divergence = coarsest congruence.
- van Glabbeek & Höfner, *Progress, Justness, and Fairness*, ACM CSUR 2019.
- Lamport, *Safety, Liveness, and Fairness* — `WF_v`/`SF_v`, `⟨A⟩_v`, machine closure.
- Konnov, Kukovec & Tran, *TLA+ Model Checking Made Symbolic* (Apalache), OOPSLA 2019 — the experimental-liveness caveat.
