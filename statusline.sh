#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name')
DIR=$(echo "$input" | jq -r '.workspace.current_dir')
ADDED_DIRS=$(echo "$input" | jq -r '(.workspace.added_dirs // []) | map(sub("/+$"; "") | split("/") | last) | join(", ")')
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
DURATION_MS=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
INPUT_TOKENS=$(echo "$input" | jq -r '.context_window.input_tokens // 0')
OUTPUT_TOKENS=$(echo "$input" | jq -r '.context_window.output_tokens // 0')
MAX_TOKENS=$(echo "$input" | jq -r '.context_window.max_tokens // 0')
EFFORT=$(echo "$input" | jq -r '.effort.level // empty')
RATE_PCT=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty' | cut -d. -f1)
RATE_RESET=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
WEEK_PCT=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty' | cut -d. -f1)
WEEK_RESET=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

CYAN='\033[36m'; GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; BLUE='\033[34m'; MAGENTA='\033[35m'; RESET='\033[0m'

# Context bar color
if [ "$PCT" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$PCT" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

make_bar() {
  local pct=$1
  [ -z "$pct" ] && pct=0
  local filled=$((pct / 10)); local empty=$((10 - filled))
  printf -v fill "%${filled}s"; printf -v pad "%${empty}s"
  echo "${fill// /█}${pad// /░}"
}

CTX_BAR=$(make_bar "$PCT")

SESSION_ID=$(echo "$input" | jq -r '.session_id // empty')

RATE_PART=""
if [ -n "$RATE_PCT" ]; then
  if [ "$RATE_PCT" -ge 90 ]; then R_COLOR="$RED"
  elif [ "$RATE_PCT" -ge 70 ]; then R_COLOR="$YELLOW"
  else R_COLOR="$MAGENTA"; fi

  RATE_BAR=$(make_bar "$RATE_PCT")

  RESET_STR=""
  if [ -n "$RATE_RESET" ] && [ "$RATE_RESET" -gt 0 ] 2>/dev/null; then
    NOW=$(date +%s)
    DIFF=$((RATE_RESET - NOW))
    if [ "$DIFF" -gt 0 ]; then
      RH=$((DIFF / 3600)); RM=$(((DIFF % 3600) / 60))
      RESET_STR=" resets ${RH}h${RM}m"
    fi
  fi

  RATE_PART=" ${CYAN}|${RESET} 🕐  ${R_COLOR}${RATE_BAR}${RESET} ${RATE_PCT}%/5h${RESET_STR}"
fi

MINS=$((DURATION_MS / 60000)); SECS=$(((DURATION_MS % 60000) / 1000))

fmt_k() {
  local n=$1
  if [ "$n" -ge 1000 ]; then echo "$((n / 1000))k"; else echo "${n}"; fi
}

USED_K=$(fmt_k "$INPUT_TOKENS")
MAX_K=$(fmt_k "$MAX_TOKENS")
OUT_K=$(fmt_k "$OUTPUT_TOKENS")

BRANCH=""
git rev-parse --git-dir > /dev/null 2>&1 && BRANCH=" 🌿  $(git branch --show-current 2>/dev/null)"

# Weekly rate limit bar + reset time
WEEK_PART=""
if [ -n "$WEEK_PCT" ]; then
  if [ "$WEEK_PCT" -ge 90 ]; then W_COLOR="$RED"
  elif [ "$WEEK_PCT" -ge 70 ]; then W_COLOR="$YELLOW"
  else W_COLOR="$BLUE"; fi

  WEEK_BAR=$(make_bar "$WEEK_PCT")

  WEEK_RESET_STR=""
  if [ -n "$WEEK_RESET" ] && [ "$WEEK_RESET" -gt 0 ] 2>/dev/null; then
    NOW=$(date +%s)
    WDIFF=$((WEEK_RESET - NOW))
    if [ "$WDIFF" -gt 0 ]; then
      WD=$((WDIFF / 86400)); WH=$(((WDIFF % 86400) / 3600))
      WEEK_RESET_STR=" resets ${WD}d${WH}h"
    fi
  fi

  WEEK_PART=" ${CYAN}|${RESET} 📅  ${W_COLOR}${WEEK_BAR}${RESET} ${WEEK_PCT}%/7d${WEEK_RESET_STR}"
fi


EFFORT_PART=""
if [ -n "$EFFORT" ]; then
  case "$EFFORT" in
    high)   EFFORT_PART=" ${CYAN}|${RESET} ⚡ high";;
    medium) EFFORT_PART=" ${CYAN}|${RESET} 🔸 medium";;
    low)    EFFORT_PART=" ${CYAN}|${RESET} 🔹 low";;
    *)      EFFORT_PART=" ${CYAN}|${RESET} $EFFORT";;
  esac
fi

echo -e "${RED}🥷  WiseClaude |${RESET} ${CYAN}[$MODEL]${RESET}${EFFORT_PART}"
echo -e "📁  ${DIR##*/}${ADDED_DIRS:+ ${CYAN}| ➕${RESET} $ADDED_DIRS}$BRANCH"
COST_FMT=$(printf '$%.4f' "$COST")
echo -e "📚  ${BAR_COLOR}${CTX_BAR}${RESET} ${PCT}%${RATE_PART}${WEEK_PART} | ${YELLOW}${COST_FMT}${RESET} | ⏱️  ${MINS}m ${SECS}s"
