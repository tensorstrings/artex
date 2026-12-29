# ADR-0261: Values that never leave their function are freed, behind a setting

- Status: Proposed (2026-12-29); built, off by default
- Date: 2026-12-29
- Tags: memory, ownership, native code, ADR-0168, ADR-0218, ADR-0242, ADR-0252, ADR-0258
- Beads: artex-820

## Context

ADR-0258 makes owned memory the default once it is built. The first question is how much can be freed when nobody writes anything. The numbers are in
`docs/design/owned-by-default-2026-12-29.md`.

## Decision

1. **`AX_DROPS=1` at build time** frees strings, lists, dicts and struct cells that provably never leave the function that made them, or that a function hands to its caller and
   the caller lets go of. Off by default. Native code only. Refused together with the collector or `AX_MEMORY`.
2. **It is a pass over the IR text** (`drops.ax`), after everything else. There an early return, an abort, a handler and a body that runs again are plain branches and calls, so one
   rule covers them all, and both backends share it.
3. **What is not recognised is kept.** A new form of line or an unknown runtime function makes the pass free less, never wrongly.
4. **A drop is shallow.** It frees the cell and the block only the cell points to, not what a list or a struct holds: another name may know that.
5. **No drop between a tail call and its return.** Loops are functions that call themselves, and a drop there would cost stack for every turn.
6. **`AX_DROPS=check`** fills freed memory with a pattern, never uses it again and ends the program at a second free. It is a test tool.

It is a tool to measure with and a first piece, not the owned mode. That one needs drops in the typed tree, where a list knows that it owns its elements.

## Consequences

- With the setting off, speed and size of programs are as before; the runtime gained two tests on paths that are slow already.
- With it on, the compiler needs 37 % less peak memory and 12 % less time, the ledger 4 to 25 % less memory and 2 to 5 % more time. A program that only builds a tree gains nothing and
  loses 10 to 16 % time. So it stays a setting.
- The table of what each runtime function does with its arguments (`dr_rt`) must be right. A wrong entry is a use after free. `AX_DROPS=check` is how it is tested.

## Alternatives

| Way | Why not now |
|---|---|
| Drops in the typed tree at once | needs moves and owned fields for unmarked code first (artex-820.3, .4) |
| Reference counts | a cost at every copy of a name, and cycles still leak |
| Regions found by the compiler | frees only at the end of a scope, so a long loop still grows |
