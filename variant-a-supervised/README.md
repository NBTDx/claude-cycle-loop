# Variant A — Supervised

> Human-reviewed planner + autonomous builder. Most files, most quality control.

## Use this variant when

- Tasks are non-trivial enough that a wrong plan costs more than a wrong human review.
- You're available to plan a task before letting the build run.
- You want a visible artifact (`NEXT_TASK.md`) you can revise before any code is written.

## How it works

1. **You write the next task spec** by talking to a long-context AI of your choice — Cowork, claude.ai, ChatGPT, Cursor in chat mode, even `claude` in interactive mode. Give the AI access to the repo (or paste the relevant files), have it follow `workflow/PLANNER_PROTOCOL.md`, and save the output as `workflow/NEXT_TASK.md`.

2. **You review `NEXT_TASK.md`.** Edit anything off. The do-NOT lines and acceptance criteria are the parts most worth scrutinizing.

3. **You run `bash scripts/loop.sh`.** This launches `claude -p` headless against `workflow/CLAUDE.md` + `workflow/BUILDER_PROTOCOL.md` + `workflow/NEXT_TASK.md`. The agent implements, runs build-verify, appends to `BUILD_LOG.md`, marks the task done in `TASK_LIST.md`.

4. **Loop:** plan the next task in your AI surface, review, run builder, repeat.

The build step alone is autonomous. The plan step alone is supervised. Combined, the human is in the loop between every plan and every build, but never sits at a terminal watching the agent code.

## Files

```
variant-a-supervised/
├── workflow/
│   ├── CLAUDE.md                # project rules; both planner and builder load this
│   ├── PLANNER_PROTOCOL.md      # what your long-context AI does at planning time
│   ├── BUILDER_PROTOCOL.md      # what claude -p does inside loop.sh
│   ├── NEXT_TASK_TEMPLATE.md    # structure planner fills in
│   ├── NEXT_TASK.md             # current task spec — planner writes, builder reads (created on first plan)
│   ├── TASK_LIST.md             # backlog + status
│   └── BUILD_LOG.md             # builder appends; planner verifies
├── claude-settings/settings.local.json
└── scripts/loop.sh              # one cycle by default — run after each plan
```

## Quick start

1. Copy this variant's contents into your project (`workflow/`, `scripts/`, `.claude/settings.local.json`).
2. Fill in placeholders in `workflow/CLAUDE.md` and `scripts/loop.sh` (`{{PROJECT_DIR}}`, `{{AGENT_MODEL}}`).
3. Seed `workflow/TASK_LIST.md` with your first sprint's tasks.
4. **Plan task S1.1** with the AI surface of your choice. Two recipes:

   **(a) Tools with filesystem access** (Cowork, Claude Code interactive, Cursor): point them at the repo root. Tell the AI: *"Follow `workflow/PLANNER_PROTOCOL.md`. Write `workflow/NEXT_TASK.md` for the top unchecked task in `TASK_LIST.md`."*

   **(b) Chat AIs without filesystem access** (claude.ai web, ChatGPT): paste these files into one message — `workflow/CLAUDE.md`, `workflow/PLANNER_PROTOCOL.md`, `workflow/NEXT_TASK_TEMPLATE.md`, `workflow/TASK_LIST.md`, current `workflow/BUILD_LOG.md` — plus any requirements docs the protocol references. Tell the AI to write the contents of `NEXT_TASK.md` for the top unchecked task. Save its output as `workflow/NEXT_TASK.md`.

5. **Review and edit** `workflow/NEXT_TASK.md`. The do-NOT lines and acceptance criteria are the parts most worth scrutinizing.
6. Run `bash scripts/loop.sh`. The builder implements `NEXT_TASK.md`, runs build-verify, appends to `BUILD_LOG.md`, marks the task done in `TASK_LIST.md`.
7. Repeat from step 4 for the next task.

## Why this shape

The planner needs long context (whole-repo awareness, the brief, prior decisions) and benefits from a human checking its work. The builder needs speed and isolation — give it one tight spec and let it execute. Splitting them lets each side use the right tool. The handoff is `NEXT_TASK.md`: a markdown file that's small enough to inspect and edit, and structured enough that the builder can't get lost.

## Compared to B and C

- **B** automates the planner via a second `claude -p` call. Same file structure as A, no human review.
- **C** collapses planner and builder into one `claude -p` call with two phases. Fewer files, no review, fastest cycles.

See `../docs/COMPARISON.md` for the full trade-off table.
