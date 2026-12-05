#!/bin/zsh
# Weekly unattended Cortex maintenance. Logs to ~/cortex/.claude/maintenance.log
set -euo pipefail
cd "$HOME/cortex"
CLAUDE_BIN="$(command -v claude || echo /opt/homebrew/bin/claude)"
"$CLAUDE_BIN" -p "$(cat .claude/maintain-auto.md)" \
  --permission-mode acceptEdits \
  --permission-prompts none \
  --allowedTools "Read,Edit,Write,Bash(git add *),Bash(git commit *),Bash(git status *),Bash(wc *)" \
  >> .claude/maintenance.log 2>&1
