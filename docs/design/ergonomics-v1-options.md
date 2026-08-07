# Surface ergonomics v1 — the decision brief

*SUPERSEDED: every decision below is resolved in ADR-0128 (2026-08-07) after a 1-by-1 owner walkthrough; kept as the trade-off record. Originally: a pre-ADR options document for epic `artex-v4dh`. Each open question below gets the
honest case for every option, not a sales pitch for one. When the owner decides, the
decisions become an ADR and this brief is superseded. Facts come from the 2026-08-07
research dossier (recorded on the epic bead); file:line citations are current at that
date.*

**The motivating pain**, from `docs/tour/04_strings.ax`:

```
describe_i(substr(src_str, 0, 3), 0)          // want: describe_i(src_str[0:3], 0)
describe(char_at(src_str, 0), 0)              // want: describe(src_str[0], 0)
"len${int_to_str(len(lexeme))}"               // want: "len${len(lexeme)}"
```

**Already decided by the owner**: slicing exists, spelled Python-style `s[a:b]`.

---

## 1. Slicing details (follow-ons from the `s[a:b]` decision)

The colon is unambiguous inside `[]` (type-annotation colons occupy binder positions,
never index positions), so the parse is clean. Three sub-questions ride the decision:

**1a. Open ends — `s[:3]`, `s[3:]`, `s[:]`?** Python's omitted-end forms are most of
slicing's daily value (`s[:3]` = prefix, `s[3:]` = rest). Supporting them costs a
slightly richer index grammar; not supporting them forces `s[0:3]` / `s[3:len(s)]`,
which reintroduces half the ceremony slicing was meant to kill. *Lean: support all
three from day one — they are the point.*

**1b. Out-of-range behavior.** Python clamps (`"abc"[1:99]` = `"bc"`); Rust panics.
Clamping is forgiving and matches Python muscle memory; panicking surfaces logic bugs.
Artex has a third option consistent with its identity: clamp at the dynamic end,
and let the *verification* gradient prove bounds where declared (`where` refinements
on index parameters already discharge via `lia.ax`). Silent clamp + provable bounds is
the no-cliffs shape. *Lean: clamp, document, let `verify` tighten.*

**1c. Negative indices — `s[-1]`?** Python-familiar but a real bug magnet (an
off-by-one that goes negative silently reads from the end instead of erroring).
Rust/Go/Java all rejected it. It can be added later without breaking anything; it
cannot be *removed* later. *Lean: no negative indexing in v1; revisit on demand.*

**1d. What `..` ranges do now.** `a..b` stays loop-header syntax (ADR-0116),
untouched. Two range spellings coexist: `..` in `for` headers, `:` inside `[]`. This
is the cost of the Python choice — it is real but bounded (they never appear in the
same position, so no ambiguity, only vocabulary).

---

## 2. Where the new vocabulary lives: builtins vs `lib/std` vs hybrid

The pack in question: ~20 libm functions (sqrt, exp, log, trig, pow…), scalar utilities
(abs/min/max/clamp for i64 and f64), and ~15 string functions (find/index_of, chars,
bytes, pad, lines, char-class predicates, count, trim variants…).

**How the two homes differ mechanically:**

| | Builtin | lib/std |
|---|---|---|
| Implementation cost | 4 tiers each: interpreter arm, VM arm, native declare+bridge, + seed re-bless dance | Pure `.ax`, one file, ordinary tests |
| Availability | Bare name, everywhere, no import | `use std::str` (or selector import) |
| C access | Yes (extern declares live in the emit layer) | **None — std cannot declare externs** |
| Name collisions | Builtin-first dispatch: a builtin named `contains` would shadow `std::str::contains` unit-wide, silently changing existing code | Names live in the module system; coexistence machinery (ADR-0122) handles collisions loudly |
| Typing | Builtins have no signatures (permissive `TyAny`) | Ordinary checked `.ax` signatures |

**Option A — everything builtin.** Uniform bare-name access; no imports ever. Costs:
~35 functions × 4 tiers of work; the string names collide with existing std functions
(a semantic change to running code, not just style); every future addition repeats the
seed dance. The string half of this option fights the module system the last month
built.

**Option B — everything in std.** Uniform "it's just library code"; zero tier work.
Fatal flaw: **libm is unreachable from pure Artex** — `sqrt` needs a C-extern
declaration only the compiler's emit layer can produce. Option B for numerics
degenerates into "add hidden wrapper builtins anyway, then wrap them in std" — the
same work as hybrid plus indirection.

**Option C — hybrid** (numerics builtin, strings std). Not a split-the-difference
compromise: it is what each half's constraints independently force. Numerics *must*
touch the extern layer (and abs/min/max/clamp are cross-type primitives that feel
builtin-natured); strings *must not* shadow their own std namespace and need zero
native machinery. The cost is inconsistency of access — `sqrt(x)` bare vs
`use std::str` + `find(s, "x")` — which the eventual method syntax (campaign D)
erases anyway, and the pipe already softens (`s -> find("x")`).

*The genuinely open sub-question if hybrid wins*: should the ~15 new string functions
require the import, or should `std::str` become auto-imported prelude? Prelude-izing
is a one-line assembly change but expands what every program pays to resolve; explicit
import matches the language's current character.

---

## 3. `s[i]` element semantics: one-char `Str` vs byte `i64`

Today `s[i]` silently returns 0 on both tiers (parse-time desugar to `get`, which
ignores Str receivers) — an unconditional bug of the silent-wrong-answer class. It
dies in every option; the question is what replaces it.

**Option A — one-char `Str`** (`"artex"[0] == "a"`).
- Matches the *entire existing string world*: `char_at`'s documented contract (tour
  04: "a one-char Str, not a code point"), `ord`/`chr` designed around one-char
  strings, comparisons read naturally (`s[i] == "-"` vs `s[i] == 45`).
- Composes: `ord(s[i])` gets the byte in one step when byte-crunching (the compiler's
  own lexer idiom today is exactly `ord(char_at(s, i))`).
- Cost: a one-char Str is a heap allocation per index (same as `char_at` today — no
  regression, but no improvement either). Hot byte loops should use `ord(s[i])` or a
  future `bytes()` view.

**Option B — byte `i64`** (`"artex"[0] == 97`).
- Cheapest possible (a fixnum, no allocation); right for parsers and binary work.
- The "Rust-flavored" framing deserves correction: **Rust has no `s[i]` at all** — it
  forbids string indexing entirely and offers byte-slicing that panics on char
  boundaries. Byte-i64 indexing is C's semantics, not Rust's.
- Forks the story: `char_at` returns Str, `s[i]` returns i64 — two element types for
  one concept, and every comparison against literal characters becomes `ord`-noise
  (`s[i] == ord("-")`).

**UTF-8, honestly, in both options**: Artex strings are byte-indexed today and both
options stay byte-indexed. Under A, indexing into a multi-byte sequence yields a
partial-byte Str — the same documented caveat `char_at` already carries. Neither
option is a Unicode answer; that is a separate future decision (code-point iteration
as a `chars()` std function is the standard first step and fits either option).

*The dossier's lean*: A — consistency with everything that exists, with `ord(s[i])`
as the escape to bytes. B is defensible only if the primary audience is
byte-crunching code, and the compiler itself — the biggest byte-cruncher in the
corpus — already uses the `ord`∘`char_at` idiom happily.

---

## 4. `${expr}` interpolation: what non-Str values do

Today's behavior is not a missing feature but a live defect: `${n}` with an i64
yields silent `""` on the interpreter and a **memory-unsafe pointer dereference** on
the native tier (the fixnum is dereferenced as a cell pointer). Something changes;
the options differ in how far past "make it an error" to go.

**Option A — total renderer.** Every hole desugars to `to_str(expr)` where `to_str`
is a new builtin backed by the display machinery that already exists and is total
over every value tag (`av_show` / `ax_render` — the same code `print` uses).
- Python-f-string semantics; `${len(lexeme)}` just works; Dyn-safe; **idempotent on
  Str**, so every currently-working program is behaviorally unchanged.
- The vision alignment is direct: VISION §2.1 (no cliffs) — this works at every
  point on the gradient, typed or Dyn; the evidence-only alternative (Option B)
  works exactly when typeck can prove the type and cliffs on Dyn, the precise
  anti-pattern §2.1 names. §2.3 (honest floor) — the current silent corruption is
  the kind of hidden magic the invariant forbids.
- Costs: (i) one new builtin across four tiers + the seed two-step; (ii) float,
  list, and enum rendering inside strings becomes *pinned public surface* — notably
  `fstr`'s deliberate non-shortest-round-trip float formatting becomes something user
  programs see and depend on. That is a documentation-and-pinning obligation. (iii)
  No format specs (`${x:.3f}`) in v1 — a later, compatible extension.

**Option B — evidence-directed insertion.** Insert `int_to_str` only where typeck
proves i64; everything else becomes a loud error. Narrower pinned surface; but it
reintroduces the "parser cannot see types" problem ADR-0108 explicitly dodged,
requires the error path to be built anyway, and makes `${x}` mean different things
for `x: i64` vs `x: Dyn` — a cliff, and a confusing one.

**Option C — loud error only.** `${n}` on a non-Str becomes a positioned check
error; conversion stays manual. Maximum honesty, zero new surface, kills the
corruption. But the tour keeps its `int_to_str` ceremony, and the ergonomics epic's
motivating example stays unfixed. Reasonable as a *stopgap* (it is strictly a bug
fix), unsatisfying as the destination.

*A note on sequencing*: C-then-A is a legitimate path — kill the corruption
immediately in the breadth campaign, ship the renderer with its own pinning tests one
campaign later. The cost is touching the same code twice.

---

## 5. Context: what is NOT being decided here

- **Method syntax** (`s.substr(0,3)`) is campaign D, hard-sequenced after the ubp5
  fusion and the d4hs fix land (they share typeck territory). Its own fork sheet
  (type-evidence desugar vs name-keyed vs structures-backed) is on the epic bead. The
  decisions above stand on their own regardless of how D resolves — and D's case gets
  *weaker* if slicing + breadth + auto-render turn out to scratch the itch.
- **Campaign order** (dossier-proposed): A = breadth (no new syntax, no ubp5
  overlap), B = indexing/slicing, C = interpolation, D = methods last. A–C are
  implementable while ubp5 finishes only in their design/ADR halves; implementation
  waits for the gate.
- The numerics floor decided here is also the `artex-tizg` linalg pack's foundation
  (its S4 op core consumes the libm builtins) — one decision, two epics served.
