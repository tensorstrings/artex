<!-- claude-opus-5.5 · 2026-12-19 · context: the owner adopted two ideas from the Rattle comparison
     (docs/design/rattle-comparison-2026-12-19.md §4 items 6 and 7): a written threat model with a
     trusted-base list, and instruction packs so a language model can write Artex and its proofs.
     This ADR records why the documents exist and the rule that keeps them true. -->

# ADR-0174: A measured trust model and instruction packs

- Status: proposed
- Date: 2026-12-19
- Adds: `docs/trust/` (README, trusted base, threat model, probes), `docs/skills/` (four skill
  packs and five worked tasks)
- Serves: VISION §2.3 (honest floor, tracked slack) and §2.5 (proof is first-class)

## Context

Artex says what it guarantees in many places: decision records, `pitfalls.md`, the verification
reference, the verdict lines themselves. It never said in one place what a green result rests on,
or who and what the guarantees are meant to hold against. Rattle states exactly what it trusts;
Artex said it piecemeal. And a language model asked to write Artex has nothing to start from: the
syntax looks like Rust, and most of the first mistakes (no `return`, `var x := e`, `Name(field:
v)`, Bool is not a number, a line starting with `-` continues the previous one) are invisible
until the compiler rejects them.

## Decision

1. **`docs/trust/`** states, for each thing the toolchain can say (`ax check` ok, each `ax verify`
   verdict, the receipt, the model checker's verdicts, a passing test, a run that did not die),
   what it establishes and what it does not; lists the trusted computing base item by item with
   sizes, what would catch a bug in it today and what is planned to shrink it; and gives a threat
   model ending in a table of known holes.
2. **`docs/skills/`** holds instruction packs in the common skill layout (a `SKILL.md` with `name`
   and `description` front matter under ~200 lines, larger material in sibling files):
   `artex-language`, `artex-proofs`, `artex-machines`, `artex-toolchain`. `docs/skills/examples/`
   holds five tasks solved with the packs alone, with their expected output.
3. **Measured, dated, and backed.** Every claim in these documents is backed by a probe (a small
   program run on both tiers), a gate, or a decision record, and the documents name the commit
   they were measured against (`e65c34a`). What was not measured says "not measured". The probes
   are kept in `docs/trust/probes/` with their outcomes in `EXPECTED.md`.
4. **Who keeps them true.** Whoever changes a guarantee (a verdict's meaning, a named death, a
   boundary check, a gate) re-measures the affected lines in the same change, as ADRs are written
   in the session a design is resolved. The cheap check that makes this practical:
   - a script (proposed name `scripts/ax-trust-check.sh`) that runs every probe in
     `docs/trust/probes/` on both tiers and every task in `docs/skills/examples/` (check, run on
     both tiers, test, verify where the task does), under the usual caps, and compares the output
     with the recorded expectation; a difference is red and names the document line to update;
   - wiring it into the suite means one more arm of `scripts/ax-test.sh` (about 100 small probes
     and 5 tasks; each native run compiles with clang, so a few seconds per probe per tier: an
     estimated five to ten minutes sequential, not measured as a whole), plus a convention that a probe documenting a hole is expected to *keep*
     failing in the recorded way until the hole closes, so that closing a hole turns the check red
     and forces the documents to be updated, the same ratchet as the difftier quarantine
     (ADR-0152).
   This ADR does not add the script (`scripts/` was out of scope for the lane that wrote it).

## What is deliberately not claimed

- No theorem about the language, the verifier, or the compiler. The trusted base is long because
  nothing in it is verified; the documents say so rather than shorten it.
- Not a security audit. The threat model lists what was probed; one probe found that the driver
  passes source file names to a shell unquoted.
- Not complete. The holes table lists what the probes and the decision records found; other holes
  exist.
- The instruction packs are tested on five tasks by the lane that wrote them and on two more by a
  fresh agent that read only the packs (seventeen corrections in all); they are not a guarantee that a model will write correct
  code, only a record of what was needed to make these tasks go through.

## Consequences

- A new guarantee, or a closed hole, has a place to be recorded and a check that notices when the
  record goes stale (once the script exists).
- The documents describe `e65c34a`. Until the check is wired in, they drift as the compiler
  changes; five compiler lanes were changing it while they were written.
