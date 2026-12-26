# ADR-0183: Generated Programs Compare the Execution Tiers

- Status: proposed (implemented as `scripts/ax-tier-fuzz.sh`; bead artex-58f.3)
- Date: 2026-12-24
- Relates to: ADR-0152 (two tiers agree or die named), ADR-0177 (`std::prop`), ADR-0029 (the
  bytecode VM), ADR-0166 (`--native-only`)

## Context

The difftier arm of `scripts/ax-test.sh` compares the tiers on the test units people wrote. A
disagreement on a program nobody thought of is not found, and a program that falls back to the
interpreter compares the interpreter with itself.

## Decision

1. **A program is a `std::prop` value.** `compiler/selfhost/tests/tierdiff_gen.ax` builds
   well-typed programs from the choices `std::prop` records, so minimization, replay tokens and
   seeds are the library's. Programs are asked for by type, and a refusal by `ax check` is counted;
   more than 5% fails the run.
2. **Each program is its own process on each tier:** native, native with the collector (threshold
   200 bytes), the interpreter, and the bytecode VM. Printed lines, exit status and the kind of
   death are compared; between native and the interpreter the whole message and its position too.
3. **A tier that did not run the program is not a pass.** Native builds use `--native-only`; a
   refusal is itself a finding. A collector build must contain the collector, and the run fails if
   it collected in fewer than a quarter of the programs. The VM is driven from outside
   (`tierdiff_vm.ax`), which refuses a builtin the VM does not know, and the run fails if it ran
   fewer than a fifth.
4. **Agreement on a crash is a finding.** The tiers share one runtime, so a generated program that
   every tier ends with a signal, a hang, out of memory or an unknown message is reported.
5. **Known disagreements are a list that burns down** (`tierdiff_known.txt`): constructs not to
   generate, differences to accept, and programs with their exact verdict. A changed verdict fails.
6. **The harness tests itself first:** planted differences in output, status, death and position on
   each tier must be reported, and one planted in a generated program must be found and minimized.

7. **CI runs all of it on every push** (self-test, corpus, 120 programs from a fixed seed). A program takes under a
   second on all tiers; the whole run took 116 s on 6 processes. It had taken 31 minutes: the planted wrong operator
   also turned loop counters backwards, so nearly every step of its minimization waited out a 10 s limit and a 60 s
   retry. The plant now leaves assignments alone, and minimizing a disagreement that is not a timeout does
   not retry (`TD_RETRY=0`). Longer searches stay manual: `--seed S --seconds T` (artex-4zj5).

## Not done

- The VM has no static types: Bools and enums print differently and `Dyn` boundaries are unchecked.
  Programs that show those are not run on it.
- Wrong answers that every tier gives, unless they end in a crash. That needs an oracle of its own.
- Structs with type parameters, instances, named capabilities, regions and grades are not generated.
