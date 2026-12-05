#!/bin/bash
# Block Edit/Write on protected paths. Exit 2 = block, stderr goes to Claude.
INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

PROTECTED=(".env" ".git/" "CLAUDE.local.md" "secrets/")

for p in "${PROTECTED[@]}"; do
  if [[ "$FILE_PATH" == *"$p"* ]]; then
    echo "Blocked: $FILE_PATH is protected ($p). Ask me to change it by hand." >&2
    exit 2
  fi
done
exit 0
