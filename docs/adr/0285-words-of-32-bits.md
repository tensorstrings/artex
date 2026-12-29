# ADR-0285: Arithmetic in 32 bits, from masks

- Status: Accepted (2026-12-29)
- Tags: native code, own backend, performance
- Code: `llvm.ax` (`w3_*`, `ll_w32`, `ll_four`), `own.ax`, `x64.ax`, `a64.ax`
- Tests: `scripts/ax-word-fuzz.py`, `scripts/ax-own-test.py --part forms`, `sha_tests.ax`

## Context

An `i64` has 63 bits and a tag. Hashes and codecs calculate modulo 2^32 and write that as `(..) & 0xffff_ffff`. SHA-256 written so ran at 79 MB/s
with our backend and 115 MB/s with LLVM, plain C at about 430. Every sum was tested for overflow, a rotate was three operations on tagged words and
two tags, a word of the text four reads with four tests, and every result got its tag back only to lose it in the next line.

## Decision

The language stays as it is. The compiler finds out two things, from the text of a function alone:

1. **How large a value can be.** `x & 255` is at most 255, `ord(s[i])` too, and sums, products, shifts and `let`s carry it on. A sum or product
   that cannot leave 63 bits is not tested. The bound belongs to the slot of a `let`, which is written once. The parameters of a loop have none,
   so a loop masks its variables at its start.
2. **Whether only the low 32 bits matter.** Then the value is calculated in a 32-bit register without a tag, and a `let` keeps it so in a second
   slot. The backends drop the slot that nobody reads.

On top of that:

- `(x >> n | x << 32 - n) & 0xffff_ffff` with a literal `n` is one rotate, and so is a call of `rotr32`, `rotl32` or `low32` of `std::bits`, or of any
  function with such a body. The compiler looks at the body, not at the name.
- `ord(s[i]) << 24 | ord(s[i + 1]) << 16 | ..`, high or low byte first, is one read of 4 bytes with one test. When the test fails, the four reads
  run one by one, so the program dies with the same message at the same place.
- A place known to be a number is tested with one compare, and the code for a bad place no longer comes back.

Our backend got the rotate and the byte swap (x86-64 `ror`, `bswap`; arm64 `extr`, `rev`), sets a tag with one `lea`, and gives registers by a new
measure: the uses of a value *divided by the length of time it holds the register*. Before, long-lived variables with many uses took all of them,
and values that live for two instructions went through memory.

LLVM's `opt` gets `-vectorize-slp=false` for a program that rotates. x86-64 has no vector rotate before AVX-512, and the vectorizer of LLVM 22 made
SHA-256 half as fast and twice as large.

## Alternatives

| Way | Why not |
|---|---|
| a type `u32` | the clean end, and it changes the language: literals, conversions, every library. This gives the same code without it, and does not stand in its way |
| new builtins (`rotr32`, `load_be32`) | faster only for who knows them, and the seed does not |
| ranges for loop parameters, by a fixpoint | saves the masks at the start of a loop and lets it carry words without a tag. Worth doing when a second user asks |
| a general inliner | larger. The rotates needed only the recognition of one body |

## Consequences

- Plain SHA-256: 385 MB/s with our backend and 418 with LLVM for 64 MB, plain C (gcc -O2) 355 (medians of 9 on a busy machine; the best runs: 420, 462, 409).
- `u32be` and `u32le` in a loop take half the time; ChaCha's rounds 20 % less; `from_hex`, `from_base64`, CRC-32 10 to 25 % less with our backend.
  The programs in `bench/` did not change beyond the noise.
- The compiler grew by about 20 KB for this. It takes as long as before.
- A mask is now a hint: `x & 0xffff_ffff` around a sum makes it cheaper, not dearer.
