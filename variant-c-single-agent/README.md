# Variant C — Single Agent

> One `claude -p` call per cycle, two phases (plan + implement) inside one session. The leanest variant.

## Use this variant when

- You want unattended overnight cycles with the lowest per-cycle cost.
- You don't need a mid-cycle artifact to inspect or rerun.
- You trust the model to plan and immediately implement what it just planned.

## How it works

Each cycle is **one `claude -p` call** that runs five steps in sequence:

1. Verify the previous task didn't regress (file map check + quick build-verify).
2. Plan the next task — if the top of `TASK_QUEUE.md` is a stub, expand it inline. If it already has a full spec, skip.
3. Implement.
4. Run build-verify until both commands exit 0.
5. Move the task to **Done** in `TASK_QUEUE.md`, strip the inline spec, update the status table.

Then `loop.sh` git-commits with a message like `cycle 7 — S1.3 add login endpoint` and starts the next cycle.

The plan and implement phases live in one prompt. There's no separate `NEXT_TASK.md` artifact between them — the spec lives inline at the top of `TASK_QUEUE.md` while the task is active, and gets stripped when the task is done.

## Files

```
variant-c-single-agent/
├── workflow/
│   ├── CLAUDE.md         # project rules; loaded by the agent each cycle
│   ├── ROLES.md          # the five-step per-cycle protocol
│   └── TASK_QUEUE.md     # queue + active inline spec on the top task
├── claude-settings/settings.local.json
└── scripts/loop.sh       # one claude -p call per cycle
```

Four files, two of which are functional artifacts the user customizes (`CLAUDE.md` and `TASK_QUEUE.md`). `ROLES.md` and the bash script are protocol — leave them alone.

## Quick start

1. Copy this variant's contents into your project (`workflow/`, `scripts/`, `.claude/settings.local.json`).
2. Fill in placeholders in `workflow/CLAUDE.md` and `scripts/loop.sh`.
3. Replace the worked example in `workflow/TASK_QUEUE.md` with your S1.1.
4. Run `bash scripts/loop.sh 5`.

`TASK_QUEUE.md` ships with a worked example (a user signup endpoint) so you can see the inline-spec pattern. Replace it before running.

## Why this shape

The bet is that for most cycles, "plan" and "implement" don't need to be separate processes — the same model can do both in one session, and the savings on context handoffs and CLI overhead are real. The trade-off is no human review gate and no inspectable mid-cycle artifact. If you find the planning quality slipping, upgrade to B (two passes with explicit `NEXT_TASK.md`) or A (human-supervised planner).

## Compared to A and B

- **A** has a human-supervised planner — best quality, slowest cycles, most files.
- **B** has an autonomous planner as a separate `claude -p` call — preserves the file split without the human gate.

See `../docs/COMPARISON.md` for the full table.
