# ADR-0227: Floats print as the shortest text that reads back

- Status: Accepted
- Date: 2026-12-27
- Tags: runtime, floats, printing, ADR-0068, ADR-0124, ADR-0128
- Beads: artex-yiwf

## Context

A float was printed by scaling it with powers of ten in f64 arithmetic and rounding to 17 digits. Far from 1 the
scaling was not exact: `1e300` printed as `1.0000000000000004e300`, which is another number. Of a million random
f64 bit patterns half did not read back. Near 1 the text was right but long: `1.0 / 3.0` gave
`0.33333333333333332`. The interpreter had a second copy of the code.

## Decision

1. **The digits are the shortest that read back as the same f64**, and of those the nearest to the value. These
   are the digits of Python's `repr`.
2. **The layout stays**: fixed notation for exponents from -4 to 16, `.0` on a whole number, `d.ddde<exp>`
   otherwise, `nan`, `inf`, `-inf`, `-0.0`.
3. **The method is Schubfach** (R. Giulietti), in `rt.ax`. For a value `c * 2^q` it needs three products
   `x * 2^q / 10^k`: the whole part, and whether there is a rest.
4. **The powers of ten are put together when needed.** `5^n = 5^(25i) * 5^b`. The first factor comes from 25 entries
   of 150 bits, 625 bytes in all. The second is multiplied out. The usual table has 617 entries, about 10 KB.
5. **Limbs of 30 bits** hold the long numbers. Two limb products and a carry fit in a tagged integer, so neither the
   compiler nor our own backend needs a 128-bit product.
6. **The interpreter calls the runtime's `fstr`.** There is one implementation.

### Why the short table is exact enough

The composed power is never below the true one, and too large by so little that the product is off by less than
2^-89. The product can only mislead if the true result lies that near to an integer without being one. For
each of the 2046 exponents `q`, and both choices of `k`, the least distance to an integer over all `x` below 2^55
was computed exactly with Euclid's algorithm: it is above 2^-66 from above, and above 2^-64 from below. The code takes a
rest below 2^-80 as no rest. So the comparisons are exact for every f64, and no slow path is needed.

## Consequences

- `fval(fstr(x)) == x` for every finite `x`. JSON written by `std::json` keeps its floats.
- A whole number of 2^53 or more can print other last digits than before: 2^55 is `36028797018963970.0`, where the
  exact value ends in 68. The text still reads back as 2^55, and the zero stands for a digit that is not needed.
- An f32 is printed as the f64 it widens to: `0.1` stored in an f32 array is still `0.10000000149011612`.

## Measurements

x86-64 Linux, clang `-O2`; user time, one million numbers.

| | before | after |
|---|---|---|
| `fstr` of random floats in [0, 1000), with the loop that makes them | 0.32 s | 0.20 s |
| the same with `print` | 0.54 s | 0.45 s |
| `fstr` of `i / 100.0` | 0.23 s | 0.10 s |
| random bit patterns, read, printed | 1.03 s | 0.48 s |
| code and constants of a hello world, bytes | 19,445 | 20,324 |
| code and constants of a program that prints one float, bytes | 21,789 | 22,613 |

Compared with Python's `repr`: 7,514,170 values natively (4 million random bit patterns, 2 million of mixed sizes, and
every power of two and of ten with 20 neighbours on each side, the smallest and largest subnormals, the
largest floats, and whole numbers around 2^53), and 100,000 on each interpreter. No difference.

## Alternatives

- **The full table of Schubfach or Ryu.** It saves one product and costs 10 KB in every program that prints.
- **A fast path with an exact fallback in big integers** (Grisu). Two algorithms, and the fallback is rarely run.
- **`snprintf` with 15, 16 and 17 digits, and `strtod` to check.** Slow, and 17 digits are not always the nearest
  of the shortest.
