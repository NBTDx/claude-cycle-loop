# BUILDER_PROTOCOL — Variant A

> Read by `claude -p` inside `loop.sh`. The planner (human-supervised long-context AI) reads `PLANNER_PROTOCOL.md` instead. Do NOT read `PLANNER_PROTOCOL.md`.

## At task start, read these files only

1. `CLAUDE.md` — project rules and architecture.
2. `NEXT_TASK.md` — the full task spec, your primary work order.

**Do NOT read** `BUILD_LOG.md`, `TASK_LIST.md`, `PLANNER_PROTOCOL.md`, or any requirements/spec documents unless `NEXT_TASK.md` explicitly directs you to. `NEXT_TASK.md` will contain all necessary context.

## Build discipline

Implement exactly what `NEXT_TASK.md` asks — no more.

- Do NOT add endpoints, fields, or features not specified in `NEXT_TASK.md` — even if they seem logically related or "easy to add while we're here."
- Do NOT build custom implementations when a library call suffices.
- Do NOT add exhaustive error handling for edge cases — handle the happy path and basic validation.
- Do NOT create abstract base classes, strategy patterns, or plugin systems for things that have one implementation.
- Do NOT scaffold files for future tasks — only create what the current task needs.
- Keep implementations short and direct. A 50-line function that works > a 200-line "extensible" hierarchy.

## Build verification

Run both commands from `CLAUDE.md` §4. Both must exit 0.

If a command fails: fix, re-run. If you can't fix it in a reasonable attempt, append a `BUILD_LOG.md` entry with `**Build:** ❌ FAIL — {{reason}}` and stop.

## At task end, write exactly this

1. Append one slim entry to `BUILD_LOG.md`:

```
## {{TASK_ID}} | {{Title}} | {{YYYY-MM-DD}}
**Files:** {{changed filenames, comma-separated}}
**Build:** ✅ PASS  (or  ❌ FAIL — {{reason}})
**Notes:** {{one-liner only if needed}}
```

(The planner will append a `**Verification:**` line when they next plan.)

2. Mark the task `[x]` in `TASK_LIST.md` with today's date.
3. Done. Do not write summaries, narratives, or "next step" suggestions.
