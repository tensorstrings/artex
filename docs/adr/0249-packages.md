# ADR-0249: Packages

- Status: Accepted (2026-12-29)
- Date: 2026-12-28
- Tags: packages, projects, modules, tooling, ADR-0064, ADR-0122, ADR-0176, ADR-0181, ADR-0245, ADR-0246, ADR-0247
- Beads: artex-1mai, artex-ma74.8
- Replaces: ADR-0061 (proposed, never built)
- Research: [package managers](../research/package-managers-2026-12-28.md)

## Context

A program can use its own files and `std`. It cannot use code from another project. The wish is the ease of bun, cargo and uv.

ADR-0061 planned this in July, for a compiler that no longer exists. Kept from it: a lock file with content
hashes, one store per machine. Dropped: minimal version selection, `artex.toml`, a registry as the first step, sources from git as an exception.

Four facts about Artex decide much of the design. All were checked by running `ax`.

1. **Two modules cannot both declare a type of the same name, not even a private one** (AX0026). Effects, operations, handlers and enum variants
   have the same rule. Two packages that each have a `Config` could not be used together.
2. **An effect row does not say that a function reads files or uses the network** (ADR-0176, F1). `ax check` says `ok` to a function
   without `performs` that runs a shell command. A row cannot be shown as a list of permissions.
3. **`ax check --restricted` already finds what a program can reach**, with the path to it. It needs a `main`, and it reports
   `std::net` as raw memory and foreign calls.
4. **Nothing of a package runs at build time.** There are no build scripts. Constants call only `pure` functions, with a step limit
   (ADR-0244), and one that reads a file is refused.

## Decision

### 1. `artex.pkg`

```
name = shop
version = 0.3.0
entry = main.ax

dep money = ../money
dep json = https://example.com/json 1.4.0
dep http = https://example.com/http 9d2f0c1e5b7a4f3d8c6b1a0e9f8d7c6b5a4f3e2d
```

- `dep NAME = SOURCE`. The form of the source tells its kind: `./` or `../` is a directory, a URL is a git repository with a version
  or a full commit, and a bare version (`dep json = 1.4.0`) is kept for a registry.
- `NAME` is what `use` says. It is chosen here, so two packages called `json` can both be used. It is a letter, then letters, digits and `_`.
- The file stays lines of `key = value`, split at the first `=`. An old toolchain stops at `dep json` as an unknown key, as ADR-0181 intended.
- More keys: `version`, `lib`, `public` (point 2), `min` (point 3), `local` (point 7), and `test-dep` for packages that only `*_tests.ax` files use.
- Import resolution must now read this file. Until today it asked only whether the file is there. An error in it then also stops
  `ax check main.ax`.

*Rejected:* TOML (a second format and a larger parser for one list); a `deps` section (the file has no sections); URLs in `use` as
Deno began (the version is then in many files).

### 2. Names in code

```
use json::{decode, encode}        // the package's main module
use json::stream::{reader}        // another public module
```

- The first word of a path means, in this order of checking: `std`, a `dep` of this package, a module of this package.
- **Nothing shadows.** A `dep` with the name of a file or directory at the package's root is an error. So is `dep std`.
- Each package sees its own files, `std`, and its own `dep`s. It cannot name what a dependency depends on.
- `use json` reads the file given by `lib` (default `lib.ax`). **Only that module is public.** `public = stream, pointer` adds others. The
  rest cannot be named from outside. A list is needed because Artex has no re-exports.
- `pub` is always enforced in a package. A flat file (ADR-0064) can pass alone and fail when imported, so a package is checked by the module rules.
- A package with a `std/` directory is refused as a dependency. A project's own `std/` still replaces the library for the whole
  program, with a note.
- Inside the compiler a module is known by its package and its path, not by the word in `use`.

*Rejected:* all modules public (every file becomes a promise to users); a prefix such as `pkg::json` (longer, and the ban on shadowing
already makes it clear).

**Two packages may use the same type name.** The rewrite of ADR-0122 must cover types, variants, effects, operations and handlers. A
name in one module stays as it is; the others are renamed inside the compiler. `json::Config` becomes a legal type name. Values
still print their own short name.

ADR-0246 makes a constructor's number from its name. It must use the renamed name. When two numbers clash the compiler now stops
and asks for a rename, which nobody can do in a dependency. By that ADR's figure (1 in 4,000 for 1,000 names) the chance is about 1 in 40 for
10,000 names. The compiler should choose another number instead, by a fixed rule.

### 3. Versions

- Versions are `MAJOR.MINOR.PATCH`. For git, the tag `v1.4.0` is the version, and `version` in the package's file must agree.
- **`1.4.0` means "at least 1.4.0, same major".** The version used is the newest full release of that major. A new major is never taken by itself.
- **The lock file holds the versions.** A build changes only by `ax add`, `ax update` or an edit of `artex.pkg`. `ax add` and an edit resolve only what is
  new; what the lock file names stays as it is while it still fits.
- A pre-release (`2.0.0-beta.1`) is taken only when `artex.pkg` names it exactly.
- **No solver is needed.** A package can only say "at least", so there are no conflicts to search through: start at the program, take the newest release of each
  package and major that is asked for, and go on with what those ask for. The same tags give the same answer.
- `ax update` moves everything, or one package with a name, to the newest. When there is a registry with true dates, it skips releases younger than a few days,
  because bad ones are often found soon.
- For a package that only a dependency uses, `min https://.. = 1.4.2` asks for a newer one than the dependency does.
- **One version per major** in one program. For `0.x` the minor number counts as the major one, as in cargo.
- Two majors of a package may stand side by side once types can share names. Their types are different types, and the error says so. Until then
  the second major is refused, with the two packages that ask for it.
- A commit instead of a version is taken as it is. If two packages want different commits, that is an error.

*Rejected:* the highest of the stated minimums, as Go does. It was the first proposal here. Nothing changes until someone asks, but the lock file gives
that too, and fixes in the packages below the first level hardly ever arrive. cargo, bun, npm and uv take the newest, and people expect it. The price:
a bad release can arrive with an `ax add` or `ax update`. *Rejected:* one version per package, as Elm does. One slow package
then holds back all others.

### 4. Lock file, hashes, cache

`artex.lock` is text, one sorted line per package, written by `ax` and committed:

```
lock = 1
json 1.4.0 https://example.com/json 6f1c0b.. sha256:9a41.. may=-
http 2.1.0 https://example.com/http 9d2f0c.. sha256:77be.. may=network
```

- The lock file says which versions are used. It also has the commit, the hash of the content, and what the code may do (point 6). A merge conflict is
  solved by taking either side and running `ax install`, which adds what is missing.
- **The hash is taken over the files, not over an archive:** SHA-256 of the sorted list of each file's SHA-256 and path. Archives of the same files
  can differ. The commit id is SHA-1 and only says where to look.
- A package consists of its `.ax` files, `artex.pkg`, `README*` and `LICENSE*`. Nothing else is taken. Symbolic links, unsafe names and
  names that differ only in case are refused.
- The cache is `$XDG_CACHE_HOME/artex` (default `~/.cache/artex`), by hash, read-only. A package is written to a temporary directory, checked, and
  then renamed into place. **The compiler reads it there.** Nothing is copied or linked into the project.
- The cache also remembers the first hash seen for each URL and version. A tag that moves is an error, also in a new project.
- `ax run`, `build`, `check`, `test` and `verify` fetch what the lock file names and the cache lacks. With a full cache they never use the network.
  `--offline` forbids it. `--locked`, for CI, also forbids changing the lock file.
- **`ax lsp` never fetches.** Opening a stranger's project in an editor must not contact a server that it chose.
- `ax restricted` does not fetch either. It copies packages from the cache, and refuses if one is missing.

The same lock file gives the same source text. With the same `ax`, the output is then the same.

*Rejected:* a directory in the project such as `node_modules` (slow, and the source of undeclared imports); a binary lock file (bun
gave it up); no lock file, as Go's design argued (Go still needs `go.sum`).

### 5. Instances

An instance may stand in any package (settled in ADR-0245). A program has one instance per structure and type, so two packages can clash.

- The clash is an error that names both packages, both places, and who asked for each package.
- `ax check` in a package, and `ax publish`, warn about an instance when neither the structure nor the type is the package's own. The
  advice is to put it into a small package of its own, which others can share.
- Adding such an instance can break a user, so the version check (point 7) counts it as a new major.
- Two majors of one package clash if both have an instance for a type that is not theirs, such as `i64`. They then cannot be used together.
- If clashes turn out to be common: one line in the *program's* `artex.pkg` that picks one of the two for everyone. Not built first.

*Rejected:* each package uses its own instance. A set filled with one `Hash` and read with another loses values. *Rejected:* accept two
instances with the same text. A later edit in one of them would break the program.

### 6. What Artex can do better

**Show what a package may do.** `ax add` prints it, the lock file keeps it, `ax tree` shows it.

| Word | The code can |
|---|---|
| `-` | only compute, print and read standard input |
| `files`, `env`, `network`, `commands` | use these. Program arguments count as `env` |
| `native` | call foreign functions or use raw memory. **It can then do anything** |

- It is found by the walk of `ax check --restricted`, over *all* code of the package: private functions, instances, handlers and the
  bodies of macros. So it is the same for every user of the package.
- Functions of `std` get a word by hand. `std::net` is `network`, and `std::sb`, which uses raw memory inside, is `-`. That is safe because a package cannot
  replace `std`.
- A function passed in by the caller counts for the caller.
- **An update that adds a word is refused**, and nothing is changed. `ax update json --allow network` accepts it. It works the same without a terminal.
- The words show in the diff of `artex.lock`, where a reviewer sees them.

This is a report, not a wall. It shows a logger that starts to use the network. It does not show an HTTP client that sends your data
elsewhere, or wrong results. The wall is `ax restricted`. The documentation must say so.

Effect rows are shown too, as part of the API. They are not called permissions.

**No code runs when a package is fetched or built.** There will be no build scripts and no install hooks. Compile-time code stays `pure` and
limited. Input from files at compile time (ADR-0244, point 5) is not given to dependencies.

**Proofs are redone, not believed.** Every build has the source, so `ax verify` can check a dependency's contracts here. A receipt from the
author is never taken as proof. Today a false contract in an imported module fails the whole run. For packages, each gets one summary
line, and a refuted contract inside it is a warning, but the claim is then not used for proofs about your code. What *your* calls must satisfy still fails the run.

**The version number is checked.** `ax publish` compares public names, types, rows, `where` clauses and instances with the last version, and
names the smallest version allowed. A stricter `where` on a parameter, or a wider row, is a new major. It cannot see changed behaviour.

### 7. Commands

| Command | Does |
|---|---|
| `ax add SOURCE [--as NAME]` | adds a package, writes both files, prints what it may do |
| `ax remove NAME` | removes it |
| `ax update [NAME]` | raises versions, prints old, new and new words |
| `ax tree` | who needs what, with versions and words |
| `ax install` | fetches all that the lock file names. For CI and before a flight; other commands do it by themselves |
| `ax x SOURCE [args]` | runs a program from a package without adding it, as `uvx` and `bunx` |
| `ax publish` | checks, tests, compares the API. For git it makes the tag and prints the command to push it |

- **One file with dependencies.** Lines at the top, in the words of `artex.pkg`:

  ```
  #!/usr/bin/env ax
  // dep json = https://example.com/json 1.4.0 sha256:9a41..
  use json::{decode}
  ```

  `ax add SOURCE --script f.ax` writes the line with its hash. The project around the file is then ignored, as with uv. The hash covers that package
  and not the ones below it; those are held by the cache's memory of first hashes. A lock file beside the script can come later.
- **Working on two packages at once.** `local json = ../json` uses that directory instead. Only the program's own file counts, so it can stay when
  the package is published.
- **Workspaces** wait. `dep` with a path gives several packages in one repository today, with one lock file for the program.
- `ax test --package json` runs a dependency's own tests, which are part of the package. There is no `ax bench`, so none for packages.
- No features or optional dependencies. An unused package costs a download and nothing in the program.

### 8. Where packages come from

**Git first.** Anyone can publish today, private code works with the access people have, and there is nothing to run. The weak points are known:
no short names, no search, an author can delete a repository, and dates can be forged.

**A registry later, in two steps.** First only an index: static files that map a name to a git URL, versions and hashes, in a log that is only added
to. Then copies of the files, so that nothing disappears. It needs names with an owner (`owner/json`), accounts through an existing
sign-in, short-lived publishing tokens, a rule for disputes, and someone who answers reports of abuse. With true dates, `ax update` can skip versions younger than a day.

Storage is cheap at first: Cloudflare R2 gives 10 GB and 10 million reads a month free, then takes $0.36 per million reads. The work is people.
Large registries live on donations. Sources are in the research file.

### 9. How fetching works

**Transitional: the installed `git`,** started through a shell as other tools are. Port path: `git` is replaced by Artex code in this order.

1. SHA-256 in Artex, at once. `ax verify --receipt` starts `sha256sum` today and can use it too.
2. A registry's static files, first with the installed `curl`.
3. In Artex: name lookup and connections beyond the local machine (`std::net` has only the local one), HTTP, gzip, then TLS 1.3 with
   certificates.
4. Git's own protocol over that HTTPS.

TLS is the large part, and mistakes in it are silent. The hash in the lock file limits the harm: a false server can only matter when a package is
added for the first time. So TLS comes last, and nothing waits for it.

Rules for calling git, since URLs come from strangers' files:

- only `https://` and `ssh://`; `file://` only in the program's own file (the tests use it); the URL is quoted and stands after `--`;
- `GIT_ALLOW_PROTOCOL` set, `GIT_TERMINAL_PROMPT=0`, no hooks, no submodules, no LFS;
- one version is fetched, not the history. Files are read as git objects, not checked out, so that no filter or line-ending setting changes them;
- what comes back is data until its hash is checked and its names are safe.

*Rejected:* `libcurl` or a TLS library through foreign calls. It is C inside our process, and hard to remove later.

## Stages

Each is useful alone. The self-host gate and the test suite run for each.

| # | Gives | Touches | Tests |
|---|---|---|---|
| 1 | `dep` with a path, `lib`, `public`, no shadowing | `project.ax` (the file's keys), `llvm.ax` (`module_src`, `dep_modules`, `dg_mod_path`), `resolve.ax` (a package's `use`; `use http` beside `use http::client`, which fails today) | two small packages, one with a dependency of its own; one error test per rule; a program without packages compiles to the same bytes |
| 2 | types, effects and handlers of the same name in different modules | `resolve.ax` (the rewrite of ADR-0122), printing, constructor numbers | two modules with `Config`, `log`, `Some`; both backends and the interpreter; the messages show the user's names |
| 3 | git, `artex.lock`, the cache, `add`, `remove`, `update`, `tree`, `install` | a new module `pkg.ax`; SHA-256 in `std` | local git repositories; a moved tag, a changed file, no network, two runs at once, a kill in the middle, hostile URLs and file names; SHA-256 against its published examples |
| 4 | what a package may do, and refused updates | `restrict.ax` (all code as the start, a word for each `std` function) | one package per word; a macro that hides a call; an update that adds `network`; every `std` function has a word |
| 5 | scripts with `// dep`, `ax x` | `project.ax` | as `cli-smoke.sh` |
| 6 | `ax publish` with the version check, `ax verify` summaries for packages | `pkg.ax`, the receipt | pairs of versions with the expected answer |
| 7 | a registry index | `pkg.ax`; a separate service | static files served locally |
| 8 | fetching without git and curl | `std::net`, new `std` modules | published test vectors, then real servers |

Stage 2 is the largest change to the compiler. It helps programs without packages as well. Stage 1 can be used before it, with AX0026
for equal names. Stage 4 should be there before packages are announced. If ADR-0245 is not merged by stage 1, two instances still replace each other
in silence, so it should come first.

**Stage 2 as built (2026-12-29).** The rewrite of ADR-0122 covers capitalized names by their tokens and operations by the syntax tree.

- The renamed one is `Node__in__a` inside the compiler. `ast.ax::cx_shown` gives `Node` back where a value is printed, and a message says `a::Node`.
- A module of `std` keeps its name, since the compiler knows some of its types by name. Otherwise the last module does, as for functions.
- `a::Node` is a legal type, also in rows (`performs a::ask`) and after `for` in a handler. The path is taken off before anything is parsed.
- A bare name that two modules declare: the module's own, then the one it imports by name (a constructor counts as imported with its enum), then
  the only public one among the modules it uses, then the only public one at all. Otherwise AX0026.
- `c.ask()`: the nearest `with c = H` or `c: E` before it says which effect. The resolver has no types, so for any other receiver the rule for bare names holds.
- Two constructors are equal when their numbers are, no longer when their names are. When two numbers clash, the second name takes the next free one.
- A lower-case type name that two modules declare is still refused. In the flat dialect two types of one name are still an error.

Later, when builds get slow: take only the reachable functions of a package, as for `std` (ADR-0233), and check a package once per hash
and compiler.

## Settled by the user (2026-12-29)

1. Versions: the newest full release of the same major, held by the lock file. Not the highest stated minimum, which was the proposal.
2. An update that may do more is refused until `--allow`.
3. Modules of a package are hidden unless `public` lists them.
4. `ax publish` refuses too small a version, with an override.
5. No central registry yet: local directories and git first.

Not asked now: whether files and network should become effects in the row, as ADR-0011 once meant. It would make every signature say it, and
change nearly every program. The report above does not need it.

## Consequences

- An empty cache and no network means no build. The error names the package and `ax install`.
- A deleted repository breaks new machines until there is a registry. Those with a cache go on.
- `git` becomes necessary for packages from git, not for `ax` itself.
- There are no numbered releases of `ax`, so a package cannot say which one it needs. New syntax will show as a syntax error in a package.

## Stage 1 as built (2026-12-29)

Where the text above was silent, the smallest rule was chosen:

- A dependency must have an `artex.pkg` that is not empty.
- The rules of packages hold in a program whose `artex.pkg` has `dep`, `lib`, `public` or `version`. Other programs compile as before, byte for byte.
- An error in an `artex.pkg` has the code AX0038. It also stops a command that names a file.
- A dependency may not have the name of an own `NAME.ax` or of any own directory. A program's own `std` directory also serves its dependencies, with a warning.
- Types, variants and effects of a public module need no `use`, as before, but must be `pub`.
- A package inside another one is not part of the outer one. `ax fmt DIR` and `ax test` leave it alone.
- Tests may use private functions of their own package only (ADR-0187).

Open: a private operation of another package that is called as a method on a public type is not refused.

## Stage 3 as built (2026-12-29)

`lockfile.ax` (versions, `artex.lock`, where the cache is; no network), `deps.ax` (git, the choice of versions, the five commands), `pkg.ax` (finds the
directory behind a `dep` line). Tests: `deps_tests.ax`, and `scripts/packages-smoke.sh` with repositories in a temporary directory.

- **One package is a URL with a class**: the major version, `0.MINOR` before 1.0.0, or "a commit". A program has one version of each. Two different
  commits of one repository are an error.
- **The choice needs no search.** Walk the `dep` lines; for the first that nothing serves, take the newest release that does; walk again. Nobody can
  say "at most", so versions only rise and the walk ends.
- A full release serves a line that names an earlier pre-release: `2.0.0` serves `2.0.0-beta.1`.
- `ax add` works out everything before it writes. When something is refused, neither file is changed.
- Files are read out of git as objects (`git cat-file --batch`) and never checked out. So no filter, hook or line-ending setting changes the bytes that are hashed.
- The hash is what `sha256sum` prints for the files in the order of their paths, put through `sha256sum` again.
- A package from a repository may not have a `dep` with a directory or a `file://` URL: both are places on its author's machine. `file://` in the program's own
  `artex.pkg` works.
- When `version` in the package's `artex.pkg` is there, it must be that of the tag.
- For commands other than those of this stage, the switches are the variables `AX_OFFLINE=1` and `AX_LOCKED=1`. `ax restricted` sets the first.
- Columns that an `ax` does not know are ignored, so an older one reads a newer line.
- The compiler uses `std` for the first time (`std::sha`), so its build sets `AX_STD_DIR`. It grew by 74 KB, 1.9 %.

## Stage 4 as built (2026-12-29)

`powers.ax` finds the words, `deps.ax` keeps and compares them. Tests: `powers_tests.ax` and `packages-smoke.sh`.

- **It reads the tokens, not the walk of `ax check --restricted`** as planned above. The walk starts at what a program calls, needs a unit that compiles, and sees
  macros only where they are used. The tokens hold private functions, macro bodies, handlers and the code in the holes of strings alike, and a package gets its
  words before anything of it is compiled. The price: a function value named like a builtin can add a word that is not deserved.
- The builtins and their kinds come from `restrict.ax`'s list. A module of `std` that has no word in `powers.ax` counts as `native`, and a test fails.
- A package's own words are kept, not those of what it needs. Each package in `artex.lock` has its line.
- Refused: a changed package with a new word, whatever the command; and with `ax update` also a new package that has any. With `ax add`, and after an edit of
  `artex.pkg`, a new package is only printed, since its user has just asked for it.
- The words are found again when a package is fetched. A line of `artex.lock` that says less than the code can do is then refused. A package that is
  in the cache already is not looked at again.

## Stage 5 as built (2026-12-29)

`project.ax` `pj_head` turns the `// dep` lines of a program into the text of an `artex.pkg` with every line at its old place, so errors point into the program.
From there on nothing is special but the place of the lock file (`lockfile.ax` `lk_home`). Tests: `deps_tests.ax` and `packages-smoke.sh`.

- **There is a lock file, in the cache**, named after the hash of the lines. So the packages below the named ones stay the same on one machine, and nothing is written beside
  the program. Another machine may choose newer ones. `ax add --script` could write them out too, if that turns out to matter.
- A line with a hash means exactly that version. When another package needs more, it is an error, and the hash is never dropped in silence.
- `ax add --script` keeps the file's mode, so a program stays executable.
- `ax x SOURCE@VERSION` runs the package's `entry` from the cache. The packages it needs are locked in the cache as well, since a package's own
  `artex.lock` is not fetched. Without a version it asks the repository each time.
- `AX_LOCKED` has no meaning for either: there is no `artex.lock` of the user's to protect. `AX_OFFLINE` holds.
- `ax lsp` does not fetch; the program has to be checked or run once.

## Stage 6 as built (2026-12-29)

`api.ax` finds the public side of a package and compares two of them, `publish.ax` is the command. Tests: `api_tests.ax` and `packages-smoke.sh`.

- **It looks at the commit, not at the files that lie there**, read as a fetched package is read. The public modules are checked in that copy without `local` lines, so a
  file that was forgotten shows. The tests run in the working tree, since they may need files that a package does not carry.
- The version before is the highest full release below the new one, from the tags of this repository. So `1.4.1` can still follow `1.4.0` after `2.0.0`.
- **Breaks users:** something is gone or of another type, another parameter name (callers may use it), a parameter without a default, a stricter `where` on a parameter, a weaker
  one on the result, a wider row, a field, a variant or an operation more, `pure` or a default value gone, an instance where neither the structure nor the type is
  the package's own. **Adds:** the opposites, new names, another value of a `pub let`. Before 1.0.0 the first kind raises the middle number and the second the last one.
- A public type of a hidden module counts when something public is made of it.
- What is written counts. An effect that a function has and does not declare is not seen. A changed type or structure is always the first kind, even when only its layout in memory or a default operation is new.
- A new word (point 6) does not decide the version. It is said, because `ax update` will refuse it to users.
- `--any-version` publishes all the same, `--dry-run` makes no tag. Nothing is ever pushed.

Open: one summary line for each package in `ax verify` (artex-1mai.9).
