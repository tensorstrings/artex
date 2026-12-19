# Instruction packs for writing Artex

Skill packs that let a language model that has never seen Artex write correct Artex code and its
proofs. Each directory holds a `SKILL.md` (YAML front matter with `name` and `description`, then
the instructions) and sibling files it points to for detail.

| Skill | Use it when |
|---|---|
| [`artex-language/`](artex-language/SKILL.md) | writing or fixing any Artex program |
| [`artex-proofs/`](artex-proofs/SKILL.md) | specifying and proving properties, reading `ax verify` |
| [`artex-machines/`](artex-machines/SKILL.md) | model-checking a protocol with `std::mc` |
| [`artex-toolchain/`](artex-toolchain/SKILL.md) | building, running, testing, debugging; working safely in this repository |

[`examples/`](examples/README.md) holds five tasks solved with the packs alone, with their expected
output; solving them forced seven corrections to the packs.

Written and measured on 2026-12-19 against commit `e65c34a`. Every rule was checked by running a
program; the packs must be re-checked when the language changes (ADR-0174 proposes how).
What the toolchain's results do and do not guarantee is in [`docs/trust/`](../trust/README.md).
