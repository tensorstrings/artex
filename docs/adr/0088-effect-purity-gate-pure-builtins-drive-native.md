---
status: accepted
---

# Effect purity gate: pure builtins ride the native multi-shot driver

Realizes **ADR-0087 step 1** (the purity/idempotence trigger), the engine-independent increment it
authorized. The native `ax_ms_*` replay driver (ADR-0045/0082) works by re-executing the multi-shot
body, so it may carry only shapes whose re-execution is observationally invisible. The `ms_drivable`
gate (`llvm.ax`) previously rejected **every** runtime-builtin call in a driver body ("replay can't
re-run it"), degrading such programs to the interpreter tier via the gradient (ADR-0085). That gate was
*syntactic* — it could not tell a pure `concat`/`substr`/arithmetic call (safe to replay) from a
side-effecting or mutating one. This ADR makes the boundary *semantic*.

## Decision

Add `ms_builtin_pure(f)` (`llvm.ax`) and consult it in `ms_drivable_call`'s builtin case: a builtin
call is drivable iff the builtin is **replay-safe** and its args are themselves drivable.

**Replay-safe = `is_builtin(f) && f != "push" && f != "insert"`.**

- `is_builtin` (`eval.ax`, the `pub` single source of truth for the surface builtins) is the pure,
  functional surface: `concat`/`char_at`/`substr`/`ord`/`str_to_int`/`int_to_str`/`chr`/`len`/`get`/
  `has`/`keys`/`map`/`map_copy`/`list` plus the rational and float builtins. Re-running any of these on
  a replay yields the same result with no observable effect. Fresh-allocating ones
  (`concat`/`list`/`map`/`keys`/`map_copy`) are pure: a new cell per replay is transparent — exactly
  what the interpreter already does, so the native and interpreter tiers agree.
- **`push`/`insert` are carved out** because rt.ax grows the backing list/map **in place**; replaying
  them would double the growth on a structure that may outlive the region — an observable effect.
- **IO builtins** (`print`, `read_file`, `native_run_program`, …) are *not in `is_builtin`* at all, so
  they are excluded for free.
- It is an **allowlist by construction**: an unknown symbol is treated as un-safe and routes to the
  gradient, so the widening cannot become unsound as the builtin surface grows.

This only reclassifies **which tier runs a shape** (native driver ↔ gradient/interpreter). It changes
no intrinsic lowering, so the byte-for-byte fixpoint is undisturbed — the self-hosted compiler contains
no multi-shot bodies, and the gate reproduces itself (re-blessed seed, fixpoint holds).

## Consequences

- **The native driver's reach widens** to the common multi-shot shape that does string/arithmetic/
  read-only-collection work — previously all forced to the interpreter. Verified end-to-end on the
  shipped `axc`: `with All { let x = pick()  str_to_int(int_to_str(x)) }` under
  `pick() => resume(1)+resume(2)` now emits **0 `ax_eff`** and drives `@ax_ms_*`, running natively to
  `3`; the `push(list(), x)` variant still emits `ax_eff` and degrades to the interpreter (→ `2`)
  (`self_hosted_effect_gradient_puxf_gr`).
- **The soundness boundary is now principled, not accidental.** Before, effectful/mutating builtins
  were diverted only as a side effect of the coarse "any builtin ⇒ un-native" rule; now the mutation
  and IO carve-outs are explicit and named, so widening the pure surface cannot silently admit a
  replay-unsafe builtin.
- **The `ax_ms_*` driver and the interpreter remain the cross-check oracles** (native/interpreter
  agreement on both the pure and the mutating case is asserted).
- **This does not clear the ADR-0087 ceiling.** Side-effecting multi-shot, first-class continuations,
  and FFI resumptions still route to the gradient — that is the true-capture engine's job (the optional
  explicit-stack subsystem, `artex-puxf.3`). This gate is precisely the trigger that will later choose
  between the replay driver and that engine; until the engine exists, "needs-true-capture" means "the
  interpreter," which already handles it.

Cross-references: ADR-0087 (native delimited-continuation capture — this is its step 1), ADR-0045 (the
replay model and why only idempotent bodies may be driven), ADR-0082 (the driver-lowering widenings
`ms_drivable` extends), ADR-0085 (the gradient that catches everything this gate still rejects),
memory `effect-gradient-and-interp-crossfn`.
