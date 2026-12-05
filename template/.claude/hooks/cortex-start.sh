#!/bin/bash
# SessionStart (user level): stdout is added to Claude's context in every session.
[[ -n "$CORTEX_CAPTURE" ]] && exit 0   # skip inside the background filing run
CORTEX="${CORTEX_DIR:-$HOME/cortex}"
TODAY="$CORTEX/notes/daily/$(date +%F).md"
if [[ -s "$CORTEX/projects/now.md" ]]; then
  echo "--- Cortex: projects/now.md"; head -n 60 "$CORTEX/projects/now.md"
fi
if [[ -s "$TODAY" ]]; then
  echo "--- Cortex: today's daily note"; tail -n 40 "$TODAY"
fi
if [[ -s "$CORTEX/notes/maintenance/latest.md" ]]; then
  echo "--- Pending Cortex decisions. Mention them briefly at the start:"
  cat "$CORTEX/notes/maintenance/latest.md"
fi
exit 0
