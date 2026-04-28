# TASK_QUEUE

> **Single file** for the active work queue.
>
> Protocol lives in `ROLES.md`. Project rules live in `CLAUDE.md`.
>
> **The top unchecked task IS the next task.** Its spec is inlined right after its title. When a cycle finishes, the agent:
> 1. marks the checkbox `[x]` with a `(cycle N, YYYY-MM-DD)` stamp,
> 2. strips the inline spec (the git commit is the audit trail),
> 3. expands the spec of the new top task, OR, if it's already stubbed, leaves it for the next cycle to refine.

---

## Status

| Sprint | Tasks | Done | Cycle |
|--------|-------|------|-------|
| S1 — Bootstrap | 0 / 4 | 0 | 0 |

**Current cycle:** 0 &nbsp;·&nbsp; **Last verified:** — &nbsp;·&nbsp; **Active spec below:** yes

---

## Queue

### ▶ Active — [S1.1] Wire build-verify into a single `make verify` target

> Worked example. Demonstrates the full inline-spec shape on a stack-agnostic task. Replace with your own first task before running the loop — but consider keeping this one if you don't already have a `make verify`. It exercises the loop's machinery without needing any product code yet.

**Objective.** Make the build-verify commands from `CLAUDE.md` §4 runnable as a single command (`make verify`). This proves the loop's machinery end-to-end — the agent can run it, fail loudly on regressions, and you can run the same thing locally before pushing. It's the smallest real task that exercises the cycle without needing any product code.

**Current state.** `CLAUDE.md` §4 has the project's build-verify commands defined (whatever lint/typecheck/test combo your stack uses). Right now they're documentation; nothing runs them as a single unit. No `Makefile` exists at the repo root.

**Deliverables.**

1. **`Makefile` at the repo root** with a `verify` target that runs both build-verify commands from `CLAUDE.md` §4 in sequence. The target should fail fast — if the first command exits non-zero, the second doesn't run, and `make verify` exits non-zero.
2. **A `help` target** as the default — `make` with no arguments prints the available targets, one line each, using the `## description` convention so the help is self-documenting.
3. **Update `CLAUDE.md` §4** so the canonical command is `make verify`, with the underlying commands kept as a comment block below for reference.

**File map.**

| Action | File |
|--------|------|
| Create | `Makefile` (at repo root) |
| Modify | `workflow/CLAUDE.md` — replace §4 commands with `make verify`, list underlying commands as a `<!-- -->` comment |

**Do NOT.**

- Do NOT add a CI workflow (GitHub Actions, GitLab CI, etc.) — that's S1.2.
- Do NOT add Make targets beyond `verify` and `help` — separate task if and when needed.
- Do NOT modify the underlying build-verify commands themselves — just wrap them.
- Do NOT install `make` if it's somehow missing — assume a Unix-like environment.

**Manual test.**

- **Where.** Repo root in a terminal.
- **Steps.** 1. Run `make` (no arguments) · 2. Run `make verify`
- **Expected.** `make` (no args) prints the help: two lines, one for `verify` and one for `help`, each with a one-line description. `make verify` runs both build-verify commands in sequence; if both succeed, `make verify` exits 0. If either fails, `make verify` exits non-zero and the second command doesn't run.
- **Result.** ☐ Works &nbsp; ☐ Broken — {{reason}}

**Acceptance criteria.**

1. `Makefile` exists at the repo root with `verify` and `help` targets.
2. `make verify` runs both commands from `CLAUDE.md` §4 in sequence and exits 0 on success.
3. `make verify` exits non-zero if either command fails, without running the second one.
4. `make help` (and bare `make`) prints both targets with one-line descriptions.
5. `CLAUDE.md` §4 references `make verify` as the canonical command.

---

### Backlog (stubs — expanded when they reach the top)

- [ ] S1.2 — CI workflow that runs `make verify` on push and PR · catches regressions before merge
- [ ] S1.3 — `make fmt` target wired to your formatter · same wrapping pattern, different command
- [ ] S1.4 — Pre-commit hook that runs `make verify` on changed files · local fast feedback before pushing

### Done

<!--
When a task completes, move it here in the form:
- [x] S1.1 — Wire build-verify into make verify (cycle 1, 2026-04-28)

No inline spec lingers after completion. Diff lives in git.
-->

---

## Conventions

- **One active spec at a time.** Only the top task carries an inline spec; everything below is a stub.
- **Specs are ≤ 120 lines.** If a task needs more, split it.
- **Sprint-sized.** A task = one PR-sized unit (~≤ 6 files changed, one coherent feature or fix).
- **Do-NOT lines are mandatory.** They prevent scope creep more effectively than omission.
- **Manual test is mandatory.** If you can't describe how a human would test it, you can't ship it.
