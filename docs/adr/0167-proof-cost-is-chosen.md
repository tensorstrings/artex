<!-- fable-5.2 · 2026-12-13 · context: the owner asked that the proof and verification machinery
     be opt-in or opt-out per tier, with some of it addable at run time, since the heavy parts
     are mostly useful at compile time. This ADR proposes the shape. Nothing here is built. -->

# ADR-0167: Proof cost is chosen — what runs at check time, at build time, and at run time

- Status: proposed (owner direction 2026-12-13; mechanism awaits ruling)
- Date: 2026-12-13
- Refines: ADR-0154 (the floor), ADR-0155 (verdicts), ADR-0159 (boundary casts), ADR-0161
  (proof authoring), ADR-0162/0164 (native solver, certificates, oracles)
- Serves: VISION §2.5 (proof is first-class) and the gradient (pay for what you ask for)

## Where the cost is today

| Machinery | When it runs | Cost | Switchable today |
|---|---|---|---|
| `ax verify`: solver, certificates, checker | only when asked; `ax build` and `ax run` never call it | seconds, memory | yes (it is a separate command) |
| Z3, Lean, Quint oracles | only in the test suite and with `--oracle`/`--lean` | seconds to minutes | yes |
| Ghost code (`lemma`, `assert p`, `spec fn`, `decreases`) | never at run time; erased by the parser | none at run time | n/a |
| `ax check` rules (types, grades, purity, effect rows) | every build | part of compile time | no |
| The floor: overflow, division, bounds, missing keys | every run, both tiers | a branch per operation | no |
| Boundary casts (Dyn into a typed slot) | every run, both tiers | a tag test per crossing | no |
| `std::mc` model checking | only when a program or test calls it | whatever the search costs | yes (it is a library) |

So the heavy proof work is already off the run-time path. What is always on is the floor and
the boundary casts, and a proof currently buys no speed: a PROVED bound does not remove the
check it makes redundant.

## Proposed

1. **Three named levels, one flag** (`--proof=off|check|full`, default `check`), meaning the
   same on every tier:
   - `off`: `ax check` only. The fastest edit loop.
   - `check`: `ax verify` with the native solver and certificates on the units being built; a
     REFUTED obligation fails the build (ADR-0155 policy). No external tools.
   - `full`: `check` plus `--strict` and every installed oracle. What CI runs.
   `ax run` and the interpreter default to `off`; `ax build` to `check` once verify time on a
   real program is acceptable (it is ~1 s on the ledger app today).
2. **Proofs pay for themselves.** Where an obligation is PROVED with a checked certificate,
   the run-time check it makes redundant is removed in native code: an overflow check on
   arithmetic proved in range, a bounds check on an index proved in range, a boundary cast on
   a value proved to have the type. Only certificate-checked native proofs qualify, never
   "by z3 only", never "modulo". This is ADR-0154 F1 item 4, and it is the honest way to make
   checks optional: by proof, not by a flag that trusts the programmer. There is deliberately
   no "unchecked release" switch.
3. **Contracts at run time, opt-in.** A `where` clause or `assert p` that is UNDECIDED (or not
   verified at all, under `--proof=off`) can be compiled as a run-time check instead of being
   erased: `--contracts=off|unproved|all`. `unproved` is the useful one: what the verifier
   could not prove is checked while the program runs, and dies named with the contract's
   source text. Since predicates are pure (ADR-0161), turning them on cannot change behaviour
   except by stopping. `spec fn`s used in such a predicate are compiled for that build only.
4. **Switchable in a running program.** Run-time contract checks compile behind one global
   flag word, so a build with `--contracts=...` can turn them on and off without rebuilding:
   an environment variable at start-up (`AX_CONTRACTS=1`), and a builtin
   (`contracts_enable(level)`) for a program that wants them during start-up or tests and off
   in the hot loop. Off costs one predictable branch per contract site.
5. **Monitors.** An invariant written for `std::mc` is an ordinary `pure fn` over a state, so
   the same function can be attached to a live value as a run-time monitor, checked at chosen
   points under the same flag. Design only; no surface proposed yet.
6. **The receipt records the choice.** A verify receipt (ADR-0164) states the proof level,
   which checks were removed on the strength of which certificate, and which contracts are
   run-time checked, so a binary's guarantees can be read from its build.

## Open

- Whether `ax build` should default to `check` or stay at `off` until verify is incremental.
- Granularity: per build, per module, or per function (an attribute).
- Elision needs the proof to be about the same integers the machine uses: PROVED is over
  unbounded integers, so removing an overflow check needs a proved range, not just a proved
  postcondition.
- The JIT: it compiles after start-up and could specialise on the contract flag.

## Owner rulings (2026-12-13)

- **The default is configurable.** The proof level and the contract level are read from the
  project's configuration (the package file), overridable per invocation by flag and by
  environment. This repository sets them on (`check`) for itself.
- **Granularity starts per build.** Per module and per function come later if needed.
- The same switchability applies to ownership and borrow checking: see ADR-0168.
- "No unchecked switch" (Proposed §2) is not yet ruled on: the question is whether a build
  may turn the floor's run-time checks off without a proof that they are redundant.

## Owner rulings (2026-12-19, by delegation: "go with the recommended")

- **No unchecked build switch.** A build may not turn the floor's run-time checks off by flag.
  A check is removed only where a certificate-checked proof shows it cannot fire (Proposed §2).
- **A mismatched `push` into a typed or inferred list is a check error** (`AX_STRICT_PUSH`
  becomes the default; measured: zero sites rejected in 244 files).
  *Built 2026-12-24 (artex-o9u.5):* always on, the flag is gone. `set` and `insert` follow the
  same rule for the written value. A `Dyn` value is accepted.
- **Bool gets its own run-time representation** (ADR-0160 addendum has the cost), as its own
  change.
- **State machines described as data** are to be designed as the `spec` surface (ADR-0055,
  ADR-0164 step 3 recommendation): a design pass first.
- **Ownership and the three memory modes** (ADR-0168) begin with a design pass the owner reviews
  before any implementation.
