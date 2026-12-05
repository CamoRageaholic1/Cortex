#!/bin/bash
# SessionEnd and PreCompact (user level): start filing this session, then exit at once.
[[ -n "$CORTEX_CAPTURE" ]] && exit 0   # never capture the capture run itself
CORTEX="${CORTEX_DIR:-$HOME/cortex}"
INPUT=$(cat)
TRANSCRIPT=$(jq -r '.transcript_path // empty' <<<"$INPUT")
SESSION=$(jq -r '.session_id // "unknown"' <<<"$INPUT")
SRC_DIR=$(jq -r '.cwd // empty' <<<"$INPUT")
[[ -f "$TRANSCRIPT" ]] || exit 0

# Skip folders listed in capture-ignore, one path per line (for example work repos).
if [[ -f "$CORTEX/.claude/capture-ignore" ]]; then
  while IFS= read -r p; do
    [[ -n "$p" && "$SRC_DIR" == "${p/#\~/$HOME}"* ]] && exit 0
  done < "$CORTEX/.claude/capture-ignore"
fi

nohup "$CORTEX/.claude/hooks/cortex-file.sh" "$TRANSCRIPT" "$SESSION" "$SRC_DIR" \
  >> "$CORTEX/.claude/capture.log" 2>&1 &
disown
exit 0
