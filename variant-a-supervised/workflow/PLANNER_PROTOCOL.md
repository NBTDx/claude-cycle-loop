# PLANNER_PROTOCOL — Variant A

> Read by the human-supervised planner: any long-context AI surface (Cowork, claude.ai, ChatGPT, Cursor, etc.).
> The builder (`claude -p` inside `loop.sh`) reads `BUILDER_PROTOCOL.md` instead. They must not read each other's protocol.

## At planning start, read these files

1. `CLAUDE.md` — project rules and architecture.
2. `NEXT_TASK_TEMPLATE.md` — the structure your `NEXT_TASK.md` must follow.
3. `TASK_LIST.md` — backlog and current sprint.
4. `BUILD_LOG.md` — last entry, to confirm the previous task verified clean. Skip on cycle 1 (no previous entry yet).
5. {{Any requirements/spec/brief documents your project keeps.}}

## Output

1. **Write `NEXT_TASK.md`** following `NEXT_TASK_TEMPLATE.md`.
   - MUST include: objective, current state, deliverables, file map, do-NOTs, acceptance criteria, manual test.
   - MUST NOT duplicate `CLAUDE.md` rules or paste requirements verbatim — link or summarize.
   - Target: under 120 lines.
2. **Append a verification line** to the previous entry in `BUILD_LOG.md` (skip on cycle 1 — there's no previous entry yet), one of:
   - `**Verification:** ✅ Verified` — build verify passed and acceptance criteria look met.
   - `**Verification:** ⚠️ Partial — {{reason}}` — build passed but acceptance criteria only partly met.
3. **Update `TASK_LIST.md`** if anything in the sprint plan needs adjusting (new task discovered mid-sprint, scope split, deferral).

## Planning principles

When writing the spec, apply these filters:

- **Scope to user-visible value.** Ask: "Will this be visible in normal use?" If no, minimize effort.
- **Prefer wrapping over building.** If a library does 80%, wrap it with a thin API and UI.
- **Spec the happy path.** Edge cases that won't occur in normal use don't belong in the spec.
- **Do-NOT lines are mandatory.** Explicitly tell the builder what NOT to build. This prevents scope creep more effectively than omission.
- **Manual test is mandatory.** If you can't describe how a human would test it, the spec isn't ready.
- **Frontend > backend depth** for visible tasks.

## Task sizing

One `NEXT_TASK.md` = one PR-sized unit. Guideline: ≤ 6 files changed, one coherent feature or fix. If a feature spans more, split into sequential tasks and put the rest back in `TASK_LIST.md`.

## Verification criteria

A task is **✅ Verified** when:
- Build verify commands in `CLAUDE.md` §4 both exit 0.
- Acceptance criteria in `NEXT_TASK.md` are met.
- No regressions in existing functionality.

Mark **⚠️ Partial — {{reason}}** if build passes but acceptance criteria are only partly met.

## Maintenance (every ~5 tasks or sprint boundary)

- Archive `BUILD_LOG.md` entries older than the current sprint to `.claude/archive/`.
- Collapse the completed sprint in `TASK_LIST.md` to one line per task.
- Confirm no deprecated files have reappeared in the active tree.
