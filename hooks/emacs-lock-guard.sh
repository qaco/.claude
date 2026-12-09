#!/usr/bin/env bash
# PreToolUse guard: refuse an edit while the target file has an unsaved Emacs
# buffer. Emacs keeps a lock symlink ".#<basename>" next to a modified-unsaved
# file (create-lockfiles); its presence means the buffer holds changes not yet
# written to disk.
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty')
[ -n "$file" ] || exit 0
lock="$(dirname "$file")/.#$(basename "$file")"
if [ -L "$lock" ]; then
  reason="$file has an unsaved Emacs buffer (lock $lock). Save it in Emacs (C-x C-s), then retry the edit."
  jq -cn --arg r "$reason" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
