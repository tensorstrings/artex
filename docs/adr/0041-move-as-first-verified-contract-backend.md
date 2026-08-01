---
status: accepted
---

# Move (Aptos/Sui) as the first verified smart-contract backend

If Artex targets verified smart contracts (the `yiu-2` spike), the **first backend is Move**
(Aptos/Sui). It has the smallest semantic gap to Artex's pillars and a *deployed* verifier (the
Move Prover) to lean on, so the early work is a feature *correspondence*, not a verifier built from
scratch. This ADR records the decision, the pillar→contract feature map, the Grade⇄resource
correspondence, and a contract sketch — it is a **design direction**, not an implemented backend.

## Context

Verified contracts are a top industry need (Certora, the Move Prover, Cairo). Artex's pillars line
up unusually well, each against a *different* canonical bug class (`yiu-2`):

- **linear/affine Grades** (ADR-0002) ≈ Move **resource types** (no implicit copy/drop) — assets
  that can't be duplicated or dropped;
- the **Effect row** (ADR-0008) makes external calls / storage / gas *visible in the signature* —
  reentrancy becomes a typed, lintable property, not an invisible control-flow trap;
- the **Verification** pillar (ADR-0001/0039) hits the same Boogie/Z3-class SMT substrate as the
  Move Prover / Certora — invariants proved at compile time;
- **ocap Capabilities** (ADR-0009) replace ambient `msg.sender` authority.

The spike surveyed the targets; this ADR makes the choice and pins the mapping.

## Decision

**Target Move first**, then Cairo, then Wasm/CosmWasm, with EVM last.

| target | fit | friction | verdict |
|---|---|---|---|
| **Move** (Aptos/Sui) | resource types ≈ linear Grades; Move Prover already does spec verification; bytecode + a deployed verifier | a real Artex→Move bytecode lowering must be built | **first** — smallest gap, reuses a verifier |
| **Cairo** (Starknet) | STARK-provable; Sierra is already linearly typed; provability synergy with the proof stack | a different proof model (STARK) to integrate | second |
| **Wasm/CosmWasm** | broad ecosystem; the actor model designs reentrancy away (matches the effect-row story) | no resource types; more semantics to supply | third (breadth) |
| **EVM** (Solidity/Yul) | biggest ecosystem | the hardest target — reentrancy/gas are the canonical pain, no resources | last |

## The feature map — each pillar eliminates a bug class

| Artex pillar | Move / contract concern | bug class eliminated |
|---|---|---|
| `lin`/`aff` **Grade** | resource ability (`key`/`store`, no `copy`/`drop`) | double-spend, asset duplication / accidental loss |
| **Effect row** Operation | `external_call` / `storage` / `gas` on the signature | **reentrancy** (a call is visible + ordered), unmetered work |
| **Verification** (`where` → VC IR, ADR-0039) | Move-Prover / Certora `spec { aborts_if / ensures }` | overflow, broken invariants, access-control gaps |
| ocap **Capability** (sealed, graded) | authority to act (a held `&Coin`/witness) | ambient-`msg.sender` confusion, missing-auth-check |
| determinism | on-chain re-execution agrees | consensus divergence |

**The killer feature:** contract *and* spec collapse into **one artifact**. Properties Certora and
the Move Prover *re-derive* from an external spec are carried in Artex's own types — the grade *is*
the resource discipline, the `where` *is* the proved invariant, the effect row *is* the reentrancy
surface.

## The Grade ⇄ resource correspondence (the core mapping)

Move's resource model and Artex's multiplicity Grades (ADR-0002, the continuation/usage semiring)
are near-isomorphic:

| Move ability | Artex Grade | meaning |
|---|---|---|
| (none) — a bare resource | `lin` (use exactly once) | must be consumed exactly once; no copy, no drop |
| `drop` | `aff` (at most once) | may be discarded |
| `copy` | (unrestricted / `gr[*]`) | may be duplicated |
| `store`/`key` | (orthogonal) | persistence/addressability — an effect/capability concern, not a usage grade |

So a Move resource `struct Coin { value: u64 }` (no abilities) is an Artex value of a `lin`-graded
type: the type system already *forbids* dropping or duplicating it — "no double-spend" is a grade
theorem, not a runtime check. `aff` recovers Move's `drop`; the unrestricted grade recovers `copy`.

## A contract sketch (illustrative Artex surface — not yet compilable)

```
// an escrow: a `lin` Coin can't be copied or dropped — only moved exactly once.
struct Coin { lin value: i64 where 0 <= value }

effect Ledger { deposit(addr: Addr, c: Coin), withdraw(addr: Addr) -> Coin }

// `release` consumes the held coin and the seller's capability; the row shows it touches the
// Ledger and performs no external call (no reentrancy surface). The refinement is the invariant
// the Move Prover would otherwise re-derive.
fn release(esc: lin Escrow, auth: Capability[Seller]) -> Coin <Ledger>
    where amount(result) == esc.amount
{
    let c = withdraw(esc.buyer)        // the coin moves out (lin: exactly once)
    c                                   // returned to the seller; esc is consumed (no drop)
}
```

The `lin` on `Coin`/`Escrow` is the no-double-spend resource discipline; `Capability[Seller]` is the
sealed authority (no ambient `msg.sender`); `<Ledger>` is the effect row (no external-call label ⇒
reentrancy-free by typing); the `where` is the conservation invariant, discharged via the VC IR
(ADR-0039) — and exportable as a Move Prover `spec`.

## Consequences & honest limits

- **A direction, not a backend.** There is **no** Artex→Move lowering, **no** gas model, and the
  JIT is almost certainly inadmissible on-chain (determinism) — on-chain code is AOT, a separate
  target from the gradient's JIT pole. The contract sketch is illustrative; parts of its surface
  (effect rows, sealed capabilities, `struct` with graded fields) are not all parseable today.
- **The verification bridge is the leverage.** The cheapest first real step is exporting an Artex
  refinement (already a VC IR, ADR-0039) as a Move Prover / Certora spec — reusing a deployed
  verifier rather than building one. That, plus the Grade⇄resource correspondence, is where a
  prototype should start.
- **SMT instability** (ADR-0001) is deployment-blocking and must be hardened first.
- The full reasoning, target survey, and risk list are in `docs/research/yiu-2-smart-contracts.md`.

## Follow-ups

- Spike: formalize the Grade ⇄ Move resource-ability correspondence (a typed mapping table + the
  soundness argument).
- Spike: export an Artex `where`-refinement (VC IR) as a Move Prover `spec`/Certora CVL property.
- Spike: reentrancy-freedom as a typed property of the effect row (no `external_call` label).
- Prototype: an Artex→Move sketch for the escrow above (surface → Move source, by hand first).
