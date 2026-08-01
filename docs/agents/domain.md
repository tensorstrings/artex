# Domain Docs

How the engineering skills should consume this repo's domain documentation when
exploring the codebase. **This repo is single-context.**

## Before exploring, read these

- **`CONTEXT.md`** at the repo root — the glossary and domain model.
- **`docs/adr/`** — read the ADRs that touch the area you're about to work in.

If any of these files don't exist yet, **proceed silently**. Don't flag their
absence or suggest creating them upfront. The producer skill (`/grill-with-docs`)
creates them lazily as terms and decisions actually get resolved.

## File structure (single-context)

```
/
├── CONTEXT.md
├── docs/adr/
│   ├── 0001-<decision>.md
│   └── 0002-<decision>.md
└── src/
```

If the project later splits into separately-reasoned subsystems (e.g. compiler /
runtime / stdlib), promote to multi-context by adding a `CONTEXT-MAP.md` at the
root that points at one `CONTEXT.md` per context, and move context-specific ADRs
under `src/<context>/docs/adr/`.

## Use the glossary's vocabulary

When your output names a domain concept (an issue title, a refactor proposal, a
hypothesis, a test name), use the term exactly as defined in `CONTEXT.md`. Don't
drift to synonyms the glossary explicitly avoids. For Artex this matters a lot:
terms like *gradient*, *cast*, *grade / quantale*, *enriching category V*,
*defect*, and *effect row* are load-bearing and should be used consistently.

If the concept you need isn't in the glossary yet, that's a signal — either
you're inventing language the project doesn't use (reconsider) or there's a real
gap (note it for `/grill-with-docs`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than
silently overriding:

> _Contradicts ADR-0003 (specialized value model) — but worth reopening because…_
