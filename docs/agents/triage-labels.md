# Triage Labels

The skills speak in terms of five canonical triage roles. In beads, these are
applied as **labels** (orthogonal to an issue's `status`), so a single issue can
carry both a workflow status (`open`/`in_progress`/…) and a triage role.

| Role in mattpocock/skills | Label in beads      | Meaning                                  |
| ------------------------- | ------------------- | ---------------------------------------- |
| `needs-triage`            | `needs-triage`      | Maintainer needs to evaluate this issue  |
| `needs-info`              | `needs-info`        | Waiting on reporter for more information |
| `ready-for-agent`         | `ready-for-agent`   | Fully specified, ready for an AFK agent  |
| `ready-for-human`         | `ready-for-human`   | Requires human implementation            |
| `wontfix`                 | `wontfix`           | Will not be actioned                     |

Apply / remove with the `bd` label commands:

```bash
bd label add <id> ready-for-agent      # apply a role
bd tag <id> needs-info                 # alias for adding a label
bd label remove <id> needs-triage      # clear a role when it transitions
bd list --label ready-for-agent        # find all issues in a role
```

When a skill mentions a role (e.g. "apply the AFK-ready triage label"), use the
corresponding beads label from the middle column.

Note: a `wontfix` issue is usually also `bd close`d; `deferred` status pairs
naturally with leaving a `needs-info` label in place. Edit the middle column if
you adopt a different label vocabulary.
