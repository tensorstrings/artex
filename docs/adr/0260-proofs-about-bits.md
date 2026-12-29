# ADR-0260: Proofs about bits

- Status: Accepted (2026-12-29)
- Date: 2026-12-29
- Tags: verification, integers, operators, ADR-0161, ADR-0162, ADR-0164, ADR-0254
- Beads: artex-ma74.3 (the 64-bit word stays open there)

## Context

ADR-0254 gave Artex `& | ^ << >> ~`, and `ax verify` could not say anything about them. Contracts of codecs, hashes and packed fields are
about bits: a byte is in 0..255, a mask makes a number smaller, two fields do not overlap.

## Decision

1. **The operators are terms** of an obligation, beside `+ - * / %`: `bit_and`, `bit_or`, `bit_xor`, `bit_shl`, `bit_shr`. They may stand in `where`,
   in invariants, `assert` and lemmas.
2. **Three of them are linear.** `~x` is `-x - 1`. With `q = x / 2^c` rounded down, `x >> c` is `q` and `x & (2^c - 1)` is `x - 2^c * q`, for c up to 31.
   The solver of ADR-0162 takes these with its own certificates.
3. **The rest is decided bit by bit.** The checker (`cert.ax`) writes the obligation as clauses over yes/no names: one for each bit of each
   number and each gate. `+ - *` get as many bits as they need, so they stay exact. A SAT solver in Artex (`bitsat.ax`: clause learning, two
   watched literals, restarts) looks for a counterexample or a contradiction.
4. **The solver is not trusted.** The certificate is `["bits", learned]`, a list of `[clause, hints]`. The checker writes the first clauses itself, from
   the obligation, and follows each learned clause by its hints; the last one must be empty. A counterexample is evaluated.
5. **A fixed number of steps**, ten million visits of a clause. No clock decides a verdict. Beyond it, z3 is asked, in bit vectors with the
   same meaning (`QF_BV`), and what only z3 decides is marked as before.
6. **A shift by a count outside 0..62 has an unknown result.** The program ends there, so a claim about the result would be empty. It also gives
   no fact: `where 1 << n > 0` does not say that n is in range, because contracts are not run. If every counterexample has such a count, the
   verdict is UNDECIDED and names the `where` that decides it.
7. **Numbers of a run have 63 bits; numbers of ghost code have any size.** A lemma never runs, so `lemma(x * x * x)` can be about a number that no
   run has. A lemma "every n is at most 2^62 - 1", proved from the width, would show that x is small, which is false. So
   the third slot of an obligation says which it is: `"universal"` for running code, `"exact"` for lemmas, their asserts and termination measures. In an
   exact obligation a name is 63 known bits, a sign, and a rest that is not known (one bit fewer had no pattern for 2^63, whose known
   bits are all 0, and proved a false lemma): `x & 255` and `(x ^ y) ^ y == x` hold, `x & y <= x` needs a
   bound on x. A function application is always treated so. The contract of a `pure fn` that holds for 63 bits only counts for running
   code; ghost code that uses it is proved "modulo" it.

`ax verify` has no list of the ways a program can end, for `/` either; the row for the bit operators in `ax verify --profile` says what a
shift means. The profile is now `artex-verify-2`.

## Alternatives

| Way | Why not |
|---|---|
| z3 only | the verdict would depend on what is installed, and nothing checks z3 |
| more rules for the linear solver (`x & y <= x`, ..) | a rule for each law, and none for the next one |
| a count outside 0..62 gives 0, or is taken as an error of the contract | proves things about results that no run has |
| facts about 63 bits as hypotheses | the linear solver declines numbers that large, and programs without bits would pay for them |
| BDDs | a sum in the wrong order of names takes all memory |

## Consequences

- Proved without z3: `x & 1` is 0 or 1; `(x ^ y) ^ y == x`; `x & y <= x` for `x >= 0`; packed bytes stay in 0..65535; `low32` in 0..4294967295; `~x == -x - 1`;
  de Morgan; `x + y == (x ^ y) + 2 * (x & y)`.
- Open: products of two wide variables, a remainder by a number that is no power of two over a long expression, a shift of one unknown by another
  beside arithmetic on both.
- A loop's invariant with bit operators is proved by `ax check`, which then runs the solver. Nothing else runs in `check` or `build`.
- `scripts/ax-bits-fuzz.py` holds random contracts and lemmas against evaluation, z3 with an encoding of its own, and z3 as the compiler asks it.
- `ax verify --lean` leaves out obligations with bit operators.
- A counterexample whose contract needs a number of more than 63 bits is not reported, since the evaluator has 63.
