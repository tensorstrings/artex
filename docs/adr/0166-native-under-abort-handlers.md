<!-- claude-opus-5.5 · 2026-12-13 · context: the ledger app (apps/ledger) lost about half its
     development time to programs silently falling back to the interpreter tier. This lane found
     every reason the native-or-interpreter decision comes out "interpreter", removed the false
     ones, and made the toolchain say which construct forced a fallback. Proposed until the owner
     signs it. -->

# ADR-0166: Native Code Under Abort Handlers, and Saying Why a Program Is Not Native

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
- Date: 2026-12-13
- Refines: ADR-0085 (the effect gradient: degrade to the interpreter), ADR-0102 (`ax test`
  tiering), ADR-0135 V3/V5 (the abort cell's remainder-kill; birth-locality), ADR-0153 (regions),
  ADR-0157 (replay re-runs the body prefix)

## Context

`ax build`, `ax run` and `ax test` decide per program. The emitter lowers each effect region
(a `try`, a `with`) natively when it can; when it cannot, it emits a call into the effect
runtime (`call i64 @ax_eff_*`). The drivers scan the emitted IR for such a call
(`ir_uses_runtime_effects`) and, if one survives anywhere, the whole program is embedded with
the interpreter and runs there, typically 1,000 to 2,000 times slower. The only message was
`note: effect shape not AOT-native yet`.

The lowering choices, in `compiler/selfhost/llvm.ax`:

- `try { body } handle E(e) => h` (`ll_try`): compiled away to a `br` when the body performs
  the op lexically and calls nothing but builtins (`try_lexical_ok`); else lowered with the
  abort cell (`ll_try_abort_xfn`: callees that perform get a variant taking the cell, an abort
  stores into it and returns, every caller polls after the call and leaves) when the body passes
  the wide drivability gate (`ab_drivable`); else the runtime.
- `with H { body }` (`ll_with`): compiled away (each perform becomes a direct call of the
  clause) when every clause resumes in tail position (`ll_ops_oneshot`); else the replay driver
  (`ll_with_ms`), which re-runs the body from its start for every resume and replays the values
  already decided, when every op is resumptive and the body passes the strict gate
  (`ms_drivable`); else the runtime. `with c = H` (`ll_with_cap_arm`) has the same three arms
  plus two runtime-only shapes (nesting-mode handlers, a closure capturing the capability under
  the driver).

Both gates are the same walk (`msw_drivable`, `wide` = 1 for `try`, 0 for the driver). A call
passed only if it was a user function whose body passed, a local closure, an effect op, a
"replay-safe" builtin (`ms_builtin_pure`: `is_builtin` minus `push`/`insert`/`set`, plus the
boundary cast `@cast:`), a memory intrinsic (wide only) or a mutation of a freshly born value.
Everything else refused, and that is where the false reasons came from:

1. A typed `let x: T = e` parses to a call of `@ty:T` around `e`. That name is not a builtin,
   so any typed `let` in a callee refused both gates, although the emitter erases it (its
   boundary check, when needed, is a separate `@cast:` node that was already admitted).
2. `panic(..)` is not in `is_builtin`, so a callee that could panic refused both gates.
3. `push`/`insert`/`set` on anything but a fresh value refused both gates, including the
   `try` gate, where nothing is replayed. So did `print` and every other builtin outside the
   pure list.
4. Two walks that decide how a call is routed lacked arms: `ae_performs_osh` (does this callee
   perform an op of an enclosing tail-resumptive `with`?) had no `match`, constructor or field
   arm, so a perform used as a `match` scrutinee was invisible; `ae_perf` (the same question for
   the abort cell and the driver) and `ae_collect` (which functions have no standalone form) had
   no `try` arm, and a loop that uses `break`/`continue` is hoisted into a helper whose body is a
   `try` of a synthesized effect, so a performing call inside such a loop was invisible. Either
   way the callee was called plainly, its standalone form did not exist, and the build refused
   with the artex-5ccu message ("performs the unhandled effect op ... no native form"), although
   `ax check` passed and the interpreter ran the program correctly.

## Decision

### Which handler shapes replay, and the rule for each

- **`try ... handle` is zero-shot.** The body runs once; an abort leaves it and nothing is ever
  re-run. The abort cell's remainder-kill (ADR-0135 V3) guarantees no instruction after the
  first abort executes. So a side effect inside a `try` body happens exactly as often as on the
  interpreter, and the `try` gate now admits **every call that is not to a user function**:
  mutations of any value, I/O, the death builtins, any runtime builtin. User functions are still
  walked, because they may perform the abort op and must be given the cell. A `try` therefore
  falls back only when its body contains a nested `with` that itself cannot be lowered (or a
  shape the abort cell cannot reach, such as a closure that performs the op after being passed
  somewhere — see below).
- **A `with` whose clauses all resume in tail position does not replay.** Each perform is a
  direct call of the clause. It was already native; it now also sees a perform used as a
  `match` scrutinee and performs inside a loop with `break`/`continue`.
- **A `with` with a clause that resumes in non-tail position, or more than once, replays.**
  The native driver and the interpreter both re-run the body from its start for each resume
  (ADR-0157). A side effect in the re-run prefix happens again on every resume. The driver gate
  stays strict: it refuses a mutation of a value that existed before the handler was installed,
  and I/O. These refusals are real, not tier gaps: the interpreter shows the repetition (a
  `push` of one element per perform onto an outer list under a two-perform capture handler leaves
  five elements, not two; pinned in `nativeabort_tests`).
- **Calls that are replay-safe on every shape** (`ms_call_transparent`): `@ty:` (erased),
  `@cast:` (a pure read or a deterministic death), and the deaths `panic`, `exit`, `sys_exit`,
  `@tupfail` plus `assert`. A replay re-runs only a prefix that an earlier run already executed
  without dying, so replaying a death is never observable. For the same reason a block that
  reaches a death before it can perform (`msw_dies_now`: a straight-line sequence of builtin calls
  ending in `panic`/`exit`/`sys_exit`, the standard library's "print a refusal, then exit"
  idiom) passes the driver gate whatever I/O it does.

### Routing fixes

- `ae_performs_osh` gained `match`, constructor, field and `try` arms; `ae_perf` gained a
  `try` arm. `ae_collect` walks a synthesized loop `try` (effect name starting with `$`), and the
  synthesized loop op is never counted as an unhandled perform (it is always performed inside its
  own `try`). A user `try` keeps the old, conservative reading in `ae_collect`.
- In `ll_call`, the abort-cell arm now comes before the one-shot arm and requires the cell to be
  in scope. A callee that performs both an op of an enclosing tail-resumptive `with` and the
  `try`'s abort op used to get the one-shot variant, which has no cell parameter; its abort call
  then crashed the compiler (`key "$ab" is not in the dict`, the bug in pitfalls item 9). The
  abort-cell variant is emitted while the one-shot mappings are live and its cache key includes
  that context (the artex-3hr4 rule `osh_variant` already follows).

### Cleanup on a native abort

The language has no destructors or `finally`; `lin` is a static usage grade with no run-time
action. The one run-time cleanup is the region bracket (`with Region { .. }`, ADR-0153). A native
abort leaves its body by a branch or by the abort cell's early returns, skipping the
`region_exit` of every region opened since the `try` began: the arena stack stayed pushed and
later allocations went into it. Measured on a program that aborts out of a region 20,000 times
under `AX_GC=1`: 925 MB peak before, 8 MB after. Now a user `try` in a unit that uses regions
records `ax_region_cur()` at entry, and the abort landing calls the new runtime function
`ax_region_unwind(payload, depth)` (`rt.ax`), which promotes the payload one level and exits the
top arena until the depth is restored (the copy-out of `region_result`, applied per level), so a
payload born in a region survives it. The interpreter's `eval_try` now restores its region depth
the same way. Units without regions emit exactly what they emitted before.

### What the toolchain says

- At each place a region falls to the runtime, the emitter plants an IR comment
  `; ax-dyn: <token>|<text>` (the artex-5ccu marker discipline). The text names the region (`the
  \`try … handle E\` block`, `the \`with H\` block`), the function it is in, why that shape needs
  more than the native tier gives it, and the leaf that refused: the construct, the call path
  that reached it, and the reason in words. The refusing leaf is recorded by the gate walk
  (`msw_why`), and the path is rebuilt as the refusal propagates out of each callee
  (`msw_why_via`). A stray runtime perform or a `resume` inside a loop of a clause plants its own
  line. Lines inside a region that already fell back are consequences and are not planted.
- `ax build`, `ax run` and `ax test` print one line when they fall back:
  `note: not AOT-native — this program runs on the dynamic tier (the embedded interpreter,
  typically 100-2000x slower): <cause> (at file:line:col) (+N more; \`ax check --native f\` lists
  every one)`. It stays one line because the suite's tier comparison strips `note: ` lines.
- `ax check --native f.ax` runs the front end and the emitter without building and lists every
  construct that prevents native compilation; exit 0 when the program is fully native, 1
  otherwise. (A test unit has no `main`; use `ax test`, whose note names the cause.)
- `--native-only` on `ax build`, `ax run` and `ax test`, or `AX_NATIVE_ONLY=1` in the
  environment, turns any fallback into an error with the same text, so a project can pin "this
  must stay native" in its build.
- A program whose native emission carries an artex-5ccu, oyr9 or j8g4 marker, and which passed
  the front end, now falls back to the interpreter with the note instead of failing the build
  (the interpreter runs those shapes correctly). Under `--native-only` it is an error. A program
  whose `main` itself has no native form is still refused.

## What still falls back, and why

- A replaying handler (non-tail or multi-shot clause) around a mutation of a pre-existing value,
  I/O, or a call the driver cannot re-run (the strict gate; real, see above).
- A `resume` inside a `while`/`for` in a clause body: the hoisted loop helper has no driver
  frame.
- A closure that performs an op and is called away from the region that handles it, for example
  a lambda passed to a row-polymorphic function inside a `try` (`try { twice(fn() => raise(8)) }`).
  The closure is emitted without the abort cell.
- Nesting-mode directed handlers, and a closure capturing a capability under the driver
  (artex-jgnj, artex-j8g4 p11).
- A `with` installed inside a helper called under a `try` (the walks still treat a nested
  `with` as discharging everything; giving them the handled-op set is open).

## Per-function fallback: investigated, not done

The fallback is all or nothing per program. Running only the functions that need the
interpreter would require calls between native and interpreted functions. The blocker is the
value representation, which is not shared: the interpreter's values are the `AV` enum
(`AVInt`, `AVStr`, `AVData`, `AVList` of `AV` elements, closures as `AST + environment`), while
native values are tagged words, native lists hold tagged words directly, and native closures are
code pointers with captured slots. A call across the boundary would have to convert arguments
and results, and a list or map would be copied, so a `push` on one side would not be seen by the
other — the aliasing that `push`/`insert`/`set` rely on (pitfalls item 3) breaks. The JIT tier
(ADR-0100) crosses the boundary today only for scalar functions (`jit_scalar_set`) for exactly
this reason. Effects make it harder: the regions that fall back are exactly those whose performs
and resumes would cross the boundary (a replaying handler in interpreted code re-running a native
body prefix, or a native frame between a perform and its handler), which needs a cross-tier
handler protocol. A contained version is possible only for a closed region — a `with` or `try`
whose handler, body and every function reachable from the body are interpreted, with only
scalars, strings and fresh values crossing — and needs (1) a native-to-interpreter call stub
that evaluates one function of the embedded program, (2) conversion for those value kinds, (3)
per-function classification in the emitter. That is a design for its own ADR; the clean path is
the interpreter operating on native tagged values directly (one representation), after which the
boundary is an ordinary call.

## Measured

- The seven ledger repros (`apps/ledger/repros/native_*.ax`, `build_fails_*.ax`) build natively
  and print the same bytes as the interpreter.
- A parser-shaped program in the natural style (effects for errors, typed `let`s, struct fields
  read from typed lists, `panic` in an impossible branch, `continue` in a failing loop, a perform
  as a `match` scrutinee): native, 3,000 records in 0.02 s (6.4 µs per record, measured at
  300,000 records); the interpreter takes 32.5 s for 3,000 records, about 1,700 times slower.
- Self-compile: `scripts/rebuild-native.sh` reaches the fixpoint; the compiler has no effects, so
  none of these paths run during self-compilation.

## Open

- Give `ae_perf`/`ae_collect` the set of ops a nested `with`/`try` handles, so a helper that
  installs its own handler under a `try` stays native.
- Lower a closure that performs the abort op inside a `try` with the cell (capture it like the
  driver captures its frame).
- Loops inside clause bodies under the driver.
- The note's position for a multi-module unit names the module file; a `std/` module the unit
  root does not provide is mapped to `$AX_STD_DIR`.
