<!-- claude-opus-5.5 · 2026-12-13 · context: a loop body was checked with every captured
     variable at `Dyn` (artex-i40t; ADR-0160's open item "loop bodies stay gradual"). This ADR
     records the rule the lane implemented. Proposed until the owner signs it. -->

# ADR-0163: Loop Bodies Are Typed

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
- Date: 2026-12-13
- Beads: artex-i40t (items (a), (b) and (c) close; (d) open)
- Refines: ADR-0116 (the loop hoist), ADR-0160 (Bool; its `while`-condition re-check is
  subsumed), ADR-0129 N3 (nat evidence), ADR-0156/0159 (why codegen and the Cast do not read
  the new types)

## Context

parse.ax hoists every `while` and `for` into a `$loop$` helper fn at parse time, before any
types exist. The helper's parameters are the loop's state variables (the `var`s the body
assigns), the cursor protocol (`$i$`, `$b$`, `$xs$`) and every enclosing local the body reads.
Their declared types (record slot 4) were all `Dyn`, except an `f64` mark on a state variable
the float-shape scan proves is always assigned a float (ADR-0144 F1a). So the checker saw a
loop body at the dynamic pole: `flag + 1` with `flag: Bool`, or `g(s)` with `s: Str` and
`g(n: i64)`, passed `ax check` inside a loop and failed outside it. A dim-generic call in a
for-body could not infer its evidence and was refused, a typed f32 array read through a helper
parameter read the raw buffer as a list (`len(a)` answered a pointer), and every state variable
came out of the loop as `Dyn`. Several patches had covered single symptoms: `loop_cond_ok`
re-typed a `while` condition at the entry call (ADR-0160), `fs_hlp_marks` gave helper params
ordering evidence, `lpi_infer` proves loop params integer for codegen (artex-hsa6.3).

## Decision

1. **The checker types a helper from its calls.** A new pass `type_loops` (typeck.ax) types
   every body that hoisted a loop with a sink in its type environment. `tc_call` records the
   argument types of each call to a `$loop$` helper: the entry call at the join, where the
   enclosing variables have their real types, and the helper's own self-call, which carries the
   values the state takes on the next iteration. Per parameter the observations are joined:
   equal types stay, different types give `Dyn`, and an ill-typed argument joins as nothing (so
   `acc := acc + "s"` cannot widen `acc` to `Dyn` and hide its own error). The helper is re-typed
   under its new parameter types until its self-call stops widening a parameter (each widens at
   most once). Nested loops are reached through the outer helper's body. While the pass runs, a
   helper that is not typed yet answers bottom (`TyErr`, which joins as nothing, and the walk
   continues past it), so an inner loop cannot widen its outer loop's state before its own result
   is known. Whole rounds repeat until the table is stable, because a later loop's entry types
   depend on an earlier loop's result; a table that does not settle in eight rounds is dropped,
   which is the old all-`Dyn` behavior. Only the bodies that hoisted a loop are typed (a helper's
   name carries its enclosing fn); a loop-free unit pays one key scan.
2. **The result rides the ftable, not the record.** `ftable["@lptab"]` maps each helper to
   its parameter types, its result type and the enclosing fn's nats it receives. `def_tenv_k`
   binds a helper's parameters from it, so every def check, diagnostic re-walk and the
   evidence pass see the body as if inline. A call to a helper answers its result type: the
   single state variable's type for the scalar exit, a tuple of the states' types for the
   carrier exit, read back by the join's `get($lv$, i)` rebinds (tc_index allows a literal
   index into a tuple only on a `$`-named base, which no user can write). So state variables
   keep their types after the loop.
3. **Mutation is the inline rule.** A state variable that the body reassigns to a different
   type is `Dyn` inside the body, because inline the same rebind is a shadowing `let` that
   changes the name's type; it is not an error, exactly as it is not one outside a loop. A
   break/continue loop's state comes back through the abort carrier, so its state is typed only
   when the carrier's element types agree; its free variables are always typed.
4. **Diagnostics.** An error in a helper is reported by the ordinary def check: in the
   enclosing fn's name (`surface_fn`), at the user's source position. `loop_cond_ok` is removed:
   the helper's own condition check now sees the real types, and `def_reason` keeps the
   ADR-0160 wording ("a `while` condition must be a Bool") for a `while` helper.
5. **Dim-generic code in loops (artex-i40t (a)).** The hoist passes a dim-generic fn's nats to
   every loop helper as parameters (a new scope kind `n`, not rebindable), and `type_loops`
   records them as the helper's nats, so a dim-generic call inside a for-body infers its
   evidence as a term over them. An Array type whose dims name a variable that is not a helper
   parameter is recorded as `Dyn`, never left unbound.
6. **One fact reaches codegen (artex-i40t (b), (c)).** A helper parameter whose table type is
   an f32 Array is declared that Array in slot 4, so the elementwise/index/`len` folds fire
   inside loop bodies and the raw buffer stays raw across the helper boundary. This is sound
   because an Array type is representation evidence (ADR-0147: only typed sources produce one).
   For the same reason a `for x in v` over a plain in-scope name now reads `v` directly at the
   join instead of through a fresh `$xv$` binding (the snapshot semantics are unchanged: the
   entry call evaluates `len(v)` and `v` once), so a tracked f32 array subject keeps its type.
7. **Nothing else reaches codegen or the Cast.** The checker's other types are gradual: `Dyn +
   i64` types `i64`, a `get` from a `List[i64]` is trusted, a `Dyn` argument is compatible with a
   typed slot. Writing them into slot 4 would let llvm.ax treat them as integer proof (ADR-0156)
   and drop checks inline code keeps, or make ADR-0159 insert a Cast on the self-call on every
   iteration. So slot 4 keeps its codegen meaning, `elaborate_cast` keeps reading it, and no Cast
   is added or removed. `lpi_infer` and `fs_hlp_marks` stay: they derive kind proof and ordering
   evidence from llvm.ax's own sound evidence, which the checker's types cannot replace.

## Measured cost

Shared machine (other agents running), `axc emit selfhost/artex.ax axc_main`, three alternating
runs, both binaries emitting the same (final) source:

- before: 7.27 / 7.19 / 7.19 s, peak RSS 8.525 GB
- after: 7.29 / 7.27 / 7.16 s, peak RSS 8.549 GB (+24 MB, +0.3%; time within noise)

The compiler IR the two binaries emit is byte-identical (the compiler's own loops type cleanly
and contain no Bool rendering). `ax check` of the whole compiler: 14.06 s / 14.89 GB before,
13.99 s / 14.90 GB after. `type_loops` itself is about 14 MB of the self-compile's peak.

A first version rendered Bools in a separate whole-unit walk; it cost about 160 MB of peak RSS on
the self-compile, because every AE `match` arm test materializes the variant name as a heap Str
on the native tier, and a region bracket around the walk did not lower the peak of the default
(collector-off) self-compile. Folding the rewrite
into the existing Cast walk (ADR-0160 addendum) removed that cost entirely.

Loop codegen is unchanged for scalar state (slot 4 keeps its meaning): a typed `while` sum
(300M iterations) and an `f64` accumulator loop (100M iterations) compile to the same IR with
both binaries (identical apart from the file name baked into the positioned-death strings) and
run in 0.23 s and 0.07 s with either.

## Open

- **artex-i40t (d)** (a float list literal passed to a builtin, `print([1.0])`) is not a loop
  question and is not addressed.
- **Typed-let f32 arrays.** `let a: Array[f32, 3] = [..]` followed by `len(a)` (outside any loop)
  prints the raw float bits on both the old and the new compiler; a `for x in a` over such a let
  therefore still fails. Found while testing (c); the untyped `let a = [1.0, ..]` form works.
- **Kind proof from checker types.** Promoting a checker type to codegen proof needs either a
  Cast on the helper's entry and self-call arguments the kinds cannot prove, or a kind-sound
  subset of the checker's types. Neither is done here, so `lpi_infer` stays.
- **Break/continue loops** come back through the abort carrier, whose element types are joined;
  their state variables are typed only when those agree (commonly `Dyn`). Free variables are
  always typed.
- **Instance-method bodies** (`@iops`) that contain loops are not roots of `type_loops`; their
  helpers stay all-`Dyn`.
