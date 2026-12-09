#!/usr/bin/env bash
# Same look as the shell prompt (directory, git branch), so the two read alike,
# followed by context window usage

BOLD="\033[01m"
REG="\033[0m"
GREEN="\033[32m"
BLUE="\033[34m"
DIM="\033[2m"

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
dir=$(basename "$cwd")

git_branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null)
[ -n "$git_branch" ] && git_branch=" ($git_branch)"

# Context fill: every input token of the last request, cached or not, occupies the window
context_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
effective_tokens=$(echo "$input" | jq -r '
  (.context_window.current_usage.input_tokens // 0)
  + (.context_window.current_usage.cache_creation_input_tokens // 0)
  + (.context_window.current_usage.cache_read_input_tokens // 0)')
context_info=""
if [ -n "$context_size" ]; then
  context_size_k=$(awk "BEGIN { printf \"%.0f\", $context_size / 1000 }")
  tokens_k=$(awk "BEGIN { printf \"%.1f\", $effective_tokens / 1000 }")
  used_pct=$(awk "BEGIN { printf \"%.0f\", 100 * $effective_tokens / $context_size }")
  context_info=" ${DIM}[${tokens_k}k/${context_size_k}k · ${used_pct}%]${REG}"
fi

printf "${BOLD}${BLUE}%s${REG}${GREEN}%s${REG}" "$dir" "$git_branch"
printf "%b" "$context_info"
