<!-- fable-5 · 2026-07-28 · context: cstark.ax (ADR-0099 step 4's native prover) shipped as
     knowledge-soundness only — openings exposed real witness values. artex-3p7v.9 closes that. -->
---
status: accepted
---

# Hiding for the circuit STARK: query-scaled random rows + a blinding column

`cs_prove` openings used to reveal actual witness values (row 0 of every column at the queried
points fully determined the degree-1 column polynomials). This ADR adds the standard blinding
mechanics, seed-driven and deterministic:

- **Query-scaled trace height.** n = next-pow-2(nq + 1) rows: witness in row 0, rows 1..n−1
  drawn from a prover-secret seed (a counter-keyed PRF over the sponge, `cs_rnd`). The nq row
  openings then leave every column polynomial — hence every witness value T_j(1) —
  information-theoretically undetermined: for any hypothetical witness there are consistent
  completions. The FRI degree bound scales with it: D = next-pow-2(max dᵢ · (n−1)).
- **The blinding column R.** One extra committed column of D seed-random values (full degree,
  it rides `mt_ldes` like any column), weighted by one extra transcript challenge γ:
  G' = G + γ·R. Every FRI-side evaluation of G' (fold-layer openings) carries R's uniform
  contribution, so the FRI walk leaks nothing about the constraint quotients. R is committed
  under the trace root *before* γ is squeezed — Fiat-Shamir prevents choosing R to cancel a
  high-degree cheat, and R is always genuinely low-degree (it is interpolated from D points by
  construction). Soundness is untouched.
- **Leaf salting for free.** R gives every row-hash leaf fresh entropy, so sibling digests in
  Merkle paths do not expose value-guessing surfaces.

The prover API takes a `seed` (`cs_prove`/`ac_prove`); same seed → identical proof (pinnable
tests), fresh seed → fresh commitment. The verifier derives n and D from public data (nq, the
constraint degrees) and reads R as the opened row's last slot — proofs carry nothing extra but
the wider rows.

**Scope, honestly:** these are the standard blinding mechanics (ethSTARK-style), asserted by
behavioral tests (distinct seeds → distinct commitments/openings, both verifying; determinism
per seed). No formal zero-knowledge simulator argument is claimed; writing one down is future
work if the stack ever needs certified ZK rather than hiding-grade randomization.
