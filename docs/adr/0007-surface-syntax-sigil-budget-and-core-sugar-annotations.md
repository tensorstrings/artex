---
status: accepted
---

# Surface syntax for `.ax`: the sigil budget and a core/sugar annotation scheme

`.ax` uses **braces** for blocks (not whitespace), **newline** statement separation, `[]` for type parameters and value indices, a hand-written recursive-descent + Pratt parser, and **Julia-style `@macro`s** over a regular AST. The distinctive surface — how **grade**, **effect row**, **refinement**, and **Cast** annotations look — follows *one* scheme used four times over: a precise **canonical form** plus an ergonomic **sugar** that desugars into it.

## Sigil budget

A deliberate, collision-checked allocation (Julia-faithful where Julia claims a glyph). The driving constraint: braces are blocks, generics are `[]`, and `!`/`~` stay **not**.

| glyph / keyword | role |
|---|---|
| `[]` | type parameters & value indices — `Array[f32, N]` |
| `{}` | blocks; **and** refinement types (type position only) |
| `<>` | effect row — *free because generics use `[]`* |
| `@name` | macros (Julia-faithful, frequent in numeric code) |
| `!` `~` | boolean / bitwise **not** (kept sacred; `not` is far more common than grade annotations) |
| `?` | error propagation — `expr?` |
| `as` | Cast |
| `where` | refinement predicate (and type bounds) |
| `with` `handler` `handle` `resume` `try` `for` | effect handlers |
| `lin` `aff` `ghost` `gr[r]` | grade modality (keywords, not a sigil — punctuation is exhausted under Julia fidelity) |

Two collisions were resolved deliberately: `@` went to **macros** (Julia-faithful, frequent) rather than grade; and grade avoids `!` (the linear-logic bang) to keep `!`/`~` as universal *not*.

## The four annotations (canonical ← sugar)

**Grade** — prefix on a type; the linear-logic graded exponential. Canonical `gr[r]`; sugar names the common semiring elements:

- `lin` ≡ `gr[1]` (linear, exactly once) · `aff` ≡ `gr[0..1]` (affine, at most once) · `ghost` ≡ `gr[0]` (erased, compile-time only) · default ≡ `gr[ω]` (unrestricted — written as nothing).
- **Defect bounds do NOT live in the grade** — they are refinements (the grade carries the quantale element; predicates carry the ε ceiling).

**Effect row** — after the return type, in Koka angle brackets `<>`. One unified row; multiplicity classifies kinds (mult-0 error / mult-1 capability / mult-ω multi-shot, ADR-0003):

```
fn f(…) -> T <Cost, CastFail>      // capability (mult-1) + failure (mult-0) on one row
```
The cost-quantale **V rides here as a capability** (ADR-0005). `<>` is safe *only* because effects appear solely in type position (call sites never use `<>`).

**Refinement.** Canonical refinement type `{v: T | p}` (first-class, anonymous, ideal in `type` aliases); sugar `T where p` attaches a predicate to a *named* binding (binding name = witness; `result` names the return):

```
type Prob = {p: f64 | 0.0 <= p && p <= 1.0}     // canonical
x: f64 where x >= 0.0                            // sugar  ≡  x: {x: f64 | x >= 0.0}
-> T where defect(result) <= 2*n*eps             // the defect bound, naturally
```

**Cast** — the Boundary mechanism. Canonical `x as T via s` applies an explicit **Schema** (the bidirectional boundary check; Schema-as-Cast); sugar `x as T` uses the derived `schema_of[T]`:

```
x as T              ≡   x as T via schema_of[T]
bytes as Array[f32,[N]] via NpySchema            // validated decode at an adversarial boundary
```
Direction-determined: **descending** (typed→dyn) is free; **climbing** (dyn→typed) performs a mult-0 `CastFail` on the row. Fallibility rides the effect system — no `as?`/`as!` operator zoo.

## Effect handlers (canonical ← sugar)

One handler form covers all three multiplicities; whether/how often you call `resume` (the Resumption) distinguishes capability / failure / multi-shot, checked against the op's continuation grade (ADR-0002):

```
handler Cpu   for Cost     { cost(k) => resume(cpu_table[k]) }   // mult-1: resume once
handler Bound for CastFail { fail(e) => zeros() }                // mult-0: never resume (abort)
handler Infer for Sample   { sample(d) => combine(resume) }      // mult-ω: resume many times
```

Install with **`with H { body }`** (Python-`with` resonance — "run this body with a handler installed"). Sugar for the common failure-catch desugars to an inline non-resuming handler:

```
try { run(a, b) } handle CastFail(e) => report(e)
//  ≡  with (handler for CastFail { fail(e) => report(e) }) { run(a, b) }
```

`handler N for E` uses `for` to link handler→effect (cf. Rust `impl Trait for Type`); `for` here is positionally distinct from loop-`for`.

## The pattern, four times over

| sugar | canonical |
|---|---|
| `lin` / `aff` / `ghost` | `gr[1]` / `gr[0..1]` / `gr[0]` |
| `x: T where p` | `x: {x: T \| p}` |
| `x as T` | `x as T via schema_of[T]` |
| `try { } handle E(e) => { }` | `with (handler for E { … }) { }` |

## Worked example

The full kernel — the `.ax` form of what `build_kernel` JITs to AVX-512 — is `compiler/examples/kernel.ax`. It exercises every construct: `Array[f32,1024]`, `<Cost>`/`<Cost, CastFail>`, `where defect(result) <= …`, `scratch: lin Buffer`, `@inbounds`, `x as Array[…]` / `as Dyn`, `with Cpu { }`, `try { } handle CastFail(e) => …`, and `?`.

## Consequences / open

- The `{}`-in-type-position (refinement) overload is contextually unambiguous and kept *rare* by the `where` sugar.
- **Never reintroduce `<>` for generics** — the effect-row use is safe only because `<>` never appears at a call site.
- **Effect *declaration* syntax** — how an `effect`/operation declares its continuation-multiplicity grade — is sketched here, not locked. Follow-up.
- Validates against real codegen once a parser maps this surface onto `build_kernel`'s IR (next step: source `.ax` → AVX-512).
