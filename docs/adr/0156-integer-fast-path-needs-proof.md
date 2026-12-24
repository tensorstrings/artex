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
- ~~Mixed string/integer ordering (`"a" < 1`) still differs across tiers.~~ Decided below
  (2026-12-13).
- Loop-helper parameters remain untyped (artex-i40t); they are now guarded, not typed.

## Owner direction (2026-12-12)

Accepted. The raw-word special case is a patch over `Dyn` naming two things; the real fix is a
separate raw-word type for the runtime and FFI floor, tracked as its own item and not blocking
this ADR.

## Decided (2026-12-13): a Str is not ordered against a number

Status: proposed — implemented in the working tree (claude-opus-5.5, tier-agreement lane).

Ordering is defined for number against number (integers and floats mix, as before) and for Str
against Str (byte-lexicographic, ADR-0149 W3). A Str against a number is a type error where both
static types are known (`tc_cmp`, unchanged: `AX0005 Str < Int`) and, through `Dyn`, a named
death at run time on both tiers:
`` error: `<`/`<=`/`>`/`>=` between a Str and a number is not defined - compare like with like (ADR-0156) ``
plus the ADR-0148 position. Before, native compared the Str cell's address with the number (`0`)
and the interpreter read the Str as `as_i = 0` (`1`). Native: rt.ax `ax_ord_mix` on the COLD arms
of `ax_ord_lt`/`ax_ord_le` (after the fixnum, float and Str·Str hits — the hot paths pay nothing)
and `ax_arith_ok`'s ordering kind now answers three ways (ok / compound·compound / Str·number) so a
user unit's call site bakes the right positioned message (llvm.ax `ll_disp_v`). Interpreter:
eval.ax `av_ord_mix` in `av_lt`/`av_le`. Pinned by `tieragree_tests.ax`.

Not decided: a compound value ordered against a scalar (`[1] < 5`) keeps the raw compare
(native: the address; interpreter: the compound reads as `0`) — rt.ax relies on a fixnum sentinel
compared with a cell in places; refusing it needs that audit first.

## Addendum (2026-12-24): a compound value is not ordered against anything

Status: proposed — implemented in the working tree (artex-o9u.4); the owner has not signed it.

This closes the "Not decided" paragraph above. An ordering is defined for number against number
and Str against Str only. When either operand is a list, dict, struct, enum, tuple or closure,
`<`, `<=`, `>` and `>=` die named on both tiers with the wording ADR-0151 gave two compounds:
`` error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151) ``
plus the ADR-0148 position. Before, `[1] < 5` compared the cell address natively (`0`) and read
the list as `0` on the interpreter (`1`).

The sentinel question: `rt.ax` and `gc.ax` compile as library units, whose orderings are raw word
compares unless an operand has float, string, list or `Dyn` evidence. This was checked by running,
not by reading every compare: the runtime and collector ran the compiler's self-emit and 19 test units on
macOS arm64 and Linux x86-64 without reaching the refusal.
In program modules the refusal is its own probe: the compiler re-emits itself to the fixpoint
without reaching it. A word that is neither a fixnum nor a cell of a known tag (a raw machine
word) keeps the raw compare.

Native: rt.ax `ax_ord_cls` classifies the pair on the cold arms of `ax_ord_lt`/`ax_ord_le` (after
the fixnum, float and Str·Str hits) and answers `ax_arith_ok`'s ordering kind. Interpreter:
eval.ax `av_lt`/`av_le`. Pinned by `tieragree_tests.ax`.
