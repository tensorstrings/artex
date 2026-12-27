# What MLIR gives Artex for array code

Bead artex-q54, 2026-12-25. The proposed decision is ADR-0213. The files are in `bench/mlir/`.

## Answer

1. **Elementwise loops and sums: MLIR gives nothing over clang.** Artex was slow there because its loops
   boxed and tested every element. It now writes loops that clang can vectorize, by default and without a
   new tool: `a + b` takes 1.4 ns for each element instead of 53, a dot product 0.6 instead of 36.
2. **Matrix product: MLIR helps on the CPU.** The new default is about 120 to 165 times faster than before.
   With `AX_MLIR=cpu`, which stays an option, it is another 3 to 18 times faster.
3. **GPU: not yet.** The results are equal bit for bit, but copying the arrays costs more than the card saves,
   or leaves no gain over 8 CPU threads.

## How it was measured

Ryzen 9 7950X and RTX 3090 Ti, clang and MLIR 21.1.8. Every number is the minimum of several rounds. Other
jobs were running (load 14 to 30), so read differences below about 20% as noise. C means `clang -O2`;
"native" adds `-march=native`. The MLIR loops are also compiled with `-march=native`.

"Exact" means the result Artex defines: each f32 `+ - * /` is done in f64 and narrowed, and sums are
taken in f64, in order.

## CPU

Nanoseconds for each element:

| kernel | version | 1,024 | 65,536 | 16 million |
|---|---|---|---|---|
| `a + b` | C -O2 | .061 | .082 | .407 |
| | C native | .029 | .080 | .479 |
| | MLIR | .030 | .079 | .461 |
| `(((a + b) * c) - a) / b` | C native, four loops | .218 | 3.51 | 6.18 |
| | C native, one loop | .073 | .114 | .567 |
| | MLIR, fused by its pass | .073 | .116 | .565 |
| dot product | C, exact | .756 | .765 | .860 |
| | MLIR, exact | .573 | .578 | .686 |
| | C, order given up | .077 | .075 | .213 |

The MLIR dot product is a little faster than C. Our guess is that C's fused multiply-add has a longer
latency than MLIR's separate addition; we did not test this, and it is not a merit of MLIR.

Matrix product, m x m, in billions of multiply-adds a second (higher is better):

| version | 16 | 64 | 250 | 1000 | 2000 |
|---|---|---|---|---|---|
| C native, loops i j k | 2.7 | 2.1 | 1.4 | 1.3 | not run |
| C native, loops i k j | 7.1 | 16.2 | 13.7 | 14.0 | 16.2 |
| MLIR, exact, 1 thread | 16.7 | 27.9 | 29.5 | 30.3 | 29.9 |
| OpenBLAS f32, 1 thread | 61 | 81 | 69 | 73 | 77 |
| OpenBLAS f32, 8 threads | 61 | 81 | 231 | 417 | 563 |

OpenBLAS sums in f32 and in another order, so in general its results differ from Artex's. The MLIR gain comes
from cutting the product into blocks of 12 rows by 16 columns, whose sums stay in registers, and copying
each block of columns together. One could write this in LLVM IR too; in MLIR it is about 20 lines.

### What exact results cost

- **Elementwise: nothing.** Each lane can do the f64 operation and narrow it.
- **Matrix product: about 2.5 times** against OpenBLAS on one thread. The product of two f32 values is
  exact in f64, so a fused multiply-add gives the same bits, and different cells can be summed side by side.
- **Dot product and sum: about 10 times in cache, 4 times in memory.** There is one chain of additions, and
  it cannot be split without changing the result. Neither MLIR nor LLVM can help unless the language
  offers a sum without a fixed order.

### Artex: before, now, and with MLIR

Nanoseconds for each element, or for each multiply-add (`bench/mlir/today.ax`). "Before" is
`AX_F32_LOOPS=0`. The first prototype's MLIR loops for elementwise code are included for comparison.

| kernel | n | before | now | `AX_MLIR=cpu` | MLIR elementwise (removed) |
|---|---|---|---|---|---|
| `a + b` | 1,024 | 52.5 | 1.38 to 1.51 | as now | 1.30 to 1.37 |
| | 65,536 | 56.7 | 1.35 to 1.42 | as now | 1.37 to 1.39 |
| | 4 million | 52.5 | 1.70 to 1.76 | as now | 1.70 |
| chain | 1,024 | 223 | 1.43 to 1.50 | as now | 1.38 to 1.47 |
| | 65,536 | 218 | 1.42 to 1.48 | as now | 1.36 to 1.39 |
| | 4 million | 205 | 1.73 to 1.74 | as now | 1.67 to 1.70 |
| dot product | 1,024 | 35.6 | .60 to .61 | as now | not covered |
| | 4 million | 34.5 | .56 to .57 | as now | not covered |
| `matmul` | m = 16 | 69.9 | .42 to .43 | .12 | |
| | m = 64 | 67.4 | .45 to .46 | .054 | |
| | m = 250 | 66.0 | .53 to .54 | .039 | |
| | m = 1000 | not run | .61 | .033 | |

So the elementwise half of the MLIR prototype no longer earned its place, and it is gone.

Small arrays, nanoseconds for one call:

| call | before | now |
|---|---|---|
| `a + b`, n = 1 / 4 / 16 / 64 | 67 / 224 / 903 / 3354 | 19 / 20 / 39 / 102 |
| chain, same sizes | 278 / 947 / 3640 / 13277 | 18 / 19 / 36 / 104 |
| dot product, same sizes | 84 / 199 / 628 / 2422 | 51 / 52 / 52 / 78 |
| `matmul`, m = 1 / 3 / 8 | 155 / 2515 / 40899 | 26 / 45 / 293 |

Elementwise code stays far from the .03 to .5 of the bare kernel. Our guess is the cost of new memory for
each result; we did not test this.

What did not change:

- 325 of the repository's programs, and the compiler itself, give the same LLVM IR, byte for byte. The 5
  that differ use f32 arrays.
- The compiler emits itself in the same time (3.1 to 3.2 s) and memory.
- An array passed as a List (45 ns for each element) or as a handle (18 ns) is as slow as before.
- `today.ax` builds in .22 s instead of .18 s, and in about .6 s with `AX_MLIR=cpu`.

An earlier MLIR schedule handled the left-over rows with masked vectors. It needed 1.24 to 1.38 at m = 64.
Taking those rows one at a time removed the problem, but we did not find its cause.

## GPU

The route is MLIR to PTX (NVIDIA's assembly) and then the driver's own compiler, called through about ten
functions of `libcuda`. No CUDA toolkit is needed. We chose it over SPIR-V and Vulkan because it needs less
host code and handles f64 simply. Vulkan was not tried. Starting the card takes about 210 ms, once.

| kernel | CPU | GPU with copies | GPU, data already there |
|---|---|---|---|
| `a + b`, 64 million | 36 to 51 ms | 70 to 84 ms | .95 ms |
| exact product, m = 1024 | 8 to 12.5 ms (8 threads) | 11.9 ms | 10.4 ms |
| exact product, m = 2048 | 54 to 67 ms (8 threads) | 88 ms | 83 ms |
| product with f32 sums, m = 1024 | not run | not listed | 1.42 ms |

- **Elementwise with copies:** the GPU loses at every size up to 64 million. With the data already on the
  card it wins from about 260,000 to 1 million elements.
- **Exact product with copies:** the GPU beats one CPU thread from about m = 256, but not 8 threads.
- **f32 sums** are about 7 times faster on the card than f64 sums, but the results differ.

These CPU times use the earlier schedule. The GPU product is a simple kernel, so blocks could make it faster.
Elementwise results equalled the CPU's bit for bit on a million elements with NaN, infinities and -0.0; two
NaNs count as equal. So did the exact product on ordinary values. With special values every cell of the
product was NaN, so that case shows little.

## What the compiler does

`compiler/selfhost/floop.ax` writes the fast loops, `compiler/selfhost/mlir.ax` the MLIR matmul; ADR-0213 says
how both keep the results and the deaths. The hooks in `llvm.ax` are about 40 lines.

`scripts/ax-array-fuzz.py` compares both interpreters, the old native path, the default and `AX_MLIR=cpu`
on random programs: elementwise trees, hand-written loops, indexes that leave the array, matrix products,
Lists and handles as arrays, NaN, infinities, -0.0, tiny values, empty arrays. An error put in on purpose
makes it fail; there are six such errors to choose from.

Limits:

- Fusion does not cross a `let`, and nothing uses threads (artex-q54.2).
- Not covered: `%` on arrays, loops that call a closure (`vec_tabulate`, so also `relu` and `transpose`),
  updates in place, and `min`, `max` or math functions inside a loop.
- The bits inside a NaN are not promised to be equal.
- `AX_MLIR=cpu` accepts only LLVM 21. Its kernel is compiled for the machine that builds it; `AX_MLIR_CPU`
  names another.

The test also met two older bugs of Artex. One is fixed (artex-q54.4). The other is open: an array that starts
with the f32 values 2^-148 or 2^-147 and then 0.0 is taken for a List or a handle (artex-q54.5).

## Recommendation

1. Decide whether the language should offer a sum without a fixed order. It is worth 4 to 10 times on dot
   products, and it is the key to a fast GPU product (artex-q54.3).
2. Decide whether `AX_MLIR=cpu` should stay. It now does one thing, a `matmul` that is 3 to 18 times faster. The
   same blocks could be written in LLVM IR, without the tool; we did not try.
3. Leave the GPU until decision 1, or until arrays can stay on the card (artex-q54.3).

## To run it again

The tools can be unpacked without installing them. On Ubuntu, in a new directory `$D`:

```bash
(mkdir -p "$D/debs" && cd "$D/debs" && apt-get download mlir-21-tools libmlir-21 llvm-21 lld-21 liblld-21)
for d in "$D"/debs/*.deb; do dpkg -x "$d" "$D/root"; done
export LD_LIBRARY_PATH="$D/root/usr/lib/llvm-21/lib" MLIR_BIN="$D/root/usr/lib/llvm-21/bin"
bench/mlir/run.sh cpu     # or: gpu
export AX_MLIR_BIN="$MLIR_BIN"
AX_MLIR=cpu scripts/ax run bench/mlir/today.ax
python3 scripts/ax-array-fuzz.py 1 400 8
```
