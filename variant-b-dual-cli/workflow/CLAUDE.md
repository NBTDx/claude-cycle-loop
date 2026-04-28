# CLAUDE.md — {{PROJECT_NAME}}

> **Template.** Replace every `{{PLACEHOLDER}}` with project-specific content, then commit. Loaded by both the planner pass and the builder pass each cycle.

---

## 1. What this repo is

{{One paragraph: what you're building, who it's for, and what "shipped" means.}}

---

## 2. Architecture

```
{{project-root}}/
├── {{apps/api/}}             # {{describe}}
├── {{apps/web/}}             # {{describe}}
├── {{deploy/}}
└── workflow/                 # this folder
```

External services: {{list in integration order}}.

---

## 3. Coding patterns

{{Replace this whole section with conventions for your stack. Examples follow:}}

### Backend

- {{Vertical-slice modules; service classes; response envelope; etc.}}

### Frontend

- {{Feature folders; client/server state libraries; UI primitives.}}

---

## 4. Build verification

```bash
{{cd apps/api && .venv/bin/ruff check . && .venv/bin/pytest -x}}
{{cd apps/web && npm run typecheck && npm run build}}
```

Both must exit 0 for a task to be considered done.

---

## 5. Workflow at a glance

This variant uses **two `claude -p` passes per cycle**.

1. **Planner pass** reads `CLAUDE.md` + `PLANNER_PROTOCOL.md` + `TASK_LIST.md` + recent git log. Verifies last cycle. Writes `NEXT_TASK.md`.
2. **Builder pass** reads `CLAUDE.md` + `BUILDER_PROTOCOL.md` + `NEXT_TASK.md`. Implements. Verifies. Marks `TASK_LIST.md` done.
3. `loop.sh` git-commits.

`NEXT_TASK.md` is the inter-pass contract. You can inspect or edit it between passes if you stop the loop.

---

## 6. Rules

- ALWAYS build-verify after code changes (section 4).
- ALWAYS {{your project's most load-bearing convention}}.
- Do NOT install a package without checking existing dependencies.
- Do NOT create files outside the architecture in section 2.
- Do NOT hardcode secrets — env only.
- {{Project-specific rules.}}
