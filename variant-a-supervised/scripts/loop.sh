#!/bin/bash
# ============================================================
# Variant A — Supervised: builder-only loop
# ============================================================
# The PLANNER is whatever long-context AI surface you chose
# (Cowork, claude.ai, ChatGPT, Cursor, etc.) — run by hand.
# This script runs the BUILDER (`claude -p`) against the
# NEXT_TASK.md the planner already wrote.
#
# Default cycle count is 1 — you typically run this once per
# planning session, then go plan the next task.
#
# Usage: bash scripts/loop.sh [cycles]    (default: 1)
# Ctrl+C to stop.
# ============================================================

PROJECT="{{PROJECT_DIR}}"           # absolute path to your project
# Variant A is supervised: the human plans NEXT_TASK.md between cycles.
# Running with N>1 would re-execute the SAME NEXT_TASK.md N times, since
# the planner doesn't run inside the loop. The cap below prevents that.
RAW_CYCLES=${1:-1}
if [ "$RAW_CYCLES" -gt 1 ]; then
  echo "Variant A runs one builder cycle per planning session — capping at 1 (you passed $RAW_CYCLES)."
  echo "Plan the next task in your AI surface, then run loop.sh again."
fi
MAX_CYCLES=1
MAX_TURNS=120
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

      echo -e "${CYAN}  📊 ${IN_TOTAL} in (${CACHE_READ} cached) / ${OUT_TOKENS} out${NC}"
      echo -e "${DIM}  debug: ${DEBUG_FILE}${NC}"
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
echo -e "${GREEN}Variant A — Builder loop ($MAX_CYCLES cycle(s), model $AGENT_MODEL)${NC}"
echo ""

# Sanity checks
[ -f "$PROJECT/workflow/NEXT_TASK.md" ] || { echo -e "${RED}NEXT_TASK.md not found. Plan a task first.${NC}"; exit 1; }
command -v claude >/dev/null || { echo -e "${RED}claude CLI not found.${NC}"; exit 1; }
command -v jq >/dev/null     || { echo -e "${RED}jq not found.${NC}"; exit 1; }

for i in $(seq 1 "$MAX_CYCLES"); do
  CYCLE_START=$(date +%s)
  echo -e "${BLUE}━━━ Cycle $i/$MAX_CYCLES — BUILDER ($(date +%H:%M:%S)) ━━━${NC}"

  run_agent "builder" "$AGENT_MODEL" "$MAX_TURNS" \
"You are the BUILDER agent. Read these three files only:

  1. workflow/CLAUDE.md (project rules and architecture)
  2. workflow/NEXT_TASK.md (the task spec — your primary work order)
  3. workflow/BUILDER_PROTOCOL.md (how you behave — build discipline + close-cycle steps)

Then implement exactly what NEXT_TASK.md asks — nothing more. Touch only files in its file map. Run the build-verify commands from CLAUDE.md §4. Both must exit 0.

At task end:
  - Append one slim entry to workflow/BUILD_LOG.md per the format in BUILDER_PROTOCOL.md.
  - Mark the task [x] in workflow/TASK_LIST.md with today's date.
  - Do NOT write summaries, narratives, or 'next step' suggestions.

Do NOT read PLANNER_PROTOCOL.md, TASK_LIST.md (except to mark done), or BUILD_LOG.md (except to append). Stay in your lane."

  if [ $? -ne 0 ]; then
    echo -e "${YELLOW}  ⚠ Cycle $i failed.${NC}"
    notify "⚠ Cycle $i failed"
    FAILED_CYCLES=$((FAILED_CYCLES + 1))
  else
    SUCCESSFUL_CYCLES=$((SUCCESSFUL_CYCLES + 1))
  fi

  cd "$PROJECT"
  if ! (git diff --quiet 2>/dev/null && git diff --cached --quiet 2>/dev/null); then
    git add -A > /dev/null 2>&1
    TASK_LINE=$(grep -m1 -E "^- \[x\]" workflow/TASK_LIST.md 2>/dev/null || echo "")
    TASK_SUMMARY=$(echo "$TASK_LINE" | sed -E 's/^- \[x\] //' | cut -c1-70)
    git commit -m "build: ${TASK_SUMMARY:-cycle $i}" > /dev/null 2>&1
    echo -e "${DIM}  📦 Committed: ${TASK_SUMMARY:-cycle $i}${NC}"
  fi

  CYCLE_END=$(date +%s); CYCLE_MIN=$(((CYCLE_END-CYCLE_START)/60)); CYCLE_SEC=$(((CYCLE_END-CYCLE_START)%60))
  echo -e "${YELLOW}  ✅ Cycle $i — ${CYCLE_MIN}m ${CYCLE_SEC}s${NC}"
  echo ""
done

echo -e "${GREEN}🏁 Done — ${SUCCESSFUL_CYCLES} passed, ${FAILED_CYCLES} failed, ${TOTAL_IN}+${TOTAL_OUT} tokens${NC}"
echo -e "${DIM}Next: open your planner AI and write the next workflow/NEXT_TASK.md${NC}"
notify "🏁 Builder done — ✓${SUCCESSFUL_CYCLES} ✗${FAILED_CYCLES}"
