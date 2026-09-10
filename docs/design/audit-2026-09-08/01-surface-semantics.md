# Artex audit — axis 01: language surface & semantics completeness

Re-census at HEAD 1fe8ef9 (2026-09-08). Probes: `/tmp/artex-audit/surface/pNN_*.ax`; every
probe ran through `scripts/ax check`, `scripts/ax run` (native) and bare
`axc interp-run` (interp tier, GC armed) under `timeout 60` + `ulimit -v 8000000`, logs
beside each probe as `<name>.{check,run,interp}.log`. Harness: `surface/probe.sh`.
The 2026-08-30 census (docs/design/completeness-census-options.md, ADR-0149) is NOT
repeated here; W0–W3 items are re-verified only where they touch this axis.

Legend: **works** / **refused-named** (a positioned diagnostic that names the gap — good) /
**refused-vague** (a diagnostic that misleads) / **CRASH** (rc 139/136 or invalid IR) /
**SILENT-WRONG** (check passes, wrong answer, no diagnostic) / **DIVERGENT** (tiers disagree).

## (a) Feature matrix

| Feature | Status | Evidence | Tracked |
|---|---|---|---|
| **Literals / numbers** | | | |
| int literals, `_` separators, hex, `0b` | works | p02b, p03 (0b lexes) | — |
| int over 2^62-1 literal | refused-named (fixnum ceiling) | lexer.ax:120 doctrine | artex-0fe0 closed |
| int arithmetic overflow at runtime | **SILENT-WRONG** — wraps at 63 bits; `big+1` renders as `-,` | p01 (both tiers) | NEW |
| `x / 0`, `x % 0` | **CRASH interp (SIGFPE rc=136, no message)** / **SILENT-WRONG native (`<value>`)** | p01, p02b | NEW |
| `-7 / 2`, `-7 % 2` (truncating, sign of dividend) | works | p02b | — |
| unary `-`, `abs/min/max/pow` | works | p02b | — |
| float literals, mixed int/float arithmetic (`1 + 2.5`, `7 % 2.5`) | works (tour ch05 says "not implicit" — docs drift) | p04c, p04d, p52 | NEW (docs) |
| float exponent literal `1.5e3` | refused-vague ("unbound variable `e3`") | p04, p34b | NEW |
| inf/NaN, `nan == nan`, float printing | works (`1e20`, `1e-7`, shortest round-trip) | p04b, p34c | — |
| `ftoi(1e19)`, `ftoi(NaN)` | **SILENT-WRONG** → 0 | p34c | NEW |
| `str_to_int("999…9")` (20 digits) | **SILENT-WRONG** wraps to negative | p34c | NEW |
| `str_to_int("12abc")`→12, `("")`→0 | lenient, no error (parse_int returns Option — the right API exists) | p34c | — |
| `1 == 1.0` | false, silently (no refusal, no promotion) | p18d | NEW (minor) |
| bit ops `& \| ^ << >>` or `band/bor/…` | absent; `&` refused as unexpected token | p03, p03b | artex-v4dh.2 |
| bignum | absent | — | artex-v4dh.1 |
| Bool rendering | prints `1`/`0`, never `true`/`false` (`print(true)` → `1`) | p18d, p13 | NEW (polish) |
| **Strings** | | | |
| interpolation `${e}` (any value) | works | p00, p45b | — |
| nested istr inside a hole | refused-named | p45 | — |
| format spec `${x:.2}` | absent (refused as unexpected `:`) | p26 | NEW |
| escapes `\n \t \" \\ \$` | works | p05b | — |
| escapes `\r \0 \u{..} \'` | **SILENT-WRONG** — kept verbatim (`\r` prints as two chars) | p05b | NEW |
| multi-line literal | works | p05b | — |
| `s[i]`, `s[a:b]`, clamping | works; OOB index → `""` silently | p05b | ADR-0128 (by design) |
| char model | bytes: `len("héllo, wörld ✓")`=18, `s[1]` = broken byte, `chars("héy")` splits bytes, `ord("é")`=195, `chr(233)` emits a lone byte | p05b, p06b, p35b | artex-msvc.36 |
| char literal `'a'` | refused (AX0001 "unexpected character") — no teaching rail | p78 | NEW (polish) |
| string ordering `< <= >=` | works (bytewise) | p62 | — |
| `max("a","b")` / `min` | **SILENT-WRONG + DIVERGENT** (native pointer-order `b a a`, interp `a b b`) | p62b | NEW |
| `Str + Int` | refused-named | p29 | — |
| `"ab" * 3` | refused-named (use `repeat`) | p05 | — |
| string mutation `s[0] := "x"` | refused-vague ("`:=` is a statement, not an expression") | p53 | NEW (polish) |
| NUL byte in a string | works (native + interp) | p35c | — |
| **Bindings** | | | |
| `let`, shadowing, `let x: T =`, block-as-expression scoping | works | p07b, p30 | — |
| tuples: literal, `t.0`, nested `.0.1`, `let (a, b) =`, nested destructuring, `(i64, Str)` types | works | p07b | — |
| `var x := e` / `x := e` | works | p07b, p08b | — |
| typed var `var x: T := e` | refused-named | p07 | artex-msvc.4 |
| top-level `let` / `const` | absent — "unexpected token 'let'" | p39, p39b | NEW |
| closure reading a `var` | refused-named (rung-0 escape ban, ADR-0116) | p08b | by design |
| **Control flow** | | | |
| `if`/`else if` expression, `match` expression | works | p17f | — |
| bare `if cond { .. }` as a statement (no else) | refused-named — but the message cites CLOSED bead artex-x7d9 as "not yet a statement form" | p09c, p10, p17e | NEW (the gap itself is untracked) |
| `return` (early return) | absent — "unbound variable `return`" | p09b | NEW |
| `while`, `for x in a..b`, `a..=b`, `for x in list`, `break`/`continue`, nested break | works | p08b, p10b, p11b | — |
| reverse range `10..0` | 0 iterations, silently (Rust-like) | p11b | — |
| range as a value, `.rev()`, stepped ranges | refused-named | p11, p11e | by design (ADR-0116) |
| labeled break `break outer` | absent; misdiagnosed as "break-with-value reserved for `loop`" | p10c | NEW |
| `loop { .. break v }` | absent although AX0019's own text names it | p28 | NEW (polish) |
| `for c in "abc"` | check passes; runtime error-prints per iteration, yields 0, **exit 0** | p11c | NEW |
| `for kv in dict` | check passes; native dies with a misleading "dict key must be a Str"; interp silently iterates nothing | p11d | NEW (DIVERGENT) |
| `for x in Struct(..)` | check passes; **native SIGSEGV rc=139**, interp silent | p105 | NEW (CRASH) |
| `for (i, x) in enumerate(xs)` | refused-vague (AX0019 loop-as-expr) | p59 | artex-msvc.19 |
| `if let` / `while let` / `else if let` | works | p57, p58 | — |
| newline-sensitivity: `let x = a` then `(x + 1)` on the next line | refused ("expected expression, got '}'") — the paren line is swallowed as a call `a(x+1)` | p67b | NEW (polish) |
| **Functions** | | | |
| closures capturing lets, returned closures, closures in lists, `compose`, block-bodied lambdas | works | p12b | — |
| per-iteration cursor capture | works (`0 20`) | p47 | — |
| recursive lambda (`let fact = fn(n) => .. fact(..)`) | works | p49 | — |
| fn refs as values, mutual recursion | works | p13 | — |
| tail recursion 9000 deep (both tiers), non-tail 5M native (default 8MB stack) | works | p13, p13b, p83 | — |
| non-tail 5M deep on interp | **CRASH rc=139** (stack overflow, no message) | p13b | doctrine says honest abort; no message |
| call-of-call `(get(fs, 0))(1)` | **SILENT-WRONG** — yields `<closure>`, the call is dropped (both tiers) | p12b | NEW |
| `get(fs,1)(4)` inside `${..}` | refused ("unexpected token '('") | p12 | NEW (polish) |
| default params, keyword args at call site | absent — "expected expression, got ':'" | p14, p14c | NEW |
| variadic | absent | — | NEW |
| arity error | refused-named with expected/got | p14b | — |
| local `fn` inside a body | refused-vague ("unbound fn `helper`") — the def is silently parsed as something else | p48 | NEW (polish) |
| fn with no `->` / `-> ()` | works | p40 | — |
| **Data types** | | | |
| structs: named/positional ctor, nested, `==`, printing | works | p15d | — |
| functional record update `Pt(x: 5, ..p)` | absent — misdiagnosed "positional and named fields cannot mix" | p15 | NEW |
| in-place field mutation `p.x := 10` | absent — misdiagnosed "`:=` is a statement, not an expression" | p15b | NEW (mutability model) |
| field on a list element `get(pts, 2).y` | refused-named (receiver is Dyn) — lists are untyped | p15d | artex-0znw ("until lists are typed") |
| `List[i64]` / `Dict[Str, i64]` annotations | **SILENT-WRONG** — accepted and UNCHECKED (a `Str` passes as `List[i64]`) | p69, p69b, p70 | NEW |
| enums with payloads, recursive, generic `Tree[T]`, `Pair[A, B]`, generic fns, multi-param, inference, misuse caught | works | p16, p86c, p86b | — |
| explicit type application `id[i64](7)` | refused-vague ("unbound variable `i64`") | p86 | artex-9nk0 (nats only) |
| struct-like enum variants `Node { left: .. }` | refused ("unexpected token '}'") | p87 | NEW (polish) |
| type aliases | works (W1) | tuple_tests | — |
| `structure`/`instance`, bounded generics `[T: Ord]`, dispatch on i64 and Str through one body, BOTH tiers | works with method syntax `a.lt(b)` | p31b | — |
| op call by bare name inside a bounded body (`lt(a, b)`) | refused ("unbound fn `lt`") — only `a.lt(b)` resolves | p31 | NEW (polish) |
| methods on structs, on core types (`"s".len()`, `.substr`), operator overloading `+` via instance, user `eq` instance | works | p20, p20b | — |
| instance method on an ENUM receiver `Num(3).show()` | check passes; runtime "directed perform on a non-capability receiver", falls to interp | p32b | NEW (bug) |
| instance on a generic struct head `instance Show[Pair]` | works | p106 | — |
| `impl`, `trait` keywords | refused ("unexpected token") — no rail pointing at `structure`/`instance` | p74, p75 | NEW (polish) |
| `x as i64` casts | refused-named (general Cast unimplemented) | p23 | artex-guv4 |
| **Pattern matching** | | | |
| nested ctor, guards, or-patterns, `_`, tuple patterns, int/Str literal patterns, Str+guard | works | p17f, p50 | — |
| enum exhaustiveness names the missing variant | works (W2) | p17b | — |
| `true`/`false` literal patterns | **SILENT-WRONG** — parsed as BINDERS: `match n { true => .. }` matches everything; `bl(false)` prints "T" | p17f, p80, p80b | NEW (blocker-class) |
| non-exhaustive int / Str match at runtime | **SILENT-WRONG** — yields 0, check passes | p17c, p107 | NEW (documented in strpat_tests as "the user's concern") |
| negative literal pattern `-1 =>` | refused ("expected expression, got '='") | p17 | NEW |
| list patterns `[]`, `[x, ..]` | absent | p17d | NEW |
| `@` bindings | absent (misdiagnosed as if-needs-else) | p17e | NEW (minor) |
| match arms of different types into a `Dyn` return | refused ("ill-typed match") — gradual widening missing | p50 | artex-msvc.11 (same class) |
| **Equality / ordering / hashing** (ADR-0151) | | | |
| structural `==`/`!=` on list/struct/enum/tuple/nested | works, both tiers | p18d | — |
| user `eq` instance | works | p20b | — |
| `<` on compound (tuple/struct) | refused-named (E3 ordering session) | p18, p18c | ADR-0151 E3 |
| non-Str dict key | check passes; runtime named death both tiers — no hashing protocol | p18b | NEW (design gap) |
| **Option / Result** | | | |
| `Option[T]`/`Result[T,E]` as return/field types, `Some/None/Ok/Err` without import, `map/and_then/unwrap_or`, `if let`, match on `Ok/Err` | works | p19b, p58, p85 | — |
| `?` operator | absent ("expected expression, got '?'") | p19 | NEW |
| `unwrap` outside a `try` | check passes; **native refuses to build** ("no native form"), interp runs | p19b | artex-17n0 (DIVERGENT) |
| **Modules** | | | |
| nested dir `use geo::shapes::{..}`, pub struct/enum/ctor/type/fn, qualified `geo::shapes::origin()`, private refused | works | p21_mod/main | — |
| private access help text | says "import it with `use geo::shapes::{hidden}`" — which then fails AX0007 | p21_mod/main2 | NEW (polish) |
| `use x::{map as lmap}` alias | absent — misdiagnosed as "`as` is not pub in std/list" | p90 | NEW |
| import/local name collision | refused-named (AX0023) | p92 | — |
| user fn named `len`/`get`/… (152 rt names) | refused-named (AX0031) — the builtin namespace is not shadowable | p54 | artex-msvc.32 landed |
| `pub effect` | absent | — | artex-0vlh |
| **Mutability model** | | | |
| `push`/`set` on a list | **mutate in place** through `let` aliases (`let b = push(a, 1)` changes `a`; `set(c,0,99)` changes `a`) while tour ch10 says std "returns a NEW list" | p22 | NEW (semantics undefined) |
| OOB `get(xs, 10)` | silent 0 | p22 | artex-bxnr.9 (set); get untracked |
| **Iteration protocol** | none (by design, CONTEXT.md) — no user iterators; `for` over Str/dict/struct is not refused at check (see above) | p11c/d, p105 | NEW (check-time refusal missing) |
| `enumerate` → tuples, `zip` → lists | works / inconsistent | p11b | artex-msvc.7 |
| **Operators** | precedence sane (`1 + 2 * 3 == 7 && true`, `-2 * -3`, `2 - -3`, left-assoc `-`) | p99 | — |
| chained comparison | refused-named | p02 | — |
| **Dyn arithmetic** `a + b` on Dyn params | **DIVERGENT**: interp 3.5/"ab"/[1,2] and dies named on `1 + "b"`; native `<value>` and raw pointers | p101 | artex-hyyi |
| **Comments / docs** | `//`, nested `/* */`, `///` → `ax doc` | works; `ax doc` drops param/return types and struct docs | p23, p25 | W4 partial |
| **Effects + std HOF** | `try { map(xs, fn(x) => risky(x)) } handle Fail(m) => ..` where the lambda CALLS a performing fn | **CRASH: native emits invalid IR** (`%t0 = load i64, i64* 0`, clang fails, rc=255); interp OK. Lambdas performing directly are fine (fall to interp) | p36, p36d/e/f/h vs p36i/j | NEW |
| **IO / process** | `getenv`, `read_file`, `write_file`, `system` both tiers; `read_line`, `argv` native only (interp: unknown fn) | p51 | NEW (DIVERGENT) |
| `read_file` on a missing path | **SILENT-WRONG** → `""` | p51 | NEW |
| `print("a", 1)` | **SILENT-WRONG** — extra args dropped | p64 | NEW |
| `print()` | check passes; **native SIGSEGV rc=139**; interp prints `<closure>` | p64b | NEW (CRASH) |
| `panic`/`assert`/`exit`/`eprint`/`todo` | absent — no abort-with-message primitive at all | p65, p66, p24 | NEW |
| unicode identifiers | refused-named (AX0001) | p44 | by design |
| keywords as identifiers (`type`, `law`) | works | p44b | — |

## (b) Ranked gap list

### BLOCKER (a normal program can't be written, crashes, or is silently wrong)

1. **`true`/`false` in pattern position are binders, not literals** — `match b { true => 1 }` matches `false`; any Bool/tuple-of-Bool match is silently wrong (p17f, p80, p80b). Rec: lex `true`/`false` as PBool in `parse_pat_primary` (the PStr precedent, artex-jltv) + exhaustiveness for Bool. **S**.
2. **Division/modulo by zero: interp SIGFPE (rc=136, no message), native prints `<value>`** (p01, p02b). Rec: a named death on both tiers at the arith chokepoint (the ADR-0128 loud-death channel); make it the L0 injected-death class. **S**.
3. **Integer overflow wraps silently at 63 bits** and the wrapped value even renders as garbage (`-,`) (p01). `str_to_int` of a 20-digit string wraps too (p34c). Rec: decide the law (trap like Rust-debug, or wrap documented) and write it in the tour; at minimum a checked-arith death and a `str_to_int` → Option path. **M**.
4. **Native emitter produces invalid LLVM IR** for `try { map(xs, fn(x) => named_performing_fn(x)) } handle ..` (p36h); clang fails with `load i64, i64* 0`. The same shape with the lambda performing directly works. Rec: fix the evidence-free binder path (likely the artex-msvc.29 family — ll_clause_reg) and add the shape to the difftier corpus. **M**.
5. **`for x in <Str|dict|struct>` passes check** and then: Str → runtime error-print per iteration + exit 0 (p11c); dict → native named-but-wrong death vs interp silent nothing (p11d); struct → **native SIGSEGV** (p105). Rec: refuse at check unless the subject's static type is list/Array/range/Dyn; runtime die-named on a non-list subject. **S**.
6. **No early `return`** (p09b) and **no bare `if cond { .. }` statement** (p09c) — every guard needs `else { 0 }`, every early exit needs a `var found` + `break`. Users will hit this in the first 10 minutes. Rec: statement-position `if` without else (the parser already synthesizes `_ => 0` for bare if-let; reuse) — **S**; `return` via the existing abort-thread break protocol (ADR-0116/0120) — **M**.
7. **No `panic`/`assert`/`exit`** — there is no way to abort with a message except declaring an effect (p65, p66). Rec: `panic(msg: Str) -> Never` + `assert(cond)` builtins on both tiers (rt.ax has the death channel already). **S**.

### MAJOR (workaround exists; hit weekly)

8. **`?` operator absent** (p19); `unwrap` cannot be used natively outside `try`/`handle` (p19b, native "no native form", interp runs — a tier divergence tracked as artex-17n0). Rec: `e?` as parse-time desugar to `match e { Some(v) => v, None => return None }` once `return` exists (depends on #6); or to an `opt_fail` perform. **M**.
9. **No top-level constants** (`let`/`const` at unit level refused, p39). Workaround: `fn LIMIT() -> i64 { 10 }`. Rec: `const NAME: T = literal` (inlined at parse). **S**.
10. **Typed collection annotations are silently unchecked**: `List[i64]`, `Dict[Str, i64]` accept anything (p69b) — worse than absent because they look checked. Struct fields of list elements are unreachable without a typed let (p15d). Rec: either refuse unknown applied heads at check, or make `List[T]` a real TyApp with element flow (artex-0znw rung "typed lists"). **M–L**.
11. **Mutability model is undefined**: builtin `push`/`set` mutate in place through `let` aliases (p22), the tour says std list ops "return a NEW list", `p.x := 10` is refused with a misleading message (p15b), `..p` record update absent (p15). Rec: an ADR fixing value-vs-reference semantics for lists/dicts/structs (document the aliasing or copy-on-write), then `p.x := e` on `var` structs and `S(f: v, ..base)`. **M** (ADR) + **M** (syntax).
12. **Non-exhaustive int/Str `match` yields 0 at runtime** (p17c, p107) — check passes, no death. Rec: a named runtime death on fall-through (the missing-arm path already exists for enums). **S**.
13. **Call-of-call is silently dropped**: `(get(fs, 0))(1)` yields the closure (p12b). Rec: parse postfix `(args)` after any primary/paren expression. **S**.
14. **No default/keyword/variadic arguments** (p14, p14c) — Swift/Python users; named ctor args exist so the syntax slot is half-built. Rec: default params at parse (desugar to arity overloads) — **M**.
15. **Dict keys are Str-only, no hashing protocol** (p18b): check passes, runtime dies. Rec: refuse at check when the key's static type is not Str; long-term `hash` as an instance op alongside `eq` (ADR-0151 E3). **S** now, **L** later.
16. **Dyn arithmetic on the native tier is raw pointer arithmetic / `<value>`** (p101) — tracked artex-hyyi (P2); noted here because it is the single worst silent-wrong a Dyn-heavy user meets.
17. **`max`/`min` on strings are undefined and tier-divergent** (p62b). Rec: refuse non-numeric at check, or route through `ax_eq`'s Str compare. **S**.
18. **Char model is bytes** (msvc.36 tracked): `len`, `s[i]`, `chars`, `ord`, `chr(233)` all byte-level; `chr` > 127 emits invalid UTF-8. Rec: land msvc.36's written law + `chars` by code point. **M**.
19. **Bit operations absent** (v4dh.2 tracked) — hashing/mandelbrot/flags idioms impossible.

### MINOR

20. Float exponent literals `1.5e3` absent; the diagnostic is "unbound variable `e3`" (p04, p34b). **S**.
21. `\r \0 \u{..} \'` escapes silently kept verbatim (p05b). **S**.
22. Labeled break / `loop` absent; AX0019's own wording promises `loop` (p10c, p28). **S–M**.
23. Negative literal patterns, list patterns, `@` bindings absent (p17, p17d, p17e). **S / M / S**.
24. Enum-receiver method call (`Num(3).show()`) passes check then dies at runtime (p32b). **S**.
25. `use m::{f as g}` alias absent, misdiagnosed as a visibility error (p90). **S**.
26. `print("a", 1)` drops args (p64); `print()` segfaults natively (p64b). **S**.
27. `read_file` on a missing path returns `""` (p51); no `Result`. **S**.
28. `read_line`/`argv` exist natively but not on the interp tier (p51). **S**.
29. `ftoi` of out-of-range/NaN → 0 silently (p34c). **S**.
30. Bare op call `lt(a, b)` inside a bounded generic body refused; only `a.lt(b)` works (p31 vs p31b). **S**.
31. `1 == 1.0` is silently false (p18d). Decide: promote or refuse. **S**.
32. Interp deep non-tail recursion segfaults with no message (p13b). Rec: a guard depth + named death. **S**.
33. Match arms of differing types cannot widen to a declared `Dyn` return (p50; same class as msvc.11). **M**.
34. Dict rendering is opaque (`{3 keys}`); `get(d, missing)` → 0 silently (p37b). **S**.
35. `sort` of a mixed-type list silently orders (p38b). **S**.

### POLISH

36. Bool renders as `1`/`0` everywhere (p18d). **S**.
37. The bare-`if` diagnostic cites a CLOSED bead (artex-x7d9) as the open gap; the "positional and named fields cannot mix" (p15), "`:=` is a statement" (p15b, p53), "unbound fn helper" (p48), "`as` is not pub" (p90), "break-with-value reserved for `loop`" (p10c) diagnostics all misname the real gap. **S** each.
38. `impl`/`trait`/`'a'`/struct-variant/`const` get a bare "unexpected token" with no rail to `structure`/`instance`/one-char Str/`fn` (p74, p75, p78, p87, p39b). **S**.
39. Format specs in interpolation `${x:.2}` (p26). **M**.
40. `ax doc` drops signatures and struct docs (p25) — W4 tracked.
41. Newline-insensitive grammar swallows a parenthesized next line as a call (p67b): a "did you mean a new statement?" rail. **S**.
42. Tour ch05 says mixed int/float arithmetic is not implicit; it is (p52). Docs drift. **S**.

## (c) What is genuinely good

- **Generics are real**: `Tree[T]`, `Pair[A, B]`, generic fns with inference, misuse caught at check, generic instances (`instance Show[Pair]`), and **bounded generics that dispatch to i64 AND Str instances through one body on BOTH tiers** (p31b) — the ADR-0134 rung (c) claim holds.
- **Pattern matching** (except the Bool-literal bug): nested ctors, guards, or-patterns, tuple patterns, Str literal patterns, exhaustiveness that names the missing variant.
- **Tuples + destructuring** (nested), typed let, type aliases, if-let/while-let — W1 landed cleanly and works identically on both tiers.
- **Closures**: capture, return, store in lists, compose, recursive lambdas, per-iteration cursor capture all correct; TCO holds; 5M-deep non-tail recursion runs natively on the default 8MB stack.
- **Structural equality** (ADR-0151 E1/E2) is correct and tier-identical across list/struct/enum/tuple/nested, and the user `eq` instance hook works.
- **Operator overloading + methods** via `structure`/`instance` work on structs and core types.
- **Modules**: nested directories, `pub` on struct/enum/type/fn, qualified paths, private-by-default, collision diagnostics with a fix hint.
- **Diagnostics are positioned and mostly name the fix** (arity expected/got, "did you mean", chained-comparison rail, range-as-value rail, closure-over-var rail with a snapshot suggestion).
- **Option/Result** are prelude-visible, print well, and compose with `if let`/`match` without ceremony.
- Interp and native agree on the overwhelming majority of probes (the divergences are enumerated above and are all at the edges).

## (d) Counts

- **Probe programs written**: 142 (141 single-file + 1 two-file module unit under `p21_mod/`), each run through check + native run + interp-run (~420 invocations, all under the flood law; zero probe exceeded the 60 s timeout).
- **Crashes found** (rc 139/136 or compiler-emitted invalid IR): **6** distinct — div/mod-by-zero SIGFPE on interp (p01/p02b); `print()` native SIGSEGV (p64b); `for x in Struct` native SIGSEGV (p105); the invalid-IR emit for lambda→performing-fn under try/handle (p36/p36d/e/f/h); interp deep non-tail recursion SIGSEGV with no message (p13b); (plus the native `<value>` twins of the arith deaths, counted as silent-wrong).
- **Silent-wrongs found** (check passes, wrong answer, no diagnostic): **14** — Bool literal patterns bind (p80b); int overflow wrap + garbage render (p01); native div/mod-by-zero `<value>` (p01/p02b); non-exhaustive int/Str match → 0 (p17c/p107); call-of-call dropped (p12b); `List[T]`/`Dict[K,V]` unchecked (p69b); `print("a", 1)` drops args (p64); `max/min` on Str (p62b); `str_to_int` wrap (p34c); `ftoi` out-of-range → 0 (p34c); `read_file` missing → `""` (p51); `\r \0 \u{}` escapes verbatim (p05b); list `push`/`set` alias-mutate under `let` (p22, semantics undocumented); native Dyn arithmetic `<value>`/pointers (p101, tracked hyyi).
- **Tier divergences found**: **9** — div-by-zero (SIGFPE vs `<value>`); p36h (invalid IR vs OK); `max/min` Str (p62b); Dyn arithmetic (p101); `argv`/`read_line` native-only (p51); `for kv in dict` (named death vs silent); `for x in Struct` (SIGSEGV vs silent); `print()` (SIGSEGV vs `<closure>`); `unwrap` outside `try` (native build refusal vs interp runs, p19b).
- **Retracted during the census**: an apparent "native prints nothing for non-UTF-8 output" (p35b–e) was a viewer artifact (ugrep treating the log as binary); `od -c` confirmed native output is byte-correct.

## Recommended beads (not created — per the audit brief)

P1: (1) Bool literal patterns as PBool; (2) div/mod-by-zero named death both tiers; (3) `for` over non-list subjects refused at check + die-named at runtime (covers the p105 SIGSEGV); (4) invalid-IR emit for lambda→performing-fn under try/handle; (5) `print()` native SIGSEGV + extra-arg drop.
P2: (6) statement-position `if` without else; (7) `return`; (8) `panic`/`assert`/`exit` builtins; (9) integer overflow law + `str_to_int`/`ftoi` range deaths; (10) `List[T]`/`Dict[K,V]` annotations checked or refused; (11) mutability/aliasing ADR (list in-place mutation vs "returns a new list") + `p.x :=` + `..base` update; (12) `?` operator; (13) top-level `const`; (14) non-exhaustive int/Str match dies named; (15) call-of-call parse; (16) default/keyword args; (17) Str-only dict key refused at check; (18) `max/min` on Str.
P3: (19) float exponent literals; (20) `\r \0 \u{}` escapes; (21) labeled break / `loop`; (22) negative-literal, list and `@` patterns; (23) enum-receiver methods; (24) `use … as`; (25) `read_line`/`argv` on the interp tier; (26) `read_file` → Result; (27) diagnostic re-wording sweep (the seven misnamed gaps above) + teaching rails for `impl`/`trait`/`'c'`/`const`; (28) Bool renders `true`/`false`; (29) interp recursion-depth named death; (30) tour ch05 mixed-arithmetic drift.
