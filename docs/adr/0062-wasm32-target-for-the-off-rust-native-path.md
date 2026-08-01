---
status: accepted
---

# wasm32 is a target triple on the off-Rust native path, not a new backend

The self-hosted compiler already emits textual LLVM IR (ADR-0034) that `clang` lowers to a
native binary (ADR-0036). LLVM/clang ships a first-class WebAssembly backend, so reaching
wasm is a **target-triple + runtime** story, not a new codegen path. A scalar Artex program
(`examples/scalar.ax`) now compiles to a `wasm32` module and runs to the right answer
(`double(add1(20)) == 42`) under node (artex-cu2.1).

## Context

Artex's route off the Rust host is: `compile_ll` (llvm.ax) → LLVM IR text → `clang` +
`runtime.c` → binary. The IR is target-neutral (no explicit datalayout/triple); it is plain
`i64` value-model code over the `ax_*` runtime. Nothing in it is x86-specific. So a second
*target* costs a triple and a runtime that links on that target — the IR and the compiler are
unchanged.

The one obstacle is `runtime.c`: it `#include`s libc (`stdlib/string/stdio/setjmp`) and calls
`fopen`/`fwrite`/`sprintf`/`qsort`/`setjmp`. The `wasm32-wasi` triple would satisfy these via
a WASI sysroot, but that sysroot is a heavy, often-absent dependency. `wasm32-unknown-unknown`
is freestanding — no libc — which a **scalar** program does not actually need: its `ax_main`
does pure integer math and calls only `ax_set_args` (a no-op) and inline `ax_*` defines.

## Decision

- **Target `wasm32-unknown-unknown`** (freestanding), linked with LLVM's `wasm-ld`
  (`-nostdlib -Wl,--no-entry -Wl,--export-all -Wl,--gc-sections`). The exported `main`/`ax_main`
  is called directly by the host runtime; `--gc-sections` drops the unreferenced runtime.
- **`runtime.c` gets an `#ifdef __wasm__` freestanding shim** — a bump allocator (`malloc`/
  `realloc`/`free`), the mem primitives (`memcpy`/`memcmp`/`strlen`), a tiny `qsort`, and
  stubs for the host-OS IO (`fopen`/`fread`/`fwrite`/`sprintf`/`setjmp`/`abort`/…). Every
  **non-wasm** target keeps the real libc includes verbatim, so the native path and the
  self-host fixpoint (ADR-0033) are byte-for-byte unaffected.
- **`scripts/wasm-scalar.sh`** drives the whole pipeline: `ax run selfhost/emit_scalar_ll.ax`
  emits the IR, `clang --target=wasm32-unknown-unknown` compiles IR + `runtime.c`, `wasm-ld`
  links, and `node` (or `wasmtime`) runs it and checks `main() == 42`.

## Consequences

- **wasm works today for the scalar fragment.** `scripts/wasm-scalar.sh` → `scalar.wasm` →
  `node` → `42`. No Rust codegen and no new Artex backend — the same `compile_ll` IR, a new
  triple, and a guarded runtime.
- **Requirements.** `clang` with the wasm32 target (stock LLVM ≥ recent) and `wasm-ld` on PATH
  (from LLVM `lld`: `apt-get install lld`, or extract the deb). `node` (WebAssembly API) or
  `wasmtime --invoke` runs the module.
- **Frontier.** Strings/maps/enums/floats/effects/file-IO exercise the shimmed/stubbed
  primitives — a real wasm runtime for those means either linking a WASI sysroot
  (`wasm32-wasi`, so `fopen`/`fwrite` become real) or porting the value-model IO to
  host-imported functions. The bump allocator never frees (fine for a short-lived compile,
  matching runtime.c's existing leak posture; a collector is a later rung). Running the
  *compiler itself* on wasm additionally needs file IO, i.e. the WASI route.

## Addendum — `wasm32-wasi` for FULL programs off-browser (artex-cu2.2)

The scalar bullet's frontier is taken: the `wasm32-wasi` triple links `runtime.c` + the
emitted IR against **wasi-libc** (from a WASI sysroot), so the shimmed/stubbed primitives
(`malloc`/`print`/files/`setjmp`/`qsort`) become **real** and FULL programs — strings, lists,
maps, enums, IO — run off-browser under a WASI runtime (`wasmtime`, or `node
--experimental-wasi`).

- **The guard is narrowed, not widened.** Both `wasm32-unknown-unknown` and `wasm32-wasi`
  predefine `__wasm__`; only `wasm32-wasi` also defines `__wasi__`. The freestanding shim is
  now gated `#if defined(__wasm__) && !defined(__wasi__)`: bare wasm keeps the bump-allocator
  shim; WASI falls through to the same `<stdlib/string/stdio/setjmp>` includes the native path
  uses. Every non-wasm target is byte-for-byte unaffected, so the self-host fixpoint (ADR-0033)
  holds. This is the only `runtime.c` change.
- **No IR change.** `emit_ll_program` already emits a standard C `@main(i32 argc, i8** argv)`.
  wasi-libc's `crt1-command.o` supplies a `_start` that calls `main` and `exit()` — the `exit()`
  is what flushes `stdout`, so `ax_print` (→ wasi `fd_write`) output actually appears.
- **`scripts/wasm-wasi.sh`** drives it: `ax run <driver>` emits the full-program IR (now keeping
  the leading `@.strN` string globals, which the scalar filter dropped), `clang --target=wasm32-wasi
  --sysroot=$WASI_SYSROOT` compiles IR + `runtime.c`, links + wasi-libc, and `wasmtime`/`node` runs
  `_start`. Default demo `examples/io.ax` (`print("artex io")`, returns len 8); also
  `collections.ax` (lists+maps).

- **Blocker / required toolchain (the one heavy, often-absent dependency).** A WASI sysroot
  = **wasi-libc** (`crt1-command.o`, `libc.a`, the `wasm32-wasi` headers) **plus** clang's
  wasm32-wasi builtins (`libclang_rt.builtins-wasm32.a`) **plus** a **version-matched** `wasm-ld`.
  On this box: clang has the wasm32 target and `node` v22 has experimental WASI, but there is **no
  WASI sysroot, no `wasmtime`, and `wasm-ld` is only the mismatched lld-18** (default clang is 21) —
  so without a sysroot `clang --target=wasm32-wasi` silently falls back to host x86 headers and the
  link fails: `cannot open crt1.o`, `unable to find library -lc`,
  `libclang_rt.builtins.a: No such file`. Install once (wasi-sdk bundles sysroot + matched clang +
  builtins), then the script runs to completion:

  ```sh
  v=25; f=wasi-sdk-${v}.0-x86_64-linux.tar.gz
  curl -fL -o /tmp/$f \
    https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-${v}/$f
  sudo tar -C /opt -xf /tmp/$f && sudo ln -sfn /opt/wasi-sdk-${v}.0 /opt/wasi-sdk
  WASI_CC=/opt/wasi-sdk/bin/clang WASI_SYSROOT=/opt/wasi-sdk/share/wasi-sysroot \
    scripts/wasm-wasi.sh          # -> wasmtime runs io.wasm, prints "artex io", exits 8
  # plus a run engine: wasmtime (curl https://wasmtime.dev/install.sh | bash) or node >= 18.
  ```

  Absent the sysroot, `wasm-wasi.sh` still emits and verifies the full-program IR, prints these
  exact instructions, and exits 3 — the front-half (self-hosted compiler → wasm-shaped IR + the
  `__wasi__` guard) is proven; only the sysroot link + run remain.
