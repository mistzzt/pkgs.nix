#!/usr/bin/env bash
# Statusline for Claude Code and Antigravity CLI; both pipe a similar JSON payload on stdin.
input=$(cat)

field() { jq -r "$1" <<<"$input"; }

PRODUCT=$(field '.product // "claude"')
MODEL=$(field '.model.display_name')
DIR=$(field '.workspace.current_dir')
PCT=$(field '.context_window.used_percentage // 0' | cut -d. -f1)
# Antigravity's current_usage covers only the last request and lags used_percentage, so derive from the percentage.
if [ "$PRODUCT" = "antigravity" ]; then
  USED_TOKENS=$(field '.context_window | (.used_percentage // 0) * (.context_window_size // 0) / 100 | floor')
else
  USED_TOKENS=$(field '.context_window.current_usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)')
fi
USED_K=$((USED_TOKENS / 1000))

CYAN='\033[36m'
GREEN='\033[32m'
YELLOW='\033[33m'
RED='\033[31m'
MAGENTA='\033[35m'
BLUE='\033[34m'
RESET='\033[0m'

# Green <70%, yellow 70-89%, red 90%+
level_color() {
  if [ "$1" -ge 90 ]; then printf '%s' "$RED"
  elif [ "$1" -ge 70 ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"; fi
}

BAR_COLOR=$(level_color "$PCT")
BAR_WIDTH=10
FILLED=$((PCT * BAR_WIDTH / 100))
EMPTY=$((BAR_WIDTH - FILLED))
BAR=""
[ "$FILLED" -gt 0 ] && printf -v FILL "%${FILLED}s" && BAR="${FILL// /█}"
[ "$EMPTY" -gt 0 ] && printf -v PAD "%${EMPTY}s" && BAR="${BAR}${PAD// /░}"

# Git status with 5s cache
DIR_HASH=$(printf '%s' "$DIR" | md5sum 2>/dev/null | cut -c1-8 || printf '%s' "$DIR" | md5 2>/dev/null | cut -c1-8)
CACHE_FILE="/tmp/coding-agent-statusline-git-cache-${DIR_HASH}"
CACHE_MAX_AGE=5

cache_is_stale() {
  [ ! -f "$CACHE_FILE" ] || \
  [ $(($(date +%s) - $(stat -c %Y "$CACHE_FILE" 2>/dev/null || stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0))) -gt $CACHE_MAX_AGE ]
}

if cache_is_stale; then
  if git -C "$DIR" rev-parse --git-dir > /dev/null 2>&1; then
    BRANCH=$(git -C "$DIR" branch --show-current 2>/dev/null)
    STAGED=$(git -C "$DIR" diff --cached --numstat 2>/dev/null | wc -l | tr -d ' ')
    MODIFIED=$(git -C "$DIR" diff --numstat 2>/dev/null | wc -l | tr -d ' ')
    echo "$BRANCH|$STAGED|$MODIFIED" > "$CACHE_FILE"
  else
    echo "||" > "$CACHE_FILE"
  fi
fi

IFS='|' read -r BRANCH STAGED MODIFIED < "$CACHE_FILE"

GIT_PART=""
if [ -n "$BRANCH" ]; then
  GIT_STATUS=""
  [ "$STAGED" -gt 0 ] && GIT_STATUS=" ${GREEN}+${STAGED}${RESET}"
  [ "$MODIFIED" -gt 0 ] && GIT_STATUS="${GIT_STATUS} ${YELLOW}~${MODIFIED}${RESET}"
  GIT_PART=" | ${BRANCH}${GIT_STATUS}"
fi

fmt_duration() {
  local s=$1
  if [ "$s" -ge 86400 ]; then printf '%dd%dh' $((s / 86400)) $((s % 86400 / 3600))
  elif [ "$s" -ge 3600 ]; then printf '%dh%02dm' $((s / 3600)) $((s % 3600 / 60))
  else printf '%dm' $((s / 60)); fi
}

# Prints "<label> <used%> ↻<reset>" for one Antigravity quota bucket, or nothing if absent.
quota_part() {
  local label=$1 bucket=$2 used="" reset=0
  read -r used reset < <(field ".quota[\"$bucket\"] // empty | \"\(((1 - .remaining_fraction) * 100) | round) \(.reset_in_seconds // 0)\"") || true
  if [ -z "$used" ]; then return 0; fi
  printf '%s %b%s%%%b' "$label" "$(level_color "$used")" "$used" "$RESET"
  if [ "$reset" -gt 0 ]; then printf ' ↻%s' "$(fmt_duration "$reset")"; fi
}

HEAD="${CYAN}[${MODEL}]${RESET}"
CONTEXT="${USED_K}k ${BAR_COLOR}${BAR}${RESET} ${PCT}%"

if [ "$PRODUCT" = "antigravity" ]; then
  # Gemini models draw from the gemini-* buckets, third-party models from 3p-*
  if [[ "${MODEL,,}" == *gemini* ]]; then POOL=gemini; else POOL=3p; fi
  QUOTA=""
  for spec in "5h:${POOL}-5h" "wk:${POOL}-weekly"; do
    part=$(quota_part "${spec%%:*}" "${spec#*:}")
    [ -n "$part" ] && QUOTA="${QUOTA:+$QUOTA | }$part"
  done
  printf '%b' "${HEAD} ${DIR##*/}${GIT_PART} | ${CONTEXT}${QUOTA:+ | $QUOTA}\n"
else
  COST=$(field '.cost.total_cost_usd // 0')
  DURATION_MS=$(field '.cost.total_duration_ms // 0')
  EFFORT=$(field '.effort.level // ""')
  THINKING=$(field '.thinking.enabled // false')

  MODEL_EXTRA=""
  [ -n "$EFFORT" ] && MODEL_EXTRA=" ${MAGENTA}${EFFORT}${RESET}"
  [ "$THINKING" = "true" ] && MODEL_EXTRA="${MODEL_EXTRA} ${BLUE}think${RESET}"

  COST_FMT=$(printf '$%.2f' "$COST")
  MINS=$((DURATION_MS / 60000))
  SECS=$(((DURATION_MS % 60000) / 1000))

  printf '%b' "${HEAD}${MODEL_EXTRA} ${DIR##*/}${GIT_PART} | ${CONTEXT} | ${YELLOW}${COST_FMT}${RESET} | ${MINS}m ${SECS}s\n"
fi
