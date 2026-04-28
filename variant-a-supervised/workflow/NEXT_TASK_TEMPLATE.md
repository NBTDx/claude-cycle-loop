# NEXT_TASK — {{TASK_ID}}: {{Title}}

**Sprint:** {{N}} &nbsp;·&nbsp; **Task:** {{TASK_ID}} &nbsp;·&nbsp; **Date:** {{YYYY-MM-DD}}
**Refs:** {{Requirements references, or "N/A"}}

---

## Objective

{{2–3 sentences: what this task achieves and why it matters right now.}}

---

## Current state

{{What already exists that this task builds on — entities, endpoints, views, migrations. Include version numbers, test counts, or anything precise so the builder knows exactly where to start.}}

---

## Deliverables

### 1. {{First deliverable, e.g. "Backend: User entity + CRUD"}}

{{Specific instructions — file paths, class names, schemas, method signatures.}}

### 2. {{Second deliverable, e.g. "Frontend: User list page"}}

{{...}}

---

## Do NOT

- {{Explicit scope exclusion — e.g. "Do NOT add email verification — separate task"}}
- {{Another — e.g. "Do NOT add new npm packages"}}

---

## File map

| Action | File |
|--------|------|
| Create | {{path/to/new/file.py}} |
| Modify | {{path/to/existing/file.py — what to change}} |

---

## Manual test

- **Where.** {{e.g. http://localhost:5173/users}}
- **Steps.** {{1. ... 2. ... 3. ...}}
- **Expected.** {{Specific observable outcome.}}
- **Result.** ☐ Works &nbsp; ☐ Broken — {{reason}}

---

## Acceptance criteria

1. {{Backend verify command from CLAUDE.md §4}} — PASS.
2. {{Frontend verify command from CLAUDE.md §4}} — PASS.
3. {{Specific behavior — e.g. "GET /api/v1/users returns 200 with list"}}.
4. {{UI check — e.g. "User list page renders cards with name/email"}}.
