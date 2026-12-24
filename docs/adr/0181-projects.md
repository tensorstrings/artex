# ADR-0181: Projects: `ax new`, and commands that find their project

- Status: proposed
- Date: 2026-12-24
- Extends: ADR-0064 (the `artex.pkg` unit-root marker)
- Bead: artex-dk2.2

## Context

`artex.pkg` marked the unit root and its content was ignored. Every command needed a file, so a
program outside this repository had no conventional start, and running its tests meant naming
each test file.

## Decision

1. **Manifest.** `artex.pkg` is lines of `key = value`. `name` is the project's name and `entry`
   its main file (default `main.ax`), relative to the manifest. Blank lines, `#` comment lines and
   the word `unit` are accepted, so existing markers are valid manifests. An unknown or repeated
   key is an error for the project commands: a misspelled `entry` must not select the default, and
   an older toolchain must not ignore a later key such as a permission policy (artex-dk2.3).
   Import resolution still asks only whether a non-empty `artex.pkg` exists.
2. **No file means the enclosing project.** `check`, `run`, `build`, `test` and `verify` without a
   file use the nearest non-empty `artex.pkg` at or above the working directory. All but `test` act
   on the entry and what it imports. `test` runs every `*_tests.ax` below the root, except in
   hidden directories and nested projects, continues after a failure, and fails if there are none.
   The working directory does not change. An argument that is present but empty is still a usage
   error, so `ax check "$unset"` cannot pass by checking something else.
3. **`--` separates program arguments** in `ax run [options] -- args`. The form with a file takes
   `ax run f.ax args` as well, and now passes them to native programs. Before, only a program that
   fell back to the interpreter received them.
4. **`ax new <name>`** writes a small project whose program runs, test passes and contract
   verifies. The name is a letter followed by letters, digits, `_` or `-`. The target must be
   absent or an empty directory.
5. **One path per command.** `project.ax` resolves the project and re-runs `axc` with the file
   spelled out as a relative path. Project mode adds no second implementation of any command, and
   each unit's memory is released before the next.

## Consequences

- `entry` and test paths are limited to letters, digits, `_`, `-`, `.` and `/`, because the rest
  of the driver passes file names to a shell unquoted. The directory above the project may have
  any name.
- `ax run -- f.ax` used to run `f.ax`. It now runs the project with the argument `f.ax`.
- A module that only a test imports is not covered by `ax check` or `ax verify` in a project; name
  the file to check it.
- Dependencies, versions and build settings are not part of the manifest.
