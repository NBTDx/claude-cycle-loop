# Design notes

Three takes on the same problem: how do you run Claude Code as an autonomous loop on a real project, end-to-end, without it scope-creeping or skipping verification? Each variant is a defensible answer; the right one depends on what you value most.

## The shared shape

All three variants have the same five-step rhythm:

1. **Verify** the previous task didn't regress.
2. **Plan** the next task — turn a stub into a full spec with objective, deliverables, file map, do-NOTs, manual test, acceptance criteria.
3. **Implement** exactly what the spec asks. Touch only files in the file map.
4. **Run build-verify** — both commands must exit 0.
5. **Close the cycle** — mark the task done; commit.

What differs between variants is *who runs each step* and *what artifacts hand off between them*.

## The supervised-vs-autonomous axis

Place the variants on a single axis:

```
A: Supervised  ◀────────────────────────────▶  C: Autonomous
                          B: Dual CLI
```

Moving right trades human review for throughput. Moving left trades throughput for review.

**A** keeps the human in the loop for every plan. The planner is whatever long-context AI surface the user prefers (Cowork, claude.ai web, ChatGPT, Cursor in chat mode, even `claude` in interactive mode). The builder is `claude -p`. Files mediate the handoff: the planner writes `NEXT_TASK.md`, the human reviews, the builder reads.

**C** removes the human entirely. One `claude -p` call per cycle does plan and implement together, with no separate planning artifact — the spec lives inline at the top of `TASK_QUEUE.md` while the task is active and gets stripped on close.

**B** is the middle. Both passes are `claude -p` (no human gate, no Cowork dependency), but the file split survives — `NEXT_TASK.md` is still the inter-pass contract, still inspectable, still editable between passes if you stop the loop.

## Why three points and not one

The single-axis framing is real. Each point is the right answer for a different priority:

- **A wins when planning quality matters more than throughput.** Novel features, ambiguous requirements, anything where a wrong plan costs more than a wrong human review. The planner gets long context, the human gets a review gate, the builder gets a clean spec.

- **C wins when throughput matters more than legibility.** Repetitive, well-understood work — backfilling tests, applying a refactor across modules, churning through a backlog of small bug fixes. One CLI call, no handoff cost, no mid-cycle file to maintain.

- **B wins when you want both.** You're running unattended cycles, but you want to be able to inspect what the planner produced, edit it, or rerun just the build pass without re-planning. The cost is one extra CLI call per cycle. The benefit is a phase boundary that's visible in the file system.

Most projects will not stay at one point forever. Early phases want A or B (human review or visible artifacts). As patterns stabilize, C becomes acceptable. Migration paths between variants are short — see [`COMPARISON.md`](./COMPARISON.md#migration-paths-between-variants).

## Why no `BUILD_LOG.md` in B and C

`BUILD_LOG.md` is a per-cycle log that the builder appends and the planner reviews. It exists in A because the human-supervised planner needs a quick view of "what did the last build actually do, and did it work" before they plan the next task.

In B and C the planner-equivalent is automated and has access to `git log -1 --stat` and the queue's done-section. Adding a `BUILD_LOG.md` means writing the same information twice — once to git, once to the log. The git commit is canonical; the log would only ever be stale or duplicate.

## Why no `SCOPE.md` / `DECISION_LOG.md` / `BRIEF.md` in any variant

It's tempting to add a markdown file per concern: one for scope, one for decisions, one for the brief. None of these variants do, because:

- **Scope = `CLAUDE.md`.** Project rules and architecture live there.
- **Decisions = git commit messages, or ADRs in `docs/`** if you want them. A `DECISION_LOG.md` invites two-source drift the moment a decision changes.
- **Brief = your own thing.** None of these variants ship a brief template. Briefs are project-specific and don't generalize. If you have one, reference it from `CLAUDE.md` and let the planner read it on demand.

Every markdown file you add is one more thing the agent has to read, keep in sync, and respect. Make new files earn their place.

## Why `--dangerously-skip-permissions`

Every variant's `loop.sh` runs `claude` with `--dangerously-skip-permissions`. That flag lets the agent execute shell commands without prompting. It's what makes the loop autonomous; it's also what makes it risky on a non-throwaway machine.

The honest safety story is more nuanced than "we have an allow-list, you're safe." Claude Code's permission model has two halves:

- **`permissions.deny`** rules are always enforced, including under `--dangerously-skip-permissions`. They take precedence over everything else. The shipped `settings.local.json` populates this list with universally dangerous patterns — `rm -rf /`, `rm -rf ~`, `sudo *`, force-push, pipe-to-shell installs. Those are blocked regardless of the bypass flag.
- **`permissions.allow`** rules are bypassed by `--dangerously-skip-permissions`. They only constrain the agent if you drop the flag. We keep the allow-list shipped for users who want to do that — it's a reasonable starting point — but it does not constrain the default configuration.

So under the default (`loop.sh` with the bypass flag), the only thing standing between the agent and your filesystem is the deny-list and your project's working directory. The other mitigations:

- Every `loop.sh` `cd`s into `$PROJECT` for every call. The blast radius is intended to be that directory.
- Run this in a project working directory you're willing to throw away. A container, a dev VM, or a server is ideal.

If you want stricter safety, you can either expand `permissions.deny` (always enforced) or drop `--dangerously-skip-permissions` from `loop.sh` (which makes the allow-list authoritative but requires human approvals for anything outside it). Pick the trade-off that fits your context.

## When this whole thing dissolves

These markdown files are a **bootstrap layer**. If your project grows a real persistence layer for tasks and cycles — a database, a project tracker, an in-house tool — the queue becomes a DB table, the cycle log becomes a row, and the workflow folder becomes seed-only or disappears entirely. The five-step rhythm in `ROLES.md` / `PROTOCOL.md` files survives unchanged; only the persistence backend swaps out.

That's a feature, not a bug. The scaffolds are meant to be lightweight enough to throw away when you no longer need them.
