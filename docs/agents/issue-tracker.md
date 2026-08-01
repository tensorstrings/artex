# Issue tracker: beads (`bd`)

Issues and PRDs for this repo live in **beads** — a local, git-versioned issue
tracker with first-class dependency support. The skills (`to-issues`, `triage`,
`to-prd`, `qa`) drive it through the `bd` CLI, not through markdown files or a
remote web tracker.

Run `bd prime` once per session for the full workflow context.

## Conventions

- Issue IDs are content-hashed: `artex-<hash>` (e.g. `artex-a3f2dd`). Never
  invent or renumber IDs — let `bd create` assign them.
- **Types** (`bd types`): `epic`, `story`, `feature`, `task`, `bug`, `chore`,
  `spike` (timeboxed investigation), `decision` (ADR), `milestone`. Pick the
  type that matches the work; default `task`.
- **Statuses** (`bd statuses`): `open` → `in_progress` → `closed`, plus
  `blocked`, `deferred`, `pinned`. Triage *roles* are layered on top as labels —
  see `triage-labels.md`.
- **Dependencies** are the point of beads. Use them instead of prose ordering:
  `bd dep add <child> <parent>` / `bd link`. Then `bd ready` surfaces only work
  with no open blockers.
- One epic per feature; child stories/tasks linked under it (`bd epic`,
  `bd children <epic-id>`). Tracer-bullet vertical slices become the child
  issues (see `to-issues`).

## When a skill says "publish to the issue tracker"

Create issues with `bd create`:

```bash
bd create --type feature -t "Title" -d "Body / acceptance criteria"
# batch from a markdown or graph-JSON file:
bd create -f path/to/issues.md
# quick capture, returns only the new ID:
bd q "One-line thing to not forget"
```

Wire up ordering after creating: `bd dep add <blocked-id> <blocker-id>`.

## When a skill says "fetch the relevant ticket"

```bash
bd ready                 # available work (no open blockers)
bd list                  # all issues, filterable
bd show <id>             # full detail of one issue
bd query "<expr>"        # query language; bd search "<text>" for full-text
```

The user will normally pass an `artex-<hash>` ID or a query directly.

## Working an issue

```bash
bd update <id> --claim   # atomically claim (sets in_progress + assignee)
bd note <id> "progress"  # append a working note
bd comment <id> "..."    # threaded comment
bd close <id>            # complete
```

## Sync (when asked)

Beads stores issues in a local Dolt DB; `.beads/issues.jsonl` is a passive
export, **not** the source of truth. Do not `bd import` during normal work.
Cross-machine sync is `bd dolt push` / `bd dolt pull` once a git remote exists —
only run these when explicitly asked (see the Agent Context Profiles in
`AGENTS.md`; default is conservative — no commits/pushes without approval).
