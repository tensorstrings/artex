# ADR-0248: The prompt is a program that grows

- Status: Accepted
- Date: 2026-12-28
- Tags: tooling, interpreter, ADR-0123, ADR-0198, ADR-0247
- Beads: artex-msvc.85

## Context

Since ADR-0247 `ax` alone opens the prompt, so it is the first thing a newcomer sees. It read one line with the terminal's own
editing: cursor keys left `^[[D` in the text. `let` and `var` were forgotten, names from `use` were not found, a loop showed a
stray `0`, internal texts reached the user, and an unfinished definition ended the session.

## Decision

1. **A session is source text plus values.** Definitions and imports are text in front of every entry. Variables are a list of
   values that the entry's function takes as arguments and gives back with its result. Nothing runs a second time, and a value
   keeps its identity: two names for one list still name one list.
2. **An entry is resolved like a file of the working directory**, through the overlay of the language server (ADR-0123). Imports,
   macros and error places come from the code that `ax run` uses.
3. **The parser says where a statement ends** and whether the text ends in an expression. Its value is shown; a loop, an
   assignment, a `let` and a `print` show nothing.
4. **The prompt runs what types alone would refuse.** It stops for syntax, for an import that fails, and for a name that nothing
   defines. Every value's type is checked where it is used, as on the interpreter everywhere.
5. **`let` can be given again** in a later entry. Within one entry the rules of the language hold. A `var` that the entry does not
   assign is a `let` in it, so a lambda may capture it and takes its value.
6. **Editing is written in Artex** (`lineedit.ax`): raw mode through `tcgetattr` and `cfmakeraw`, one redraw for each key. The
   terminal is raw only while a text is edited. There is no readline to install or link.
7. **Enter runs a complete text and goes on otherwise.** Alt+Enter and Ctrl+J always make a new line. Shift+Enter does too in
   terminals with the kitty keyboard protocol or xterm's `modifyOtherKeys`, which the prompt asks for; others send the same byte
   as for Enter, and nothing can tell them apart.
8. **The session runs in a process of its own.** When a signal ends it, a new one starts with the definitions.

## Consequences

An entry takes about 3 ms. Every entry parses the definitions again; that is well below what a person notices for the sizes a
prompt sees.

Ctrl+C during a run costs the variables. Keeping them needs an interrupt check in the evaluator.

`scripts/prompt-smoke.py` presses the keys at a pseudo-terminal and compares the screen, and runs a session from a pipe. It is part
of `native-smoke`.

Not done: a search in the history (Ctrl+R), colours, completion of fields.
