# Diagnostics and fixes

Every message below was produced by `scripts/ax check` on a small wrong program at `e65c34a`
(positions and file names removed). `scripts/ax explain AXnnnn` prints a longer paragraph; a few of
those paragraphs are out of date (AX0018 suggests `var x = ..`, which is wrong).

`ax check` prints **only the first error**, and syntax errors (codes AX0000-AX0002) come before
type errors from any function. Fix one, re-run, repeat: a program ported from another language
typically takes one round per mistake (`docs/skills/examples/05-fix-from-diagnostics` took six).

## Compile errors, by what you probably did

| Message (first line) | Cause | Fix |
|---|---|---|
| `error[AX0001]: unexpected character ';'` | a semicolon | delete it; one statement per line |
| `error[AX0001]: unexpected character '''` | `'x'` | `"x"` (no character literals) |
| `error[AX0002]: expected expression, got '='` | `x = 2` or `x += 1` | `var x := ..` once, then `x := 2` / `x := x + 1`; change the declaration too (`let sum = 0` becomes `var sum := 0`), or the next error is `AX0018` |
| `error[AX0018]: \`var\` declares with \`:=\` — write \`var x := ...\`` | `var x = 1` | `var x := 1` |
| `error[AX0018]: cannot rebind \`x\`: it was bound with \`let\` ...` | `x := 2` on a `let` | declare it `var x := ..` |
| `error[AX0018]: \`:=\` is a statement, not an expression — rebinding has no value` | `p.x := 5` | make a changed copy: `P(x: 5, ..p)` |
| `error[AX0002]: expected \`"key": value\` or \`}\` in a dict ...` | `P { x: 1 }`, or `{a: 1}` for a dict | `P(x: 1)`; `{"a": 1}` |
| `error[AX0002]: expected \`,\` or \`)\` after this argument - ...` | `\|x\| x + 1` or `x => x + 1` as an argument; a missing comma | `fn(x) => x + 1` |
| `error[AX0002]: expected expression, got '}' - a block cannot end with a \`let\` ...` | block ends with `let` | add the value after the `let`, or drop it |
| `error[AX0000]: \`if\` used as a value needs an \`else\` branch ...` | `let v = if c { 5 }` | add `else { .. }` |
| `error[AX0000]: comparisons do not chain ...` | `0 < a < 2` | `0 < a && a < 2` |
| `error[AX0003]: ... unbound variable \`null\`` | `null`, `nil`, `None` from another language | `Option`: `None` / `Some(v)` |
| `error[AX0004]: unbound fn \`range\` in \`main\` ...` | `for i in range(10)` | `for i in 0..10` |
| `error[AX0004]: unbound fn \`lenght\` ...` | a typo or a missing `use` | fix the name; add `use std::list::{name}` etc. |
| `error[AX0005]: type error in \`main\`: Str + Int` | `"n=" + n` | `"n=${n}"` or `"n=" + int_to_str(n)` |
| `error[AX0005]: ... Bool + Int` / `Int + Bool` | arithmetic on a Bool | `bool_to_int(b)` |
| `error[AX0005]: ... a condition (\`if\`/\`while\`) must be a Bool, but this is \`Int\`` | `if n` | `if n != 0` |
| `error[AX0005]: ... bad call to \`double\`: the argument types do not match its parameters` | wrong argument type | convert, or fix the call |
| `error[AX0005]: ... no field \`amout\` on struct \`P\`` + `help: ... did you mean that?` | field typo | use the suggested name |
| `error[AX0005]: ... this match is not exhaustive — variant \`Green\` is unhandled ...` | missing enum arm | add the arm or `_ => ..` |
| `error[AX0005]: ... this \`let\` is annotated \`List[i64]\` but its initializer has type \`List[Str]\` ...` | element type mismatch | fix the data or the annotation |
| `error[AX0005]: ... no method \`double\` on \`P\` ...` | `p.double()` with no `fn double(p: P)` | define it, or call a function directly |
| `error[AX0025]: ... directed perform \`.len(..)\` — the receiver must be a capability ...` | `xs.len()` on a receiver without a static type | `len(xs)` |
| `error[AX0006]: type error in \`f\`: returns Int, expected Str` | body type differs from `-> T` | fix the body or the declared type |
| `error[AX0010]: ... \`f\` performs \`op\`, which is not in the row of ..` | a function goes to a function type (parameter, field, list, result, `let`) whose row is smaller | state it in that type: `() -> T performs op`; or handle it there: `fn() => with H { f() }` |
| `error[AX0010]: ... unhandled failure \`fail\` not in declared effect row ...` | a function performs an operation its `performs` clause omits | add it: `performs fail`; or handle it with `try { .. } handle Fail(m) => ..` (the help line says `handle fail(..)`: use the effect name) |
| `error[AX0013]: grade error in \`twice\`: linear \`x\` used more than once` | `lin` parameter used twice | use it once, or drop `lin` |
| `error[AX0015]: missing field \`y\` in \`P(..)\` — every field is required` | missing field | give every field |
| `error[AX0015]: positional and named fields cannot mix in \`P(..)\`` | `P(1, y: 2)` | name every field: `P(x: 1, y: 2)` |
| `error[AX0015]: no field \`a\` in struct \`P\`, whose fields are ..` | `P(a, b)` as a pattern | name the fields: `P(x: a, y: b)` |
| `error[AX0017]: cannot bind capitalized name \`Total\` ...` (no position is printed) | `let Total = ..` | lowercase binders |
| `error[AX0021]: a lambda cannot capture the rebindable \`n\` ...` | lambda uses a `var` | `let n_now = n` before the lambda, use `n_now` |
| `error[AX0022]: ... loop invariant not established on entry ...` | `while c where inv` false at entry or not preserved | fix the invariant (see the `artex-proofs` skill) |
| `error[AX0030]: integer literal ... exceeds the fixnum ceiling ...` | literal beyond 2^62-1 | use a smaller value or `f64` |
| `error[AX0031]: fn \`len\` collides with the runtime export \`ax_len\` ...` | a function named like a builtin | rename it |
| `error[AX0034]: ...` | a proof rule (`pure fn` that is not pure, a `spec fn` called at run time, a recursive lemma without `decreases`) | see the `artex-proofs` skill |
| `error[AX0037]: the macro ...` | a macro as a value, a wrong number of arguments, a macro that reaches itself | see `ax explain AX0037`; `ax expand f.ax` shows the code after expansion |
| `error[AX0038]: ...` at a line of `artex.pkg` | a `dep` that is no package, has the name of a module or directory here, or closes a circle | choose another name or directory |
| `error[AX0035]: a restricted program may not use ...` | only from `ax check --restricted`: a builtin for files, processes, foreign calls or raw memory is reachable by the path shown | compute from standard input and print the result |

`AX0005` on `fn f(x: Strng)` or `fn f(x: List[Strng])` points at the unknown
name `Strng`. Use `Str` or declare the type.

Silently accepted (no error, so check by reading): a second `fn f` in the same file replaces the first;
`if (c) { }` with parentheses is fine.

## Run-time deaths

A run-time death prints `error: ...` on standard output, usually with the source line and a caret,
and exits 1 (`panic` and failed `assert(c, msg)`: 101). Both tiers print the same text.

| Message (first line) | Fix |
|---|---|
| `error: integer overflow in \`+\` - the result leaves the i64 fixnum range ...` | bound the inputs; `wrapping_add` if wrapping is intended |
| `error: integer division by zero in \`/\` (ADR-0154)` | test the divisor |
| `error: index 7 out of bounds for a list of length 3 - get_or(xs, i, default) is the total form ...` | test `i < len(xs)` or use `get_or` |
| `error: index 3 out of bounds for a list of length 3 - set replaces an existing slot, push(xs, v) appends ...` | `push` to append |
| `error: index 3 out of bounds for a Str of length 3 ...` | test the index; `char_at` answers `""` instead |
| `error: key "b" is not in the dict - has(d, k) / get_or(d, k, default) are the total forms ...` | `has(d, k)` first, or `get_or` |
| `error: dict key must be a Str ...` | convert keys with `int_to_str` |
| `error: no \`match\` arm matched the value \`5\` - add a \`_ =>\` arm ...` | add `_ =>` |
| `error: type mismatch at the dynamic-to-typed boundary: argument 1 of \`double\` expects \`i64\`, but the Dyn value is a Str (ADR-0159)` | a `Dyn` value of the wrong kind reached a typed slot; trace where it came from |
| `error: type mismatch at the dynamic-to-typed boundary: a condition expects \`Bool\`, but the Dyn value is a Str` | a `Dyn` condition; compare explicitly |
| `error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 ...` | often a line starting with `-` or `+` that continued the previous line; or arithmetic on a `Dyn` string |
| `error: unhandled effect op \`ask\` — no enclosing \`try\`/\`with\` region handles it` | wrap the call in `try`/`with` |
| `error: dynamic field read \`.a\` failed: the receiver has no field \`a\` ...` | the untyped value is not the struct you thought |
| `error: read_file: cannot open \`...\` ...` | `std::io::read_file_opt(path)` returns an `Option` |
| `error: out of memory - a runtime allocation failed ...` | build with `AX_GC=1`, or allocate less |
| `error: panic: boom` (exit 101) | your `panic` |
| `error: the stack is full: the calls are nested too deeply` | a recursion without an end, or a deep one that is no tail call: make it tail-recursive or a loop |
| `error: the called value is not a function, it is an i64 ...` | a local name hides the function, builtin or operation you meant: rename the local |
| `error: a fn value called with the wrong arity - expected 2 argument(s), got 1 ...` | pass that many arguments |
| `error: type mismatch ...: a \`for\` loop expects \`List\`, but the Dyn value is a Str` | `for i in 0..len(s) { s[i] }` for a Str, `for k in keys(d)` for a dict |
