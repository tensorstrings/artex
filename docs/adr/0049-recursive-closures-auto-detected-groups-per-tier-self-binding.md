---
status: accepted
---

# Recursive closures: auto-detected lambda groups, per-tier self-binding (reconstruct / `$R` / cyclic)

A local closure `let f = fn(..) => ..f(..)` (and mutually-recursive groups) is made to work
across the interpreter and both compiled tiers by **detecting recursive binding groups
automatically** (no new syntax) and resolving the self/sibling references **at call time**,
with each tier picking the cheapest realization its value model allows — an asymmetry that is
sound because **closure identity is unobservable**.

## Context

ADR-0015 split first-class functions into the capture-free **Function reference** and the
capturing **Closure**, and deferred the boxed Closure as a "later" frontier. Self-hosting hit
that frontier: `let f = fn..f..` fails *in the interpreter itself* — every tier binds `let x =
v` value-first, name-after (`eval_let` evaluates the RHS in an env without `x`), so a lambda RHS
captures an environment that lacks its own name. Named `fn`s already recurse (via the
`ftable`/program table, always in scope); closures had no equivalent self-reference. `artex-6uj`
scopes this to **direct and mutual** recursion.

Four facts shaped the decision:

- **`let` is sequential today** and there is no `rec`/`and` keyword; a forward reference is
  currently an error. Mutual recursion therefore requires *legalizing forward references*.
- **Closure identity is unobservable**: `av_eq(closure, _) = 0` — a closure is never equal to
  anything, even itself. So a *reconstructed-fresh* closure and a *shared* one cannot be
  distinguished by any program.
- **The compiler's own sources use no `let`-bound lambdas**, so the bootstrap fixpoint is
  effectively immune to closure-codegen changes; the real constraints are correctness, the
  `jit.rs` closure tests, and per-call cost.
- The bytecode emitter is **self-verifying** (ADR-0037): it proves its own back-patch-free,
  forward-only/post-order layout. Any scheme that needs a chunk's `fidx` *during* its body emit
  perturbs that invariant.

## Decision and rationale

- **Recursion discipline — auto-detect, lambda-RHS-restricted, SCC-minimal.** A let-bound name
  is recursive *iff* its RHS is a **lambda** whose body references that name or a
  mutually-referencing sibling lambda; groups are the strongly-connected components of the
  consecutive lambda-lets. No new syntax (matches the bead's no-`rec` goal); a *non-lambda* RHS
  like `let x = x + 1` still shadows the outer `x` (current semantics preserved); a conservative
  extension — only previously-erroring (self-call / forward-ref) programs change. Rejected:
  *implicit-recursive `let`* (Haskell-style — breaks shadow/rebind) and *explicit `let rec … and`*
  (new surface syntax, and would leave `let f = fn..f..` broken without the keyword).

- **Model — self-binding / defunctionalized letrec.** A recursive closure carries its group as
  *static* data (member name/params/body) plus the shared pre-group outer env; at call it
  reconstructs the group members and binds them, then binds params. No mutable cells and no
  cyclic values in the interpreters (the recipe is acyclic). Rejected: *mutable `Ref`/cell* (Model
  A — corrodes the immutable copy-on-write env the interpreters and the refinement layer rely on)
  and *Y-combinator AST rewrite* (changes the AST the grade/verify passes see, gnarly for mutual,
  opaque to debug).

- **Per-tier representation (one semantics, three shapes, licensed by unobservable identity).**
  - *Interpreter* (`eval.ax`, `runtime.rs`): a single closure with one added `group` field;
    `group = []` is the non-recursive degenerate (the `env` field doubles as the outer env →
    behavior identical to today). Direct self-recursion is the size-1 fast path — bind the closure
    `apply` already holds, zero reconstruction.
  - *Bytecode* (`emit.ax`, `vm.ax`, `bytecode.rs`): a distinct recursive variant `["$R", my_fidx,
    [group_fidxs], caps..]`, leaving the `"$C"` path byte-identical. `CallClosure` on `"$R"`
    injects the in-hand closure for size 1 and reconstructs siblings (from fidxs + shared caps)
    for size ≥ 2, into reserved self-locals; the body reads `f`/`g` as plain locals. Chosen over
    *self-materialize* (compiling each self-ref to the existing `MakeClosure` — zero VM/host
    changes) because that needs `fidx`s *during* body emit, perturbing the self-verified synth
    invariant (ADR-0037). `"$R"` keeps emit forward-only and moves the new logic into the VM, a
    localized, precedented change (mirrors the `MakeClosure`/`CallClosure` parity).
  - *Native* (`llvm.ax`, `runtime.c`): self-reference is `%p0` — the body already *is* its own
    closure, so no back-patch is needed for self. Mutual recursion ties the knot on the heap
    (`ax_make_closure` all members, then `ax_closure_set` sibling caps) — a cyclic graph, legal
    natively.

- **One shared group analysis per compiler.** All backends must agree on *what is a group* or the
  compiled tiers diverge from the interpreter oracle. The `.ax` side shares one `binding_groups`
  pass (built on a `fv_collect` promoted out of `llvm.ax` to a shared home), consumed by
  `eval`/`emit`/`llvm`; the Rust side shares one equivalent across `runtime`/`bytecode`; the two
  must match, gated by the existing parity tests.

- **The grade system is unchanged.** `grade.ax`'s `usage` is a structural single pass (a call
  never follows the callee's definition → no non-termination), and capture already conservatively
  yields `U(0, ω)`; recursion is subsumed. Forward invariant: a recursive closure is inherently
  **many (ω)** call-multiplicity — there is no `lin` (once) recursive closure under a future
  grade-enforcing regime.

## Consequences / open

- The self-verified emitter (ADR-0037) stays forward-only — the whole point of preferring `"$R"`
  over self-materialize.
- Cost profile: reconstruction (Family 1) pays once per call; direct self (Family 4) pays nothing;
  the rejected self-materialize would pay per reference. Interp/bytecode stay **acyclic**
  (GC-friendly); native mutual recursion builds heap **cycles** — harmless under today's no-GC
  malloc (everything leaks), but they will need cycle collection if/when GC lands.
- This is a child of ADR-0015 — the boxed-closure frontier it deferred, now partially realized
  (recursion); the second-class/compile-away pole and the surface grade syntax remain future work.
- Build order (oracle-first, gate each step): `eval.ax` → `runtime.rs` → bytecode `"$R"`
  (`run_on_vm == run_compiled == interp`; `scripts/bootstrap.sh` byte-identical) → native. The
  scalar-JIT guard lowering (`artex-6uj` Item B) is independent and follows.
