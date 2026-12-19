# ADR-0169: Native code does not allocate for control flow

- Status: accepted (owner, by delegation 2026-12-19: "go with the recommended") — implemented
- Date: 2026-12-13
- Refines: ADR-0116 (the iteration hoist), ADR-0120 (loop-protocol slots), ADR-0144 (the rt.o
  cache), ADR-0154 F2 (partial operations die named), ADR-0156 (integer evidence)
- Evidence: `bench/README.md` (the diagnosis), `bench/results/2026-12-13-a0ef940.md` (before),
  `bench/results/2026-12-13-ed9cd34-adr0169.md` (after)

## What was wrong

The benchmark suite showed native typed Artex within 1-5x of C on scalar loops but 17-344x
behind on anything that scanned strings, matched enums or built many small objects; the ledger
application took 1.64 s and 2.4 GB, 82x C and 3.6x CPython. The time was not in dynamic typing
(the `Dyn` builds ran at the same speed) but in allocation the program never asked for:

1. The iteration hoist (ADR-0116) threads the `var`s an `if`/`match` statement assigns through
   a *carrier*: every branch ends in `push(push(list(), v0), .., vk)` and the join reads
   `get($phi$, i)`. Natively that was `ax_list` plus one `ax_push` per variable on every executed
   branch and an `ax_get` per variable at the join. A loop with several state variables returned
   them the same way at every loop exit, and a loop with `break`/`continue` and two or more
   state variables built its `[state.., flag]` carrier on every iteration (ADR-0120's slots only
   covered the single-variable shape).
2. `s[i]` and `char_at(s, i)` allocated a fresh one-byte string (a cell and a one-byte buffer),
   so `ord(s[i])` cost two mallocs per byte.
3. A string literal was copied into a new heap string every time it was evaluated, and a
   constructor allocated its variant name the same way (and `Nil`/`None` a whole cell).
4. The runtime is a separately compiled object (`rt.o`), so `len`, `get`, `push`, `ord`,
   field reads and closure entry were calls in every hot loop.

## What each fix does

All of these change only the native code generator (`llvm.ax`) and the runtime (`rt.ax`). The
front end and the interpreter (`eval.ax`) are untouched, so the interpreter keeps its own
representation; every unit is run on both tiers by the suite and the outputs are diffed.

**1. Carriers become stack slots.** `ll_let` recognises `let $phi$u = <stmt>` when every tail
of the statement (through `if`, `match` arms and `let` chains, not into lambdas or `try`) is a
syntactic carrier of one arity n, and every use of `$phi$u` in the continuation is a
`get($phi$u, k)` with constant k < n outside any lambda/`try`/`with` body. It allocates n slots,
rewrites each tail to store its components there, and serves the join's reads from the slots
(the existing ADR-0120 read path). Anything else keeps the generic lowering. The loop protocol
of ADR-0120 now also covers the two-or-more-variable `break` exit: its whole-carrier exit is
materialised into a list only on that exit, so the iteration path allocates nothing. Finally,
a loop helper with m >= 2 state variables no longer returns a list at all: its exits store the
m values into a per-helper `thread_local` return area and return `T(0)`, and the join copies
the area into stack slots immediately after the call. Nothing runs between the helper's last
store and that copy (the self-call chain only returns, an effect-threaded clone only polls its
abort flag), so recursion and re-entry are safe and no collection can see the area. The
helper's `$ab$`/`$osh$`/`$ms$`/`$dc$` clones are rewritten the same way, so every producer and
consumer agree; the protocol is switched on only for program modules (`@lvr_on`), never for the
JIT's library units, whose helpers the interpreter may call. While doing this, the
effect-threaded clones of a loop helper (`<helper>$ab$k`, `<helper>$osh$k`) now inherit the
helper's proven-integer parameters (ADR-0156's fixpoint already covered their call sites); they
had none, so every loop inside a `try` compared and counted through the guarded dispatchers.

**2. Byte reads without strings.** The 256 one-byte strings and `""` are constant cells in the
rt.ll floor (`@ax_ch1`, `@ax_str0`); `char_at`, `chr`, `s[i]` on a `Str` and one-byte `substr`
return them. `ord(s[i])`, `ord(char_at(s, i))`, `s[i] == "x"` and `char_at(s, i) == "x"` (a
one-byte literal on either side, `!=` too) lower to fused runtime readers (`ax_ord_index_p`,
`ax_index_eq1_p`, `ax_ord_char_at`, `ax_char_eq1`) that load the byte in place. The `s[i]`
forms keep `s[i]`'s bounds check and its named, positioned death byte for byte (ADR-0154 F2;
the new `nativealloc_tests` compare both tiers' death output), and a non-`Str` receiver falls
back to exactly the unfused computation. A unit that defines its own `ord`, `index_at` or
`char_at` keeps the calls.

**3. Literals and fieldless constructors are constants.** A string literal is a private,
read-only constant cell (`{pad, tag, len, bytes}`, pointing at the existing byte array).
Strings are values: no builtin writes a string's bytes, and `std::sb`/`std::wire` write only
through cells they allocated themselves (checked), so sharing is invisible to `==`, `print`,
hashing, `concat` and region promotion (which copies). The collector's mark walk skips any
pointer it did not register, and nothing frees a literal. A raw `store8`/`store64` through a
literal — the out-of-contract seam of ADR-0050 — now faults instead of silently changing the
literal for every later evaluation; making a literal writable would have needed an explicit
copy, which is what the old code did on every evaluation. A constructor's variant name uses the
same constant cells, and a constructor with no fields (`Nil`, `None`) is a constant cell with
the exact `ax_ctor` layout (enum cells are never written after birth). Integer variant tags
were not done: the name cell at offset 8 is read by display, equality, hashing, casts and the
interpreter's adoption law, and a match-arm test already compares length then bytes without
allocating (`ax_is_variant_r`), so the remaining cost was small. `==` on two `Str`s keeps the
`ax_eq` entry, but that entry is now a small inlinable fixnum fast path in front of the
structural walk.

**4. The hot runtime functions are inlinable.** The program module now carries
`available_externally` copies of 25 small runtime functions, emitted from the same `rt.ax` by
the same library code generator that builds `rt.ll`, so there is one source of truth and no
hand IR. LLVM may inline a copy and otherwise calls the linked `rt.o` definition; a copy never
becomes a symbol, so the link, `gc.ll`'s strong overrides and the rt.o cache are unchanged. The
program's declares for those names are dropped and any callee the copies need is declared from
rt.ax's arity; a copy that would need a string global, a synthesized function or an unknown
callee is skipped. `ax_get_p`, `ax_ord_index_p` and `ax_index_eq1_p` were split into a small
in-range front and a `_slow` remainder so the front inlines. LTO was the other option; it
would re-optimise the whole runtime on every build and needs a linker plugin this machine does
not have (no lld, no gold), so the build would no longer be clang-only. The cost of the
chosen route is parsing `rt.ax` once per program emit (`AX_RT_INLINE=0` turns it off).

## Measurements

Best of 3 runs, native, on the shared 7950X (load average 3-5 during these runs), same inputs
as the suite. Each row is the state after that step; the steps landed in this order.

| step | ledger | ledger peak | strscan | binary_trees | enum_interp | closures |
|---|---|---|---|---|---|---|
| before (`ed9cd34`) | 1.71 s | 2,487 MB | CAP (>6 GB) | 0.96 s | 0.19 s | 2.07 s |
| 1a. φ slots | 1.42 s | 1,990 MB | 1.78 s | 1.06 s | 0.19 s | — |
| 2+3. bytes, literals, break exit | 0.19 s | 149 MB | 0.10 s | 0.47 s | 0.19 s | 2.07 s |
| 4. inlinable runtime | 0.17 s | 148 MB | 0.09 s | 0.47 s | 0.06 s | 1.22 s |
| 3b+1b. nullary ctors, clone int proof | 0.15 s | 149 MB | 0.06 s | 0.23 s | 0.06 s | 1.03 s |
| 1c. loop-exit return areas | 0.11 s | 90 MB | 0.07 s | 0.23 s | 0.06 s | 1.06 s |

Steps 2 and 3 were measured together (one rebuild); the call-count profile attributes the
ledger's 2.49 GB mostly to fix 2 (17.4M `char_at`) and fix 3 (5.3M literal copies).

The compiler compiling itself (`axc emit selfhost/artex.ax`, as `rebuild-native.sh` does):
8.4 s and 8.79 GB before; 2.75 s and 2.10 GB after steps 2+3 (the compiler is full of string
literals and `char_at`); 2.66 s after step 4; 2.59 s and 2.17 GB at the end. Step 1 does not
touch the compiler (it has no loops or `var`s). The peak grew 3% between steps 2+3 and the end
(the parsed `rt.ax` for the inlinable copies); nothing got slower.

The final full suite run (best of 5, `results/2026-12-13-ed9cd34-adr0169.md`), Artex native
typed against C -O2 per unit of work, before (`a0ef940`) and after:

| workload | before | after | after, vs Rust -O / Python / node |
|---|---|---|---|
| ledger (1.64 s → 0.11 s; 2,428 → 89 MB) | 82x | 5.5x | 3.7x / 0.3x / 0.6x |
| strscan | 344x (GC on) | 2.3x | 2.3x / 0.06x / 0.4x |
| enum_interp | 59x | 1.2x | 1.0x / 0.015x / 0.3x |
| closures | 40x | 20x | 20x / 0.1x / 2.3x |
| binary_trees | 17x | 2.0x | 0.9x / 0.5x / 1.6x |
| effect_resume | 6.6x | 4.9x | 4.9x / 0.1x / 2.1x |
| intloop | 4.6x | 1.8x | 1.8x / 0.009x / 0.6x |
| strbuild | 2.4x | 0.9x | 1.4x / 0.2x / 0.2x |
| fib, floatloop, list_sum, dict_str | 1.0-2.0x | 1.0-2.0x | unchanged |

With the collector on (`AX_GC=1`) the ledger went from 9.35 s to 0.31 s. Every configuration's
output matched the C reference; the `ax-interp` (interpreter without `AX_GC`) rows answer wrong
on `ed9cd34` with or without these changes (the unchanged compiler prints `0` for `intloop` the
same way). The inlinable runtime copies cost build time: `ax build` of `fib` 0.10 → 0.16 s, of
the ledger 0.78 → 1.02 s (`AX_RT_INLINE=0` restores the old figure).

## What is left

- **Untagged integers (the fifth item of the brief, not done).** A typed `i64` local still
  lives as a tagged word; every multiply and divide untags and retags, and the shifts sit on
  the loop's dependency chain (intloop is still 1.8x C, fib 2x). The design that fits the
  existing proof: a `let` or helper parameter whose ADR-0156 evidence is int (marker 6) gets an
  untagged `i64` slot alongside its tagged one, exactly as `$dbl` helpers carry unboxed doubles
  today (`ds_slot`/`emit_ll_d`); arithmetic between two such slots runs on raw values with
  `llvm.s*.with.overflow` on the 63-bit range (overflow checks against ±2^62, not 2^63, so the
  death stays where it is), and the tagged word is produced only where the value escapes
  (a call argument, a container, a return, a `Dyn` crossing). Loop helper parameters proven int
  would take a raw `i64` ABI like the double ones. It touches every arithmetic arm, so it was
  left for its own change rather than folded into this one.
- **Allocation that the program asks for** is untouched: `binary_trees` still mallocs one 48-byte
  cell per node (C uses 16 bytes), `closures` materialises each stage as a list (as the
  reference programs do) and pays an indirect call per element, `dict_str` builds its keys with
  `int_to_str` and hashes byte by byte. Without `AX_GC=1` none of it is freed.
- **ADR-0159 boundary casts** on nominal types (`ax_cast_nom`, a name compare per crossing) are
  now a visible share of the ledger (0.5M casts, 2.9M byte compares).
