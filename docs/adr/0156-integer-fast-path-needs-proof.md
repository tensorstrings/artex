<!-- fable-5.2 · 2026-12-12 · context: the whole-language sweep found native arithmetic on
     values of unknown static type computing on raw words (`h("foo","bar")` with Dyn params
     printed a pointer sum natively, `foobar` on the interpreter). This ADR records the rule
     the fix lane implemented. Proposed until the owner signs it. -->

# ADR-0156: The integer fast path needs proof — unknown operands are guarded, not trusted

- Status: accepted (owner, 2026-12-12) — implemented
- Date: 2026-12-12
- Beads: artex-hyyi (resolved); artex-hsa6.3 (partly: loop-header compares); one rung of the
  artex-bxnr census
- Refines: ADR-0152 (tiers agree or die named), ADR-0154 F1 (checked arithmetic)

## Context

Every value is a tagged word. Native codegen chose between inline integer arithmetic and
the runtime dispatcher with an evidence heuristic (`fs_dyn`) that treated "no evidence of
non-integer" as "integer". A `Dyn` or unannotated parameter, a closure result, a
match-bound payload, or a container read therefore took raw integer arithmetic: strings
were added as addresses, floats as cell pointers, and `"b" < "a"` compared words. The
interpreter was right in each case, so the two tiers disagreed on checked programs —
the exact failure ADR-0152 forbids.

## Decision

In program modules, for `+ - * / %` and `< > <= >=`:

1. **Both operands proven integer** — inline checked op. Proof is static: an integer
   literal; a parameter or `let` declared with an integer type; a call to a function
   declared to return an integer type or to an integer builtin; a comparison or boolean
   result; an integer op on proven integers.
2. **Evidence of float, string, or list** — the runtime dispatcher, as before.
3. **Anything else** — a run-time guard: one `and` and a bit test on the two words. If
   both are fixnums the same checked inline op runs; otherwise the dispatcher is called.
   A death raised by the dispatcher in a user unit carries the source position.

Library units that use the raw memory intrinsics (`rt.ax`, `gc.ax`) keep raw operations,
keyed on the same gate as the ADR-0154 F1 checks.

**Raw words count as integers.** The systems-floor intrinsics that return untagged machine
words (`mem_alloc`, `load64`, `untag`, the `sys_*` family, `dlopen`/`dlsym`, `call3`/`call6`)
are integer evidence, and so are `let`s bound to them. Without this the guard sees an even
word, takes it for a heap cell, and the dispatcher dereferences it — the compiler's own JIT
tested `dlopen` handles with `h < 1` and crashed (found by the full suite, fixed the same
day). A raw word that reaches an ordered compare through an untyped parameter is still
exposed; `is_null(h)` is the safe idiom. The root cause is that `Dyn` names both "a dynamic
value" and "a raw word" — two types wearing one name.

The absence of evidence is no longer evidence. The cost of not knowing is one predictable
branch, not a wrong answer.

## Measured cost

The compiler compiling itself (251 guard sites): 6.01–6.04 s before, 6.00–6.08 s after.
`fib(40)`, a typed `while` loop, and a typed tail-recursive loop: no measurable change.

## Not decided here (open)

- ~~**Declared types are trusted at the boundary.**~~ Decided by ADR-0159: the Cast at the
  Dyn-to-typed Boundary is inserted at call arguments, typed `let`s, declared returns and typed
  construction, and dies named and positioned on both tiers (its residuals are listed there).
- Mixed string/integer ordering (`"a" < 1`) still differs across tiers.
- Loop-helper parameters remain untyped (artex-i40t); they are now guarded, not typed.

## Owner direction (2026-12-12)

Accepted. The raw-word special case is a patch over `Dyn` naming two things; the real fix is a
separate raw-word type for the runtime and FFI floor, tracked as its own item and not blocking
this ADR.
