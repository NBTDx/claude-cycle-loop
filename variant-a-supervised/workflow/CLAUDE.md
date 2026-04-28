# CLAUDE.md — {{PROJECT_NAME}}

> **Template.** Replace every `{{PLACEHOLDER}}` with project-specific content, then commit. Once filled in, this file is loaded by both the planner (your long-context AI) and the builder (`claude -p` inside `loop.sh`). It's the shared rulebook.

---

## 1. What this repo is

{{One paragraph: what you're building, who it's for, and what "shipped" means. Concrete enough that an agent reading only this paragraph knows whether a proposed change is in-scope.}}

---

## 2. Architecture

Only create a directory below when the task actively needs it.

```
{{project-root}}/
├── {{apps/api/}}             # {{describe}}
├── {{apps/web/}}             # {{describe}}
├── {{deploy/}}               # {{describe}}
└── workflow/                 # this folder
```

External services this project depends on: {{list them in integration order}}.

---

## 3. Coding patterns

{{Replace this whole section with conventions you actually want enforced. Be concrete — patterns the agent can pattern-match against existing code. Examples:}}

### Backend

- {{e.g. "Modules are vertical slices: `users/`, `tasks/`. Each has `router.py`, `service.py`, `schemas.py`, `models.py`, `tests/`."}}
- {{e.g. "Response envelope: `{ data, error }` from one helper."}}
- {{e.g. "DB access through service classes only; routers don't touch the session."}}

### Frontend

- {{e.g. "Feature folders under `src/features/`."}}
- {{e.g. "Zustand for client state; React Query for server state."}}

---

## 4. Build verification

```bash
# Backend — run after every backend change
{{cd apps/api && .venv/bin/ruff check . && .venv/bin/pytest -x}}

# Frontend — run after every frontend change
{{cd apps/web && npm run typecheck && npm run build}}
```

A task is done only when both commands above exit 0 AND the acceptance criteria in `NEXT_TASK.md` are met.

---

## 5. Workflow at a glance

This variant uses **a human-supervised planner + an autonomous builder**.

1. You (with help from any long-context AI) write `NEXT_TASK.md` per `PLANNER_PROTOCOL.md`.
2. You review and edit `NEXT_TASK.md`.
3. `bash scripts/loop.sh` launches `claude -p` against `BUILDER_PROTOCOL.md`. The builder implements `NEXT_TASK.md`, runs the build verification above, appends to `BUILD_LOG.md`, marks the task in `TASK_LIST.md`.
4. Repeat from step 1.

---

## 6. Rules

- ALWAYS build-verify after code changes (section 4).
- ALWAYS {{your project's most load-bearing convention}}.
- Do NOT install a package without checking if an existing dependency covers the need.
- Do NOT create files outside the architecture in section 2.
- Do NOT hardcode secrets — env only.
- {{Project-specific rules go here.}}
