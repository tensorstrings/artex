---
status: accepted (implemented)
---

# A function may have any name

`fn field(s: Str)` was refused (`AX0031`), because the runtime has an `ax_field` and the function would
get the same symbol. A user cannot know these names, and there are more of them with every version. The
same held for the builtins that the compiler lowers in place (`tag`, `len`).

**Decision.** The runtime counts as one more module that defines its names. The rewrite of ADR-0122 already
renames a function that two modules define, with every reference that means it, before the parser reads
the unit. It now does so for a function named like an export of the runtime or a builtin, in a program of
one file too. All tiers read the renamed text, so they agree. Messages and the report of `ax verify` show
the name that was written.

- A program that uses no such name is byte for byte what it was. One that does gets no code for it.
- The name is taken only in the module that defines it, or imports it. The others mean the builtin still.
- In a unit where `use` binds no names (`use lib`, then `f(1)`), functions are one flat space, and the
  function is meant everywhere.
- `AX0031` stays for operations of an effect that no handler could stand in for, and for a function that
  a macro makes under such a name.

**Considered.** Another prefix for the symbols of programs would free the names of the runtime, but not
those of the builtins, where the source text itself is ambiguous. It would also change every symbol that
tools and tests read. A list of reserved words in the manual moves the problem to the user.
