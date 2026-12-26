# ADR-0213: Fast f32 loops in LLVM IR, and matmul through MLIR as an option

- Status: Proposed (both parts are implemented; the owner has not ruled)
- Date: 2026-12-26
- Tags: codegen, arrays, MLIR, ADR-0051, ADR-0068, ADR-0116, ADR-0136, ADR-0147, ADR-0154
- Beads: artex-q54, artex-q54.1; open: artex-q54.2, artex-q54.3, artex-q54.5
- Measurements: `docs/research/mlir-arrays.md`

## Context

Artex boxed every element of an f32 array and tested every array word at every read, so clang could not
vectorize its loops: `a + b` took 50 to 70 ns for each element, against .06 for the same loop in C. The
question was whether MLIR, which ADR-0068 allows "where a dialect fits better", is the cure. It is not, for
plain loops: clang is as good. It is for the exact matrix product, by cutting it into blocks.

## Decision

### 1. Fast loops in plain LLVM IR, on by default (`compiler/selfhost/floop.ax`)

- A function that calls itself in tail position (every `for` and `while` is one) and reads or writes f32
  elements gets a **fast loop** in front of its ordinary body: raw integer indexes, unboxed doubles, plain
  loads and stores.
- **The guard.** The fast loop starts only if every array is a raw buffer (not a List, not a handle), every
  number has the kind the loop needs, every index is between 0 and a limit under which no integer operation
  can trap, and no array that is written is also read.
- **The bail.** A bounds check stays in the loop unless the loop's own condition proves it. When a check
  fails, the loop writes its variables back, and the ordinary body repeats the iteration and dies as it
  always did. So there is one place that dies, with one message and one position. Repeating an iteration is
  harmless, because the loop reads nothing that it writes.
- **Fusion.** A tree of two or more `+ - * /` over array variables becomes one loop, which rounds to f32
  after every operation, as the separate loops did.
- Sums keep their order. No fast-math flag and no vector type is emitted; clang vectorizes the scalar loop.
- `AX_F32_LOOPS=0` turns it off. AX_MEMORY=manual-debug does too, because it must see every access.

### 2. `AX_MLIR=cpu`: std's matmul through MLIR, off by default (`compiler/selfhost/mlir.ax`)

- For `ax build`, `ax run` and `ax test`. The compiler writes MLIR text and runs `mlir-opt`,
  `mlir-translate` and clang as programs. It recognizes `matmul` by its definition, not by its name.
- An explicit request is never ignored: missing tools, a version other than LLVM 21, an unknown value,
  `AX_MLIR=gpu` and AX_MEMORY=manual-debug are refused by name before anything is built.
- The elementwise half of the first prototype is removed: part 1 is as fast, without a tool.

### 3. No GPU in the compiler yet

It needs arrays that stay on the card, or permission to sum in f32 (artex-q54.3).

## Consequences

- Programs without f32 arrays compile to the same LLVM IR, byte for byte.
- An array program's build takes about 0.04 s longer, for the second form of its loops.
- Lists and handles used as arrays are as slow as before.
- Not covered, and as slow as before: `%` on arrays, loops that call a closure (`vec_tabulate`, so also
  `relu`, `transpose` and the outer loop of `matvec`), loops that update an array in place, and `min`,
  `max` or math functions inside a loop.
- MLIR 21 is an optional tool beside clang. Pass names change between releases, so each new LLVM needs the
  pass list in `mlir.ax` checked again. The MLIR kernel is compiled for the building machine
  (`$AX_MLIR_CPU` names another).
- `scripts/ax-array-fuzz.py` holds the two parts to both interpreters and to the old path. It runs in
  `scripts/ax-test.sh`, with one planted error.

## Alternatives

- **Unbox in place**, without a second form: the tag test of each array read must stay in the loop, because a
  store could change the word it reads. Clang then cannot vectorize.
- **Elementwise code through MLIR**: the same speed as part 1 in every size measured.
- **OpenBLAS** (`matmul_blas`): about 2.5 times faster than the MLIR kernel on one thread, but it sums in f32
  and in another order, so its results differ.
- **Blocks for `matmul` in LLVM IR or in Artex**: possible, and it would remove the need for MLIR on the CPU.
  Not tried.
