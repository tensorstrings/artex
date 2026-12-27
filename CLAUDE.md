# Project Instructions for AI Agents

This file provides instructions and context for AI coding agents working on this project.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:6cd5cc61 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/SYNC_CONCEPTS.md for details and anti-patterns.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.
<!-- END BEADS INTEGRATION -->


## Build & Test

**There is no Rust in this repository** (ADR-0068 realized; ADR-0099 step 4 complete — the last
crate cluster retired with epic `artex-3p7v` when the general circuit→AIR arithmetization went
native). The compiler is `compiler/selfhost/*.ax`, built from the checked-in seed
alone; there is no cargo, no `compiler/src`.

The **whole CLI is native `axc`** — use `scripts/ax <check|build|run|emit|verify|test|doc|spec|fmt|repl|lsp>`
(ADR-0098/0099).

**Self-host gate (no-Rust).** `scripts/rebuild-native.sh` (from the repo root) rebuilds `axc` from
the checked-in seed + current source with LLVM's `lli` for the
seed and our own backend for the rest (no C compiler, no linker; macOS: LLVM's `opt` and `llc`, and our linker), and verifies the fixpoint — the
self-hosted compiler re-emits itself and must reproduce `gen2.ll` byte-for-byte (`gen2 == gen3`). It
exits nonzero on divergence and runs in CI (`.github/workflows/ci.yml`). Run it — plus
`scripts/ax-test.sh` (the `.ax` test suite, ADR-0097) — after any change to `compiler/selfhost/*.ax`
or codegen. **Re-bless rule:** after a selfhost edit, run `scripts/rebuild-native.sh --refresh-seed`
then re-run `scripts/rebuild-native.sh` from the canonical seeds.

**Full gate before a push.** `scripts/full-gate.sh` does the re-bless, both suite rounds (our own
backend and LLVM), every fuzzer, smoke, demos and the Lean proofs, side by side under a memory limit
(about 7 minutes on 32 cores). It rewrites `compiler/seed`; do not edit the tree while it runs.

**The native self-hosted toolchain (`artex-0tb.14`).** The compile path runs the self-hosted
compiler as a standalone native binary — Artex → LLVM IR → our own backend, **no Rust, no C
compiler** (ADR-0212/0219; `--backend=llvm` = LLVM's `opt` + `llc`, the default on macOS).

```bash
scripts/rebuild-native.sh            # build `axc` from the checked-in seed + source
                                     # seed refresh IS this + the re-bless rule above — no Rust (ADR-0068)

scripts/ax check <f.ax>              # typecheck + grade-check — the Artex front end (names the error)
scripts/ax build <f.ax>              # compile to a native exe (--backend=llvm: optimized)
scripts/ax run   <f.ax>              # build, then execute
scripts/ax verify <f.ax>             # native verify: failure surface + L1 refinements (Z3-free
                                     #   decidable floor, ADR-0094/0098) + the native Z3 subprocess
                                     #   driver for nonlinear discharge (smt.ax, ADR-0099 step 3)
```

`scripts/ax` routes every command (check/build/run/emit/verify/test/doc/spec/fmt/repl/lsp) to
native `axc`. `ax fmt` is the zero-config formatter (ADR-0114); `ax lsp` is the stdio LSP
server — diagnostics-on-edit from the same front end (ADR-0123, `docs/editors/neovim.md`). `ax test` compiles each test unit and runs it natively, with the interpreter as the
effect-shape fallback (ADR-0102).

## Architecture Overview

See **`ARCHITECTURE.md`** for the implementation and **`CONTEXT.md`** for the language
vocabulary. In one line: **one compiler** — the self-hosted Artex compiler in
`compiler/selfhost/*.ax` (lexer → parse → typecheck/grade → eval/emit → LLVM IR → own.ax),
reborn each build from the checked-in seed (`compiler/seed/axc.ll.gz`); the Rust stage-0 host
that birthed it is deleted (its history: ADR-0068/0098/0099, `git log -- compiler/src`).

## Conventions & Patterns

- Issue tracking via `bd` (see the Beads section above); ADRs in `docs/adr/`.
- After touching `compiler/selfhost/*.ax` or codegen, run the self-host gate
  (`scripts/rebuild-native.sh` + `scripts/ax-test.sh`) — the canary for self-compilation
  regressions — and apply the re-bless rule above.
- **A resolved design becomes an ADR in the same session it is resolved.** Handoffs
  (`docs/handoffs/`, local working notes — untracked, not published) summarize state and
  *point at* ADRs/beads — they must not be the only
  home of a decision (that forked the decision log once; see ADR-0067's history).
- **The substrate endgame is full Artex over LLVM-IR/MLIR — no Rust, no C (ADR-0068).** Any
  new native-floor code must name its port path and be tagged transitional.
