# ADR-0084: The interpreter handles cross-function multi-shot — the trail threads across calls

- Status: Accepted
- Date: 2026-07-12
- Tags: effects, interpreter, dynamic-tier, ADR-0045, ADR-0081, ADR-0082, substrate-endgame
- Beads: artex-puxf.2 (the cross-fn multi-shot gap), artex-puxf (epic)

## Context

The substrate endgame's plan for retiring the C effect runtime (ADR-0068) leans on the language's
dynamic↔compiled **gradient**: an effect shape the native tier can't AOT-lower degrades to the
pure-Artex interpreter (`eval.ax`) rather than link-failing on `ax_eff`. That plan assumed the
interpreter handles *every* effect shape. Scoping it surfaced a counterexample.

`eval.ax`'s multi-shot machinery (ADR-0045 positional-trail replay) stores each `with H { .. }`
frame's decision trail in the **env**, keyed `$ts:<id>` (and the frame under `$f:<id>`).
`perform_ms`/`perform_capture` read those keys *from the env* they're handed. But a user call seeded
the callee's fresh env with only the handler stack (`$h`) — dropping `$ts:*`/`$f:*`. So a multi-shot
`perform` inside a **called** function read a missing `$ts:<id>` and errored:

- `run_program("with All { pick()  x*x }")` → 5 (lexical, fine)
- `run_program("with All { rec(2)  x*x }")` (perform one call deep) → `Err(no key $ts:0)`

This is the *same* class of problem the native tier solved by threading the `$ms` frame across calls
(ADR-0081 cross-fn multi-shot). The interpreter never got the analogous fix, so it was **strictly
behind** the native tier for cross-fn multi-shot — and thus not a sound fallback for the gradient.

## Decision

**Thread the dynamic effect context — the trail (`$ts:*`) and frame (`$f:*`) bindings — into callee
envs alongside `$h`.** A user call, a tail-resume clause, a multi-shot clause (`perform_capture`), and a
directed perform now build the callee env with `seed_hstack(env, hstack)`, which carries every active
`$ts:*`/`$f:*` binding from the caller. The trail is a shared mutable map handle, so the callee's
performs mutate the *same* cursor/decisions — exactly the cross-region sharing the replay needs (the
interpreter analog of the native shared frame). `$kont` is deliberately **not** carried: `resume` stays
lexically scoped to the clause body, matching its native lowering.

## Consequences

- **The interpreter handles cross-fn multi-shot.** Proven by `self_hosted_interp_crossfn_multishot_puxf_ev`:
  `rec(2)` (perform one call deep) → 5, `helper(100)` (cross-fn helper carrying an enclosing value) → 205
  — matching the native answers — with the lexical (5) and two-site (22) cases unchanged.
- **The interpreter is now a sound fallback tier for the effect gradient.** With the cross-fn gap closed,
  degrading an un-native effect program to `run_program` no longer risks hitting a shape the interpreter
  itself can't run. This unblocks wiring the gradient (`axc run` → interpret un-native programs) and,
  after that, deleting the C effect engine (ADR-0068 endgame).
- **Cost:** each call now iterates the caller env's keys to carry `$ts:*`/`$f:*`. Effect-free programs
  carry nothing (a keys scan, no bindings), so it is a small per-call overhead on the dynamic tier only —
  the full suite is unaffected (355/0, no timeout). The native tier is untouched.
- **Fixpoint-safe.** `eval.ax` is in the `axc` unit but the compile path never calls it, so the change
  adds/renames interpreter functions in the binary without altering emitted code; the byte-for-byte
  fixpoint holds from a re-blessed seed and `axc` stays `ax_eff`-free (the helper was renamed off the
  `ax_eff*` prefix so it doesn't trip the nm gate).

## Alternatives considered

- **Bundle the whole effect context behind `get_h`.** Threading a single opaque "effect env" (stack +
  trails) would avoid the per-call key scan, but it touches every `get_h` site and the trail's shared-
  handle semantics; the targeted carry is smaller and local to the call seams.
- **Make the trail a non-env global (like the native frame cell).** Cleaner asymptotically, but a global
  mutable trail store is a larger structural change to a reference interpreter whose env-threaded design
  is load-bearing for nested/sibling regions; deferred unless the per-call scan shows up in a profile.
