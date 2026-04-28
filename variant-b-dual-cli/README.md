# Variant B — Dual CLI

> Two `claude -p` calls per cycle. Planner pass writes `NEXT_TASK.md`; builder pass implements it. Autonomous cycling with an explicit phase boundary you can inspect.

## Use this variant when

- You want autonomy (no human between cycles), but
- You want `NEXT_TASK.md` as a real, inspectable artifact mid-cycle so you can pause, edit, or rerun just the build phase, and
- You're comfortable that the planner is the same model class as the builder (it's not a long-context human-supervised surface).

## How it works

Each cycle is **two `claude -p` calls**:

1. **Planner pass.** Reads `CLAUDE.md` + `PLANNER_PROTOCOL.md` + `TASK_LIST.md` + recent git history. Verifies the previous cycle's task didn't regress. Picks the next stub from `TASK_LIST.md`. Writes a fully-fleshed-out spec to `NEXT_TASK.md`.

2. **Builder pass.** Reads `CLAUDE.md` + `BUILDER_PROTOCOL.md` + `NEXT_TASK.md`. Implements. Runs build-verify. Marks the task done in `TASK_LIST.md`.

3. `loop.sh` git-commits with a message like `cycle 7 — S1.3 add login endpoint`. That commit is the cycle record.

The two passes share state only via files — `NEXT_TASK.md` is the contract. You can `cat workflow/NEXT_TASK.md` between passes (or after `--pause-after-plan` if you wire that in) to inspect what the planner produced.

## Files

```
variant-b-dual-cli/
├── workflow/
│   ├── CLAUDE.md                # project rules; both passes load this
│   ├── PLANNER_PROTOCOL.md      # what the planner pass does
│   ├── BUILDER_PROTOCOL.md      # what the builder pass does
│   ├── TASK_LIST.md             # backlog + status
│   └── NEXT_TASK.md             # rewritten by planner each cycle
├── claude-settings/settings.local.json
└── scripts/loop.sh              # planner pass + builder pass per cycle
```

No `BUILD_LOG.md` — the per-cycle audit trail is the git commit. Once you bring online a real persistence layer (DB row per cycle), even the file-based queue dissolves; the protocol survives, only the backend changes.

## Quick start

1. Copy this variant's contents into your project (`workflow/`, `scripts/`, `.claude/settings.local.json`).
2. Fill in placeholders in `workflow/CLAUDE.md` and `scripts/loop.sh` (`{{PROJECT_DIR}}`, `{{AGENT_MODEL}}`).
3. Seed `workflow/TASK_LIST.md` with your sprint's tasks.
4. Run `bash scripts/loop.sh 5`.

## Why this shape

The split exists for **legibility**, not for using-the-right-tool-for-each-side (both passes are the same CLI). With one big `claude -p` doing plan+implement together, you get nothing visible mid-cycle. With two passes you get an artifact (`NEXT_TASK.md`) you can read, edit, or rerun against. That's the trade.

## Compared to A and C

- **A** keeps the same file structure but the planner is a human-supervised long-context AI, not `claude -p`. Slower per cycle, higher quality on novel tasks.
- **C** collapses the two passes into one `claude -p` call with two phases. Fewer files, slightly cheaper per cycle, no mid-cycle artifact to inspect.

See `../docs/COMPARISON.md` for the full table.
