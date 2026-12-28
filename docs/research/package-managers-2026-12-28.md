# Package managers: what to take, what to avoid

Written 2026-12-28 for [ADR-0249](../adr/0249-packages.md). This file holds findings. The decisions are in the ADR.

## How to read this file

- **(P)** = the page itself was fetched and read through a summarising reader. Quotes come from that reader.
- **(S)** = only a search result's summary was read. Check before relying on it.
- **(K)** = general knowledge, no source opened.
- "Would have stopped it" is a judgement, not a sourced claim.

## 1. The three models

### cargo

- **Feels easy:** one manifest, one lock file, one command for each task. Building fetches what is missing. (K)
- **Versions:** compatible requirements are unified to one version. Incompatible ones are built side by side, and their types are
  different types with the same name. (P) [resolver](https://doc.rust-lang.org/cargo/reference/resolver.html)
- **0.x:** `0.6` and `0.7` count as incompatible, so the minor number acts as the major one. (P) same page
- **Build scripts:** `build.rs` is compiled and run before the package. The page asks scripts not to write outside `OUT_DIR`, and
  describes no sandbox. (P) [build scripts](https://doc.rust-lang.org/cargo/reference/build-scripts.html)
- **Regret, index:** the index was one git repository with every version of every crate, and "has started to hit scaling limitations".
  The sparse index fetches one small file per package. The post gives no measured numbers. (P)
  [sparse protocol](https://blog.rust-lang.org/inside-rust/2023/01/30/cargo-sparse-protocol/)
- **Regret, names:** in a flat name space nothing shows that `foo-bar` belongs to `foo`. (P)
  [RFC 3243](https://rust-lang.github.io/rfcs/3243-packages-as-optional-namespaces.html)
- **Index format:** one JSON line per version, with a SHA-256. Only `yanked` may change later. (P)
  [index](https://doc.rust-lang.org/cargo/reference/registry-index.html)
- **Single files:** a manifest at the top of the file. Where the lock file goes was left open. (P)
  [RFC 3502](https://rust-lang.github.io/rfcs/3502-cargo-script.html)

### uv

- **Feels fast:** a global cache shared by all projects, safe for several uv processes at once. Files are linked when the cache is on
  the same file system and copied otherwise. Git dependencies are cached by commit. (P)
  [cache](https://docs.astral.sh/uv/concepts/cache/)
- **Scripts:** dependencies stand in a comment block at the top of the file, and `uv add --script` writes them. The surrounding
  project's dependencies are then ignored. A lock file is made only on request, as `example.py.lock`. (P)
  [scripts](https://docs.astral.sh/uv/guides/scripts/)
- **Tools:** `uvx ruff` runs a tool without installing it. `--from` takes a git URL. (P)
  [tools](https://docs.astral.sh/uv/guides/tools/)
- **Versions:** locked versions stay until `--upgrade`. `--resolution lowest` lets a library test its lower bounds. (P)
  [resolution](https://docs.astral.sh/uv/concepts/resolution/)
- **Limit:** Python cannot stop a package from importing what it did not declare. (P)
  [workspaces](https://docs.astral.sh/uv/concepts/projects/workspaces/)

### bun

- **Feels fast:** few system calls (165,743 against 996,978 for npm in their test), a binary cache of registry answers, parallel
  downloads, hard links or `clonefile`. With everything cached: 9.1 ms against 363.1 ms for npm. These are the maker's numbers. (P)
  [behind the scenes](https://bun.com/blog/behind-the-scenes-of-bun-install)
- **Install scripts** of dependencies do not run unless listed, but a built-in list of popular packages is allowed. (P)
  [lifecycle](https://bun.com/docs/pm/lifecycle)
- **Regret:** the lock file was binary (`bun.lockb`). It became text in 1.2. (P)
  [install](https://bun.com/docs/pm/cli/install)
- **Undeclared imports:** the flat layout let code import packages it never declared. `isolated` fixes that. (P) same page

**What the three share:** one word per task, no separate install step to remember, a lock file, one cache per machine.
Most of the machinery behind bun's and pnpm's speed exists to fill `node_modules`. A compiler that reads sources from the cache
has nothing to fill.

## 2. The others

| System | Take | Avoid |
|---|---|---|
| **Go modules** | Minimal version selection: the highest of the stated minimums. "MVS is deterministic, and the build list doesn't change when new versions of dependencies are released." (P) [reference](https://go.dev/ref/mod), [design](https://research.swtch.com/vgo-mvs). Hashes over files, not archives. A public append-only log of hashes. A proxy that can be plain files. Neither fetching nor building runs package code. (P) [supply chain](https://go.dev/blog/supply-chain) | `/v2` in import paths. By default the tool sends module paths to a Google proxy, unless `GOPRIVATE` is set |
| **Zig** | "packages do not come from a `url`; they come from a `hash`". The URL is one of many mirrors. (P) [zon](https://raw.githubusercontent.com/ziglang/zig/0.14.0/doc/build.zig.zon.md) | Hashes the user copies by hand. The first format was unreadable; 0.14 put name and version in it. (P) [0.14](https://ziglang.org/download/0.14.0/release-notes.html) |
| **Roc** | No registry: the content hash is part of the URL. All I/O comes from the platform. One version per major; for 0.x the minor counts. Unlisted modules are private. (P) [packages](https://www.roc-lang.org/docs/main/langref/packages/) | An open report says one command unpacks into the cache before it verifies. (S) [issue 13451](https://github.com/roc-lang/roc/issues/13451) |
| **Elm** | The tool compares the public API and sets the version number. Modules are private unless exposed. (P) [elm.json](https://raw.githubusercontent.com/elm/compiler/master/docs/elm.json/package.md) | No way to use a private package. (S) [thread](https://discourse.elm-lang.org/t/roadmap-for-internal-packages/1830) |
| **JSR / Deno** | A published version never changes. Yanking hides it and keeps it. (P) [immutability](https://jsr.io/docs/immutability) | |
| **pnpm** | One content-addressed store. (P) [motivation](https://pnpm.io/motivation). Safe defaults: no build scripts, no git dependencies below the first level, nothing younger than a day. (P) [security](https://pnpm.io/supply-chain-security) | |
| **Nix** | Hash a file tree in one canonical form. Tar and zip were rejected because padding and order vary. (P) [content address](https://nix.dev/manual/nix/latest/store/file-system-object/content-address) | |
| **Unison** | A definition is its hash, so versions never conflict and nothing is built twice. (P) [big idea](https://www.unison-lang.org/docs/the-big-idea/) | Needs code to live in a database instead of files |
| **SwiftPM** | | Resolving by cloning whole git repositories. Users call it slow. One proposal cuts one package from about 70 MB to 2 MB with archives. (S) [thread](https://forums.swift.org/t/swiftpm-2x-faster-resolves-3x-smaller-disk-footprint/85750) |

**Archives are not stable bytes.** In January 2023 GitHub's generated archives changed their compression. The files were the same,
the checksums were not, and builds broke. (P)
[GitHub](https://blog.github.com/open-source/git/update-on-the-future-stability-of-source-code-archives-and-hashes/)

**Commit ids are SHA-1.** Git uses a hardened SHA-1 and calls it "still weak". (P)
[transition](https://git-scm.com/docs/hash-function-transition) So a commit id says where to look, and a SHA-256 of the files says what
must be there.

## 3. Showing what a dependency can do

This exists as an add-on for two languages, and by design in one.

- **Capslock** (Go, by Google) follows calls to privileged library functions and reports files, network, exec and so on. Unsafe
  pointers and C code are classes of their own, because it cannot see past them. It names "alerting on unexpected capability changes" as a
  use. (P) [readme](https://github.com/google/capslock),
  [classes](https://raw.githubusercontent.com/google/capslock/main/docs/capabilities.md),
  [caveats](https://raw.githubusercontent.com/google/capslock/main/docs/caveats.md)
- **cargo-acl** (Rust) allows kinds of API per crate and can sandbox build scripts. It says a determined person can likely get around it.
  (P) [cackle](https://github.com/cackle-rs/cackle)
- **Roc** gives I/O only through the platform. (P) as above

None of the pages read shows a mainstream package manager doing this by default when a package is added. That is an absence in what was
read, not proof.

Artex cannot do it with effect rows today: file, shell, network and foreign calls are builtins and add nothing to a row
([ADR-0176](../adr/0176-restricted-execution-for-agent-programs.md), F1; confirmed again on 2026-12-28). It has the other half:
`ax check --restricted` walks a program and names the builtins it reaches, with the path. That is the method of Capslock.

## 4. Incidents

| Incident | What happened | What would have stopped it |
|---|---|---|
| left-pad, npm, 2016 | The author removed 273 packages. Builds broke for about 2.5 hours. (P) [npm](https://blog.npmjs.org/post/141577284765/kik-left-pad-and-npm) | A local cache for those who had it. For others, a registry that never deletes |
| event-stream, npm, 2018 | A new maintainer added a dependency with a payload aimed at one wallet. (P) [npm](https://blog.npmjs.org/post/180565383195/details-about-the-event-stream-incident) | Not hashes. A report of new dependencies and new authority may have shown it |
| xz, 2024 | The release archive had a build file that was not in git. It ran at configure time and took its payload from binary test files. (P) [report](https://www.openwall.com/lists/oss-security/2024/03/29/4) | Source from git, no build scripts, only source files in a package |
| boltdb-go, Go, found 2025 | A look-alike name. The proxy kept the bad copy after the git tag had been moved to clean code. (S) [The Register](https://www.theregister.com/2025/02/04/golang_supply_chain_attack/) | Not hashes. A report of authority: a database that runs commands |
| faster_log, crates.io, 2025 | Look-alikes of a logger searched source files for wallet keys when run. 8,424 downloads. (S) [Socket](https://socket.dev/blog/two-malicious-rust-crates-impersonate-popular-logger-to-steal-wallet-keys) | A report: a logger that uses the network |
| Shai-Hulud, npm, 2025 | A worm in install scripts stole tokens and published itself on. More than 500 packages. (S) [CISA](https://www.cisa.gov/news-events/alerts/2025/09/23/widespread-supply-chain-compromise-impacting-npm-ecosystem) | No install scripts. Short-lived publishing tokens |
| axios, LiteLLM and others, 2026 | Stolen tokens, bad versions live for minutes to hours. (S) [Google](https://cloud.google.com/blog/topics/threat-intelligence/mitigation-guidance-for-supply-chain-compromise), [recap](https://ortamarco.me/en/blog/npm-supply-chain-trusted-publishing-not-enough/) | Not taking versions on the day they appear |

Four lessons:

1. Code that runs at install or build time is the worst hole. Artex has none and should never get any.
2. A hash proves that you got what others got. It does not prove that it is good.
3. Most bad versions are found within days. In one study of 21 releases, half had an alert after 38 minutes and none with a documented
   takedown lasted beyond three days. (S) [Ravenstash](https://ravenstash.com/blog/minimum-release-age/) Waiting a little helps. The
   price is that fixes come later too. Minimal version selection waits by nature, since nothing moves until asked.
4. An authority report catches a logger that opens a socket. It does not catch an HTTP client that sends one request more.

Publishing: PyPI replaces long-lived tokens by ones that a CI run obtains and that expire after 15 minutes. (P)
[trusted publishers](https://docs.pypi.org/trusted-publishers/) One 2026 case went through trusted publishing all the same. (S) recap above

## 5. What a registry costs

| Fact | Source |
|---|---|
| crates.io, one month around the turn of 2025/26: about 1.6 PB and 11 billion requests for packages, 740 TB and 19 billion for the index | (S) [Rust blog](https://blog.rust-lang.org/2026/01/21/crates-io-development-update/) |
| Rust Foundation, 2023: about $2.5M a year for hosting, staff and administration together | (S) [filing](https://downloads.regulations.gov/ONCD-2023-0002-0045/attachment_1.pdf) |
| PyPI, 2021: outside services worth above $1.8M a month, donated | (S) [Ingram](https://dustingram.com/articles/2021/04/14/powering-the-python-package-index-in-2021/) |
| Cloudflare R2: 10 GB, 1 million writes and 10 million reads a month free. Then $0.0185 per GB-month, $4.50 and $0.36 per million. No charge for traffic out | (P) [prices](https://developers.cloudflare.com/r2/pricing/) |

A small registry made of static files would fit the free tier. Example: 1 million package fetches a month at three reads each are
3 million reads. At R2's price, 100 million reads beyond the free ones cost $36. The cost is people: names, abuse, stolen accounts,
disputes. No source was found for the cost of a small registry's staff time.

## 6. Fetching

- Git's `protocol.allow` lets `http`, `https`, `git` and `ssh` through by default and never `ext`, which runs a command. (`git-config(1)`,
  git 2.53)
- `GIT_TERMINAL_PROMPT=0` stops a prompt. `GIT_CONFIG_GLOBAL` and `GIT_CONFIG_NOSYSTEM` hide the user's settings. (P)
  [git](https://git-scm.com/docs/git)
- TLS 1.3 requires AES-128-GCM with SHA-256, RSA PKCS#1, RSA-PSS and ECDSA P-256 signatures, and P-256 key exchange. X25519 and
  ChaCha20-Poly1305 are recommended. (P) [RFC 8446, 9.1](https://datatracker.ietf.org/doc/html/rfc8446) To that come certificates (X.509), a store
  of roots, name lookup, HTTP and gzip.

## 7. Artex today, checked by running it

`ax` at commit 88dcc78, tiny programs, 2026-12-28.

| Check | Result |
|---|---|
| Two modules each with a *private* struct `Config` | Refused, AX0026. The message calls both modules `m` |
| Two effects with an operation of the same name, in two modules | Refused, AX0026 |
| A function that reads a file and runs a command, no `performs` | `ax check` says `ok` |
| `ax check --restricted` on it | Names `read_file` and `system` with the path. `--json` works |
| The same on a file without `main` or tests | Refused: "there is nothing to check" |
| `ax check --restricted` on a use of `std::net` | Lists raw memory and foreign calls. Never says "network" |
| `use http` and `use http::client` with `http.ax` and `http/client.ax` | Refused, AX0007: `client` is not pub in `http`. Without `use http` it works |
| A constant whose `pure fn` reads a file | Refused, AX0034 |
| A project's own `std/str.ax` | Replaces the shipped one, no message |
| `use p::top` where `p/` is a project with modules of its own | `top.ax` cannot find its sibling `util` |
| An imported module with its own `main` | Works. The entry's `main` runs |
| A module that is fine alone in the flat dialect, imported by a program with paths | Refused, AX0008: private names are now enforced |
| An unknown key in `artex.pkg` | Error for project commands. `ax check main.ax` ignores it |
| Two instances of one structure for one type | Accepted, and the last wins for both callers (`22` instead of `12`). ADR-0245, on a branch, refuses it |
| `ax verify` on a program whose imported module has a false `result` clause | The whole run fails |

## 8. Not checked

- Speed of any package manager on this machine.
- How uv or Deno sandbox anything. Nothing read said that they do.
- Birsan's article on dependency confusion could not be opened. The attack is a public package that takes the name of a private one. (K)
- User regrets about uv. None were looked for beyond its own documentation.
