# What a green result means

Measured on 2026-12-19 against commit `e65c34a`, with `axc` rebuilt from that commit by
`scripts/rebuild-native.sh` (fixpoint byte-for-byte). Five compiler lanes were changing the
compiler while this was written. Treat every line as true of `e65c34a` only, and re-measure after
a guarantee changes (ADR-0174 says how).

**Update (artex-820.1):** `ax check` now rejects probes `e09` and `e09b` with
`AX0005` at the parameter type. The historical results below predate this fix.
See [which declarations are checked](../reference/types.md#dyn).

Every claim below is backed by a probe (a small program run on both tiers, kept in
[`probes/`](probes/), outcomes in [`probes/EXPECTED.md`](probes/EXPECTED.md)), by a gate, or by a
decision record. "Not measured" means what it says.

Two companion pages go deeper:

- [`trusted-base.md`](trusted-base.md): what you must trust for these results to mean anything,
  item by item, with sizes and what would catch a bug in each.
- [`threat-model.md`](threat-model.md): what the guarantees are meant to hold against, what is out
  of scope, and the table of known holes.

## The short version

Artex gives you checks at three times: when you compile (`ax check`), when you ask for proofs
(`ax verify`), and while the program runs (the floor: overflow, division, bounds, missing keys and
`Dyn` boundaries die named). None of the three covers the others. A program can pass `ax check`,
get `ok` from `ax verify`, and still die at run time with a named error. That is the design: the
run-time floor is the backstop the proofs do not yet remove (ADR-0154, ADR-0167).

## Each thing the toolchain can say

### `ax check` prints `ok`

**Establishes:** the program parses; names resolve; declared types, effect rows, usage grades
(`lin`, `aff`, `gr[n]`), `pure fn` rules and loop invariants check. Two values whose static types
are both known and differ are a compile error.

**Does not establish:** anything about `Dyn` values (they are checked when the program runs, and
only shallowly), that every operation has a handler (one reached through a function without a
`performs` clause or a lambda passes `ax check` and dies at run time), that a type
name you wrote exists (a misspelled one, `x: Strng`, is accepted and checks nothing, probe
`e09b`), that the program
terminates, or that it is memory-safe under every build. The known places where `ax check` says ok
and the program does something wrong are in the holes table of
[`threat-model.md`](threat-model.md#known-holes).

### `ax verify` line: `PROVED [native, checked]`

**Establishes:** the built-in solver proved this obligation, and the separate certificate checker
(`cert.ax`, 672 code lines) accepted its proof. The obligation is about the source as the verifier
models it: unbounded integers, and "whenever the function returns normally".

**Does not establish:** that the function cannot trap, loop or die. A proved
`result > x` still overflows at `x = 2^62 - 1`:

```artex
fn inc(x: i64 where x >= 0) -> i64 where result > x { x + 1 }
// ax verify: refine inc: `result > x` — PROVED [native, checked]
// ax run of inc(4611686018427387903): error: integer overflow in `+` (both tiers, probe h08)
```

It also does not establish that the obligation is the right one. The obligation is built by the
walk in `verify.ax`, which nothing checks; a wrong obligation gets a good certificate
([trusted-base.md](trusted-base.md#2-the-obligation-walk-verifyax)).

### `PROVED by z3 only`

**Establishes:** the built-in solver could not decide it; Z3, run as a subprocess, said the
negation is unsatisfiable. No certificate exists for it.

**Does not establish:** anything checked inside Artex. You trust Z3 and the SMT-LIB translation in
`smt.ax`. The receipt lists every such verdict under "assumed". On a machine without Z3 the same
line reads UNDECIDED; `ax verify --no-z3` shows what the built-in solver alone proves.

### `PROVED [native, checked] modulo …`

**Establishes:** the proof is sound *if* the named contract, lemma, `assert` or measure holds.
That item is not proved in this run (its own verdict is shown in brackets).

**Does not establish:** the property. It is not counted as proved, and the receipt lists the named
item under "assumed". Fix the named item, do not ignore the word.

### `PROVED [native, checked] (assuming termination …)`

**Establishes:** partial correctness of a recursive function: if every recursive call returns, the
postcondition holds.

**Does not establish:** that it returns. Add `decreases e` on direct self-recursion to remove the
label. Mutual recursion keeps the label even with measures (probe `v09`).

### `OUTSIDE PROFILE (<construct> at L:C — <row>)`

**Establishes:** the obligation turns on something the declared profile `artex-verify-1` does not
model (a record field, a string, a list element, a call through a function value, an effect, a
loop with no invariant). `ax verify --profile` prints the profile.

**Does not establish:** anything about the property. Exit status 0; `--strict` fails on it. One
misclassification seen: an obligation over `get(xs, 0)` reads UNDECIDED with a reason about
`len(xs)` instead of OUTSIDE PROFILE (probe `v07`).

### `UNDECIDED (<reason>)`

**Establishes:** inside the profile, neither proved nor refuted. The reason says why: an
unconstrained value (add a `where`), a length, an unproved lemma, a solver limit, a coefficient
beyond 2^32, or Z3 absent or disabled.

**Does not establish:** that the property is false or true. Exit status 0; `--strict` fails on it.

### `REFUTED [native, checked]`

**Establishes:** the obligation is false: the solver found a concrete integer input that the
contract admits and that breaks it, and the checker re-evaluated that input. For a postcondition of
a function whose parameters are all `i64`, `ax verify` also runs the function on the
counterexample; if the run does not break the postcondition the verdict is withdrawn as an
`INTERNAL ERROR` (the replay check, ADR-0164).

**Does not establish:** that the program misbehaves on a real input. If the obligation was built
wrong, the refutation is of the wrong obligation; the false REFUTED verdicts found on 2026-12-13 in
the ledger application were exactly this. Call-site, `assert` and lemma refutations, and functions
with a non-`i64` parameter, are not replayed. REFUTED and UNPARSED exit 1.

### The headline: `ok`, `ok, with N UNDECIDED …`, `verify FAILED: …`

A bare `ok` means every obligation printed was PROVED. It can still rest on things the run did
not prove: a `PROVED by z3 only` line, a recursion "assuming termination" (probe `v08` prints a
bare `ok`), the unbounded-integer model. The receipt line names them. `ok, with …` means some
obligations were not proved. `verify FAILED` means a refutation, an unparsed
predicate, a rejected certificate or a withdrawn refutation (INTERNAL ERROR). Two things do not
change the headline: a `CAN FAIL` failure-surface line, and a `manual … use of p after free` line
from the raw-memory token walk (probe `m02`, artex-biky open). Read the lines, not only the
headline.

### The `receipt` line and `ax verify --receipt out.json`

**Establishes:** a summary of this run: how many obligations were proved with a checked
certificate, what those proofs rest on without this run proving it (named: the unbounded-integer
model, the builtin model of `len`, unproved lemmas, termination, z3-only verdicts, raw-memory
builtins), and how many were not proved. The JSON records the `axc` binary's SHA-256, the git
commit of its checkout and a dirty flag, the flags, and the SHA-256 of the entry file and of the
resolved unit.

**Does not establish:** anything about a different binary or source. The commit is read from the
checkout at run time; a copied binary reports none. Hypotheses the solver dropped are in `--cert`,
not in the receipt.

### `std::mc`: `HOLDS`

**Establishes:** every state reachable from the given initial states through the given `next`
function was generated and checked within the caps, and the predicate held in each.

**Does not establish:** anything about your real code. It is a statement about the machine you
wrote for the checker and the instance you gave it (two processes, a buffer of three):

```artex
// mc_check([start], next, [["mutex", mutex]], mc_opts())   -> HOLDS mutex (3 states, ...)
// says: this next() over these states never breaks mutex. It says nothing about the
// lock implementation in your program unless next() is that implementation.
```

There is no fairness, so liveness answers are about all runs including unfair ones.

### `std::mc`: `VIOLATED`

**Establishes:** a reachable state of the machine breaks the property; the trace is a shortest
path to it (breadth-first). For liveness, a lasso: a run that avoids the goal forever.

**Does not establish:** that the real system has the bug, unless the machine models it faithfully.

### `std::mc`: `BOUND`

**Establishes:** a cap (states, depth or time) stopped the search. Not a proof. Never read it as
HOLDS.

### `ax test`: "N passed, 0 failed" and `all tests passed`

**Establishes:** the file passed the checker, except for the use of private and unimported names,
and each selected `test_*` function returned 0 on the tier it ran on. If the unit could not be
compiled natively, it ran on the interpreter after a `note:` line. A file with an
`ax:test-unchecked` line did not pass the checker; its `note:` line says so.

**Does not establish:** the other tier's answer (run `axc interp-test` to see it; the suite's
difftier gate does this for the repository's own units, with 11 units quarantined), or anything a
test does not check.

### A program ran and did not die

**Establishes:** on this input, on this tier, no floor check fired: no overflow, no division by
zero, no index or key miss, no failed `Dyn` boundary check.

**Does not establish:** that its answer is right (see the holes: a `u8` inside a declared tuple
is not range-checked), or anything about memory.
The historical region escape `m01` now fails with `AX0032`, but [some escapes
remain unchecked](../reference/stdlib.md#stdregion). Native builds retain ordinary heap
allocations by default. Manual mode can reclaim region arenas. A program that ran fine on
a small input can run out of memory on a large one
(300,000 short lists: 29.9 MB without the collector, 11.2 MB with it, probe `h27`). A stack
overflow is a bare `SIGSEGV`, exit 139, on both tiers (probe `h29`).

### `ax check --native` prints `ok: … compiles natively`

**Establishes:** no effect region forces the interpreter; `ax build` will produce native code for
the whole program.

**Does not establish:** speed, or that the program is correct.

### A named death (`error: …` with a position, exit 1 or 101)

**Establishes:** the floor caught a partial operation and stopped the program instead of answering
a wrong value. The same text and exit code on both tiers, for every class probed except the two
noted in the holes table (a tuple index past the arity and a wrong-arity function value print no
position natively).

**Does not establish:** where the bug is. The position is where the check fired.

## What is deliberately not claimed

- No theorem about the gradual, graded core has been stated, let alone proved (VISION §3).
- Nothing proves that the emitted code implements the semantics the verifier models.
- Nothing proves that the native tier and the interpreter agree; the difftier gate compares them
  on the repository's test units.
- Side channels, timing and concurrency beyond the eager nursery are out of scope.
