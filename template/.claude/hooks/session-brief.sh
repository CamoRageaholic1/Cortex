#!/bin/bash
# SessionStart: stdout is added to Claude's context.
REPORT="$CLAUDE_PROJECT_DIR/notes/maintenance/latest.md"
if [[ -s "$REPORT" ]]; then
  echo "Latest Cortex maintenance report. Mention these pending decisions briefly at the start of the session:"
  cat "$REPORT"
fi
exit 0
