---
status: accepted
---

# Stage-1: a standalone native Artex compiler, off the Rust host

`artex.ax` compiles to a **standalone native executable** that compiles Artex programs to
LLVM IR with no Rust compiler logic. The Rust crate is now the **stage-0 seed**; the
compiler is Artex, the substrate is LLVM/clang + a tiny C runtime (artex-bj6.11.3 — the
off-Rust finish line).

## Context

The native backend (`emit_ll`, ADR-0034) and value runtime (ADR-0035) cover the full scalar
surface (ints/strings/lists/maps/enums/match/let/`&&`/`||`/calls). What remained was IO + an
entry, so the compiler could read a file and emit code as a *program*, then be compiled to a
binary itself.

## Decision

- **Native IO/entry runtime** (`selfhost/runtime.c`): `ax_read_file`, `ax_print`, `ax_argv`/
  `ax_set_args`. The host-only builtins (`run_bytecode`/`native_run`/…) are linked as
  abort-stubs — present so the whole unit links, never reached by the compiler driver.
- **`emit_ll_program(ftable, entry)`** emits an `i32 @main(i32 %argc, i8** %argv)` wrapper
  that records argv (`ax_set_args`), calls `@ax_<entry>`, and untags the result to the exit
  code.
- **`axc_main`** (in `artex.ax`) is the compiler driver: read `argv[1]`, `compile_ll` it to
  LLVM IR, `print` the IR. `emit_self` emits the compiler itself with `axc_main` as entry.

The bootstrap (proven in `stage1_native_compiler_binary`, `#[ignore]`d — it builds ~170
functions through clang, ~minutes):

1. the host runs the self-hosted emitter on the compiler's own source → LLVM IR (entry
   `axc_main`);
2. `clang` compiles that IR + `runtime.c` → the native `axc1` binary;
3. `axc1 prog.ax` reads the file (native), compiles it, prints its IR — **no Rust**;
4. `clang` compiles that IR + `runtime.c` → a native exe → the right answer (`fib(10)`=55).

## Consequences

- **Off the Rust host (codegen).** Steps 3–4 contain no Rust: `axc1` is the Artex compiler,
  native. Rust is the stage-0 seed that built `axc1` once; LLVM/clang + the ~200-line C
  runtime are the substrate. This is the honest floor — self-hosting never reaches zero
  native deps (Rust itself rides LLVM).
- **What `axc1` covers.** The scalar surface — enough for the integer/string/enum programs in
  the tests and the compiler's own shape. A *full* self-rebuild (axc1 compiling artex.ax to
  another axc1) additionally needs: the result carried beyond an exit code (a real output
  path / printf — today small results ride the exit code), deterministic function-table
  order for byte-identical reproduction, and shaking out any surface artex.ax uses that the
  small tests didn't. Those are follow-ups; the architecture and the off-Rust path are
  proven end to end.
