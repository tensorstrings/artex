# Plan: multi-shot effects compile away — an Artex replay driver (puxf.5.3 / artex-pck4.4)

**Status:** plan (2026-07-09). The last algorithmic C. Closes ADR-0077's increment 3 and the
"multi-shot cliff" ADR-0045 flagged as "the single largest remaining piece of the effect keystone."
Depends on puxf.5.1/5.2 (one-shot + abort already compile away, ADR-0079/0080).

## Reframing (what this is NOT)

Multi-shot **already works** — ADR-0045's positional decision-trail replay runs true multi-shot
today, on *three* engines: `runtime.c` (the native C path we want to delete), `vm.ax`, and `eval.ax`.
This rung is not "implement multi-shot" — it is **delete the C engine** by making the native compile
path replay in Artex instead. And it needs **no `longjmp`/`sjlj`**: Increment 2 showed the
abort/frontier control transfer is an intra-function `br` + a result convention, not a stack unwind.

## The two references

- **`eval.ax` (the executable spec).** The trail is a mutable map per frame: `"n"`=length,
  `"c"`=replay cursor, `"<i>"`=value decided at slot i (`ts_new/advance/record/truncate`). A
  multi-shot `perform` (`perform_ms`): cursor < length ⇒ **replay** (hand back `ts_val(cursor)`,
  advance); cursor == length ⇒ **frontier** (run the clause with `$kont`=[frame_id, slot]). `resume(v)`
  records `v` at its slot (`ts_record`: set slot, `n=slot+1`, `c=0`) and **re-executes the body from
  the top**, replaying the recorded prefix. `eval_with` catches the `$mcap` unwind and loops.
- **`runtime.c` `eff_run` (the impl to replace).** Same model, but the body re-run + frontier recovery
  ride `setjmp`/`longjmp`, and the trail is a C list. This whole `ax_eff_*` layer is the deletion target.

## Target model (reified trace + Artex driver, no longjmp)

- The **resumption is reified**: `(re-runnable body fn, trail)`. The trail is a first-class Artex value
  (an rt.ax cell / map over the systems layer) — ADR-0077's "the replay trace becomes a first-class value."
- A multi-shot `with H { body }` compiles the body as a **re-runnable fn** `body(trailptr, caps..)` and
  calls an **Artex driver** `ax_ms_run(bodyfn, caps.., clause-table)`.
- A multi-shot `perform op(args)`: consult the frame's trail. cursor < len ⇒ replay (return the recorded
  value, advance the cursor — a normal value in the current block). cursor == len ⇒ **frontier**: store
  `(op, args, slot)` into the frame, and `br` to the body fn's exit returning a FRONTIER sentinel
  (Increment 2's technique — intra-function, no longjmp), then a dead block.
- The driver `ax_ms_run`: call `body(trail)`. If it returned FRONTIER(op, slot) ⇒ run op's clause; the
  clause's `resume(v)` records `v` (`ts_record`) and calls `ax_ms_run` again (fresh full replay to the
  next frontier); the clause's value is the region value. If it returned a normal value ⇒ that value.
- `resume(v)` (inside a multi-shot clause): `ts_record(slot, v)` then re-drive — reified re-invocation.

This deletes the C `ax_eff_*` engine for the multi-shot path (one-shot/abort already gone).

## Increments

### 5.3a — the Artex replay driver + trail, standalone (rt.ax)
Port `ts_*` (trail: alloc a small cell/map; n/cursor/slots) and `ax_ms_run` (the frontier/replay loop
+ clause dispatch) into rt.ax over the systems layer, as a library callable from emitted IR. The body
fn and clause fns are passed as fn-pointers (as the C engine already does via `ptrtoint`). Unit-test
the driver in isolation (a hand-written body fn + clause, like the gc.c harness tests) to prove the
0..n resumption tree before wiring the lowering. **Exit:** driver reproduces `pick()=>resume(1)+resume(2)`
over `x*x` ⇒ 5 in a C harness, no `ax_eff_*`.

### 5.3b — lower ambient multi-shot `with`/perform/resume to the driver
`ll_with` multi-shot arm: emit the re-runnable body fn (trail + caps params) and call `ax_ms_run`;
`ll_perform` multi-shot arm: replay-or-frontier (`br` to body exit, Increment 2's dead-block handling);
`ll_resume`: `ts_record` + re-drive. Remove the multi-shot `ax_eff_push/clause/with_run/perform/resume`
emission. **Exit:** the `run_native` multi-shot cases (5, 14, 22, 30) emit zero `ax_eff_*` and are
correct; fixpoint byte-for-byte.

### 5.3c — directed multi-shot (`with c = H`, `c.op()`)
The capability names its frame/trail; `c.op()` performs against it. Mirror 5.3b through the directed
path (`ll_with_cap`/`ll_perform_directed`). **Exit:** the directed case (→5) compiles away.

### 5.3d — delete runtime.c layer 3
With every effect path in Artex, remove the `ax_eff_*` engine and the `EffPrompt`/`g_eff` state from
`runtime.c` (guarded like the other ported layers), drop the declares. The C floor loses its last
*algorithmic* piece — only the entry shim (main/argv), strtod, and GC interposition remain (ADR-0068
honest floor). **Exit:** no `ax_eff_*` symbol emitted or defined anywhere; full suite + fixpoint green.

## Verification (each increment)
- The native multi-shot table (`run_native`: 5, 14, 22, 30, directed 5) + the abort/one-shot cases.
- Byte-for-byte fixpoint (the effect-free self-host keeps it safe, checked each step).
- Grep the emitted IR: no `call @ax_eff*` for any effect program after 5.3b/c; no `@ax_eff*` symbol at all after 5.3d.
- Full `cargo test` incl. `--ignored`.

## Risks / open questions
- **Body-as-reentrant-fn + captures + trail threading.** The body fn must be re-invokable with the
  same captured locals and a shared trail; the C engine threads `c0..c2` + `body` ptr + trail. Mirror
  that ABI. The ≤3-capture surface holds for the oracle programs (as today).
- **Frontier `br` across nested control.** The frontier perform can sit inside `if`/`let`; the `br` to
  the body exit is intra-function (fine), but the body fn's exit must `load` the trail-decided return
  vs the frontier sentinel — a result slot like Increment 2's, generalized to two outcomes.
- **Re-execution re-runs side effects** (ADR-0045's noted limit): sound for pure/idempotent bodies
  (the PPL/search shape — all current tests). A body performing an *outer* observable effect on the
  replayed prefix would repeat it; the eventual O(1) fix is segmented/VM-stack capture (ADR-0029), out
  of scope here. Document, don't solve.
- **Trail allocation under GC.** The trail cells are value-model allocations; under the GC build they
  are tracked/collected like any cell — but a live resumption must keep its trail rooted. Verify with
  the GC build if a multi-shot + GC test is added (none today).
