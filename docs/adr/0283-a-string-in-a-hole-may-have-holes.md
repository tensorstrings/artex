---
status: accepted (implemented; replaces the token routing of ADR-0108 and its rule against nested interpolation)
---

# A string in a hole may have holes of its own

`"${f("${x}")}"` was refused. The lexer made one raw token of an interpolated literal, and the parser and
nine passes before it cut that text up again, each with its own scan. A nested literal would have been read
once for every literal around it, and no error inside a hole had a place: it was shown at the opening quote.

**Decision.** The lexer cuts the literal into its parts, and the code in the holes is ordinary tokens.
`"a ${x} b ${y} c"` is `is(:a `, the tokens of `x`, `is,: b `, the tokens of `y`, `is): c`. The parts keep their
cooked text. The parser folds them into the `concat` chain of ADR-0108, so the later stages see what they saw.

- A hole takes any expression, with strings, braces, comments, lambdas and further holes, at any depth.
- A literal is read in one pass however deep it is. A stack of the open holes decides what a `}` ends.
- An error in a hole is shown at the token that is wrong.
- The rewriting passes (renaming, constants, macros, named arguments) see the names in a hole like all others.
  Their own cutting of strings is gone, and so is what they refused because of it: a string that binds a name
  another module's function has.
- A `${` without its `}` is reported at the outermost such `${`, a literal that the file ends in at its quote.
- **A `//` comment in a hole ends with its line.** Before, the `}` of the hole ended it, so `"${x // note }"`
  was accepted. It is an error now, and the message says why. The other rule would make the end of a comment
  depend on where it stands, and an editor or a person would have to know the depth to read on.
- An interpolated literal as a pattern is refused with the advice to write a guard.

**Considered.** *Reading the raw token again at each level*: the smallest change, but the time grows with the
square of the depth, and positions stay wrong. *Refusing it still, with a `let` as the way out*: a common first
stumble for those who know Kotlin, Swift, Python 3.12 or JavaScript, all of which allow it. *Only a limited
depth*: a limit has to be explained and saves nothing.
