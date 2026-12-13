<!-- claude-opus-5.5 · 2026-12-12 · context: ADR-0156 "Not decided here" — declared types were
     trusted at the Dyn-to-typed boundary (`g(id("s"))` with `g(n: i64)` printed `<value>`
     natively, the interpreter died inside `g`). This ADR records the rule the lane implemented.
     Proposed until the owner signs it. -->

# ADR-0159: The Cast at the Dyn-to-typed Boundary — checked where it crosses, both tiers

- Status: accepted (owner, 2026-12-12) — implemented
- Date: 2026-12-12
- Beads: closes the ADR-0156 open item "declared types are trusted at the boundary" (artex-ysw5's
  non-f32 face); one rung of the artex-bxnr census
- Refines: CONTEXT.md **Boundary**/**Cast**, ADR-0007 (Cast), ADR-0152 (tiers agree or die named),
  ADR-0148 (positioned deaths), ADR-0156 (integer evidence)

## Context

`Dyn` is compatible with every static type at check time (`ty_compat`: `TyAny` reconciles with
anything). CONTEXT.md says a **Cast** is inserted where a dynamic region meets a typed one, so
unsoundness stays at the boundary. The compiler inserted nothing: a typed function trusted its
declared parameter types, a typed `let` trusted its annotation (llvm.ax even read `@ty:i64` as
integer proof), and a declared return was never checked. Typed code was only as sound as its
least-typed caller, and the two tiers disagreed (native computed on the raw word; the
interpreter died somewhere downstream).

## Decision

1. **Where.** At the boundary, not at callee entry: the elaboration pass `elaborate_cast`
   (typeck.ax, run by both `elaborate` and `elaborate_run` after `elaborate_evidence`, so the two
   tiers see identical trees) wraps each crossing in `@cast:<kind>(e, "<declared type>", "<site>")`.
   Boundaries: a call argument to a typed parameter of a top-level fn; a typed `let`; a fn's
   declared return (the Cast is pushed down `if`/`let`/`match`/effect-scope bodies to the tail
   leaves, so a leaf already of the return kind — a typed self-call — keeps its tail position);
   a typed struct field (positional or named literal) or enum payload at construction.
   Call-site placement costs nothing for typed-to-typed calls and puts the death at the crossing.
2. **When.** Only where the source kind is not statically the target kind. `ck_k` is a light
   kind inference over declared signatures (not `tc` — a `tc` per site re-typechecks the unit
   and cost the self-compile ~50%): literals, typed params/returns/lets, match binders at declared
   payload types (enforced at construction), builtins with fixed result kinds, ADR-0156's
   raw-word producers (integer evidence), comparisons. Anything else — `get(..)`, an effect-op
   result, a closure call, `Dyn` arithmetic (which may be a float) — is unknown and checked.
   Over-insertion costs a test, never behavior. `Dyn`-to-`Dyn` and typed-to-typed insert nothing.
3. **What.** First-order, SHALLOW: i64/Bool/narrow ints → fixnum (inline `and`/`icmp`); f64 →
   float cell; Str; List[..]/Dict[..] → the outer cell (**elements are not walked** — a
   `List[i64]` parameter accepts a Dyn list of Strs); function types → a closure (arity not
   checked); an n-tuple → a `$tuple$` cell of arity n; a user enum/struct → a ctor cell whose
   variant name is in the type's variant set (rt.ax `ax_cast_nom`, a length-grouped constant
   table). Type parameters, f32 scalars and `Array[..]` (the ADR-0147 witness floor) insert nothing.
4. **Death.** `error: type mismatch at the dynamic-to-typed boundary: <site> expects `<T>`, but
   the Dyn value is <kind> (ADR-0159)` + the ADR-0148 position (user units), exit 1 — byte-identical
   on both tiers (ast.ax `cast_head`/`cast_kind_txt`/`cast_tail`; rt.ax `ax_cast_die`; eval.ax
   `eval_cast`). LIB units (rt.ax/gc.ax, cabi ≠ 0, where Dyn is a raw word) lower the node to its
   operand (the `ll_chk_on` gate). The legacy bytecode VM lowers it unchecked.

## The `CastFail` effect form (not built)

CONTEXT.md makes a failed climbing Cast a recoverable mult-0 `CastFail` Failure. Building it needs:
(a) the effect declared in the prelude (`effect CastFail { fail(e: CastError) -> Never }`) with a
`CastError` payload carrying site, expected type text and the arrived kind; (b) `@cast` lowered to a
`perform CastFail.fail(..)` on the miss path instead of `ax_cast_die`, so both tiers' existing
abort machinery (`try`/`handle`) catches it; (c) an implicit outermost handler that renders today's
named death, so unhandled behavior is unchanged; (d) row inference: every fn containing a Cast gains
`CastFail` in its effect row — `performs` contracts (ADR-0093) would need it exempted or written,
and effect-free shapes the native tier compiles away would become effectful, so the miss path must
stay a cold, row-transparent abort (the ADR-0154 rung-B "implicit Die handler" question); (e) the
Schema hook: `x as T via s` replaces the derived kind test with `s`'s check. The ADR-0154 rung-B
clone-count measurement applies here too.

## Consequences

- Found and fixed (wrong declarations, not wrong checks): the compiler's emitter helpers declared
  `-> i64` but returning `push(..)` lists (ll_arm_body/ll_arms/ll_func/ll_fbin/ll_fcmp/
  ll_float_defs/ll_declares/ll_abort_stub/ll_guarded_catchall/ll_entry_defs/ll_entry_declares/
  ll_eqovr_def and the float/gc/lib floor emitters — now `-> Dyn`); typeck.ax `lk_pair(k, v: i64)`
  fed LNF lists; the interpreter's float handles typed `i64` (AVInt's payload is now `Dyn`, `as_i`
  answers `Dyn`, fbox/mkf/av_fstr family take `Dyn`); vm.ax `vm_bin(a: f64, b: f64)` fed ints/Strs
  (the float-evidence trick, superseded by ADR-0156 guarding); lib/std/sb.ax handles (raw cell
  pointers) typed `i64` — die the moment a handle crosses a loop helper's Dyn parameter; lib/std/
  vec.ax `vwarn -> i64` returned `print`'s Str; fri_tests `list_set(v: i64)` fed a List; the
  dynarith units' `main -> i64` returning Strs.
- Cost (quiet machine, self-compile `axc emit artex.ax axc_main`): 6.41s → 6.80s wall (+6%),
  peak RSS 7.48 → 7.89GB; `rebuild-native.sh` 76.9s → 76.1s (stale seed). ~2,000 Cast sites in
  the compiler (912 Str, 910 nominal, 184 int). Hot-loop: an i64 Cast on a Dyn list read is not
  measurable; a nominal Cast is ~5ns/call.
- Found while measuring: llvm.ax `sm_off` re-lexed the whole unit per positioned death site and
  `diag_render` scanned from offset 0 for the line number — O(sites × unit), an OOM once a unit that
  embeds the compiler bakes thousands of positions; both are cached per unit now.

- Found by the full suite on merge: with the interpreter's integer payload now `Dyn`, an
  interpreted `h < 1` on a raw null `dlopen` handle reached the dynamic comparison and
  dereferenced it (jit_tests, interpreter arm). The interpreter now compares payload words
  directly when either is not a fixnum (eval.ax `av_wlt`). Same root as ADR-0156's note: `Dyn`
  names both a dynamic value and a raw word.

## Not decided here (open)

- **Indirect calls are unchecked**: a top-level fn passed as a value and called through a closure,
  lambda parameters, and loop-helper parameters (artex-i40t) get no boundary; typed lambda params
  are trusted. A callee-entry check for escaping fns would close it.
- **Shallow containers**: element types of `List[T]`/`Dict[K,V]` are not checked, so a `get` from a
  `List[i64]` is still trusted by `tc`. Deep/lazy (wrapper) casts are a later design.
- **Aborting handler clauses**: a clause value that aborts a `with` is not checked against the
  enclosing fn's declared return; effect-op results are checked where they cross (they are Dyn).
- **Explicit `e as T`**: `as_data` still erases to its operand; routing it through `@cast` is the
  first step toward ADR-0007's Schema-as-Cast.
- Raw handles declared `i64` elsewhere in lib/std (net/proc `libc`, fds) pass today because they stay
  in typed slots; one stored in a container and read back would die at the next typed boundary.

## Owner direction (2026-12-12)

Accepted. Next: a callee-entry check for functions used as values and for typed lambda
parameters; the return check for aborting handler clauses; explicit `x as T` routed through the
same check. Container elements are to be checked **when read out of a typed container**
(constant cost per read), not by walking at the boundary and not by wrappers. `CastFail` as a
catchable effect waits on the row question it shares with ADR-0154 rung B.
