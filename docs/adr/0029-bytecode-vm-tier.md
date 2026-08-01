---
status: accepted
---

# A portable bytecode + explicit-stack VM: the center-left of the compilation gradient

Between the tree-walking interpreter (the dynamic pole) and the MLIR JIT (the typed pole)
sits a missing point on the compilation continuum: a **portable bytecode** executed by an
**explicit heap-allocated stack VM**. The scalar integer/boolean fragment compiles to a
flat `Vec<Op>` per function and runs with no MLIR and no host-recursion depth wall.

## Context

The gradient so far had two ends with nothing in between:

- The **interpreter** tree-walks the AST. It is maximally flexible but recurses *in the
  host* for every nested `eval` — so deep Artex recursion overflows the host call stack
  (the wall the self-host tower kept hitting: 256 MiB-thread tests).
- The **JIT** lowers to MLIR and compiles to native. It is fast and shallow-stacked, but
  pulls in the whole MLIR/LLVM toolchain — not portable, heavy to build, and unavailable
  where that toolchain isn't.

A classic intermediate is missing: compile to a simple bytecode and run it on a VM whose
operand and call stacks are *heap data structures*, not the host's. That is portable
(pure Rust, WORA — the bytecode runs anywhere the VM does) and it dissolves the
depth wall (the dispatch loop is flat; an Artex `call` pushes a `Vec` frame, never a host
frame). It is the natural center-left of the dynamic↔compiled continuum.

## Decision

Add a `bytecode` tier (`src/bytecode.rs`), selectable via `axr --vm`.

- **Fragment.** The MVP covers the scalar **integer/boolean + program-call** fragment:
  `Int`/`Bool` literals, locals (params + `let`, block-scoped with shadowing), every
  `BinOp` (including `%`/`!=`, with `&&`/`||` lowered to short-circuit branches), `if`,
  and calls to other bytecode functions (so recursion works). Eligibility is a
  fixed-point: a function compiles iff its forms are supported *and* every function it
  calls is (transitively) eligible — so a `Call` always resolves to a chunk. As with
  `classify_scalar` for the JIT, a function outside the fragment simply isn't bytecoded.
- **Instruction set.** `Const`, `Load`/`Store` (frame-relative local slots), `Bin`,
  `Jump`/`JumpIfZero`/`JumpIfNonZero`, `Call { fidx, argc }`, `Ret`. Forward jumps are
  emitted as holes and back-patched.
- **VM.** One shared value `Vec<i64>` and a frame `Vec`. Each frame records its `base`
  into the value stack; `locals[i] == stack[base + i]`. `Call` turns the top `argc`
  operands into the callee's first locals (padded to its local count); `Ret` truncates to
  `base` and pushes the result onto the caller's operands. The run loop is a flat
  `loop { match op { .. } }` — **O(1) host stack regardless of Artex recursion depth**.
- **Duplicate names** resolve first-wins, matching `program.function` / the JIT.

## Consequences

- **No host-recursion depth wall, no MLIR.** `count(500_000)` via non-tail recursion runs
  on a 256 KiB host stack — where the tree-walker overflows and the JIT would be needed
  for shallow frames. The wall is gone without the toolchain.
- **A real third tier on the gradient.** Interpret (flexible, slow) → **bytecode**
  (portable, no host stack wall) → JIT (native, fast). Results are identical across tiers
  (cross-checked against the interpreter in tests).
- **Full scalar surface (artex-bj6.5).** The VM now covers the whole scalar surface, by
  operating on `Value` directly rather than the JIT's `i64` handle ABI. The boxed-handle
  model (ADR-0028) does *not* tag handles vs. raw ints — they're identical bits,
  distinguished only by static type info — which is why the JIT needs string/enum type
  inference. A `Value` carries its own tag, so the VM needs none of that: `==`, ctors, and
  `match` simply inspect the value. `axr --vm` runs the entire self-hosted front end
  (lexer/parser/lang/fmt/tc), no MLIR.
- **The meta-circular codegen backend (artex-bj6.6).** Because the VM speaks the full
  scalar surface, it is the portable backend for the meta-circular JIT (artex-bj6.4): the
  `vm_run_program` builtin lets the self-hosted interpreter compile + run an inner program
  on the VM instead of tree-walking it — climbing the gradient inside the tower with **no
  MLIR** (the four-level tower for `parser.ax` runs in a 32 MiB thread).
- **Remaining rung.** The VM is still interpreted (a dispatch loop); compiling the VM
  itself — or emitting native via the MLIR FFI path — is the speed rung beyond portability.
