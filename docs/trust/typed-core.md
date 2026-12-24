# The typed core for arithmetic and branches

A specification of the small language defined in `compiler/selfhost/core.ax`. It covers integer
arithmetic, comparisons and branches, and nothing else. [ADR-0178](../adr/0178-typed-core-validation-point.md)
(proposed) says why it exists and where it would go.

**Status.** Nothing in the compile path uses it. `ax build` still emits from the syntax tree, so
this page adds no guarantee to any program you compile today.

## Values

| Type | Values | At run time |
|---|---|---|
| `i64` | the integers from -2^62 to 2^62 - 1 | a machine word holding `2n + 1` |
| `Bool` | `true`, `false` | the integers 1 and 0, in the same form |

`i64` is a 63-bit signed integer, whatever its name says (ADR-0138, ADR-0154):
`min` = -4611686018427387904 and `max` = 4611686018427387903. The core keeps `Bool` apart from
`i64` although they share a representation (ADR-0160).

A literal beyond `max` never reaches the core. The lexer refuses it (`AX0030`), and an Artex
program cannot build one, so there is no checker rule for it.

## Shape

- A **function** has a name, a result type and a list of blocks. Block 0 is the entry, and its
  parameters are the function's parameters.
- A **block** has typed parameters, a list of instructions and one terminator. It can mention its
  own parameters and its own earlier instructions, and nothing else. A value from another block
  arrives as an argument.
- An **operand** is a register, an integer literal or a Bool literal. Operands compute nothing.
- An **instruction** is `register = operand op operand`, with the guards it tests and a source
  position. The position is used only for diagnostics.
- A **terminator** returns an operand, jumps along an edge, or branches on a Bool to one of two
  edges. An **edge** names a later block and gives one argument per parameter.

`if a < b { b - a } else { a - b }` is:

```text
f -> i64
  block 0 (%0: i64, %1: i64)
    %2 = %0 < %1
    branch %2 -> 1(%0, %1), 2(%0, %1)
  block 1 (%0: i64, %1: i64)
    %3 = %1 - %0   [overflow]
    jump 3(%3)
  block 2 (%0: i64, %1: i64)
    %3 = %0 - %1   [overflow]
    jump 3(%3)
  block 3 (%4: i64)
    return %4
```

## Evaluation

Instructions run in list order. A run ends with a value or with the first trap; nothing after a
trap runs. Edges go only to later blocks, so there are no loops and every run ends.

The source order is fixed when a function is lowered:

- The left operand is evaluated completely, then the right operand, then the operator.
- `let` initializers run where they are written, even when the name is never used.
- Only the taken arm of an `if` runs.
- `a && b` is `if a { b } else { false }`, and `a || b` is `if a { true } else { b }`.
- Unary minus is `0 - a`, so `-min` overflows.

**Joins.** Two arms meet in a block with a parameter. The value of the `if` is the argument the
taken arm passes. Both arms must pass the parameter's type.

## Operators and traps

Take the exact mathematical result. If it fits in `i64` it is the value; if not, the instruction
traps. Nothing wraps.

| Operator | Result | Traps |
|---|---|---|
| `+` `-` `*` | the exact result | overflow, when it does not fit |
| `/` | the quotient, rounded toward zero | division by zero when the divisor is 0; overflow for `min / -1` only |
| `%` | `a - (a / b) * b`, so it has the dividend's sign | division by zero when the divisor is 0. `min % -1` is 0 |
| `<` `<=` `>` `>=` | a Bool, for two `i64` values | none |
| `==` `!=` | a Bool, for two values of one type | none |

Zero is tested first: `min / 0` is a division by zero. A trap carries its kind, its operator and
its position. In a compiled program it is the named death of ADR-0154, with exit status 1.

## Guards

An arithmetic instruction lists the traps it tests. The list must be exactly the set the
instruction can raise:

| Instruction | Guards |
|---|---|
| `+` `-` `*` | overflow |
| `/` by a register | overflow, division by zero |
| `/` by the literal 0 | division by zero |
| `/` by the literal -1 | overflow |
| `/` by another literal | none |
| `%` by a register or the literal 0 | division by zero |
| `%` by another literal | none |
| a comparison | none |

There is no way yet to drop a guard because of a proof. ADR-0178 lists that as an open question.

## The checker

`core_check(f)` returns `""` or the first broken rule. It makes one pass, with no search, so it
always ends.

| Rule | Rejects |
|---|---|
| C01 | a function with no blocks |
| C02 | a register defined twice in one block |
| C03 | a register the block has not defined before the use |
| C04 | an operand of an arithmetic or ordering operator that is not `i64` |
| C05 | `==` or `!=` on two types |
| C06 | a missing guard |
| C07 | a guard the instruction cannot need |
| C08 | an edge to a block that does not exist |
| C09 | an edge to the same or an earlier block |
| C10 | the wrong number or type of edge arguments |
| C11 | a branch condition that is not a Bool |
| C12 | a returned value that is not of the result type |

Blocks no edge reaches are allowed, and are checked like the others.

**What acceptance is meant to give.** An accepted function, run on arguments of its parameter
types, ends with a value of its result type or with a trap from the table above. It is never
stuck. This is argued from the rules and tested. It is not proved.

**What acceptance does not give.** It does not say the function computes what the source says.
`b - a` in place of `a - b` is accepted. `core_tests.ax` keeps that example.

## The reference evaluator

`core_eval(f, args)` returns a value, a trap, or `stuck` for a function the core gives no meaning.
It does not run the checker. It decides whether a result fits before computing it, so its own
arithmetic stays in range.

It is compiled by the compiler it is meant to judge, and runs on the same runtime. A miscompiled
`<=` could affect both sides of a comparison. The expected outcomes in the fixtures are therefore
written by hand.

## Evidence

| Unit | What it runs |
|---|---|
| `compiler/selfhost/tests/core_tests.ax` | hand-built functions: every rule C01 to C12 rejected, every operator's edge values |
| `compiler/selfhost/tests/core_tiers_tests.ax` | Artex source, parsed and lowered, on the evaluator, the interpreter and a native binary |

The second unit compares the value, or the trap's kind, operator and line:column. It covers only
the inputs it runs.
