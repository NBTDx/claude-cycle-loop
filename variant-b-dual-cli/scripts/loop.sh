#!/bin/bash
# ============================================================
# Variant B — Dual CLI: planner pass + builder pass per cycle
# ============================================================
# Each cycle makes two `claude -p` calls:
#   1. PLANNER pass writes workflow/NEXT_TASK.md
#   2. BUILDER pass implements it and verifies
# Then loop.sh git-commits and moves to the next cycle.
#
# Usage: bash scripts/loop.sh [cycles]    (default: 5)
# Ctrl+C to stop at any time.
# ============================================================

PROJECT="{{PROJECT_DIR}}"           # absolute path to your project
MAX_CYCLES=${1:-5}
PLANNER_TURNS=60
BUILDER_TURNS=120
MAX_RETRIES=2
RETRY_WAIT=60
RATE_LIMIT_WAIT=900
AGENT_MODEL="{{AGENT_MODEL}}"       # e.g. claude-sonnet-4-6
NOTIFY_URL=""
LOG_DIR="$PROJECT/.claude/loop-logs"
TOTAL_IN=0
TOTAL_OUT=0
SUCCESSFUL_CYCLES=0
FAILED_CYCLES=0

GREEN='\033[0;32m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'
RED='\033[0;31m'; DIM='\033[2m'; NC='\033[0m'

mkdir -p "$LOG_DIR"

notify() { [ -n "$NOTIFY_URL" ] && curl -s -d "$1" "$NOTIFY_URL" > /dev/null 2>&1; }

run_agent() {
  local ROLE=$1 MODEL=$2 MAX_T=$3 PROMPT=$4

  for attempt in $(seq 0 "$MAX_RETRIES"); do
    local TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    local TMP_FILE="/tmp/claude_${ROLE}_${TIMESTAMP}.json"
    local DEBUG_FILE="$LOG_DIR/${ROLE}_${TIMESTAMP}.log"

    if [ "$attempt" -gt 0 ]; then
      echo -e "${YELLOW}  ↻ Retry $attempt/$MAX_RETRIES after ${RETRY_WAIT}s...${NC}"
      sleep "$RETRY_WAIT"
    fi

    cd "$PROJECT" && claude -p "$PROMPT" \
      --dangerously-skip-permissions \
      --max-turns "$MAX_T" \
      --model "$MODEL" \
      --output-format json \
      > "$TMP_FILE" 2> "$DEBUG_FILE"
    local EXIT_CODE=$?

    if grep -q "rate_limit_error\|status.*429\|overloaded_error" "$DEBUG_FILE" 2>/dev/null; then
      echo -e "${YELLOW}  ⏸ Rate limited. Waiting $((RATE_LIMIT_WAIT/60))m...${NC}"
      notify "⏸ Rate limited"
      rm -f "$TMP_FILE"
      sleep "$RATE_LIMIT_WAIT"
      continue
    fi

    local HAS_RESULT=$(jq -r '.result // empty' "$TMP_FILE" 2>/dev/null)
    if [ $EXIT_CODE -eq 0 ] || [ -n "$HAS_RESULT" ]; then
      local RESULT=$(jq -r '.result // "No result text"' "$TMP_FILE" 2>/dev/null)
      echo -e "${DIM}────────────────────────────────────────${NC}"
      echo "$RESULT"
      echo -e "${DIM}────────────────────────────────────────${NC}"

      local IN_RAW=$(jq -r '.usage.input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_CREATE=$(jq -r '.usage.cache_creation_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_READ=$(jq -r '.usage.cache_read_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local OUT_TOKENS=$(jq -r '.usage.output_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local IN_TOTAL=$((IN_RAW + CACHE_CREATE + CACHE_READ))

      echo -e "${CYAN}  📊 ${IN_TOTAL} in / ${OUT_TOKENS} out${NC}"
      TOTAL_IN=$((TOTAL_IN + IN_TOTAL))
      TOTAL_OUT=$((TOTAL_OUT + OUT_TOKENS))
      rm -f "$TMP_FILE"
      return 0
    fi

    echo -e "${RED}  ✗ $ROLE failed (exit $EXIT_CODE, attempt $((attempt+1))/$((MAX_RETRIES+1)))${NC}"
    rm -f "$TMP_FILE"
  done
  return 1
}

# ────────────────────────────────────────────
echo -e "${GREEN}Variant B — Dual CLI loop ($MAX_CYCLES cycle(s), model $AGENT_MODEL)${NC}"
echo ""

command -v claude >/dev/null || { echo -e "${RED}claude CLI not found.${NC}"; exit 1; }
command -v jq >/dev/null     || { echo -e "${RED}jq not found.${NC}"; exit 1; }
[ -d "$PROJECT/workflow" ]   || { echo -e "${RED}workflow/ not found at $PROJECT.${NC}"; exit 1; }

for i in $(seq 1 "$MAX_CYCLES"); do
  CYCLE_START=$(date +%s)

  # ─── PLANNER PASS ─────────────────────────
  echo -e "${BLUE}━━━ Cycle $i/$MAX_CYCLES — PLANNER ($(date +%H:%M:%S)) ━━━${NC}"

  run_agent "planner" "$AGENT_MODEL" "$PLANNER_TURNS" \
"You are the PLANNER pass for cycle $i. Your job is to write workflow/NEXT_TASK.md and stop. Do NOT implement code.

Read these files:
  1. workflow/CLAUDE.md (project rules and architecture)
  2. workflow/PLANNER_PROTOCOL.md (your protocol — verify previous, plan next, what to write)
  3. workflow/TASK_LIST.md (the queue — pick the next unchecked task)

Also run \`git log -1 --stat\` to see what last cycle's commit changed. That's the previous task's audit trail.

Then:
  STEP 1 (skip on cycle 1) — Verify previous cycle. File map files exist; build-verify exits 0; no regression.
  STEP 2 — Pick the top unchecked task from TASK_LIST.md. Overwrite workflow/NEXT_TASK.md with a full spec per the structure in PLANNER_PROTOCOL.md. ≤ 120 lines. Do-NOT lines mandatory. Manual test mandatory.
  STEP 3 — Stop. Do NOT touch any code outside workflow/. The builder pass takes over from here.

Do NOT read BUILDER_PROTOCOL.md. Do NOT modify TASK_LIST.md unless splitting/deferring a task. Do NOT write summaries or 'next step' suggestions."

  if [ $? -ne 0 ]; then
    echo -e "${YELLOW}  ⚠ Cycle $i planner failed. Skipping builder pass.${NC}"
    notify "⚠ Cycle $i planner failed"
    FAILED_CYCLES=$((FAILED_CYCLES + 1))
    continue
  fi

  # ─── BUILDER PASS ─────────────────────────
  echo -e "${BLUE}━━━ Cycle $i/$MAX_CYCLES — BUILDER ($(date +%H:%M:%S)) ━━━${NC}"

  run_agent "builder" "$AGENT_MODEL" "$BUILDER_TURNS" \
"You are the BUILDER pass for cycle $i. The planner pass has written workflow/NEXT_TASK.md. Implement it.

Read these files only:
  1. workflow/CLAUDE.md (project rules and architecture)
  2. workflow/NEXT_TASK.md (the spec — your primary work order)
  3. workflow/BUILDER_PROTOCOL.md (your protocol — build discipline + close-cycle steps)

Then:
  - Implement exactly what NEXT_TASK.md asks. Touch only files in its file map.
  - Run the build-verify commands from CLAUDE.md §4. Both must exit 0. Fix and re-run as needed.
  - Mark the task [x] in TASK_LIST.md with today's date.
  - Stop.

Do NOT read PLANNER_PROTOCOL.md. Do NOT write summaries. The git log is the audit trail."

  if [ $? -ne 0 ]; then
    echo -e "${YELLOW}  ⚠ Cycle $i builder failed.${NC}"
    notify "⚠ Cycle $i builder failed"
    FAILED_CYCLES=$((FAILED_CYCLES + 1))
  else
    SUCCESSFUL_CYCLES=$((SUCCESSFUL_CYCLES + 1))
  fi

  # ─── GIT COMMIT ───────────────────────────
  cd "$PROJECT"
  if ! (git diff --quiet 2>/dev/null && git diff --cached --quiet 2>/dev/null); then
    git add -A > /dev/null 2>&1
    TASK_LINE=$(grep -m1 -E "^- \[x\]" workflow/TASK_LIST.md 2>/dev/null || echo "")
    TASK_SUMMARY=$(echo "$TASK_LINE" | sed -E 's/^- \[x\] //' | cut -c1-70)
    git commit -m "cycle $i — ${TASK_SUMMARY:-auto}" > /dev/null 2>&1
    echo -e "${DIM}  📦 Committed: cycle $i — ${TASK_SUMMARY:-auto}${NC}"
  fi

  CYCLE_END=$(date +%s); CYCLE_MIN=$(((CYCLE_END-CYCLE_START)/60)); CYCLE_SEC=$(((CYCLE_END-CYCLE_START)%60))
  echo -e "${YELLOW}  ✅ Cycle $i — ${CYCLE_MIN}m ${CYCLE_SEC}s  (✓${SUCCESSFUL_CYCLES} ✗${FAILED_CYCLES})${NC}"
  echo ""
  notify "✅ Cycle $i/$MAX_CYCLES (${CYCLE_MIN}m ${CYCLE_SEC}s)"
done

echo -e "${GREEN}🏁 Done — ${SUCCESSFUL_CYCLES} passed, ${FAILED_CYCLES} failed, ${TOTAL_IN}+${TOTAL_OUT} tokens${NC}"
notify "🏁 Done — ✓${SUCCESSFUL_CYCLES} ✗${FAILED_CYCLES}"
