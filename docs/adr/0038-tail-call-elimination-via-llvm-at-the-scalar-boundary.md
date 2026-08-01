---
status: accepted
---

# Tail-call elimination for free via LLVM -O3 at the scalar boundary

Artex has **no loop construct** — iteration is expressed as recursion (ADR-0013 onward). For
that to be practical, tail-recursive functions must run in **O(1) stack**. They do: the scalar
JIT lowers to LLVM and runs the `ExecutionEngine` at **-O3**, whose tail-call elimination turns
self-tail-recursion into a loop. No language loop form and no hand-rolled codegen pass is
needed (artex-xnd.1).

## Context

The self-hosted bytecode VM (`vm.ax`, artex-bj6.12) is a recursion-as-loop interpreter:
`vm_loop` executes one instruction and tail-calls itself for the next. With one stack frame per
executed instruction, a non-trivial program would need millions of frames. We had capped it
with a `fuel` counter and assumed a loop form / TCO was a prerequisite to scaling — filed as
artex-xnd.1.

Before writing a codegen transform, we **measured** whether LLVM already does it. The scalar
tier lowers `if`/`match` with the **scf** dialect (structured `scf.if`/`scf.yield`), so it was
not obvious that a tail call buried in an `scf.if` branch would be recognized.

## Decision / finding

It is recognized. Empirically (the `tco_probe`, since promoted to `artex_vm_scales_via_tco`):

- a compiled self-tail-recursive countdown runs **50,000,000 deep** and returns in ~0.01s;
- the same holds for `vm_loop`'s exact shape — a `let` before the tail call, nested `if`s,
  multiple args — `loop2(50_000_000, 0)` returns the correct sum with no stack growth;
- the **real `.ax` VM** runs `fib(15)` (~30k steps) and `fib(18)` (~125k steps) on a *modest
  32 MB stack* with stable memory, agreeing with the Rust `run_bytecode`.

So the keystone "no loops, only recursion" relies on -O3 TCO at the **scalar Boundary**
(ADR-0018): an Artex tail call that crosses to native is a sibling/tail call LLVM eliminates.

Consequences for the VM:

- The `fuel` cap is no longer a *correctness* bound on program size — it is demoted to a
  **runaway/hang guard** (a genuinely infinite bytecode program loops in O(1) stack and would
  otherwise spin forever; the cap returns a sentinel). Raised 20_000 → 50_000_000.
- The earlier "tiny programs only" framing of the `.ax` VM was wrong about the cause: the crash
  that motivated the cap was the pre-fix dynamic-tier fallback (artex-bj6.12's `set`/`streq`
  bugs), not missing TCO.

## Consequences & limits

- **Compiled tier only.** TCO is an LLVM property of the *compiled* scalar core. The tree-walk
  **interpreter** (`runtime.rs`, the dynamic Pole) recurses on the Rust stack and does **not**
  TCO — deep recursion there is still bounded by the host stack. The gradient's compiled pole
  is where unbounded iteration-as-recursion is safe.
- **Tail position required.** Non-tail recursion (e.g. `fib`'s `fib(n-1) + fib(n-2)`) is genuine
  O(depth) stack, as in any language; only `vm_loop`-style tail recursion is flattened.
- **Not a guarantee in the type system.** This is a backend optimization we *rely on*, not a
  checked property. A future rung could make tail-call-ness explicit/guaranteed (so a
  non-tail-in-tail-position regression is caught), but today it is an observed -O3 behavior,
  pinned by `artex_vm_scales_via_tco`.
