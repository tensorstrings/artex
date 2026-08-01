---
status: accepted
---

# AOT: the scalar core is emitted to native object files

`ax build` now AOT-compiles the **scalar core** to a native ELF object
(`<stem>_scalar.o`), not just the `Array[f32,N]` kernels. This reaches the **AOT Pole**
— the extreme right of Artex's compilation gradient (interpret → bytecode/VM → JIT →
AOT) — for general scalar code: `i64`/`Bool`/enum/`Str`-handle functions become machine
code in an object file *before any execution*.

## Context

The compiled scalar core (ADR-0017…0022) was JIT-only: built in memory, run in-process,
and (ADR-0022) deferred to runtime warmup. That covers the JIT and interpretation points
of the spectrum, but not AOT — whole-program machine code produced ahead of time, the
near-instant-start / peak-performance pole (C/Rust/Go). The infrastructure was already
present: the scalar core lowers to one MLIR module, and `ExecutionEngine` can
`dump_to_object_file`. AOT is just *forcing* that compilation at build time and writing
the object.

## Decision

- **`JitRegion::force_scalar`** compiles the scalar core immediately, regardless of the
  runtime warmup threshold (AOT is eager by definition).
- **`JitRegion::dump_scalar_object(stem)`** forces compilation and writes the whole
  compiled scalar core to `<stem>_scalar.o`, returning the path (or `None` if nothing
  lowered).
- **`ax build` emits both** the typed `Array` kernels (`dump_objects`) and the scalar
  core, and no longer gates on the presence of an array kernel — a program of pure scalar
  functions now produces an object.
- The object carries the real symbols — `fact`, `fib`, `is_even`, `safe_div`, … plus
  their `_mlir_ciface_*` wrappers — relocatable x86-64 ELF.

## Consequences

- `axb examples/native_scalar.ax` emits `native_scalar_scalar.o`, a genuine ELF
  relocatable with the compiled functions as symbols. The same code that the interpreter
  can run (dynamic Pole) and the JIT can warm into (JIT) is now also an AOT artifact —
  one source, the whole compilation gradient.
- **Limits**: it emits *object files*, not yet a linked standalone executable (no
  `main`-shim / linker driver), and a function that calls a dynamic callee still emits a
  reference to the `artex_dyn_call` trampoline — so a fully self-contained AOT binary
  needs the runtime linked in. Standalone-binary linking and an AOT runtime are the next
  step on this pole; the bytecode/VM point (center-left) remains the other open gap.
