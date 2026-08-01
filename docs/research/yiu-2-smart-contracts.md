# Artex as a Verified Smart-Contract Language (artex-yiu.2)

> Research/design spike. No compiler code; output is this note. Vocabulary follows
> `CONTEXT.md` (Grade, Quantale, Effect/Operation/Effect row, Capability,
> Object-capability discipline, Verification, Failure/Panic). Surface follows ADR-0007/0008/0009.

## 1. Recommendation (TL;DR)

Smart contracts are the single application domain where **all four Artex pillars are
simultaneously load-bearing** — and where each one maps onto a real, named, money-losing bug
class rather than a research aesthetic. That alignment is unusually tight, so this is a
*genuinely* good fit, not a forced one. But it is a fit on paper: Artex today AOT-compiles a
scalar core to LLVM and has no chain target, no gas model, and an external (Lean) proof tier
that is specified, not built. The honest framing is "Artex's design is shaped like the thing
the verified-contract industry keeps trying to bolt on after the fact."

**The killer feature: verified-by-construction contracts in one language, not a contract +
a separate spec tool.** Today the state of the art is *two artifacts* — a contract (Solidity,
Move, Cairo) **plus** a spec checked by an external prover (Certora CVL, the Move Prover, Sui
Prover). Artex collapses this: the **linear/affine Grade** makes assets non-duplicable *in the
type system* (no double-spend, by construction), the **Effect row** makes every external call,
storage write, and gas draw *visible in the signature* (so reentrancy is a typed event, not an
invisible control-flow trap), **L1 refinements** discharge overflow/access-control/bounds
obligations at compile time against the same SMT substrate the Move Prover uses, and **ocap
Capabilities** replace ambient `msg.sender` authority with sealed, graded, unforgeable handles.
The properties Certora/Move-Prover *re-derive* about a contract are properties an Artex contract
*carries in its type*.

**First targets, in order:**

1. **Move (Aptos/Sui) — closest semantic twin and the validation target.** Move resources
   (`no copy`, `no drop`) *are* Artex `lin` Grades; the Move Prover's `aborts_if`/`ensures`
   *are* Artex L1 refinements on the same Boogie/Z3-class SMT backend. Compiling Artex → Move
   bytecode (or its analogue) lets us reuse a working on-chain verifier and bytecode-verifier
   instead of inventing one. **Recommend as the prototype backend.**
2. **Cairo/Starknet — the provability synergy play.** Sierra is *already a linear-typed IR
   that guarantees every execution is provable*. Artex's grades and its "all failures are
   recoverable Failures, not Panics" discipline are philosophically identical to Sierra's
   "graceful failure, no unprovable `assert`." Strong second target; longer runway.
3. **EVM — the prize and the swamp.** Biggest ecosystem, hardest target. Pursue only after a
   Move or Wasm backend proves the toolchain. Reentrancy/gas are exactly Artex's effect-row
   pitch, but Yul/EVM has no native linearity and a hostile gas/storage model.
4. **Wasm chains (CosmWasm / ink!) — the pragmatic escape hatch.** A Wasm backend reaches
   CosmWasm and Polkadot at once and dodges per-chain IR politics. CosmWasm's actor/message
   model *already* prevents reentrancy structurally, which validates the effect-row framing.

## 2. Feature-mapping table

| Artex pillar | Mechanism | Contract concern it addresses | Bug class eliminated / contained |
|---|---|---|---|
| **Grade (linear `lin` / affine `aff`)** | A value graded `lin` must be used exactly once — cannot be copied or silently dropped (ADR-0002/0007). | Assets / balances / tokens as resources. | **Double-spend & asset duplication.** A `lin Coin` cannot be copied (no mint-by-copy) nor dropped (no value vanishing) — exactly Move's resource guarantee, as a Grade. |
| **Grade (`ghost`)** | Compile-time-only authority, erased at runtime (ADR-0009). | Static least-privilege; zero-cost permission checks. | **Privilege creep** — ambient capability that should never have existed at runtime. |
| **Effect row** | Every Operation a fn needs rides one row in its signature; `external_call`, `storage_write`, `gas_draw` are Operations (ADR-0003/0008). | Gas, storage, external calls, reentrancy made syntactically visible. | **Reentrancy** (an `external_call` Operation appearing before a `storage_write` is *visible* and refinable/lintable — checks-effects-interactions becomes a typed property, not a convention). **Unmetered gas / unexpected state I/O.** |
| **Effect row, multiplicity-0 filter** | The row filtered to mult-`0` is the function's error surface; recoverable **Failure** vs unrecoverable **Panic** (ADR-0004). | Distinguishing graceful revert from a real abort. | **Silent/unhandled revert paths** — the error surface is part of the type, like Cairo Sierra's "TRUE/FALSE, never unprovable-fail." |
| **Verification (L1 refinement)** | `where` predicates discharged by SMT at compile time; deep obligations Promote to Lean (ADR-0001). | Compile-time proof of arithmetic, bounds, access-control invariants. | **Integer overflow/underflow, out-of-bounds, broken invariants** (e.g. `total_supply == sum(balances)`) — the Certora/Move-Prover `invariant`/`aborts_if`, but in-language and checked on every build. |
| **Object-capability discipline** | Authority flows only through sealed, graded **Capability** values; no ambient performing (ADR-0009). | Access control via possession, not identity. | **Access-control bugs** — the entire `onlyOwner`/`msg.sender`-forgery/`tx.origin` class. You cannot call what you weren't *handed* a capability to call. |
| **Determinism (decidable Core)** | Core is decidable; no ambient nondeterminism; effects are the only impurity and they are tracked. | Consensus-safe, replayable execution; provable execution (Cairo). | **Nondeterminism / consensus divergence**, and the unprovable-execution problem Sierra solves with safe-CASM. |

The four canonical contract bug classes — **reentrancy, double-spend, access-control,
overflow** — each fall to a *different* pillar, which is why the fit is notable: it is not one
feature doing all the work, it is the whole language shaped like the problem.

## 3. Target survey

### Move (Aptos / Sui) — recommended first backend
**Fit (very high).** Move's headline feature, **resource types with abilities** (`copy`,
`drop`, `store`, `key`), is a near-isomorphism with Artex Grades: a resource = a `lin` value;
"lacks `copy`" = not `gr[ω]`-duplicable; "lacks `drop`" = must-be-consumed (linear, not affine).
Move enforces this twice — compiler *and* an on-chain **bytecode verifier** — which is precisely
the dynamic↔typed Boundary/Cast story: the verifier is the runtime trap at the Boundary. The
**Move Prover** (MSL specs → Boogie → Z3/CVC5) is the same deductive/SMT pipeline Artex L1
refinements target, so `aborts_if` ↦ a mult-0 Failure on the row + a `where` precondition;
`ensures` ↦ a `where` postcondition on `result`.
**Friction.** Move resources are *linear-by-default* and total; Artex defaults values to
`gr[ω]` (unrestricted) and makes `lin` opt-in — so the contract dialect must flip the default
for asset types. Aptos (account+resource) vs Sui (object model, `UID`) diverge enough that
"compile to Move" is really "compile to one of two Moves." The Move Prover by default proves
*partial* correctness (ignores overflow unless `aborts_if_strict`) — Artex would want overflow
in-scope from day one, which is *stricter* than stock Move, a selling point.
**Why first.** Reuses a deployed verifier + bytecode verifier; the semantic gap is the smallest
of any target, making it the cleanest test of "Artex's grades really are resources."

### Cairo / Starknet — strong second
**Fit (high, different axis).** Sierra (Safe IR) is **already linearly typed** ("each value
used exactly once; `dup` to reuse") and exists *specifically to guarantee every execution is
provable* (compiles to "safe CASM," failures graceful, no unprovable `assert 0=1`). This is
philosophically the same move as Artex's "Panic rides the verification gradient; failures are
recoverable row events." Cairo 1.0 brought Rust-like traits/generics/enums — close to Artex's
surface. The provability story (STARK validity proofs) is orthogonal-but-synergistic with
Artex's proof stack: Sierra proves *that the execution happened*; Artex L1/Lean proves *that the
contract is correct*. Together: verified-correct, provably-executed.
**Friction.** Field arithmetic (everything mod a STARK prime) is alien to Artex's scalar core;
the Sierra libfunc allow-list constrains codegen; Sierra→CASM is not yet itself proven. Targeting
Sierra means matching its linearity exactly — feasible because Artex *has* linearity, but exacting.

### EVM (Solidity / Yul) — the prize, deferred
**Fit (conceptually high, mechanically low).** This is where Artex's pitch is *loudest*:
reentrancy (the DAO), `tx.origin`/`msg.sender` ambient-authority abuse, and unchecked overflow
are the textbook EVM disasters, and they are exactly effect-row + ocap + refinement territory.
Certora's CVL is the dominant EVM spec-verifier — the thing Artex would make in-language.
**Friction (severe).** EVM/Yul has *no* native linear types and *no* effect tracking; Artex
would impose all guarantees from above and lower them into a hostile machine. The gas model is
adversarial (storage refunds, gas-griefing, `gas` opcode), and mutable shared global state plus
synchronous external calls are the *opposite* of CosmWasm's safe actor model. Deploy only after
the toolchain is proven on Move/Wasm.

### Wasm chains (CosmWasm / ink! / Substrate) and Solana/Anchor — pragmatic breadth
**CosmWasm.** Rust→Wasm, **actor/message-passing** model that *structurally* defers external
calls to after a contract exits — reentrancy mostly designed away. This is independent
validation of the effect-row thesis: making "external call" a distinguished, ordered effect
*is* a known-good design. A Wasm backend reaches CosmWasm and (via PolkaVM) ink!/Polkadot.
**ink!.** Rust eDSL → Wasm/PolkaVM; OpenZeppelin-reviewed; conventional contract risks remain —
the gap Artex's in-language verification would fill.
**Solana/Anchor.** Account model; programs are stateless and *attacker-controlled* — any account
can be passed in, so **account validation is the whole game**. This is *literally an ocap
argument*: Anchor's `#[derive(Accounts)]` constraints are hand-rolled, opt-in capability checks,
and "Anchor's defaults create false security" is the ambient-authority failure mode Artex's
sealed graded Capabilities are built to prevent. Strong conceptual fit; BPF target is a longer build.

**First-target call:** **Move** for the cleanest semantic match and a reusable verifier, with a
**Wasm/CosmWasm** backend as the breadth play if per-chain IR coupling proves too heavy.

## 4. A contract surface sketch

An escrow holding a `lin` token amount: deposited once, released to exactly one party. The
guarantees are *carried in the types*, not asserted in comments. Surface per ADR-0007/0008/0009
(braced blocks, `fn`, grade keywords, `<>` effect rows, `where` refinements, sealed types,
`with h = H { }` capabilities).

```artex
// --- Resources: a token amount is linear — cannot be copied or dropped ---
// `lin` ≡ gr[1]: used exactly once. No copy ⇒ no mint-by-duplication;
// no drop ⇒ no value silently destroyed. This is Move's resource, as a Grade.
type Amount = { a: u128 | a > 0 }           // refinement: amounts are positive

struct Coin {
    value: Amount                           // the struct as a whole is held `lin` by callers
}

// --- Effects: storage and external transfer are tracked Operations on the row ---
effect Ledger {
    read_balance(who: Addr) -> u128         // mult-1 capability
    write_balance(who: Addr, v: u128)       // mult-1 capability (a visible storage write)
}
effect Settle {
    pay_out(to: Addr, c: lin Coin)          // mult-1: external value movement, on the row
    refund(to: Addr, c: lin Coin)
}
type Fail = <abort>                          // mult-0 row alias: the recoverable error surface

// --- Capabilities: authority is a sealed handle, not ambient msg.sender ---
sealed struct ReleaseAuth                     // unforgeable; obtained only by grant at deploy

struct Escrow {
    buyer:  Addr,
    seller: Addr,
    held:   lin Coin                          // the escrowed funds live here, linearly
}

// deposit consumes the buyer's coin into the escrow exactly once.
// The `lin` grade is the no-double-spend proof: `c` is moved in, not copied.
fn deposit(buyer: Addr, seller: Addr, c: lin Coin) -> Escrow {
    Escrow { buyer: buyer, seller: seller, held: c }   // `c` consumed here, once
}

// release moves the held coin to the seller.
// - `auth: ghost ReleaseAuth` : caller must *possess* release authority (ocap, not a
//    runtime check on msg.sender). `ghost` ⇒ checked at compile time, erased at runtime.
// - effect row <Settle, Fail> : this fn provably can only pay out / refund and abort —
//    it has no `read_balance`, so it cannot touch unrelated state.
// - the linear `e.held` is consumed exactly once: released XOR refunded, never both,
//    never neither (linearity forces the coin to be used on every path).
fn release(e: lin Escrow, auth: ghost ReleaseAuth)
    -> () <Settle, Fail>
{
    pay_out(e.seller, e.held)                 // e.held moved out, once. No reentrancy window:
                                              // pay_out is the *last* row effect; there is no
                                              // post-call storage_write for an attacker to race.
}

// A bank capability that must conserve total supply — the headline invariant,
// proved at compile time, the thing Certora / Move Prover re-derive externally.
fn transfer(
    from: Addr, to: Addr, amt: u128,
    bank: lin Bank
) -> lin Bank
    <Ledger, Fail>
    where total_supply(result) == total_supply(bank)   // conservation, SMT-checked
{
    let bf = read_balance(from)
    if bf < amt { abort }                     // mult-0 Failure: graceful revert, not a Panic
    write_balance(from, bf - amt)             // `bf - amt` proven non-underflowing by `bf >= amt`
    write_balance(to,   read_balance(to) + amt)  // overflow obligation discharged by L1/Promotion
    bank
}
```

What the type system has *already proved* before this contract is deployed:
- **No double-spend / no value creation:** `lin Coin` is moved, never copied or dropped, on
  every control-flow path (linearity is total, not advisory).
- **No reentrancy:** the `external_call`-class Operation (`pay_out`) is visible on the row and,
  here, in tail position; "external call before storage write" is a *typed, lintable, refinable*
  property — checks-effects-interactions as a type rule rather than a code-review convention.
- **No access-control bypass:** `release` is uncallable without a `ReleaseAuth` capability you
  were *granted*; there is no `msg.sender == owner` to forge or mis-check.
- **No overflow / broken supply invariant:** `where total_supply(result) == total_supply(bank)`
  and the underflow guard are discharged by SMT at compile time (Promoted to Lean if SMT stalls).

## 5. Open questions & risks

- **The chasm between a research language and a deployed chain is enormous.** Artex AOT-compiles
  a scalar core to LLVM today. A contract backend needs: a chain IR target (Move bytecode / Sierra
  / Wasm / EVM), a gas-metering model, a storage/serialization ABI, deployment tooling, and a
  story for the consensus-critical determinism of *every* lowering. None of this exists. This is
  years, not weeks; the realistic near-term output is a *paper backend* on one target.
- **Gas is an effect we don't yet model.** Treating `gas_draw` as an Operation is elegant, but
  EVM gas (refunds, griefing, the `gas` opcode, per-opcode costs) is a moving adversarial target.
  Metering must be *deterministic and consensus-identical across every node* — a hard constraint
  on any JIT/AOT nondeterminism. The cost-quantale **V** (ADR-0005) is a plausible home for a gas
  model, but that connection is unproven.
- **Determinism vs the compilation gradient.** Artex's selling point is a dynamic↔AOT gradient
  with a JIT in the middle. Chains require *bit-identical* execution across heterogeneous nodes;
  a JIT tier is likely inadmissible on-chain. The contract dialect may have to pin itself to the
  AOT pole and forgo the gradient — worth deciding early.
- **SMT instability is a deployment-blocking risk, not a research nuisance.** ADR-0001 already
  flags 0–53% pure-SMT success across solver seeds. A contract that "verifies on my machine" but
  not in CI/audit is worse than no verification. Proof caching, hints, and tactic canonicalization
  must be productized before this is trustworthy.
- **The Lean proof tier is specified, not built.** "Promote deep obligations to Lean" is the
  answer to anything SMT can't close, but no Promotion mechanism exists yet. For contracts (where
  the deep invariants — reentrancy-freedom under composition, supply conservation across a
  protocol — are exactly the SMT-hard ones) this tier is on the critical path, not optional.
- **Reentrancy-as-an-effect needs a real semantics.** "External call is a visible Operation" is
  the pitch; turning that into an actual *proof* of reentrancy-freedom (especially cross-contract,
  where the callee is untrusted/unknown) is research-grade. CosmWasm gets it structurally; Artex
  would get it by typing — which is stronger but unbuilt. Temporal/protocol properties (ADR-0001
  L3) are the likely tool and are only partly precedented.
- **Two-Move problem & per-chain divergence.** "Compile to Move" is really Aptos-Move *or*
  Sui-Move; "compile to Wasm" still needs CosmWasm vs ink! ABIs. Backend count multiplies fast.
- **Ecosystem gravity.** EVM/Solidity has the liquidity and the audit firms. A better language
  with no deployments and no auditors who know it is a chicken-and-egg adoption problem
  independent of any technical merit.

## 6. Proposed follow-up beads

1. **Spike: Artex Grade ⇄ Move resource abilities — formal correspondence.** Prove (on paper)
   that `lin`/`aff` + sealing reproduces Move's `copy`/`drop`/`store`/`key` semantics, including
   the linear-by-default flip for asset types; identify any gap.
2. **Spike: gas as an Effect / cost-quantale V.** Model `gas_draw`/`storage_write` as Operations
   and a deterministic gas cost as an enriching-category-V instance; assess EVM-gas adversarial
   cases (refunds, griefing) against it.
3. **Spike: reentrancy-freedom as a typed property.** Define the effect-row discipline (and any
   L3 temporal predicate) that makes checks-effects-interactions a checkable type rule, including
   the cross-contract / untrusted-callee case.
4. **Spike: contract determinism vs the compilation gradient.** Decide whether the contract
   dialect pins to the AOT pole; specify what consensus-bit-identical lowering requires.
5. **Prototype: Artex → Move bytecode escrow.** Lower the Section-4 escrow to Aptos-Move (or
   Sui-Move), run it through the on-chain bytecode verifier and the Move Prover; report the
   semantic gaps found.
6. **Spike: refinement ⇄ Move Prover / Certora CVL spec equivalence.** Map `where`
   pre/postconditions and the supply-conservation invariant to `aborts_if`/`ensures`/`invariant`
   (and CVL), confirming the shared SMT substrate; surface where Artex is strictly stricter
   (e.g. overflow in-scope by default).
7. **Spike: ocap Capabilities ⇄ Solana account validation / `msg.sender`.** Show that sealed,
   graded Capabilities subsume the `#[derive(Accounts)]` constraint pattern and the
   `onlyOwner`/`tx.origin` access-control class; sketch the Anchor-equivalent surface.
8. **Decision: first contract backend (Move vs Wasm/CosmWasm).** Convert this note's
   recommendation into an ADR after spikes 1–2 and 5 report.

## Sources

- [Move Specification Language — Aptos Docs](https://aptos.dev/build/smart-contracts/prover/spec-lang)
- [Move Prover User Guide — Aptos Docs](https://aptos.dev/build/smart-contracts/prover/prover-guide)
- [Formal Verification, the Move Language, and the Move Prover — CertiK](https://www.certik.com/blog/2wSOZ3mC55AB6CYol6Q2rP-formal-verification-the-move-language-and-the-move-prover)
- [Understanding Sierra: From High-Level Cairo to Safe CASM — Starknet Docs](https://docs.starknet.io/build/starknet-by-example/advanced/sierra-ir)
- [Sierra — The Cairo Programming Language](https://www.starknet.io/cairo-book/appendix-09-sierra.html)
- [Cairo 1.0 — Starknet](https://www.starknet.io/blog/cairo-1-0/)
- [CosmWasm for CTOs — Ethan Frey](https://medium.com/cosmwasm/cosmwasm-for-ctos-f1ffa19cccb8)
- [Security Review: ink! & cargo-contract — OpenZeppelin](https://blog.openzeppelin.com/security-review-ink-cargo-contract/)
- [A Hitchhiker's Guide to Solana Program Security — Helius](https://www.helius.dev/blog/a-hitchhikers-guide-to-solana-program-security)
- [Anchor Program Security — Vultbase](https://www.vultbase.com/articles/anchor-program-security-solana)
</content>
</invoke>
