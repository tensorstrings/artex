# ADR-0238: Programs of both backends use the runtime LLVM compiled

- Status: Accepted
- Date: 2026-12-27
- Tags: performance, toolchain, ADR-0212, ADR-0219, ADR-0232
- Beads: artex-quas

## Context

A program is put on a runtime that `scripts/rebuild-native.sh` compiled beforehand. There were two: one made by our own
backend for the default build, and one made by LLVM for `--backend=llvm`. More than half of the time of a program that
works with texts and dicts is spent in the runtime. ADR-0232 already uses LLVM for axc itself where it is installed.

## Decision

1. Where LLVM's `opt` and `llc` were there when axc was built, programs of both backends use the runtime they made.
   Nothing runs LLVM when a program is built.
2. That runtime is compiled for size, `-O2 -force-attribute=optsize`, because every program carries it.
3. Without LLVM, and for programs that embed the interpreter, the runtime is the one of our own backend, as before.
   On Apple Silicon nothing changes yet.

## Evidence

x86-64 Linux, best processor time on a shared machine:

| | runtime of our own backend | LLVM, `-O2` | LLVM, for size |
|---|---|---|---|
| ledger, own backend | 0.116 s | 0.080 s | 0.083 s |
| `dict_str`, own backend | 0.374 s | 0.219 s | 0.247 s |
| ledger, LLVM backend | | 0.051 s | 0.052 s |
| the runtime on disk | 107 KB | 116 KB | 91 KB |

The columns come from several runs, so differences under 10% mean nothing.

## Consequences

- Programs are 16 KB smaller with our own backend and 24 KB smaller with LLVM.
- How fast a program runs now depends on whether LLVM was installed when axc was built. What it computes does not.
- The two rounds of the full gate use different runtimes: the copy, which already has the axc of our own backend, loses
  the runtime of LLVM. `ax-own-test.py` still names the runtime of our own backend.
