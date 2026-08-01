---
status: accepted
---

# The compiled→dynamic Boundary: JIT'd code trampolines back to the interpreter

The gradient Boundary is now **bidirectional**. ADR-0018 let the interpreter call
compiled scalar code; this lets **compiled scalar code call back into the interpreter**.
A compiled function whose callee can't be compiled (its body uses strings/IO/… — a
*dynamic* function) emits a call to a registered C trampoline that interprets the callee.
One call chain can now weave across the gradient — dynamic → compiled → dynamic.

## Context

After ADR-0018 the scalar core compiled a function only if the *whole* scalar set lowered
(all-or-nothing): if any scalar-signature function used a construct the codegen couldn't
express (a string, an IO op, a builtin), nothing compiled and everything interpreted.
That blocks the realistic case — a hot numeric function that happens to call one
string-formatting helper. The fix is the other half of the gradient: let compiled code
call dynamic code, so each function compiles or interprets *on its own*.

## Decision

- **Per-function classification** (`classify_scalar`): a function is **compiled** iff it
  has a scalar (`i64`/`Bool`) signature *and* `body_lowerable` — its body uses only forms
  the codegen handles and every `Call` targets a *program function* or constructor (a call
  to a builtin/IO/effect makes it dynamic). Every other function is **dynamic**, collected
  into an ordered name table.
- **A call to a dynamic function lowers to a trampoline**: `func.call @artex_dyn_call(idx,
  argc, a, b, c)` — `idx` selects the dynamic function in the name table, `argc` ∈ 0..=3
  i64 args follow (padded). `artex_dyn_call` is declared external in the module and
  resolved at JIT time via `ExecutionEngine::register_symbol`.
- **The trampoline interprets**: `artex_dyn_call` (a Rust `extern "C" fn`) reads the
  active **frame** — `(program, region, name table)` — from a thread-local stack,
  marshals the i64 args to `Value::Int`, and calls `eval_fn` on the named function,
  marshalling the result back to i64 (`Bool` → 0/1). The frame is pushed by
  `invoke_scalar` around each native call (a stack, so dynamic→compiled→dynamic→…
  nests correctly); the frame is copied out before interpreting so re-entry doesn't
  alias the thread-local borrow.
- **Marshalling is i64/Bool**, same Cast as ADR-0018. A dynamic callee may do anything
  dynamic *internally* (strings, IO, lists), but the values crossing this Boundary are
  i64/Bool. A non-scalar result marshals to 0 (documented limit).

## Consequences

- All-or-nothing is gone: a string helper no longer poisons the whole scalar set. Each
  function compiles or interprets independently; compiled callers reach dynamic callees
  through the trampoline. Proven: `main` (dynamic) → `compute` (native) → `describe`
  (interpreted, uses `concat`/`int_to_str`/`len`) → native, end-to-end via `axr` → 57.
- The Boundary is now **both directions** (ADR-0018 ⊕ this), so a program genuinely lives
  at *both* poles within a single call stack — the dynamic↔compiled gradient, realized.
- **Hazards / limits**: the trampoline is `unsafe` FFI + raw pointers in a thread-local;
  the frame's pointers are valid only for the duration of the native call that installed
  them (enforced by `with_dyn_frame`). Callbacks carry ≤ 3 i64/Bool args and an i64/Bool
  result; richer types crossing here is future work (and reintroduces `CastFail`). The
  classifier `body_lowerable` must track codegen's true capability — drift would surface
  as a whole-set compile failure (safe: it falls back to interpreting).
