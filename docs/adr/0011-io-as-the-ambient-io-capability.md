---
status: accepted
---

# I/O as the ambient IO capability

`print`, `read_file`, and `write_file` are **Operations performed against an ambient
`IO` Capability**, not plain builtins. With no handler installed they reach a native
"real world" root handler (ambient authority — the dynamic-pole default of ADR-0009);
a `with H { }` whose `H for IO` provides clauses **intercepts** them before the real
world (the ocap/testability seam). The ambient↔ocap Gradient of ADR-0009 thus governs
side effects, not just user effects.

## Context

Stage-1 (`artex-5uo`) needs file I/O so a self-hosted compiler (`artex-bj6`) can read
`.ax` source and write artifacts. The open question (flagged in HANDOFF): are these
*plain builtins at the dynamic pole*, or *operations of an `IO` effect/capability*
that tie into the effect interpreter (ADR-0007/0008) and the object-capability
gradient (ADR-0009)? Plain builtins are simplest but inert — output cannot be captured
in a test and the filesystem cannot be mocked or sealed, and I/O would sit outside the
one mechanism the thesis claims spans all side effects.

## Decision and rationale

- **I/O is the program's ambient `IO` Capability.** This is the literal application of
  ADR-0009's "second-class & anonymous by default": `print`/`read_file`/`write_file`
  are performed (routed through the handler stack), not called as builtins. There is no
  surface `effect IO { .. }` declaration to write — the capability is built in, exactly
  as the real world is ambient.
- **A `with`-handler for `IO` intercepts.** Performing searches the handler stack for a
  frame whose handler is `for IO` and that provides a clause for the operation; if found
  it runs (mult-1, tail-resumptive, per ADR-0008's default). So a test installs
  `handler Capture for IO { print(s) => resume(99) }` and `with Capture { .. }` to
  capture output or mock the filesystem — no global indirection, the same machinery as
  every other effect. This is the testability win that "effects-as-IO" buys over builtins.
- **No installed handler ⇒ the native root runs.** `print` writes a line to stdout and
  evaluates to its argument (a tee); `read_file(path) -> Str` slurps; `write_file(path,
  s) -> i64` writes and yields the byte count. This native fallback *is* the real-world
  handler conceptually sitting at the bottom of the stack.
- **Sealing and grading are the opt-in ocap path, deferred.** Today the IO capability is
  ambient and unsealed (dynamic-pole convenience). Making it a sealed, `lin`/`aff`/`ghost`-
  graded, reified Capability value (least-privilege I/O — "this function may read but not
  write") rides the capability-reification surface (`artex-vd6`) and escape soundness
  (ADR-0010 / `artex-l5p`); nothing here precludes it.

## Status note (2026-12-24, artex-o9u.10): interception is not implemented

The `handler H for IO` seam described above exists on neither tier: builtin IO is dispatched before
the handler stack is searched, so such a handler never ran. It is now a check error (`AX0025`)
unless the unit declares its own `effect IO`, which is an ordinary effect. This is the owner's
tentative ruling until the seam is built; the rest of the decision stands.

An operation the unit declares binds before a builtin of the same name, on both tiers (artex-o9u.7),
as this ADR's last section says. The interpreter used to run the builtin, so a mocked `write_file`
wrote the file. Where that rule cannot hold the declaration is refused (`AX0031`): names the
language's own syntax calls (`push`, `len`, `get`, ..) and raw runtime calls (`sys_exit`, ..).

## Consequences / open

- `print`/`read_file`/`write_file` are reserved operation names at the dynamic tier; a
  user function of the same name is shadowed by the IO path (acceptable — they are the
  capability's surface). A user effect declaration's operation still binds first.
- The native fallback performs real side effects during `axr`; `ax check`/`ax build` do
  not run, so static checking is still side-effect-free.
- Interception is currently `with`-handler only (the `try`-handle sugar enumerates a
  *declared* effect's ops, and `IO` has no surface declaration). A built-in `IO`
  pseudo-declaration would extend `try`-handle to I/O if a use case appears.
- Open: bytes vs. characters for text I/O (today `read_file` assumes UTF-8 via
  `read_to_string`); binary artifacts (`ax build` objects) will want a `bytes` value or
  a `write_bytes` op when codegen output is plumbed through Artex itself.
