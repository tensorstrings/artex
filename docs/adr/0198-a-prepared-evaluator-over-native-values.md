# ADR-0198: The interpreter prepares a program into native closures over native values

- Status: Accepted (owner ruling 2026-12-25, bead artex-2p7y)
- Date: 2026-12-25
- Tags: interpreter, effects, performance, ADR-0045, ADR-0085, ADR-0139, ADR-0150, ADR-0152, ADR-0193
- Supersedes: the sentence of ADR-0150 that the JIT is the answer to interpreter speed

## Context

`eval.ax` walks the syntax tree and looks names up in dictionaries. It was 1,000 times slower than native
code on simple loops. A program runs there when the native compiler refuses its effect shape, so the slow tier
is part of ordinary use. ADR-0150 left it alone and named the JIT as the answer. The JIT compiles only
functions over integers, and the programs that need this tier are the ones it cannot compile.

A prototype ([prep-prototype.md](../research/prep-prototype.md)) prepared a small subset into closures and
ran it 31 to 63 times faster. The owner ruled that this replaces the walker, in stages.

## Decision

1. **`prep.ax` runs interpreted programs.** It walks each function body once and returns a native closure
   `fn(frame) -> value`. Values are the native tagged words, so an interpreted list is a native list.
2. **`eval.ax` stays as the reference.** It defines the behaviour, and it runs whatever `prep.ax` refuses.
   `axc interp-run`, the interpreter side of `ax run` and `ax test`, and programs built with the interpreter
   embedded all go through `prep.ax` first, and so does each line of the REPL.
3. **Refusal happens at preparation**, before anything runs, with a position and a reason, for every function
   the entry can reach. `ax test` decides it for each test separately.
4. **`AX_INTERP=eval` forces the reference. `AX_INTERP=prep` forbids it**: a refusal is then an error with exit
   status 3. The differential tests use both, so a silent fallback cannot pass as agreement. `AX_JIT=1` also
   selects the reference, because the JIT is part of it.
5. **No second copy of a message.** Only the successful cases of an operator or builtin are written in
   `prep.ax`. A death goes to `eval.ax`'s own function, on converted operands.

## Frames, and why they can be pooled

A frame is one block of slots: the effect context, a free-list link, parameters, copied captures, locals.
Reusing frames is what makes calls cheap; the prototype failed the mark on `fib` without it. Reuse is safe
under one rule:

> **Nothing ever holds a frame.** A lambda, and the body of a `with` whose handler can run it again, copy the
> slots they mention when they are made, and run in a frame of their own.

Names are never assigned after they are bound (`var` is compiled away before this point), so a copy is as good
as the original. A function can therefore give its frame back when it returns, by a value, an abort or a
death, whatever it captured. No analysis decides which functions may pool.

A free frame keeps its old slots until its next use, so the last values a function saw can stay alive.

## Effects

The effect context is a value that never changes: the handler stack, and the frame of each `with`. A closure
keeps the one it was made in and fills gaps from its caller (ADR-0139). A tail-resumptive clause is a call.
Any other clause leaves the body by a signal, and `resume` runs the body again on the recorded trail, with the
rules of ADR-0193. A signal is the raw word 8, which no value is; each node passes it straight out.

## Coverage

Covered: the whole language, floats, dicts, `break` and `continue`, `assert`, `panic`, `exit`, file and
process I/O, Casts, regions, all effect forms, f32 arrays held in other values, raw memory and foreign calls
(`mem_*`, the loads and stores, `tag`, `untag`, `is_null`, `arrf_at`, `cell_val`, the `sys_*` calls, `dlopen`,
`dlsym`, `call3`, `call6`). [ADR-0207](0207-raw-words-in-the-prepared-evaluator.md) says how a raw word is kept
apart from a value and from the evaluator's own marks. `call_sgemm` dies when it is reached, as in `eval.ax`.

Refused, and so run by `eval.ax`: only what no checked program has. That is an unknown function or operation, a
wrong number of arguments, a `main` with parameters, and source that did not parse. The REPL checks nothing, so
it meets these.

## Measurements

Ryzen 9 7950X, shared with other jobs (load 10 to 18). Run time in milliseconds without process start or parsing,
minimum and (median) of 7 interleaved rounds, 3 for `eval.ax` on the list. Collector on, `AX_ALGEBRA=0` so that
no loop becomes a closed form. The pass mark was 20 times. `tests/prep_bench.ax` runs the programs in
`tests/prep/bench/`. Native is the whole process, minimum of 30.

| Program | `eval.ax` | `prep.ax` | Ratio of minima | Native |
|---|---|---|---|---|
| 1M-iteration `while` | 1483 (1773) | 23.7 (27.1) | 63 | 1.4 |
| `fib(27)` | 443 (557) | 7.5 (12.4) | 59 | 1.1 |
| fill and sum a list of 1M | 11334 (12354) | 53.2 (55.0) | 213 | 6.8 |
| 300k capturing lambdas, made and called | 1301 (1424) | 47.5 (49.0) | 27 | 16.5 |
| handler that resumes twice, 14 choices (16,384 leaves) | 1289 (1325) | 16.2 (16.6) | 79 | 8.5 |

The replaying handler first ran 13 times faster and missed the mark: every operation built lists to look for
enclosing frames that record it. It now looks first and builds them only when there is one.

Preparing takes 24 to 78 microseconds for these programs. The interpreter's front-end checks run before both
evaluators and are not faster. For a program that imports the type checker they take about 10 s and dominate:
the whole run goes from 12.8 s to 10.9 s.

## Tests

- `compiler/selfhost/tests/prep/diff.sh` (in `ax-test.sh`): programs, deaths, refusals and a dying test unit, on both
  evaluators; output, error output and exit status must be equal. The raw-memory programs also run without a
  collector, and one that keeps values only in raw memory runs with a collector that works all the time. Two REPL
  sessions must print the same on both.
- `scripts/ax-tier-fuzz.sh` has a `prep` tier. It must agree with the reference exactly, and a refusal of a
  generated program is a finding.

## Consequences

- `eval.ax` must keep every rule, since it is the reference. A new construct is added to both; until then
  `prep.ax` refuses it by name.
- Replay is still quadratic in the number of performs (artex-yona).

## Alternatives

- **Widen the JIT.** It needs clang in the process and a type for each value. It does not help effects.
- **Speed up `eval.ax`.** Its cost is the dictionary environments and boxed values, which are its design.
- **Drop `eval.ax`.** Then nothing independent checks `prep.ax`.
- **Decide per function whether frames may be pooled.** It needs an escape analysis that must be right.
  Copying at capture needs none.
