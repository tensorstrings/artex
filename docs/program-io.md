# The program-level IO and death floor

What a plain Artex *program* — as opposed to the compiler or a library — reaches for when it
writes output, reads input, or gives up. Landed by artex-msvc.59 / .61 / .56 (+ .93 for the
interpreter tier). The reference manual now covers the same ground
([control](reference/control.md), [stdlib](reference/stdlib.md)); where the two differ, the manual is newer.

Everything here works **identically on both tiers** — the AOT native binary (`ax run`,
`ax build`) and the interpreter (`axc interp-run`, the `ax run` fallback, the REPL) — except
the two differences named below (`assert`'s message evaluation, and what `argv` reads).

## Output — `print` and `eprint`

Both are **ambient `io` builtins** (ADR-0011): nothing to import, no effect row to declare.
They cannot be intercepted yet: `handler H for IO` is an error (`AX0025`) unless the program
declares its own `effect IO`. To capture or mock output, declare an effect with its own operation
names (`effect Console { say(s: Str) -> i64 }`), perform that, and let one handler call `print`.

| call | fd | shape |
|---|---|---|
| `print(x)` | 1 (stdout) | renders `x` (any value, not just `Str`) + a newline; returns `x` |
| `eprint(x)` | 2 (stderr) | the same rendering, the same newline; returns `x` |

Both channels are raw, **unbuffered** `write(2)` — there is no stdio buffer anywhere in the
runtime. Two consequences worth knowing: output appears in true program order (stdout and
stderr interleave exactly as written), and **nothing ever needs flushing** before an exit or a
death — whatever was printed is already out.

There is no newline-free output primitive yet.

## Death — `panic`, `assert`, `exit`

These are the ε/Panic remainder of VISION §2.3: an **abort**, not an effect. The effect row is
the *recoverable* error channel (a handler resumes or aborts it); `panic` is what is left when
nothing can be recovered. They are builtins, in `print`'s ambient row.

| call | exit code | stderr |
|---|---|---|
| `panic(msg: Str)` | **101** | `error: panic: <msg>` + the source position |
| `assert(cond: Bool, msg: Str)` | **101** when `cond` is false | `error: assertion failed: <msg>` + the position, and both sides when `cond` is a comparison |
| `assert(cond: Bool)` | **101** when `cond` is false | as above, with an empty message |
| `exit(code: i64)` | `code` | nothing |

**101 is Rust's panic convention**, adopted deliberately so a shell wrapper can tell a panicking
Artex program from an ordinary nonzero exit.

The death message is **positioned** — it carries `--> file:line:col` and a caret at the call
site, rendered by the same ADR-0148 machinery the check-time diagnostics use, so a standalone
binary and the interpreter print byte-identical text for the same death:

```
error: panic: boom
 --> prog.ax:3:5
  |
3 |     panic("boom")
  |     ^
```

`assert` returns its condition when it holds, so it composes in expression position. One tier
difference, named rather than hidden: the native emitter builds `assert`'s message inside the
cold death block (a passing assertion allocates nothing), while the interpreter evaluates
arguments before dispatch — a message expression with **side effects** runs on the interpreter
even when the assertion passes. Write pure messages.

## Input — `read_line`, `read_line_opt`, `read_all`

`read_line()` is the old builtin and keeps its type. It answers `""` **both** at end-of-input
and for a blank line, so a loop written against it stops at the first blank line and can never
detect EOF. **Prefer `read_line_opt`.**

```artex
use std::io::{read_line_opt, read_all}
use std::option::{Some, None}
```

| call | at EOF | on a blank line | on a line |
|---|---|---|---|
| `read_line_opt() -> Option[Str]` | `None` | `Some("")` | `Some(line)`, newline dropped |
| `read_line() -> Str` | `""` | `""` | the line, newline dropped |

A final line with no trailing newline is still `Some(line)`; the *next* call answers `None`.

`read_all() -> Str` returns the whole of stdin to end-of-input, newlines preserved exactly as
they arrived; empty input gives `""`. It reads in 64KiB chunks over the `read_n` floor, so a
pipe is fine.

Both readers are ordinary `std::io` functions over primitives that already existed — the EOF
fact was always carried by the runtime reader's one-byte NUL sentinel; it simply had no
user-facing spelling.

## Arguments — `argv`

`argv(i) -> Str` is the ambient builtin; out of range gives `""`. On the **interpreter** tier it
reads the *interpreter process's* argv (`argv(0)` is the `axc` binary, `argv(1)` the
subcommand), because there is no second process to read — the honest passthrough, not a
simulation.

## Files — `read_file`, `read_file_opt`, `path_exists`

`read_file(path) -> Str` reads the whole file. A path that cannot be opened **dies named and
positioned** on both tiers, exit 1 (ADR-0154 F2) — it used to answer `""` for a missing file
exactly as for an empty one. The total forms live in `std::io`: `read_file_opt(path) ->
Option[Str]` (`None` = cannot open, `Some("")` = an empty file) and `path_exists(path) -> Bool`
(the `open(2)` probe; a directory opens, so it answers `true`).
