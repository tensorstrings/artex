---
status: accepted
---

# The self-hosted side emits bytecode: interpreter → compiler

`artex.ax` gains an `emit(AE) -> bytecode` pass: it lowers its parsed AST to the bytecode
ABI (ADR-0030) and runs the result on the VM, instead of tree-walking it. The pivot from a
self-hosted *interpreter* to a self-hosted *compiler* (artex-bj6.8) — the second rung of
the Stage-3 bootstrap.

## Context

`artex.ax` already lexed, parsed (to its `AE` sum type), and `eval`'d a program by walking
the tree. With the bytecode ABI in place (`run_bytecode`), the self-hosted side can now
*generate code* rather than interpret — the difference between an interpreter and a
compiler, and a prerequisite for the bootstrap fixpoint.

## Decision

- **`emit(e, base, scope, nidx)`** lowers one `AE` node to a list of ABI ops, scoped to the
  integer/bool + program-call fragment (literals, vars, arithmetic + comparisons, `&&`/`||`,
  `if`, calls). `emit_program(ftable)` emits one chunk per function; `compile_bc(src)` is
  `lex → parse_defs → emit_program`; `run_compiled(src) = run_bytecode(compile_bc(src))`.
- **Absolute jumps, no back-patching.** Artex lists have no index-set, so `emit` is told the
  offset `base` its code will start at and threads `base + len(prefix)` through sequences;
  `if`/`&&`/`||` compute jump targets from sub-lengths up front. (`lets`, ctors, and `match`
  are stubbed — the next rung, bj6.9.)

## Consequences

- The self-hosted compiler runs end to end: `run_compiled` of `2 + 3 * 4` → 14, and
  `fact`/`fib`/short-circuit programs agree with the tree-walking `run_program`.
- **Tier limitation (artex-bj6.14).** `emit` builds plain lists holding *raw ints* (slots,
  `PushInt` args, argc). The native-JIT list ABI can't distinguish a raw int from a box
  handle (`artex_list_push` falls back to `Value::Int(eh)` only when `eh` isn't a live
  handle index — and a small int usually *is* one), so a JIT-compiled `emit` corrupts. It
  is therefore run on the **`Value`-tagged tiers** — the interpreter today, the bytecode VM
  next — where every value self-identifies. Tagging words (bj6.14) is what would let the
  self-hosted compiler itself be JIT-compiled.
- **Full surface (artex-bj6.9, done).** `emit` now covers `let` (local slots via a counter +
  `Store`), constructors (`Ctor`), and `match` (`IsVariant` tag-test + `Field` bind), plus
  builtin vs program-function call dispatch. `run_compiled_file` resolves a real multi-file
  unit and compiles it: the whole self-hosted front end emits runnable bytecode (lexer → 6,
  parser → 14, lang → 6, fmt → "(2 + 3) * 4", tc → "Data"), all on the VM.
- **Next:** the bootstrap fixpoint — the self-hosted compiler compiling its *own* source
  (bj6.10), and tagging words (bj6.14) so the compiler itself can be JIT-compiled.
