# ADR-0286: SHA-256 with the instructions of the CPU

- Status: Accepted (2026-12-29)
- Tags: std library, native code, own backend
- Code: `cpusha.ax`, `lib/std/sha.ax`, `ow_bytes` in `own.ax`
- Tests: `sha_tests.ax`, `scripts/ax-own-test.py --part forms`

## Context

x86-64 CPUs since 2016 (Intel, not all) and 2017 (AMD) and every arm64 Mac have instructions for SHA-256. They are five to six times as fast as plain C here.
Artex has no vectors, and our backend had no such instructions. The compiler itself hashes packages with `std::sha` and is built by an old seed, which
knows no new builtin.

## Decision

`std::sha` has a private function `std__sha__cpu(state, text, from, n)` that only calls the plain `std__sha__blocks`. When `llvm.ax` emits a function with this
name, these types and this body, it writes something else: test the place, copy the state, and call machine code. That code comes from `cpusha.ax`
as the bytes of a function without a frame, in the IR (`naked`, `.byte ..`). LLVM's assembler places them; our backend reads that one form.

- On x86-64 `cpuid` is asked once, at the first hash; the answer is kept in a global. Without the instructions `std__sha__blocks` runs.
- A Mac always has them, and nothing is asked. There is no Linux on arm64 among our targets.
- Both functions carry names of the form `std__sha__..`, which the resolver keeps for names of `std`. With plain names a program's own `cpu_sha256` was
  taken for this one and gave wrong answers, and the library lost its fast way when a program had a `sha_blocks`.
- The interpreters and the seed run `std__sha__blocks`. They know nothing of this.

| Bytes | |
|---|---|
| in a program that hashes | 1.8 KB: 863 bytes of machine code (arm64: 584), 256 of them constants, and what is around it. The plain way in `sha.ax` is larger: see below |
| in a program that does not | 0 |
| in the compiler | 5 KB for `cpusha.ax`, about 14 KB for the larger `sha.ax` that it uses itself |

## Alternatives

| Way | For | Against |
|---|---|---|
| **vectors as builtins** (`v_load`, `v_sha256rnds2`, ..) | one tool for AES, CRC, base64, text search | a new kind of value: type checker, both interpreters, tags, spills and registers in two backends; the seed cannot compile `sha.ax`. Tens of KB. Through memory, without vector registers across operations, it would not be fast |
| a builtin `sha256_blocks` | no name that the compiler knows | the seed cannot compile it, so `lockfile.ax` would need a second SHA-256; each interpreter needs one too |
| machine code in the library, through `mmap` and `call3` | no change to the compiler | a page that is writable and runs; not allowed on a Mac without a right; not `pure` |
| recognise the algorithm in any code | works for everyone's SHA-256 | fragile, and nobody can see why it is fast or not |

AES or CRC-32 can go the same way: a plain function in the library, the bytes in the compiler. With three or four of them, vectors are the better way.

## The interface

- `sha256(s)` as before, and `sha256_raw(s)` for the 32 bytes.
- `sha_new()`, `sha_add(h, s)`, `sha_hex(h)`, `sha_raw(h)`: a hash in pieces. It is a value and not a machine: `sha_add` answers a new one, so
  a common start is hashed once. Only the rest of less than 64 bytes is copied.
- `hmac_sha256(key, s)`.
- All of them take a `Str`, and a `Bytes` through `to_str(b)`, which costs nothing. Taking `Bytes` themselves would need `std::bytes`, and that uses
  `std::option`. A program (and the compiler's own tests) with a `Some` of its own cannot use a module that brings another one.

SHA-512, SHA-1 and MD5 are not there. Each would be as much plain code again.

## Consequences

- Long texts (64 MB): 2,308 MB/s with our backend, 2,300 with LLVM, OpenSSL 2,237, `sha256sum` 1,305 (it reads a file). OpenSSL uses the same
  instructions, so there is nothing more to gain. At 16 KB we reach 85 % of OpenSSL, at 1 KB 40 %.
- Short texts: OpenSSL is about 7 times as fast for 16 to 64 bytes. There the time goes into the lists and strings around the block, and most of it into the 64
  digits of the answer.
- The plain way is written out for 64 rounds: 6 KB more in each program that hashes than with a loop, and a third faster. Such a program grew by 11.5 KB with
  our backend (108 to 120 KB) and 6 KB with LLVM (110 to 116 KB).
- The arm64 code has the right bytes (compared with LLVM's assembler) and gave the right answers in a simulation of its instructions. It first runs on a Mac in CI.
