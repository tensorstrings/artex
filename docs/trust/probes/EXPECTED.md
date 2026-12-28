# Probes and their recorded outcomes

Each `.ax` file here is a small program that backs a claim in `docs/trust/` or `docs/skills/`.
Outcomes recorded on 2026-12-19 against commit `e65c34a` (`axc` rebuilt from that commit,
fixpoint byte-for-byte), on a shared machine.

**Update (artex-820.2):** `m01_region_escape` now fails `check`, `verify` and
`build` with `AX0032` for both `AX_GC=0` and `AX_GC=1`. The row below records
the historical behavior.

**Update (artex-o9u.2):** `check` now rejects `h14_never_returns` and `v05_never_trusted` (`AX0006`),
`h09_no_handler_name` (`AX0025`), `e26_dup` (`AX0009`), `p15_unhandled_op` and
`h31_handler_missing_clause` (`AX0010`). Their rows below record the earlier behavior.

How they were run (copy them outside the repository first; build products land beside the
source), each under `ulimit -v 6000000` and `timeout 120`:

- native: `scripts/ax run f.ax` (also `scripts/ax check f.ax` where the outcome is about checking)
- interpreter: `env AX_STD_DIR=lib/std compiler/target/native/axc interp-run f.ax`
- verifier: `scripts/ax verify f.ax` (Z3 4.13.3 installed) or `--no-z3`

"both" means both tiers printed byte-identical output with the same exit status. A probe that
documents a hole is expected to keep producing the recorded outcome until the hole is fixed; when
it changes, update the documents (ADR-0174).

## Named deaths

| Probe | Outcome |
|---|---|
| `p01_ovf_add` | `+` overflow: `error: integer overflow in \`+\` ...` with position, exit 1, both |
| `p02_ovf_dyn_mul` | `*` overflow on untyped parameters: named, positioned, exit 1, both |
| `p03_div0` | `/` by zero: named, positioned, exit 1, both |
| `p04_mod0_dyn` | `%` by zero on untyped parameters: named, positioned, exit 1, both |
| `p05_list_oob` | `get(xs, -1)`: `index -1 out of bounds ...`, exit 1, both |
| `p06_str_oob` | `"abc"[3]`: named, exit 1, both |
| `p07_dict_miss` | missing key: named, exit 1, both |
| `p08_nonstr_key` | `has(d, 3)`: `dict key must be a Str`, exit 1, both |
| `p09_match_tail` | scalar `match` with no arm in a function's result position: dies named on both tiers (the reference's control page still says the interpreter answers 0) |
| `p10_cast_param` | `Dyn` `Str` into an `i64` parameter: boundary death at the call, exit 1, both |
| `p11_dyn_cond` | `Dyn` `Str` as an `if` condition: `a condition expects \`Bool\``, exit 1, both |
| `p12_str_lt_num` | `"a" < 1` through `Dyn`: named, exit 1, both |
| `p13_compound_lt` | `[1] < [2]`: named, exit 1, both |
| `p14_read_missing` | `read_file` of a missing path: named, exit 1, both |
| `p15_unhandled_op` | operation with no handler: `error: unhandled effect op \`ask\` ...`, no position, exit 1, both |
| `p16_dynfield` | field read on an `i64` through an untyped parameter: named, positioned, exit 1, both |
| `p17_panic` | `panic`: `error: panic: boom`, positioned, exit 101, both |
| `p18_tuple_dyn` | `t.2` on a `Dyn` pair: `ax check` accepts; dies named with its position, exit 1, the same words on both (ADR-0220) |
| `p19_assert_rt` | `assert(c, msg)` fails: named, exit 101, both |
| `p20_neg_ovf` | `-` overflow: named, exit 1, both |
| `h28_oom` | under `ulimit -v 300000` only: `error: out of memory - a runtime allocation failed ...`, exit 1 (native) |
| `h29_stack` | under `ulimit -s 8192` only: non-tail recursion that fills the stack: `error: the stack is full: the calls are nested too deeply`, exit 1, both tiers (ADR-0220; it was a bare `SIGSEGV`). This probe itself prints its sum natively, because the compiler finds a formula for it |

## Holes and checks

| Probe | Outcome |
|---|---|
| `h01_compound_vs_num` | `lt([1], 5)`: check ok; dies named and positioned, exit 1, both (artex-o9u.4; it printed `0` natively and `1` interpreted) |
| `h02_lin_return` | a `lin` value returned and used twice by the caller: check ok, prints 42, both |
| `h03_break_dyn` | `flag + 1` (`flag: Bool`) after a `break` loop: check ok, prints 2, both |
| `h04_narrow` | `u8` 200 + 100: dies named (integer out of range), both |
| `h05_char_at` | `char_at("abc", 9)` and `argv(7)`: length 0, both (total by design) |
| `h06_inferred_elem` | `push(xs, "three")` into `let xs = [1, 2]`: refused by `ax check`, `AX0005` at the pushed value (artex-o9u.5; before: check ok, read back `three`) |
| `h06b_declared_push` | `push(ys, 3)` into `let ys: List[Str]`: refused by `ax check`, `AX0005` at the pushed value (artex-o9u.5; before: check ok, died named at the write) |
| `h07_replay` | non-tail resume: `start` printed twice; native falls back to the interpreter with a `note:`; both agree |
| `h08_proved_traps` | `inc(x where x >= 0) -> where result > x` is PROVED; `inc(2^62-1)` dies with overflow, both |
| `h09_no_handler_name` | `with NoSuchHandler { 1 }`: check ok, prints 1, both |
| `h10_lambda_untyped` | an untyped lambda parameter takes a `Str`; caught at the caller's typed return; message names `apply$spz$0$lam$43`, both |
| `h11_generic_value` | a generic function called through a `Dyn` value checks its non-`T` parameter at entry, both (VISION §3 says it does not: stale) |
| `h12_shallow_nested` | `Dyn` `[[1, 2], ["a"]]` into `List[List[i64]]`: dies at the inner element read, both |
| `h12b_shallow_accept` | `Dyn` `["a", "b"]` into a `List[i64]` parameter: accepted, `len` is 2, both |
| `h13_fnlet_arity` | `let f: (i64) -> i64 = fn(a, b) => a + b`: check refuses it at the lambda, with both argument counts (ADR-0220) |
| `h14_never_returns` | `fn bug() -> Never { 5 }`: check ok, prints 5, both |
| `h15_bool_render` | Bool through `Dyn` prints `1`; `[true]` prints `[1]`, both |
| `h16_struct_update` | `P(x: 5, ..p)`: prints `P(5, 2)`, both (ADR-0217; before: refused, `AX0015`) |
| `h17_field_assign` | `p.x := 5`: `AX0018 only a \`var\` and a place behind a \`Ptr\` can be written with \`:=\`` |
| `h18_method` | `p.double()` with no `double` fn: `AX0005 no method \`double\` on \`P\`` (`axc interp-run` prints an interpreter error and `0`, exit 1) |
| `h19_return` | `return a`: `AX0003 unbound variable \`return\`` |
| `h20_let_tail` | block ending in `let`: `AX0002 ... a block cannot end with a \`let\`` |
| `h21_bool_int` | `if 1`: `AX0005`; but `axc interp-run` runs it (prints `x`, `2`): interp-run does not type-check |
| `h22_ufcs` | `p.double()` calls `fn double(p: P)`; `"hello".substr(1, 3)` works; both print 42, ell |
| `h23_structure` | `structure`/`instance` overloads `==`; both tiers print `1`, `0` (not true/false) |
| `h24_bounded` | a bounded generic calling an instance operation bare: `AX0004` (not pursued) |
| `h25_raw_literal_store` | `store8` into a literal's cell: native prints `hello`, interpreter prints blanks |
| `h26_mem` | `load64` far past a 16-byte block: native prints 0, interpreter `SIGSEGV` (139) |
| `h27_gc_leak`, `h27b_gc_on` | 300,000 short lists: 29.9 MB peak RSS native default, 11.2 MB with `AX_GC=1` |
| `h30_print_arity` | `print("a", 1)`: `AX0005`, the builtin `print` takes 1 argument (artex-o9u.4; the extra argument was dropped). `axc interp-run` alone refuses it with the same words (ADR-0220) |
| `h31_handler_missing_clause` | handler with no clause for `two`: check ok; dies `unhandled effect op \`two\`` on both (native after a fallback note) |
| `h32_set_oob` | `set(xs, 10, 99)` on a 3-list: dies named and positioned, exit 1, both (artex-o9u.4; it was a silent no-op) |
| `m01_region_escape` | region-born list stored outward through a helper: native default prints `[11, 22, 33]`, interpreter `[11, 22, 33]`, native `AX_GC=1` prints `7` |
| `m02_memtok` | use after `mem_free`: `ax verify` prints a `manual ... use of \`p\` after free ... REFUTED` line, headline `verify FAILED`, exit 1; run prints 0 |
| `t01_run_args` | `scripts/ax run t01_run_args.ax A B` prints the program path and two empty lines; the built binary and `axc interp-run` print `A`, `B` |
| (not kept) | a file named `a$(touch PWNED).ax`: fixed: `ax run` used to create `PWNED` (the name reached a shell unquoted). Now covered by `scripts/hostile-names.sh` |

## Verifier

| Probe | Outcome (`ax verify`) |
|---|---|
| `v01_verify_overflow_arg` | `id(2^62-1)` with `where x >= 0`: call site UNDECIDED "coefficient out of range"; no trap |
| `v02_pure_measured` | `pure fn` with `decreases`: plain `PROVED [native, checked]` |
| `v03_where_runtime` | refuted call site: verify exit 1; `ax run` prints -2 on both tiers (no run-time check) |
| `v04_assert_erased` | `assert x > 100`: REFUTED, exit 1; run prints 1 on both tiers |
| `v05_never_trusted` | a returning `-> Never` fn on a branch: OUTSIDE PROFILE, not PROVED |
| `v06_closure_contract` | call through a function parameter: OUTSIDE PROFILE "function values" |
| `v07_list_contents` | `get(xs, 0)` against `result > 0`: UNDECIDED with a `len(xs)` reason (the profile says a builtin other than `len` is OUTSIDE PROFILE) |
| `v08_assume_term` | recursion without `decreases`: `PROVED (assuming termination ...)`, bare `ok`, receipt lists "termination of `up`" |
| `v09_mutual` | mutual recursion with measures: "no recursive call (nothing to prove)", both PROVED (assuming termination) |
| `v10_loop_noinv` | loop result without invariant: OUTSIDE PROFILE naming the loop |

## Common mistakes (messages quoted in `docs/skills/artex-language/errors.md`)

`e01`-`e31`: each prints the `ax check` message quoted there. Notable outcomes:

| Probe | Outcome |
|---|---|
| `e09_int_type`, `e09b_typo_type` | an unknown type name (`int`, `Strng`) is accepted and checks nothing: `fn f(x: Strng) -> Strng { x + 1 }`, `f(1)` prints 2, both |
| `e13_option_noimport` | `Some`, `None`, `Option[i64]` work without `use std::option` |
| `e17_main_noreturn` | `fn main() { print("hi") }`: prints `hi` once, exit 0, on both: a result of `main` that is no integer is dropped (ADR-0220) |
| `e17b_main_str` | `fn main() { "result" }`: prints nothing, exit 0, on both (ADR-0220) |
| `e22_effect_undeclared` | `AX0010`; its help line says `handle fail(..)` where the effect name `Fail` is meant |
| `e26_dup` | two `fn f` in one flat file: check ok, the last one wins, both |
| `e27_cap_binder` | `AX0017` with no position printed |
| `q01_std_behaviour` | `lines` keeps blank lines, no empty last element for a trailing newline; `parse_int(" -2")` is `None`, `parse_int("-2")` is `Some(-2)`; `sort_by` returns a new list, both |
| `q02_inv_print` | `AX0022` message prints `2 * s == i * (i + 1)` as `2 * s == i * i + 1` |

## Gates (run alone on 2026-12-19)

| Gate | Result |
|---|---|
| `scripts/ax-oracle.sh` | 13 files, 307 VCs: 295 agree, 0 RED, 2 worklist, 10 undecided by both; 295 certificates checked, 0 rejected |
| `scripts/ax-lean-oracle.sh` (`AX_LEAN` = Lean 4.36.0) | 282 agree, 0 RED, 13 Lean-could-not-prove, 12 undecided by both; 268 replays accepted, 0 rejected |
| `scripts/ax-verify-fuzz.sh` | 19 batches, 379 functions, 52 s: 150 PROVED, 49 REFUTED, 180 UNDECIDED, 0 withdrawn, 0 rejected, 0 RED |
| `scripts/ax-model-oracle.sh` | 7 machines, 24 properties: 23 agree, 0 RED, 1 native-only; 5 counterexamples replayed in Quint |
| `scripts/rebuild-native.sh` | fixpoint byte-for-byte; 4 min 12 s, 2.28 GB peak RSS; the checked-in seed equals gen2 |
