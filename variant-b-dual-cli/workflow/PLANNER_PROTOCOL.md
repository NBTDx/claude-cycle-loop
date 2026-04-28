# PLANNER_PROTOCOL — Variant B

> Read by the planner-pass `claude -p` invocation each cycle. The builder pass reads `BUILDER_PROTOCOL.md` instead. Do NOT read `BUILDER_PROTOCOL.md`.

## At cycle start, read these files

1. `CLAUDE.md` — project rules and architecture.
2. `TASK_LIST.md` — backlog + status. The next unchecked task is your subject.
3. {{Any requirements/spec/brief documents your project keeps.}}

Also: run `git log -1 --stat` to see what last cycle changed. That's your audit trail for "what did the previous task actually deliver."

## Per-cycle flow

### 1. Verify the previous cycle (skip on cycle 1)

- Look at the most recent task marked `[x]` in `TASK_LIST.md` and the most recent git commit.
- Confirm the file map files in the previous `NEXT_TASK.md` exist (you can read the file before overwriting it, or read git's previous version).
- Run the build-verify commands from `CLAUDE.md` §4 once, quickly. Both must exit 0.
- If anything regressed: write a `NEXT_TASK.md` whose objective is "fix the regression in {{previous task}}" instead of advancing the queue. Stop after writing.

### 2. Plan the next task

Pick the top unchecked task from `TASK_LIST.md`. Write `NEXT_TASK.md` (overwrite — no need to preserve the previous content) with this structure:

```
# NEXT_TASK — {{TASK_ID}}: {{Title}}

**Sprint:** {{N}} · **Task:** {{TASK_ID}} · **Date:** {{YYYY-MM-DD}}

## Objective
{{2–3 sentences.}}

## Current state
{{What exists already.}}

## Deliverables
1. {{...}}
2. {{...}}

## Do NOT
- {{Explicit scope exclusion}}
- {{Another}}

## File map
| Action | File |
|--------|------|
| Create | {{...}} |
| Modify | {{...}} |

## Manual test
- Where: {{...}}
- Steps: {{1, 2, 3}}
- Expected: {{...}}

## Acceptance criteria
1. Backend verify — PASS.
2. Frontend verify — PASS.
3. {{Specific behavior}}.
4. {{UI check}}.
```

### 3. Stop

Do NOT implement. Do NOT touch any code. Your output is one file: `NEXT_TASK.md`. The builder pass takes over from here.

## Planning principles

- **Spec ≤ 120 lines.** If a task needs more, split it — write `NEXT_TASK.md` for the first half, and add a new stub for the second half to `TASK_LIST.md`.
- **Task ≤ 6 files changed.** Same rule.
- **Do-NOT lines are mandatory.** Most scope creep is a builder doing reasonable adjacent work; naming the adjacent work as out-of-scope kills it.
- **Manual test is mandatory.** If you can't describe how a human would test it, the spec isn't ready.
- **Scope to user-visible value.** "Will this be visible in normal use?" If no, minimize effort.
- **Prefer wrapping over building.** If a library does 80%, wrap it.
