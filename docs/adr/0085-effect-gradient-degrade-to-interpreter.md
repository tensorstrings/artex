# ADR-0085: The effect gradient — un-native effect shapes degrade to the interpreter

- Status: Accepted
- Date: 2026-07-12
- Tags: effects, codegen, interpreter, gradient, substrate-endgame, ADR-0068, ADR-0081, ADR-0082, ADR-0084
- Beads: artex-puxf (epic — retire the C floor)

## Context

The substrate endgame (ADR-0068) is to run full Artex over LLVM with no Rust and no C. The effect
runtime (`ax_eff_*`, the C `setjmp`/`longjmp` replay engine) is the last algorithmic C. ADR-0079–0082
made most effect shapes compile away natively, but a **residual** always remains — a multi-shot body
that calls a runtime builtin (replay can't re-run it), a directed shape the gate rejects, and, in the
limit, the general continuation-capture case deferred to ADR-0029. Those still emit `ax_eff`, which the
shipped floor (`runtime_min.c`) doesn't link — so today they compile but fail at link ("not yet native").

The question was what to do with that residual so C can be deleted. Rejecting it at compile would turn
the compiler's current limitations into *language* limitations — un-Artexian, against the language's
central thesis (the dynamic↔compiled **gradient**: the same program runs interpreted or compiled, and
compilation is an optimization you opt into and auto-widen). The gradient says the honest answer is
"this region stays dynamic," not "your program is invalid."

A prerequisite had to be cleared first: the interpreter (`eval.ax`) had its *own* cross-fn multi-shot
gap (ADR-0084), so it wasn't yet a sound fallback. With that fixed, the interpreter runs every shape the
native residue can throw at it.

## Decision

**`axc run` degrades an un-native effect program to the interpreter tier instead of link-failing.** The
interpreter (`eval.ax`'s `run_program`) is pure Artex and already compiled into the `axc` binary, so the
fallback introduces no Rust and no C.

- **Classifier (single-source-of-truth).** After emitting IR, `ir_uses_runtime_effects(ir)` scans for a
  `call i64 @ax_eff` site. Every runtime effect call has that exact prefix; the unconditional `declare`s
  start with `declare`, so they never match. No second static analysis to drift out of sync with codegen.
- **Routing.** `run_gradient(src)` / `axc_run`: if the IR has no `ax_eff` call, compile + run native
  (unchanged); otherwise print a tier note (`effect shape not AOT-native yet — running on the dynamic
  tier`) and `run_program(src)`. The program still runs, just interpreted.

## Consequences

- **Un-native effect programs run instead of link-failing.** Proven end-to-end through the real CLI:
  `with All { pick()  x*x }` → native, exit 5, no note; `with All { pick()  str_to_int(int_to_str(x)) }`
  (a builtin in a multi-shot body — un-native) → tier note + interpreter → exit 3. Unit-tested by
  `self_hosted_effect_gradient_puxf_gr` (native path → 5, degraded path → 3).
- **The gradient is the honest framing.** An un-native shape is "not compiled *yet*" — AOT coverage
  widens rung by rung (ADR-0079–0082, and e.g. recursive performing helpers landed this arc) — not
  "invalid". The language's dynamic↔compiled gradient now governs its own effect implementation.
- **This is the precondition for deleting the C effect engine.** With the gradient absorbing the residue,
  nothing a user runs *needs* to link `ax_eff` (the native tier emits none; the un-native tier interprets).
  Retiring `runtime.c` layer-3 + the `ll_*_runtime` lowerings is the next step (the differential-test
  oracle still links the C engine for now).
- **`axc build` embeds the interpreter for un-native shapes.** A standalone exe self-interprets:
  `compile_interp_exe` parses the interpreter unit (`$AX_INTERP_SRC`, default the compiler's own
  `selfhost/artex.ax`), overrides its `main` with `run_program("<program source>")` — the source embedded
  via `ll_str` — and emits an ordinary program, linked with `rt.ll` + the C floor like any other. The
  interpreter is effect-free and the embedded program is data, so the exe has no `ax_eff`. Proven
  end-to-end: `scripts/ax build` of `with All { pick()  str_to_int(int_to_str(x)) }` → a 700 KB
  standalone exe (only libc) that runs to exit 3 with the source file deleted; native programs take the
  normal path. `compile_interp_exe`'s mechanism is unit-tested (`self_hosted_interp_exe_embeds_source_puxf_gb`).
  Cost: an un-native exe embeds the whole interpreter (~700 KB). `axc run` still interprets in-process
  (no build needed).
- **Prebuilt interpreter object (the build optimization).** `axc build` no longer re-emits the ~95 K-line
  interpreter per program. The build scripts emit the interpreter unit as an **application library**
  (`emit-applib` → `compile_ll_applib`: program-style `ll_declares` + cabi-0 `@ax_*` fns, no `@main`) and
  compile it once to `target/native/interp.o` (a local artifact like `axc` itself — `.o` isn't portable,
  so it's built, not shipped; the seed is the source). When `$AX_INTERP_LIB` points at it, `axc build`
  links a tiny **wrapper** (`emit_interp_wrapper`: a `@main` that embeds the source via `ll_str` and calls
  `@ax_run_program`, declaring only what it references so it doesn't redefine the interp's f64-bits ops)
  against `interp.o` + `rt.ll` + the C floor. Result: an un-native `axc build` drops from ~1.3 s to
  ~0.15 s (matching native). Absent the object, it falls back to the single-module `compile_interp_exe`
  (still correct). Proven by `self_hosted_prebuilt_interp_applib_puxf_gp` and `scripts/ax build`.
- **Fixpoint-safe.** The compile path is unchanged for effect-free input (the self-hosted compiler), so
  the byte-for-byte fixpoint holds from a re-blessed seed and `axc` stays `ax_eff`-free (the classifier
  helpers are named off the `ax_eff*` prefix so they don't trip the nm gate).

## Alternatives considered

- **Reject at compile (front-end error).** Deletes C fastest but cuts the accepted language today — some
  effect programs stop compiling. Rejected as against the gradient thesis: the compiler's limitations
  shouldn't masquerade as the language's.
- **Keep the guarded C fallback.** Leaves `ax_eff` link-failing in shipped builds and keeps C in the
  substrate — fails the endgame; it only hides C, doesn't remove it.
- **Per-region native escape hatch (native code calls a resident dynamic effect engine).** The refined
  future form — a mostly-native program keeps native speed and only the un-native region interprets —
  but it needs a native-resident general effect engine (ADR-0029 segmented capture). The whole-program
  degrade is shippable now and unblocks deleting C; the per-region version is the auto-widening follow-on.
