# ADR-0220: Every failure has a name, a full stack included

- Status: Accepted
- Date: 2026-12-27
- Tags: runtime, diagnostics, tiers, ADR-0139, ADR-0148, ADR-0152, ADR-0159, ADR-0169
- Beads: artex-pygq, artex-dqon, artex-djkt, artex-msvc.44

## Context

A program that goes wrong must stop with a named error and a source position, the same on every way to run
it: clang, the own backend, `eval.ax` and `prep.ax`. Some deaths did not:

- A recursion that filled the stack was a bare `SIGSEGV`, exit 139.
- Natively, a field read past a tuple's end, a `let (a, b)` on another value and a function value called with
  the wrong number of arguments had no position, and the last one had other words.
- A call through a local name that held no function died natively. The interpreters called a function, builtin
  or operation of that name instead.
- A program built with the interpreter inside had no positions at all.
- `for x in v` tested `v` as the operand of `len`, so an empty Str or dict was walked without a word.

## Decision

1. **A full stack.** `main` calls `ax_rt_stk_on` of the runtime once. It puts a handler for the memory fault
   signal on a stack of its own (64 KB, static). A fault whose address lies between 64 KB below and 1 MB above the stack pointer
   is the stack running into its end: the handler prints `error: the stack is full: the calls are nested too
   deeply` and exits with 1. For everything else, a signal sent by another
   process included, it raises the signal again with the handler already off, so the program ends as it did before. A
   call costs nothing. The interpreters are part of `axc`, which links the same object, so they have it too.
2. **No function and no place in that message.** Finding them needs a table of all functions with their
   addresses. That table would grow every program and keep functions that the linker drops.
3. **A position is one constant argument.** `ax_rt_field` and `ax_rt_callee` take it (ADR-0223 says what it
   is). Only the death reads it. `ax_rt_callee` replaces the two calls that
   a call of a function value had, so that path has one call less.
4. **A local name wins over everything**, whatever it holds. A call through it either calls the function it
   holds or dies, after its arguments, on every tier. Loops, literals, `${..}`, slices and regions become calls
   of builtins such as `len` and `push`, and these must not go to a local. So `local_marks` (`shadow.ax`) adds a
   byte that no source name holds to each local with such a name, on the tokens, before the parse. The calls
   the parser makes keep the plain name, and messages leave the byte out.
5. **An embedded program carries its places**: the path and length of each module, and the text of a module
   whose names were rewritten. The sources need not be there when it runs.
6. **A `for` has its own test**: a List or an f32 array. It takes the place of the test of `len`, and there is
   none when the kind is known. The checker refuses the other types.
7. **The result of `main` is a status.** An integer or a Bool is one. Any other value is dropped, exit code 0.
   It is not printed: a `main` that ends in `print(..)` printed its text twice.
8. **`axc interp-run` refuses a builtin called with the wrong number of arguments**, with the words of the
   check. The rest of the types stay unchecked there.
9. **A lambda in a typed `let` or `var` must have the argument count of the declared type.** Only the count is
   checked: a function type there is still `Dyn` to the checker.

## Consequences

- A stack overflow exits with 1, not 139. A debugger still stops at the fault first.
- `scripts/ax` lifts the stack limit for the compiler. *Changed 2026-12-27 (artex-kzv3):* the program itself
  ran with that limit too, and an endless recursion took memory until none was left. `ax run` and `ax test`
  now start a native program with the limit of the caller, kept in `AX_STACK`, so it ends as it does without
  `ax`. A program on the interpreter gets at least 1 GB, because each call takes more there.
- Only the main thread has the second stack. In another thread a full stack is still a bare signal.
- A program that passed a non-integer through `main` to have it printed must call `print`.
- `ax_field_chk`, `ax_closure_fn` and `ax_closure_chk` are gone from the runtime.
- The handler has no constructor table, inline assembly or intrinsic, so `own.ax` compiles it like the rest of
  the runtime.
- The handler is hand-written IR with the C layouts of the two hosts, because an Artex function cannot have
  the C type of a signal handler yet. A new host needs its numbers.

## Alternatives

- **A stack of 1 GB from `scripts/ax`.** The C library then takes 1 GB of addresses for each thread too, and a
  library with 32 threads (OpenBLAS) fails under a limit on addresses.
- **Count the depth in every call.** It costs time in every call, and the limit would be a guess.
- **Compare the stack pointer with a limit at every entry.** The same cost, in code size too.
- **Walk the frames in the handler.** Programs keep no frame pointers, and unwind tables would grow them.
