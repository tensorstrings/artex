<!-- fable-5 · 2026-08-07 · context: epic artex-v4dh. Produced by the ergonomics research
     dossier (the dot-collision/pipe/indexing/builtin-inventory analysis on the epic bead),
     the decision brief docs/design/ergonomics-v1-options.md, and an owner walkthrough of
     every decision and sub-decision 1-by-1. Two live defects ride this design: s[i] is a
     silent 0 today (typechecks, wrong), and ${n} is silently "" interpreted / a
     memory-unsafe fixnum deref natively. Methods (campaign D) are explicitly OUT —
     deferred to their own ADR, which must cite and scope ADR-0118's UFCS rejection.
     Design ACCEPTED. This ADR supersedes the options brief. -->
---
status: accepted (campaigns A+B+C implemented; the tour/examples teaching pass rides artex-2y9e)
---

# Surface ergonomics v1: slicing, indexing, breadth, and holes that render

The tour's own text is the motivation: `describe_i(substr(src_str,0,3),0)` and
`"len${int_to_str(len(lexeme))}"` are the ceremony this ADR retires. Three campaigns,
one decision set, owner-decided end to end.

## Decisions

### Indexing and slicing (campaign B)

- **`s[a:b]` slices, Python-spelled** (owner choice over `..`; the colon is unambiguous
  inside `[]` — annotation colons live in binder positions). `..` stays loop-header
  range syntax (ADR-0116), untouched: two spellings, disjoint positions.
- **All three open-ended forms from day one**: `s[:b]` (prefix), `s[a:]` (rest),
  `s[:]` (copy) — they are the point of slicing.
- **Out-of-range clamps** (`"abc"[1:99]` = `"bc"`), and the *verification gradient
  tightens*: where indices carry `where` refinements, bounds are check-time proofs
  (the lia floor already discharges them). Permissive floor, provable ceiling.
- **No negative indices in v1** — the silent-wraparound bug class stays out; addable
  compatibly later, unremovable once shipped.
- **`s[i]` yields the one-char Str** (`"artex"[0] == "a"`), matching `char_at`'s
  documented contract and everything built on it. **The byte reading is both-via-views**
  (the Rust resolution): `ord(s[i])` today, plus `byte_at(s, i) -> i64`
  (zero-allocation) and `bytes(s) -> List` landing with the breadth pack. No modes,
  no expected-type dispatch (rejected: same expression meaning two things collapses
  on Dyn).
- Desugars: `s[i]` → `char_at`; `s[a:b]` → `substr`; list slices → the std take/drop
  kernels; `Array` bases keep the ADR-0059 dependent bounds check on `get` untouched.
  **The silent-0 `get`-on-Str dies on both tiers** (a loud error where no slice/index
  semantics applies). Grammar: tree-sitter index rules extend (corpus-check gates);
  fmt's lone-colon spacing rule gets an index-context pin.

### The vocabulary breadth (campaign A)

- **Hybrid homes, each forced by its constraints**: the numeric floor as builtins —
  `sqrt cbrt exp log log2 log10 pow sin cos tan asin acos atan atan2 sinh cosh tanh
  floor ceil round trunc hypot` via the post-ADR-0124 extern bridge (per fn: one
  libm `declare`, one ~5-line unboxf→call→boxf hand-IR def, interp + VM arms, and
  the meta-circular two-step: natives land + seed re-blessed before the interp tier
  uses them) plus `abs min max clamp` (i64 and f64) and the banked `>>`/bit-ops
  surface when reached. Strings as pure `lib/std/str.ax` additions — `index_of/find,
  rfind, count, trim_start/trim_end, pad_start/pad_end, lines, split_whitespace,
  chars, bytes, byte_at, is_digit/is_alpha/is_alnum/is_space/is_upper/is_lower,
  reverse, slice-by-range kernel` — zero tier work, no shadowing of the existing ten.
- **Explicit `use std::str` stays in v1** (prelude-izing is the reversible direction,
  one assembly line later; methods erase the ceremony when campaign D lands).
- This floor is shared surface with the linalg pack (artex-tizg S4 consumes the libm
  builtins; `vec.ax`'s interim Newton `vsqrt` retires).

### Interpolation (campaign C)

- **The total renderer**: every `${expr}` hole desugars to `to_str(expr)`, a new
  builtin backed by the existing total display machinery (`av_show`/`ax_render` —
  what `print` uses). Python-f-string semantics; Dyn-safe (the VISION §2.1 no-cliffs
  argument); **idempotent on Str** so the entire existing corpus is behaviorally
  unchanged. This also closes the live defect (silent `""` / native fixnum deref).
- Pinning obligation accepted: float (`fstr`'s deliberate non-shortest-dtoa), list,
  and enum rendering inside strings becomes documented public surface, with tests.
- Format specs (`${x:.3f}`) are future, compatible surface — not v1.

## Campaign order and slices

**A (breadth)** → **B (indexing/slicing)** → **C (interpolation)** — A has no new
syntax and feeds both B (byte views) and the linalg epic; C rides A's `to_str`
builtin. Methods (D) remain deferred; its fork sheet lives on the epic. Each campaign:
its own gated slices, per-slice commits, the full fixpoint/re-bless dance where
selfhost is touched (A's builtins and C's desugar are gen2-perturbing; B's parse
desugar likewise; A's std half is fixpoint-neutral). Queue position: behind the
ADR-0126 floor campaign currently holding the gate.

## Acceptance

The tour chapter rewrites to the new surface and reads clean
(`describe_i(src_str[0:3], 0)`; `"len${len(lexeme)}"`); every new builtin exists on
all tiers with parity pins; std_str's new fns are native-tier tested (the artex-avyu
lesson); `s[i]`/slices behave per the clamp/one-char decisions with verify-tightening
demonstrated on a refined index; `${}` renders every tag with pinned output; the
silent-0 and hole-corruption defects have regression pins; fixpoint byte-for-byte per
slice; suite + corpus-check green throughout.

## Execution note (2026-08-07, epic artex-v4dh)

- **A (breadth) LANDED** — commits 6c636c1 / 67e635a / a7b4485: the 22 libm bridges +
  polymorphic `abs/min/max/clamp` on every tier (one name each, tag-dispatched); the
  21-fn `lib/std/str.ax` breadth + `slice` kernel; `vec.ax`'s Newton `vsqrt` retired.
- **B (indexing/slicing) LANDED** — commits a4c2524 / aa5ef15: parse-time type-blind
  desugar to `index_at`/`slice_of`/`slice_from` (clamp kernel inlined); the silent-0
  `get`-on-Str dies loud on both tiers; ADR-0059 Array checks untouched; the refined-
  index verify demonstration in failure_tests.
- **C (interpolation) LANDED** — commit 89d9efa (slice 1: the builtin + re-bless) and
  the slice-2 commit carrying this note (the desugar + arms): every `${expr}` hole
  desugars to `to_str(expr)`, the new builtin that IS the existing total display
  machinery (`rt.ax::ax_to_str = ax_render`; `eval.ax`'s arm = `av_show` — what
  `print` shows, never a second renderer). Identity on Str (both renderers return the
  string bare), so the pre-C corpus is byte-unchanged and `${int_to_str(n)}` still
  works; the live defect (silent `""` interpreted / native fixnum deref in
  `ax_concat`) is closed with regression pins on both tiers (tostr_tests /
  tostrdyn_tests). Pinned public surface: `${i64}`, `${float}` (fstr's non-shortest
  renders), `${list}` (`[a, b]`), `${enum}` (tag), Dyn-held everything, nesting,
  slices-in-holes. Inherited, pre-existing, NOT introduced: the print tier divergence
  on payload enums (`Tag(args)` native vs `Tag` interp) and maps (`{N keys}` vs
  `N keys`) — pinned explicitly per tier in the C units, reconciliation deferred to
  its own decision.
- **D (methods)** remains deferred to its own ADR (per the header note); the full
  tour/examples teaching pass runs as bead artex-2y9e against the landed language.

## Correction (2026-12-26, artex-p2eh.8)

`get` on a Str was loud but did not die: both tiers printed the error, answered 0 and went on, and the program
could end with exit code 0. A slice of a Dict did the same. Both now end the program with exit code 1.

- `get` on a Str dies with the position of the call, through the same path as every other bad `get`
  (ADR-0154). The native and the interpreted text are now the same (artex-bxnr.4).
- A slice takes a Str or a List (or an f32 array). The operand check of ADR-0159 let a Dict through, because
  slices shared the operand kind of `len`. They now have their own kind (`@cast:q`), so the check refuses the
  Dict with a position. `len` still takes a Dict.
- A program that relied on the 0 now stops. `get_or(c, k, default)` is the form that does not die.
