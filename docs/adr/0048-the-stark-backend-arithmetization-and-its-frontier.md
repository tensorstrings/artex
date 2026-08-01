---
status: accepted
---

# The STARK backend: arithmetization, soundness, and the recursion/packing frontier

The ZK pillar's existential discharger (ADR-0040) is now backed by a *real* STARK (winterfell,
behind `zkstark`): a refinement → ACX-IR circuit (`acir::circuit_of`) → a succinct zero-knowledge
proof of knowledge of a satisfying witness (`stark::prove_circuit_sat` / `verify_circuit_sat`), with
arbitrary circuits made GF(p)-sound automatically (`acir::to_modular`). This ADR records *how* the
arithmetization works, *why it is sound*, and — honestly — why **STARK recursion** and **multi-row
trace packing** are major separate efforts rather than incremental rungs.

## The arithmetization (selector-gated single row)

A circuit's satisfaction is proved over a trace with **one column per variable** (witness + gadget
aux). The witness sits in **row 0**; the remaining rows are padding. A periodic **selector** column
`[1, 0, …, 0]` gates each constraint to row 0: the transition is `(eval(lhs) − eval(rhs)) · sel`.

Two design facts make this work in winterfell's degree model:
- **One column per variable** ⇒ wire-consistency is automatic (no copy constraints).
- **Distinct nonzero padding** ⇒ a degree-1 residual does not vanish to the zero polynomial on the
  trace domain. (Zero-padding a satisfied linear constraint makes its residual identically zero —
  degree 0 — which fails winterfell's transition-degree check. This was the first wrong attempt.)

A boundary on a padding cell satisfies winterfell's ≥1-assertion rule without revealing the witness;
public outputs add one boundary each (`prove_circuit_sat_public`). The LDE blowup scales to the max
constraint degree.

## Soundness over GF(p)

The STARK is over winterfell's prime field, not the circuit's GF(p). The gap is closed by:
- **Range gadgets** (`range_lt_p`): bit-decomposition with `2^k ≤ p` (the canonical-ZK-bug guard),
  plus a `< p` complement check, pinning each witness to a valid `[0, p)` representative.
- **The flatten pass** (`to_modular`): every node is reduced to a fresh `[0, p)` variable via
  `term == q·p + r`, with `r = term mod p` and **both `r` and `q` range-pinned**. The pin on `q` is
  load-bearing: in a field *every* value `v` equals `(v · p⁻¹) · p`, so an unconstrained quotient
  makes any equality satisfiable — the range pin excludes that cheat. `Sub(a,b)` is computed as
  `a + (p − b)` so nothing ever goes field-negative (which would wrap to a huge element).

So an arbitrary circuit gets correct modular arithmetic — including products that wrap p — for free;
e.g. `x·x ≡ 2 (mod 7)` proves (3 is a root) and the non-residue `x·x ≡ 3` is rejected for every `x`.

## Frontier 1 — multi-row trace packing (large circuits): a routing problem

The single-row encoding makes a **wide** trace (1 row × many columns); the flatten pass multiplies
the column count. For very large circuits a square-ish trace (rows × cols) is far cheaper for FRI.
But packing variables across rows breaks the encoding's core assumption: **winterfell transition
constraints see only adjacent rows**, so a constraint referencing variables now in non-adjacent rows
cannot be expressed directly. Making it work needs a **wiring/copy argument** — a permutation (RAP)
over an auxiliary trace segment (winterfell's `AuxRandElements`) that proves "the value at (r₁,c₁)
equals the value at (r₂,c₂)", i.e. a full plonkish copy-constraint layer. Batch-packing *independent
instances* one-per-row is simpler but re-hits the degree-collapse problem (all rows satisfied ⇒
degree-1 residuals vanish), needing the selector/padding machinery per row. Either way this is a new
arithmetization layer, not a tweak — deferred deliberately.

**First rung — the RAP permutation primitive (artex-dll).** `stark::prove_permutation` /
`verify_permutation` establish the load-bearing mechanism end to end: a custom multi-segment `Trace`
(winterfell's built-in `TraceTable` is single-segment), an auxiliary column `z` built by the prover
from a verifier challenge γ (`AuxRandElements`) with `z₀ = 1` and the grand-product recurrence
`z_{i+1}·(bᵢ+γ) = zᵢ·(aᵢ+γ)`, and the aux boundary `z_last = 1` — which holds iff column `b` is a
permutation (as a multiset) of column `a`. A real STARK proves it; a non-permutation or a different
multiset is rejected. This is the first exercise of the aux-segment / `AuxRandElements` API in the
codebase and the primitive a copy-constraint layer is built from.

**Second rung — the plonkish copy-constraint (wiring) argument (artex-dll).** `stark::prove_copy_constraints`
/ `verify_copy_constraints` lift the permutation primitive to the actual packing mechanism: a grand
product over *(value, position)* tuples with two challenges β, γ — `Π(vᵢ+β·idᵢ+γ) == Π(vᵢ+β·σᵢ+γ)`
for a wiring permutation σ — which holds iff the values agree around every σ-cycle. So putting wired
cells in a common cycle (`wiring_permutation` builds σ from equality groups) proves those cells equal
— exactly how a packed `(row×col)` layout routes every *use* of a variable to its canonical cell.
Tests prove consistent wirings (pairs and a 3-cell cycle) and reject any disagreement.

**Third rung — a packed plonkish prover (artex-dll).** `stark::prove_packed_mul` / `verify_packed_mul`
put the gate and copy constraints together in one STARK (a winterfell RAP): a circuit packed
**one gate per row** with three wire columns `l, r, o`, the main segment enforcing the multiplication
gate `l·r = o`, and the aux segment running the plonk grand product over all `3·n` wire cells with the
wiring permutation σ (so every use of a variable equals its canonical cell — `l·r=o` chained across
gates). The crucial property: the trace is a **constant ~8 columns wide regardless of variable
count** — size grows in *rows*, which FRI handles cheaply — so it does **not** hit the 255-column
wall (a test packs a 13-variable circuit into 8 columns and proves it). A violated gate is rejected.
**Fourth rung — the general acir→packed compiler (artex-dll, frontier 1 closed).**
`stark::prove_packed_circuit` / `verify_packed_circuit` compile an **arbitrary** `acir::Circuit` to
plonkish gates and prove it: every node of every constraint becomes one general arithmetic gate
`q_m·w_l·w_r + q_l·w_l + q_r·w_r + q_o·w_o + q_c = 0` (so Mul/Add/Sub/Const/equality are uniform
gates over three wire slots), with a wiring permutation σ linking every use of a variable to its
canonical cell. Selectors and σ are the public circuit structure (the verifier recompiles them from
the circuit with no witness, and they are bound at every row by boundary assertions); the wire values
are the private witness. The trace is a constant **12 columns wide regardless of variable count** —
size grows in *rows* — so a circuit that overflows the single-row 255-column encoding proves here in
a tall trace. The GF(p) path works end to end: a refinement `x·x ≡ 2 (mod 7)` → `circuit_of_modular`
(the flatten pass, whose quotient/range gadgets become extra *gates*, i.e. rows) → packed gates →
STARK, verified against the public circuit; an unsatisfying witness does not verify.

This **closes Frontier 1**: the packing layer exists and proves arbitrary circuits. Remaining are
optimizations/integration, filed separately: a row threshold to auto-route `prove_circuit_sat` to the
packed path above some width, and replacing the O(gates) selector/σ boundary assertions with a
preprocessed-column commitment (a perf, not correctness, concern).

## Frontier 2 — STARK recursion: an in-circuit verifier

Recursion (a proof that verifies another proof, enabling unbounded aggregation / proof-carrying
data) requires arithmetizing the **STARK verifier itself** as a circuit: FRI query/folding checks,
Merkle authentication paths, and the Fiat–Shamir transcript hash — all as ACX-IR constraints. The
hash gadget alone (a STARK-friendly hash over the field) is a large sub-project, and the FRI verifier
is intricate. This is a months-scale effort and a research surface in its own right; our current
*aggregation* (`aggregate_circuits` — one proof for a conjunction of statements) is the bounded,
non-recursive amortization. Recursion is recorded here as out of scope for the present rung.

### Frontier 2, first rung: the STARK-friendly hash gadget (artex-e2y)

The foundational sub-piece — an algebraic, STARK-friendly hash — now exists in two forms, and
building it surfaced a concrete coupling to **Frontier 1**:

- **A GF(p) circuit form** (`acir::poseidon_*`): a faithful Poseidon-style permutation (power-map
  S-box `x^α` + linear MDS mix + round-constant adds) arithmetized into the ACX-IR — one bound state
  variable per round, so given the inputs every intermediate is forced (no nondeterministic aux), and
  GF(p) semantics come from the flatten pass. Its **verifier relation is tested** (`Circuit::satisfies`
  plus a wrong-intermediate-is-unsatisfiable adversarial test), and it composes — Merkle paths build
  on it. But it **cannot be proven through the single-row `prove_circuit_sat` path**: the flatten
  pass range-pins every variable, so even a toy instance (`p = 5`, `t = 2`) needs ~900 trace columns,
  far past winterfell's 255-column cap. *This is Frontier 1 (multi-row packing) biting directly* — the
  acir hash is one of the first concrete circuits that motivates the copy-constraint/packing layer.
- **A native-field AIR form** (`stark::prove_poseidon` / `verify_poseidon`): the same hash proven the
  canonical way — **one row per round**, `t` columns wide, over winterfell's own prime field, with the
  round constants as periodic columns and the digest pinned by output-row boundary assertions. This
  sidesteps the column wall (rounds live in rows, not columns) and is the on-target field for
  recursion (it hashes native field elements). A real succinct ZK STARK proves knowledge of a hash
  *preimage* reaching a public digest; a tampered digest or wrong round count is rejected.

Scope/honesty: both deliver the *arithmetization and its soundness*, not a hardened instance —
full rounds only (partial rounds, the efficiency optimization, deferred), a placeholder MDS (Cauchy)
and round-constant schedule, and `α` not yet proven coprime to the field order (the permutation /
security property).

**Second rung — Merkle-path verification (artex-4q9).** Built on the native-field hash:
`stark::prove_merkle` / `verify_merkle` is a real STARK proving knowledge of a Merkle authentication
path — a *private* leaf and per-level `(sibling, bit)` — that folds up to a *public* root. The trace
interleaves, per level, one bit-conditional-swap "glue" transition (injecting the sibling and
seeding the next compression) with the `R` Poseidon round transitions, switched by a periodic
selector; the running hash chains level to level and the root is pinned by a single boundary
assertion, so the leaf/siblings/bits stay hidden. This is the second piece of the in-circuit verifier
(a FRI/Fiat–Shamir transcript is authenticated against Merkle commitments). (The acir-circuit Merkle
form, composable but overflowing the single-row trace, waits on packing — filed separately.)

**Third rung — FRI folding (colinearity) verifier (artex-7b3).** `stark::prove_fri` / `verify_fri`
arithmetizes FRI's per-query colinearity check — `2·xᵢ·f₍ᵢ₊₁₎(xᵢ²) = xᵢ·(pᵢ+nᵢ) + αᵢ·(pᵢ−nᵢ)`,
denominators cleared — as a real STARK over the fold chain: one row per layer, columns `p`/`n`
(queried value + ±x sibling) and `x`/`alpha` (position + challenge, carried as trace columns with an
`x²` transition and boundary assertions — *not* full-trace periodic columns, which inflate the
constraint degree, winterfell's periodic-degree trap). A boundary pins the final layer to the public
FRI constant. Tests fold a genuine low-degree polynomial, prove+verify the chain, reject a wrong
final, and show a broken colinearity step fails the predicate. SCOPE/HONESTY: this is the
colinearity *arithmetic*, the FRI-specific primitive — not a standalone-sound FRI verifier. On its
own the siblings `nᵢ` are free (the chain reaches any final); FRI soundness comes from binding each
`(pᵢ, nᵢ)` to the layer's Merkle commitment (the Merkle rung) and deriving `xᵢ`/`αᵢ` from the
transcript hash — those compose *around* this check.

With all three primitives arithmetized (hash, Merkle authentication, FRI folding), the remaining work
for recursion is *integration*: wiring the Fiat–Shamir transcript and assembling them into one
in-circuit STARK verifier — engineering on built pieces rather than a new primitive.

**Integration step — the Fiat–Shamir transcript (artex-9fs).** `stark::Transcript` is a Poseidon
sponge (rate 2, capacity 1) over the native field: absorb commitments/values, squeeze challenges
bound to everything absorbed before them, so a verifier replaying the absorbs derives identical
challenges. `fri_fold_fiat_shamir` wires it into FRI — the folding challenges are now *transcript-
derived* (a prover cannot pick them to suit a forged fold), closing the open gap from the bare FRI
rung; tampering the absorbed data provably changes the challenges.

The transcript derivation is now also proven **in-circuit** (`stark::prove_transcript` /
`verify_transcript`): a real STARK certifies that absorbing public values into a fresh Poseidon
sponge squeezes the public challenge — same glue-selector layout as the Merkle AIR (per rate-chunk,
one "absorb" transition adding the chunk into the rate cells + `R` Poseidon rounds), with the initial
zero state, the absorbed chunks, and the squeeze all pinned by boundary assertions. So an in-circuit
verifier can *recompute* the Fiat–Shamir challenges inside the proof rather than trust them. The
transcript also squeezes a **challenge vector** in-circuit (`prove_transcript_challenges` —
absorb, then repeatedly squeeze+permute), which is exactly the FRI α-schedule (one folding challenge
per layer); a wrong entry in the claimed schedule is rejected.

These compose into a **transcript-certified FRI proof** (`stark::prove_fri_certified` /
`verify_fri_certified`): the FRI folding challenges are squeezed from the sponge over the public
inputs, and *both* that derivation (the transcript proof) and the fold using them (the FRI proof) are
proven, linked by the shared public challenge vector — so the FRI challenges are certified
Fiat–Shamir and cannot be adversarially chosen. A forged (non-sponge) challenge vector is rejected.

**The monolithic in-circuit verifier (artex-9fs / artex-7aw).** The genuine recursion mechanism — a
**single proof that verifies a query internally** — is built: `acir::fri_query_verifier_circuit`
expresses the FRI-query verifier relation as one GF(p) acir circuit (the colinearity chain *plus* an
in-circuit commitment `p₀³ + n₀³ == commitment` binding the private base queried values), and
`stark::prove_fri_query_verifier` proves it through the packed plonkish prover. Because `p₀`/`n₀` are
the *same* acir variables in the colinearity and the commitment, one STARK certifies the query with
the private witnesses wired **internally** — exactly what composition over public values could not do
(it can't bind a proof's private witnesses). The honest query proves and verifies (~5 s); a forged
public commitment does not. This is the mechanism's proof of existence: arbitrary verifier checks,
arithmetized as one acir circuit, prove as a single recursive STARK with private values bound inside.

What remains is *productionization*, not mechanism: a cryptographic (Poseidon) commitment and
multi-level Merkle authentication in place of the algebraic binding — gate-heavy, gated on the packed
prover's preprocessed-column perf work (artex-rxb) — over winterfell's native field, and ultimately a
verifier of arbitrary winterfell proofs (full PCD). Those are the deep frontier; the in-circuit
verifier mechanism itself is demonstrated end to end.

## Consequences

- The ZK pipeline is real and GF(p)-sound end to end for refinement-derived and hand-built circuits,
  with proof aggregation and degree-adaptive proving.
- Two named, well-understood frontiers remain (packing = a copy-constraint layer; recursion = an
  in-circuit verifier). Both are large; neither is faked. They are the next ZK epics when prioritized.
- Recursion's foundational sub-piece — a STARK-friendly hash — has its first rung (artex-e2y): a
  GF(p) circuit form (composable, soundness-tested) and a native-field multi-row AIR that proves a
  hash preimage over a real STARK. Building it confirmed the two frontiers are *coupled*: a hash as
  an acir circuit overflows the single-row trace, so proving acir-form hashes (and other wide
  circuits) at scale waits on the packing layer — the multi-row AIR is the interim native-field route.
