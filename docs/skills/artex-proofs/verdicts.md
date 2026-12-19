# Reading an `ax verify` report

One line per obligation, then counts, `certs`, notes, and the `receipt`. Line kinds:
`callsite` (a callee's precondition at a call), `refine` (a postcondition), `assert`, `lemma`,
`decreases`, `loopinv`, `failures` (undeclared Failure operations: advice), `manual` (raw-memory
token walk), `cex` (with `AX_VERIFY_CEX=1`).

## Verdicts

| Verdict | Meaning | What to do |
|---|---|---|
| `PROVED [native, checked]` | built-in solver proved it; the certificate checker accepted the proof | nothing |
| `PROVED by z3 only` | only Z3 proved it; no certificate | report it as "by Z3 only"; try lemmas/asserts for a native proof |
| `PROVED [native, checked] modulo the lemma \`L\` (UNDECIDED), which is not proved` | true *if* `L` holds | prove `L`; until then the property is not proved |
| `PROVED [native, checked] (assuming termination — …)` | partial correctness of recursion | add `decreases e` on direct self-recursion |
| `REFUTED [native, checked] (…)` | false for some input the contract admits | find the input (below), fix code or contract |
| `UNDECIDED (a counterexample needs a value of \`n\` that no in-fragment \`where\` of \`f\` rules out …)` | an unconstrained parameter | add the true precondition |
| `UNDECIDED (… a value of \`len(xs)\` the prover cannot rule out …)` | a length is unknown (or may have grown) | bound it in a `where`; lists only grow, so upper bounds do not survive calls |
| `UNDECIDED (the native solver cannot decide it; z3 …)` | solver limit | linear facts via lemmas/asserts |
| `UNDECIDED (coefficient out of range …)` | a constant beyond 2^32 | smaller constants |
| `OUTSIDE PROFILE (<construct> at L:C — <row>)` | depends on something not modelled | restructure ([limits.md](limits.md)) or state the limit |
| `UNDECIDED (INTERNAL ERROR: …)` | a rejected certificate or a refutation that did not replay | a verifier bug: report it, do not work around it |

Exit status: 1 on any REFUTED, UNPARSED or INTERNAL ERROR; otherwise 0, and 1 with `--strict`
when anything is UNDECIDED or OUTSIDE PROFILE. The headline says which:
`ok` / `ok, with N UNDECIDED obligation(s) — not proved …` / `verify FAILED: …`.

Not reflected in the exit status: `failures … CAN FAIL` lines, and `manual … use of p after free`
lines from the raw-memory walk (a known gap).

## Finding a counterexample

The REFUTED line does not print the input. For a postcondition of a function whose parameters are
all `i64`, `AX_VERIFY_CEX=1 scripts/ax verify f.ax` adds a line such as

```
  cex        bad_abs: replayed x = 0 -> 0
```

(the input, and the value the function returned when `ax verify` ran it). For other refutations,
`scripts/ax verify --cert out.json f.ax` writes every certificate; a REFUTED certificate is
`["refuted", [[var, value], ..]]`. A REFUTED call site usually means a caller passes a value the
callee forbids (a literal, or a caller parameter whose `where` allows it).

## The receipt

The last line, for example:

```
  receipt    1 proved (checked), 3 assumed, 1 not proved — assumed: the unbounded-integer model; the lemma `nonempty` (UNDECIDED); the builtin model of `len`
```

- **proved**: PROVED with a checked certificate (including `modulo` lines, which then rest on an
  assumed item).
- **assumed**: what those proofs lean on and this run did not prove: always the unbounded-integer
  model; the builtin model of `len` when lengths are used; unproved lemmas, asserts, contracts
  and measures; termination of recursion without a measure; z3-only verdicts; raw-memory builtins
  a proved function calls; bookkeeping verdicts without a certificate.
- **not proved**: REFUTED, UNDECIDED, OUTSIDE PROFILE, UNPARSED, CAN FAIL.

`scripts/ax verify --receipt out.json f.ax` writes the receipt as JSON (`artex-receipt-1`): tool
binary hash and commit, flags, input hashes, oracle availability, and one record per obligation
with what it rests on. Quote the assumed items in your report.

## `ax verify --profile`

Prints the profile: what is inside (integers, Bools, `len` of a variable, linear arithmetic,
products through facts, `/` and `%` by constants, calls to pure integer functions and to
contracted functions, the statement spine, loops through invariants) and what is outside
(floats, strings, collection contents, record fields, function values, effects, an `if` used as a
value inside an expression, loops without invariants or with `break`, termination of loops and
mutual recursion).
