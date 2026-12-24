<!-- claude-opus-5.6 · 2026-12-24 · context: artex-05l.1. Code generation is trusted
     (docs/trust/trusted-base.md item 7), so a source proof says nothing about the executable. This
     ADR proposes a small typed core as the place to check a lowered program, records what the first
     step built, and separates the two claims such a check could be mistaken for. Not signed. -->

# ADR-0178: A typed core as the validation point before native emission

- Status: proposed. The core, its checker, its evaluator and the fixtures exist; the compile path
  does not use them.
- Date: 2026-12-24
- Beads: artex-05l.1 (this step), artex-05l.2 (the emitter boundary), artex-05l (epic)
- Builds on: ADR-0154 (checked arithmetic), ADR-0156 (the integer fast path needs proof), ADR-0138
  (the literal ceiling), ADR-0160 (Bool)
- Specification: [`docs/trust/typed-core.md`](../trust/typed-core.md)

## Context

`llvm.ax` walks the elaborated syntax tree and appends LLVM text. Whether an operator is checked,
guarded or raw is decided during that walk, from evidence held in a per-function dictionary. No
data structure exists between "the checker accepted this tree" and "this text goes to clang", so
there is nothing to inspect. `docs/trust/README.md` says so: nothing proves that the emitted code
implements the semantics the verifier models.

## Decision

1. **A core with explicit order, joins and guards.** Straight-line blocks with parameters, operands
   that compute nothing, forward edges only, and the traps an instruction tests written on the
   instruction. The first version has `i64`, `Bool`, eleven binary operators, return, jump and
   branch. No calls, loops, heap, floats, strings or effects.

2. **Closed blocks.** A block sees its own parameters and nothing else. The checker then needs no
   dominance analysis: one pass per block, and one comparison per edge. The cost is longer argument
   lists, which LLVM removes.

3. **Guards are data.** An instruction with the wrong guards is a malformed function (C06, C07). A
   forgotten check is thus something the checker can see, where today it is a missing line of text.

4. **Two claims, two names.** They must never share a word in a receipt or a verdict.

   | | Structural validation | Semantic preservation |
   |---|---|---|
   | Claim | this core function is well formed | this core function means what the source means |
   | Subject | one core function | a source function and a core function |
   | Evidence | `core_check`, on every function, every build | today: fixtures, on the inputs they run |
   | Catches | undefined registers, bad edges, type confusion, missing guards | swapped operands, wrong order, wrong arm |
   | Could become | what it is: a decision | a checked per-function certificate, or a proof about the lowering |

   A receipt may say "structurally validated: N functions" and "not validated: M functions". It may
   not say "validated" alone, or call either one "proved".

   There is a third gap. Neither claim covers the step from the core to LLVM text, or clang.

5. **`core_check` is small and stands alone.** `core.ax` imports nothing. `core_lower.ax` is
   untrusted and separate.

## How artex-05l.2 would hook in

The boundary is `ll_func` in `llvm.ax`, which emits one function from its record after
`elaborate`. The plan, in order:

1. **An opaque result.** Add `core_validate(f) -> CoreValid | reason`, where only `core.ax` can
   build a `CoreValid`. The core emitter takes a `CoreValid`, so an unchecked function cannot reach
   it by accident.
2. **Emit from the core, not beside it.** For a function in the subset, `ll_func` calls
   `core_lower`, then `core_validate`, then a new `ll_core` that writes the LLVM text from the
   blocks. Checking the core and then emitting from the tree as before would validate something
   that is not compiled. `ll_core` reuses the existing value-level helpers (`ll_addsub_chkv`,
   `ll_mul_chkv`, `ll_divmod_chkv`), so the trap text and position stay the same.
3. **Refusals stay visible.** `core_lower` already names what it does not cover. Those functions
   keep the present path and are counted by reason. A function that lowers but fails validation is
   an internal compiler error, never a silent fallback.
4. **Lower the elaborated tree.** Today's fixtures lower the tree straight from the parser. The
   emitter's tree also holds boundary casts (`@cast:`), which must be handled or refused.
5. **Bad units.** The hand-built functions in `core_tests.ax` become the test inputs for the
   boundary.
6. **The fixed point.** The compiler contains functions in the subset, so its own output will
   change. Land it for user units first (the `@smsrc` gate), measure, then turn it on for the
   compiler with a seed refresh as a separate change.

Calls come next. They need a table of signatures, and they end the "every run ends" property: the
evaluator would need a step limit. Loops need the same, and rule C09 would have to go.

## What the first step found

- On every fixture, the evaluator, the interpreter and the native binary agree on the value, or on
  the trap's kind, operator and position.
- **The emitter already drops one guard on evidence.** `ll_ltb_inc` emits `x + 1` without a check
  under a live `x < b`. The reasoning is sound, and a fixture covers it, but the core cannot
  express it: C06 would reject the instruction. Emitting from the core as it stands would put the
  check back in loops, where ADR-0154 and artex-hsa6.3 measured the cost. artex-05l.2 needs an
  answer to question 1 below before it covers loops.

## ADR-0059 and ADR-0070

ADR-0059 proposes one graded construct for usage, effects and dependency. This core uses none of
it and gives no evidence for or against it. Its one borrowed idea is the split between an
untrusted producer and a small check.

ADR-0070 matters at the next step in the bead's notes: one borrowed list crossing a resumable
effect. Its law says a resource's grade must allow the number of times a continuation can run.
Closed blocks suit that check, because every value crossing an edge is listed on the edge. That is
an expectation, not a result.

## Alternatives

- **Check the LLVM text.** It is what gets compiled, but by then a missing guard and a guard that
  was never needed look the same, and types are gone.
- **A nested expression core.** Closer to the source and shorter. Order and joins stay implicit,
  and those are what artex-05l.2 must check.
- **Dominance instead of closed blocks.** Shorter edges, a larger checker.

## Open questions for the owner

1. **Dropping a guard on evidence.** Should an instruction be able to say why a guard is absent (a
   branch fact, or a certificate `cert.ax` accepts), with the checker checking the reason? Or should
   the core always guard and leave removal to LLVM?
2. **Extra guards.** C07 rejects a guard that cannot fire. That catches a confused producer, but it
   is not needed for safety. Keep it?
3. **Who removes dead edge arguments,** the lowering or LLVM? The lowering passes every live
   register, which grows quadratically in a long function with many branches.
4. **Unsupported functions.** In `--strict` use, should a function outside the core fail the build,
   or only be counted?
