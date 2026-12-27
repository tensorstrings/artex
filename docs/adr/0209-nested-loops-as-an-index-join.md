# ADR-0209: Nested loops with an equality test as an index join

- Status: proposed
- Date: 2026-12-25
- Scope: `compiler/selfhost/join.ax`, its call at the end of `elaborate` / `elaborate_run`, the
  `ax algebra` report, `compiler/proofs/index_join.lean`

## Context

    for x in xs { for y in ys { if y.id == x.id && rest { body } } }

is a join, and it takes len(xs) * len(ys) steps. A database builds an index first. A compiler may do so
only if results, their order, effects, and the kind and place of a death stay the same.

**Theorem.** If a pass of the inner loop whose keys differ changes nothing, then running the passes of one
hash chain in order gives the same state, output and death as running all passes. It holds for any loop
body and any hash function. `compiler/proofs/index_join.lean` proves it with Lean 4, together with
the construction of the chains.

## Decision

A pass runs after `algebra` and `table`. For an outer loop `o` and an inner loop `g` it adds

    o$j(ix, ..)       the body of o; ix is 0 until an index is built; every caller enters here with 0
    g$j(next, i, ..)  the body of g, going on at next[i] and not at i + 1
    g$h(ix, i, ..)    builds the index, from the last place down to the first

1. **The original body runs at every place visited**, its own equality test included. So a hash collision
   costs one pass, and no replay is needed. Effects such as `print` in the body are allowed.
2. **The condition is checked on the elaborated loop.** The checker evaluates one pass with the first
   equality false. Every state variable must come out as it went in, by operations that cannot die.
   One side of the equality depends on the inner place, the other does not.
3. **Keys cannot change while the index is in use.** Nothing the outer loop runs, in any function it calls,
   may be a `set`, a performed effect, a handler, a lambda, a call of a function value, or a
   builtin that is not on a list. `push` is allowed: it changes no element that is there. `insert` is allowed when no
   key is read from a dict. If the inner list has grown, the index no longer fits and is not used.
4. **The index is built after one pass of the outer loop has run the original inner loop.** That pass
   evaluated every key with the program's own casts, so evaluating them again cannot die.
5. **A read either succeeds or ends the program.** So a key that was read once can be read again. `get` on a
   Str used to print an error and answer 0, and needed a test of its own; it now dies like the others
   (ADR-0128, correction of 2026-12-26).
6. **Kinds of keys.** All integers, or (native code only) all strings; otherwise no index is used. When
   the key of `x` is of another kind, the original loop runs for that `x`, except that an integer
   and a string are never equal.
7. **Real sizes decide.** An index is built when the inner list has at least 8 elements, more than 12 passes
   are left, and more than 400 comparisons are left. There is no estimate.
8. **Search and check are separate** (ADR-0046). `jn_facts`, `jn_make` and the library are trusted. The
   enumeration of loops and the limits in 7 are not: they decide only speed. `AX_ALGEBRA=0` turns
   the pass off.

9. **A program's own function under a builtin's name turns the pass off** (`az_own`). The generated code calls builtins by
   name and would reach the program's function. The same test now guards the memo tables (ADR-0205) and POWER (ADR-0194).

## Evidence

- `tests/join_tests.ax`: 41 programs on both evaluators and natively, pass on and off, with the
  number of joins that `ax algebra` must list. They cover order, duplicates, mixed kinds of keys, deaths in
  the body, in the rest of the test and in either list, growing lists, and 14 programs without a join. One more checks that large joins finish.
- `scripts/ax-algebra-fuzz.py 1000 2000 6 join`: 2000 random programs with 2907
  rewritten loops; 1066 end in an error, and 57 could not be compared. Output, exit code and position agree on
  native code, `eval.ax` and `prep.ax`.
- The first version of the pass failed both: 9 of the same 2000 programs and one test lost or gained the
  message of point 5. That is a fault the proof could not show, since the model had no such read.
- Three planted errors: a chain that loses a place, keys that may change between
  passes, and no check of what the loops run. The tests fail for each. The fuzzer (150 programs) finds the first (16)
  and the third (1), but not the second.

Measured 2026-12-25 on a shared 32-core x86-64 machine, native code, user time, best of 3, about
60 million comparisons per run without the pass. Building the lists is included. n outer and m inner records:

| n, m | records, integer key | records, string key | untyped rows, results collected |
|---|---|---|---|
| 20, 7 (never indexed) | 0.95 | 0.98 | 0.98 |
| 16, 16 (never indexed) | 1.02 | 1.00 | 1.05 |
| 30, 30 | 3.6 | 2.0 | 1.2 |
| 100, 100 | 9 | 7 | 3.8 |
| 1000, 1000 | 68 | 63 | 31 |
| 14, 1000 | 2.5 | 1.6 | 1.8 |
| 300, 300, all keys equal | 1.45 | 0.93 | 0.87 |

The figures are times without the pass divided by times with it. They vary by about 5 to 10 percent between
runs. 400000 by 400000 records with integer keys and 200000 by 200000 with string keys finish together within
a test limit of 20 seconds.

## Limits

- When every key is equal, the index is useless and its cost shows: up to 13 percent slower.
- The index holds about three words per inner element for integers, more for strings. One program that
  built 3000 indexes of 1000 elements peaked at 74 MB, against 2 MB without the pass.
- Refused today: an inner loop left early, a loop under an `if`, an equality that is not the first test, a
  start other than 0, `while` loops, float or Bool keys, `set` in the loops.
- The interpreter does not index strings: it has no silent test for a Str.
- Only one inner loop of each outer loop is rewritten.
- The proof is about a model of the two loops. That the generated code matches it is checked by tests.

## Alternatives

- *Replay* (ADR-0199) would need a pure body. Leaving out idle passes does not.
- *Sort and merge* loses the order, or sorts again.
- *Hash all keys, of any kind,* needs a hash that agrees with `==` on floats, lists and structs.
- *Estimated sizes* are the main cause of bad plans in databases, and are not needed here.
