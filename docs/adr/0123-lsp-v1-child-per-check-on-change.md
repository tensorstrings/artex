<!-- fable-5 · 2026-07-31 · context: bead artex-0tb.5 (LSP epic, artex-0tb). Produced by a
     two-agent research fan-out (repo food inventory + LSP protocol scoping), a design
     draft, and one adversarial critic that broke the draft's two central premises with
     probes (in-process checking re-reads the entry from disk; per-keystroke sync checks
     measured at 0.7s–31s) and confirmed the salvage below. Owner decided both forks:
     child-per-check WITH on-change (sys_poll), and a targeted dogfood fix if small.
     Design ACCEPTED; implemented same-session. Execution status: all slices landed —
     S0 8876bdd (streq dogfood fix), S1 107fa2e (json.ax), S2 f31e069 (sys_poll/read_n),
     S3 30434be (env-contract overlay + js_esc, closed artex-td6w), S4 6dd2fb6 (lsp verb),
     S5 0759dfd (diagnostics loop), S6 71a470b (Neovim wiring); bead artex-0tb.5 CLOSED
     2026-08-01, verified in Neovim (client attaches, AX0004 at the correct 0-based
     position). Known follow-ups: artex-rvd8 (test-dialect carve-out), artex-hzbn
     (rt.ax lib-mode carve-out), artex-ski9 (bare-binary std discovery). -->
---
status: accepted (implemented)
---

# `axc lsp` v1: diagnostics-only language server — child-per-check, on-change

The DX epic (artex-0tb) needs an LSP that publishes parse/type/grade diagnostics for
`.ax` buffers, driven by the self-hosted front end, in at least one editor. The food
exists (ADR-0115: stable `error[AXnnnn]` codes, `check --json`, positioned diagnostics);
no server exists. Hover/go-to-def (artex-0tb.6), the VS Code extension (artex-0tb.8), and
lints (artex-0tb.9) are later riders on this skeleton.

## Decision

**A new `lsp` verb inside `axc`, written in Artex in the selfhost unit** (substrate rule
ADR-0068 — no Rust, no C, no Node bridge; precedent: zls-in-Zig, ols-in-Odin, `gleam lsp`
in the compiler binary). The server process is a **single-threaded stdio loop doing
protocol framing + document store + debounce only**; every check runs in a **fresh child
`axc` process**; checks trigger **on-change**, debounced via a new **`sys_poll`
intrinsic**.

### Execution model (the critic-driven core)

- **Child-per-check, never in-process.** Measured: a fresh un-GC'd child checks a
  300-line/4-module project in 0.2s and a compiler-scale unit in 2.0s; a long-lived
  GC-on process takes 0.7s/31s for the same (GC tax 3.5–15×), and GC-off leaks
  170MB–2.5GB *per check*. Decisively: the recursive-descent front end SIGSEGVs on
  adversarial mid-edit buffers (probed, 500k-deep nesting) — in a child that is one
  failed check; in-process it is a dead server. The child-invoke reuses the
  write-temp/`system()`/read-back pattern of `axc_test` and ADR-0119's `interp_child`.
- **On-change via `sys_poll`.** The runtime gains a `poll(2)` intrinsic (one `declare` +
  one rt.ax wrapper — the same additive move as `sys_dlopen`). The loop blocks on stdin
  normally; after a `didChange` it polls with a ~300ms timeout: more input → drain and
  coalesce; timeout → check the **latest** version only. Stale suppression twice over:
  the server skips checks for superseded versions, and `publishDiagnostics` carries
  `version` so the client discards races. `didSave` additionally triggers an immediate
  check; `didOpen` checks at once.
- **The buffer-overlay verb** — the one edit to existing compiler code, and the mechanism
  every architecture needs: `unit_check_json`'s `src` is the *resolved unit*, and both
  `unit_resolve_err` and `dg_locate` re-read modules from disk through `module_src`
  (the resolver's documented single chokepoint — and, probed in S3, the *only* source-
  read site: entry, deps, and position mapping all funnel through it). Landed shape
  (S3, amending the draft's internal-verb idea): an **env-var overlay contract** — when
  `AX_LSP_OVERLAY_PATH` byte-exactly equals the final path the resolver constructs
  (`"${dir}${stem}.ax"`; for the entry that is the `.ax`-suffixed argument string
  itself), `module_src` reads `AX_LSP_OVERLAY_FILE` instead of disk. The spawner sets
  the env on the child (`AX_LSP_OVERLAY_PATH=<entry> AX_LSP_OVERLAY_FILE=<tmp> axc
  check --json <entry>`), passes the identical `.ax`-suffixed entry string, and keeps
  the temp buffer unchanged for the child's whole lifetime (it is read several times
  per check). Env unset → byte-identical to today. v1 overlays exactly one path;
  multi-buffer overlay is future work.
- **The child's verdict is its `dg_json` line** (or empty + exit 0), parsed by the
  server's new JSON parser. Precondition: `js_esc` must emit *valid* JSON — today raw
  control bytes and broken UTF-8 pass through (probed: a lex error on `é` emits a lone
  0xC3 byte). Fixing that (bead artex-td6w) rides this campaign, since the LSP wire
  needs the sanitizer regardless and `check --json` consumers are bitten today.

### Protocol scope (v1, diagnostics only)

- Handle: `initialize`/`initialized`, `shutdown`/`exit`, `textDocument/didOpen`,
  `didChange`, `didSave`, `didClose`; JSON-RPC error `-32601` for unknown *requests*;
  ignore `$/` notifications. EOF on stdin → exit (covers editor crash: pipe close is
  EOF; no parent-PID polling needed). Exit 0 after `shutdown`, 1 without.
- Capabilities: `positionEncoding: "utf-16"`, `textDocumentSync: { openClose: true,
  change: 1 (Full), save: true }`. **Push** diagnostics (`publishDiagnostics` with
  `version`), not 3.17 pull. `didClose` publishes `[]` to clear.
- Framing: `Content-Length: N\r\n\r\n` + exactly N bytes. Headers via `read_line`
  (tolerate the retained `\r`; accept and ignore `Content-Type`); bodies via a new
  `read_n` that **loops on short reads** (pipes deliver partial reads; the single-shot
  `ax_read_file` pattern is wrong here — and `read_line` is O(n²)/byte-per-syscall,
  headers-only). Content-Length is capped (16MB) — over-cap drains and errors rather
  than allocating from a corrupt header. Protocol bytes go out via `sys_write` (fd 1),
  logs via `sys_fwrite` to fd 2; never `print` on the protocol channel.
- Dep-URI lifecycle: the ≤1 diagnostic may land in an imported file; the server
  remembers the last-published URI per document and publishes `[]` there when the
  target moves, so no squiggle is ever stranded.

### Positions

Compiler diagnostics are 1-based line + 1-based **byte** column (probed; and the column
can point *mid-UTF-8-sequence*). The server converts against the stored buffer text:
0-based line; walk the line's bytes to the column decoding UTF-8, counting UTF-16 code
units (astral → 2), clamping to a scalar boundary. Range end: scan forward over
identifier bytes for a word extent, else start+1; unpositioned (`line:0,col:0`) → zero-
width at (0,0). One tested function; this byte→UTF-16 contract is the part that cannot
be quietly retrofitted once editors depend on it.

### Ships with, and scope walls

- **Spawn contract:** v1 editors launch `scripts/ax lsp` — it `exec`s `axc` (clean
  stdio) and provides `AX_STD_DIR`, `ulimit -s unlimited`, and `AX_GC=1` **for the
  server process only** (children run un-GC'd; the OS reclaims them). Bare-binary spawn
  currently yields *false* AX0004s because missing std modules vanish silently —
  argv(0)-relative std discovery is bead artex-ski9, not this campaign.
- **≤1 diagnostic per check, accepted.** The front end stops at the first error
  (`unit_check_raw` short-circuit). One squiggle at a time matches today's CLI; the
  multi-diagnostic front end is its own campaign (the artex-jict thread).
- **Dogfood:** the selfhost unit currently fails its own check (pre-existing AX0008
  `streq` at eval.ax — the artex-ilt3 strict-resolve residue), which would pin a stale
  error when editing the compiler with its own LSP. Owner-decided: probe it first; fix
  in-campaign iff it is a small targeted import fix, else scope out and document.
- **Non-goals for v1:** hover/defs (0tb.6) · VS Code extension (0tb.8) · lints (0tb.9)
  · multi-error · verify-report positions (artex-jict) · incremental sync · pull
  diagnostics · workspace-wide checking · multi-buffer overlay · `didChangeWatchedFiles`.

### New code (all Artex, all in the selfhost unit)

`json.ax` (parser: objects/arrays/strings incl. `\uXXXX` + surrogate pairs/numbers/
literals — the largest new module, reusable later), string food (`index_of`, `read_n`),
`lsp.ax` (framing, dispatch, store, debounce, position conversion, publish builder), the
overlay verb + `js_esc` sanitize (the only edits to existing code), verb wiring in
`axc_main` + the `scripts/ax` allow-list. The unit has no dead-fn elimination
(`ll_funcs` emits every ftable entry — bead artex-nog6), so this costs ~+375KB IR /
~+60KB seed. Tolerable; the prune is a standalone win filed separately.

## Slices (each gated: fixpoint → re-bless → suite; one gate-holder; per-slice commits)

- **S0** (conditional): probe the selfhost AX0008 `streq`; targeted fix iff small.
- **S1**: string food + `json.ax` + its `.ax` tests. Additive, fixpoint-neutral.
- **S2**: `sys_poll` intrinsic + `read_n`. The runtime-surface slice.
- **S3**: overlay verb + `js_esc` sanitize (closes artex-td6w).
- **S4**: framing loop + lifecycle. Acceptance: scripted-session byte-diff (pipe canned
  framed bytes into `axc lsp`, assert exact framed responses — the server is
  single-threaded and order-preserving, so output is byte-stable).
- **S5**: document store + didOpen/didChange/didSave/didClose + debounce/drain +
  child-per-check + positions + publish + dep-URI clearing. Acceptance: scripted
  sessions covering a known AX0004, a non-ASCII line (UTF-16 conversion proven), a
  mid-sequence column, didClose-clears, dep-URI clear, stale-version drop.
- **S6**: `docs/editors/neovim.md` (the ~6-line `vim.lsp.config` snippet, cmd =
  `scripts/ax lsp`); manual acceptance in Neovim recorded on the bead; close
  artex-0tb.5.

## Risks owned

The debounce/drain loop is the one unprobed complexity (the accepted cost of on-change
now); its failure mode — stuck/stale diagnostics — is fenced by the scripted-session
tests and version stamps. LSP code is string-heavy and `${` in Artex strings is live
syntax — JSON-in-string literals must escape it (`\${`), a standing authoring hazard.
Payload-derived strings must never reach `ax_cstr` consumers (paths, `system`) unchecked
— NUL truncates there while Str itself is length-based and NUL-safe. Temp files per
check are cleaned eagerly; child invocation quotes/validates paths before `system()`.
