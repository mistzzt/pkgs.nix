#!/usr/bin/env bash
# Statusline for Claude Code and Antigravity CLI, which both pipe a similar JSON payload on stdin.
input=$(cat)

field() { jq -r "$1" <<<"$input"; }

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

fmt_duration() {
  local s=$1
  if [ "$s" -ge 86400 ]; then printf '%dd%dh' $((s / 86400)) $((s % 86400 / 3600))
  elif [ "$s" -ge 3600 ]; then printf '%dh%02dm' $((s / 3600)) $((s % 3600 / 60))
  else printf '%dm' $((s / 60)); fi
}

# Prints " | <branch> +<staged> ~<modified>", cached for 5s per directory.
git_part() {
  local dir=$1 dir_hash cache_file branch staged modified status=""
  dir_hash=$(printf '%s' "$dir" | md5sum 2>/dev/null | cut -c1-8 || printf '%s' "$dir" | md5 2>/dev/null | cut -c1-8)
  cache_file="/tmp/coding-agent-statusline-git-cache-${dir_hash}"

  if [ ! -f "$cache_file" ] || \
    [ $(($(date +%s) - $(stat -c %Y "$cache_file" 2>/dev/null || stat -f %m "$cache_file" 2>/dev/null || echo 0))) -gt 5 ]; then
    if git -C "$dir" rev-parse --git-dir > /dev/null 2>&1; then
      branch=$(git -C "$dir" branch --show-current 2>/dev/null)
      staged=$(git -C "$dir" diff --cached --numstat 2>/dev/null | wc -l | tr -d ' ')
      modified=$(git -C "$dir" diff --numstat 2>/dev/null | wc -l | tr -d ' ')
      echo "$branch|$staged|$modified" > "$cache_file"
    else
      echo "||" > "$cache_file"
    fi
  fi

  IFS='|' read -r branch staged modified < "$cache_file"
  if [ -z "$branch" ]; then return 0; fi
  if [ "$staged" -gt 0 ]; then status=" ${GREEN}+${staged}${RESET}"; fi
  if [ "$modified" -gt 0 ]; then status="${status} ${YELLOW}~${modified}${RESET}"; fi
  printf '%s' " | ${branch}${status}"
}

# Prints "<tokens>k <bar> <pct>%" with a 10-cell color-coded bar.
context_part() {
  local tokens=$1 pct=$2 filled bar=""
  filled=$((pct * 10 / 100))
  for ((i = 0; i < 10; i++)); do
    if [ "$i" -lt "$filled" ]; then bar+="█"; else bar+="░"; fi
  done
  printf '%s' "$((tokens / 1000))k $(level_color "$pct")${bar}${RESET} ${pct}%"
}

# Shared layout: "[model]<extra> <dir> | <git> | <context> | <tail>"
print_line() {
  local model_extra=$1 tokens=$2 tail=$3 dir pct
  dir=$(field '.workspace.current_dir')
  pct=$(field '.context_window.used_percentage // 0 | floor')
  printf '%b\n' "${CYAN}[$(field '.model.display_name')]${RESET}${model_extra} ${dir##*/}$(git_part "$dir") | $(context_part "$tokens" "$pct")${tail:+ | $tail}"
}

render_claude() {
  local tokens extra="" effort duration_ms duration=""
  tokens=$(field '.context_window.current_usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)')
  effort=$(field '.effort.level // ""')
  if [ -n "$effort" ]; then extra=" ${MAGENTA}${effort}${RESET}"; fi
  if [ "$(field '.thinking.enabled // false')" = "true" ]; then extra="${extra} ${BLUE}think${RESET}"; fi
  duration_ms=$(field '.cost.total_duration_ms // empty')
  if [ -n "$duration_ms" ]; then
    duration=" | $((duration_ms / 60000))m $((duration_ms % 60000 / 1000))s"
  fi

  print_line "$extra" "$tokens" \
    "${YELLOW}$(printf '$%.2f' "$(field '.cost.total_cost_usd // 0')")${RESET}${duration}"
}

# Prints "<label> <used>% ↻<reset>" for one Antigravity quota bucket, or nothing if absent.
quota_part() {
  local label=$1 bucket=$2 used reset
  used=$(field ".quota[\"$bucket\"].remaining_fraction // empty | (1 - .) * 100 | round")
  if [ -z "$used" ]; then return 0; fi
  reset=$(field ".quota[\"$bucket\"].reset_in_seconds // 0")
  printf '%s' "$label $(level_color "$used")${used}%${RESET}"
  if [ "$reset" -gt 0 ]; then printf ' ↻%s' "$(fmt_duration "$reset")"; fi
}

# Antigravity sends no cost, so show quota instead. Effort is already part of the model name.
render_antigravity() {
  local tokens pool five_hour weekly
  # current_usage covers only the last request and lags used_percentage, so derive from the percentage
  tokens=$(field '.context_window | (.used_percentage // 0) * (.context_window_size // 0) / 100 | floor')
  # Gemini models draw from the gemini-* buckets, third-party models from 3p-*
  if [[ "$(field '.model.display_name' | tr '[:upper:]' '[:lower:]')" == *gemini* ]]; then pool=gemini; else pool=3p; fi
  five_hour=$(quota_part 5h "${pool}-5h")
  weekly=$(quota_part wk "${pool}-weekly")

  print_line "" "$tokens" "${five_hour}${five_hour:+${weekly:+ | }}${weekly}"
}

case "$(field '.product // "claude"')" in
  antigravity) render_antigravity ;;
  *) render_claude ;;
esac
