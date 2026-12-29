---
status: accepted (implemented)
---

# The fields of a variant can have names

`enum Shape { Circle(r: f64), Box(w: i64, h: Str) }` was accepted and the names were thrown away: `Box(w: 1,
h: "a")` was refused with "named fields need a struct". Names that look checked and are not are worse than none.

**Decision.** A variant with named fields is built and matched the way a struct is, and by position as before.

- *Declared*: all fields have a name or none has, and no name comes twice in a variant.
- *Built*: `Box(h: "a", w: 1)`, in any order; the first argument decides between names and positions. That is the rule
  of structs, not the one of functions (`f(1, y: 2)`), because the two look alike and a reader need not know which it is.
- *Matched*: a pattern with a `field:` or a `..` goes by name, and there a name alone is a field, as in a struct pattern.
  Without `..` it must have every field. A pattern with neither goes by position, so every program keeps its meaning.
- `Box(..)` stands for the variant with anything in it, also when its fields have no names.
- `let` and `for` take a variant if the pattern covers every value, which is so for an enum with one variant.
- Everything is turned into the form by position before the checks and the tiers, so it costs nothing at run time.
- Names are part of what a package offers: `ax publish` takes a new name for a change that breaks users. It takes names
  given to fields that had none for one too, which is more careful than necessary.

`Box(h, w)` for `Box(w: .., h: ..)`: positions decide, and `ax lint` warns (`swapped-fields`), in a pattern and in a value.
*Considered:* names decide when all of them are fields, as in a struct pattern. Then adding names to a declaration, or
renaming one, would silently turn around the meaning of patterns elsewhere. An error in the check: it would refuse
programs that are right, `Box(h, w)` where the matched thing lies on its side; a warning can be answered.

`s.w` on a value of an enum is not offered. *Considered:* allow it where every variant has a field of that name and type.
It reads well in a small enum, but a new variant without the field then breaks code far away with an error about a field,
and the place of the field differs by variant, so each access would hide a `match`. A function with a `match` says the same,
and the shared part can be a struct beside the enum. It can be added later without a change of what works now.

`Box(w: 1, ..s)` is refused, since `s` may be another variant. `print` shows no names, as for a struct; showing them would
change the output of every program that has them.

*Considered for the syntax:* braces as in Rust, `Box { w: i64 }`: structs are built with parentheses here, and the
declaration with parentheses was accepted already.
