# Tooling

Run `ax <verb> ...` with an installed toolchain or `scripts/ax <verb> ...`
from the repository root. Both launch the native compiler `axc`.

On Apple Silicon, build from a native arm64 shell with LLVM
(`brew install llvm`). `scripts/native-smoke.sh` exercises the CLI after a rebuild. The wrapper
and bootstrap select the host ABI automatically. When invoking the internal
`compiler/target/native/axc` directly for compiler development, first run
`source scripts/native-host.sh` from the repository root in Bash.

## Installing a local toolchain

From the repository root, run `scripts/package-native.sh "$HOME/artex-tools"`.
The destination must be new and its parent must exist. The script rebuilds
from the seeds in a temporary directory, compares the second and third compiler
generations, and tests the relocated package with write permissions removed.
It leaves the checkout's build products alone.

Add `export PATH="$HOME/artex-tools/bin:$PATH"` to your shell configuration.
Use the entire directory on the same operating system and architecture. The
launcher locates `lib/std` and `libexec/artex` relative to `bin/ax`; copying or
symlinking just the launcher will break lookup. Install updates into a new
directory and switch `PATH` after testing. Remove the old directory to uninstall.

Use simple paths (letters, digits, `_`, `-`, `.`, `/`, `+`) for the installation
and build inputs. The compiler invokes shell commands for linking and running
programs. Build in a writable project directory with Bash available.
The package can be read-only. The host check distinguishes Apple Silicon macOS
and x86-64 Linux; it does not check OS versions or libc compatibility.

## Starting a project

```bash
ax new hello
cd hello
ax run                 # prints "hello, world" and 4
ax run -- Ada          # program arguments follow `--`
ax test
ax verify
```

`ax new <name>` creates `artex.pkg`, `main.ax`, the module `greet.ax` with a contract that
verifies, `tests/greet_tests.ax`, and a `.gitignore` for build products. A name starts with a
letter and uses only letters, digits, `_` and `-` (at most 64). The command refuses a directory
that has anything in it.

`ax build` puts the program in `target/debug/<name>`, where the name is the one in `artex.pkg`, or the
entry file's without `.ax`. `ax build --release` lets [LLVM optimize it](#the-two-backends) and puts it in
`target/release/<name>`. `ax run` and `ax run --release` do the same and start it. `target` holds only
programs; delete it whenever you like.

`check`, `lint`, `run`, `build`, `test` and `verify` act on the enclosing project when you give no file.
They use the nearest `artex.pkg` in the current directory or above it ([the
manifest](modules.md#the-project-file-artexpkg)), so they work from any subdirectory. The program
runs in the directory you called it from.

- `check`, `run`, `build` and `verify` use the project's entry file and everything it imports. A
  module that only a test imports is not included; name that file to check or verify it.
- `test` runs every `*_tests.ax` file under the project root, skipping hidden directories and
  nested projects. It runs them all even when one fails. Exit status 1 if any fails or none exist.
- `lint` takes the entry, what it imports, and every test file.
- The [packages](modules.md#packages) it depends on are read where they are. Their tests do not run, and
  `ax fmt <project>` does not touch them, even when they lie inside the project. Run both in the package itself.
- Options such as `--strict` or `--native-only` go before `--`. An unknown option is an error.
- With no `artex.pkg` above, a missing file is a usage error. So is an empty argument
  (`ax check "$unset"`).

## Running a program at once

```bash
ax hello.ax Ada                            # build, run with the arguments, remove what was built
ax -c 'print("${2 * 21}")'                 # a piece of code
ax -c 'use std::list::{reverse}  print(reverse([1, 2, 3]))'
echo 'print("hi")' | ax -                  # from standard input
ax                                         # the prompt
```

- `ax f.ax args` leaves nothing beside the source. Everything after the file goes to the program, and the
  exit status is `main`'s result. A first word that ends in `.ax` or has a `/` in it names a program.
- Code for `-c` and `-` is a whole program, or statements that may follow `use` items. It can import the
  modules of the current directory. Errors name it `<command>.ax` or `<stdin>.ax`.
- `ax` alone is the prompt at a terminal. With a pipe or a file as its input it is `ax -`.
- A file may begin with `#!/usr/bin/env ax` and then be started by its own name.
- The program is compiled, as with `ax run`, so there is no slower "script mode".

## The prompt

`ax` at a terminal reads an expression, a statement or a definition, runs it and shows its value.

```
ax> let x = 5
ax> x * x
25
ax> fn sq(n: i64) -> i64 {
...     n * n
... }
ax> use std::list::{map}
ax> map([1, 2, 3], sq)
[1, 4, 9]
ax> {"name": "Ada", "tags": [true, 2.5]}
{"name": "Ada", "tags": [true, 2.5]}
```

- Names stay: variables with their values, functions, types and imports. Giving a function, a type or a
  variable again replaces it. `var` makes a variable that `:=` can change. A lambda takes the values the
  variables have at that moment.
- Values are shown as you would write them, so a text has quotes. `print` shows it without. Loops and
  assignments show nothing.
- Imports work as in a file of the current directory: `use std::...` and your own modules.
- The text runs on the interpreter. Of the checks that `ax check` makes, only names that nothing defines stop
  it; a value of the wrong type is an error when it is used.

| Key | |
|---|---|
| Enter | run the text; or go on in a new line when a bracket is open. On an empty line it always ends the text |
| Alt+Enter, Ctrl+J, Shift+Enter | a new line in any case. Not every terminal tells Shift+Enter from Enter |
| Up, Down | the lines of this text, then earlier texts |
| Left, Right, Home, End, Ctrl+Left, Ctrl+Right | move |
| Tab | complete a name, a module after `use`, or a name inside its braces; at the start of a line, indent. Shift+Tab goes back |
| Ctrl+W, Ctrl+U, Ctrl+K, Ctrl+Y | cut a word, to the start, to the end; put it back |
| Ctrl+C | drop the text. While a program runs, stop it: definitions stay, variables are lost |
| Ctrl+D, `exit`, `quit()`, `:quit` | end |

`:help` shows the keys, `:names` what is defined, `:clear` forgets it all. A pasted text is taken as it is and
runs with Enter. The history is in `~/.local/state/artex/history`; `AX_HISTORY=<file>` moves it and
`AX_HISTORY=0` turns it off. From a pipe, `ax repl` reads the same texts and prints only values and errors.

## Verbs

| Verb | What it does |
|---|---|
| `ax new <name>` | create a project (see [starting a project](#starting-a-project)). |
| `ax add`, `remove`, `update`, `tree`, `install` | packages from git repositories and directories. See [packages from git](modules.md#packages-from-git). |
| `ax check [--json] [--native-only] f.ax` | type check, effect row check and grade check. Prints `ok` or the first error with code, position and caret. A call whose instance only the values can choose ([interfaces](types.md)) gives a `warning` before the `ok`; `--native-only` makes it an error. `--json` prints one JSON object per diagnostic (`code`, `severity`, `message`, `file`, `line`, `col`, `help`); nothing is printed for a clean file. Exit status is 0 or 1; a warning does not change it. |
| `ax check --native f.ax` | check, then compile without building, and list every construct that keeps the program off the native tier (see [native or interpreter](#native-or-interpreter)). Prints `ok: f.ax compiles natively` with exit status 0, or the list with exit status 1. For programs (a file with `main`); for a test unit, `ax test` prints the cause. |
| `ax check --restricted [--json] f.ax` | check, then refuse a program that can reach a builtin outside a fixed list, with the call path. An early refusal, not a sandbox. See [below](#running-untrusted-programs). |
| `ax effects [--json] f.ax [FUNCTION]` | what each function performs, worked out through everything it calls: for each operation the way to it with lines, and what is left out and why (a handler at a line, or a condition that cannot hold). See [effects](effects.md#what-is-left-out-and-why). `--json` prints one object per function: `function`, `file`, `line`, `col`, `stated` (`null` if no row is written), `performs` (`effect`, `path`, and `stored` for a function that is only kept), `performs_of` (parameters whose effects are its own), `gives` and `left_out` (`why` is `handled` or `impossible`). |
| `ax lint [--json] [--deny-warnings] [--no-baseline] [f.ax]` | check, then report code that is legal and probably wrong or careless. See [the linter](#the-linter). |
| `ax run [-o PATH] [--release] [--native-only] f.ax [args]` | check, compile to a native executable next to the source (or at `PATH`), run it with the arguments. Options stand before the file. A `--` after the file (or after `--native-only` there) is dropped, and what follows it is passed as is. The exit status is `main`'s result. A program the native compiler cannot handle runs on the interpreter after a one-line `note:` naming the cause; `--native-only` makes that an error instead. |
| `ax build [-o PATH] [--native-only] f.ax` | same compile, no run. Without `-o` it leaves `f` and `f.ll` beside the source. With `-o PATH` it writes the program there and nothing else. |
| `ax build --release f.ax` | (also `-O`, `-O2` and `--backend=llvm`) build an optimized program with LLVM's `opt` and `llc`, on x86-64 Linux. Also for `run` and `test`. See [the two backends](#the-two-backends). |
| `ax emit f.ax` | print the LLVM IR on standard output. |
| `ax verify [--strict] [--no-z3] [--oracle] [--cert out.json] [--lean dir] [--receipt out.json] f.ax` | `check`, plus the failure-surface report, one PROVED / REFUTED / UNDECIDED / OUTSIDE PROFILE line per call-site and result refinement, `assert` step, lemma and `decreases` measure (each naming its engine: `[native, checked]` or `by z3 only`), and loop invariants ([verification](verification.md)). The last line, `receipt`, counts what was proved with a checked certificate, what those proofs rest on without this run proving it (named), and what was not proved. Every built-in verdict's certificate is re-checked by `cert.ax`; a rejected one fails the run (`INTERNAL ERROR`). Exit status 1 when any obligation is REFUTED; `--strict` also exits 1 on UNDECIDED and OUTSIDE PROFILE. `--receipt out.json` writes the run's receipt as JSON (`artex-receipt-1`: tool, flags, input hashes, oracles, profile, one record per obligation, the proved / assumed / not-proved groups). `--no-z3` (or `AX_NO_Z3=1`) uses the built-in solver alone; `--oracle` prints the per-condition native-vs-Z3 table `scripts/ax-oracle.sh` reads (with a column saying whether each built-in verdict's certificate checked); `--cert out.json` writes the checked certificates; `--lean dir` writes the conditions and certificate replays as Lean 4 (`scripts/ax-lean-oracle.sh`). |
| `ax verify --profile` | print the verification profile `artex-verify-2`: what `ax verify` models, and what reads OUTSIDE PROFILE ([verification](verification.md#the-verification-profile-artex-verify-2)). |
| `ax test [--native-only] [--list] [--only=NAME] [--failed] f.ax` | check the file, then run every `fn test_NAME() -> i64` in it; `0` means pass, anything else is the number of failed checks. Prints `PASS`/`FAIL` per test and a count; exit status 1 on any failure. See [testing](#testing). |
| `ax doc f.ax` | list the file's functions, `spec fn`s and lemmas and macros with their `///` doc comments. Parameter types are not shown. |
| `ax expand [--all] f.ax` | print the file with its [macros](macros.md) replaced by their code and with the values of constants that call a function, formatted. `--all` prints the whole program, all modules in one text. |
| `ax spec f.ax` | print refinements as `requires`/`ensures` blocks. |
| `ax restricted run [options] f.ax` | build and run an untrusted program in a host sandbox with nothing granted and hard limits, or refuse. See [below](#running-untrusted-programs). |
| `ax restricted test [options] f.ax` | the same for the file's `test_*` functions, native only. Exit status 0 only if every test ran and passed. |
| `ax fmt [--check\|--verify] path...` | zero-configuration formatter, in place. `--check` exits 1 if any file would change; a directory argument walks its `.ax` files. |
| `ax explain AXnnnn` | a paragraph on an error code; with no argument, list the codes. A bare number such as `10` means `AX0010`. |
| `ax repl` | [the prompt](#the-prompt); the same as `ax` alone at a terminal. |
| `ax lsp` | the language server on stdin/stdout, giving diagnostics as you edit (see `docs/editors/neovim.md`). |

The compiler's errors, warnings and notes go to standard error. Standard output holds what the command was
asked for: the program's own output, `ok`, the emitted text, the test, lint and verify reports, and all of `--json`.

`ax help` prints the summary, `ax help build` or `ax build --help` the part about one command, and
`ax --version` the commit the toolchain was built from.

`ax run f.ax` and `ax build f.ax` with a file and no `-o` write build products beside the source. Use
`ax f.ax` or `-o`, or add `*.ll` and the executable to your ignore file.

## Testing

`ax test f_tests.ax` checks the file as `ax check` does and runs nothing if it is rejected, except
that a test may use another module's private and unimported names. It then runs each `test_*`
function, in alphabetical order.

```
error: assertion failed: six
 --> f_tests.ax:3:5
  |
3 |     assert(n + 1 == 7, "six")
  |     ^
  left: 6
 right: 7
  FAIL test_six (the body died - see the error above)
  PASS test_two
  1 passed, 1 failed
```

- `assert(cond)` or `assert(cond, msg)` stops the test. When `cond` is a comparison (`==`, `!=`, `<`,
  `<=`, `>`, `>=`) the failure shows both sides. To count several failures in one test, return their
  number instead.
- A test that stops on a run-time error, crashes or calls `exit`, even `exit(0)`, fails, and the
  tests after it still run.
- Tests of one file share a process, so they can see each other's side effects.

| Option | Effect |
|---|---|
| `--list` | print the names, and run nothing |
| `--only=NAME` | run the test with this name. `test_` may be left out, and `*` matches any text: `--only='parse_*'` |
| `--failed` | run only the tests that failed last time. Their names are kept in `f_tests__ntest.failed` beside the file until they pass |

The options combine, and also work for a whole project (`ax test --failed`). It is an error if they
select nothing, and if a file has no tests.

A unit that tests how the interpreter treats code the checker refuses can opt out with a comment at
the top of the file. It then runs on the interpreter after a `note:` that gives the reason. The line
is an error in a file that passes the checker.

```
// ax:test-unchecked: pins the interpreter's message for an unbound name
```

## The linter

`ax lint f.ax` reads the file and the modules of its project that it uses, never the standard library. Without a file it does the
project: the entry and every test file. A program that `ax check` refuses is not linted. Macro-made code is not reported, and a unit
that defines a notation gets only `leading-minus`, `unused-import`, `bad-suppression` and the part of `stub` about comments.

```
warning[unread]: nothing reads `total`
 --> main.ax:7:9
  |
7 |     let total = sum(xs)
  |         ^
help: if only what the call does counts, write the call alone, without `let total =`; else use the value
```

| Rule | Level | What it reports |
|---|---|---|
| `dropped-check` | error | in a test file, the result of a check is thrown away, so the test passes when the check fails. Put `+` between the checks. |
| `test-asserts-nothing` | error | a `test_*` function that always gives 0 and cannot fail |
| `stub` | error | `panic("not implemented")`, a comment that stands for code (`// ... existing code ...`), or a function that only gives a fixed value beside a `TODO` |
| `leading-minus` | error | a line that begins with `-` after a call that is a statement of its own, as `-1` after `print(n)`: the two are one subtraction |
| `bad-suppression` | error | a suppression without a rule or a reason, or with nothing to suppress |
| `ignored-outcome` | error for a `Result`, else warning | nothing looks at a `Result`, or at the status of `write_file` or `system`. A clean-up (`rm`, `rmdir`, `kill`) may be ignored. `let _ =` discards a plain value, but none of these. |
| `silent-parse` | warning | `str_to_int` on an argument, an environment variable, input or a text parameter that nothing tested: `junk` gives 0 and `12abc` gives 12. `std::str` has `parse_int`. |
| `unread` | warning | a name, a parameter or a stored value that nothing reads. A name that begins with `_` is unread on purpose. |
| `unused-import` | warning | a name in a `use` that the module does not use |
| `unreachable` | warning | code after `return`, `panic` or an `if` that leaves on both ways |
| `repeated-condition` | warning | a condition asked twice in one `if` chain or one `&&` or `\|\|`, or an `if` with two equal branches |
| `raw-memory` | warning | a function that uses `mem_alloc`, `load64` and the like, once for each function. `raw-memory = a.ax, b.ax` in `artex.pkg` lists the modules whose work it is. |
| `swapped-fields` | warning | `Box(h, w)` by position, as a pattern or a value, for a variant declared `Box(w: .., h: ..)`: the names say another order than the declaration. Write `Box(h: h, w: w)`, or other names. |
| `unstated-row` | warning | a public function of a library performs something and states no row. A library is a file under `lib/`, or a project whose `artex.pkg` has `public`. |

The report goes to standard output, errors first: at most 20 findings and 3 of a rule in one file, then the count. `--json` prints
all, one object for each, with the keys of `ax check --json` and `rule`. An error makes the exit status 1; a warning does so only
with `--deny-warnings`. The [language server](#verbs) shows the findings as well.

When a finding is wrong or the code is right as it stands, say why on the line above:

```
// ax:allow silent-parse: the caller has matched the digits
let n = str_to_int(s)
```

It speaks for the next line and one rule; several in a row speak for the line after them. There is none for a whole file.

A project that has findings already can store them in `lint.baseline` beside `artex.pkg`. Then only new ones are reported:

```
# <count> <rule> <file>, or `off <rule>`
2 unread main.ax
off raw-memory
```

While a file has no more findings of the rule than its count, they are left out; with one more, all of them are shown. `--no-baseline`
ignores the counts. A count that is too high gives a note.

## Running untrusted programs

`ax restricted run f.ax` is for a program you did not write and have not read, such as one from an
AI agent. It copies the `.ax` files under the entry's directory (or `--root DIR`), compiles the
copy in one host sandbox, and runs the native binary in a stricter one. The program gets no files,
network, environment or processes. It may have one input, on stdin.

```
ax restricted run --input numbers.txt --input-public --cpu 5 sum.ax
```

| Option | Default | Meaning |
|---|---|---|
| `--input FILE` | none | given to the program on stdin, and treated as private |
| `--input-public` | off | the input is not secret, so return the output |
| `--cpu`, `--wall` | 10, 30 | seconds |
| `--memory` | 512 | MiB. Firm on Linux. On macOS a watcher kills the program, which can briefly pass the limit |
| `--memory-firm` | off | refuse to run where the limit is not firm |
| `--stdout-bytes`, `--stderr-bytes` | 65536, 16384 | output beyond this stops the program |
| `--results NEW_DIR` | under `~/.local/state/artex/restricted` | output and a `record.json`, readable only by you |

With a private input nothing the program produced is returned, not even how it ended: the message
and exit status are the same for every ending. Read the results directory yourself. How long the run
took is still visible.

Exit status: 0 the program exited 0, or its output was withheld; 2 refused; 3 it did not build;
10 it exited with another status; 11 a limit or signal stopped it; 70 the launcher failed.

`ax restricted test f.ax` runs the file's `test_*` functions in the same sandbox, with the same options
except `--input`. The file must pass `ax check` and compile natively, or it is refused (2). Exit status 0
means that every test returned 0. A failed test, or a run that ended before its verdict (`exit(0)`, a
panic), is 10; a limit or a signal is 11. The tests are the program's own, so a pass says only what they
check.

`ax check --restricted f.ax` says early what the sandbox would otherwise stop quietly. It follows every
call that `main` or a test can make, through library code, closures, handlers and methods, and refuses any
builtin that is not on its list, such as files, the environment, a shell, foreign calls and raw memory:

```
error[AX0035]: a restricted program may not use `system`, which runs a shell command: `main` -> `quiet` -> `system`
```

**It is not the boundary.** `ax restricted` does not consult it, and its sandbox is on whether or not the
check passes. Do not run a program with plain `ax run` because it passed. The check itself reads the source
outside any sandbox, as `ax check` does. Parts of the standard library use raw memory (`std::sb` and
`std::wire` among them) and are refused by it, though they work under `ax restricted run`.

It needs `sandbox-exec` (macOS), or `bwrap`, `dash` and a systemd user session with cgroup v2 (Linux). If any of these is missing the run is refused. Programs that need the interpreter are
refused too. ADR-0176 lists what is not contained.

## Environment variables

| Variable | Effect |
|---|---|
| `AX_HOST` | Set by the scripts to `linux-x86_64` or `darwin-arm64`. Selects host-specific code generation and linker flags. |
| `AX_BLAS_LIB` | Library providing `cblas_sgemm` for `matmul_blas`. Defaults to `libopenblas.so.0`. On Apple Silicon set it to `/System/Library/Frameworks/Accelerate.framework/Accelerate` when running the program. The macOS suite selects Accelerate automatically. |
| `AX_MEMORY=manual` | Build native code with region arenas and explicit release, without linking the collector. Reject interpreter fallback. |
| `AX_MEMORY=manual-debug` | Check raw allocations and texts in native programs. Exit with status 1 on a detected memory error. |
| `AX_MEMORY=collected` | Link the conservative collector. The existing runtime switch `AX_GC=0` still disables it when launching a collected binary. |
| `AX_DROPS=1` | Experimental, native code only, at **build** time: free values where they are read for the last time, when that is proved: strings, lists, dicts and structs that nobody else knows, with their parts, and what a loop carried in the turn before (ADR-0261, ADR-0271, ADR-0272). What is not proved is kept until the program ends. Refused together with `AX_GC=1` or `AX_MEMORY`. |
| `AX_DROPS=strict` | As `1`, and a [text with two owners](#a-text-in-two-places) stops the build. With `1` it is a warning. |
| `AX_DROPS_SHOW=all` | With `AX_DROPS`: a warning for every such place, instead of the first five and a count. |
| `AX_DROPS=check` | As `AX_DROPS=1`, for testing: freed memory is filled with a pattern and never used again, and a second free ends the program. |
| `AX_GC=1` | at **build** time, link the conservative garbage collector into a native program. |
| `AX_GC=0` | force the collector off everywhere (link and run time). |
| `AX_GC_THRESHOLD=<bytes>` | allocation volume between automatic collections (default 4 MB, or 128 bytes per byte of source when the interpreter runs a unit over 32 KB; `0` turns automatic collection off). |
| `AX_GC_STATS=1` | print one line per collection to standard error. |
| `AX_INTERP=eval` | on the interpreter tier, use the reference tree-walking evaluator instead of the prepared one (ADR-0198). Results are the same; it is 20 to 200 times slower. `AX_INTERP=prep` does the opposite: a program the prepared evaluator does not cover is an error (exit status 3) with the place and the reason, instead of running on the reference. |
| `AX_JIT=1` | on the interpreter tier, profile hot functions and compile them to native code in the process, with [our own backend](#the-two-backends): about a millisecond each, in memory. What the backend refuses stays interpreted. The JIT belongs to the reference evaluator, so this also selects that one. On macOS clang compiles them and the result is cached. |
| `AX_JIT=own` | the same as `AX_JIT=1`. |
| `AX_JIT_WARMUP=<calls>` | how often a function is called before the JIT compiles it. Default: 32 (macOS: 8); `1` compiles everything it can. |
| `AX_JIT_STATS=1` | with `AX_JIT=1`: one line on standard error for each compiled region, or the reason why it was not compiled. |
| `AX_JIT_DIR=<dir>` | macOS: where the JIT cache lives; use a directory only you can write. Default: `ax_jit_$USER` under `$TMPDIR` or `/tmp`, refused unless you own it with mode 0700. |
| `AX_DEATH_JSON=1` | interpreter-tier run-time deaths are printed as one JSON object instead of the human form. |
| `AX_NATIVE_ONLY=1` | `ax build`, `ax run` and `ax test` refuse to fall back to the interpreter, and these and `ax check` refuse a call whose instance only the values can choose (the same as `--native-only`). |
| `AX_BACKEND=llvm` | the same as `--backend=llvm` for `ax build`, `ax run` and `ax test`. `own` is the default on x86-64 Linux; any other value is an error. |
| `AX_LLVM_BIN=<dir>` | where `opt`, `llc` and `lli` are. Default: the PATH, also under names such as `opt-21`. |
| `AX_STD_DIR=<dir>` | where `use std::...` looks for the shipped library (set by `scripts/ax`). |
| `AX_PHASE_MEM=1`, `AX_DFE_STATS=1` | compiler diagnostics: per-phase peak memory, dead-function elimination counts. |
| `AX_RT_SRC`, `AX_GC_SRC`, `AX_INTERP_SRC`, `AX_INTERP_LIB`, `AX_RT_CACHE`, `AX_RT_LIB`, `AX_GC_LIB` | locations of the runtime sources and cached objects; set by `scripts/ax` and not meant to be set by hand. |
| `AX_LSP_OVERLAY_FILE`, `AX_LSP_OVERLAY_PATH` | used by the language server for unsaved buffers, and by `ax -c` and `ax -`. |

The interpreter tier (what `ax repl`, a `note:`-flagged `ax run`, and some tests use) collects
garbage by default; a natively compiled program collects with `AX_MEMORY=collected`
or `AX_GC=1`.

`AX_MEMORY` selects the allocator for `build`, `run` and `test`. Leave it unset
to keep the existing defaults. Conflicting `AX_GC` settings fail the build.
`AX_MEMORY=owned` is reserved and rejected until compiler-managed drops and
ownership checking are available.

With `AX_MEMORY=manual`, `with Region` releases its arena when the bracket
closes, even with `AX_GC=0`. Outside regions, ordinary heap allocations can
accumulate for the life of the process. Manual code is responsible for pointer
lifetimes. Read the [escape limits](stdlib.md#stdregion) before using it.
Run `scripts/bench-regions.sh` to compare time and peak memory on a short-lived
list workload on your host.

Use `AX_MEMORY=manual-debug scripts/ax run program.ax` for a short diagnostic
run. The same setting works with `build` and `test`. Checks are compiled into
the executable. Rebuild with `AX_MEMORY=manual` for production.

* `mem_free` and `mem_realloc` require a live allocation base or null.
  Reallocation always moves the block and preserves its original region.
  Stale addresses remain reserved until the process exits, so memory use
  grows with total allocations. An explicit free inside a region invalidates
  that pointer immediately in this mode.
* Byte, word and float loads and stores check lifetime, alignment and extent.
  `memcopy` checks both ranges. Pass a base and byte offset separately;
  interior addresses and foreign allocations are rejected.
* Returning from `main` with live explicit heap buffers or an open region
  reports a leak. Region exit retires its remaining buffers automatically.
  This includes raw buffers allocated by library code and compiler-generated
  array helpers.
* A text that was made outside a region and never freed is listed with the place
  where it was made. This does not change the exit status, because a text inside
  a list or a dict cannot be freed by hand yet. Lists, dicts and structs are not
  in the list.
* A text that is freed twice, or read after it was freed, ends the program with
  status 1.

These checks cover executed paths in single-threaded code. They do not
inspect accesses inside foreign functions or system calls, detect uninitialized
reads, or run a leak check on abrupt termination.

### A text in two places

```
let name = "user-${id}"
let a = User(name)
let b = LogLine(name)
```

Who frees `name`? Each memory mode has its own answer (ADR-0293):

| Mode | As written | `copy(name)` | `shared(name)` |
|---|---|---|---|
| `AX_DROPS` | A warning at the second place. The text stays until the program ends | A new text with one owner | One more owner of the same text. The last one frees it |
| collected, and the default | Nothing to do | The text itself: nothing is copied | The text itself: nothing is counted |
| manual | Both hold the same text. Call `free` once | A new text. Call `free` for it too | The same text, with one more owner. Each owner calls `free` once, and the last call frees it |

So a library that says `copy` or `shared` builds in every mode and gives the same answers.

* The three words take a `Str`. For a `Dyn` that is a text, write `copy(v as Str)`. A function, an operation or a
  local of your own by one of these names goes first.
* A second *owner* is whatever keeps the text: a struct, a list, a dict, a closure, or the caller it is returned to.
  Reading a text, or passing it to a function that only reads it, is no reason for a mark. Neither is handing it over
  for good.
* A text that is read out of one value and kept in another has two owners as well, and so has a text of which a part
  (`s[2:5]`) is kept. `shared` of a part makes a copy of the part, because its bytes belong to the whole.
* A constant has no owner. Nothing counts or frees it.
* `free(t)` does nothing outside manual mode. In a region it does nothing either: the region frees the text.
* A text with holes, `"${a}: ${b}"`, and joined texts, `a + ": " + b`, are written into one piece of memory (ADR-0297).
  A number in a hole is written there directly, so nothing is left of it in any mode. In manual mode the compiler
  frees the other texts that have no name: the text of a list or a struct in a hole, and what a `print` statement
  made only to show it.

In manual mode, write the `free` right behind the line that makes the text. `defer` runs it on every way out of the
block: at the end, at a `return`, and when an effect leaves it.

```ax
fn greet(id: i64) -> i64 {
    let name = "user-${id}"
    defer free(name)
    if id == 0 { return 0 }              // `name` is freed here too
    let line = "hello ${name}"
    defer free(line)
    print(line)
    len(line)
}
```

```
warning: `name` is kept here and at log.ax:6, so it has two owners
 --> log.ax:7:21
  |
7 |     let b = LogLine(name)
  |                     ^
help: `copy(name)` makes a text of its own; `shared(name)` counts the owners of the one text, and the last one frees it
note: 1 place gives a text a second owner: such a text stays until the program ends
```

Under `AX_MEMORY=manual-debug` the same program can be wrong in three ways:

```
manual-debug: double free at log.ax:9:5
    the text was freed at log.ax:8:5, made at log.ax:5:16
manual-debug: use after free at log.ax:9:11
    the text was freed at log.ax:8:5, made at log.ax:5:16
manual-debug: leak: a text of 7 bytes was never freed, made at log.ax:5:16
```

### Typed raw memory

An `extern struct` has the layout of a C struct. It is a place in memory, reached through a `Ptr`, and not a value.

```ax
extern struct Vertex { x: f32, y: f32, id: u32, on: Bool }

fn main() -> i64 {
    let v = alloc[Vertex](1000)          // zeroed
    for i in 0..1000 { v[i].id := i  v[i].x := 0.5 }
    v[3] := Vertex(x: 1.0, y: 2.0, id: 7, on: true)
    v[4] := v[3]                         // copies the bytes
    let p = v[4]                         // the address of element 4
    p.y := p.x + 1.0
    let n = p.id
    free(v)
    n
}
```

* A field is `u8 i8 u16 i16 u32 i32 u64 i64 f32 f64`, `Bool`, `Ptr[T]`, another extern struct, or
  `Array[T, N]` of these. `sizeof[T]` and `alignof[T]` are constants.
* Integers are read as `i64` and floats as `f64`. A number that does not fit stops the program, in both directions.
* `0 as Ptr[T]` is null. `p as i64` is the address, and `untag(p as i64)` is what `call3` takes. A pointer
  that was a `Dyn` needs `as Ptr[T]`.
* `free` is yours to call in every memory mode; the collector and regions leave typed memory alone.
* A normal build has no bounds or null check. `AX_MEMORY=manual-debug` finds use after free, double free, leaks,
  null, and accesses outside the block, also through a pointer into its middle. The interpreter does not check.

### Automatic scratch buffer cleanup

Start a named function with one or more `let aff` allocations. The compiler
releases them in reverse order, including buffers that go unused.

```ax
fn scratch(n: i64) -> i64 {
    let aff p = mem_alloc(16)
    let aff flag = mem_alloc(1)
    store64(p, 8, n)
    store8(flag, 0, 1)
    if n > 0 { load64(p, 8) } else { load8(flag, 0) }
}
```

Each `let aff` has the same behavior as a plain allocation followed
immediately by `defer mem_free` on that binding. You can mix the two forms.
Give each buffer a distinct name and finish all acquisitions before the
first store or other computation. A plain `let` alone keeps its existing
allocation behavior. This works in all supported memory modes.

On normal return the compiler saves the result, frees `flag` then `p`,
and returns the saved value. `ax verify` counts each generated free in its
manual memory checks. This is a token check without a proof certificate.

Use a positive literal byte count and aligned, in-bounds literal byte
offsets. Choose one width per buffer (`store8`/`load8` or `store64`/`load64`) and
initialize each offset before reading it. A store must be a standalone
statement because its return value aliases the buffer. The scope accepts
simple arithmetic, comparisons, local bindings and `if` expressions.

Three effect patterns also support cleanup:

* **Direct abort.** A zero-resume operation with zero or one argument can
  end the function or an `if` arm in tail position. The compiler evaluates
  the payload before releasing the buffers in reverse order, then performs the operation.
  Each alternative exit has its own release site in `ax verify`.
* **Local one-shot handler.** Inside `with H { ... }` or `with c = H { ... }`,
  a `lin` operation can resume the computation while the buffer is still
  live. The clause must be a single `resume` with a call-free scalar
  argument. In the named form, call `c.op(...)` on that binding.
* **Named helpers.** A nonrecursive helper with explicit `i64` arguments
  and result can take a loaded value. The compiler checks each reachable
  helper body for scalar expressions and zero-resume operations. On success
  the caller can keep using its buffer. If an abort propagates through the
  call, the caller releases its buffers in reverse order before passing the abort on.
  `ax verify` counts the normal release; the exceptional cleanup generated
  by the execution tier has no separate proof. Keep these calls outside
  local handlers and in functions without direct aborts.

```ax
effect Fail { ghost fail(code: i64) }
fn checked(n: i64) -> i64 performs fail {
    let p = mem_alloc(8)
    defer mem_free(p)
    store64(p, 0, n)
    if n < 0 { fail(load64(p, 0)) } else { load64(p, 0) }
}
```

This is the checked form. For a size known at run time, a loop, or a pointer that is passed on, write the cleanup in braces:
`defer { mem_free(p) }`. It runs on every exit ([control](control.md#defer)), but nothing checks the uses of `p`, and `ax verify` lists the
free as not proved.

In the checked form,
passing or returning the pointer, freeing it again, loops, nested
handlers, replay and arbitrary helper calls in the scope are rejected.
This form provides no general stack unwinding on traps or process
termination. Raw allocation still requires enough available memory.

### Buffer structs with a release declaration

Use a single `i64` field to name the buffer owned by a scratch resource:

```ax
struct Buffer release mem_free { ptr: i64 }

fn read_back(n: i64) -> i64 {
    let aff buf = Buffer(ptr: mem_alloc(8))
    store64(buf.ptr, 0, n)
    load64(buf.ptr, 0)
}
```

The compiler checks the field name and erases the wrapper before code
generation. The allocation joins the same reverse release order as other
scratch buffers. Construct it only in the opening `let aff` bindings with
a fresh literal-sized allocation. Use `buf.ptr` only as the buffer argument
of a checked load or store. This form supports `mem_free` alone; arbitrary
release functions, additional fields and transferring the wrapper are
unsupported.

```artex
// Builds with the collector linked in: AX_GC=1 scripts/ax build tooling_2.ax
fn main() -> i64 {
    var i := 0
    var keep := 0
    while i < 1000 {
        let tmp = [i, i + 1, i + 2]
        keep := keep + get(tmp, 1)
        i := i + 1
    }
    print(keep)
    0
}
```

*Snippet: `snippets/tooling_2.ax`*

`AX_GC=1 scripts/ax run docs/reference/snippets/tooling_2.ax` prints `500500`.

Exit status of a built program:

```artex
// main's i64 result is the process exit code.
fn main() -> i64 {
    print("exiting with 3")
    3
}
```

*Snippet: `snippets/tooling_1.ax`*

`scripts/ax run` prints `exiting with 3` and exits with status 3.

## Native or interpreter

`ax build`, `ax run` and `ax test` compile natively unless some effect region cannot be (the
rules are in [effects](effects.md)); then the whole program or test unit runs on the
interpreter, typically 100 to 2,000 times slower, and the driver prints one line naming the
region, the construct that forced it with its position, and the reason:

```artex
// A program the native tier hands to the interpreter: `Both` resumes twice, so its body runs again for every resume, and `put`
// stores through a parameter: native code cannot see that the buffer is one of this run.
effect Choose {
    gr[2] choose() -> i64
}

handler Both for Choose {
    choose() => {
        let a = resume(1)
        let b = resume(2)
        a * 10 + b
    }
}

fn put(p: i64, v: i64) -> i64 {
    store64(p, 0, v)
    load64(p, 0)
}

fn main() -> i64 {
    let t = with Both {
        let p = mem_alloc(8)
        put(p, choose())
    }
    print(t)
    0
}
```

*Snippet: `snippets/tooling_3.ax`*

`scripts/ax run docs/reference/snippets/tooling_3.ax` prints:

```
note: not AOT-native — this program runs on the dynamic tier (the embedded interpreter, typically 2-100x slower): the `with Both` block in `main` — handler `Both` resumes in non-tail position or more than once, so its body runs again for every resume, and native code must see that no run stores to raw memory from before it; the call to `store64` (reached through `put`): `store64` can touch raw memory that existed before the handler was installed (at docs/reference/snippets/tooling_3.ax:16:5)
12
```

`scripts/ax check --native docs/reference/snippets/tooling_3.ax` lists every cause without
building (exit status 1; 0 and `ok: ... compiles natively` for a native program):

```
not native: docs/reference/snippets/tooling_3.ax would run on the dynamic tier (interpreter); 1 construct(s) prevent native compilation:
  - the `with Both` block in `main` — handler `Both` resumes in non-tail position or more than once, so its body runs again for every resume, and native code must see that no run stores to raw memory from before it; the call to `store64` (reached through `put`): `store64` can touch raw memory that existed before the handler was installed (at docs/reference/snippets/tooling_3.ax:16:5)
```

`scripts/ax build --native-only docs/reference/snippets/tooling_3.ax` (or `AX_NATIVE_ONLY=1`)
prints the same cause as `error: this program is not AOT-native and --native-only forbids the
interpreter fallback: ...` and exits with status 1.

## The two backends

The compiler turns a program into LLVM IR, and a *backend* turns that into machine code. On x86-64 Linux the
default is our own, written in Artex ([ADR-0212](../adr/0212-our-own-backend-for-fast-builds.md)). For a program that has to
be fast, `--release` (the same as `--backend=llvm`) uses LLVM's optimizer ([ADR-0219](../adr/0219-no-c-compiler-on-linux.md)):

```bash
scripts/ax build program.ax
scripts/ax build --release program.ax
AX_BACKEND=llvm scripts/ax test program_tests.ax
```

- No C compiler and no linker runs with either. `--backend=llvm` needs `opt` and `llc`, version 17 or newer
  (the package `llvm`).
- Our own backend builds a small program in about 10 ms. It has no optimizer: in the
  [benchmarks](../../bench/results/2026-12-27-12942a4.md) its programs take 1.3 to 2.5 times as long as optimized ones, and
  3.5 and 4.7 times in `intloop` and `enum_interp`, whose hot loops the optimizer rewrites.
- Output, error messages and exit status are the same. A program with undefined behaviour, such as a raw
  load outside its block, can differ, as it can between two settings of one compiler.
- What our backend cannot compile it refuses, with the line of IR, and the build fails; it does not fall back to
  the other one.
- An executable has fixed addresses, contains the whole runtime (about 110 KB; 6 MB with the interpreter) and has
  no debug information.
- On Apple Silicon our backend writes arm64 code and our own linker writes the signed file (ADR-0222, ADR-0224). No
  Xcode tools are used.

`scripts/rebuild-native.sh` builds `axc` itself with our own backend, and then once more with `opt` and `llc` where they are
installed: that one is about 1.5 times faster and is the `axc` you use (`AX_AXC_OPT=0` leaves this out). The very first build runs the checked-in seed with LLVM's
`lli`. `--dev` builds `axc` from source in a few seconds, for work on the compiler. It checks nothing: run
the full `scripts/rebuild-native.sh` before a commit.

`scripts/ax-own-test.py` compares the two backends over the snippets, demos and benches of this repository.

## Diagnostics

Every compile error carries a stable code, a position and a caret, and often a `help:` line:

```
error[AX0005]: type error in `double`: ...
 --> file.ax:7:11
  |
7 |     print(double("five"))
  |           ^
```

| Code | Meaning |
|---|---|
| AX0000 | uncategorised (for example an `if` used as a value without `else`) |
| AX0001 | lexical error: a byte that begins no token |
| AX0002 | parse error (including a malformed `where` refinement) |
| AX0003 | unbound variable (including a name in a `where` that is not a parameter), or a capitalised name, in an expression or a pattern, that no constant, struct or variant has |
| AX0004 | unbound function |
| AX0005 | type mismatch (also non-exhaustive enum `match`, no such field, `List`/`Dict`/function-type and arity mismatches, an out-of-range narrow-int literal, wrong builtin arity) |
| AX0006 | return type mismatch (also a `-> Never` function that can return) |
| AX0007 | visibility: the name exists but is not `pub` |
| AX0008 | name not imported |
| AX0009 | duplicate definition |
| AX0010 | effect row violation (also an operation that reaches `main` with no handler) |
| AX0011 | strict parameter row violation |
| AX0012 | failure-precondition violation |
| AX0013 | usage-grade violation (`lin`, `aff`, `ghost`, `gr[n]`): used the wrong number of times, or passed, stored or rebound where its uses cannot be counted |
| AX0014 | defect bound exceeded |
| AX0015 | fault in the fields of a struct or a variant (missing, unknown or duplicate name, or names and positions mixed) |
| AX0016 | structure/instance fault |
| AX0017 | capitalised binder |
| AX0018 | `var`/`:=`/`let` rebinding rule broken |
| AX0019 | `break`/`continue` outside a loop, or a loop used as a value |
| AX0020 | range outside a `for` header |
| AX0021 | lambda captures a `var` |
| AX0022 | loop invariant not established or not preserved |
| AX0023 | ambiguous bare name imported from two modules |
| AX0024 | pipe misuse |
| AX0025 | directed-perform receiver is not a capability, `with` names an undeclared handler, or a handler is for the builtin `IO` |
| AX0026 | a type name that two modules declare, and nothing says which is meant |
| AX0027 | handler clause resumes more or fewer times than the operation allows |
| AX0028 | operation multiplicity and result type disagree |
| AX0029 | multi-shot operation with more than three arguments |
| AX0030 | integer literal beyond the 63-bit range |
| AX0031 | an effect operation has the name of a builtin that no handler can stand in for (for example `push`, `sys_exit`), or a macro makes a function named like a symbol of the runtime |
| AX0032 | a value born in a `region` escapes it |
| AX0033 | the allocation-row rule (`performs !Alloc`) |
| AX0034 | a proof-authoring rule: a `pure fn` that is not pure, an impure call in a predicate or `assert`, a lemma used as a value, a recursive lemma without `decreases`, a `spec fn` called from run-time code, an `unfold` the rules refuse ([verification](verification.md)) |
| AX0035 | a restricted program can reach a builtin it may not use (`ax check --restricted`) |
| AX0036 | a constant that breaks a rule ([bindings](bindings.md#constants)) |
| AX0037 | a macro that breaks a rule ([macros](macros.md)) |
| AX0038 | an `artex.pkg` that breaks a rule ([packages](modules.md#packages)) |

`ax explain AXnnnn` gives the longer text. Run-time deaths are not coded; they print
`error: ...` and, where the position is known, the source line with a caret. Examples:
`error: integer overflow in `+` ...`, `error: index 7 out of bounds ...`,
`error: key "b" is not in the dict ...`, `error: no `match` arm matched ...`. A run-time
death exits with status 1, except `panic(..)` and a failed `assert(..)`, which exit with
status 101 ([control](control.md)).

A few `ax explain` texts are out of date (the compiler's behaviour is what these pages
describe):

- `AX0018` advises `var x = ..`; the language requires `var x := ..`.
- `AX0019` says a value on `break` is "reserved for `loop`"; there is no `loop` keyword.
- `AX0030` says an over-large literal was "formerly a silent wrap"; that is history. A literal
  beyond the range is still `AX0030`, and arithmetic that leaves the range now dies at run time.
- `AX0013` mentions a "relevant" grade that does not exist and does not list the escape
  refusals ([grades](grades.md)).

## Not yet available

- A package manager: `artex.pkg` declares no dependencies.
- Debugger, profiler, or coverage verbs.
- A flag to force the interpreter tier for `ax run` (`--native-only` forces the other way).
- Per-function fallback: when one region needs the interpreter, the whole program runs there
  (ADR-0166 records why).

*Design notes: ADR-0098, ADR-0099 (the native toolchain), ADR-0114 (formatter), ADR-0119 (collector tiers), ADR-0123 (language server), ADR-0181 (projects), ADR-0253 (linter).*
