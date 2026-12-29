# Modules

## Files and units

A source file is a module and its file name (without `.ax`) is its name. A **unit** is the
set of files reachable from the file you run through `use`. The unit **root** is the nearest
ancestor directory of the entry file that contains a marker file named `artex.pkg`; without
one, the root is the entry file's own directory. Every `use` path is relative to the root:
`use demos::admit` is `<root>/demos/admit.ax` (`::` maps to `/`). There are no relative or
upward imports.

A project may ship its own `std/` directory; it shadows the shipped standard library of the
same name.

Of the `std/` modules, a program takes only the functions it can reach by name. The size of the library therefore does not
slow a small program down, and `ax verify` reports on the library functions in use. `ax check lib/std/str.ax` checks all of
a module.

## The project file `artex.pkg`

```
unit
name = hello
entry = main.ax
```

| Line | Meaning |
|---|---|
| `name = ...` | the project's name, used in messages. Optional. |
| `entry = ...` | the main file, relative to this one. Default `main.ax`. |
| `raw-memory = a.ax, b.ax` | the modules whose work is raw memory; `ax lint` does not report it there ([the linter](tooling.md#the-linter)). Optional. |
| `unit` | accepted and ignored; a file holding just this word is a complete project file |
| blank, or starting with `#` | ignored |

`entry` must stay inside the project, end in `.ax`, and use only letters, digits, `_`, `-`, `.`
and `/`. The [project commands](tooling.md#starting-a-project) reject unknown and repeated keys.
Imports depend only on the file being present and not empty, so an error in it does not affect
commands that name a source file.

An explicit file given as a relative path is searched for `artex.pkg` only through the
directories named in that path. From `tests/`, `ax test` finds the project; `ax test f_tests.ax`
treats `tests/` as the root.

## `use`

| Form | Effect |
|---|---|
| `use mod::{a, b}` | import `a` and `b` unqualified; the rest of `mod` is reachable as `mod::name` |
| `use mod` | whole module; see the dialect note below |
| `use mod as m` | refer to the module as `m::name` |
| `use std::list::{map, filter}` | the same forms apply to the shipped standard library |

A qualified reference `mod::name` works anywhere in the unit.

```artex
// The file is the module: this is module `modules_1_lib`.
// Only `pub` items are visible to importers.
pub fn area(w: i64, h: i64) -> i64 {
    w * h
}

pub fn area_scaled(w: i64, h: i64, k: i64) -> i64 {
    scale(area(w, h), k)
}

fn scale(n: i64, k: i64) -> i64 {
    n * k
}
```

*Snippet: `snippets/modules_1_lib.ax`*

```artex
// run this file: scripts/ax run docs/reference/snippets/modules_1.ax
use modules_1_lib::{area, area_scaled}
use std::str
use std::list

fn main() -> i64 {
    print(area(3, 4))
    print(modules_1_lib::area(2, 5))           // qualified path
    print(area_scaled(3, 4, 2))                // uses a private helper inside
    // two modules may export the same name; qualify to choose
    print(std::list::reverse([1, 2, 3]))
    print(std::str::reverse("artex"))
    0
}
```

*Snippet: `snippets/modules_1.ax`*

Output:

```
12
10
24
[3, 2, 1]
xetra
```

Two modules may define the same name (`std::list::reverse` and `std::str::reverse`) and
coexist; each qualified spelling means its own module's function. A **bare** reference to a
name imported from two modules is `AX0023`; import it from one, or qualify it.

```artex
// `use path as alias` renames a module for qualified references.
use std::str as s

fn main() -> i64 {
    print(s::trim("  padded  "))
    print(s::to_upper("shout"))
    0
}
```

*Snippet: `snippets/modules_5.ax`*

Output:

```
padded
SHOUT
```

Selectors do not support renaming: `use std::set::{to_list as items}` is an error.

## `pub` and visibility

In the module dialect (below), items are **private by default**: only items marked `pub`
(functions, types) are visible to importers. Reaching a private name by path is `AX0007`; a
name not imported at all is `AX0008`.

```artex
// Expected to FAIL `ax check`: `scale` is private to modules_1_lib.
use modules_1_lib::{area}

fn main() -> i64 {
    print(modules_1_lib::scale(2, 3))
    0
}
```

*Snippet: `snippets/modules_2_err.ax`*

`ax check` output:

```
error[AX0007]: visibility error in `modules_2_err`: `scale` is not pub in `modules_1_lib`
 --> docs/reference/snippets/modules_2_err.ax:5:26
  |
5 |     print(modules_1_lib::scale(2, 3))
  |                          ^
```

Two functions of the same name inside one file are a hard error (`AX0009`), in either dialect. If one file
has a function and an effect operation of the same name, a bare call of it is an error (`AX0023`). In different
modules both work: each module that defines the function calls its own. Two modules in
one unit must not declare a type, enum, constructor, effect or handler of the same name
(`AX0026`).

## The two dialects: flat and module

A unit is in the **module dialect** as soon as it uses any path syntax: a `use` with `::`, a
selector `{..}`, an `as` alias, or a qualified `mod::name` reference. In that dialect names are
private by default, imports are explicit, and `pub` exports.

A unit with **no path syntax at all** is a **flat** unit: one shared namespace, and `pub` is
only advice. The one thing to watch is a bare `use mod`: it adds no path syntax, so the whole
module's names, private ones included, become visible without qualification:

```artex
// `use modules_1_lib` with no selector and no path keeps the unit FLAT:
// every top-level name of the module is visible bare, private ones included.
use modules_1_lib

fn main() -> i64 {
    print(area(2, 3))
    print(scale(2, 3))     // private in the module dialect, visible here
    0
}
```

*Snippet: `snippets/modules_4.ax`*

Output:

```
6
6
```

(Here the module is `modules_1_lib` from the first example, where `scale` is private.) New
multi-file code should use selectors or qualified paths so that it is in the module dialect.

A file with no `use` and no paths at all is a plain flat program:

```artex
// A flat unit: no `use`, no paths, no `pub` needed. Every name is visible.
fn helper(x: i64) -> i64 {
    x * 2
}

fn main() -> i64 {
    print(helper(21))
    0
}
```

*Snippet: `snippets/modules_3.ax`*

Output: `42`.

## Conventions

- File names are lowercase `snake_case`; the file name is the module name.
- Test files live in `tests/` and end in `_tests.ax`; demos end in `_demo.ax`.
- A named constant is a `pub fn` with no parameters.

## Not yet available

- Directory-nested namespace declarations (only the file path mapping exists).
- Glob imports (`use foo::*` was not exercised).
- Dependencies on other projects: `artex.pkg` has no way to declare them.
- Re-exporting (`pub use` was not exercised and is not documented).

*Design notes: ADR-0064 (modules), ADR-0117 (standard library), ADR-0122 (qualified coexistence), ADR-0181 (projects), ADR-0233 (library functions in reach).*
