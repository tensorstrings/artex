<!-- fable-5.2 · 2026-12-12 · context: an independent sweep re-confirmed artex-msvc.51
     (`ax verify` prints `ok`, exit 0, for a false postcondition). The fix lane landed
     per-obligation verdicts and an exit policy; this ADR records that policy. It reverses
     the 2026-09-04 review call on artex-bxnr.15 ("exit stays 0") for proven-false
     obligations, so it is PROPOSED until the owner signs it. -->

# ADR-0155: Verify verdicts — every obligation gets one, and a refuted one fails the run

- Status: accepted (owner, 2026-12-12) — implemented; the default exit policy (§2) supersedes
  the artex-bxnr.15 review call ("exit stays 0")
- Date: 2026-12-12
- Beads: artex-msvc.51 (the bug), artex-bxnr.15 (the vocabulary split and `--strict`)
- Refines: ADR-0091/0094/0096 (native verify), ADR-0125 (the obligation on the binder)

## Context

`ax verify` counted successes only. A function whose postcondition was false
(`fn bad(x: i64 where 0 <= x) -> i64 where result < x { x + 1 }`) reported
`refine 0 fn refinement(s) proved`, headline `ok`, exit 0; with one true and one false
refinement the false one was simply absent from the report. A refuted call site printed
REFUTED and still exited 0. A predicate that did not parse passed both `check` and
`verify`. Z3's absence was never mentioned, though the label read "(lia/z3)". And REFUTED
was printed both for a proven violation and for a value nothing constrained.

A verifier that cannot say "no" is not an honest floor (VISION §2.3), and it makes proof a
report to read rather than a guarantee to rely on (VISION §2.5).

## Decision

### 1. One verdict line per obligation, never omitted

Every function refinement and every call-site obligation prints its own line with one of:

- **PROVED** — discharged by the lia floor or Z3.
- **REFUTED** — proven false: either every value reaching the point violates the
  predicate, or a counterexample exists using only values the contract covers (for a
  postcondition, the parameters under their `where`s; for a call site, caller parameters
  that carry an in-fragment `where`).
- **UNDECIDED** — not proved and not refuted, with the reason: the counterexample depends
  on an unconstrained value (an unrefined caller parameter, a call result, a non-linear
  `let`); the obligation is outside the linear fragment; or Z3 is absent or gave up.
- **UNPARSED** — the predicate could not be read. Reached only defensively: `ax check` now
  rejects stray tokens and unbound names in a `where` (AX0002 / AX0003).

When Z3 is not installed the report says so once, with the count of obligations left
undischarged for that reason.

### 2. Exit policy

- Any REFUTED or UNPARSED: headline `verify FAILED: …`, exit 1.
- UNDECIDED only: exit 0, and the headline says so
  (`ok, with N UNDECIDED obligation(s) — not proved`). A bare `ok` means everything stated
  was proved.
- `ax verify --strict`: UNDECIDED also exits 1.
- Manual memory (added 2026-12-27, artex-biky): a second free, or a read or write, of a block that every path
  to that point has freed is REFUTED. When only some paths freed it, or when the freed address is only named and
  not read or written, it is UNDECIDED. A free of a block that the function did not allocate itself has no
  verdict: it is reported, and nothing was claimed about it.

This keeps the gradual doctrine where it belongs. Not having proved something yet is not
an error — you have not paid for that guarantee, and the report names the unpaid part.
Having *stated* something the tool can show is false is an error, the same way a type
error is: the annotation is a claim, and the claim is wrong. The 2026-09-04 call kept exit
0 for both because the report could not then tell them apart; now it can.

### 3. A Z3-path soundness fix rides along

The SMT driver translated an unsupported goal to `true` and unsupported terms to `0`, so
with Z3 installed a goal such as `result % 2 == 0` would have been "proved". Unsupported
goals are no longer sent to Z3 (they are UNDECIDED), and unsupported hypotheses are
dropped rather than rewritten.

## Consequences

- A unit with a false refinement now fails `ax verify`. Discharged call sites appear as
  PROVED lines where they were silent. An unrefined caller argument reads UNDECIDED where
  it read REFUTED.
- `docs/tour/07_grades.ax` still verifies `ok`.

## Not decided here (open)

- **Integers.** PROVED and REFUTED are judged over unbounded integers; `i64` is a 63-bit
  fixnum. With ADR-0154 F1 landed, overflow now traps rather than wraps, so a PROVED
  postcondition can no longer be *silently* false at run time — the run dies named
  instead — but "proved" still does not mean "cannot trap". Closing that is F1 item 4.
- **Composition.** Callee postconditions are not assumed at call sites; recursion is not
  proved.
- The Failure-surface `CAN FAIL` lines do not affect the exit code.
- ~~The Z3 query file is a fixed path in `/tmp`; concurrent verifies can collide.~~ Resolved by
  ADR-0162: the file is per process.
