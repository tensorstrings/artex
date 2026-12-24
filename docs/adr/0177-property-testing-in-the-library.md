# ADR-0177: Property Testing Is a Library Over Recorded Choices

- Status: proposed (implemented as `std::prop` and `std::propcert`; bead artex-58f.2)
- Date: 2026-12-24
- Relates to: ADR-0149 (`std::rand`), ADR-0152 (two tiers agree), ADR-0164 (certificates, model
  checking)

## Context

`ax test` runs fixed examples. A failure found by random inputs is useful only when it can be made
small, reproduced by someone else, and kept. The solver and the model checker also produce concrete
failing inputs, in formats of their own.

## Decision

1. **A generator is a function from a choice source to a value.** All randomness goes through
   `prop_draw`, which records a bounded integer. The recorded sequence is the only thing that is
   shrunk, stored and replayed, so a mapped, bound or hand-written generator needs no shrinking
   code. Rejected: a shrinker per type, which mapping and binding lose.
2. **Shrinking is deterministic and keeps the failure identity.** Fixed passes, shortlex order, a
   cap on executions, no clock. A property answers a `Str` naming its failure, and a candidate that
   fails differently is not accepted. The result is a local minimum and says when the cap stopped
   it.
3. **A token is a line of text with a version and a checksum:**
   `prop1/<name>/<identity>/<tier>/<seed>/<choices>/<checksum>`. Replay runs the choices, not the
   seed, so it survives a change to the random stream or to the shrinker. It is strict: a sequence
   that does not fit the generator exactly is a named `PropError`. A change to the meaning of the
   choices of an existing generator is a change of format version.
4. **A regression is a token in a test** (`prop_pin`). There is no failure database on disk. A pin
   whose generator changed fails, by name, instead of testing something else.
5. **Other tools join through choices.** An adapter turns a solver witness or a model trace into the
   sequence that builds it, and `prop_adopt` then treats it like any other failure.
6. **No compiler or runtime change.** Two consequences: a property that stops the program is not
   caught or shrunk (`announce` prints the token first), and the program cannot ask which tier it
   runs on, so the caller supplies the tier label.

## Not done

- Tier detection needs a runtime query (for example a builtin answering `native` or `interp`).
- `ax verify --cert` records name neither the function nor the obligation, its parameters or their
  types. With those, an adapter could find the function by itself; today the caller lists the
  parameters. Refutations found only by Z3 carry no assignment in the file.
- `std::mc` liveness results (`loop_at`) replay as a finite run; the loop is not recorded.
- Discarding inputs that miss a precondition. Generate valid inputs instead.
