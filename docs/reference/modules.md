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
| `version = ...` | `MAJOR.MINOR.PATCH`, such as `1.4.0`. Optional; in a package from git it must be that of the tag. |
| `dep NAME = ../dir` | another [package](#packages) that this one uses. One line for each. |
| `dep NAME = URL 1.4.0` | the same, from a [git repository](#packages-from-git): version 1.4.0 or newer, below 2.0.0. Or a commit, all 40 digits. |
| `min URL = 1.5.0` | a newer version than any `dep` line asks for, also of a package that another one brings. |
| `local NAME = ../dir` | use this directory in place of the package that `dep NAME` gets from its URL. For work on both at once. |
| `lib = ...` | the module others get with `use NAME`. Default `lib.ax`. |
| `public = a, b::c` | the other modules they may use |
| `unit` | accepted and ignored; a file holding just this word is a complete project file |
| blank, or starting with `#` | ignored |

`entry` and `lib` must stay inside the project, end in `.ax`, and use only letters, digits, `_`, `-`, `.`
and `/`. Unknown and repeated keys are errors, for every command that reads a program below the file.

An explicit file given as a relative path is searched for `artex.pkg` only through the
directories named in that path. From `tests/`, `ax test` finds the project; `ax test f_tests.ax`
treats `tests/` as the root.

## Packages

A package is a directory with an `artex.pkg`. A `dep` line lets one package use another:

```
name = shop
dep money = ../money
```

```
use money::{Money, add}          // the package's main module, lib.ax
use money::rates::{plus}         // a module its artex.pkg lists: public = rates
```

The complete example is `compiler/examples/packages`: `shop` uses `money`, and `money` uses `text`.

- **The first word of a path** is `std`, a `dep` of this package, or a module of this package. A `dep` may not have the
  name of a module or directory beside the `artex.pkg`, nor be called `std`, so a word never means two things. The name is
  chosen in the `dep` line and need not be the package's own `name`.
- **A package lets out little**: its main module and those in `public`, and of them what is `pub`. This holds for functions,
  constants, types, constructors, effects, handlers and macros, also in methods (`x.f()`) and inside `${..}`.
- **Each package sees its own dependencies only.** `shop` cannot name anything of `text`. It can still hold and pass on a value of a
  type it cannot name. If `shop` needs `text` itself, it adds a `dep` line; both then share the one package.
- A package that is reached in two ways, also through a symbolic link, is there once. Two packages may both have a
  `util.ax`, and both may have a function `f`.
- Two packages may both declare a type, constructor, effect, operation or handler of the same name, as two modules may (below).
- Packages may not need each other in a circle. A dependency may not have a directory `std`. The `std` of the program itself
  replaces the library for its dependencies too, with a warning.
- A file with `dep`, `lib`, `public` or `version` is a package, and its programs are always in the module dialect (below).
- `NAME` in `dep NAME = ..` starts with a letter and has letters, digits and `_`. The source starts with `./` or `../`, or is a
  URL with a version or a commit.
- In a test, the private names of its own package are free to use, those of a dependency are not.
- A mistake in an `artex.pkg` is `AX0038`; a name that a package does not let out is `AX0007`.

### Packages from git

```sh
ax add https://example.com/ada/json        # its newest release; or give a version, or a commit
ax update                                  # newer releases, of all packages or of one: ax update json
ax tree                                    # who needs what
ax remove json
```

`ax add` writes the `dep` line and `artex.lock`. **Commit `artex.lock`**: it names the exact version, commit and content of every
package, so everybody builds the same program. `ax run`, `build`, `check`, `lint`, `test` and `verify` fetch what it names and this machine
lacks; after that they need no network.

- **A release is a tag** such as `v1.4.0`. The newest full release of the same major version is taken (below 1.0.0: of the same `0.x`).
  A pre-release such as `2.0.0-beta.1` is taken only when a line names it.
- **Versions change only when you say so**: with `ax add`, `ax update`, or an edit of `artex.pkg`.
- Two packages that need `json 1.2.0` and `json 1.4.0` share one `json`. One that needs `json 2.0.0` gets that beside it.
- **The content is checked** against the SHA-256 in `artex.lock`. A tag that was moved is an error, also in a new project on the same machine.
- A package is its `.ax` files, `artex.pkg`, `README*` and `LICENSE*`. Hidden files are left out. Symbolic links and names with other characters than
  letters, digits, `_`, `-`, `.` and `/` are refused.
- Packages are kept in `$XDG_CACHE_HOME/artex` (default `~/.cache/artex`), read-only. It can be deleted; the next command fetches again.
- `AX_OFFLINE=1` never uses the network. `AX_LOCKED=1`, for CI, never changes `artex.lock`. `ax install` has both as options, `--offline` and `--locked`.
- `ax lsp` and `ax restricted` never fetch.
- The `git` command does the fetching, with its own settings for passwords and keys. `https://` and `ssh://` work.
- After a merge conflict in `artex.lock` take either side and run `ax install`.

**What a package can do** is shown by `ax add`, `ax update` and `ax tree`, and kept in `artex.lock` (`may=files,network`):

| Word | Its code can |
|---|---|
| nothing, `may=-` | compute, print and read standard input |
| `files`, `env`, `network`, `commands` | use files; environment variables and program arguments; the network; other programs |
| `native` | use raw memory or call foreign functions. It can then do anything |

- **An update that can do more is refused**, and nothing is changed: `log 1.1.0 can use commands, and the version you have cannot`. When that is right,
  `ax update log --allow commands` accepts it. The same holds for a package that an update brings along.
- All code of the package counts, also what your program does not call. A name of the package's own can make it say too much, not too little.
- This is a report, not a wall. It shows a logger that starts to use the network. It does not show an HTTP package that sends your data somewhere else,
  or wrong results. The wall is [`ax restricted`](tooling.md#running-untrusted-programs).
- Nothing of a package runs when it is fetched or built. There are no install scripts.

### One program with packages

```
#!/usr/bin/env ax
// dep json = https://example.com/ada/json 1.4.0 sha256:9a41..
use json::{decode}
```

`ax add https://example.com/ada/json --script tool.ax` writes that line. Then `ax tool.ax` works on any machine, without an `artex.pkg` or `artex.lock`.

- `// dep` lines count from the first line on, up to the first line that is neither a comment nor empty.
- **The project around the file does not count**, when there is one. Modules beside the file can be used as always.
- The hash holds exactly that version of that package. When another package needs a newer one, it is an error. A line without a hash works too: the
  newest release of the same major is taken once and then kept on this machine.
- What those packages need themselves is not in the file. It is chosen once on each machine and kept in the cache.
- For another version, take the line out and add it again.

`ax x https://example.com/ada/tool@1.2.0 args..` runs the program of a package (its `entry`, or `main.ax`) and adds it to nothing. Without a version it asks
for the newest one each time. The first time, it says what the code can do. It runs with all your rights.

### Publishing a package

A package is a git repository with an `artex.pkg` at its top that has a `name`, a `version` and what others may use (`lib`, `public`). Commit, then:

```sh
ax publish --dry-run     # check, test, compare with the last version
ax publish               # the same, and make the tag; it prints the `git push` that publishes it
```

- **The version must fit the changes.** `ax publish` compares names, types, effect rows, `where` clauses and instances with the version before. When something can break users,
  the first number must rise; for additions the second. Before 1.0.0 it is the second and the third.
- When you know better, `ax publish --any-version`. It cannot see that a function does something else now.
- A package can need only packages from repositories. `local json = ../json` stands in for one while you work on both; users never see that line.
- A tag must never move: everybody who has the version would get an error. Publish the next one instead.

`ax restricted` copies one source tree into its sandbox, so a dependency outside that tree is not found there.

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
modules both work: each module that defines the function calls its own.

Two modules may also declare a type, constructor, effect, operation, handler or structure of the same name. They are different
types: `a::Node` does not fit where `b::Node` is wanted, and two values of them are never equal. Both print as `Node`. A path works
wherever a type or an effect is named:

```
fn f(x: a::Node, y: List[b::Node]) -> i64 performs a::ask { .. }
handler H for b::Ask { ask() => resume(1) }
```

A bare `Node` means the module's own, else the one it imports by name (a constructor counts as imported when its enum is), else the only
public one among the modules it uses. If that leaves two, it is an error (`AX0026`). `c.ask()` on a named handler means the operation of the
effect that handler is for. In the flat dialect two types of one name are an error, as before.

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
- Scripts with packages, and `ax publish` (ADR-0249, later stages).
- Re-exporting (`pub use` was not exercised and is not documented).

*Design notes: ADR-0064 (modules), ADR-0117 (standard library), ADR-0122 (qualified coexistence), ADR-0181 (projects), ADR-0233 (library functions in reach), ADR-0249 (packages).*
