# ROLES — Per-cycle protocol

> Protocol for the single agent that runs per cycle. This file is generic — leave it as-is unless you're changing the loop's shape itself.
>
> Why one agent instead of planner+builder: see `DESIGN_NOTES.md`.

There is **one agent per cycle.** It plans, implements, verifies, and logs — all in one session. The planner/builder split made sense when the two roles ran in different tools (long-context UI vs. fast CLI); now both are `claude -p` subprocesses, and the split cost one context handoff per cycle with no real benefit. We collapsed it.

---

## Files the agent reads at cycle start

1. `CLAUDE.md` — project rules, architecture, verification commands.
2. `ROLES.md` — this file.
3. `TASK_QUEUE.md` — status, active spec (inline on the top task), backlog stubs.

**Do not read** any long-form product/architecture brief unless a task spec explicitly asks for a specific section. Briefs are long, and the active spec should already contain anything the agent needs.

---

## Per-cycle flow

### 1. Verify the previous task (≤ 5 minutes of work)

Look at the most recent task moved to **Done** in `TASK_QUEUE.md` (the current cycle - 1).

- Check the files listed in its file map actually exist and are wired in.
- Run the verification commands from `CLAUDE.md` §4 once, quickly, to confirm no regression.
- If acceptance criteria are visibly broken, **pause**: add a `⚠️ Regression` note under the task in Done and let the loop stop. Don't silently paper over it.

Skip this step on cycle 1 (no prior task).

### 2. Plan the next task

If the top task already has a fleshed-out inline spec: skip to step 3.

Otherwise, expand the top stub into a full spec using the template structure in `TASK_QUEUE.md` (Objective / Current state / Deliverables / File map / Do NOT / Manual test / Acceptance criteria).

Planning principles:

- **Scope to user-visible value.** "Will this be visible in the product flow?" If no, minimize effort.
- **Prefer wrapping over building.** If a library does 80%, wrap it with a thin API + UI.
- **Happy path only.** Edge cases that won't occur in normal use don't belong in the spec.
- **Do-NOT lines are load-bearing.** Explicitly exclude adjacent-but-out-of-scope work.
- **Frontend > backend depth** for visible tasks.
- **Size cap:** spec ≤ 120 lines, task ≤ 6 files changed. Split if bigger.

### 3. Implement the task

- Follow every deliverable in the inline spec exactly — no more, no less.
- Touch only files listed in the file map.
- Honor `CLAUDE.md` coding patterns.
- Keep implementations short and direct. A 50-line function > a 200-line "extensible" hierarchy.
- If you realize mid-task that the spec is wrong, **stop, update the spec in `TASK_QUEUE.md`, then continue.** Don't silently diverge.

### 4. Verify the build

Run both commands from `CLAUDE.md` §4. Both must exit 0.

If a command fails: fix the issue, re-run. If you can't fix it in a reasonable attempt, mark the task `⚠️ Blocked` in the queue with a reason and stop the cycle.

### 5. Close the cycle

In `TASK_QUEUE.md`:

- Move the task from **Active** to **Done**, checkbox `[x]`, stamped `(cycle N, YYYY-MM-DD)`.
- Strip the inline spec (git commit is the audit trail).
- Update the Status table at the top (cycle N, sprint tally, last verified date).
- If the new top task has no spec, **either** expand it now if it's trivial, **or** leave it stubbed for the next cycle's step 2.

`loop.sh` auto-commits the diff with a message like `cycle N — S1.2 <title>`. That commit is the cycle record.

---

## What the agent does NOT do

- Does not write narrative summaries, retrospectives, or "next step" suggestions at the end. The queue state and git log say everything.
- Does not create new top-level files outside `CLAUDE.md` §2 architecture.
- Does not split work across cycles silently. If a task turns out to be two tasks, stop, split in the queue, commit the split, then continue on cycle N+1.

---

## Degenerate cases

**Queue is empty.** Leave a note in `TASK_QUEUE.md` saying "queue empty — await human" and exit the cycle cleanly. `loop.sh` will keep retrying but should eventually stop when the human notices.

**Queue top has a blocked task.** Skip it, move it under a `### Blocked` section with the blocker noted, and promote the next task. Don't delete it.

**Build verify fails on pre-existing issues (not yours).** Note the pre-existing failure in the cycle's commit message, fix it if trivial, otherwise mark the task `⚠️ Partial — pre-existing failure` and stop.
