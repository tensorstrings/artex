# ADR-0191: Host Effects With Deterministic Handlers

- Status: proposed (implemented as `std::host`; bead artex-58f.5)
- Date: 2026-12-24
- Relates to: ADR-0011 (builtin IO cannot be intercepted), ADR-0149 (`std::rand`, `std::time`),
  ADR-0166 (which handlers compile natively)

## Context

A test of code that reads a clock, prints, draws random numbers or uses files should not depend on
the machine or change it. `handler H for IO` over the builtins is refused (`AX0025`), and `std::time`
and `std::rand` declare no effect. Each program so far declared its own effects and wrote its own
fakes (`apps/ledger`), usually fixed answers or an output handler that resumes in non-tail position.

A useful fake has state: a file written must be readable later. A handler clause cannot capture a
variable, a handler takes no parameters, and there are no globals.

## Decision

1. **A library module declares four effects**, `HostClock`, `HostConsole`, `HostRandom` and
   `HostFiles`, each with a `..Real` and a `..Fake` handler. Four, not one, so a row and a `with` name
   only what is used and a test may mix them (a fixed clock with real files). An operation without a
   handler is already a check error (`AX0010`), which is what keeps a test off the machine.
2. **The state is a value, `Host`, and the first argument of every operation.** This is the library's
   existing answer (`std::trace`, `std::quantum`). Isolation follows: a test that calls `host_new()`
   shares nothing. The cost is that code under test passes `h` along.
3. **Every clause resumes in tail position**, so operations are direct calls, the body runs once, and
   test units stay native.
4. **The fake file system refuses what a real one refuses**: a missing file, a directory read as a
   file, a write into a missing directory, a file used as a directory. One list of steps runs against
   both handlers in the tests and must give the same answers. Failures are values (`None`, `false`),
   not errors with a reason.
5. **Listings are sorted by byte on both handlers**, so real code does not see directory order.
6. **Names carry `host_` or `Host`.** A type, effect or handler name may appear once in a unit
   (`AX0026`), and programs already call their own `Clock`, `Console` and `Files`.

## Rejected

- **An effect that supplies the `Host`** (`current()`), so that operations need no argument: its
  handler has the same problem, because it cannot hold a value either.
- **Threading state through `resume`** (a clause answers a function of the state): it resumes in
  non-tail position, so the body is replayed and its own mutations repeat, on the interpreter.
- **Encoding the state in the environment or in raw memory at a known address**: shared between
  tests, which is what this must prevent.

## Consequences

- An effect that a program already has, whose operations carry no `Host`, cannot be given a stateful
  fake by an adapter handler. `apps/ledger/tests/host_tests.ax` shows the way round: do the file work
  outside and pass text in. Handlers that take a value (`with Fake(h) { .. }`) would remove both this
  and the extra argument; that is a language change and is not decided here.
- The builtins stay ambient: code that calls `print` or `read_file` directly is not covered.

## Not done

Standard input, creating and removing directories and files, sleeping, permissions, failures injected
by the test, and symbolic links.
