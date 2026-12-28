# ADR-0247: A familiar command line

- Status: Accepted
- Date: 2026-12-28
- Tags: tooling, projects, ADR-0181, ADR-0219
- Beads: artex-61te

## Context

`ax build f.ax` wrote `f` and `f.ll` beside the source and offered no other place. In a project that meant build products
between the source files. An optimized program needed `--backend=llvm`, a name that says how and not what for. There was no
way to run a program without leaving files, no way to run a line of code, no `--version`, and no help for one command.

People who come to Artex know cargo, gcc and python. Where Artex does the same thing, it should answer to the same words.

## Decision

1. **`-o PATH`** for `build` and `run`, as in gcc, rustc and go. Only the program is written there. It is built beside `PATH`
   under a name of its own and then moved, so a `PATH.ll` of the user stays, and a running copy is replaced and not damaged. A path
   that ends in `.ax` is refused.
2. **`--release`**, also `-O` and `-O2`, for `build`, `run` and `test`: the program is made by LLVM's optimizer. It is the same as
   `--backend=llvm`, and an explicit `--backend` wins. LLVM must be installed; the error says so.
3. **A project's programs go to `target/debug/<name>` and `target/release/<name>`**, as with cargo. `target` gets a `.gitignore`
   of its own, so an older project needs no change.
4. **`ax f.ax args`** builds, runs and removes what it built, as python runs a file. A first word that ends in `.ax` or has a `/`
   is a program; no command has such a name. All that follows belongs to the program.
5. **`ax -c 'code' args` and `ax - args`** do the same with a piece of code and with standard input. Code without a `main` is taken as the
   statements of one, after any `use` items. The code acts as a file in the working directory, so it can import the modules there.
6. **`ax` alone** is the prompt at a terminal, and `ax -` when its input is a pipe or a file.
7. **A first line `#!/usr/bin/env ax`** is a comment.
8. **`ax --version`** prints the commit and its date. There are no releases yet, so there is no number to print.
   `ax help CMD` and `ax CMD --help` print the part of `ax help` about that command.

What worked before keeps its meaning, with three exceptions: `ax` alone printed the help, a project's program was beside its
entry file, and `ax CMD --help` was an error.

## What was not done

- `ax build f.ax` with a file and no `-o` still writes `f` and `f.ll` beside the source. gcc would write `a.out`; rustc and go
  use the file's name in the working directory. A change would break scripts and gain little now that `-o` exists.
- Options of `ax run` stand before the file. `--release` after it is the program's. `--native-only` and `--backend=..` are still
  taken from both places, as before.
- `-c` and `-` compile. The interpreter would start no faster: a small program takes about 10 ms to build.
- `gcc`'s `-c`, `-S` and `-l` have no counterpart: a program is built as a whole. `ax emit` prints the LLVM IR.

## Consequences

`ax f.ax` takes about 27 ms for a one-line program, and `ax run f.ax` 19 ms. The difference is the directory for temporary files
and a second process. `scripts/cli-smoke.sh` and `scripts/project-smoke.sh` test all of this, for a checkout and for an
installed package.
