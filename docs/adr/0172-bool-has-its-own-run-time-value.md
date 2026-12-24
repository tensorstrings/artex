<!-- claude-opus-5.5 · 2026-12-19 · context: owner ruling 2026-12-19 (ADR-0167): "Bool gets its own
     run-time representation". ADR-0160 made Bool a static type whose run-time value was the fixnum
     1/0, so a Bool that lost its static type printed `1`, the boundary Cast could not tell a Bool
     from 0/1, and `true == 1` held through Dyn. Proposed until the owner signs it. -->

# ADR-0172: Bool Has Its Own Run-Time Value

- Status: proposed — implemented in the working tree
- Date: 2026-12-19
- Refines: ADR-0160 (Bool is a type; its addenda), ADR-0159 (the boundary Cast), ADR-0169 (the
  inlined runtime fronts, constant cells), ADR-0156 (integer evidence), ADR-0153 (the collector)

## Context

At run time a Bool was the fixnum `1` or `0` on both tiers. Consequences: a Bool printed `1`
whenever its static type was not visible where it was rendered (through `Dyn`, out of a
container, a generic at `Bool`, a composite printed whole: `print([true])` showed `[1]`,
`print(Some(true))` showed `Some(1)`); the ADR-0159 Cast could not tell a Bool from the integers
0 and 1 (a `Dyn` `1` passed as a `Bool`, a `Dyn` `true` passed as an `i64`); `true == 1` was true
through `Dyn`; and ordering or arithmetic on a Bool that crossed `Dyn` computed on 1/0. The
ADR-0160 addendum patched printing with a static rewrite (`print(b)` to
`if b { "true" } else { "false" }`) where the kind walk could prove the type, and listed the cost of
a real representation.

## Decision

1. **Representation (native).** `false` and `true` are the two immediate words **2** and **6**.
   They are even (not fixnums: the low bit is the fixnum tag), non-zero and below 4096 (no
   mappable page, so never a cell pointer), and they differ in bit 2 only. So:
   - a condition is one compare, `icmp eq v, 6`;
   - the Bool Cast is `(v | 4) == 6` (two instructions, no call);
   - `!b` is `xor b, 4` (used by the fused byte compare's `!=`);
   - a comparison is `icmp` + `select i1 c, 6, 2`, which LLVM folds into the branch that tests
     it: no Bool is materialised unless it is stored, passed or returned.
   No heap allocation and no new cell kind for the collector to learn (option (a) of the brief;
   constant cells with a new header kind were not needed).
2. **Representation (interpreter).** A new `AV` variant `AVBool(Bool)`. The two tiers do not
   share a representation; they share behaviour, which every unit diffs.
3. **Printing.** Values print themselves: rt.ax `ax_render` and eval.ax `av_show` render the two
   values as `true`/`false` in every position. The ADR-0160 addendum's static rewrite in
   typeck.ax `ck_w` is **removed** (one mechanism, not two).
4. **Equality.** A Bool equals only the same Bool. rt.ax `ax_eqd` answers identity for any
   immediate word before reading a header; eval.ax `av_seq` compares `AVBool`s. Through `Dyn`,
   `true == 1` is `false`. Two statically-proven Bools compare with an inline `icmp` (`fs_bool`,
   the `fs_int2` fast path's twin).
5. **Ordering and arithmetic through `Dyn` die named.** `ax_ord_lt/le` (and `gt/ge`, which
   delegate) die with "`<`/`<=`/`>`/`>=` on a Bool is not defined - a Bool has no order (ADR-0172)"
   when either operand is a Bool (`ast.ax ord_bool_msg`; a user unit's positioned bake goes
   through `ax_arith_ok`'s new answer `T(3)`); the arithmetic dispatchers already die on a
   non-numeric operand ("arithmetic on a non-numeric value ...", the existing wording). The
   interpreter's `av_lt/av_le` and `av_isnum` are the twins.
6. **The Cast.** Kind 9 (a proven Bool) is its own Cast kind, no longer cast-equivalent to the
   fixnum kind (`ck_fx(9) = 9`): a `Dyn` `1` crossing into `Bool` dies "... expects `Bool`, but the
   Dyn value is an i64", a `Dyn` `true` crossing into `i64` dies "... the Dyn value is a Bool"
   (`cast_kind_txt("b")`, rt.ax `ax_cast_kind`, eval.ax `av_cast_kind`). A condition position
   skips the Cast only for a proven Bool (kind 9); an integer-kind condition the checker let
   through (a `Dyn`-typed integer builtin) is now Cast-checked instead of trusted.
7. **Builtins.** `has`, `flt`, `fle`, `feq` and now `isfix`, `is_null` answer a Bool in programs
   (typeck: `TyBool`, kind 9). `tag` stays `Dyn`. `bool_to_int(b)` stays the only conversion (a
   parse desugar to `if b { 1 } else { 0 }`). `!=` over an `eq` instance is
   `if eq(..) { false } else { true }` (it was `1 - eq(..)`, arithmetic on a Bool).
8. **Patterns.** `true`/`false` patterns compare against the Bool words natively and against
   `AVBool` on the interpreter; a `Dyn` `1` or `0` matches neither (it falls to `_`).
9. **Dict keys.** Unchanged: a dict key must be a `Str` (ADR-0152), so a Bool key dies named like
   an integer key, and `std::set` (a dict) holds `Str` elements. A Bool is a fine dict value. The
   brief's "Bools work as dict keys and in sets" conflicts with the ADR-0152 key law; the key law
   was kept and the conflict is recorded here.

### The raw floor (where the boundary is)

rt.ax and gc.ax are lib units (cabi 1): `Dyn` is a raw machine word there, a condition reads any
word but `T(0)` as true, and comparisons yield the raw fixnum truth `T(0)=1`/`T(1)=3`. They keep
exactly that. **Every rt.ax function returns raw truth** (`ax_eq`, `ax_ne`, `ax_ord_*`, `ax_has`,
`ax_has_p`, the `ax_flt/fle/feq` floor, the fused `ax_char_eq1`/`ax_index_eq1_p`, and `isfix`/
`is_null`/`bufwit_bad`'s inline lowerings); the program-side code generator converts at the call
(`ll_b_rt`: `icmp ne r, 1` + `select`), and LLVM folds the conversion into a branch when the
result only feeds a condition. This keeps rt.ax representation-agnostic, which is also what makes
the bootstrap work in one step (below). The match/pattern sites that call `ax_eq` or
`ax_is_variant_r` and branch on the result keep testing raw truth. The JIT's library units are
program modules (cabi 0): a `-> Bool` JIT'd fn answers a Bool word, which `jd_wrap` turns into an
`AVBool`.

## The audit (every place that treats "even and non-zero" as a pointer)

- **rt.ax tag probes.** A new `ax_imm(v)` ("a fixnum, or a word below 4096") guards every probe
  that reads word 0 of a user value: `ax_isflt`, `ax_is_cpd`, `ax_islist`, `ax_eqd`, `ax_get_slow`,
  `ax_getor`, `ax_ord_index_slow`, `ax_index_eq1_slow`, `ax_is_variant`, `ax_rres_copy` (region
  promotion passes an immediate through), `ax_ms_rgchk`. The ADR-0169 inline-listed fronts
  (`ax_isstr`, `ax_get_p`, `ax_index_at_p`, `ax_ord_index_p`, `ax_index_eq1_p`,
  `ax_is_variant_r`, `ax_field_chk`) spell the same test inline (`isfix(c)`, then `c < 4096`)
  instead of calling `ax_imm`: their copies land in every program module, including gen1, which
  links the seed's rt.ll (no `ax_imm` there). `ax_cast_cell` already tested `< 4096`; `ax_cast_kind`
  names a Bool before its raw-word arm; `ax_render` renders it before any header read. The
  arithmetic dispatchers, `ax_arith_ok` and `ax_min/max` reach a Bool only through the guarded
  probes (a Bool is not numeric: they die named).
- **Not guarded (unchanged contract).** Builtins that assume their receiver's kind without a
  probe (`len`, `push`, `concat`, `keys`, ...) dereference a Bool exactly as they dereference a
  fixnum today (address 2..14 + offset: a SIGSEGV on the null page, never a silent read). Typed
  code cannot reach them with a Bool; a `Dyn` misuse crashes as an integer misuse does.
- **ADR-0159 inline Cast tests.** The header-kind inline test is "low bit clear, `>= 4096`,
  header word": a Bool fails the second test and is refused without a load.
- **The collector.** `ax_gc_mark_val` skips fixnums and looks every other word up by address
  (`ax_gc_snapfind` -> `ax_gci_lookup`: a predecessor binary search over the snapshot, then the
  header check of the *found* entry). A word below every heap address has no predecessor
  (`pos = -1`) and is skipped without any dereference; `ax_gci_root` (the conservative stack and
  arena scan) is the same lookup. No collector change; no new cell kind.
- **`is_null`** compares the raw word with 0: a Bool is not null.
- **Synthesized conditions in program modules.** The code generator builds a few ASTs itself.
  One used the lib idiom `if frop - i { .. } else { <clause i> }` (an integer condition) to fan a
  multi-shot handler out to its clauses (llvm.ax `ms_dispatch_ast`); under the new condition test
  every frontier ran the last clause. Found by `ad_tests` (the FoldRev multivar/fanout pins
  answered 9 for 10), now `if frop == i { <clause i> } else { .. }`. A search for other
  synthesized `AIf` over an integer (`ASub`, a bare call, a bare variable) in llvm.ax, parse.ax and
  typeck.ax found none; the loop hoist's break/continue flags are compared with `== 1`. The
  typeck rewrite of `!=` over an `eq` instance used `1 - eq(..)` (decision 7).
- **The interpreter.** Every exhaustive `match` over `AV` gained an `AVBool` arm (as_i reads 0,
  as_list/as_map empty, the slice/index/get receivers die as for an integer receiver, the JIT
  entry gate refuses a Bool argument so the call is interpreted).
- **The legacy VM (vm.ax/emit.ax).** Unchanged: it is the interpreter-tier `vm_run_program`
  tower hook (an abort stub natively), with its own int-encoded Booleans inside its bytecode. Its
  Bools print as `1`/`0`; recorded as open below.
- **The JIT.** `jd_wrap` handles a `Bool` result. A JIT'd `$loop$` carrier (`jd_wc_go`) still
  wraps every slot as `AVInt`; the J(a) gate admits int-shaped loops only, so a Bool loop state
  should not reach it, but this was not exercised (AX_JIT=1 only); recorded as open.

## The bootstrap

No staged seed was needed. Because rt.ax keeps raw truth and only the program-side code
generator changed, the chain is: the old seed compiles the new source into gen1 (old
representation for gen1's own Bools, new code generator), gen1 emits gen2 (new representation
throughout), gen2 emits gen3 (under AX_GC=1) and `gen2 == gen3` byte for byte on the first
attempt. The compiler's own source had to be representation-agnostic, and was, apart from one
`isfix(a) == 1 && isfix(b) == 1` in eval.ax (now `isfix(a) && isfix(b)`, legal under both
checkers) — the fixpoint is the detector: any place the compiler relied on a Bool being 1/0 in
its emit path would have made gen3 differ from gen2. One bootstrap trap was hit and is now
documented in rt.ax: an ADR-0169 inline-listed front may not call an rt.ax function the
seed-vintage rt.ll lacks (gen1 links the seed's rt.ll), so the first attempt failed at the gen1
link on `ax_imm`. Seeds: `/tmp/axbool2/seed/stage0-original` (the checked-in seed) and
`/tmp/axbool2/seed/stage1-final` (gen2 of this change, re-blessed), with a note in each.

## Measured cost

Shared 16-core machine with load average 59-85 during all measurements, so wall times are noisy.

- **Hot loops.** Optimised machine code of the benchmark programs, base vs new (`clang -O2 -S`
  of each axc's emit, instructions per user function): `intloop` 233 = 233 and `fib` 177 = 177
  (identical: comparisons feeding branches never materialise a Bool); `strscan` 503 -> 512 and
  `enum_interp` 428 -> 431. Every added instruction pair is the receiver test `cmp $8192 / jle`
  (the tagged form of `c < 4096`) in an inlined ADR-0169 front (`s[i]`, a variant test): one
  compare and a predictable branch per indexed read or variant match. Full-size workloads, best of
  5, base / new (C -O2 of the same run in brackets): ledger 0.27 / 0.28 s (0.04 / 0.06), intloop
  0.16 / 0.12 (0.08 / 0.06), fib 0.22 / 0.16 (0.14 / 0.08), strscan 0.16 / 0.12 (0.08 / 0.05),
  enum_interp 0.15 / 0.09 (0.11 / 0.08); all answers match the C reference. The C reference
  itself moved by up to 1.7x between the two runs, so these show no regression beyond noise and
  no improvement either. `bench/run.sh --quick` (c-O2, ax-typed, ax-dyn, ax-typed-gc): every cell
  `ok` on both trees.
- **Self-compile** (`axc emit selfhost/artex.ax`, alternating base/new, 3 rounds): base 6.20 /
  7.24 / 6.85 s, new 6.40 / 7.53 / 6.49 s; peak RSS 2.285-2.288 GB base, 2.281-2.282 GB new.
- **Size.** 290 insertions / 172 deletions in the compiler (llvm.ax 174 lines touched, eval.ax
  166 incl. the `AV` arms, rt.ax 67, typeck.ax 41, ast.ax 10, parse.ax 4 comment lines) — within
  the ADR-0160 addendum's estimate.

## Consequences

- A Bool prints `true`/`false` in every position on both tiers; the ADR-0160 addendum's list of
  cases that printed `1`/`0` is empty.
- Programs that relied on Bool-as-integer through `Dyn` now die named: `flag + 1` after a
  `break` loop (pitfalls item 15), `true < x` through `Dyn`, a `Dyn` `0`/`1` as a condition or
  passed for a `Bool`.
- `isfix(v) == 1` is a type error (write `isfix(v)`).

## Addendum: the port to 92f4b99 (macOS, manual memory, deferred release)

Found by auditing the code the original change had not seen; the items are pinned in
`boolvalue_tests` and `numslot_tests`.

- **Number-shaped builtins.** Builtins are not typed at check time, so `store8(p, 0, x > 2)`,
  `exit(ok)` or `itof(b)` passed the checker and computed on the immediate (it stored 3, exited 3).
  A static Bool in a number slot of a builtin is now `AX0005` (typeck.ax `bi_num_slot`), with
  `bool_to_int(..)` as the help.
- **The same slots at run time.** An argument whose kind is not proved is Cast on entry through the
  ADR-0159 round 4 table (typeck.ax `ck_bops`, which `bi_num_slot` also reads): an `i64`, an `f64`,
  `i64 or f64` (`@cast:m`: the libm functions, `abs`, `min`, `max`, `clamp`), or a `raw address`
  (`@cast:w`: any word but a Bool). Without it `sqrt(id(true))` dereferenced address 6. The same
  Cast stops the other wrong kinds, which were already crashes or garbage natively, including an
  integer in `fadd(1, 2.5)` (it crashed natively; the interpreter widened it).
- **What stays unchecked.** The value of `store64`, the arguments of `call3`/`call6` after the
  function, and the operands of `tag` and `untag` (which nests, ADR-0152) take any raw word, and a raw 2 or 6 cannot be told from a Bool.
  A `Dyn` Bool stored with `store64` is written as its word and `load64` reads the same Bool back, on
  both tiers. A `Dyn` integer used as a raw address still faults natively: an address is an integer
  to the interpreter.
- **Typed loops pay nothing.** A loop variable is `Dyn` in the hoisted helper, so `char_at(s, i)`
  would be tested on each turn. `ck_ind` proves the kind instead, by induction: assume the entry
  argument's number kind; every self-call and every `break`/`continue` carrier in the body must give
  that kind again under the assumption; otherwise the variable is demoted (to "i64 or f64", then to
  unknown) and the body is walked again. A construct the walk does not know makes the helper
  unproved. The checker's own loop types (`@lptab`) are not used: they are trust, not proof. The
  result is only read by the number slots (kinds 21, 23, 24), so no other boundary's check moves.
- **Birth-locality sees through a Cast.** The handler-body gate (llvm.ax `fr_fresh`, ADR-0135) proves
  that a store or `push` targets a cell born in the replay. A Cast on that operand hid the cell and the
  region fell back to the run-time marker; a Cast hands on the same word, so freshness follows it.
- **A Cast must not cost a loop its shape.** Two things did. `ord(s[i])` is fused (ADR-0169), and the
  Cast on `s[i]` hid the index, so each byte allocated a Str again; the lowering now tests the receiver:
  a Str takes the fused read, anything else the element, its Cast and `ord` (llvm.ax `ll_ord_cast`). And the
  blocks a Cast adds could leave a stack slot in mid-body, which stops LLVM's tail-call elimination: a
  scan of 1 MB overflowed the stack. A body that contains a Cast now has its slots in the entry block
  (`ll_func`). A body without one is emitted as before and can still hit the same limit:
  `let c = s[i]` then `ord(c)` in a branching loop overflows at 92f4b99 too. Hoisting always would fix it.
- **The hint.** An i64/Bool mix-up at any Cast now ends with the fix: ``; write `x != 0` `` where a
  Bool is wanted, ``; write `bool_to_int(x)` `` where a number is.
- **`std::wire`** encodes a Bool as its own tag (6, one byte). It read the immediate as a cell.
- **Raw words.** The interpreter hands a Bool to a raw store or a foreign call as the native word
  (2 or 6), per the machine-word law; it handed over 0.
- **Process status.** `fn main() -> Bool` still exits 1 for `true` and 0 for `false`, and a
  `test_*` returning a Bool still fails on `true`.
- **Low addresses.** Both immediates lie below Linux's lowest mappable page and inside Darwin's
  4 GB zero page, below every arena and heap block, so the collector's range search, the manual
  arenas' owner search and the debug allocator's address table never match one.

## Open

- The legacy bytecode VM keeps int Booleans (unreachable from `ax`; retire or port with it).
- The JIT carrier path (`jd_wc_go`) wraps slots as `AVInt`; confirm the J(a) gate excludes Bool
  loop state, or wrap by declared type.
- `ax check` accepts `int_to_str(b)` with `b: Bool` (the builtin's argument is not typed). Both
  tiers render it like `to_str` (`true`/`false`: rt.ax `ax_int_to_str`, eval.ax builtin 18) so the
  tiers agree; refusing it at check time is the cleaner rule and is left open.
- The receiver test in the inlined `s[i]`/variant fronts costs one compare; a 3-bit alignment
  test (`v & 7`) would fold it into the fixnum test if every cell is 8-aligned (malloc is; arena
  and constant cells would need confirming).
