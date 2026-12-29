# Language feature catalogue

748 features in 24 families, compared with Artex as it was on 2026-12-27 (main at b14008e; rows for macros, constants, raw memory and interfaces updated since). It lists features that Artex should refuse as well as those it has or wants.

## Counts

| Status | Features |
|---|---|
| complete | 203 |
| partial | 107 |
| broken | 17 |
| planned | 60 |
| absent | 334 |
| refused | 18 |
| unknown | 9 |

| Verdict | Features |
|---|---|
| have | 228 |
| want | 164 |
| maybe | 167 |
| no | 189 |

| Family | Features | complete | partial | broken | want |
|---|---|---|---|---|---|
| Data and types | 67 | 22 | 7 | 5 | 13 |
| Generics and abstraction | 43 | 12 | 5 | 2 | 2 |
| Functions | 38 | 12 | 5 | 1 | 5 |
| Control flow | 45 | 15 | 2 | 0 | 7 |
| Patterns | 31 | 14 | 0 | 1 | 7 |
| Errors | 21 | 9 | 5 | 0 | 4 |
| Effects | 35 | 14 | 6 | 5 | 8 |
| Concurrency and parallelism | 30 | 0 | 6 | 0 | 10 |
| Memory | 27 | 6 | 6 | 0 | 8 |
| Modules, packages, visibility | 29 | 7 | 3 | 0 | 9 |
| Metaprogramming and reflection | 29 | 3 | 4 | 0 | 5 |
| Numbers | 36 | 11 | 5 | 0 | 10 |
| Text | 22 | 6 | 1 | 0 | 6 |
| Collections | 36 | 14 | 3 | 0 | 6 |
| Arrays, tensors, autodiff, GPU | 39 | 5 | 11 | 0 | 13 |
| Logic and data query | 18 | 0 | 4 | 0 | 0 |
| Contracts, refinements, proofs | 39 | 13 | 8 | 1 | 9 |
| Security and capabilities | 16 | 4 | 4 | 0 | 3 |
| Interop | 19 | 3 | 1 | 1 | 5 |
| Testing | 22 | 9 | 1 | 0 | 8 |
| Tooling | 25 | 2 | 7 | 0 | 11 |
| Build and targets | 23 | 5 | 6 | 1 | 5 |
| Syntax conveniences | 28 | 9 | 4 | 0 | 4 |
| Runtime and deployment | 30 | 8 | 3 | 0 | 6 |

## Legend

**Status**

- **complete**: works as documented in what was tried or read. It does not promise that every combination was tested.
- **partial**: some of it works; the evidence column names what is missing.
- **broken**: the compiler accepts it, and it then does the wrong thing, does nothing, or always fails; or a document claims it and it does not work.
- **planned**: not there, and an issue or a decision record plans it.
- **absent**: not there. **refused**: the compiler or a decision record refuses it on purpose.
- **unknown**: not checked. No status was guessed.

Most programs were run natively and on the interpreter. A last group ran only on the interpreter, because the native compiler was being rebuilt at the time: several bounds, element-wise `+`, sorting, `get_or`, circular imports, qualified variants, the same name twice in a pattern, an arm after `_`.

**Evidence**: `r` = a small program or command was run on 2026-12-27; `d` = read in the reference, a decision record, an issue or the library source, not run; `u` = not checked.
For "absent", `d` often means that the reference, its list of reserved words or its list of library modules does not have the feature.

**Verdict** (an opinion, not a decision): **have** = keep it; **want** = add or finish it; **maybe** = only if a real program needs it; **no** = leave it out.
A row can say "complete" and "maybe" when the feature works but its place in the language is open.

"Known from" names one to three languages or tools, from general knowledge; it is not a claim about who was first.

## Sources for the list of features

Opened on 2026-12-27, mostly their tables of contents: the Rust reference, the GHC table of extensions, the Scala 3 reference, the Swift book, the C++ language index of cppreference,
the C# version history, the Kotlin documentation tree, the OCaml manual, the Zig language reference (first part), the Julia manual, the Python language reference, the Racket reference,
the Erlang page on expressions, the Elixir syntax reference, the BQN documentation, the SWI-Prolog manual, the Koka book (first part), the Lean reference and the Mojo manual.
Not opened: APL, Prolog's standard, Dafny, TLA+, SQL and the other languages named in the tables; those entries come from general knowledge.

## Data and types

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Fixed-size integers as values | Rust, C, Zig | partial | r: one 63-bit `i64`; narrow names are checked ranges (types.md) | want: full 64-bit word, artex-ma74.3 |
| Booleans as their own type | Rust, Haskell | complete | r; ADR-0160, ADR-0172 | have |
| Floating point 64-bit | C, Rust | complete | r | have |
| Floating point 32-bit | C, Rust | partial | r: element type of arrays; scalar arithmetic is f64 (types.md) | want: for tensors |
| Character type | Rust, Racket | absent | r: `'x'` is a lex error | maybe: decide with the Unicode rule, artex-msvc.36 |
| Unit / void value | Haskell, Rust | partial | r: `()` does not parse; a function without a result is allowed | maybe |
| Never / bottom type | Rust, Kotlin | complete | r: `-> Never` | have |
| Tuples | Python, Rust, Haskell | complete | r | have |
| One-element tuples | Python, Rust | refused | r: AX0000, ADR-0149 | no |
| Named tuples | C#, Scala 3, Swift | absent | r: `(a: 1, b: 2)` does not parse | no: structs cover it |
| Records / structs | C, Rust, OCaml | complete | r; data.md | have |
| Empty struct | Rust, Zig | complete | r | have |
| Default field values | Swift, Zig, C# | absent | r: AX0015 | want: small; functions have defaults already |
| Anonymous records | C#, OCaml objects | absent | d: data.md lists nominal types only | maybe |
| Row-polymorphic records | PureScript, OCaml objects | absent | d: data.md | no: effect rows carry the useful half |
| Functional update of a record | OCaml, Haskell, Rust | complete | r; ADR-0217 | have |
| Enums with payload (sum types) | Haskell, Rust, Swift | complete | r | have |
| Named fields in enum variants | Rust, Haskell | absent | r: `Move { x: i64 }` does not parse; data.md | want: small |
| Numeric values for enum variants | C, Rust, Zig | broken | r: `A = 3` is accepted and the value is dropped without a message | want: refuse now, support with FFI |
| Generalized algebraic types (GADTs) | Haskell, OCaml | broken | r: `I(i64) -> E[i64]` is accepted, but no meaning is documented | no: refuse the syntax |
| Open / extensible variants | OCaml, Koka | absent | d: data.md | no |
| Polymorphic variants | OCaml | absent | d: data.md | no |
| Union types (`A or B` without tags) | Scala 3, TypeScript, C# 15 | broken | r: `i64 \| Str` parses as a parameter type, then every tried argument is refused | no: refuse in the parser; enums cover it |
| Intersection types | Scala 3, TypeScript | absent | d: types.md | no |
| Raw unions sharing memory | C, Rust, Zig | planned | d: artex-e6fb.7 | maybe: for C layouts only |
| Recursive types | all ML family | complete | r | have |
| Type aliases | Haskell, Rust | complete | r | have |
| Generic type aliases | Rust, Haskell | absent | r: `type Pair[T]` does not parse | want: small |
| Cyclic aliases refused | Rust, Haskell | broken | r: `type T = List[T]` is accepted | want: small check |
| Newtypes | Haskell, Rust | complete | r: a one-field struct | have |
| Zero-cost newtypes / opaque aliases | Haskell, Scala 3 | unknown | u: not measured whether the wrapper disappears | want: for units and ids |
| Optional values | Rust, Swift, Haskell | complete | r: `Option[T]` in std | have |
| Null / nil | C, Java, Python | absent | d: types.md has no such value | no |
| Short syntax for optional types (`T?`) | Swift, Kotlin, Zig | absent | r | no |
| Optional chaining and default operator (`?.`, `??`) | Swift, C#, Kotlin | absent | r | maybe: `get_or`, `unwrap_or` cover it |
| Result type | Rust, Swift, OCaml | complete | r | have |
| Dynamic type | C#, Julia, Python | complete | r; ADR-0159 | have: the core idea |
| Gradual typing with checked boundaries | Racket, TypeScript, Python | complete | r; ADR-0159 | have |
| Type test at run time (`x is T`) | C#, Kotlin, Scala | absent | r | want: useful for `Dyn`; `as` only stops |
| Checked cast that gives an Option | C#, Kotlin, Swift | absent | d: types.md, "no recoverable form" | want: with the type test |
| Validating cast from data (schema) | Pydantic, Zod | planned | d: types.md, artex-3ff | maybe: derive a decoder instead |
| Static fixed-length arrays | C, Rust, Zig | complete | r: constant index out of range is a check error | have |
| Dimension arithmetic in types | Lean, Rust, Mojo | broken | r: a body of length `M` passes for a result `Array[i64, M + N]`; the caller then dies | want: check or refuse |
| Dependent function types | Lean, Agda | partial | d: ADR-0075, dimensions only | no: beyond dimensions |
| Dependent pairs | Lean, Agda | absent | d: types.md | no |
| Function types | all functional | complete | r | have |
| Pointer types | C, Zig, Rust | complete | r: `Ptr[T]`, ADR-0241 | have |
| Reference types in the type system | C++, Rust | partial | d: `ref`/`mut` parameter modes, grades.md | have: as parameter modes |
| Smart pointers | C++, Rust | absent | d: stdlib.md | no |
| Variance annotations | Scala, C#, Kotlin | absent | d: types.md | no |
| Lists of a type accepted as lists of `Dyn` | gradual languages | complete | r | have |
| Subtyping | Scala, Swift, Kotlin | absent | d: types.md | no |
| Type inference inside a function | all modern | complete | r | have |
| Type inference across functions | Haskell, OCaml, Koka | absent | d: unannotated means `Dyn` | no: errors move away from their cause |
| Partial signatures / typed holes | Haskell, Hazel, Lean | absent | u for the check, d: no such syntax | want: artex-ma74.7, for agents |
| Phantom type parameters | Haskell, Rust | complete | r | have |
| Structural equality | OCaml, Haskell derive | complete | r; ADR-0151 | have |
| Reference identity test | Python, Java | unknown | u | maybe |
| Structural ordering | OCaml, Haskell derive, Rust | partial | r: lists by `Ord` in `std::generic`; a struct needs its own instance, tuples are refused | want: derived, artex-xdzf |
| Hash of any value | Python, Rust derive | partial | r: `Hash` in `std::generic` is an interface; hashdict accepts a struct key | have |
| Symbols / atoms | Lisp, Erlang, Ruby | absent | d: lexical.md | no: enums cover it |
| Units of measure | F#, Julia packages | absent | d: types.md | maybe: as a library of newtypes or grades |
| Opaque / existential result type | Rust, Swift | absent | d: types.md | maybe: after interfaces |
| Bit fields and bit patterns | C, Erlang, Zig | absent | d: data.md | maybe: parse binary data with a library first |
| Alignment, packed layout | C, Rust, Zig | planned | d: artex-e6fb.7 | maybe |
| Zero-size types | Rust, Zig | unknown | u | maybe |
| Typed literals (`3u8`) | Rust, C++ | absent | r | no: annotate instead |

## Generics and abstraction

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Generic functions | Rust, Haskell, Java | complete | r | have |
| Generic structs and enums | Rust, Haskell | complete | r | have |
| Generics specialised per type | Rust, C++, Zig | partial | r: functions with bounds, ADR-0245; the others share one body | want: speed of containers |
| Generics with one shared body | Java, OCaml | complete | d: ADR-0130 | have: small binaries |
| Explicit type arguments at a call | Rust, C++ | absent | r: `id[i64](3)` is "unbound variable" | maybe: artex-9nk0 for dimensions |
| Default type parameters | C++, Rust | absent | d: types.md | no |
| Variadic generics | C++, Swift | absent | d: types.md | no |
| Value parameters in types | C++, Rust, Mojo | partial | r: dimensions | have |
| Interfaces / traits / type classes | Haskell, Rust, Go | complete | r; ADR-0245, `std::generic` | have |
| Bounds on type parameters | Rust, Swift | complete | r; ADR-0245 | have |
| Several bounds on one parameter | Rust, Haskell | complete | r; ADR-0245 | have |
| Instance for an applied type (`S[List[i64]]`) | Haskell, Rust | partial | r: `instance[T: S] S[List[T]]` for all lists; one kind of list only is refused (ADR-0245) | have |
| Conditional instance (`Show[List[T]]` if `Show[T]`) | Haskell, Rust | complete | r; ADR-0245 | have |
| One instance per type | Haskell, Rust | complete | r: a second one is refused; ADR-0245 | have |
| Interface that requires another | Haskell, Rust | complete | r; ADR-0245 | have |
| Default method bodies | Haskell, Rust, C# | complete | r; ADR-0245 | have |
| Associated types | Rust, Swift, Haskell | absent | d: ADR-0134 | maybe: for iterators |
| Associated constants | Rust, Swift | absent | d: ADR-0134 | maybe |
| Interfaces with several type parameters | Haskell, Rust | absent | d: ADR-0134 | maybe |
| Functional dependencies | Haskell | absent | d: ADR-0134 | no |
| Dynamic dispatch through an interface value | Rust `dyn`, Go, Java | partial | r: a function with a bound takes a `Dyn`, and the value chooses the instance, with a warning (ADR-0251); a structure is not a type | maybe: interface values |
| Structural interfaces (no declaration) | Go, TypeScript | absent | d: instances are declared | no |
| Laws attached to interfaces | Lean, comments in Haskell | partial | d: ADR-0072, 0131 | have: unusual; finish interfaces first |
| Deriving instances | Haskell, Rust, Scala | planned | d: artex-xdzf | want: with macros |
| Deriving through a newtype | Haskell | absent | d | no |
| Higher-kinded types | Haskell, Scala | broken | r: `F[i64]` with `F` a parameter is accepted; no meaning is documented | no: until a library needs them |
| Higher-rank types | Haskell, OCaml records | broken | r: `g: [T](T) -> T` is accepted; no meaning is documented | no: refuse the syntax |
| Type families / type-level functions | Haskell, Scala | absent | d | no |
| Kind polymorphism | Haskell, Scala | absent | d | no |
| Implicit parameters / givens | Scala, Haskell | absent | d | no: handlers cover it |
| Extension methods | C#, Kotlin, Swift | complete | r: any function whose first parameter fits | have |
| Multiple dispatch | Julia, CLOS | absent | d: dispatch on one receiver | no |
| Classes with inheritance | C++, Java, Python | absent | r | no |
| Abstract classes, mixins | Scala, Python, Racket | absent | d | no |
| Prototypes | JavaScript, Lua | absent | d | no |
| Constructors with code | C++, C# | absent | d | no: write a function |
| Properties (get / set) | C#, Kotlin, Swift | absent | d | no |
| Properties: delegates and observers | Kotlin, Swift | absent | d | no |
| Static members | C++, Java | absent | d | no: modules |
| Sealed hierarchies | Kotlin, Scala, C# 15 | complete | r: enums | have |
| Module functors / units | OCaml, Racket | absent | d: modules.md | no |
| First-class modules | OCaml | absent | d | no |
| Specialisation of an instance | C++, Rust nightly | absent | d | no |

## Functions

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Named functions | all | complete | r | have |
| Local named functions | Rust, OCaml, C# | absent | r: `fn` in a body gives "unbound fn" | want: small; lambdas cover part |
| Anonymous functions | all | complete | r | have |
| Result type written on a lambda | C#, Rust | absent | r | want: small |
| Closures by value | OCaml, Swift | complete | r | have |
| Closures over mutable variables | JavaScript, Python, Rust | refused | r: AX0021, ADR-0116 | no |
| Recursion of a local lambda | OCaml `let rec` | complete | r; ADR-0049 | have |
| Mutual recursion | all | complete | r | have |
| Tail calls to itself in constant stack | Scheme, Erlang | complete | d: functions.md | have |
| Tail calls between functions | Scheme, Erlang | partial | r: 3 million deep natively, full stack on the interpreter | maybe |
| Default arguments | Python, C++, Kotlin | partial | r: cannot use another parameter or a call; ADR-0196 | maybe |
| Named arguments | Python, Swift, Kotlin | complete | r | have |
| Default values in lambdas | C# | refused | r: AX0002 says so | no |
| Variadic functions | C, Python, C# | absent | r | no: lists cover it |
| Spread of a list into arguments | Python, JavaScript | absent | r | no |
| Partial application by leaving arguments out | Haskell, OCaml | refused | r: AX0005 arity | no: lambdas |
| Placeholder lambda (`_ + 1`) | Scala | absent | r | no: `_` is for the pipe |
| Pipe operator | F#, Elixir | complete | r; ADR-0118 | have |
| Function composition operator | Haskell, F# | absent | d: operators in lexical.md | no |
| Trailing lambda syntax | Kotlin, Swift, Koka | absent | r | no |
| Methods with dot syntax | all object languages | partial | r: private functions reachable, artex-bru6 | have: fix visibility |
| Dot call on any `Dyn` value | Python, Ruby | refused | r: AX0025, ADR-0134 | no |
| Operator overloading | C++, Rust, Haskell | partial | r: `+` and `==` | maybe: arithmetic on tensors |
| User-defined infix words | Haskell, Kotlin | complete | r: `notation pow = ipow` | maybe: keep, do not extend |
| New operator symbols and precedence | Haskell, Swift, Scala | absent | d: lexical.md | no |
| Overloading by argument type | C++, Java, Swift | refused | r: AX0009 | no |
| Multiple results | Go, Lua, Racket | complete | r: tuples | have |
| Pattern in a parameter | Haskell, Rust, Python 2 | broken | r: `fn f((a, b): ..)` is accepted and then expects 3 arguments | want: refuse or support |
| Pattern in a lambda parameter | Rust, Kotlin | absent | r | want: small, common with pairs |
| Pure function marker | D, Lean, Koka | complete | r; ADR-0161 | have |
| Inline hint | C++, Rust, Kotlin | absent | r: no attributes | no |
| Inlining as a guarantee | Zig, Scala | absent | d | no |
| Lazy parameters | Scala, Haskell, Nim | absent | d | no: pass a lambda |
| Memoised function | Python, Mathematica | partial | d: ADR-0205, chosen by the compiler | have |
| Coroutine functions | Lua, C++, Python | planned | d: artex-ma74.5 | want: through stored resumptions |
| Function equality | none useful | refused | r: named death, ADR-0151 | no |
| Contracts in the signature | Eiffel, C++26, Ada | complete | r; verification.md | have |
| Reading the function's own name or place | C++, C#, Zig `@src` | absent | d | maybe: for loggers and test helpers |

## Control flow

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| `if` as an expression | Rust, Kotlin, Haskell | complete | r | have |
| Ternary operator | C | absent | r | no |
| `else if` chain | all | complete | r | have |
| Statement `if` without `else` | all imperative | complete | r | have |
| `match` / `switch` as an expression | ML, Rust, C# | complete | r | have |
| Fall-through between cases | C | absent | d | no |
| `while` | all | complete | r | have |
| `while let` | Rust, Swift | complete | r: works, not in control.md | have: document it |
| `do .. while` | C, Kotlin | absent | r | no |
| Endless loop with a value | Rust `loop` | absent | r | no: `while true` and `return` |
| `for` over ranges | all | complete | r | have |
| `for` over lists | all | complete | r | have |
| `for` over dicts, text, sets | Python, Go | absent | r: refused | want: artex-ma74.9 |
| User-defined iteration | Python, Rust, Swift | absent | d: control.md | want: artex-ma74.9 |
| Step in a range | Python, Kotlin | absent | r | maybe |
| Ranges as values | Rust, Python, Ruby | refused | r: AX0020 | maybe: with iterators |
| `break`, `continue` | all | complete | r | have |
| Labelled `break` | Rust, Java, C# 15 | absent | r | no: `return` covers it |
| `break` with a value | Rust, Zig | refused | d: AX0019 | no |
| `else` on a loop | Python, Zig | absent | d | no |
| Early `return` | all imperative | complete | r; ADR-0200 | have |
| `goto` | C | absent | d: lexical.md | no |
| Computed or labelled `switch` for interpreters | C extension, Zig | absent | d | maybe: compiler could find it, artex-teu9 |
| Blocks as expressions | Rust, ML | complete | r | have |
| Loops as expressions | Scala, Kotlin no | refused | r: AX0019 | no |
| List comprehension | Python, Haskell | complete | r; ADR-0228 | have |
| Dict and set comprehension | Python | absent | r | maybe: small |
| Generator expression (lazy) | Python | absent | d | no: until iterators |
| Parallel comprehension (zip) | Haskell | absent | d | no: use `zip` |
| Cleanup at scope end (`defer`) | Go, Zig, Swift | planned | d: artex-e6fb.3 | want |
| Cleanup only on failure (`errdefer`) | Zig | absent | d | maybe: with `defer` |
| Resource block (`with open(..)`) | Python, C#, Java | planned | d: artex-msvc.68 | want: through a handler |
| Destructors | C++, Rust, Swift | planned | d: artex-820.4, Owned mode | maybe |
| Pull generators (`yield`) | Python, C#, Kotlin | planned | d: artex-ma74.5 | want |
| Push generators | Ruby blocks, Koka | complete | r: a `yield`-like operation and a handler | have |
| Full continuations | Scheme | absent | d: ADR-0087 | no |
| Delimited continuations | Racket, Koka, OCaml 5 | partial | r: by replay, native (ADR-0252); a continuation cannot be stored, ADR-0087 | want: stored ones |
| Exceptions as control flow | Python, OCaml | complete | r: Failure operations | have |
| Guard statement (`guard let .. else`) | Swift, Rust `let else` | absent | d: bindings.md | want: small, flat code for people and agents |
| Chained conditions with `let` | Rust, Swift | absent | r: the bound name is unknown after `&&` | maybe |
| Unreachable marker | Rust, Zig, Racket | partial | d: `panic` | maybe: a proved form would remove checks |
| Tail-call annotation | Scala, Kotlin, OCaml | absent | d | maybe: a check that a call is a tail call is cheap |
| Repeat-until with retry policies | libraries | absent | d: stdlib.md | no: library |
| Statement separators by newline | Python, Go, Kotlin | complete | r | have |
| Uninitialised variables | C, Zig | absent | r | no |

## Patterns

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Literal patterns | all | complete | r | have |
| Negative literals | Rust, Haskell | absent | r: parse error with a misleading message | want: artex-ma74.2 |
| Range patterns | Rust, Swift, C# | absent | r: AX0020 | want: artex-ma74.2 |
| Constants as patterns | Rust, Scala | complete | d: bindings.md | have |
| Wildcard | all | complete | r | have |
| Binding | all | complete | r | have |
| Name for the whole match (`n @ p`) | Haskell, Rust, OCaml `as` | absent | r | want: small |
| Constructor patterns, nested | ML family, Rust | complete | r | have |
| Struct patterns with rest | Rust, C# | complete | r | have |
| Tuple patterns | all | complete | r | have |
| List patterns (`[a, b, ..rest]`) | Haskell, Python, C# | absent | r | want: common in agent code; needs exhaustiveness |
| Dict patterns | Python, Elixir, Erlang | absent | r | no: `get_opt` |
| Text prefix patterns | Erlang, Elixir | absent | d: data.md | no |
| Binary patterns | Erlang, Elixir | absent | d | maybe: see bit patterns |
| Or-patterns | OCaml, Rust, Python | complete | r | have |
| And / not patterns | C#, F# | absent | d | no: guards |
| Guards | Haskell, Rust, Erlang | complete | r | have |
| Type patterns on `Dyn` | C#, Scala, Kotlin | absent | r: literals only | want: with the type test |
| View patterns / active patterns | Haskell, F#, Racket | absent | d | no |
| Pattern synonyms | Haskell, Scala extractors | absent | d | no |
| Same name twice means equal | Erlang, Prolog, Racket | broken | r: accepted in an enum or tuple pattern, and the last value wins; refused in a struct pattern (AX0015) | no: refuse it |
| Pinned variables | Elixir | absent | d | no: guards |
| Patterns in `let` | all | complete | r: tuples and structs | have |
| Patterns in `for` | Rust, Python | complete | r; ADR-0228 | have |
| Discard in `let _` | Rust, C# | complete | r | have |
| Exhaustiveness of variants | ML family, Rust | complete | r | have |
| Exhaustiveness of nested and literal cases | Rust, OCaml, Haskell | absent | r | want: artex-ma74.2 |
| Unreachable arm warning | OCaml, Rust | absent | r: an arm after `_` is accepted | want: falls out of the same algorithm |
| Unknown name in a pattern refused | few | complete | r: AX0003 with a suggestion; ADR-0229 | have |
| Regular expression patterns | Perl, Raku, Ruby | absent | d | no |
| Unification | Prolog, miniKanren | absent | d | no |

## Errors

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Error values | Go, Rust, Zig | complete | r | have |
| Error propagation operator | Rust, Zig, Swift | partial | r: performs an operation, drops the `Err` value; artex-v8dk | want: keep the value |
| Exceptions | Java, Python, C++ | absent | d: effects.md | no: Failure operations |
| Checked exceptions | Java, Scala `CanThrow` | complete | r: effect rows | have |
| Inferred error sets | Zig | partial | d: ADR-0089, rows are inferred, declaration is optional | have |
| Panic that ends the program | Rust, Go, Zig | complete | r | have |
| Catching a panic | Rust, Go | refused | d: effects.md | no: isolate in a process |
| Supervision and restart | Erlang | partial | d: `std::proc` waits and kills | maybe: library after concurrency |
| Error with position and values | few | complete | r | have |
| Backtrace | Python, Java, Rust | absent | r: deaths show one position | want: very useful for agents |
| Error return trace | Zig | absent | d | maybe |
| Wrapping an error with context | Go, Rust anyhow | absent | d: stdlib.md | maybe: library |
| Restarts chosen by the caller | Common Lisp | partial | d: resumable operations, artex-cgr | have: a real strength; needs an example |
| Machine-readable errors | Rust, Elm no | complete | d: `--json`, `AX_DEATH_JSON` | have |
| Stable error codes with explanations | Rust, Scala 3 | complete | d: `ax explain` | have |
| Assertions | all | complete | r: shows both sides | have |
| Debug-only assertions | C, Rust, Zig | absent | d | maybe: artex-no1t |
| Named out-of-memory stop | Zig returns it | partial | d: artex-msvc.66 | want |
| Named stack overflow | few | complete | r | have |
| Exit status | all | complete | r | have |
| Warnings class | all | absent | d: artex-msvc.71 | want: unused names, imports |

## Effects

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Effect rows in types | Koka, Unison | complete | r | have |
| Rows that are optional | few | complete | r; ADR-0089 | have |
| Effect polymorphism | Koka | complete | r; ADR-0090 | have |
| Handlers | Koka, OCaml 5, Unison | complete | r | have |
| Handlers with parameters | Koka | complete | r; ADR-0216 | have |
| Generic handlers | Koka | absent | r: a type parameter in a handler is unknown | maybe |
| Generic effects | Koka, Unison | broken | r: `effect Fail[T]` is accepted; types of the payload unclear | want: define it |
| Several operations per effect | Koka | complete | r | have |
| One handler for several effects | Eff, OCaml | broken | r: `for E, F` is accepted without a message, even if `F` does not exist | want: refuse |
| Return clause of a handler | Koka, Eff | broken | r: `return(x) => x + 1` is accepted and ignored, the block gives 1 | want: refuse now; support is useful for state |
| Missing clause refused | Koka | absent | r: accepted, dies later, artex-msvc.54 | want |
| Undeclared effect in `handle` refused | Koka | broken | r: `handle Nope(e)` is accepted | want |
| Undeclared operation in a row refused | Koka | broken | r: `performs nosuch` is accepted | want |
| Resume once, compiled away | Koka tail operations | complete | d: ADR-0079 | have |
| Resume many times | Koka, Eff | partial | r; repeats effects in some nestings, artex-hv0e | have |
| Stored resumptions | OCaml 5, Koka | planned | d: ADR-0087, artex-ma74.5 | want |
| Named handler instances | Koka, Effekt | complete | r | have |
| Escape check of a handler instance | Effekt, Scala capture checking | complete | r: AX0025 | have |
| Masking an effect | Koka | absent | d | maybe: rare |
| Override that calls the outer handler | Koka | complete | r | have |
| Multiplicity bounds on operations | none known in practice | complete | r; ADR-0126 | have |
| Finally / initially in handlers | Koka | absent | d | want: with `defer` |
| Local state without effect in the type | Koka, Haskell ST | partial | d: `var` and purity rules | have |
| Allocation as a checked effect | few | complete | r: `performs !Alloc` | have |
| Ambient input and output as an effect | Haskell, Koka | partial | d: ADR-0011; `print` cannot be handled, use `std::host` | maybe |
| Monads and `do` notation | Haskell, Lean | absent | d | no: handlers |
| Applicative / arrow notation | Haskell | absent | d | no |
| Algebraic laws for effects | research | absent | d | no |
| Dynamic variables | Common Lisp, Racket, Clojure | partial | d: a handler; artex-1yc | maybe: sugar only |
| Dependency injection | Java, C# | complete | r: handlers | have |
| Test doubles | Python mock | complete | d: `std::host` fakes, ADR-0191 | have |
| Reactive values / signals | JavaScript libraries, Elm once | absent | d | no: library |
| Transactional memory | Haskell, Clojure, C++ draft | absent | d | no |
| Probabilistic choice | Stan, Pyro, Gen | partial | r: multi-shot choice by hand | maybe: library |
| Backtracking search | Prolog, Icon | partial | r: multi-shot handlers | maybe: library, artex-rxx6 item 4 |

## Concurrency and parallelism

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Threads with shared memory | C++, Java, Rust | absent | d: ADR-0143 (assess only) | no: before the collector allows it |
| Processes | Unix, Python | partial | d: `std::proc` | have |
| Message channels | Go, Erlang, Rust | planned | d: ADR-0143 | want |
| Choice between channels (`select`) | Go, Erlang `receive` | absent | d: ADR-0143 "filed, not built" | want: with channels |
| Actors with mailbox | Erlang, Akka, Swift | planned | d: ADR-0143 as a library | maybe |
| Links and monitors | Erlang | absent | d | maybe |
| Distribution over machines | Erlang | absent | d: ADR-0143 | no |
| `async` / `await` keywords | C#, JavaScript, Rust, Swift | absent | r | no: handlers |
| Futures / promises | JavaScript, Scala | absent | d | maybe: as task handles |
| Green threads | Go, Java 21, Erlang | partial | d: tasks run to completion (nursery example) | want: real interleaving |
| Structured concurrency | Trio, Swift, Kotlin | partial | d: ADR-0143, artex-dk2.6 | want |
| Cancellation | Trio, Kotlin, Go context | planned | d: artex-zm9.4 | want: decide first |
| Deadlines and timeouts | Trio, Go | partial | d: `proc_wait_timeout` only | want |
| Async iteration | C#, Python, Rust | absent | d | maybe: follows from the above |
| Event loop / poll | libuv, asyncio | partial | d: `poll_ready` | maybe |
| Mutex, semaphore, barrier | all | absent | d | no: without shared memory |
| Atomics | C++, Rust, Zig | absent | d | no: as above |
| Memory model | C++, Java, OCaml | absent | d | no: as above |
| Thread-local storage | C, Rust, Racket | absent | d | no |
| Data-race freedom by types | Rust, Swift 6, OCaml Oxcaml | absent | d | maybe: ownership could give it |
| Parallel map over pure code | Haskell, Julia, Futhark | planned | d: artex-ma74.6 | want |
| Parallel loops | OpenMP, Mojo, Chapel | absent | d: artex-zm9.5 | maybe: through par_map |
| Reductions with a proved law | research | planned | d: artex-p2eh.2 | want: unusual |
| Vector types (SIMD) | Zig, Mojo, C++26 | absent | d: ADR-0213 leaves it to LLVM | maybe |
| Automatic vectorisation | C, Fortran | partial | d: only through LLVM | have |
| GPU kernels | Mojo, Julia, CUDA | planned | d: artex-q54 | want: later |
| Futures on demand (speculation) | Racket futures, Multilisp | absent | d | no |
| Deterministic simulation of schedules | few | absent | d; `std::mc` explores models | want: strong fit: a handler as scheduler |
| Race detector | Go, C++ TSan, OCaml | absent | d | no |
| Coroutines without stack | C++, Rust | absent | d | no: an implementation choice |

## Memory

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Tracing collector | Go, Java, OCaml | complete | r: `AX_MEMORY=collected` | have |
| Reference counting | Swift, Python, Koka | absent | d: ADR-0153 | no: as a mode of its own |
| Ownership and moves | Rust, Mojo | partial | d: ADR-0168; full mode planned | want |
| Borrowed references | Rust, Mojo, Swift | partial | r: exclusive list parameters checked | want |
| Lifetime annotations | Rust | absent | d | no: keep borrows local |
| Regions / arenas | Cyclone, Zig, MLKit | partial | r; no effect on memory in the default build, artex-x42m | have |
| Manual free | C, Zig | partial | d: raw memory; values planned, artex-e6fb.1 | want |
| Allocators as values | Zig, Odin, C++ pmr | planned | d: ADR-0241, artex-e6fb.2 | want |
| Early release with a collector on | C# Dispose, Python `del` | planned | d: ADR-0241 | want |
| Never free (batch) | some compilers | complete | r: the default | have |
| Checking allocator | Zig, Valgrind | complete | d: `manual-debug` | have |
| Stress mode for the collector | OCaml, SBCL | complete | d: ADR-0192 | have |
| Weak references | Java, Python, Racket | absent | d | maybe: caches; artex-rxx6 item 7 is better |
| Finalizers | Java, Racket wills | absent | d | no |
| Stack allocation of values | C, Rust, Go escape analysis | partial | d: ADR-0169 | have |
| Unboxed values in structs and lists | C, Rust, OCaml Oxcaml | planned | d: artex-lj0z | want |
| Slices / views | Rust, Go, Zig | partial | d: text cuts, ADR-0242 | want: for lists and tensors |
| Copy on write | Swift, R | absent | d | no: in-place rules are explicit |
| Reuse in place when unique | Koka, Lean, Roc | absent | d | maybe: after ownership |
| Value semantics of collections | Swift, Mojo | absent | r: names share one list | no: documented choice; artex-msvc.74 |
| Persistent collections | Clojure, Scala, Racket | absent | d | maybe: library |
| Raw loads and stores | C, Zig | complete | d: builtins | have |
| Volatile, memory-mapped registers | C, Zig | absent | d | no: until embedded |
| Address of a variable | C, Zig | absent | r | no |
| Swizzling to structure of arrays | Jai, Zig MultiArrayList | planned | d: artex-lj0z, artex-p2eh.5 | want |
| Several collectors to choose from | Java | absent | d | no |
| Large pages | Java, systems | complete | d: ADR-0231 | have |

## Modules, packages, visibility

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| File is a module | Python, Zig, Rust | complete | r | have |
| Nested modules in a file | Rust, OCaml | absent | d: modules.md | no |
| Selective import | Python, Haskell, Rust | complete | r | have |
| Import with alias | Python, Haskell | complete | r | have |
| Renaming one imported name | Rust, Python, Scala | absent | d: modules.md | want: small |
| Import of everything (`*`) | Python, Java, Rust | refused | r | no |
| Re-export | Rust, Haskell, Scala | refused | r: `pub use` is refused | want |
| Missing module refused | all | complete | r | have |
| Circular imports | Python, Java | complete | r: accepted and run on the interpreter | maybe |
| Imports inside a function | Python, Zig, Scala | absent | d | no |
| Conditional imports | Python, C | absent | d | no |
| Private by default | Rust, OCaml signatures | partial | r: method syntax goes past it, artex-bru6 | want |
| Levels of visibility (package, friend) | Rust, C#, Swift | absent | d | maybe: when packages exist |
| Abstract types (hidden representation) | OCaml, Haskell | unknown | u: fields of a private struct returned by a public function are readable (r) | want: small |
| Interface files | OCaml, C++, Ada | absent | d | no: `ax doc` can print one |
| Prelude | Haskell, Rust | partial | d: builtins only | maybe |
| Mixed unit without rules (flat dialect) | C | complete | r | maybe: remove when tests are moved, artex-ilt3 |
| Coherent instances across modules | Rust, Haskell | complete | r: one instance per program, declared in any module; ADR-0245 | have |
| Local-path dependencies | Cargo, Go | planned | d: artex-ma74.8 | want |
| Versioned dependencies | Cargo, Go, npm | planned | d: ADR-0061 | want: minimal selection |
| Lock file | Cargo, npm | planned | d: ADR-0061 | want: hashes; with minimal selection it is mainly a checksum |
| Registry | Cargo, npm, Hex | planned | d: ADR-0061 | maybe: late |
| Content-addressed code | Unison, Nix | partial | d: hashes in receipts and packages planned | maybe: artex-2go |
| Permissions per dependency | Deno, research | planned | d: artex-dk2.3 | want: fits effects; valuable with agents |
| Workspaces with several packages | Cargo, Go | absent | d | maybe |
| Features / optional parts of a package | Cargo | absent | d | no: known source of trouble |
| Semantic version check from types | Elm | absent | d | maybe: cheap once signatures are data |
| Deprecation marks | Rust, Kotlin, Zig | absent | r: no attributes | want: small with doc comments |
| Stability / edition marks | Rust, C# | absent | d | maybe |

## Metaprogramming and reflection

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Textual preprocessor | C | absent | r | no |
| Template macros | Rust, Racket | complete | r: ADR-0244, `docs/reference/macros.md` | have |
| Hygiene | Racket, Rust partly | complete | r: both ways, ADR-0244 | have |
| Macros written as functions on syntax | Racket, Elixir, Rust | planned | d: ADR-0042, artex-xdzf | want |
| Quotation with holes | Lisp, Scala 3 | planned | d: artex-xdzf | want |
| Reader macros / new syntax | Racket, Common Lisp | absent | d | no: artex-xdzf says why |
| String-based literals with a tag (`sql"..."`) | Scala, JavaScript, Elixir | planned | d: artex-xdzf item 6 | maybe |
| Constant evaluation | C++, Rust, Zig | partial | r: `pure fn` calls with a scalar or text result, ADR-0244; no lists or structs | want: lists need one that cannot change |
| Compile-time parameters | Zig, Mojo | partial | r: dimensions | maybe |
| Compile-time error raised by user code | Zig, C++, Scala | absent | d | maybe: with constant evaluation |
| Static assertion | C++, Zig | absent | r | want: small with constant evaluation; `ax verify` covers part |
| Conditional compilation | Rust, C, Zig | absent | r | maybe: per target, as a constant condition |
| Embedding a file | Zig, C23, Rust | absent | d | maybe: recorded input |
| Type information at compile time | Zig, C++26, Mojo | planned | d: artex-xdzf item 3 | want: for derive |
| Reflection at run time | Java, C#, Go | partial | d: field by name on `Dyn` | no: more than that |
| `eval` of source text | Lisp, Python, JavaScript | absent | d: stdlib.md | no |
| Staged computation at run time | MetaOCaml, Scala 3, Terra | absent | d | no |
| Code generation outside the compiler | Go generate, C# | absent | d | no |
| Attributes / annotations | Java, Rust, Python decorators | absent | r | maybe: doc comments and derive first |
| Decorators that wrap functions | Python | absent | d | no: call the wrapper |
| Changing code while it runs | Erlang, Lisp, Smalltalk | absent | d | no |
| Monkey patching | Ruby, Python | absent | d | no |
| Compiler plugins | Scala, GHC, Kotlin | absent | d: ADR-0065 proposed | no: rewrite rules with proofs instead |
| User rewrite rules | GHC, egg | planned | d: artex-xdzf item 4 | maybe: only proved |
| User lints | Clippy, ESLint | planned | d: artex-0tb.9, artex-xdzf item 5 | maybe |
| Syntax tree as a library | Python, C# Roslyn, Lean | partial | d: compiler modules are Artex, no stable interface | maybe |
| Show macro expansion | Rust, Racket, Lisp | complete | r: `ax expand` | have |
| Homoiconic syntax | Lisp, Julia partly | absent | d | no |
| Type providers | F# | absent | d | no: input and output during a check |

## Numbers

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Overflow stops the program | Swift, Zig safe, Rust debug | complete | r; ADR-0154 | have |
| Wrapping operations | Rust, Swift, Zig | complete | d: `wrapping_*`; none for narrow types | want: for the 64-bit word |
| Saturating operations | Zig, Rust | absent | d | maybe: function |
| Checked operations giving an Option | Rust, Zig | absent | d | want: small in std |
| Overflow proved absent | SPARK, Rust Kani | partial | d: `ax verify` uses unbounded integers | want: artex-no1t |
| Bit operations | all | complete | ADR-0254 | have |
| Counting bits, rotate, byte swap | Rust, Zig, C++20 | partial | `std::bits`; no byte swap | want: small in std |
| Unsigned integers | C, Rust | partial | r: checked ranges up to 32 bits | want: 64-bit word |
| Arbitrary width integers (`u7`) | Zig, LLVM | absent | d | no |
| Big integers | Python, Haskell, Racket | planned | d: artex-v4dh.1 | maybe: library in Artex |
| Rational numbers | Julia, Racket, Haskell | planned | d: artex-dxw | maybe: library |
| Decimal numbers | C#, Python | absent | d | maybe: library; ledger uses integer cents |
| Complex numbers | Julia, C, Python | partial | d: inside `std::quantum` | maybe: std struct |
| Fixed-point numbers | Ada, DSP | absent | d | no |
| Half and brain floats (f16, bf16) | Mojo, C++23 | absent | d | want: for tensors, artex-ma74.4 |
| Hexadecimal, binary literals | all | complete | r | have |
| Octal literals | C, Python | absent | r | no |
| Hexadecimal float literals | C, Haskell, Zig | absent | d | no |
| Digit separators | Rust, Java | complete | d: lexical.md | have |
| Exponent literals | all | complete | r | have |
| Implicit integer to float in arithmetic | C, Python | complete | r: `1 + 2.5` | maybe: lenient, but documented |
| Implicit integer to float in calls | C, Kotlin no | refused | r: AX0005 | no |
| Euclidean or floor division | Python, Zig, Rust | absent | d: truncates only | want: small in std |
| Integer power | Python, Julia | absent | d: `pow` gives a float | want: small in std |
| Rounding modes | C, Zig | absent | d | no |
| Fused multiply-add | C, Zig, Rust | absent | d | maybe |
| Total order of floats | Rust, IEEE | absent | d | want: needed by `Ord`, artex-ma74.1 |
| Not-a-number propagation | IEEE | complete | r | have |
| Fast-math switch | C, Julia | refused | d: ADR-0213, no fast-math flag | no |
| Shortest float printing | Python, Rust, Swift | complete | r; ADR-0227 | have |
| Fixed decimals printing | all | complete | d: `fmt_fixed` | have |
| Interval arithmetic | Julia | partial | d: error bounds for laws, ADR-0131 | maybe |
| Error bound carried in the type | research | partial | d: `defect`, ADR-0074 | have: unusual |
| Random numbers with seed | all | complete | d: `std::rand` | have |
| Cryptographic random numbers | Go, Rust | absent | d | maybe: library with a file or call |
| Bounded integer types proved by range | Ada, SPARK | complete | r: `where` and narrow types | have |

## Text

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Text as bytes with UTF-8 by convention | Go, Rust partly | complete | r | have |
| Guaranteed valid text | Rust, Swift | absent | r: cuts may break characters | maybe: separate type or checked functions |
| Code point iteration | Rust, Go, Python | absent | r: `chars` gives bytes | want: artex-msvc.36 |
| Grapheme iteration | Swift, Elixir, Racket | absent | d | maybe: library with tables; size |
| Unicode case mapping and normal forms | Swift, Python | absent | r: ASCII only | maybe: library |
| Unicode escapes in literals | all | absent | r: named error | want: small |
| Byte escapes | C, Rust | complete | d: lexical.md | have |
| Raw text literals | Rust, C#, Python | absent | r | want: small; paths, regular expressions |
| Text over several lines | Python, Java, C# | partial | r: a plain literal may contain newlines | maybe: indentation rule |
| Interpolation | Kotlin, Swift, C# | complete | r | have |
| Format codes in interpolation | Python, C#, Rust | absent | r | want: small, or functions |
| Custom rendering of a type | Rust `Display`, Python | complete | r: `Show` in `std::generic`; `print` and `${..}` do not use it | have |
| Byte buffer type separate from text | Python, Rust, Erlang | absent | d: `std::sb` only | want: needed for binary data |
| Text builder | Java, C# | complete | d: `std::sb` | have |
| Regular expressions | Perl, Python | planned | d: artex-msvc.34 | want: library, linear time |
| Parser combinators | Haskell | absent | d | maybe: library or example |
| Grammars as part of the language | Raku, OCaml yacc | absent | d | no |
| Locale support | Java, C++ | absent | d | no |
| Text encodings besides UTF-8 | Python, Java | absent | d | no: library |
| Interned text | Java, Lisp | unknown | u | maybe |
| Text comparison by bytes | Go, Rust | complete | r | have |
| Unicode identifiers | Rust, Julia, Python | absent | r: refused with a broken character in the message | no: but fix the message |

## Collections

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Growable list | all | complete | r | have |
| Dict with text keys | all | complete | r | have |
| Dict literal | Python, Swift | complete | r | have |
| Computed keys in a literal | JavaScript, Python | absent | r | maybe |
| Dict with any key | Python, Rust | complete | r: `std::hashdict`; no literal, no `d[k]` | want: one dict type |
| `Dict[K, V]` with other keys refused | Rust | complete | r | have |
| Insertion order kept | Python, JavaScript | absent | d: keys are sorted | maybe |
| Sorted map | C++, Rust, Java | absent | d | maybe: library |
| Set | Python, Rust | partial | d: text only, or `std::hashset` | want: with one dict type |
| Set literal | Python | absent | r | no |
| Queue on both ends | Rust, C++, Python | absent | d | want: small in std |
| Heap / priority queue | Python, Rust | absent | d | want: small in std |
| Linked list | Lisp, Haskell | complete | r: enum | have |
| Bit set | Rust crates, Java | absent | d | maybe: after bit operations |
| Matrix as nested list | all | complete | r | have |
| Index and slice | Python, Go, Rust | complete | r | have |
| Negative index | Python, Ruby | refused | r: ADR-0128 | no |
| Slice with step | Python, Julia | absent | r | no |
| Assignment to an element (`xs[i] := v`) | all imperative | absent | r | want: artex-msvc.74; agents write it first |
| Assignment to a field | all imperative | absent | r | maybe: artex-msvc.74 |
| Joining lists with `+` | Python, Haskell `++` | complete | r: works, I found no documentation | have: document it |
| Spread in a list literal | JavaScript, C# | absent | r | maybe |
| Map, filter, fold | all functional | complete | r: typed in `std::generic`, over `Dyn` in `std::list` | have |
| Sort by comparison or key | all | complete | r | have |
| Generic sort of any type | Haskell, Rust | complete | r: `sort` in `std::generic`, for any type with `Ord` | have |
| Lazy sequences | Haskell, Clojure, C# LINQ | absent | d | maybe: iterators |
| Fusion of list pipelines | Haskell, Rust iterators | complete | d: ADR-0199 | have |
| Transducers | Clojure | absent | d | no: fusion covers it |
| Lenses / optics | Haskell | absent | d | no |
| Destructive update tracked by types | Rust, Clean | partial | d: `mut` parameters | have |
| Array programming on lists | APL, J | absent | d | no |
| Views of a dict (keys, values, items) | Python | partial | d: `keys`, `to_list` | have |
| Default for a missing key | Python, Ruby | complete | r: `get_or` | have |
| Printing a dict's content | all | absent | r: `{2 keys}`, artex-msvc.90 | want: small |
| Immutable collections | Clojure, Kotlin views | absent | d | maybe: read-only parameters cover part |
| Collection size limits / fixed capacity | Zig, embedded | planned | d: fixed allocator | maybe |

## Arrays, tensors, autodiff, GPU

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Dense arrays of numbers | Fortran, Julia, NumPy | partial | r: f32 | want |
| Rank up to 3 | all | partial | d: Vec, Mat, T3 | maybe: general rank |
| Element types beyond f32 | Julia, Mojo | absent | d: artex-ma74.4 | want |
| Shape errors at check time | Dex, Futhark, Hasktorch | complete | r | have: with the hole on dimension arithmetic |
| Named axes | xarray, Dex-like types | absent | d: artex-ma74.4 | want |
| Typed index sets | Dex, Ada | absent | d: artex-ma74.4 | maybe |
| Element-wise operators | NumPy, Julia, Fortran | partial | r: array with array; array times number is refused | want |
| Broadcasting | NumPy, Julia | absent | r | maybe: explicit form only |
| Broadcast syntax for any function (`f.(x)`) | Julia | absent | d: `vmap` functions | no |
| Einstein summation | NumPy, Einops | absent | d | want: small language as a library; checks shapes |
| Array comprehension with result shape | Dex, Futhark, Haskell | partial | d: tabulate helpers | maybe |
| Views, strides, transposed views | NumPy, Julia | absent | d | want: with slices |
| Sparse arrays | Julia, SciPy, TACO | absent | d | no: library |
| Matrix product by a tuned library | NumPy, Julia | complete | d: `matmul_blas` | have |
| Own blocked matrix product | BLIS, Halide | partial | d: opt-in, ADR-0213 | have |
| Schedule separate from the algorithm | Halide, Exo | absent | d | maybe: artex-p2eh |
| Fusion of element-wise trees | XLA, Futhark | complete | d: ADR-0213 | have |
| Segmented reductions | Futhark, JAX | planned | d: artex-yiu.8 | maybe |
| Scan (prefix sum) | APL, Futhark | absent | d | want: small in std |
| Rank operator, leading axis | J, BQN | absent | d | no |
| Trains / tacit code | APL, BQN, J | absent | d | no |
| Under / undo (inverse functions) | BQN, J | absent | d | no |
| Automatic differentiation, forward | Julia, JAX | partial | r: through written operations | want: artex-ma74.4 |
| Automatic differentiation, reverse | JAX, PyTorch | partial | r: same | want: artex-ma74.4 |
| `grad(f)` over ordinary code | JAX, Swift once, Dex | absent | r; ADR-0139 | want: artex-ma74.4 |
| Higher derivatives by nesting | JAX | partial | d: interpreter only (example header) | maybe |
| Custom derivative rules | JAX, Julia | complete | d: a handler clause | have |
| Checkpointing | JAX, PyTorch | planned | d: artex-rxx6 item 6 | maybe |
| Vectorising map (`vmap`) | JAX | absent | d; list function of that name exists | want: after `grad` |
| Graph capture | JAX, PyTorch | complete | r: example | have |
| Ahead-of-time tensor memory plan | XLA, TVM | planned | d: artex-rxx6 item 8 | maybe |
| Device placement | JAX, Mojo | planned | d: artex-q54.3 | want |
| GPU kernels in the same language | Mojo, Julia, Futhark | planned | d: artex-q54 | want |
| Mixed precision | PyTorch, JAX | absent | d | maybe |
| Quantised types | PyTorch | absent | d | no |
| Probabilistic programming | Stan, Pyro | absent | d | maybe: library on handlers |
| Differentiable programming with control flow | Julia, Swift once | partial | u for loops, d: handlers run ordinary control flow | maybe |
| Quantum simulation | Qiskit, Q# | partial | d: `std::quantum` | maybe: should be its own package |
| Deterministic results across machines | few | partial | d: sums keep their order | have |

## Logic and data query

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Logic variables and unification | Prolog, Mercury | absent | d | no |
| Backtracking | Prolog, Icon | partial | r: multi-shot handlers | maybe: library |
| Cut / commit | Prolog | unknown | u | no |
| Tabling / memoised recursion | XSB, SWI-Prolog | partial | d: ADR-0205, pure integer recursions | have |
| Constraint solving | Prolog CLP, MiniZinc | absent | d; the prover has linear integers | no: library |
| Rule rewriting (CHR) | SWI-Prolog | absent | d | no |
| Datalog | Souffle, Flix | absent | d | maybe: library with joins |
| Definite clause grammars | Prolog | absent | d | no |
| Query comprehensions with join and group | C# LINQ, Haskell, SQL | partial | d: comprehension; equality joins found by the compiler, ADR-0209 | have |
| Embedded SQL checked at compile time | C# LINQ, Rust sqlx | absent | d | no |
| Relations with chosen storage | SQL, Alphard-like research | planned | d: artex-p2eh.5 | maybe |
| Incremental views | Differential Dataflow, SQL | planned | d: artex-p2eh.4 | maybe: unusual |
| Window functions | SQL | partial | d: `windows` on lists | no |
| Data frames | R, pandas, Julia | absent | d | no: library |
| Missing values (three-valued logic) | SQL, R, Julia | absent | d | no: Option |
| Streams with backpressure | Reactive libraries, Elixir | absent | d | maybe: after channels |
| Triggers and events | SQL, C# | absent | d | no |
| Pattern queries on trees | XPath, tree-sitter | absent | d | maybe: for lints |

## Contracts, refinements, proofs

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Preconditions, postconditions | Eiffel, Ada, C++26 | complete | r | have |
| Run-time checking of contracts | Eiffel, Racket, Ada | planned | r: `where b != 0` is not tested when run; artex-no1t | want: opt-in |
| Blame for a broken boundary | Racket | partial | r: position of the boundary | have |
| Loop invariants | Dafny, SPARK, Why3 | complete | r | have |
| Termination measures | Dafny, Lean | complete | r: `decreases` proved with a certificate | have |
| Refinement types | Liquid Haskell, F* | partial | r: on parameters and results | have |
| Refinement on a struct field | Dafny, F* | broken | r: `x: i64 where x > 0` is accepted, then the constructor refuses every value | want: refuse now, support later |
| Named refinement types (`type Pos = ..`) | Liquid Haskell, Ada | absent | r | want: small, very readable |
| Type invariants | Dafny, Ada, Eiffel | absent | d | maybe: same as above |
| Quantifiers | Dafny, Lean | absent | d: verification.md | maybe: needed for lists |
| Facts about list contents | Dafny, Why3 | absent | d | want: the main limit of proofs today |
| Ghost code | Dafny, Verus | complete | d: `ghost`, `spec fn`, lemmas | have |
| Lemmas written by the user | Dafny, Lean | complete | d | have |
| Specification run by a proved fast function | research | complete | d: ADR-0195 | have |
| Tactics | Lean, Rocq | absent | d | no |
| Proof terms and dependent types | Lean, Agda | absent | d: export to Lean only | no |
| Axioms | Lean, Dafny | unknown | u | maybe: must show in the receipt |
| SMT solver | Dafny, F* | complete | d: own solver, Z3 optional | have |
| Checked certificates | Lean kernel, few SMT | complete | r | have: rare elsewhere |
| Counterexample shown | Dafny, Alloy | partial | r: REFUTED; values not shown in my run | want: show the input |
| Counterexample becomes a test | few | planned | d: artex-58f | want: good for agents |
| Model checking of state machines | TLA+, SPIN | complete | d: `std::mc` | have |
| Liveness and fairness | TLA+ | partial | d: no fairness, artex-s7c.6 | maybe |
| Separation logic | Viper, Iris | absent | d | no |
| Symbolic execution | KLEE, Kani | absent | d | no |
| Linear types | Haskell, Clean | partial | r: parameters only, artex-ek33 | want |
| Affine types | Rust | partial | d | want |
| Counted use | Idris 2, Granule | complete | d: `gr[n]`; ADR-0127 | have |
| Typestate | Rust pattern, research | absent | d | maybe: linear results would give it |
| Session types | research, Scala libraries | absent | d | no |
| Information flow types | research (Jif) | absent | d | no |
| Cost bounds | research, Koka no | partial | d: closed task; artex-oqn | maybe |
| Error bounds as grades | research | partial | d: ADR-0074 | have |
| Allocation-free proof | few | complete | r | have |
| Constant-time code | research (FaCT) | absent | d | no |
| Verified compiler | CompCert, CakeML | absent | d: trust pages say so | no |
| Proof of loops replaced by formulas | research | complete | d: ADR-0194 | have |
| Receipt of what was proved | few | complete | d: `--receipt` | have |
| Stale proofs reused after edits | Dafny caches | planned | d: artex-2go.4 | want |

## Security and capabilities

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Object capabilities | E, Pony, Scala capture | partial | d: ADR-0009; mode not enforced everywhere | maybe |
| Capability escape check | Scala, Effekt | complete | r | have |
| Permissions on the command line | Deno | absent | d | maybe: restricted mode instead |
| Sandbox for untrusted programs | browsers, Racket | complete | r: ran one trivial program; ADR-0176 | have |
| Granting named inputs to the sandbox | Deno, WASI | planned | d: artex-ikm | want: for agents |
| Journal of external actions | few | planned | d: artex-2he | want: for agents |
| Static refusal of dangerous builtins | few | complete | d: `check --restricted` | have |
| Unsafe blocks | Rust, C# | absent | d: artex-msvc.91 asks for a marker | want: make raw memory and FFI visible |
| Safe mode for a whole module | Haskell Safe, Scala | partial | d: `check --restricted` | maybe |
| Resource limits | Racket custodians, cgroups | complete | d: restricted run | have |
| Taint tracking | Perl | absent | d | no |
| Secrets kept out of logs | some libraries | absent | d | maybe: a type without `Show` |
| Signed packages | npm, Go sum database | planned | d: ADR-0061 | maybe |
| Supply-chain rebuild | Nix, Go | partial | d: compiler rebuilds itself bit for bit | have |
| Zero-knowledge circuits | Noir, Cairo | partial | d: compiler modules | maybe: own package, artex-msvc.77 |
| Stack protection, hardening | C compilers | unknown | u | maybe |

## Interop

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Calling C functions | all systems languages | broken | r: `call3` passes tagged words, wrong numbers; artex-msvc.91 | want: `extern fn` |
| Floats and structs in C calls | Rust, Zig | absent | d: artex-msvc.91 | want |
| C text conversion | Rust, Zig | absent | d | want: small |
| Callbacks from C | Rust, Zig, Julia | absent | d: artex-msvc.91 | maybe |
| Variadic C functions | C++, Zig | absent | d | no |
| Reading C headers | Zig, Nim, Swift | absent | d | maybe: generate from headers outside the compiler |
| Exporting functions to C (library) | Rust, Zig | absent | d | maybe: embedding in other programs |
| Embedding the language in a host | Lua, Julia | absent | d | maybe |
| Python interop | Mojo, Julia | absent | d | maybe: large audience for tensors; process and wire first |
| JavaScript interop | Kotlin, ReScript | planned | d: artex-cu2.4 | maybe |
| Java / .NET interop | Kotlin, F# | absent | d | no |
| Inline assembly | C, Rust, Zig | absent | d | no |
| Loading a library when running | Python, C | complete | r: `dlopen` | have |
| JSON | all | complete | d: `std::json` | have |
| Typed encoding and decoding | Rust serde, Swift | absent | d | want: derive, artex-xdzf |
| Binary wire format | Erlang, Protobuf | complete | d: `std::wire` | have |
| Protocol definitions | Protobuf, Thrift | absent | d | no: library |
| Command as a subprocess with captured output | Python, Julia | partial | d: `system` gives a status only | want: small in std |
| Tool protocol for agents (MCP) | Mojo docs mention agents | absent | d | maybe: small library once JSON decoding is typed |

## Testing

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Unit tests in the language | Rust, Zig, D | complete | r | have |
| Test filter, rerun failed | Rust, pytest | complete | d: `--only`, `--failed` | have |
| Tests beside the code | Rust, Zig | complete | r | have |
| Tests in documentation | Rust, Python, Zig | absent | d | want: the reference snippets show the need |
| Property tests | Haskell, Hypothesis | complete | r | have |
| Shrinking | Hypothesis | complete | r | have |
| Replay of a found case | Hypothesis | complete | r | have |
| Generators derived from types | Haskell, Rust proptest | absent | d | want: with derive |
| Fuzzing by coverage | Go, OCaml, Rust | absent | d; the compiler has its own fuzzers | maybe |
| Snapshot tests | Rust insta, Jest | planned | d: artex-ma74.11 | want |
| Expected failure / expected death | Rust `should_panic` | absent | d | want: small |
| Benchmarks | Go, Rust | planned | d: artex-ma74.11 | want |
| Coverage | Go, Python | absent | d: tooling.md | want: agents can use it |
| Mutation testing | Java, Rust tools | absent | d | maybe: easy on own syntax tree |
| Fixtures | pytest | absent | d | no: functions and handlers |
| Mocks | Python, Java | complete | d: handlers | have |
| Clock and random control | few | complete | d: `std::host` | have |
| Comparison of two tiers | research | complete | d: compiler's own fuzzers | have |
| Leak check in tests | Zig | partial | d: `manual-debug` | have |
| Parallel tests | Go, Rust | unknown | u: tests of one file share a process | maybe |
| Fault injection at each host call | few (SQLite) | planned | d: artex-p2eh.6 | want: strong with handlers |
| Tests selected by change | Bazel | planned | d: artex-2go.5 | want |

## Tooling

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Formatter | Go, Rust | partial | r: keeps spacing in a line, artex-ma74.10 | want |
| Language server: errors | all | complete | d: only the start-up message was run | have |
| Language server: hover, definition, references | all | planned | d: artex-ma74.7 | want |
| Completion, rename, actions | all | absent | d | want: after the above |
| Several errors in one run | all | absent | d: artex-ma74.7 | want: saves agent turns |
| Fixes as data | Rust, Clippy | partial | d: `help` text in JSON | want: exact edits for agents |
| Interactive session | Python, OCaml, Lisp | partial | r: forgets `let`, artex-ma74.10 | want |
| Notebook | Julia, Python | absent | d | no |
| Debugger | C, OCaml, Mojo | absent | d: tooling.md | maybe: needs line tables |
| Time-travel debugging | OCaml, rr | absent | d | maybe: record handlers would give a replay |
| Profiler | Go, Julia, OCaml | absent | d: tooling.md | want: works with line tables too |
| Memory profiler | Go, Java | partial | d: `AX_GC_STATS` | maybe |
| Line tables for outside tools (DWARF) | C, Rust, Zig | absent | r: no debug sections in the executable; ADR-0148 covers messages only | want |
| Documentation from comments | Rust, Java, Haskell | partial | r: no types, artex-msvc.84 | want |
| Search by type | Haskell Hoogle | absent | d | maybe: for agents, after typed std |
| Linter | Go vet, Clippy | planned | d: artex-0tb.9 | maybe: few, useful rules |
| Upgrade tool for language changes | Go fix, Rust edition | absent | d | maybe: macros and own tree make it easy |
| Build file in the language | Zig, Gradle | absent | d | no |
| Watch mode | JavaScript tools, Zig | absent | d | maybe |
| Editor grammar | all | partial | d: `editors/`, artex-0tb.17 | have |
| Playground on the web | Go, Rust | absent | d | maybe: needs wasm |
| Explanation of the compiler's choices | GHC reports, LLVM remarks | complete | d: `check --native`, `ax algebra` | have |
| Compiler as a library or service | C# Roslyn, Lean | partial | d: lsp only | maybe |
| Version number of the tool | all | absent | r: artex-msvc.69 | want: tiny |
| Query of the project as data | few | planned | d: `ax map`, artex-dk2.4 | want |

## Build and targets

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Native code without outside tools | Go, Zig | complete | r | have |
| Second, optimising compiler | Zig, Rust | complete | r: hello only | have |
| Fast incremental builds | Zig, Go | planned | d: artex-2go | want |
| Separate compilation | C, OCaml, Rust | absent | d: whole unit | maybe: cached functions instead |
| Whole-program optimisation | MLton, LLVM LTO | complete | d: the unit is the program | have |
| Dead code removal | all | partial | d: library reach, ADR-0233; artex-nog6 | have |
| Profile-guided optimisation | C, Go | absent | d | no |
| Just-in-time compilation | Julia, Java | partial | d: `AX_JIT=1`; ran one loop | maybe |
| Bytecode VM | Python, Lua | partial | d: artex-ctc, artex-6su | no: decide or remove |
| Cross compilation | Go, Zig | absent | d: artex-0tb.10 | want: own compiler makes it cheap |
| Linux x86-64 | all | complete | r | have |
| Linux arm64 | all | absent | d: README names two hosts | want: own arm64 code exists for macOS |
| macOS arm64 | all | partial | d: ADR-0224; experimental | have |
| Windows | all | absent | d: README | maybe |
| WebAssembly | Zig, Rust, Go | broken | r: option refused; ADR-0062 rests on removed files | maybe: small once chosen |
| Freestanding / embedded | C, Zig, Rust | absent | d | no: for now |
| Shared library output | C, Zig | absent | d | maybe: with export to C |
| Static single file | Go, Zig | absent | r: the executable is dynamically linked; artex-0tb.10 | want |
| Reproducible output | Nix, Go | complete | d: compiler fixpoint | have |
| Debug and release modes | Rust, Zig | partial | d: choice of backend | maybe |
| Size-first mode | Zig, C | absent | d; ADR-0202 | maybe |
| Build scripts that run code | Cargo, npm | absent | d | no |
| Compile time as a tracked number | few | partial | d: `bench/`, artex-foye.4 | want |

## Syntax conveniences

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Trailing commas | Rust, Go | complete | r | have |
| Nested block comments | Rust, Haskell | complete | r | have |
| Doc comments | Rust, Java | partial | d: on functions only | want: on types and fields |
| Optional semicolons | Kotlin, Go | absent | r: `;` is an error | no: newline only |
| Layout by indentation | Python, Haskell | absent | d | no |
| Shadowing | Rust, OCaml | complete | r | have |
| `var` and `let` apart | Swift, Kotlin | complete | r | have |
| Different sign for assignment | Pascal, Go partly | complete | r: `:=` | have: `if x = 5` is refused |
| Compound assignment (`+=`) | C, Python | absent | r | want: small; written by everyone |
| Increment operator | C | absent | r | no |
| Swap or parallel assignment | Python, Go | absent | r | maybe |
| Assignment as an expression | C, Python `:=` | refused | r: AX0018 | no |
| Chained comparison | Python, Julia | refused | r: ADR-0116 | no |
| Membership operator (`x in xs`) | Python, Kotlin | absent | r | maybe |
| Field name punning | Haskell, Rust, JavaScript | partial | r: in patterns | maybe: in constructors too |
| Null-conditional assignment | C# 14 | absent | d | no |
| Quoted identifiers | Kotlin, Swift, Zig | absent | r | no |
| Keyword-free method blocks | Ruby | absent | d | no |
| Numeric tuple access | Rust, Swift | complete | r | have |
| Constants at top level | all | partial | r: scalars and text | want: lists with constant evaluation |
| Global mutable variables | C, Python | absent | r | no |
| Script without `main` | Python, C# 9, Kotlin script | absent | r | maybe: good for first use |
| Shebang line | Rust, Python | absent | r: `#` is a lex error | maybe |
| Print with several values | Python, JavaScript | absent | r: one argument | no: interpolation |
| Early check of stray text | all | complete | r | have |
| Wildcard import of enum variants | Rust, Java | complete | r: variants are bare | maybe: clashes, artex-bvt6 |
| Qualified variant (`E::X`) | Rust, Scala | partial | r: works on the interpreter, though data.md says variants are only used bare; native not checked | want: solves the clash |
| Duplicate definitions refused | all | complete | r: functions, types, variants, fields, effects, handlers | have |

## Runtime and deployment

| Feature | Known from | Artex | Evidence | Verdict |
|---|---|---|---|---|
| Small binaries | C, Zig | complete | r: hello is 95 KB | have |
| Quick start-up | C, Go | complete | r: about 0.1 s for check, build and two runs | have |
| Command-line arguments | all | complete | d: `argv` | have |
| Argument parser | Python, Rust clap | absent | d | want: small in std; derive later |
| Environment variables | all | complete | d | have |
| Standard input, end of input known | all | complete | d: `std::io` | have |
| Whole-file read and write | all | complete | r | have |
| Streaming files, directories, paths | all | planned | d: artex-msvc.35 | want |
| Atomic write, append | some | planned | d: artex-va0 | want |
| TCP | all | partial | d: `std::net`, native only | have |
| UDP, TLS, HTTP | Go, Python | absent | d | maybe: HTTP client is what agents ask for |
| Dates and time | all | complete | d: UTC | have |
| Time zones | Java, Python | absent | d: stdlib.md | maybe |
| Hashes and encodings (SHA, base64) | Go, Python | partial | `std::sha`: SHA-256, also in pieces, and HMAC, for long texts as fast as OpenSSL (ADR-0286); `std::encoding`: base64, hex | want: SHA-512 |
| Compression | Go, Python | absent | d | no: library |
| Logging | Go, Rust | absent | d | maybe: an effect with handlers |
| Tracing of a run | OCaml, Go | absent | d | maybe: handlers |
| Signals | C, Go, Python | absent | d: artex-msvc.92 | want: at least a closed pipe |
| Exit hooks | C, Python | absent | d | maybe: with `defer` |
| Databases | Go, Python | absent | d | no: library |
| Graphics and user interface | Racket, Processing | absent | d | no: library |
| Hot reload | Erlang, Dart | absent | d | no |
| Core dump / crash report | C, Go | partial | r: named death, no trace | want: with backtrace |
| Configuration files | Python, Go | absent | d | maybe: JSON exists |
| Serialisation of any value | Python, Erlang, Racket | partial | d: `std::wire` | have |
| Stored data with versions | few | planned | d: artex-p2eh.7 | maybe |
| Single-threaded promise | JavaScript | complete | d: ADR-0143 | have |
| Internationalisation | Java, Swift | absent | d | no |
| Embedded resources | Go, Zig, C# | absent | d | maybe: see embedding a file |
| Several versions of one library in a program | npm, Rust | absent | d | no: except different majors, ADR-0061 |
