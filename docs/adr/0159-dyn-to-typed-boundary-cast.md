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

Closed by round 2 (below): indirect calls, typed lambda parameters, aborting handler clauses,
explicit `e as T`, and container elements (checked on read, per the owner direction).

- **Inferred container types.** Element checks on read key on a container kind that comes from a
  DECLARATION (a typed param, `let`, return, field, payload or explicit cast) or from a loop
  helper's entry. A container whose element type `tc` only infers (`let xs = [1, 2]`, then
  pushes) is not checked on read, and `tc` still types such a read as the inferred element type.
  Closing it needs `tc`'s inferred types at elaboration time (the codegen process does not run
  `tc`) or a `tc` that stops trusting inferred element types; `tc` also accepts
  `push(xs, "s")` into an inferred `List[i64]` as legal gradual code, so checking those reads
  would break programs that are legal today. An owner call.
- ~~**Escaping fns not wrapped**: a fn with type params (evidence-carrying shapes) or a declared
  effect row, used as a value, still gets no entry check.~~ Closed by round 3 (below), except
  the evidence-carrying (dimension/nat) generics. Instance-method bodies (`@iops`) are
  not walked by the pass at all (no Cast of any kind inside them).
- **Loop-helper state params** (the variables a loop assigns) stay unknown kinds inside the body;
  only pass-through params inherit their entry kind. This drops no check (unknown is checked).
- Raw handles declared `i64` in lib/std (net/proc `libc`, `mem_alloc` buffers) still pass,
  because they stay in typed slots and none of them is used as a fn value or stored in a
  declared container; the real fix is the raw-word type (ADR-0156 owner direction).

## Owner direction (2026-12-12)

Accepted. Next: a callee-entry check for functions used as values and for typed lambda
parameters; the return check for aborting handler clauses; explicit `x as T` routed through the
same check. Container elements are to be checked **when read out of a typed container**
(constant cost per read), not by walking at the boundary and not by wrappers. `CastFail` as a
catchable effect waits on the row question it shares with ADR-0154 rung B.

## Implemented, round 2 (2026-12-13)

Status: proposed — implemented in the working tree (claude-opus-5.5). Each item is the owner
direction above; both tiers run the same elaborated tree (`elaborate_cast` in `elaborate` and
`elaborate_run`), so deaths are byte-identical (`castbound2_tests.ax` pins each on both tiers).

1. **Indirect calls.** A top-level fn with a checkable declared param, no type params and no
   declared effect row is an escape candidate; every reference to it as a VALUE (an `AVar` that is
   not a local) is rewritten to `$cast$<fn>`, a wrapper record made after the walks whose body is
   `<fn>(@cast(p1), ..)`: Dyn params (the closure ABI), each checkable param Cast with the site
   "argument <n> of `<fn>`", positioned at the fn's declaration. So a fn reached through a closure,
   a list, a `Dyn` or a function-typed parameter checks its declared params at entry, and direct
   calls stay free (a direct typed-to-typed call still emits nothing; the wrapper is emitted only
   for fns that escape). A higher-order call the specializer (ADR-0139 V4) resolves to a direct
   call keeps the call-site check. **Typed lambda params** are checked at the lambda's entry (the
   body becomes `let p = @cast(p) ..` per checkable param; site "parameter `p` of a lambda") and
   bound at their kind; untyped params declare nothing and stay unknown. **Function-typed
   parameters** need nothing more: what arrives is a wrapped fn, a typed lambda (both check at
   entry) or an untyped lambda (no declared types to enforce; a typed boundary inside it still
   checks, its params being unknown kinds).
   **Loop helpers (ADR-0163).** Their params stay `Dyn` in slot 4, so nothing inside a loop body
   was ever trusted on checker types: an unknown kind is checked at every typed boundary, exactly
   as the same code inline. Round 2 adds kind PROOF: a helper param that every self-call passes
   unchanged (free variables, a for-loop's bound and backing list; a scan checks it, shadowing
   included) always holds its entry value, so it gets the entry argument's kind, noted where the
   enclosing body calls the helper (helpers are walked after their entry). That is what makes a
   `for x in xs` over a declared `List[i64]` check its elements (item 4), and drops the Cast on
   a free typed variable passed to a typed param inside a loop. State params stay unknown.
2. **Aborting handler clauses.** A handler with a clause that is not tail-resumptive (an abort, or
   a resume not in tail position) can end its `with` with the clause's value. In a fn with a
   checkable declared return, such a scope is bound and Cast (`let $cw$ = with H { .. }
   @cast($cw$)`), the body walked without a tail Cast; the kind inference answers unknown for such
   a scope. A tail-resumptive handler keeps the old shape (the Cast rides into the body). The
   let-bound scope compiles natively (checked: the abort shape still builds without the
   interpreter).
3. **Explicit `e as T`.** `as` with a bare named target that is not `f32` or a tensor head now
   parses to the check-tier marker `as_data(e, "T")` (it was a positioned parse refusal for
   primitive targets): `tc_as_data` refines a Dyn operand and refuses a statically wrong one
   (`5 as f64`: "cannot cast `Int` to `f64`" — no numeric conversion is invented). Elaboration
   (rw_call) turns it into `let as$v = e  @ty:T(as$v)` instead of erasing it; `elaborate_cast`
   meets that `@ty:` outside a let initializer and inserts the Cast (site "an explicit cast")
   when the operand's kind is not statically `T`. Data casts (`as Pair[i64]`) take the same path,
   so a Dyn value cast to a nominal type is now checked too.
4. **Container elements, checked on read.** A `List[T]`/`Dict[K, V]` whose element type has a
   checkable kind gets a CONTAINER kind (an interned code carrying the element kind and type
   text; its outer kind is still the list/dict cell). A read out of such a container — `get`,
   `index_at` (`xs[i]`), `get_or`, and so `for x in xs` (the hoist reads `get($xs$, $i$)`), dict
   reads, a match on a read — is Cast to the element type (site "an element read from
   `List[i64]`"), and its result is then that kind: the read is checked once, and later
   boundaries need nothing. A value written into one (`push`, `set`, `insert`) is Cast where it
   enters (site "an element written to `List[i64]`") when its kind is not the element kind. The
   container kind comes only from declarations (and helper entries, item 1), never from `tc`'s
   inference — see "Not decided here". Nested element types recurse (`List[List[i64]]` checks
   the inner list on the outer read and its ints on the inner read). The int test is the inline
   `and` + branch; the tag kinds (Str, List, Dict, closure, f64) now test inline too (low bit,
   `>= 4096`, header word) instead of calling `ax_cast_tag`, which matters for `List[f64]` loops.
5. **Wrong declarations exposed.** None this round: the compiler's own source, lib/std, the
   tour, the examples and all 124 test units ran green under the new checks (the compiler and the
   stdlib declare almost no element-typed containers and pass few typed fns as values). One test
   pin moved on purpose: polydata_tests expected the old parse refusal of `Pair(..) as i64`; it is
   now the positioned "cannot cast `Pair` to `i64`" check error, and a bare `as Pair` is the struct
   type instead of an erasure to Dyn. Raw handles in lib/std (net/proc `libc: i64`, `mem_alloc`
   buffers) are not used as fn values or stored in declared containers, so nothing new reaches
   them; they stay a raw-word-type item.

Measured cost (shared machine, `axc emit selfhost/artex.ax axc_main`, three alternating runs, both
binaries emitting the same final source): before 9.09 / 9.61 / 10.01 s, peak RSS 10.33 GB; after
9.28 / 10.05 / 10.09 s, peak 10.34 GB (+1-3% wall, +17 MB). The compiler's IR has 14 fewer Cast
sites (pass-through helper params prove kinds) and is 1.3% larger (the inline tag tests); no fn of
the compiler escapes as a value with a checkable param, so no wrapper is emitted for it. Hot
loops (a typed `for x in xs` over 2M elements, 100 passes, native, median of 5): `List[i64]`
summing 0.34 s before and 0.35 s after (not measurable: the read check is the `and` + branch, and
the result is then integer proof); `List[f64]` (accumulating `ftoi(x)`, so no float boxing)
0.51 s before, 0.58 s after (+0.35 ns per element: one header load and compare that the
following unbox repeats). A float-accumulating loop is dominated by boxing either way.

## Implemented, round 3 (2026-12-13): conditions, generic and row-declared escapes

Status: proposed — implemented in the working tree (claude-opus-5.5, tier-agreement lane; ADR-0152's
"agree or die named" applied to the differences the documentation probes measured).

1. **A condition is a boundary into Bool.** An `if`/`while` condition, a match guard, the operand
   of `!` (parsed as `if e { false } else { true }`) and each operand of `&&`/`||` get
   `@cast:b(e, "Bool", "<site>")` when `ck_k` does not prove the operand a Bool (or an `i64` the
   checker let through — kind 3 is left alone, the builtin-int-in-Bool-position precedent). Sites:
   "a condition", "the operand of `!`", "an operand of `&&`", "an operand of `||`", "a match
   guard". Before, each tier read truthiness its own way (native: any word but T(0); interpreter:
   `AVInt != 0`, every non-int false), so a Dyn `"s"` was true natively and false interpreted.
2. **What a Bool is at run time: exactly the fixnum 0 or 1.** Every producer (literals,
   comparisons, `&&`/`||`, Bool-typed builtins) yields those two words on both tiers, so the Bool
   kind's check is now STRICT — `(v | 2) == 3` natively (T(0)=1, T(1)=3), `AVInt(0|1)` interpreted —
   for every Bool target, not only conditions: a declared `Bool` parameter, `let`, return, field or
   `List[Bool]` element given a Dyn `5` now dies ("... expects `Bool`, but the Dyn value is an
   i64"). Before, the Bool kind shared the i64 fixnum test. `&&`/`||` results are now proved
   Bools (kind 9) since their operands are checked. Cost: the compiler's own source has 7 such
   sites (of 2,573 Casts); self-compile within noise of the other changes (see ADR-0152 ledger).
3. **Generic and row-declared fns escape through the wrapper.** The escape candidate (cx[15]) no
   longer excludes fns with type parameters or a declared `performs` row: a generic fn's
   type-parameter params are kind 0 (passed through), its other params are Cast at entry; a
   declared row is copied onto the wrapper (`@row:$cast$<f>`). Only evidence-carrying generics
   (a dimension/nat type param, `ev_collect`'s set — their records gain evidence params) stay
   unwrapped. A performing fn used as a value still has no native form (artex-j8g4); its refusal
   now names the user's fn, not the wrapper (llvm.ax `ll_fnref`).

Pinned on both tiers by `tieragree_tests.ax`.

## Implemented, round 4 (2026-12-24): builtin operands

Status: proposed — implemented in the working tree (artex-o9u.6; needs the owner's sign-off because
the interpreter's made-up answers below become deaths).

**The hole.** The native value-model builtins read the operand's cell without a tag test. A `Dyn` of
the wrong kind was therefore used as an address: `fn f(v) { len(v) }`, `f(4096)` passed `ax check`
and faulted natively, while the interpreter answered `0`. It was found through a list whose element
type was inferred (`let xs = ["a", "b"]`, a pushed `4096`, `len(get(xs, 2))`), but codegen never
used the inferred type: no container is needed. Checking reads from inferred containers, widening
the inferred type, or refusing the push would each have closed one route to the builtin, not the
builtin.

**The rule.** An operand of these builtins is a boundary like a typed parameter. `elaborate_cast`
inserts the Cast when `ck_k` does not prove the operand's kind (typeck.ax `ck_bops`, one table):

| Operand | Builtins |
|---|---|
| Str, List or Dict (the new kind `@cast:h`) | `len`, `slice_of`, `slice_from` (`e[a:b]`, `e[a:]`) |
| Str | `ord`, `str_to_int`, `char_at`, `substr`, `fval`, `read_file`, `getenv`, `system` (operand 1); `concat`, `write_file` (both) |
| List | `push`, `set` (operand 1) |
| Dict | `insert`, `has`, `keys`, `dict_copy` (operand 1) |
| f64 | `ftoi`, `fstr` (operand 1); `fadd`, `fsub`, `fmul`, `fdiv`, `flt`, `fle`, `feq` (both) |

A call through a value that is not a closure also dies (rt.ax `ax_closure_fn` tests the tag; it read
the callee's bytes as a code address). It reuses the wrong-arity message.

**What changes for programs.** On the interpreter, `len(4096)` was `0`, `concat(4096, "x")` was
`"x"`, `push(4096, 1)` was `[1]`, `ftoi(4096)` was `4096`; all now die with the round 1 message and
position, on both tiers. Natively each of them faulted, or read past a cell. An operand of proved
kind inserts nothing, so code over declared types is unchanged.

**Still trusted.** `Array[..]` and `f32` (the ADR-0147 witness floor), the raw-memory intrinsics, and
integer operands (`int_to_str("zz")` renders an address; it does not dereference it).

Measured cost (macOS arm64, three alternating runs, `ax emit` of the same `artex.ax`): 1.76-1.79 s
user before, 1.81-1.82 s after (+2%); peak RSS 1670 MB before, 1748 MB after (+5%); the compiler
binary is 4.14 MB before, 4.65 MB after (+12%), since most of its lists are `Dyn`. A loop of 30
passes over 1M strings doing `len`, `ord` and a dict read per element: 0.22 s before and after,
both with declared container types (the user functions' IR is identical) and without them.

Pinned on both tiers by `builtinops_tests.ax`.
