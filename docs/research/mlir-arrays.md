# What MLIR gives Artex for array code

Bead artex-q54, 2026-12-25. The proposed decision is ADR-0213. The files are in `bench/mlir/`.

## Answer

1. **Elementwise loops and sums: MLIR gives nothing over clang.** A plain C loop is as fast. Artex is slow
   there because its loops box and test every element, and clang cannot vectorize them. The cure is a clean
   loop in the LLVM IR that Artex already writes (artex-q54.1). Do this first.
2. **Matrix product and chains: MLIR helps on the CPU.** The exact product runs about twice as fast as the
   best simple C loop. A chain of operations becomes one loop, which is 3 to 30 times faster than one loop
   for each operation.
3. **GPU: not yet.** The results are equal bit for bit, but copying the arrays costs more than the card saves,
   or leaves no gain over 8 CPU threads.

The prototype is `AX_MLIR=cpu`, off by default. Against Artex today it is about 30 to 45 times faster on `a + b`,
150 times on a chain of four operations, and 600 to 1,900 times on `matmul`. Most of that is the clean loop,
not MLIR.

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

### Artex, today and with the prototype

Nanoseconds for each element, or for each multiply-add. `bench/mlir/today.ax`:

| kernel | today | `AX_MLIR=cpu` |
|---|---|---|
| `a + b` | 55 to 70 | 1.5 to 2.0 |
| chain | 217 to 252 | 1.4 to 1.9 |
| dot product (not touched) | 37 to 57 | 35 to 39 |
| `matmul`, m = 16 | 68 to 76 | .11 to .12 |
| m = 64 | 68 to 76 | .054 to .060 |
| m = 250 | 68 to 76 | .038 to .043 |

Elementwise code stays far from the .03 to .5 of the bare kernel. Our guess is the cost of new memory for
each result; we did not test this. A small build takes 0.6 s instead of 0.24 s.

An earlier schedule handled the left-over rows with masked vectors. It needed 1.24 to 1.38 at m = 64. Taking
those rows one at a time removed the problem, but we did not find its cause.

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

## What the prototype does

`compiler/selfhost/mlir.ax` handles one expression of `+ - * /` over f32 array variables, and std's
`matmul`. It writes MLIR text and runs `mlir-opt`, `mlir-translate` and clang. The hooks in `llvm.ax` are
about 20 lines. A kernel runs only when all its arrays are raw buffers; otherwise the original expression
runs, with its checks and its deaths.

`scripts/ax-mlir-fuzz.py` compares the interpreter, the plain build and the `AX_MLIR=cpu` build on random
shapes and values: NaN, infinities, -0.0, tiny values, empty arrays. 407 programs agreed. With an error put in
on purpose, 19 to 56 of 67 programs failed, so the test notices.

Limits:

- It does not fuse across `let`, does not use threads, and leaves sums alone.
- A kernel is compiled for the machine that builds it; `AX_MLIR_CPU` names another.
- The bits inside a NaN are not promised to be equal.
- MLIR's pass names change between releases, so only version 21 is accepted.

The test also met two older bugs of Artex, which have nothing to do with MLIR: artex-q54.4 and artex-q54.5.

## Recommendation

1. Write clean f32 loops in plain LLVM IR (artex-q54.1). Every user gains, with no new tool.
2. Keep `AX_MLIR=cpu` as an option for `matmul` and fusion. After step 1, measure again whether the elementwise
   half is still worth keeping.
3. Decide whether the language should offer a sum without a fixed order. It is worth 4 to 10 times on
   dot products, and it is the key to a fast GPU product (artex-q54.3).
4. Leave the GPU until that decision, or until arrays can stay on the card (artex-q54.3).

## To run it again

The tools can be unpacked without installing them. On Ubuntu, in a new directory `$D`:

```bash
(mkdir -p "$D/debs" && cd "$D/debs" && apt-get download mlir-21-tools libmlir-21 llvm-21 lld-21 liblld-21)
for d in "$D"/debs/*.deb; do dpkg -x "$d" "$D/root"; done
export LD_LIBRARY_PATH="$D/root/usr/lib/llvm-21/lib" MLIR_BIN="$D/root/usr/lib/llvm-21/bin"
bench/mlir/run.sh cpu     # or: gpu
export AX_MLIR_BIN="$MLIR_BIN"
AX_MLIR=cpu scripts/ax run bench/mlir/today.ax
python3 scripts/ax-mlir-fuzz.py 1 400 8
```
