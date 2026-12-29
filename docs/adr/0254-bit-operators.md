# ADR-0254: Bit operators

- Status: Accepted (2026-12-29)
- Date: 2026-12-29
- Tags: operators, integers, standard library, ADR-0116, ADR-0154, ADR-0249, ADR-0250, ADR-0260
- Beads: artex-ma74.3 (the 64-bit word stays open there)

## Context

Artex had no `&`, `|`, `^` or shifts. Packages need SHA-256, and hashes, compression, binary formats and network protocols need the same. With
`/` and `%` in their place SHA-256 ran at 4 MB a second.

## Decision

1. **Operators** `&`, `|`, `^`, `<<`, `>>` and the prefix `~`, on `i64`.
2. **They bind tighter than comparisons**, as in Rust, Go, Python and Swift: `*`, `+`, `<< >>`, `&`, `^`, `|`, `==`. So `x & 1 == 0` asks for the bit. In C it
   means `x & (1 == 0)`.
3. **`<<` lets bits fall off.** It is an operation on bits and not a multiplication, so it does not die where `*` would.
4. **`>>` keeps the sign.** `std::bits::shr_zero` fills with zeros.
5. **A count outside 0..62 ends the program** with a message that names the place. The machine would take the count modulo 64, which is never what was meant. A literal
   count is not tested when the program runs.
6. **They are calls of five builtins**: `bit_and`, `bit_or`, `bit_xor`, `bit_shl`, `bit_shr`. The syntax tree has no new node, so the passes of the compiler did
   not change. A function of such a name is refused (AX0031), since the operator would mean it.
7. **The rest is a library.** `std::bits` counts and turns bits, `std::sha` has `sha256`.

`ax verify` proves and refutes contracts that use the operators: [ADR-0260](0260-proofs-about-bits.md).

## Alternatives

| Way | Why not |
|---|---|
| functions only, no operators | `bit_or(bit_shl(x, 7), bit_shr(x, 25))` hides the formula it stands for |
| C's order | its best-known trap |
| `<<` dies when bits are lost | hashes and codecs lose bits on purpose; `x * 2` is there for numbers |
| `>>>` for zeros from the left | rarely needed on signed numbers; one more operator to learn |
| a shift by 63 or more gives 0 or -1 | hides mistakes; costs the same test |

## Consequences

- SHA-256: 75 MB a second with our own backend, 120 with LLVM.
- An integer has 63 bits, so code for full 64-bit words (SHA-512, xxHash) needs the unsigned word that is still to come.
- The seed was refreshed, because the interpreter and the constants use the operators themselves (ADR-0250).
