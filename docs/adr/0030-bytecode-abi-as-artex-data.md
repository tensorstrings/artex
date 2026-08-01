---
status: accepted
---

# A bytecode ABI: bytecode-as-Artex-data, runnable via `run_bytecode`

The seam where a **self-hosted emitter's output becomes runnable**. A bytecode program is
represented as ordinary Artex data (nested lists), and a host builtin `run_bytecode`
decodes it and runs its `main` on the explicit-stack VM (ADR-0029). This is the first rung
of the Stage-3 bootstrap (artex-bj6): the contract a `.ax`-written codegen pass (bj6.8)
targets, the analog of "emit an object, then execute it".

## Context

`vm_run_program(src)` / `native_run_program(src)` take *source* and compile it with the
*host* (Rust) compiler. For the self-hosted compiler to **emit** code rather than delegate
compilation, its output needs a representation that (a) `.ax` can construct with the
ordinary value vocabulary (ints, strings, lists), and (b) the runtime can execute. Without
this seam, a `.ax` emitter would have nowhere to send its instructions.

## Decision

- **Bytecode as Artex data.** A program is nested lists, mirroring `bytecode::{Op, Chunk}`:
  ```
  program = [ chunk, .. ]
  chunk   = [ name:Str, n_params:Int, n_locals:Int, code:[ op, .. ] ]
  op      = [ tag:Str, arg.. ]      // ["PushInt", 2]  ["Bin", "Mul"]  ["Call", 0, 1]
  ```
  Lists of tagged tuples (not an Artex `enum`) keep the encoding decoupled from any enum
  declaration and trivial to build incrementally with `list`/`push`.
- **`bytecode::decode_program(&Value)`** deserializes that into a real `BcProgram`
  (first-wins on duplicate chunk names, matching the interpreter / VM).
- **`run_bytecode(prog)` builtin** decodes and runs the `main` chunk on the VM, returning
  the result `Value`. Like `read_file` it is an interpreter-edge builtin (not a compiled
  string op), so a function that calls it stays dynamic.

## Consequences

- A `.ax` program can now *produce* runnable code: hand-authored bytecode for `2 + 3 * 4`
  runs to `14` both from a Rust test (constructing the `Value`) and from `.ax`
  (`examples/selfhost/bc_abi.ax` builds the lists and calls `run_bytecode`).
- **Next (bj6.8):** a `.ax` pass `emit(AE) -> bytecode` that produces this encoding from
  the parsed AST — turning the self-hosted side from an interpreter into a compiler whose
  output the VM runs. Then grow to the full source language (bj6.9) and close the bootstrap
  fixpoint (bj6.10).
- The encoding is intentionally simple/verbose; a compact binary form is a later
  optimization, not needed for the bootstrap.
