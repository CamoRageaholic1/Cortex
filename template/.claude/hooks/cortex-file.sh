#!/bin/bash
# Background worker: file the new part of a session transcript with headless Claude Code.
set -uo pipefail
export CORTEX_CAPTURE=1                # stops this run's own hooks from capturing it
TRANSCRIPT="$1"; SESSION="$2"; SRC_DIR="$3"
CORTEX="${CORTEX_DIR:-$HOME/cortex}"
STATE="$CORTEX/.claude/capture-state"; mkdir -p "$STATE"
DONE=$(cat "$STATE/$SESSION" 2>/dev/null || echo 0)
TOTAL=$(wc -l < "$TRANSCRIPT" | tr -d ' ')
(( TOTAL > DONE )) || exit 0          # already filed (PreCompact then SessionEnd)

# Keep only what you and Claude wrote, from the part not filed yet.
DIGEST=$(tail -n +"$((DONE + 1))" "$TRANSCRIPT" | jq -r '
  select(.type == "user" or .type == "assistant")
  | .type as $who
  | (.message.content | if type == "string" then .
      else (map(select(.type == "text") | .text) | join("\n")) end) as $t
  | select($t != "")
  | "\($who): \($t)"' 2>/dev/null | tail -c 60000)
echo "$TOTAL" > "$STATE/$SESSION"
[[ $(grep -c '^user: ' <<<"$DIGEST") -ge 2 ]] || exit 0   # skip trivial sessions

cd "$CORTEX" || exit 1
CLAUDE_BIN="$(command -v claude || echo /opt/homebrew/bin/claude)"
echo "$(date '+%F %T') filing $SESSION from $SRC_DIR"
printf '%s\n' "$DIGEST" | "$CLAUDE_BIN" -p "$(cat .claude/capture.md)

Session folder: $SRC_DIR
Today: $(date '+%F %H:%M')
The session transcript is on stdin." \
  --permission-mode acceptEdits \
  --permission-prompts none \
  --allowedTools "Read,Edit,Write"
