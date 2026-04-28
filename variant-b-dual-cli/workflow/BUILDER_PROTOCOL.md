# BUILDER_PROTOCOL — Variant B

> Read by the builder-pass `claude -p` invocation each cycle. The planner pass reads `PLANNER_PROTOCOL.md` instead. Do NOT read `PLANNER_PROTOCOL.md`.

## At task start, read these files only

1. `CLAUDE.md` — project rules and architecture.
2. `NEXT_TASK.md` — the spec the planner just wrote. Your primary work order.

**Do NOT read** `TASK_LIST.md` (except to mark done at the end), `PLANNER_PROTOCOL.md`, or any other workflow file. `NEXT_TASK.md` contains everything you need.

## Build discipline

Implement exactly what `NEXT_TASK.md` asks — no more.

- Do NOT add endpoints, fields, or features not specified in `NEXT_TASK.md`.
- Do NOT build custom implementations when a library call suffices.
- Do NOT add exhaustive error handling for edge cases.
- Do NOT create abstract base classes or plugin systems for things with one implementation.
- Do NOT scaffold files for future tasks.
- Keep implementations short and direct.

## Build verification

Run both commands from `CLAUDE.md` §4. Both must exit 0.

If a command fails: fix, re-run. If you can't fix it in a reasonable attempt, mark the task `⚠️ Blocked` in `TASK_LIST.md` with a reason and stop.

## At task end

1. Mark the task `[x]` in `TASK_LIST.md` with today's date — example: `- [x] S1.1 — Title (2026-04-28)`.
2. Done. Do NOT write summaries, narratives, retrospectives, or "next step" suggestions. The next planning pass and the git log are the audit trail.

`loop.sh` will git-commit the diff after you exit. You don't need to commit anything yourself.
