# CLAUDE.md — {{PROJECT_NAME}}

> **Template.** Replace every `{{PLACEHOLDER}}` with project-specific content, then commit. Once filled in, this file becomes the single source of truth for any agent working in the repo.
>
> Per-cycle protocol: see `ROLES.md`.
> Current work queue and active spec: see `TASK_QUEUE.md`.
> Why this scaffold is shaped the way it is: see `DESIGN_NOTES.md`.

---

## 1. What this repo is

{{One paragraph: what you're building, who it's for, and what "shipped" means. Concrete enough that an agent reading only this paragraph knows whether a proposed change is in-scope.}}

Example:

> A FastAPI + React TODO app. Single-tenant, no auth for v1. "Shipped" means a user can create, complete, and delete tasks against a Postgres backend, with the React UI built and served by the API in production.

---

## 2. Architecture

Only create a directory below when the task actively needs it.

```
{{project-root}}/
├── {{apps/api/}}             # {{describe — e.g. FastAPI + SQLAlchemy + Alembic}}
├── {{apps/web/}}             # {{describe — e.g. React + Vite + Tailwind}}
├── {{deploy/}}               # {{Dockerfiles, compose, scripts}}
├── {{docs/}}                 # {{ADRs, runbooks}}
└── workflow/                 # CLAUDE.md, ROLES.md, TASK_QUEUE.md (this folder)
```

External services this project depends on: {{list them — e.g. Postgres (local), Sentry (prod), Stripe (prod). Order them by integration order so an agent picking up a task knows what's already wired.}}

---

## 3. Coding patterns

{{Pick the conventions you actually want enforced. Be concrete — patterns the agent can pattern-match against existing code. Example sections:}}

### Backend (`{{apps/api}}`)

- **Modules** are vertical slices: `{{tasks/, users/, ...}}`. Each module has `router.py`, `service.py`, `schemas.py`, `models.py`, `tests/`.
- **Response envelope:** every endpoint returns `{ "data": ..., "error": null }` or `{ "data": null, "error": {code, message} }`. One helper in `{{apps/api/core/http.py}}`.
- **DB access** goes through a service class, never directly from a router.
- **Secrets** are read from env only. Never committed.
- **Migrations** are {{Alembic}}. One migration per task that changes schema.

### Frontend (`{{apps/web}}`)

- **Feature folders** under `{{src/features/}}`: {{tasks/, ...}}.
- **State:** {{Zustand}} for client state, {{React Query}} for server state.
- **UI primitives:** {{Radix + Tailwind, no other component library}}.
- **Typography / colors:** {{e.g. font Inter; accent #2563eb}}.

---

## 4. Build verification

```bash
# Backend — run after every backend change
{{cd apps/api && .venv/bin/ruff check . && .venv/bin/pytest -x}}

# Frontend — run after every frontend change
{{cd apps/web && npm run typecheck && npm run build}}
```

A task is considered done only when both commands above exit 0 AND the acceptance criteria in the queued task's spec are met.

---

## 5. Workflow at a glance

One agent per cycle. The loop is:

1. Agent reads `CLAUDE.md` + `ROLES.md` + `TASK_QUEUE.md`.
2. Verifies the previous task's acceptance criteria (quick grep + smoke).
3. Picks the top unchecked task and reads its inline spec.
4. Implements, runs build verification, updates the queue + git commits.
5. `loop.sh` commits and moves to the next cycle.

Full details in `ROLES.md`. Why this shape: `DESIGN_NOTES.md`.

---

## 6. Rules

- ALWAYS build-verify after code changes (section 4).
- ALWAYS {{your project's most load-bearing convention}}.
- Do NOT install a package without checking if an existing dependency covers the need.
- Do NOT create files outside the architecture in section 2.
- Do NOT hardcode secrets — env only.
- {{Project-specific rules go here.}}
