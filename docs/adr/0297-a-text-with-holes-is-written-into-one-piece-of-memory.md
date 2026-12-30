# ADR-0297: A text with holes is written into one piece of memory

- Status: Accepted (owner, 2026-12-30); built
- Date: 2026-12-30
- Tags: memory, runtime, code generation, ADR-0188, ADR-0218, ADR-0261, ADR-0293
- Beads: artex-820.31, artex-820.33, artex-820.34

## Context

`"user-${id}: ${name}"` made a text for `id`, then the whole. Up to eight pieces were joined at once (ADR-0188); a longer text was made in steps, and each step was a text of its own.
The text of a number was needed once and never again. The default mode kept it until the program ended. In manual mode a correct program was told of a leak, because the program had no name for that text and could not free it.
`a + b` with two texts asked both values at run time what they are, and `a + b + c` made two texts.

## Decision

1. **A text of several pieces is measured, then reserved once, then written in place.** Numbers and Bools are written straight into it.
2. **The pieces run first, from left to right.** The runtime is called when the last one is done, and nothing of the program runs until the text is finished. So an effect in a hole, an abort, or a handler that goes on twice never sees a half-written text, and none can be left over.
3. **`a + b` of two texts is the same thing.** The type checker knows when both sides are texts, and then writes `concat(a, b)`. So a chain of `+`, with holes in it or not, is one text.

| Piece | What happens |
|---|---|
| constant, `Str` | copied to its place; an empty constant is dropped |
| `i64`, small integers, `Bool` | written in place |
| `f64` | its digits are made in a buffer outside the heap, which is given back at once |
| `Dyn` | an integer, a Bool or a text as above; anything else as the next row |
| list, struct, variant, dict | made a text where the hole stands, because a later hole can change the value |

| Mode | What is left when the text is finished |
|---|---|
| Owned (`AX_DROPS`) | nothing: the text of a list or a struct in a hole is freed behind it |
| Collected | nothing that is reachable. A collection can run while a text of a list or a struct is made, or when the one block is reserved; no text is unfinished at either moment |
| Manual | nothing: the same as with drops. The whole belongs to the program, which frees it once. `manual-debug` names the line of the text |
| the default, which never frees | the text of a list, a struct or a `Dyn` float in a hole. Of a number, nothing |

## How

- A piece reaches the runtime as the word it is. An integer, a Bool and a text can be told apart by that word, so one function takes any mix: `ax_rt_cat2`, `3`, `4` and `8` in `rt.ax`. When the program knows that every piece is a text, nothing has to be asked: two use `ax_concat`, more use `ax_rt_txt4` and `ax_rt_txt8`.
- With more than eight pieces the program adds up the lengths (`ax_rt_len8`), makes the text, and has it filled (`ax_rt_put8`), eight pieces at a time.
- The type checker writes the type of a number or a Bool into its hole, and drops the `to_str` of a text. A hole of unknown type goes through `ax_rt_shown`.
- Lists, structs and dicts are shown by the same code. It measures the whole value and writes it once. Before, each element made two texts, and a list of n elements copied n² bytes.
- An `i64` can hold a machine word, such as an address. Its lowest bit is set before it is passed, so that it is shown as a number and never read as a text.
- The runtime's own messages use the same functions.
- LLVM is told which machine it compiles for. Without that, LLVM 22 took it that there is no `memcpy`, and the runtime copied every text byte by byte.
- What only runs before the runtime ends a program, and a few functions whose time does not show, are compiled as small as can be (`llvm_object`). That pays for the new functions.

## What it costs

Median of seven runs, our own backend, processor time. Other work kept the machine busy, so differences under a tenth say nothing. The memory is the peak in the default mode.

| Program | time before | after | with drops, before | after | memory before | after |
|---|---|---|---|---|---|---|
| 5 million `"k${i}"` | 0.12 s | 0.11 s | 0.22 s | 0.20 s | 308 MB | 156 MB |
| 2 million lines with two integers, a name and an `f64` | 0.29 s | 0.29 s | 0.35 s | 0.31 s | 496 MB | 170 MB |
| 3 million `a.n + b.n + "/" + a.n` | 0.19 s | 0.07 s | 0.18 s | 0.07 s | 438 MB | 164 MB |
| 3 million `s := s + "ab"` | 0.18 s | 0.07 s | 0.16 s | 0.05 s | 372 MB | 372 MB |
| `dict_str` (25 runs) | 0.96 s | 0.92 s | 1.01 s | 0.98 s | 279 MB | 157 MB |
| `strbuild` | 0.32 s | 0.32 s | 0.18 s | 0.18 s | 39 MB | 39 MB |

- 300 copies of a text of 1 MB: 0.26 s before, 0.14 s after.
- A short text of three to eight pieces that are all texts takes 3 or 4 ns longer than before on a quiet machine (0.077 s for 3 million before, 0.091 s after). Functions without that cost would make every program 4 KB larger.
- A million rounds that show lists, structs and a `Dyn` float used 0.9 GB with drops, and use 2 MB now.
- Every program holds the whole runtime, used or not, as before. The runtime is 256 bytes larger (0.3 %), and small programs keep their size. The ledger is 4 KB smaller (1.4 %), with drops 11 KB (3.4 %).
- In manual mode, and where no LLVM is installed, the runtime is our own backend's. It is 2.6 KB larger there, and a program in manual mode is 4 KB larger.
- `axc` is 0.4 % smaller, compiles itself in the same time or a little less, and with 2 % less memory.

## Found on the way

- `manual-debug` stopped a correct program when the body of a handler read a variable from outside: it took the runtime's own frame for a wrong address.

## Not covered

- A part of a text in a hole, `"${s[2:5]}"`, still makes a small cell that points into `s`.
- A text without a name that something other than a text or a `print` reads, such as `len(a + b)`, is not freed in manual mode. `manual-debug` lists it.
- The runtime is not cut down to what a program uses.
