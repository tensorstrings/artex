# Macros

A macro is a named piece of code with holes. A call of it is replaced by that code before the program is
checked. Use one when a function cannot do the job: when an argument must not run, must run more than once,
or is a variable to assign to, or when the code should `return` from its caller. For everything else, write a
[function](functions.md).

```artex
// a macro is a named piece of code with holes. Its arguments are put in as whole expressions.
macro unless(c, body) = if !c { body } else { 0 }
macro swap(a, b) = { let t = a  a := b  b := t }
macro need(c, v) = if !c { return v } else { 0 }
macro show(x) = "<${x}|${len(x)}>"

fn half(n: i64) -> i64 {
    need(n % 2 == 0, -1)          // leaves `half` when n is odd
    n / 2
}

fn main() -> i64 {
    var t := 1
    var u := 2
    swap(t, u)                    // the macro has a `t` of its own: the two do not mix
    print("${t} ${u}")
    unless(t == 1, print("not one"))
    unless(true, print(1 / 0))    // the argument is not run
    print("${half(8)} ${half(7)}")
    print(show("abc"))
    0
}
```

*Snippet: `snippets/macros_1.ax`*

```
2 1
not one
4 -1
<abc|3>
```

## Declaring and calling

`macro name(a, b) = expression`. The body is one expression; several statements go into a block `{ .. }`.
Parameters have no types.

- A parameter stands for a whole expression. `macro dbl(x) = x * 2` makes `dbl(1 + 2)` 6, not 5, and the result
  of a call is a whole expression too.
- An argument runs **wherever and as often as its parameter stands** in the body: never, once or many times. To
  run it once, bind it: `{ let v = x  v + v }`.
- Arguments go by position or by name, `sub(b: 1, a: 5)`, as for functions.
- A body may assign to a parameter. The argument must then be the name of a `var`.
- A parameter works everywhere an expression does: in `match`, lambdas, loops, handlers and `"${..}"`.
- A macro may call other macros. It may not reach itself.
- A macro is not a value and has no methods. Pass `fn(x) => name(x)` where a function is wanted.

## Names never mix

- A name that the body binds is the macro's own. It cannot catch a name in an argument, and the caller does not
  see it.
- Every other name in the body means what it means **where the macro is declared**. It may be a private function
  of that module. A local of the caller with the same name does not change it.
- A macro that should assign to or read a variable of the caller takes it as an argument.

## In modules

`pub macro` exports a macro. It is imported, or called by path, as a function is: `use lib::{unless}` or
`lib::unless(..)`. Without `pub` it is private (`AX0007`).

## Errors

The program is checked after the calls are replaced, so types, effects and grades hold for the result. An error
points at your code, and a note shows the macro.

```artex
macro add(a, b) = a + b

fn main() -> i64 {
    print(add(1, "two"))
    0
}
```

*Snippet: `snippets/macros_2_err.ax`*

`ax check` output:

```
error[AX0005]: type error in `main`: Int + Str
 --> docs/reference/snippets/macros_2_err.ax:4:15
  |
4 |     print(add(1, "two"))
  |               ^
note: this is an argument of the macro `add`, docs/reference/snippets/macros_2_err.ax:1:7: macro add(a, b) = a + b
```

A broken rule of this page is `AX0037`. The syntax and the names of a macro are checked even when nothing calls
it; its types are checked only in a call.

## Seeing the result

`ax expand f.ax` prints the file with every call replaced, formatted as `ax fmt` would. Names that the macro
bound got a number (`t_1`). A function that only another module can name appears as `lib__helper`; the text of a
file that uses such a macro is there to be read, not to be compiled again. `ax expand --all f.ax` prints the
whole program with all its modules in one text.

## Limits

- All calls in a program together may expand to 2000000 bytes.
- A program without macros costs nothing: its output is the same, byte for byte.

## Not yet available

- Macros that compute their result, and macros that add declarations.
- A parameter for a type, a pattern, a field name or a list of statements.
- Optional parameters, or any number of them.

*Design notes: ADR-0244.*
