# ADR-0263: The floor of the standard library

- Status: Accepted (2026-12-29)
- Date: 2026-12-29
- Tags: standard library, effects, binary data, files, processes, ADR-0191, ADR-0216, ADR-0242, ADR-0254, ADR-0255
- Beads: artex-30d9
- Design: `docs/design/std-for-real-programs-2026-12-29.md`, stages S0 to S2

## Context

Programs that read binary files, start other programs or talk to the system had to use `mem_alloc`, `store64` and `call3` themselves, and an error
lost its reason. Databases, HTTP and tools need a common base, and must agree on its types.

## Decision

### Binary data: `std::bytes`

1. **Two types.** `Bytes` never changes. `Buf` grows and can be changed in place. `done` moves the content of a `Buf` into a `Bytes` without a copy, and the
   `Buf` is empty afterwards, so nobody can change a `Bytes` through an old name.
2. **`Bytes` is a `Str` in a struct.** A `Str` may hold any bytes, never changes, and a cut of it is a view (ADR-0242). So reading and cutting need no raw
   memory and are `pure`, and text and data turn into each other for nothing. The struct keeps the two apart in types.
3. **A place outside stops the program**, as `s[i]` does. A decoder asks `fits` first.
4. **Eight bytes answer an `Option`**, because an `i64` has 63 bits.

### Shorter lists: one builtin

5. `list_cut(xs, n)` keeps the first `n` elements, in place. `truncate`, `clear` and `pop` in `std::list` are written with it, so the compiler, its three
   evaluators and both back ends learn one operation and not three. A place behind the end changes nothing, as in a slice.
6. **The prover assumed that lists only grow.** In a program with `list_cut` it uses no facts about lengths, and answers UNDECIDED where it needs one.

### System calls: `std::sys`

7. **An error is a number with a minus**, as in the kernel, and the numbers are those of Linux on both systems. A call with another result answers a
   `Result[T, i64]`. So a caller compares numbers and never asks what `errno` is by now. `why(e)` gives the words.
8. **No variadic C function is called.** On a Mac with an arm64 processor `open` and `fcntl` take the last argument from the stack, and `call3` puts it into a
   register. `__open` and `__fcntl` of the same library take registers.
9. **`statx`, not `stat`, on Linux**: its layout is the same on every processor.
10. **Programs start through `posix_spawnp`**, never through `fork` in library code: `fork` copies the page tables of a large process, and only few functions are
    allowed between it and `exec`. Descriptors are closed in the child, except those the caller lists.

### Reading and writing: `std::stream`

11. **One small effect, `Stream`**, reads, writes and closes a descriptor. Files, pipes and sockets share it, so that a scheduler can later be a third
    handler for all of them (ADR-0255). Opening things belongs to other effects.
12. **An error stays in the reader or writer** and is asked for once, at the end, as in Go's `bufio`. A `Result` for each line would cost a cell and a `match` in each loop.
    The price: a program can forget to ask `problem(r)`.
13. **Every piece has a limit**, 16 MB unless changed.

### Files: `std::fs`, `std::path`, `std::fake`

14. **Files are an effect, `Fs`, with eight operations.** What changes names is one operation with an enum (`fs_change(Rename(a, b))`), since a row lists operations
    and a handler has a clause for each. The easy functions are written over them once, for every handler.
15. **An error carries what was tried**: `Error(code, what)`. "no such file or directory" without the path helps nobody.
16. **`replace` is a function of its own.** It writes a file beside the old one, waits for the disk, renames, and waits for the directory. `write` does none of that and says so.
17. **The disk in memory is tested against the real one** with the same random operations. That found a fault in `replace` on a link that leads to itself.
18. **Handlers for tests are a module of their own**, `std::fake`, because a program carries the clauses of every handler it can name (53 KB here).
19. **`remove_all` refuses** the root and names that end in `.` or `..`. The tests ask this only of the disk in memory.
20. **Paths are text** and no type of their own. `inside(root, name)` is the function for names from outside.

### Programs: `std::process`

21. **Arguments are a list**; there is no function that takes a line for a shell.
22. **`run` feeds and hears at the same time**, with `poll`, so full pipes cannot stop both sides. Output has a limit.
23. **A time limit ends the whole process group.** Ending the first program alone leaves its children, and they hold the pipe open.
24. **SIGPIPE is off only while `run` works**, and set again afterwards.

### Arguments: `std::args`

25. **A table of values**, not a struct with annotations: the language has no generators yet. Names in the table are text, so a wrong name is found when the program runs.
26. **`parse` prints nothing and ends nothing.** Only `parse_or_exit` does, and its name says so.

### Log and encodings: `std::log`, `std::encoding`

27. **`Log` has one operation**, which takes the whole record. Levels and fields are data, so a handler of one clause can count, drop or forward.
    `LogFields` performs the operation again with more fields, and the log around it gets it: no logger is passed from function to function.
28. **Lines cannot be forged**: control characters in messages and values are escaped.
29. **Decoders are strict.** Base64 has one spelling for each value, so a token cannot be changed and still be accepted. CSV refuses stray quotes and names the line.

## Alternatives

| Way | Why not |
|---|---|
| one type that can be changed, with cuts that share it, as in Go | a write through one name changes the other; a cut is a view in one build and a copy in another (ADR-0242), so the build would decide what a program prints |
| a list of numbers | 8 bytes for each byte, and a loop for each copy |
| reads that answer an `Option` each | a cell for each number read, and code that nobody can read |

## Consequences

- Reading four bytes takes about 5 ns and cutting 17 ns.
- Ten new modules: `bytes`, `sys`, `stream`, `path`, `fs`, `process`, `args`, `log`, `encoding`, and `fake` for tests. A program that uses none of them is as large as before.
  One that reads a file through `std::fs` is about 68 KB larger than one that prints a line.
- **What a handler answers lives where the handler was installed** (ADR-0153, row 15). With `AX_MEMORY=manual`, a loop that opens a region for each round and reads a file in it
  keeps each content until the end, because `with Files` stands outside the loop. With the collector memory stays flat.
- `with Files { with Streams { with Programs { .. } } }` in `main` is long. A function `run(f)` that installs all three works only when `f` performs nothing else; anything more
  sends the program to the interpreter, so there is none yet.
- `accept` and `poll` in `std::net` no longer end a server.
- Nothing here was run on a Mac by its author; the paths for it are written from the headers of the system.
