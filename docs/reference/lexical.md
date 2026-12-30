# Lexical structure

How Artex source text is broken into tokens: comments, literals, identifiers, and
how statements are separated.

## Source text

A source file is UTF-8 text with the extension `.ax`. Identifiers and operators are
ASCII; a stray non-ASCII character outside a string or comment is a lex error
(`AX0001`). String contents may hold any UTF-8 text, but strings are measured in bytes
(see [types](types.md) and [pitfalls](pitfalls.md)).

## Statements and newlines

There are no semicolons. Statements in a block are separated by newlines, and a block's
value is its last expression:

```
let a = 1
let b = a + 1
a + b
```

Write one statement per line. The formatter (`ax fmt`) and the whole corpus assume it.

A line that starts with `[` or `(` begins a new expression. It never indexes or calls the
expression on the line before, so write an index or a call on the same line as the value it
applies to. A line that starts with a binary operator (`-`, `+`, `&&`, ...) does continue the
line before. One same-line case follows the same rule: a `(` after a space that follows a `)`
starts a new expression, so `f(x)(y)` calls the result of `f(x)` and `f(x) (y)` is two
expressions (inside an argument list, the second one is an error).

```artex
fn pair() -> List[i64] {
    [10, 20]
}

fn main() -> i64 {
    let a = pair()
    // a line that starts with `[` is a new expression, not an index of `pair()`
    [1, 2, 3]
    print(len(a))
    // a line that starts with an operator continues the line before
    let x = 5
    - 1
    print(x)
    // index and call on the same line
    print(pair()[1])
    0
}
```

*Snippet: `snippets/lexical_3.ax`*

Output:

```
2
4
20
```

## Comments

| Form | Meaning |
|---|---|
| `// text` | line comment, to the end of the line |
| `/* text */` | block comment; block comments nest |
| `/// text` | doc comment; a run of `///` lines attaches to the next `fn`, lemma or macro and is shown by `ax doc`; anywhere else it is a comment like `//` |

## Literals

| Literal | Examples | Notes |
|---|---|---|
| integer | `42`, `1_000_000`, `-3` | underscores group digits and sit between digits only |
| hexadecimal | `0xFF`, `0x_dead_beef` | lowercase `0x` prefix |
| binary | `0b1010` | |
| float | `2.5`, `-0.75`, `1_000.5`, `1.5e3`, `1e-7` | a literal with a `.` or an exponent is an `f64` |
| string | `"text"` | double quotes only; see escapes |
| Bool | `true`, `false` | |
| list | `[1, 2, 3]` | |
| tuple | `(1, "a", 2.5)` | read with `.0`, `.1` or destructure with `let (a, b, c) = t` |

An integer literal larger than 4611686018427387903 (2^62 - 1) is rejected with `AX0030`,
because integers are 63-bit; see [types](types.md). Behind a unary minus, 4611686018427387904 is the
lowest integer: `-4611686018427387904`.

There are no character literals (`'x'` is a lex error): a character is a one-character
`Str`, obtained by `"x"` or `s[i]`.

### String escapes and interpolation

Recognised escapes: `\n`, `\t`, `\r` (carriage return), `\0` (the zero byte), `\xNN` (one
byte, two hex digits), `\u{..}` (a character of Unicode by its number, 1 to 6 hex digits, as UTF-8), `\"`, `\\`, and `\${` for a literal `${`. A backslash at the end of a
line joins the next line. Any other escape is an error naming it, at the
backslash; write `\\` for a literal backslash. (Before 2026-12-13 unknown escapes, `\r`
among them, were kept as written, silently.)

`${expr}` inside a string evaluates the expression and renders its value with the same
renderer `print` uses, so numbers, lists and enums can be interpolated directly. The
expression may be any, over several lines too, with braces, comments and strings in it, and
those strings may have `${..}` again, to any depth. A `//` comment in it goes on to the end of
its line, over a `}` and a `"` too: use `/* .. */`, or put the rest on the next line. A pattern
can't have a `${..}`: write a guard (`s if s == "a${x}" => ..`). An error in the expression is
reported at its place, and a `${` without its `}` at the `${`.

```artex
// A line comment runs to the end of the line.
/* A block comment, /* which nests */, ends at the matching close. */
/// A doc comment attaches to the next `fn` and is shown by `ax doc`.
fn answer() -> i64 {
    42
}

fn main() -> i64 {
    let a = 1_000_000      // underscores group digits
    let b = 0xFF           // hexadecimal
    let c = 0b1010         // binary
    let d = 2.5            // a float
    let e = -3             // a negative literal
    print(a)
    print(b)
    print(c)
    print(d)
    print(e)
    print(answer())
    0
}
```

*Snippet: `snippets/lexical_1.ax`*

Output:

```
1000000
255
10
2.5
-3
42
```

```artex
fn main() -> i64 {
    let name = "artex"
    let n = 3
    // ${...} interpolates any expression and renders it
    print("name=${name} n+1=${n + 1} list=${[1, 2]}")
    // strings in it may have ${..} again
    print("hello ${if n > 1 { "${n} friends" } else { "friend" }}")
    // escapes: \n \t \" \\ and \${ for a literal ${
    print("a\tb \"quoted\" back\\slash \${not a hole}")
    print("two\nlines")
    // two statements on one line need a newline between them; here each has its own
    let s = "bytes"
    print(len(s))
    0
}
```

*Snippet: `snippets/lexical_2.ax`*

Output:

```
name=artex n+1=4 list=[1, 2]
hello 3 friends
a	b "quoted" back\slash ${not a hole}
two
lines
5
```

(The gap in the second line is a tab.)

A text with holes is written into one piece of memory, numbers included, and so is a chain of `+` between texts
(ADR-0297). The holes run from left to right. A list or a struct is shown as it is when its hole is reached, whatever a
later hole does to it.

## Identifiers and keywords

An identifier starts with a letter or underscore and continues with letters, digits and
underscores. Casing is by convention, and the checker enforces one rule: a binder
(`let`, parameter) must not start with a capital letter (`AX0017`), because a bare
capitalised name reads as a constructor.

| Kind | Case |
|---|---|
| types, enums, structs, variants, effects, handlers | `UpperCamel` |
| functions, values, parameters, operations | `snake_case` |

Reserved words used by the grammar: `fn`, `let`, `var`, `if`, `else`, `match`, `while`,
`for`, `in`, `break`, `continue`, `use`, `pub`, `struct`, `enum`, `type`, `effect`,
`handler`, `strict`, `with`, `try`, `handle`, `resume`, `performs`, `where`, `lin`,
`aff`, `ghost`, `gr`, `defect`, `return`, `true`, `false`.

These words are keywords only in one position each, so they remain usable as names
elsewhere ([verification](verification.md)): `pure` directly before `fn`; `spec` directly
before `fn` at the start of a declaration (`spec fn`, a function for specifications only);
`lemma` at the start of a declaration followed by a name and `(`; `decreases` as the last
clause of a function or lemma header, before the body's `{`; `assert` at the start of a
statement when it is not followed by a parenthesized argument list (`assert(cond, msg)` is
still the run-time builtin; `assert x > 0` and `assert (a + b) / 2 <= b` are static proof
steps); and `unfold` at the start of a statement followed by a name and `(` (`unfold f(x)`,
a proof step; `unfold(x)` is an ordinary call and `let unfold = ..` an ordinary binding).
`implement` and `carry` are keywords at the start of a declaration before a name, and `by`, `when`,
`to`, `using` and `as` only inside those two declarations. `macro` is a keyword at the start of a
declaration before a name and `(` ([macros](macros.md)). `pub` may precede `pure fn` and `spec fn`.

Builtin function names (`len`, `get`, `push`, `print`, `log`, `sqrt`, `min`, `max`, ...)
are reserved in practice: a user function or effect operation with the same name is
shadowed on the interpreter tier. See [stdlib](stdlib.md) for the list and
[pitfalls](pitfalls.md) for an example.

## Operators

From tightest to loosest, as implemented (all but the comparisons associate left to right):

| Operators | Meaning |
|---|---|
| `!` `-` `~` (prefix) | boolean negation, numeric negation, all bits turned over |
| `*` `/` `%` | multiply, truncating divide, remainder |
| `+` `-` | add, subtract; `+` also joins two `Str` |
| `<<` `>>` | shift left, where bits fall off; shift right, which keeps the sign. The count must be in 0..62 |
| `&` | bits that are 1 in both |
| `^` | bits that differ |
| `\|` | bits that are 1 in either |
| `<` `<=` `>` `>=` `==` `!=` | comparison; comparisons do not chain (`a < b < c` is an error, write `a < b && b < c`) |
| `&&` | short-circuit and |
| `\|\|` | short-circuit or |
| `->` | pipe (see [functions](functions.md)) |
| `:=` | rebind a `var` (a statement, not an expression) |

The bit operators take integers and bind tighter than comparisons, so `x & 1 == 0` needs no parentheses. In a pattern `|` still
separates alternatives.

Ranges (`a..b`, `a..=b`) are legal only in a `for` header.

*Design notes: ADR-0254 (bit operators), ADR-0105 to ADR-0109 (control-flow and literal syntax), ADR-0016 (comments).*
