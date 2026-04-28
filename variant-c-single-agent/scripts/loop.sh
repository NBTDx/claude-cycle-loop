#!/bin/bash
# ============================================================
# Autonomous cycle loop — single agent per cycle
# ============================================================
# Runs a "plan + build + verify + log" agent cycle N times.
#
# On failure:
#   - Retries up to MAX_RETRIES with a cooldown
#   - On rate limit, waits RATE_LIMIT_WAIT and retries
#   - If all retries fail, skips to the next cycle
#     (the next cycle's step 1 — "verify previous" — picks up the pieces)
#
# Usage: bash scripts/loop.sh [cycles]    (default: 5)
# Ctrl+C to stop at any time.
#
# Required env / config below:
#   PROJECT       — absolute path to your project
#   AGENT_MODEL   — claude model to use (e.g. claude-sonnet-4-6)
# ============================================================

PROJECT="{{PROJECT_DIR}}"           # e.g. $HOME/myproject
MAX_CYCLES=${1:-5}
MAX_TURNS=200                       # one agent does plan+build, so bumped
MAX_RETRIES=2
RETRY_WAIT=60                       # seconds between retries
RATE_LIMIT_WAIT=900                 # 15 min rate-limit cooldown
AGENT_MODEL="{{AGENT_MODEL}}"       # e.g. claude-sonnet-4-6
NOTIFY_URL=""                       # optional push URL (e.g. ntfy.sh/your-topic)
LOG_DIR="$PROJECT/.claude/loop-logs"
TOTAL_IN=0
TOTAL_OUT=0
SUCCESSFUL_CYCLES=0
FAILED_CYCLES=0

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
DIM='\033[2m'
NC='\033[0m'

mkdir -p "$LOG_DIR"

notify() {
  if [ -n "$NOTIFY_URL" ]; then
    curl -s -d "$1" "$NOTIFY_URL" > /dev/null 2>&1
  fi
}

# Run a claude -p call with retry + rate-limit handling.
# Returns 0 on success, 1 when retries exhausted.
run_agent() {
  local ROLE=$1
  local MODEL=$2
  local MAX_T=$3
  local PROMPT=$4

  for attempt in $(seq 0 "$MAX_RETRIES"); do
    local TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    local TMP_FILE="/tmp/claude_${ROLE}_${TIMESTAMP}.json"
    local DEBUG_FILE="$LOG_DIR/${ROLE}_${TIMESTAMP}.log"

    if [ "$attempt" -gt 0 ]; then
      echo -e "${YELLOW}  ↻ Retry $attempt/$MAX_RETRIES after ${RETRY_WAIT}s cooldown...${NC}"
      sleep "$RETRY_WAIT"
    fi

    # stdout = JSON result; stderr = debug log (for rate-limit detection)
    cd "$PROJECT" && claude -p "$PROMPT" \
      --dangerously-skip-permissions \
      --max-turns "$MAX_T" \
      --model "$MODEL" \
      --output-format json \
      > "$TMP_FILE" 2> "$DEBUG_FILE"

    local EXIT_CODE=$?

    # Rate-limit detection
    if grep -q "rate_limit_error\|status.*429\|overloaded_error" "$DEBUG_FILE" 2>/dev/null; then
      echo -e "${YELLOW}  ⏸ Rate limited. Waiting $(($RATE_LIMIT_WAIT / 60)) minutes...${NC}"
      notify "⏸ Rate limited. Waiting $(($RATE_LIMIT_WAIT / 60))m"
      rm -f "$TMP_FILE"
      sleep "$RATE_LIMIT_WAIT"
      continue
    fi

    if [ $EXIT_CODE -eq 0 ]; then
      # Success path
      local RESULT=$(jq -r '.result // "No result text"' "$TMP_FILE" 2>/dev/null)
      echo ""
      echo -e "${DIM}────────────────────────────────────────${NC}"
      echo "$RESULT"
      echo -e "${DIM}────────────────────────────────────────${NC}"

      local IN_RAW=$(jq -r '.usage.input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_CREATE=$(jq -r '.usage.cache_creation_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_READ=$(jq -r '.usage.cache_read_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local OUT_TOKENS=$(jq -r '.usage.output_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local IN_TOTAL=$((IN_RAW + CACHE_CREATE + CACHE_READ))
      local DURATION=$(jq -r '.duration_ms // 0' "$TMP_FILE" 2>/dev/null)
      local DURATION_SEC=$(echo "scale=1; $DURATION / 1000" | bc 2>/dev/null || echo "?")
      local SESSION=$(jq -r '.session_id // "?"' "$TMP_FILE" 2>/dev/null)

      echo ""
      echo -e "${CYAN}  ⏱  ${DURATION_SEC}s${NC}"
      echo -e "${CYAN}  📊 ${IN_TOTAL} in (${CACHE_READ} cached, ${CACHE_CREATE} new, ${IN_RAW} uncached)${NC}"
      echo -e "${CYAN}  📝 ${OUT_TOKENS} out${NC}"
      echo -e "${DIM}  session: ${SESSION}${NC}"
      echo -e "${DIM}  debug:   ${DEBUG_FILE}${NC}"
      echo ""

      TOTAL_IN=$((TOTAL_IN + IN_TOTAL))
      TOTAL_OUT=$((TOTAL_OUT + OUT_TOKENS))

      rm -f "$TMP_FILE"
      return 0
    fi

    # Non-zero exit but did work — still treat as success if we got a result
    local HAS_RESULT=$(jq -r '.result // empty' "$TMP_FILE" 2>/dev/null)
    if [ -n "$HAS_RESULT" ]; then
      echo -e "${YELLOW}  ⚠ $ROLE exited with code $EXIT_CODE but produced output. Treating as success.${NC}"
      echo ""
      echo -e "${DIM}────────────────────────────────────────${NC}"
      echo "$HAS_RESULT"
      echo -e "${DIM}────────────────────────────────────────${NC}"

      local IN_RAW=$(jq -r '.usage.input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_CREATE=$(jq -r '.usage.cache_creation_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local CACHE_READ=$(jq -r '.usage.cache_read_input_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local OUT_TOKENS=$(jq -r '.usage.output_tokens // 0' "$TMP_FILE" 2>/dev/null)
      local IN_TOTAL=$((IN_RAW + CACHE_CREATE + CACHE_READ))
      local DURATION=$(jq -r '.duration_ms // 0' "$TMP_FILE" 2>/dev/null)
      local DURATION_SEC=$(echo "scale=1; $DURATION / 1000" | bc 2>/dev/null || echo "?")

      echo ""
      echo -e "${CYAN}  ⏱  ${DURATION_SEC}s${NC}"
      echo -e "${CYAN}  📊 ${IN_TOTAL} in (${CACHE_READ} cached) / ${OUT_TOKENS} out${NC}"
      echo ""

      TOTAL_IN=$((TOTAL_IN + IN_TOTAL))
      TOTAL_OUT=$((TOTAL_OUT + OUT_TOKENS))

      rm -f "$TMP_FILE"
      return 0
    fi

    echo -e "${RED}  ✗ $ROLE failed (exit $EXIT_CODE, attempt $((attempt+1))/$((MAX_RETRIES+1)))${NC}"
    rm -f "$TMP_FILE"
  done

  echo -e "${RED}  ✗ $ROLE failed after all retries${NC}"
  return 1
}

# ============================================================
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Cycle Loop — $MAX_CYCLES cycle(s)                       ║${NC}"
echo -e "${GREEN}║  Agent:   $AGENT_MODEL (max $MAX_TURNS turns)            ║${NC}"
echo -e "${GREEN}║  Retries: $MAX_RETRIES per cycle, ${RETRY_WAIT}s cooldown          ║${NC}"
echo -e "${GREEN}║  Rate-limit wait: $(($RATE_LIMIT_WAIT / 60)) minutes                  ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""

STARTED_AT=$(date +%s)

for i in $(seq 1 "$MAX_CYCLES"); do
  CYCLE_START=$(date +%s)

  # ── SINGLE AGENT CYCLE ───────────────────
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  echo -e "${BLUE}  Cycle $i/$MAX_CYCLES — AGENT  ($(date +%H:%M:%S))${NC}"
  echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

  run_agent "cycle" "$AGENT_MODEL" "$MAX_TURNS" \
"You are the CYCLE AGENT. One agent per cycle — you plan, implement, verify, and log the next task.

Read these three files first, in order:
  1. workflow/CLAUDE.md (project rules, architecture, build-verify commands)
  2. workflow/ROLES.md (this per-cycle flow in detail)
  3. workflow/TASK_QUEUE.md (status + active spec on the top task)

Then execute the five-step flow in ROLES.md:

  STEP 1 — VERIFY PREVIOUS TASK
  Look at the task most recently moved to Done. Confirm its file map files exist, run build-verify quickly, and flag any regression (⚠️ Regression note + stop) before proceeding. Skip on cycle 1.

  STEP 2 — PLAN NEXT TASK (if needed)
  If the top task already has a full inline spec, skip. Otherwise expand the top stub into a full spec using the template structure in TASK_QUEUE.md. Spec ≤ 120 lines. Do-NOT lines are mandatory. Manual test block is mandatory.

  STEP 3 — IMPLEMENT
  Implement exactly what the inline spec asks — no more. Touch only the files in the file map. Honor CLAUDE.md coding patterns.

  STEP 4 — VERIFY BUILD
  Run both commands in CLAUDE.md §4. Both must exit 0. Fix and re-run as needed. If blocked, mark the task ⚠️ Blocked in the queue with a reason and stop.

  STEP 5 — CLOSE CYCLE
  In TASK_QUEUE.md: move the task to Done (checkbox [x], (cycle $i, today's date)); strip the inline spec; update the Status table (cycle $i, last verified). Leave the next stub unexpanded unless it is trivial.

Do NOT write narrative summaries at the end; the queue + git log are the audit trail."

  if [ $? -ne 0 ]; then
    echo -e "${YELLOW}  ⚠ Cycle $i failed. The next cycle's Step 1 will pick up the pieces.${NC}"
    notify "⚠ Cycle $i failed"
    FAILED_CYCLES=$((FAILED_CYCLES + 1))
  else
    SUCCESSFUL_CYCLES=$((SUCCESSFUL_CYCLES + 1))
  fi

  # ── GIT COMMIT ───────────────────────────
  cd "$PROJECT"
  if git diff --quiet 2>/dev/null && git diff --cached --quiet 2>/dev/null; then
    echo -e "${DIM}  No changes to commit${NC}"
  else
    git add -A > /dev/null 2>&1
    # Pull task ID + title from the most recent Done entry in TASK_QUEUE.md
    TASK_LINE=$(grep -m1 -E "^- \[x\]" workflow/TASK_QUEUE.md 2>/dev/null || echo "")
    TASK_SUMMARY=$(echo "$TASK_LINE" | sed -E 's/^- \[x\] //' | cut -c1-70)
    COMMIT_MSG="cycle $i — ${TASK_SUMMARY:-auto}"
    git commit -m "$COMMIT_MSG" > /dev/null 2>&1
    echo -e "${DIM}  📦 Git committed: $COMMIT_MSG${NC}"
  fi

  # ── CYCLE SUMMARY ────────────────────────
  CYCLE_END=$(date +%s)
  CYCLE_DURATION=$((CYCLE_END - CYCLE_START))
  CYCLE_MIN=$((CYCLE_DURATION / 60))
  CYCLE_SEC=$((CYCLE_DURATION % 60))

  echo ""
  echo -e "${YELLOW}┌──────────────────────────────────────────┐${NC}"
  echo -e "${YELLOW}│  ✅ Cycle $i — ${CYCLE_MIN}m ${CYCLE_SEC}s                        │${NC}"
  echo -e "${YELLOW}│  📊 Total: ${TOTAL_IN} in / ${TOTAL_OUT} out       │${NC}"
  echo -e "${YELLOW}│  ✓ ${SUCCESSFUL_CYCLES} passed  ✗ ${FAILED_CYCLES} failed              │${NC}"
  echo -e "${YELLOW}└──────────────────────────────────────────┘${NC}"
  echo ""
  notify "✅ Cycle $i/$MAX_CYCLES (${CYCLE_MIN}m ${CYCLE_SEC}s) — ✓${SUCCESSFUL_CYCLES} ✗${FAILED_CYCLES}"

done

# ── FINAL SUMMARY ──────────────────────────
ENDED_AT=$(date +%s)
TOTAL_DURATION=$((ENDED_AT - STARTED_AT))
TOTAL_MIN=$((TOTAL_DURATION / 60))
TOTAL_SEC=$((TOTAL_DURATION % 60))
TOTAL_ALL=$((TOTAL_IN + TOTAL_OUT))

echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  🏁 ALL DONE                                 ║${NC}"
echo -e "${GREEN}║  Cycles:    $MAX_CYCLES ($SUCCESSFUL_CYCLES passed, $FAILED_CYCLES failed)          ║${NC}"
echo -e "${GREEN}║  Time:      ${TOTAL_MIN}m ${TOTAL_SEC}s                            ║${NC}"
echo -e "${GREEN}║  Input:     ${TOTAL_IN} tokens              ║${NC}"
echo -e "${GREEN}║  Output:    ${TOTAL_OUT} tokens              ║${NC}"
echo -e "${GREEN}║  Total:     ${TOTAL_ALL} tokens              ║${NC}"
echo -e "${GREEN}║  Logs:      .claude/loop-logs/               ║${NC}"
echo -e "${GREEN}║  Git:       git log --oneline                ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
notify "🏁 Done — $MAX_CYCLES cycles (✓${SUCCESSFUL_CYCLES} ✗${FAILED_CYCLES}), ${TOTAL_MIN}m, ${TOTAL_ALL} tokens"
