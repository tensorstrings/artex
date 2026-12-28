<!-- fable-5 · 2026-09-09 · context: the whole-language audit (docs/design/language-audit-
     2026-09-08.md, seven probe lanes at HEAD 1fe8ef9) found that the floor under the typed
     core is silent: integer overflow corrupts the tagged word, native `/0` prints `<value>`,
     list OOB answers 0, shipped binaries never free and die SIGSEGV at OOM. The owner
     walked the five forks (§4c of the brief, 2026-09-09) and signed postures for F1/F2/F5
     and F3-`?`/F4-now; asked for two explorations (totality-by-clamping-options.md,
     early-return-options.md) and two measurements (audit-2026-09-08/08-measurements.md).
     This ADR records the signed postures with the measured costs, the two mechanism
     corrections the explorations forced, and the one recommendation (early return) still
     awaiting the owner's signature. The critic pass on the three briefs has NOT run —
     status reflects that. -->
---
status: proposed — owner-signed postures (F1/F2/F3-`?`/F4-now/F5, walkthrough 2026-09-09);
  §5 (early return) is a lane recommendation awaiting owner signature; critic pass pending
  on the three briefs
date: 2026-09-09
bead: artex-msvc (epic, second census); artex-msvc.72 (F1), .40/.41/.42 (F2 + the overflow
  and /0 bugs), .73 (F3), .74 (F4), .75 (F5); the measurement and exploration beads filed
  from this ADR are listed in §7
supersedes: nothing; refines ADR-0128 (the loud-death rule now reaches arithmetic and every
  partial op), ADR-0138 (the fixnum ceiling now traps in arithmetic, not only literals),
  ADR-0149 decision 3 (`?` and the row/Option boundary), ADR-0153 (the shipped default is the
  ambient handler)
---

# ADR-0154 — The soundness floor: check at grade zero, name the remainder, let proof or a handler remove the check

## Context

VISION.md §2.3 — *honest floor, tracked slack*: the unpaid part of a guarantee is named,
never swept away. The audit measured the floor and found it silent in four places that an
ordinary program reaches on day one (brief §1, all re-verified at HEAD):

- `4611686018427387903 + 1` prints `-,` and compares as not positive — the result is no
  longer a fixnum and can be dereferenced (tag corruption, not wrap).
- `1 / len(list())` prints `0` with exit 0 natively; the interpreter dies SIGFPE without a
  message. rt.ax's "tiers cohere on the trap" is false at `-O2`.
- `get(xs, 10)` on a 3-list answers `0`; `"abc"[9]` answers `""`; a dict miss answers `0`;
  tuple `t[9]` answers `0`; a non-exhaustive scalar `match` answers `0`. `Array[f32]` OOB
  alone dies named and positioned on both tiers — the ADR-0148 death is wired to one type.
- A plain `ax build` binary never frees: a 1M alloc-and-drop loop is 938MB RSS; OOM is a
  bare SIGSEGV on both tiers.

Three forks in the brief (F1 arithmetic, F2 partial ops, F5 memory default) turned out to be
one sentence under the thesis lens, and that sentence is the decision.

## Decision

**The floor law.** Every partial operation — arithmetic that can overflow, division, index,
lookup, allocation — is *checked at grade zero* and its failure is *named*: a positioned
death on both tiers when nothing handles it. Turning the grade up removes the check in one
of two ways, never a third: a **proof** (a discharged refinement on the operands, ADR-0125)
elides it, or a **handler** (an effect clause in scope) gives it a value. The unpaid part is
never a sentinel and never a silent wrap. Tiers agree (ADR-0152) — a posture may live in a
*type*, never in a *tier*.

### F1 — integer arithmetic (signed (d), built as (c) first)

1. Tagged `+ - *` trap named on overflow, both tiers. The check is the reassociated exact
   form `sadd.with.overflow(T(a), T(b)−1)` (one check per source op; the primary+fixup form
   is 3 points dearer and the naive tag-fixup form 6 — measurements §Q1).
2. `/` and `%` by zero die named on both tiers (the native `<value>`/`0` and the interp
   SIGFPE both go).
3. A `wrapping_add/sub/mul` family ships alongside as the *named* escape hatch (i63 wrap
   with the tag preserved).
4. Follow-on rung: a refinement on the operands discharged by the lia floor or Z3 elides
   the check; unproven arithmetic carries Defect > 0 per ADR-0074.
5. The dynamic pole: bignum promotion is a **type**, not a tier — an untyped/`Dyn` integer
   is unbounded on *both* tiers once artex-v4dh.1 lands there; `i64` is a fixnum that traps;
   refined `i64` is a fixnum whose check is gone. Until v4dh.1, `Dyn` integers trap like
   `i64`. The name `i64` for a 63-bit fixnum is a smell the reference manual must state.

**Items 1–3 landed (artex-msvc.41/.42).** Program modules (cabi 0) emit the reassociated
checks (`llvm.ax` `ll_addsub_chk`/`ll_mul_chk`/`ll_divmod_chk`; `*` is the single
`smul.with.overflow(untag(a), T(b)−1)`, one check where the measurement's variant had two; a
nonzero literal divisor drops the zero check). A user unit bakes the ADR-0148 positioned
message into `@ax_cap_dead`; other modules call `rt.ax` `ax_ovf_die`/`ax_div0_die`; the
interpreter dies through `av_ovf_die`/`av_div0_die` with the same text (`ast.ax`
`arith_ovf_msg`/`arith_div0_msg`), exit 1 on both tiers. Lib units (rt.ax/gc.ax, the
systems layer over raw words) keep the raw op; the `ax_arith_*` Dyn/float dispatchers' int
arms open-code their checks (named but **unpositioned** — the Dyn path carries no span).
`int_to_str(fixmin)` printed `-,` and is fixed. The compiler's own self-compile, every unit
and every tour/example ran trap-free; the only wrap-reliant sites converted were
`std/rand.new`'s fixmin negation and `std/quantum`'s seed LCG. Measured at landing (median of 5):
the `while` int loop above +0.4% (its `ax_ord_lt` call dominates); naive `fib(40)` **+68%**
(0.191→0.322 s — the checked `+` blocks clang's accumulator reassociation of the second
recursive call); `scripts/rebuild-native.sh` 66–68 s → 69 s (+~3%, the compiler's own IR grew 9.95 → 10.75 MB with ~3k checks).

**Measured cost, accepted knowingly** (08-measurements.md, 1e9-iteration int loop, medians
of 5): +21.3% on the loop as emitted today (tagged, 0.94→1.14s), **+51.4%** on the unboxed
loop ADR-0144's ladder is heading for (0.37→0.56s). The brief's "0–15%" estimate was wrong
and is restated. Two facts make the cost bearable: (i) nothing vectorizes today, so no SIMD
is lost now (a checked reduction does lose 4 `paddq` → 0 in C — a ceiling on any future
untagged int path, recorded); (ii) the same loop pays **+154%** for an `ax_ord_lt` call on
its header compare because `$loop$` params are seeded ORDERING-DYN (llvm.ax:4190) — typing
the loop-header compare is worth more than every overflow check costs. **The F1 slice lands
together with the header-compare typing so the ledger records a net win, not a tax.**

**Narrow integers (artex-o9u.3).** The floor law applied to `u8 i8 u16 i16 u32 i32`: they printed
`300` for a `u8` sum of 200 and 100. A narrow type is a range over the i64 value model, so
arithmetic stays i64 and the check sits where a value enters a declared narrow slot. It rides the
ADR-0159 Cast (`@cast:w<T>`, typeck.ax kinds 11..16), inserted when the source is not already
proved in range (the same or a contained narrow type, or an in-range literal), and dies with one
wording on both tiers (`ast.ax` `range_head`/`range_tail`, `rt.ax` `ax_range_die`). i64 code emits
nothing new. An effect op's narrow argument is checked too, which ADR-0159 does not do for other
kinds. Not covered: declared tuple components, generic type arguments, and an op's declared result.

### F2 — partial operations (signed (e)+(d), with two mechanism corrections)

1. `get`, `s[i]`, dict lookup, tuple `.N`, `read_file`, and a non-exhaustive scalar `match`
   **perform an effect op** on the miss path. Unhandled, it dies named at `main`.
2. **Correction 1 (exploration C2):** the op is a **bare, resumable `gr[0..1]` op**, not
   `ghost` — a ghost op cannot be resumed (probe p2: `AX0027 … exceeds the multiplicity
   ceiling [0..0]`), so the op as first signed was by construction the one no handler could
   serve. "Death = unhandled at main" is realized by an implicit prelude handler
   `Die for Oob` whose clause performs the ghost twin. Today an unhandled bare op is a
   *compile refusal* (probe p4, artex-5ccu/17n0), not a death: signing this commits to that
   lowering.
3. **Correction 2 (C3):** the payload is the **element** `(xs, i) -> T`, not the index, so
   every posture (die, clamp, default, wrap) is a tail resume that compiles away.
4. A discharged refinement on the index elides the check — ADR-0075's `Array[T,N]` law
   extended to `List`, `Str`, `Dict`.
5. `_opt` / `_or` twins ship as the value-level idiom (ADR-0149 decision 3); slicing keeps
   ADR-0128's clamp (intersection) while indexing stays partial (fabrication) — the
   exploration found that split principled, and it stands.
6. **Clamping is a handler, not a law** (C1): `with Clamp { .. }` resumes the clamped
   element; `Wrap`, `Default`, and for F1 `Saturate` are the same shape. The exploration's
   C4 — a `defect` clause on handlers so a clamped region is *labelled approximate* in the
   grade — is Artex-unique and **recommended but not yet signed**; it rides its own slice
   after the critic pass. The strongest argument against handler-clamping is dynamic scope:
   a `with Clamp` at `main` reaches a library's key lookup (probe p3); the critic section
   names the mitigations (`strict performs` on std, the rendered row, ε).

**Rung A landed (artex-msvc.40): the death, before the effect.** Every partial op now dies
named and positioned on both tiers, exit 1, one wording (`ast.ax` `pf_*_msg`; the byte-packed
`rt.ax` twins `ax_pk_*`): `get`/`xs[i]` out of range (negative and non-Int indices included),
`s[i]` out of range, a dict-key miss, a tuple/struct index past the arity (in range it now reads
the field — it answered 0 before), `get`/index on a non-container, `read_file` on an unopenable
path, and a general (scalar/guarded) `match` with no matching arm (the legacy enum-match shape is
typeck-exhaustive and unchanged). Mechanism: `rt.ax` `ax_get_p`/`ax_index_at_p`/`ax_read_file_p`/
`ax_match_die` take the ADR-0148 suffix as a *constant* pointer + tagged length — a USER unit's
call site bakes `sm_suffix` into a private global (no work on the hit path); every other module
calls the 2-arg entry and dies unpositioned. The interp's `do_get`/`av_index_at`/`try_arm`/
`read_file` arms die through `av_pf_die` → `rt_die_msg`, so the two captures are byte-identical
(`tests/partial_ops_tests.ax` pins each). The total twins: the **`get_or(c, k, d)` builtin** (list/
Str index, tuple field, dict key — `d` wherever `get` dies; `std::dict::get_or` keeps its
dict-typed spelling and shadows it where imported), `std::list::get_opt`, `has` for dicts,
`std::io::read_file_opt`/`path_exists`, and `char_at` keeps its total `""` contract (slicing keeps
its clamp). The compiler's own sentinel reliance was measured by running, not guessed: a
probe build (gdb on a no-op hook in every miss arm) over the self-emit and a
check/interp-run/verify/doc/fmt sweep of every tour chapter and example found **zero** `get`/
dict/index misses, no non-exhaustive match, and `read_file`-of-a-missing-file in three fns /
five call sites (the optional `artex.pkg` marker walk, the `AX_STD_DIR` module fallback, the
runtime-reserved scan). Those, plus nine more probe-shaped reads found by audit (absent solver output files, a
cache snapshot, the LSP's best-effort reads, `fmt`'s own "cannot read" arm), now spell the old
`""` with `listops.ax` `read_or_empty` (`file_exists` moved there from `llvm.ax`). No seed staging was
needed: the compiler source uses no new builtin. Rung B (the effect form) is msvc.95's.

**Measured cost** (08-measurements.md §Q2, 300M-iteration `get` loop): evidence-passing
puts one extra i64 param and one load/cmp/br per performing call in the loop — no
`ax_perform`, no closure, no frame, no allocation — **+11.5%** when the loop stays a loop.
The abort poll WAS emitted *after* the `$loop$` helper's tail self-call, `clang -O2`
stopped TCO'ing, and the loop became recursion that SIGSEGV'd between 200k and 400k
iterations (+150% chunked, dead flat). **Fixed the same day** — artex-msvc.94, commit
68aca65 (merged ff3091d): the poll is no longer emitted after a `$loop$` helper's tail
self-call; the performing loop re-timed at **+11.2%** flat over 300M iterations.

### F3 — `?` (signed (b)); `return` (§5, awaiting signature)

`?` is the lift from value-level `Option`/`Result` into the row — what `unwrap` inside
`try` already is, given a postfix spelling. **The row is the taught path; `Option`/`Result`
is the interop shape.** This refines ADR-0149 decision 3's "both, boundary stated".

### F4 — mutation (signed (b) now; destination (c) AND (d))

Reference semantics is the written law: `var` is the mutation gate; `p.x := v` and
functional update `S(x: 5, ..p)` ship; builtins' in-place behavior is documented as such.
The destination is both facets of the one binder — the usage grade records *who else sees
the cell* (`lin` licenses in-place without a copy), the effect row records *that it
mutates* (a `Mut` label a handler can observe, mock or forbid). Not designed here; brief
§4c holds the sketch.

Correction (2026-12-27): `p.x := v` did not ship. A struct cannot change after it is made; ADR-0240 relies on that.

### F5 — the shipped-binary memory default (signed (a) → (c) → (d))

`ax build` links the collector by default: the ambient handler *is* the default per
ADR-0153, and never-free is the absence of a handler, not a fourth family. Never-free
remains available as an explicit process-as-one-region choice (`--region=process`) for
short-lived tools. The destination is row-decided linking: no collector when the `Alloc`
row is fully discharged by regions and proved-manual frees. The measurement lane's
`get_optonly` probe hit 16GB RSS and died at 300M iterations under the current default —
direct evidence. OOM and stack overflow die named (beads .66).

## 5. Early return — the lane's recommendation, awaiting the owner

The owner was torn between (a) a jump and (b) a control effect. The exploration
(early-return-options.md) recommends **(b) as the meaning, (a) as the machine**: `return v`
*is* `perform $rx$<fn>(v)`, handled by a boundary `try` the parser installs only in fns
that spell `return`, lowered by the existing closed-`$`-effect compile-away to a `br`,
local to the nearest fn or lambda, erased in tail position so `return f(x)` stays a tail
call. The decisive fact is that **`break`/`continue` already work exactly this way**
(graded as a mult-0 `$lx$` op, emitted as `store + br`, zero `ax_eff_push` — probe p4);
a "jump" would be a second non-local-exit mechanism beside the one loops use, and (b)'s
"expensive" never applies because the handler is statically the boundary. Koka does the
same and erases it in Core. With `?` signed as a row lift, `return` and `?` become the
same nature. The eight-row semantics table (lambda: local; handler clause: refused named;
`gr[*]` extent: first abort wins; `with Region`: refused until the bracket's abort-path
exit lands) is in the brief. **Live finding:** a mult-0 exit crossing `with Region { }`
skips `region_exit` on both tiers today (probe p5) — artex-jzbq.12; it gates any option.

## Consequences

- Wave A of the audit ladder is one doctrine slice, not fifteen bug fixes. Its gates:
  the TCO-poll fix and the header-compare typing land first; every slice is fixpoint
  byte-for-byte, both tiers, difftier green; the bench ledger records the F1 cost and the
  F5 flip as rung-4 axes.
- ADR-0128's "dies loud on both tiers" rule now names arithmetic and every partial op.
- The prelude gains an implicit `Die` handler at `main` — the critic must rule whether that
  is a hidden mechanism (VISION §2.3) or the honest spelling of "unhandled = death".
- The reference manual (msvc.76) states: `i64` is a 63-bit fixnum; overflow traps; `Dyn`
  integers are unbounded once v4dh.1 lands; partial ops perform; slicing clamps.

## 7. Beads from this ADR

Filed 2026-09-09: artex-msvc.94 — the TCO-defeating abort poll after the `$loop$` tail
self-call (P1 bug, gates F2); artex-hsa6.3 — the `$loop$` header compare seeded
ORDERING-DYN (+154%, perf); artex-jzbq.12 — the mult-0 exit crossing `with Region`
skipping `region_exit` on both tiers (P1 bug); artex-msvc.95 — the implicit-`Die`
unhandled-bare-op lowering (task, F2 L2, depends on .94). Updated: msvc.72/.40/.41/.73
with the measured numbers and corrections.
