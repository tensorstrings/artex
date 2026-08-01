---
status: accepted
---

# Native string ops: compiled code computes on boxed handles via runtime helpers

Compiled scalar code can now **operate** on strings, not just forward them: the core
string builtins (`len`, `concat`, `char_at`, `substr`, `ord`, `int_to_str`,
`str_to_int`) lower to calls to **registered C runtime helpers** that work on the boxed
`Str` for a handle and box any `Str` result. A function using only string *ops* (no
string literals) now compiles — e.g. a lexer's `char_at`/`ord` digit classifier runs as
native code.

## Context

ADR-0021 let strings cross the Boundary as opaque boxed handles, but compiled code could
only *pass them through* — any actual string operation made the function dynamic
(builtins aren't program functions, so its body wasn't lowerable). To compile the
compute-heavy parts of real string code (the self-hosted lexer's classification/scanning,
which is `char_at` + `ord` + comparisons + recursion), the compiled pole needs the string
ops themselves.

## Decision

- **A fixed table `STR_BUILTINS`** maps each native string builtin to its C symbol and
  arity: `len`→`artex_str_len`, `concat`→`artex_str_concat`, `char_at`→`artex_str_char_at`,
  `substr`→`artex_str_substr`, `ord`→`artex_str_ord`, `int_to_str`→`artex_int_to_str`,
  `str_to_int`→`artex_str_to_int`.
- **The runtime helpers** (`runtime.rs`, `extern "C"`) operate via the box scope: unbox
  the handle arg(s) to their `Value::Str`, do the op, box any `Str` result. They are
  declared external in the scalar module and registered on the engine (like the
  compiled→dynamic trampoline).
- **Classification admits them**: `expr_lowerable` accepts a `Call` to a string builtin,
  so a function using only string ops (and no string *literal*) is **compiled**; the
  codegen lowers such a call to `func.call @artex_str_*`.
- **Semantics match the interpreter** on the success path (char-indexed `len`/`char_at`/
  `substr`, codepoint `ord`, decimal `int_to_str`, trimmed `str_to_int`). On the error
  path (out of bounds / empty / unparseable) the helpers return an empty string / `0`
  rather than raising the interpreter's recoverable error — compiled code is expected to
  be guarded (as the self-hosted lexer is).

## Consequences

- A compiled `scan`/`is_digit` classifier counts digits in `"a1b2c3d"` → 3 using native
  `char_at`/`ord` — the self-hosted lexer's *logic* now runs as native code (no per-char
  trampoline into the interpreter).
- More functions cross the compile/dynamic line toward compiled: e.g. `size(s){ len(s) }`
  now compiles (it was dynamic).
- **Limits**: string **literals** in compiled bodies are still not lowerable (no literal
  pool yet), so a function that builds a literal (`concat("int:", …)`) stays dynamic; and
  collection ops (`list`/`push`/`get`) don't compile. Running the *whole* self-hosted
  lexer natively needs both — the remaining rungs before the depth wall is beaten in
  practice.
