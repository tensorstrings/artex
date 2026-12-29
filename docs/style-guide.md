# Artex Style & Naming Conventions

The conventions the corpus (`compiler/selfhost/*.ax`, `compiler/examples/*.ax`) already
follows, codified before the stdlib grows — retroactive consistency is unfixable. Where the
corpus drifts, this guide names the winner; the losers are marked **avoid**. Vocabulary in
prose and identifiers must follow `CONTEXT.md` (the locked glossary): say **Grade**, **Effect
row**, **Operation**, **Handler**, **Failure**/**Panic**, **Cast**/**Schema** — and respect its
_Avoid_ lists (no "exception", no "side effect" for the tracked notion, no "coercion" for a Cast).

## Files & modules

- Filenames are lowercase `snake_case`, `.ax`, and short — one domain word when possible:
  `lexer.ax`, `parse.ax`, `field.ax`, `fri_prover.ax`. The file name *is* the module name
  (`use lexer`), so pick a name you'd want at a `use` site.
- A unit root is marked by `artex.pkg` (ADR-0064). `use module` imports; `use module::{a, b}`
  selects. Path syntax anywhere flips the unit to the module dialect (private-by-default, `pub`
  exports) — new multi-file code should be in the module dialect and export deliberately.
- Test files live in `tests/` and are named `<module>_tests.ax` (`field_tests.ax`,
  `grade_tests.ax`). Demos end in `_demo.ax`.
- Library modules that share a namespace prefix their fns with a short module tag:
  `f_add`/`f_mul` (field), `rat_add` (rationals), `ax_*` (runtime internals, `rt.ax` only).

## Casing

| Kind | Case | Corpus examples |
|---|---|---|
| Types, enums, structs | `UpperCamel` | `Opt`, `Expr`, `APat`, `Ty` |
| Enum variants / constructors | `UpperCamel` | `Some`, `None`, `AVInt`, `CStep`, `PWild` |
| Effects, Handlers | `UpperCamel` | `effect Cost`, `handler Cpu for Cost` |
| Operations | `snake_case` | `ask()`, `fail(code)`, `spawn`, `join` |
| Functions, values, params | `snake_case` | `unwrap_or`, `char_at`, `run_program` |
| Builtin scalar types | as spelled | `i64`, `f64`, `Str`, `Bool`, `Dyn` |
| Constants | nullary `pub fn` | `pub fn f_p() -> i64 { 2013265921 }` |

There is no `const` keyword; a named constant is a nullary function (see `field.ax`).
**Avoid**: all-caps terse variant names (`SR`, `PQ`, `TR3` in the legacy `lang.ax`/`ast.ax`
tuple stand-ins) — new variants get descriptive `UpperCamel` names.

## One concept, one name — the builtin vocabulary

The authoritative builtin list is `eval.ax::is_builtin` (one source of truth by design —
the resolver defers to it). The names below are canonical; do not introduce synonyms.

| Concept | Name | Notes |
|---|---|---|
| length of a string or list | `len` | **avoid** `size`, `length`; `_count` only for tallies of occurrences (`dup_count`), never for container length |
| string concatenation | `concat` | `+` also works on `Str` in surface code |
| one-char string at index | `char_at` | returns a `Str`, not a code point |
| substring | `substr(s, start, len)` | start + length, not start + end |
| char ↔ code point | `ord` / `chr` | |
| int ↔ string | `int_to_str` / `str_to_int` | the `X_to_Y` pattern — see Conversions |
| empty list / append / index | `list()` / `push` / `get` | `push` returns the list |
| empty dict / insert / lookup / test / keys / copy | `dict()` / `insert` / `get` / `has` / `keys` / `dict_copy` | `get` is the one lookup name for lists *and* dicts; dict keys must be `Str` — any other key kind dies named at run time (ADR-0152) |
| total lookup | `get_or(c, k, default)` | `get`/`xs[i]`/`s[i]`/dict lookup **die named** on a miss (ADR-0154 F2); `get_or` answers `default` instead; `std::list::get_opt` is the `Option` form |
| string equality | `==` | compares contents, also for `Dyn`-fetched strings on both tiers; there is no `streq` builtin any more |
| I/O | `print`, `read_file`, `write_file`, `getenv`, `system` | `read_file` dies named on a missing file (ADR-0154 F2); `std::io::read_file_opt` / `path_exists` are the total forms |
| floats / rationals | `fadd`, `fmul`, `flt`, `ftoi`, `itof`… / `rat`, `rat_add`, `rat_num`… | prefixed families |
| modular (wrapping) int arithmetic | `wrapping_add` / `wrapping_sub` / `wrapping_mul` | `+ - *` trap on leaving the i64 fixnum range (ADR-0154); hashes/PRNGs spell their wrap with these |

The collision is resolved (artex-vglz): `dict()` constructs the empty **dict** (the dictionary
structure; `dict_copy` is its shallow copy), and the name `map` is **reserved** for the future
higher-order list transform. A bare `map()` call is an unbound fn by design — do not reintroduce
it as a constructor.

## Conversions and casts

The **Cast** (`x as T`, sugar over `x as T via schema` — ADR-0007) is the language mechanism at
a Boundary: descending casts are free, climbing casts run the Schema and can perform `CastFail`.
Function-level conversion *names* follow the same asymmetry:

- **`as_x`** — a free view or extraction that cannot fail (it defaults on mismatch): `as_i`,
  `as_list`, `as_map`. Descending / cheap. Never name something `as_` if it can reject.
- **`x_to_y`** — a total conversion that computes a new value: `int_to_str`, `str_to_int`,
  `dec_to_rat`, `vc_to_smt`. May be lossy, never fails.
- **`x_of`** — a projection or accessor reading a component: `str_of`, `name_of`, `tag_of`,
  `len_of`.
- A conversion that can *reject* is a climbing Cast: express it as `as T` with a Schema (so the
  failure is a tracked mult-0 Operation), or name the partiality honestly (`parse_x`) —
  **avoid** an innocent-looking `to_x` that panics. There is no `into_` family; don't start one.

## Boolean predicates

`is_x` for classification (`is_digit`, `is_builtin`, `is_multishot`), `has`/`has_x` for
containment (`has(m, k)`, `str_has`). Predicates return `Bool` (`true`/`false` are surface —
ADR-0014); legacy `i64` 0/1 predicates are pre-0014 residue, don't write new ones.
**Avoid**: the Lisp `_p` suffix (`row_undeclared_p` is the corpus's one stray).

## Equality — derived structural, overloadable, no silent path (ADR-0151)

`==`/`!=` is **derived structural** by default: two compounds are equal iff same shape and all
fields recursively equal (lists element-wise, dicts order-insensitive, enums/structs by name +
arity + fields; `Str` by content, `f64` by IEEE so `[NaN] == [NaN]` is *false*). It is one
semantics on both tiers; a cyclic value's `==` dies named (the depth cap), and `<`/`>` on a
compound passes `ax check` and dies named when run (ordering is a future `Ord` session).

A type **overloads** equality by declaring an `eq` instance — `structure Eqm { eq(a, b) }` then
`instance Eqm[V] { eq(a, b) = ... }` (spell the op `eq` *inside* the instance; a bare top-level
`fn eq` is an ordinary function that `==` does not call). The op must return a `Bool` — a
non-Bool body is refused at check (ADR-0160). A typed `V(1) == V(2)` then dispatches to the instance;
`!=` is its negation. A type with *no* instance keeps the derived compare.

**THE DISPATCH LAW: die named on `Dyn` for overriding types.** The instance fires only on
nominal *static* types. When a value of an overriding type reaches `==` through `Dyn` (where the
static instance is invisible), the runtime **refuses named** — "compare it typed" — rather than
silently falling back to the derived structural compare. This is deliberate: the same pair must
never compare two different ways depending on whether the compiler could see the instance. (The
`+` overload inherits the older silent split; equality rejects it.)

## API design maxims

Swift-guidelines-derived; each is one sentence because each is a tiebreaker, not a theory.

- **Clarity at the point of use** — design the call site first; the declaration is written once.
- **Omit needless words** — every word at the call site must carry information (`f_add(a, b)`,
  not `f_add_field_elements(a, b)`).
- **Name by role, not type** — `unwrap_or(o, d)`'s `d` is a default, so a longer API would call
  it `default`, not `the_i64`.
- **Partiality is part of the name** — a fn that can fail or reject says so (`try_`, `parse_`,
  or a `performs` row); one that can't, doesn't.
- **One concept, one name** — before adding a fn, grep for the concept; extend the existing
  vocabulary rather than coining a synonym.

## Absence & outcome — `Option`/`Result` vs the effect row (ADR-0149)

Two channels, one boundary — keep them straight:

- The **effect row is the ERROR channel** — a raising operation (`performs`, `try`/`handle`,
  the `defect` grade) that a handler serves or aborts. Reach for it when a failure is *out of
  band*: the caller shouldn't have to thread it through every return, or it's a defect.
- **`Option[T]` / `Result[T, E]` are the VALUE level** (`std::option`) — an ordinary returned
  value encoding "absent" (`None`) or "this outcome vs that" (`Ok`/`Err`). Reach for it when the
  absent/failed case is *expected and local*: the caller destructures it right there with
  `match` / `if let`. The error in `Err(e)` is a **value** (a message, a code, a record); the
  error *channel* is the effect row.

Guidance:

- A fallible API **returns** `Option`/`Result` (`parse_int(s) -> Option`, `find_opt`); it does
  *not* return a sentinel (`-1`, silent `0`, a `{ok: 0}` dict). The sentinel forms that predate
  this stay for compatibility, but the `Option` form is the documented primary.
- `unwrap` is the **one bridge** from the value level back to the error channel: on `None`/`Err`
  it performs `opt_fail` (dying NAMED when unhandled), so it — and only it — needs a handler.
  Use `unwrap_or` / `match` / `if let` when the absent case is expected, `unwrap` only to assert
  it cannot happen. (Chapter 11 of the tour teaches the whole idiom.)

## Building strings — `std::sb`, and the GC link (ADR-0150 S(a)/S(b))

`concat`/`+` and interpolation build one new `Str` per step, so accumulating a large string in a
loop (`out := concat(out, piece)`, and `std::str::join`/`repeat` written that way) is **O(n²)** —
every intermediate is re-allocated and copied. Measured on this corpus: a 20 000-char build by
concat is `0.07 s` and it grows quadratically (40k `0.29 s`, 80k `1.19 s` — 4× per doubling).

For string-heavy building use **`std::sb`**, the grow-in-place builder (pure Artex over the mem
floor — `mem_alloc`/`mem_realloc`/`memcopy`/`store8`/`store64`, no compiler change):

```
use std::sb::{sb_new, sb_push, sb_push_i64, sb_len, sb_build}
let b = sb_new(64)              // an initial byte-capacity hint; the buffer doubles as needed
let s1 = sb_push(b, "name = ")  // append a Str (O(len(s)), one memcopy); pushes chain on b
let s2 = sb_push_i64(b, 42)     // append a signed decimal
let out = sb_build(b)           // materialize the Str — O(1), zero-copy (the handle IS the cell)
```

This is **O(n)**: `1M/2M/4M` pushes measure `0.04/0.08/0.16 s` — linear, and `sb_build` adds no
copy (the handle is already a well-formed `Str` cell, so build returns it in place). `sb_join`
and `str_repeat` are the O(n) replacements for their `std::str` twins; byte-exactness vs the
concat chain is pinned in `sb_tests.ax` (len + a rolling byte checksum, UTF-8 multibyte included).
A failed growth (OOM) dies **named** (exit 70), never a silent write.

`std::sb` is a **native-tier** module (like `std::net`/`std::wire`): the mem-floor ops it uses are
AOT intrinsics, so `ax build`/`ax run`/`ax test` compile it native and it does not run under
`interp-run`. The builder's bytes are identical to the concat chain, which itself is byte-identical
across both tiers (checksum-verified) — so the canonical output agrees on both tiers even though the
O(n) builder itself is native-only.

**The GC link (S(b) doctrine).** For a string-heavy *program you cannot restructure* onto the
builder, build it with the conservative collector linked in — **`AX_GC=1 ax build`** (a build-time
link choice, not a runtime toggle). The naive concat benchmark drops from `4.85× C` to `0.31× C`
(RSS 1.5 GB → 7 MB) under `AX_GC=1`. The mechanism is **cache residency + bump allocation**, *not*
asymptotics: the algorithm is still O(n²); `AX_GC=1` collects the dead intermediates so the working
set stays hot instead of thrashing a 1.5 GB no-free heap. It is a targeted churn win — `mm` pays
`+71%` under GC where data is live — so the AOT default stays GC-off (ADR-0119's tier split). The
builder is the O(n) answer for everyone; the GC link is the zero-refactor mitigation for the rest.

## Doc comments

Rust's comment grammar (ADR-0016): `//` line, nestable `/* */`. The outer doc form `///`
(not `////`) is **load-bearing**: a run of consecutive `///` lines attaches to the next
`fn NAME` and is emitted by `ax doc` in source order. Use `///` for anything `pub`; use `//`
for the file header and internal notes. First doc line: a sentence fragment saying what the fn
*does*, as the corpus headers already do ("reduce any i64 into the canonical range [0, p)").

## Tests

ADR-0097: `ax test <unit.ax>` runs every `fn test_NAME() -> i64` in the unit — `0` = pass,
else the count of failed checks. Discovery is by the `test_` prefix; a test sums its checks:

```
use tests/prelude   // chk, chk_i, chk_s, chk_has

fn test_norm_wraps_negatives() -> i64 {
    chk("f_norm(-1) lands in [0, p)", f_norm(0 - 1) == f_p() - 1)
    + chk_i("f_add wraps", f_add(f_p() - 1, 2), 1)
}
```

Name the behavior, not the fn under test: `test_rejects_tampered_root`, not `test_verify_2`.
`tests/prelude.ax` is the whole support surface (`chk`/`chk_i`/`chk_s`/`chk_has`) — keep it
tiny and dependency-free.

## Formatting (enforced by `ax fmt`, ADR-0114)

As observed across the corpus:

- **4-space indent**, spaces only.
- **Braces on the same line** (`fn f(x: i64) -> i64 {`, `} else {`); a genuinely small body may
  sit on one line (`pub fn f_gen() -> i64 { 31 }`).
- One declaration per line; enum variants one per line with trailing commas when multi-line.
- Signatures read: params `->` return type, then `performs` row, then `where` refinement,
  then `decreases` (ADR-0014/0110/0161). `performs` is the only row spelling on signatures. Row aliases
  (`type Parse = <peek, fail, choice>`) are planned, not yet available: the form does not parse today.
- `~100`-col lines; comment rules (`// ─── section ───`) are fine for long files.
- **Avoid** imitating `eval.ax`'s dense `else { if ... } }`-chain style — it predates string
  patterns in `match` (which now work: `match s { "a" => 1, _ => 0 }`); it is a workaround, not a
  pattern to copy.
