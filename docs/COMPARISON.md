# Comparison — A vs B vs C

Three points on the spectrum between "human reviews every plan" and "agent plans and implements in one shot." Same loop, different splits.

## At a glance

| | A — Supervised | B — Dual CLI | C — Single agent |
|---|---|---|---|
| **Agents per cycle** | 2 (different surfaces) | 2 (same CLI, different prompts) | 1 (two phases inside one prompt) |
| **Planner runs in** | Long-context AI of your choice (Cowork, claude.ai web, ChatGPT, Cursor, `claude` interactive) | `claude -p` headless | Same `claude -p` as builder |
| **Builder runs in** | `claude -p` headless | `claude -p` headless | Same as planner |
| **Human in the loop** | Yes — between every cycle | No | No |
| **Files in `workflow/`** | 6: CLAUDE, PLANNER_PROTOCOL, BUILDER_PROTOCOL, NEXT_TASK_TEMPLATE, TASK_LIST, BUILD_LOG | 5: CLAUDE, PLANNER_PROTOCOL, BUILDER_PROTOCOL, TASK_LIST, NEXT_TASK | 3: CLAUDE, ROLES, TASK_QUEUE |
| **Mid-cycle artifact** | `NEXT_TASK.md` — written by planner, reviewed by human, read by builder | `NEXT_TASK.md` — written by planner pass, read by builder pass | None — spec is inline and ephemeral |
| **Per-cycle cost** | 1 CLI call + your time | 2 CLI calls | 1 CLI call |
| **Cycles per hour (rough)** | Bounded by your availability | ~2× C | ~1× C |
| **Failure attribution** | Clear — "planner spec was bad" vs "builder went off-spec" | Clear | Hard — same agent did both |
| **Scope creep risk** | Low (human gate) | Medium | Medium-high (same agent rationalizes) |
| **Quality on novel tasks** | Highest — long-context planner + human review | Medium | Variable — depends on the model's planning |
| **Best for** | High-stakes or novel work | Autonomous cycling with phase visibility | Lean overnight cycling on well-understood work |

## When to pick which

### Pick A when…

- Tasks are non-trivial. A wrong plan that gets implemented costs more than a wrong plan that gets caught at review.
- You're available to plan a task before letting the build run. Day-to-day software development with a few cycles per session is an ideal fit.
- You want a visible artifact (`NEXT_TASK.md`) you can edit before any code is written.
- The planning context benefits from a human-friendly UI (long context, files attached, mixed-mode chat) rather than a terse CLI prompt.

### Pick B when…

- You want autonomy — multi-cycle runs without sitting at a terminal — but also want a phase boundary you can see.
- You think "I want to be able to pause the loop, edit `NEXT_TASK.md`, and resume the build."
- You're comfortable that the planner is the same model as the builder. The split is for legibility, not for using the right tool on each side.
- You want clear failure attribution: a build that fails because the spec was off shows up differently than one that fails because the builder went rogue.

### Pick C when…

- You trust the model to plan and immediately implement what it just planned.
- You want minimum files and the lowest per-cycle CLI overhead.
- You're running this on well-understood, repetitive work where a single agent can hold the whole task in context.
- You plan to graduate to a real persistence layer (DB-backed task queue, etc.) and want the smallest markdown footprint to throw away later.

## What's the same across all three

- Build-verify: every variant's `CLAUDE.md` §4 specifies two commands that must exit 0 for a task to count as done.
- Per-cycle git commit: `loop.sh` commits the diff with a cycle number + task summary. Git history is the audit trail.
- Bash allow-list: same `claude-settings/settings.local.json` across all three; `--dangerously-skip-permissions` respects it.
- Retry + rate-limit handling in `loop.sh`: identical logic.
- Placeholders to fill in: `{{PROJECT_DIR}}`, `{{AGENT_MODEL}}` in `loop.sh`; assorted `{{...}}` in `CLAUDE.md`.

## What's different

- **`BUILD_LOG.md`** lives only in A. The builder appends; the planner verifies. In B and C the per-cycle audit trail is the git commit, so a separate log is redundant.
- **`NEXT_TASK_TEMPLATE.md`** lives only in A. In B the template structure is embedded in `PLANNER_PROTOCOL.md` (the planner is automated and follows it directly). In C the template lives inline at the top of `TASK_QUEUE.md`.
- **`TASK_LIST.md`** vs **`TASK_QUEUE.md`**: A and B keep the queue as a separate `TASK_LIST.md` with stubs only — the active spec is its own file. C fuses queue + active spec into one `TASK_QUEUE.md` with the inline spec at the top.
- **Two protocol files vs one:** A and B split into `PLANNER_PROTOCOL.md` + `BUILDER_PROTOCOL.md` because the two roles read different files. C uses one `ROLES.md` because there's one role with two phases.

## Migration paths between variants

You can move between variants on the same project; the build-verify commands and `CLAUDE.md` rules carry over.

- **C → B**: split `TASK_QUEUE.md` into `TASK_LIST.md` (stubs only) + `NEXT_TASK.md` (active spec). Replace `ROLES.md` with B's `PLANNER_PROTOCOL.md` + `BUILDER_PROTOCOL.md`. Replace `loop.sh` with B's two-pass version.
- **B → A**: stop running the planner pass in `loop.sh`. Reduce `loop.sh` to builder-only (default `MAX_CYCLES=1`). Add `BUILD_LOG.md`. Run the planner manually in your long-context AI of choice, save its output as `NEXT_TASK.md`, then run the loop.
- **A → B**: automate the planner. Move `PLANNER_PROTOCOL.md` from "what the human-supervised AI does" to "what the planner-pass `claude -p` does." Drop `BUILD_LOG.md`. Update `loop.sh` to make two CLI calls per cycle.
- **A → C**: collapse the planner and builder into one prompt. Fold the protocols into a single `ROLES.md`. Fuse `TASK_LIST.md` + `NEXT_TASK.md` into `TASK_QUEUE.md` with inline spec.

The cheapest migration is **C → B** (you're just splitting a file and adding a CLI call). The most expensive is **A → C** (you're collapsing two files, two protocols, and dropping the build log).
