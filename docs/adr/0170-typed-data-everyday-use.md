<!-- claude-opus-5.5 · 2026-12-13 · context: the first real application (apps/ledger) and the
     benchmark suite (bench/) found typed data the weakest part of everyday use: an element read
     out of a declared List[Posting] was not a Posting, a struct-typed Failure payload could not be
     read in its handle arm, no dynamically-typed version of struct-using code could be written,
     there was no typed `var`, and reading a directory produced a string of length -1. Proposed
     until the owner signs it. -->

# ADR-0170: Typed Data in Everyday Use — Field Resolution From the Checker, the Dynamic Field Read, Typed `var`

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
- Date: 2026-12-13
- Refines: ADR-0112 (named construction), ADR-0116 (`var`/`:=`), ADR-0130 (applied data types,
  owner decision 4: a bare type parameter has no fields), ADR-0137 X1 (clause binders typed from
  the op's declared payload), ADR-0149 W1 (typed `let`), ADR-0154 F2 (`read_file` dies named),
  ADR-0159 (the Dyn-to-typed boundary; round 2: elements of declared containers are checked on
  read), ADR-0163 (loop bodies are typed)

## Context

Field access `base.field` is lowered positionally: the native backend reads slot `i` of the
constructor cell. The NAME-to-slot step ran in `parse.ax` (`elaborate_fields`) from a bounded
syntactic guess of the receiver's struct (`struct_of_expr`: a struct-typed param or let, a
constructor, a call's declared return, a nested field, agreeing branches). A receiver it could
not see kept its NAME to the emitter, where `str_to_int(name)` silently read slot 0. To keep the
two systems from disagreeing, the checker degraded every struct type the guess could not see to
`Dyn` (`flow_safe`: list/dict elements, indirect-call results, generic arguments bound from
elements) and refused any field read on a `Dyn` receiver (`AX0005`, "statically unknown").

So with `ps: List[Posting]`, `ps[i].amount`, `get(ps, i).amount`, `let p = get(ps, i)` then
`p.amount`, and `for p in ps { p.amount }` were all refused, though ADR-0159 round 2 already
checks each element against `Posting` when it is read out. The ledger wrote `let p: Posting = ..`
before every field read, or accessor functions. And the dynamic end of the gradient could not
read a field at all — no untyped version of struct-using code could be written, against
VISION invariant 1 (no cliffs).

## Decision

1. **Field resolution IS the checked type.** The field elaborator threads the checker's own
   type environment through each body (`typeck.ax` `fe_def_env` / `fe_let` / `fe_arm` /
   `fe_lam` / `fe_try` / `fe_cap`, over `def_tenv_b`, `bind_pat`, `lam_params`, the clause and
   handler binder types) and asks `fe_struct(receiver)` — `tc` of the unelaborated receiver —
   for the struct. The syntactic guesser (`struct_of_expr` and its helpers, `struct_param_env`,
   `lp_struct_env`) is deleted. `flow_safe` keeps only its ARRAY half (`rw_arr` still decides
   array operators by its own shadow typing); struct element/result types now flow as
   themselves, so every shape above checks and lowers to the right slot. Arm guards are
   elaborated too (they were carried verbatim). The cost is one `tc` of each `let` value and
   each receiver, only in bodies that contain a field read or a named literal (the
   `elab_any` gate) — the compiler's own source has none, so the self-compile is unaffected.
2. **The dynamic field read.** A field read on a receiver the checker types `Dyn` is accepted
   (types `Dyn`) and resolved at run time by the value's own struct. Native: the elaborator
   rewrites it to a `match` on the receiver over every struct that declares the field (each arm
   binds that struct's slot), with a catch-all `@dynfld` that dies named and positioned through
   the boundary death's renderer (`ax_cast_die`): ``error: dynamic field read `.a` failed: the
   receiver has no field `a` — the value is a `Q` value (ADR-0159)``. The interpreter reads by
   name (as it always did) and dies with the same words (`eval.ax do_field`, which also stopped
   answering slot 0 for an unknown field). No run-time name table is needed: the constructor
   name already in the cell selects the arm, and the match is emitted only at dynamic read
   sites. Typed receivers keep static resolution; a bare type parameter `T` stays a check error
   (ADR-0130 decision 4); a tuple slot `.N` on `Dyn` was already positional. Consequently no field
   NAME can reach the emitter any more: the silent slot-0 read is unrepresentable.
3. **The `handle` binder is typed.** In `try { .. } handle E(e) => h`, `e` is the aborting op's
   first payload; it takes that op's declared type when every op of `E` that carries a payload
   declares the same first type (else `Dyn`; synthesized `$`-effects stay `Dyn`). An error in
   the arm is reported at the arm's expression ("type error in try" at the function's name is
   gone).
4. **Typed `var`.** `var x: T := e` parses to the typed-let wrapper `@ty:T` on the initializer
   (same check, same ADR-0159 boundary cast); the hoist remembers `T` (an unspellable `@vt:x`
   scope key carried into loop helpers for state vars) and wraps every later `x := e2` in
   `@ty:T`, so each assignment is checked against `T`. `var x: T = e` and `var x = e` are the
   named `AX0018` fix-it (the former was accepted and surfaced as a misleading "no `var` in
   scope" at the next `:=`). Known wording gap: a mismatched assignment reports "this `let` is
   annotated `T`" (the shared typed-let diagnostic).
5. **Inferred list element types (artex-w8oo) — measured, not changed.** Behind the temporary
   flag `AX_STRICT_PUSH=1` (read at check time; off by default), `push(xs, v)` is refused when
   `xs`'s static element type is concrete and `v`'s is concrete and does not reconcile (a list
   literal's own push chain is exempt). `AX_STRICT_PUSH=2` logs each such site to stderr
   (`AXSP tok=.. list=.. elem=.. xs=..`) without refusing. Measured 2026-12-13 with
   `axc front-check` over the compiler unit (`artex.ax`), `lib/std`, `docs/tour`,
   `compiler/examples`, `apps/ledger` (+ tests), `bench/*/*.ax` and every
   `compiler/selfhost/tests/*_tests.ax` (244 files; 239 check clean, the other 5 fail
   front-check identically without the flag): **zero sites**. The corpus never pushes a value of
   a different concrete type onto a list whose element type is known — lists are almost always
   born empty (`list()`, element type unknown, never refused) or from homogeneous literals. The
   measurement also found that the same leniency holds for DECLARED lists today
   (`let ys: List[Str] = list()` then `push(ys, 3)` checks), which the flag covers too. The owner
   rules; the flag is off. *Superseded: ADR-0167's 2026-12-19 ruling makes the refusal the
   default (built 2026-12-24, artex-o9u.5); the flag is gone.*
6. **Failed reads are named.** `read_file` probes with a one-byte read before trusting the
   size, reads the rest in a loop that stops short only at EOF and fails on any negative count;
   every failure is the ADR-0154 F2 named death. `read_file_opt` answers `None` for anything
   `read_file` would refuse (it probes with `std::io::file_readable`, new). The rt.ax line
   reader treated a negative read count as data (an infinite loop on a stdin read error); it is
   end of input now.
7. **Smaller.** `axc interp-run f.ax args..`: the program's `argv(i)` is the process's
   `argv(i + 2)` (so `argv(0)` is the source path and `argv(1)` the first argument, as natively),
   and the GC-armed child receives the arguments (they were dropped). String escapes `\r`, `\0`,
   `\xNN` are recognised and any other escape is a positioned error (`escerr:` token from the
   lexer). (`\u{..}`, a character by its number as UTF-8, joined them on 2026-12-29.) Named deaths stay on stdout: every runtime death on both tiers prints there, tests
   compare it, and moving one class (out-of-memory) alone would split the convention — recorded
   as follow-up, not changed.

## Consequences

- Programs that relied on an element read being `Dyn` may now fail `ax check` where the element's
  real type does not fit the use (a `Str` field used as a number, a wrong field name).
- The dynamic read makes untyped struct code legal; its failure mode is a named run-time death,
  exactly like every other Dyn boundary.
- `var` with a type and the handler binder type remove the ledger's `let p: Posting = ..`
  annotations, accessor functions and the directory pre-check.
