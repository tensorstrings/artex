<!-- claude-opus-5.6 · 2026-12-24 · context: artex-9dz and artex-2go.1 — test units that import the
     compiler peaked at 5 to 8 GB, one at 23 GB. Proposed until the owner signs it. -->

# ADR-0188: Where the Toolchain's Memory Goes, and What We Stopped Allocating

- Status: proposed — implemented in the working tree
- Date: 2026-12-24
- Refines: ADR-0142 (the memory wall), ADR-0119 (the collector's defaults), ADR-0121 (the adaptive
  threshold), ADR-0169 (byte reads without strings)

## Context

`axc` and the unit sweep run with `AX_GC=0`, so every byte allocated stays until the process exits: the
peak of a phase is the sum of what it allocates, live or not. An allocation profile (sampled by bytes, by
call site) found four causes.

1. **A substring per byte of IR.** After emitting a test unit, `ax test` scans the IR text four times for
   markers. `substr(ir, i, n) == "..."` built a string at every position: about 0.9 GB per scan of a
   19 MB module, 3.5 GB in all. Every unit that imports the compiler paid it, which is why about twenty
   units clustered between 6 and 8 GB. Nested `concat` (every interpolation) likewise built each
   intermediate string.
2. **One process for everything.** The `ax test` driver parsed, emitted, then kept that heap while
   clang and the test program ran beside it.
3. **An interpreted compiler.** `dynarith_tests` had one argument the native checker refuses, so the
   whole unit, with the compiler it imports, ran on the interpreter: 23 GB. The interpreter itself listed
   the environment's keys, built two key strings and copied the environment per call and match arm.
4. **Repeated work in the front end.** The sources were lexed once for each checker and again for the
   emitter, `len(keys(decls))` ran per token, and the final join copied the module about twenty times.

## Decision

1. **A string that lives for one operation is not built.** `substr(h, s, l) == e` (and `!=`) lowers to
   `ax_rt_substr_eq`, which compares in place. A nest of `concat`s evaluates its pieces in order and calls
   `ax_rt_concat3/4/8` (since ADR-0297 `ax_rt_cat2/3/4/8`), which allocate once. The usual rule applies: a function, local or effect operation
   that owns the name keeps the plain call. Values, evaluation order and errors are unchanged.
2. **`ax test` is a driver and its phases are processes**: `test-scan` (the gates and the test names),
   `test-check` (names), `test-types`, `test-emit`, clang, the test program. The peak is that of the
   largest, not their sum. A phase that ends outside its protocol fails the run by name. The interpreter's
   refusals run once in `interp-test-gate`, not in the process that runs the tests. The name checks use
   one lex and one parse, in `ax check` too.
   *(2026-12-26: `test-types` is now part of `test-check`, and `interp-test-gate` part of the process that
   runs the tests, each on one parse; for `dynarithdyn_tests` the peak of `ax test` did not
   rise and that of `interp-test` rose by 6%. See the addition to ADR-0206.)*
3. **The interpreter pays for effect context only where there is one.** An environment that holds a
   multi-shot trail, frame or born set carries the key `$eff` (`ctx_put` is the only way to add one); a
   call from any other environment does not list its keys. The builtin class of a callee is memoized by
   its name, and a match arm of another constructor does not copy the environment.
4. **The front end shares one token list** between the checkers and the emitter, and the final join is
   eight ways.
5. **`bench/memory.py` is the measurement**: wall time, peak by process and phase, for the ledger and the
   compiler, cold, warm and after one edit. It rejects a sample with a wrong verdict, proof count or test
   count.

## Consequences

Linux, `AX_GC=0`, `bench/memory.py`, one run each on a shared machine; the largest `axc` process and wall time:

| measurement | before | after |
|---|---|---|
| emit the compiler | 3,126 MB, 7.6 s | 1,447 MB, 4.6 s |
| unit ad | 8,370 MB, 63 s | 1,085 MB, 48 s |
| unit diag | 8,111 MB, 53 s | 958 MB, 46 s |
| unit natdim | 7,692 MB, 54 s | 945 MB, 44 s |
| unit dynarith (now native) | 25,885 MB, 55 s | 858 MB, 31 s |
| unit acir | 2,826 MB, 13 s | 803 MB, 10 s |
| ledger test (interpreted) | 2,006 MB, 3.9 s | 1,555 MB, 3.4 s |

Over all 165 units, on the merged wave 3 tree: no process passes 1.62 GB (`dynarithdyn_tests`, which is
interpreted by design). Before, 59 of 160 units passed 2 GB. The table was measured before that merge, with a
page index in the collector that these uncollected runs do not use.

- The IR of a program that compares substrings or joins strings changes (fewer calls), so the seeds must
  be refreshed.
- `AX_GC=0` stays the sweep's setting. A collected run needs less memory but costs time per allocation,
  and running units collected by default also waits for the collector correctness fix found while
  measuring this (`verifywalk_tests` under `AX_GC=1`, handled separately). Half of the CPU time of a
  collected compile is the binary search that maps a word to its block; a page index for it is a separate
  change that follows that fix.

## Alternatives not taken

- **A memory cap, or splitting units**: hides the allocation instead of removing it.
- **Phase arenas** (ADR-0067): the phases that mattered are now processes, which free everything on exit
  with no rule about what may escape.
- **One allocation per string** (header and bytes together): would remove about half of the remaining
  blocks, but touches every place that reads a string's buffer. Left for later.
