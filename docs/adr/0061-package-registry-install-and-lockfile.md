---
status: superseded by ADR-0249
---

# Package registry, `ax install`, and the lockfile — the bun-install moment

Artex needs a way to depend on code it did not write. Today a compilation unit is an entry
file plus the transitive closure of its sibling `use`s, resolved as `<entry-dir>/<name>.ax`
off the local disk (ADR-0012). There is no notion of a dependency that lives *outside* the
project tree, no version, and no way to reproduce someone else's build. This ADR decides the
distribution story: a **manifest** (`artex.toml`), a **content-addressed registry**, a
committed **lockfile** (`artex.lock`) that pins content hashes, an `ax install` / `ax add`
UX, and a **minimal-version-selection** resolution policy. The developer-experience bar is
Bun/Cargo: one manifest, one committed lockfile, `ax install` fast and offline-capable,
builds reproducible byte-for-byte.

## Context

- **Module reality (ADR-0012).** A *module is a file*; a *compilation unit* is an entry
  file plus the transitive closure of its `use`s, unioned into one `Program` with a single
  **flat namespace**. `use name` resolves only to a sibling `<entry-dir>/name.ax`. There is
  no search-root notion, no cross-project resolution, and the ADR explicitly defers "a future
  `artex.toml` manifest (search roots, unit boundaries)". That deferral is now due.
- **Namespacing floor (artex-0tb.1).** The loader already retains **per-module symbol tables**
  (`load_modules` → `Unit { program, modules }` in `compiler/src/cli.rs`), `pub` visibility is
  enforced by default, and the AST carries a `qualified: Vec<(String, String)>` field so
  resolution can tell a `b::name` from a bare `name`. Qualified imports are the seam a package
  system needs: a dependency's modules must be reachable *without* colliding in the one flat
  namespace. This ADR assumes 0tb.1 lands the `dep::module::item` (or aliased) qualified path.
- **Whole-project build (artex-0tb.3, prerequisite).** 0tb.3 introduces the manifest and a
  whole-project build that assembles a unit from a project root rather than a lone entry file.
  This ADR *extends* that manifest with a `[dependencies]` table and teaches the whole-project
  builder to fold resolved, fetched dependencies into the unit as additional module roots.
- **Reproducibility ethos (ADR-0033).** Artex's north star is the bootstrap fixpoint: the
  self-hosted compiler compiles its own source and reproduces the host's output *byte-for-byte*.
  A package system that admitted nondeterministic dependency resolution would poison that
  guarantee at the supply-chain root. Build determinism is therefore a first-class requirement,
  not a nicety: **the same `artex.lock` must always produce the same unit bytes.**

The question this ADR answers: given file-as-module and a flat unit namespace, what is the
smallest package system that gives Cargo/Bun ergonomics *and* preserves byte-for-byte
reproducibility?

## Decision

### 1. The manifest: `artex.toml`

One TOML manifest per package, at the project root (the same file 0tb.3 introduces). Fields:

```toml
[package]
name    = "widget"          # registry-unique package name; the qualified-import root
version = "1.4.2"           # SemVer
edition = "2026"            # language edition; reserved, defaults to current

[dependencies]
json    = "1.2.0"           # a registry dep, MVS floor (see §4): "at least 1.2.0"
http    = { version = "0.9.1" }
# escape hatches, pinned to a content hash for reproducibility (§3):
mathx   = { git = "https://…/mathx", rev = "a1b2c3…", hash = "blake3:…" }
localdev = { path = "../mathx" }        # dev-only, never publishable
```

- **`name`** is the package's identity in the registry *and* the root segment of every
  qualified import into it: `use json::parse` (or `use json` then `json::parse`) reaches the
  dependency named `json`, distinct from a sibling module also named `json`. This is exactly
  the seam 0tb.1's qualified paths provide — a dependency is a *named module root*, not another
  entry in the flat sibling namespace.
- **`version`** is SemVer (`MAJOR.MINOR.PATCH`, with `-pre` / `+build` recognized). SemVer is
  the lingua franca of Cargo/npm/Bun; adopting it is free interop and zero surprise.
- **A package may declare no dependencies** and still be a package — this is what turns the
  self-hosted compiler (which today declares no `pub` and no deps) into a publishable unit
  without touching its source.

### 2. The registry: content-addressed, index-plus-store

A **content-addressed registry** with a two-layer shape, chosen over a purely decentralized
git-source model:

- **Immutable content store.** Every published package version is a tarball of its `.ax`
  sources (+ `artex.toml`), addressed by the **BLAKE3 hash of its canonical bytes**. The store
  is write-once: a `name@version` maps to exactly one hash forever. Yanking marks a version
  unselectable for *new* resolutions but never deletes or mutates existing content — an existing
  lockfile keeps building.
- **Index.** A signed, append-only index maps `name → [version → {hash, deps, yanked}]`. The
  index is what `ax install` consults to resolve; the store is what it fetches. The index can
  be mirrored/vendored trivially because it is just data.

**Why not "everything is a git URL" (Go-style, decentralized)?** Git sources are supported as
an *escape hatch* (`{ git, rev, hash }`, always hash-pinned), but the *default* is the
content-addressed registry because:

1. **Determinism by construction.** A registry entry is immutable bytes under a hash; a git
   ref can be force-pushed or a tag re-pointed. Content-addressing makes "the same version" a
   mathematical identity, which is precisely what the fixpoint ethos (ADR-0033) demands of the
   supply chain.
2. **Fast, cacheable installs.** The store is a flat CAS: a hash you already have is never
   refetched. This is the mechanism behind a Bun-fast `ax install`.
3. **A single global namespace for names** matches Artex's own flat-namespace instincts and
   makes qualified-import roots unambiguous.

Git/path sources exist for pre-publication, forks, and private code, but they carry their own
`hash =` pin (git) so they remain reproducible; a `path =` dep is **dev-only and rejected on
publish**.

### 3. The lockfile: `artex.lock`, hash-pinned and committed

`ax install` writes `artex.lock` at the project root. It is **committed to version control**.
It records the *fully resolved* dependency graph — every transitive package, its exact version,
and its **content hash**:

```toml
version = 1                                # lockfile format version

[[package]]
name    = "json"
version = "1.2.4"                          # the concrete MVS-selected version
source  = "registry+https://registry.artex.dev"
hash    = "blake3:9f86d0818…"              # the content hash the build is pinned to

[[package]]
name    = "mathx"
version = "0.3.0"
source  = "git+https://…/mathx#a1b2c3…"
hash    = "blake3:2c26b46b6…"
```

What the lock **pins**, and why:

- **The content hash of every package** (not just the version number). A version number is a
  claim; the hash is the fact. A build driven by `artex.lock` verifies every fetched package
  against its recorded hash and **hard-fails on mismatch** — the registry is immutable, so a
  mismatch means corruption or tampering. This is the byte-for-byte guarantee (ADR-0033)
  extended to inputs: identical lock ⇒ identical source bytes ⇒ identical unit ⇒ identical
  output.
- **The resolved version of every transitive dependency**, so resolution runs once at
  `ax install` / `ax add` time and never again during a plain build.
- **A lockfile format `version`** so the format can evolve without silently misreading old locks.

The lockfile is **the reproducibility contract**. A plain `ax build` / `ax check` / `ax run`
**never resolves** and **never touches the network**: it reads `artex.lock`, materializes each
package from the local store (or fails, offline-safe, telling you to `ax install`), and builds.
Resolution is a distinct, explicit act.

### 4. Version resolution: minimal version selection (MVS)

Dependency versions are resolved by **minimal version selection** (Go-style), not by
Cargo/npm-style newest-compatible-with-caret selection.

- A dependency line `json = "1.2.0"` means **"at least 1.2.0"** (a floor), not "latest 1.x".
- The selected version of each package is the **maximum of all floors** requested for it across
  the whole transitive graph — the *smallest* version that satisfies everyone.
- Two majors of the same package (`json@1` and `json@2`) coexist as distinct qualified roots;
  within a single major, one version is selected.

**Why MVS over SemVer-caret resolution?**

1. **Determinism without a "resolver run".** MVS is a pure function of the manifests in the
   graph — no "resolve against whatever the registry holds *today*". The selected set depends
   only on the declared floors, so `artex.lock` is what MVS *computes*, and re-running it on the
   same manifests yields the same lock. This is the same reproducibility argument that drives
   content-addressing, applied to the version axis. It is the single strongest reason MVS fits
   Artex.
2. **"High-fidelity builds."** You build against the versions your dependencies *actually
   tested against* (their floors), not a newer version that happened to exist at install time.
3. **A trivially simple algorithm** — a max over floors — which matters for a young toolchain
   and for a *self-hosted* resolver later.

`ax update` is the explicit act that *raises* floors (and rewrites the lock); a plain install
never silently drifts upward. This keeps `ax install` boring and reproducible by default and
makes upgrades a deliberate, reviewable diff.

### 5. UX: `ax install`, `ax add`, `ax update`, `ax publish`

- **`ax add json@^1.2`** — add a floor to `[dependencies]`, run resolution, fetch, update
  `artex.lock`. (Bare `ax add json` picks the latest published version as the floor.)
- **`ax install`** — reconcile the lockfile with the manifest: resolve anything unlocked,
  fetch every locked package into the local store, verify hashes. If `artex.lock` already
  covers the manifest and every package is in the store, this is a hash-check-only no-op —
  the fast path. Runs implicitly before a build if the lock is missing/stale (like `bun install`).
- **`ax update [name]`** — the only command that raises floors and moves versions forward;
  rewrites the lock.
- **`ax publish`** — canonicalize the package's bytes, compute the hash, push to the store,
  append to the index. Rejects `path =` deps and dirty working trees.
- Everything else (`ax build`/`check`/`run`) is **resolution-free and offline** given a lock
  plus a warm store.

### 6. Offline, vendoring, and the store

- **Global content store** at `$ARTEX_HOME/store/<hash>/` (CAS). Shared across projects;
  because entries are content-addressed, the same dependency version is stored once and never
  re-downloaded — the mechanism behind fast installs.
- **`ax vendor`** copies the locked graph into `./vendor/` and flips resolution to read from
  there. This gives fully hermetic, network-free, air-gapped builds directly from the repo —
  the strongest form of the reproducibility guarantee, checked into the tree.
- Offline is the default posture of a *build*: it only reads the store/vendor + lock. Only the
  resolution commands (`add`/`install`/`update`/`publish`) may touch the network, and even
  `install` is offline if the store is warm.

### 7. Composition with the flat namespace and whole-project build

- **Each dependency is one named module root**, reached by qualified imports (0tb.1):
  `use json` brings in package `json`'s modules under the `json::` prefix. Dependencies do
  **not** merge into the project's flat sibling namespace — that flat namespace stays *intra-
  package* (a file and its `use`d siblings, ADR-0012). Cross-*package* references are always
  qualified. This confines ADR-0012's unresolved-name-clash hazard to within a single package,
  where the author controls it.
- **The whole-project builder (0tb.3)** grows a step: after assembling the project's own unit,
  it reads `artex.lock`, materializes each package from the store, assembles *each dependency's*
  own unit from *its* `artex.toml` entry, and exposes each under its package name for qualified
  resolution. Downstream passes (typeck/grade/verify/codegen) still ultimately see a program,
  now partitioned by package root.
- **Determinism of assembly.** Package roots are folded in **sorted by name**, mirroring the
  deterministic function-table ordering ADR-0033 flags for a multi-function fixpoint. Lock order
  + sorted assembly ⇒ deterministic input bytes ⇒ the byte-for-byte property survives across
  packages.

## Consequences

- **Reproducible by construction.** A committed `artex.lock` + a warm store (or `./vendor/`)
  reproduces the exact same unit bytes on any machine, offline. The fixpoint's byte-for-byte
  ethos now covers the whole supply chain, not just the compiler's own source.
- **Fast, boring installs.** Content-addressing + MVS mean `ax install` with a satisfied lock
  is a hash check, not a solve or a download — the Bun-fast path.
- **Two-major coexistence, one-major convergence.** MVS lets `json@1` and `json@2` live side by
  side as distinct roots but forces a single version within a major — a predictable model.
- **Immutable registry ⇒ real trust.** Write-once content addressing means a version can never
  change under you; yank is unselect-only. Tampering is caught by the lock's hash on every build.
- **A new failure surface.** Missing store entry with no network → build fails with "run
  `ax install`"; hash mismatch → hard failure. Both are deliberate: silence would defeat
  reproducibility.
- **Two resolvers, eventually.** The host (stage-0) ships the first resolver; a self-hosted
  resolver is future work. MVS's pure-function simplicity is chosen partly to make that port
  cheap and to keep the two byte-identical.

## Open questions

- **Canonical byte form.** The exact tarball canonicalization (path sorting, mtime zeroing,
  line-ending normalization) that the content hash is taken over needs pinning in a follow-up —
  it *is* the reproducibility primitive and must be spec, not implementation detail.
- **Feature flags / conditional deps.** Deferred. Cargo-style features multiply the resolution
  space; MVS + features interact subtly. Start without them.
- **Effect/capability provenance at the package boundary.** Should a package declare, in its
  manifest, the ambient capabilities (e.g. `Io`, ADR-0011) its public API demands or grants?
  A capability-aware manifest is a natural fit for Artex's object-capability discipline but is
  out of scope here.
- **Verification-grade metadata.** Artex packages carry proof grades (ADRs 0037/0044/0047). A
  registry could surface "this version verifies at grade X"; whether the lock should pin a
  grade, and whether resolution should be grade-aware, is deferred.
- **Registry governance & signing.** Index signing is asserted above; the trust root, key
  rotation, and namespace-squatting policy are operational questions for a later ADR.
- **Workspaces.** Multi-package repos (one lock, several `artex.toml`s) — a Cargo-workspace
  analogue — are deferred to whenever the monorepo need actually bites.
