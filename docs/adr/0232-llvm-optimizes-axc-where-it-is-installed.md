# ADR-0232: LLVM optimizes axc where it is installed

- Status: Accepted
- Date: 2026-12-27
- Tags: build, performance. Amends ADR-0219 and ADR-0224 (how axc itself is built)

## Context

Since ADR-0219 our own backend builds axc. It has no optimizer, so every `ax check`, `verify`, `build` and interpreter
start took 1.4 to 1.7 times as long as before. Users wait for these every day; axc is built rarely. LLVM is there in most
cases, because the first build needs its `lli`.

## Decision

1. A full `scripts/rebuild-native.sh` that finds LLVM's `opt` and `llc` compiles gen2's IR and the runtime with them and
   leaves that program as `axc`. No C compiler and no linker runs: `link.ax` or `macho.ax` puts it together.
2. The fixpoint is proved as before with the axc of our own backend. The optimized one must then emit gen2 too, byte for
   byte, or the build fails.
3. Without `opt` and `llc`, with `AX_AXC_OPT=0` and with `--dev`, axc stays as our backend made it.
4. The level is `-O2 -force-attribute=optsize`: `-O2`, with every function marked to be kept small. LLVM after 22 refuses
   `-Os`, which means nearly the same. The result is kept under the hash of what it was made from.

## Evidence

x86-64 Linux, CPU time, the same IR:

| | our backend | LLVM -O2 for size | LLVM -O2 |
|---|---|---|---|
| `check apps/ledger` | 0.290 s | 0.184 s | 0.182 s |
| `verify apps/ledger` | 1.362 s | 0.983 s | 0.992 s |
| emit the compiler | 6.28 s | 4.33 s | 4.35 s |
| size of axc | 4.9 MB | 3.5 MB | 3.9 MB |

A full rebuild takes 37 s instead of 29 s, as LLVM works beside the other stages, and 29 s when the compiler did not change.

## Consequences

- LLVM is trusted for the axc in use, as it was before ADR-0219. The check in decision 2 covers what axc does when it
  compiles itself, not every path. `ax-own-test.py` still tests the code of our own backend.
- A build without LLVM gives the axc of our own backend. The full gate therefore runs one of its two rounds of tests with
  each: the build keeps that axc as `axc_own`.
- Programs are still built by our own backend unless `--backend=llvm` is given.
