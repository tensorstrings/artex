---
status: accepted
---

# A float value model for the self-hosted tier: boxed IEEE floats + runtime float builtins

The self-hosted language has **no floats** — the lexer has no float literal, the value model is
integer/string, and `eval.ax` does everything through `as_i` (integer coercion). Adding real
(IEEE, inexact) floats is a prerequisite for `f32` arrays (`artex-ypp.4.3`) and for the language's
inexact numeric tier (the defect-graded complement to exact `Rational`, ADR-0044). A float is a
**boxed IEEE `f64`** (a heap cell, low-bit-0 pointer, like `Str`/`List`); float **arithmetic is
runtime builtins** (`fadd`/`fsub`/`fmul`/`fdiv`/`flt`/`ftoi`/`itof`), because `eval.ax` — being
Artex — has only i64 arithmetic and cannot itself compute `f64 + f64`.

## Context

- The `.ax` lexer's `lex_number` emits `int:<digits>`; there is no float token. The `AV` value model
  is `AVInt`/`AVStr`/`AVData`/`AVList`/`AVMap`/`AVClosure` — no float. `eval.ax`'s arithmetic is
  `AVInt(as_i(a) op as_i(b))` throughout.
- The host `Value` enum has `Int`/`Rational`/`Bool`/`Str`/... — **no scalar float**. `f32` exists
  *only* inside `Vec<f32>` array buffers, built via the Rust `buffer(..)` API and passed across the
  TypedRegion boundary — never from `.ax` source. So even the host can't write an `f32` literal.
- `Value::Rational` (ADR-0044) is the template: a boxed non-fixnum numeric that flows through
  arithmetic. Floats are its **inexact** sibling — the "defect grade" numeric.
- Crucial constraint: **`eval.ax` is Artex** (i64-only), so it cannot perform float math. Float ops
  must be runtime-provided builtins the interpreter *calls*, exactly as it calls `str_concat`/`len`.

## Decision

**1. A float is a boxed IEEE `f64`.** Runtime representation: a heap cell (host `Value::F64(f64)`;
native `runtime.c` `T_FLOAT = 6`, a `{tag, double}` cell), referenced by a low-bit-0 tagged pointer —
identical in shape to `Str`/`List`. The scalar is `f64`; `Array[f32,N]` narrows to `f32` on store
(`artex-ypp.4.3`). Distinct from `Int` (fixnum) and `Rational` (exact).

**2. Float arithmetic is runtime builtins.** `fadd`/`fsub`/`fmul`/`fdiv`/`flt`/`fle`/`feq`, plus
conversions `itof` (i64→f64) and `ftoi` (f64→i64, truncating), provided by each runtime (host
`runtime.rs`, native `runtime.c`, and the native tier can inline the LLVM `fadd`/`sitofp`/`fptosi`).
`eval.ax` (and the compiled tiers) route a `+`/`*`/… whose operands are floats to these builtins —
either by a runtime tag check in the interpreter, or (compiled) a type-directed dispatch like the
array rewrite (ADR-0051). The operator surface (`a + b` on floats) is preserved.

**3. `.ax` surface + AST.** The lexer recognizes a float literal (`<digits> "." <digits>`) and emits
`float:<text>`; the parser produces an `AFloat` AE node carrying the literal (parsed to bits at
build, or the text handed to `itof`-style construction). `AV` gains `AVFloat` (payload: the f64 bits
as an i64, or a boxed-float handle).

**4. Exactness posture (ADR-0044).** Floats are the **inexact** numeric — a nonzero defect grade;
exact `Rational` stays the defect-0 field. An `Int`/`Rational` in a float context widens to `f64`
(an inexactness-introducing cast, gradeable later). This ADR adds the value + ops; the grade
integration is a follow-up.

## Slice breakdown (child tracer bullets)

- **Slice 1 — interpreter:** lexer `float:` literal + `AFloat` AE + host `Value::F64` + float builtins
  (`fadd`/…/`itof`/`ftoi`) + `eval.ax` routing float `+`/`*`/… to them. Tracer: `ftoi(1.5 + 2.5)` → 4,
  `ftoi(3.0 * 2.5)` → 7, via the interpreter (`run_program`).
- **Slice 2 — bytecode:** `emit.ax` + the VM emit/execute the float ops (a `float:` const + float
  opcodes or builtin calls). Same tracer through `run_compiled_checked`.
- **Slice 3 — native:** `runtime.c` `T_FLOAT` cell + float builtins; `llvm.ax` lowers float literals
  and ops (LLVM `fadd`/`fmul`/`sitofp`/`fptosi`). Same tracer through `compile_ll` → clang.
- **Slice 4 — typeck/grade:** a `Float`/`f64` type in `typeck.ax` (int widens to float); an inexact
  defect grade (ADR-0044) as a later refinement.
- **Slice 5 — `Array[f32,N]` (closes `artex-ypp.4.3`):** raw f32 buffers over the systems layer
  (`load_f32`/`store_f32` + narrowing `f64`→`f32`), elementwise `fadd`/`fmul`, **differential against
  the host's pure-Rust f32 array stand-in** — the first host-comparable numeric result off Rust.

## Consequences

- **Cross-cutting but incremental.** Each tier is a slice; the interpreter tracer (Slice 1) proves the
  representation before the compiled tiers and typeck follow. The compiler's own source uses no floats,
  so the bootstrap fixpoint is untouched throughout (the new lexer/AST/builtins are additive).
- **`eval.ax` stays i64-pure.** Float math never enters the Artex interpreter's own logic — it is always
  a runtime builtin call, keeping the self-hosted compiler integer-only while the *language* gains floats.
- **Unblocks `ypp.4.3`** (Slice 5) and gives the language its inexact numeric tier (ADR-0044).

## References

- ADRs: 0035 (fixnum tagging — why a float must be boxed), 0044 (exactness as a defect grade — floats
  are the inexact sibling of `Rational`), 0051 (arrays / the type-directed dispatch template), 0050
  (the systems layer Slice 5's f32 buffers build on).
- Beads: the float-value-model epic + its slices; `artex-ypp.4.3` (f32 arrays, becomes Slice 5);
  `artex-7d1` (host-side f32/array value model).
