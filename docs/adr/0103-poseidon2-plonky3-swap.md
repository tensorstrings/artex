<!-- fable-5 · 2026-07-28 · context: ADR-0101 Decision 1 deferred Poseidon2/Plonky3 compat to
     artex-3p7v.3 "for when external vectors are worth the import" — resolved: swap executed. -->
---
status: accepted
---

# The permutation is Poseidon2-BabyBear-16 — exactly Plonky3's instance

ADR-0101 widened the sponge but kept classic Poseidon, deferring Poseidon2 because external
constants would have weakened the checked-in-provenance discipline. That concern dissolved on
inspection: **Plonky3's checked-in constants are Grain-generated with the same LFSR our
generator already ports** (field=1, sbox=0, n=31, t=16, R_F=8, R_P=13 — even the same stream
prefix as our ADR-0101 instance, partitioned differently), so the swap keeps full offline
provenance *and* gains cross-implementation vectors. Executed as `artex-3p7v.3`.

## The instance

`default_babybear_poseidon2_16` (Plonky3 `baby-bear/src/poseidon2.rs`): t=16, S-box x⁷,
R_F=8 (4+4 external), R_P=13 (internal); initial external linear layer; M_E = circ(2·M4, M4,
M4, M4) with the fast M4 = [[2,3,1,1],[1,2,3,1],[1,1,2,3],[3,1,1,2]] (block-apply + column
sums — NOT the Horizen [[5,7,1,3],…] M4, which the KAT rejects); M_I = J + Diag(V) with the
optimized diagonal V = [-2, 1, 2, 1/2, 3, 4, -1/2, -3, -4, 1/2⁸, 1/4, 1/8, 1/2²⁷, -1/2⁸,
-1/16, -1/2²⁷]. Internal rounds cost 1 S-box + ~2t ops vs the classic t² MDS — the
permutation is ~5× cheaper.

## Provenance (all in `scripts/gen-poseidon-params.py`, self-checked on every run)

1. round numbers re-derived from the Poseidon paper's bounds, asserted == (8, 13);
2. the 141 round constants **regenerate from the Grain LFSR** in Plonky3's draw order
   (4×16 external-initial, 13 internal, 4×16 external-final) and are asserted equal to the
   constants checked into Plonky3;
3. the optimized diagonal is embedded (its derivation is upstream's vectorization search,
   published + minpoly-checked there) and sealed by check 4;
4. **the external KAT**: the permutation is asserted against Plonky3's own width-16 test
   vector — and the same KAT is pinned in-language in `tests/poseidon_tests.ax`, the stack's
   first cross-implementation vector.

## What did NOT change

The ADR-0101 digest layer, verbatim — rate 8 / capacity 8, 8-element digests, `dg_of` leaf
lift, truncated-perm `ps_compress`, 10*-padded `poseidon_hash`, the frame-tagged duplex
transcript. That layer was designed permutation-agnostic precisely so this swap would touch
only `poseidon.ax`'s constants + structure and the hash-derived pins (poseidon / transcript /
merkle / mtrace test vectors + the fri_prover comment note) — which is exactly what happened;
fri/stark/cstark/acir code and tests are untouched.
