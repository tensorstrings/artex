---
status: accepted
---

# Unified module system — real scopes, pure-Artex bootstrap

**Status: Accepted** (2026-07-05, grilled with owner) — revises ADR-0012.

## Context

ADR-0012 made a file a **module** but assembled a compilation unit by taking the transitive
`use` closure and **unioning every top-level name into one flat namespace**: everything is
effectively public, there is no `module::name` qualified access, and two modules defining the
same name collide silently (last-wins). `visibility.rs` keeps per-module symbol tables but
nothing enforces them.

Two standing directives shape this revision (see `bd memories prefer-ax-and-unify`):
**unify** (one resolution model, no dual paths, **no backward compatibility**), and **push to
pure Artex** — the module system's semantics must live in the self-hosted compiler, and adding
it must introduce **zero new Rust**, actively advancing the retirement of the host (the
`artex-ypp` tail) rather than entrenching it.

## Decision

### Semantics (no back-compat)
- **Private by default.** A name is visible only within its module unless marked `pub`.
- **Qualified access + explicit imports:** `module::name`; `use foo`, `use foo::{a, b}`,
  `use foo as f`. No flat union; no glob-by-default (`use foo::*` allowed but linted).
- **File = module** for the unit; directory-nested namespace *declarations* are a later rung,
  but `::` as a **file path** lands in Rung 1 (the dir reorg needs it — settled 2026-07-05):
  - Every `use` path is **root-relative**: `use lexer` → `<root>/lexer.ax`,
    `use demos::admit` → `<root>/demos/admit.ax`. `::` maps to `/`. No relative/upward imports
    (`super`/`../` do not exist) — a file's location never changes what its imports mean.
  - The **unit root** is the nearest ancestor of the entry file containing the root-marker file
    **`artex.pkg`** (the embryo of the ADR-0061 package manifest — Rung 1 needs only its
    presence); absent a marker, the root is the entry's directory (today's sibling behavior).
  - `use demos::admit` binds the last segment (`admit`; rename via `as`); a module's identity
    is its root-relative path, so same-stem files in different directories never collide.
- **Duplicate definitions are a hard error** within a module (this subsumes `0tb.2`): names are
  module-scoped, so cross-module reuse is fine, in-module clashes are rejected with both sites.

### Dialect trigger during Rung 1 (settled 2026-07-05)

Rung 1 forces two semantics to coexist in the resolver. The rule is a **syntax-triggered,
whole-unit flip**:

- Any module-**path** syntax anywhere in the unit — a `use` with `::` segments, an `as` alias,
  a `::{…}` selector, or a qualified `foo::name` reference — gives the **entire unit** full
  module semantics: private-by-default, qualified access, in-module duplicate definitions a
  hard error. Bare `pub` is **not** a trigger (corrected 2026-07-05 during slice (a) recon):
  `pub` predates this ADR as advisory flat-dialect surface (artex-jv9.4) and the selfhost unit
  already carries it, so a `pub`-based trigger would flip the selfhost unit and break Rung 1.
  In a flat unit `pub` stays advisory; module semantics give it teeth.
- A unit with zero module syntax is a **flat unit**: union namespace, last-wins, today's
  behavior byte-for-byte. This path exists **only as the bootstrap crutch** — the selfhost
  unit must stay flat until Rung 2 — and is NOT a compatibility promise: there is no back-compat
  guarantee for flat code, a transitive `pub` flipping an importing unit's semantics is accepted
  behavior, and the examples corpus migrates during Rung 1 at convenience.
- Granularity is the unit, never the module; migrating a unit is a hard cutover (unify: no
  mixed-dialect units). The flat branch is written to be deletable — one branch at unit-load —
  and is **deleted at Rung 2**, restoring unconditional module semantics.
Name resolution (the module graph, visibility, qualified lookup, import binding) is authored in
the self-hosted compiler as a `resolve.ax` pass over the AST. The Rust host does **not** gain a
module resolver. `visibility.rs` is retired, not extended.

Confirmed 2026-07-05, with its consequences accepted:

- **No differential testing of module resolution** — there is deliberately no second
  implementation to differ against. Flat units keep the host/native agreement enforced by the
  fixpoint gates; module units get native-only golden tests (resolution, visibility errors,
  duplicate-def errors).
- **Module-dialect code cannot `ax verify` until the `artex-ypp` residue is retired** — the
  honest floor (ADR-0046) routes to the host, which stays flat-only forever. The failure is a
  raw host parse error (zero new Rust means no friendly host diagnostic; if wanted, the
  friendly message belongs in `scripts/ax`, which is shell, not Rust). Same gate as Rung 2:
  the host residue is one blocker with one exit.

### Two rungs — the dialect flip is NOT in the first arc (settled 2026-07-05)

The migration is split into two explicitly-gated rungs, because the flip of the compiler's own
source into the module dialect bricks more than the flat namespace: the Rust host **parses
`SELFHOST_SRC` with its own parser at runtime** (`cli.rs::with_selfhost_prog`, `expect`-panic),
and that path runs on every `ax check`/`ax verify` (`ax_front_err`). Migrating the selfhost
source to a dialect the host can't parse therefore destroys the honest floor (`ax verify`,
ADR-0046), `ax bootstrap`, host seed refresh (`emit-self`), and a large slab of the test suite —
none of which "relied on the flat namespace"; they relied on the host *parsing* the source.

- **Rung 1 (this arc).** Module *semantics* — `pub`, qualified access, explicit imports,
  duplicate-def errors — implemented entirely in the `.ax` front end
  (`lexer.ax`/`parse.ax`/`resolve.ax`), with the selfhost source itself **staying in the flat
  dialect**. `axc` resolves its own `use` graph (retiring the `mods=`/`SELFHOST_SRC` concat
  lockstep), seeds are refreshed (now module-capable), and the selfhost directory reorg lands.
  The language *has* the module system; user code uses it fully. Every existing gate
  (`bootstrap.sh`, `rebuild-native.sh`, the host fixpoint) keeps running unchanged, because the
  host can still parse everything.
- **Rung 2 (own bead, blocked on the `artex-ypp` residue).** Migrate the compiler's own source
  to the module dialect, re-anchor the fixpoint on the module-capable native seed, retire
  `visibility.rs`. Gated on the host no longer needing to parse the selfhost source — i.e. the
  verify/prover residue is off the host, or has an explicitly decided replacement. A frozen
  flat *snapshot* embedded in the host was considered and **rejected**: it is a source fork,
  the exact lockstep disease this ADR exists to kill.

The Rust host is **never modified** in either rung; it only ever compiles flat-dialect source.

### Migration vehicle: the native seed chain, not `axc_mod` (settled 2026-07-05)

The earlier plan (`docs/bootstrap-restaging.md`, the deleted `scripts/bootstrap-staged.sh`)
predates the native toolchain: it invented a host-built module-capable intermediate (`axc_mod`)
and a new script to re-anchor the fixpoint on it. `scripts/rebuild-native.sh` has since become
that machine in general form — a checked-in, possibly-stale binary seed (`compiler/seed/
axc.ll.gz`) re-anchoring on a gen2==gen3 byte-for-byte fixpoint from current source. `axc_mod`
is just "the seed, refreshed after module support lands". Decisions:

- **One bootstrap machine.** `rebuild-native.sh` is the only migration vehicle, both rungs.
  `bootstrap-restaging.md` is superseded (its why-the-host-anchor-dies analysis lives here now);
  `bootstrap-staged.sh` stays deleted — including its `build-native --emit-binary` host verb,
  which the native chain obviates. The Rung-2 flip, when unblocked, is: refresh the seed
  (module-capable), flip the source, run the same script — the stale-seed re-anchor absorbs the
  dialect change by construction.
- **Seed refresh goes Rust-free.** Host `emit-self` output and the chain's gen2.ll are verified
  byte-identical, so the blessed refresh becomes: run `rebuild-native.sh`, gzip its gen2.ll
  (and its gen-emitted rt.ll) into `compiler/seed/`. The host drops out of seed maintenance.
- **Slice b2 is a flag-day commit.** When `axc_main` learns to resolve its own `use` graph, the
  checked-in seed (old driver, expects one concatenated file) is refreshed in the same commit
  that simplifies `rebuild-native.sh` to pass the entry file everywhere and deletes `mods=`.
- **Oracle caveat, accepted:** with gen2 feeding the next seed, a codegen bug that corrupts
  output yet self-reproduces would have no independent cross-check. Through Rung 1 the host
  fixpoint (`ax bootstrap`, CI) remains that independent oracle; losing it is definitionally
  the Rung-2 cost, already accepted.

## Consequences

- **Everything that relied on the flat namespace breaks** — by design. The whole selfhost unit
  (~15 `.ax` files that freely cross-call) and the example corpus must be migrated to
  `pub` + qualified references. This is the bulk of the work and the main risk.
- **The compiler dogfoods its own module system** — it becomes a clean multi-module program.
- **Serves downstream goals:** the package manifest/registry (`0tb.4`/ADR-0061) consumes
  qualified imports; extension packaging for hackability (R1/R2) ships as modules.
- **`bootstrap.sh` is untouched through Rung 1** (the selfhost source stays flat, so the host
  fixpoint keeps running as CI's independent oracle). At Rung 2 it is retired, not re-staged —
  `rebuild-native.sh` is already the re-anchored chain (see "Migration vehicle").
- Slices: **Rung 1** = (a) module syntax in `lexer.ax`/`parse.ax` (flat-dialect source);
  (b) `resolve.ax` + visibility semantics + typeck/emit updates; (b2) `axc` resolves its own
  `use` graph — the `mods=` lockstep dies (corrected at b2: `SELFHOST_SRC` itself STAYS as the
  host front end's embedded copy — `ax_front_err` must run from any cwd — becoming the single
  remaining hand-maintained order, pinned byte-identical to `unit_src` by test; it retires with
  the host residue at Rung 2) — then the selfhost dir reorg.
  **Rung 2** (blocked, see above) = (c) migrate the selfhost source to the module dialect;
  (d) re-establish the fixpoint and retire `visibility.rs`.
- **"Everything breaks" is therefore deferred**, not cancelled: through Rung 1 the selfhost
  unit and the example corpus keep compiling flat; the migration cost moves to Rung 2.

## Honest floor / open questions

- **The one-time seed remains historical fact (ADR-0036):** Rust built the first `axc1` once.
  "Pure Artex" here means the module feature adds *zero ongoing* Rust dependency and the seed
  stays frozen — not that Rust never existed.
- ~~**Does the host stay a frozen flat-source seed, or is it retired?**~~ settled by the rung
  split: through Rung 1 the host stays exactly as it is (flat-only, the CI oracle); Rung 2
  retires it from the bootstrap; full retirement is the `artex-ypp` tail (the verify/prover
  residue), which is also Rung 2's gate — one blocker, one exit.
- ~~**Import cycles**~~ settled 2026-07-05: **modules within a unit may cycle freely** (two-pass
  declare-then-bind — sound because module items are pure declarations, no initialization
  order); **packages form a DAG** once ADR-0061 lands. Rejecting unit-internal cycles would
  make the Rung-2 flip a simultaneous architecture refactor (the selfhost unit is cyclic).
- Directory-nested namespaces and re-exports are deferred rungs.

## Amendment (2026-07-06): self-output-affecting changes re-anchor one generation later

The byte-for-byte fixpoint gate is `gen2 == gen3`. A change that alters the compiler's **own
output channel** — codegen, or even the formatting of what `axc emit` writes to stdout (e.g.
the artex-zqxv `print` newline) — is invisible to gen2 (emitted by a binary still carrying the
old behavior) but present in gen3, so the gate reports a spurious fixpoint break for exactly
one generation. The procedure: extend the chain by hand (`axc emit` → gen4), verify
**gen3 == gen4**, and bless that stable generation as the refreshed seed. This is the ordinary
native-seed-chain migration vehicle at work, not an exception to it; `scripts/rebuild-native.sh`
then runs green from the new seed permanently. (Resolved during artex-zqxv; recorded here so the
decision's home is the ADR, per the decision-log rule.)

## Amendment (2026-12-24, artex-o9u.2): in-file duplicates are an error in flat units too

Two `fn`s of one name in ONE file are `AX0009` in either dialect; `ax test` applies the rule to the
test file. The flat unit's last-wins rule now covers only names defined in different files.

## Pointers
ADR-0012 (revised), ADR-0033 (fixpoint), ADR-0036 (honest floor), ADR-0061 (`0tb.4` registry),
`artex-ypp` (off-Rust tail), `bd memories prefer-ax-and-unify`.
