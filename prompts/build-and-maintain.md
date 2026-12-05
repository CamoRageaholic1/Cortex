You maintain my Markdown second brain in this folder. Follow the Claude Code memory, skills and hooks docs. Never invent note content, and never delete a note without asking.

First, check what exists. For each item below: if it's missing, create it; if it exists, check it and fix only what's wrong.

SETUP QUESTION (ask only if .claude/accounts.json is missing and CLAUDE.local.md doesn't say "accounts: declined")
0. Ask me once: "Do you want a second Claude account, such as claude-work, with its own login and credentials that shares this brain?" If yes, ask for each profile's name, Claude config folder, git name and email, GitHub user, gh config folder and SSH key path, and whether work sessions should file into a separate ~/cortex-work or into this brain. Then write .claude/accounts.json (references only, never tokens or passwords) and .claude/bin/claude-profile, and show me the aliases to add to ~/.zshrc rather than editing it. If no, add "accounts: declined" to CLAUDE.local.md and don't ask again.

STRUCTURE
1. Git repo initialized. Folders: notes/, people/, projects/, drafts/. Files: decisions.md, projects/now.md, CLAUDE.local.md.
2. .gitignore lists CLAUDE.local.md and .DS_Store.

CLAUDE.md (the map)
3. Under 200 lines. Sections: Where things live, How to answer (read the relevant file first, name the file used, say so if no file covers it), Naming (lowercase-with-hyphens.md, one topic per file, dates YYYY-MM-DD), Style (direct, no filler, no em dashes). One maintainer note in an HTML comment at the top. @projects/now.md imported at the end.
4. If it's over 200 lines, move rules that apply to one folder into .claude/rules/ with a paths: field, and procedures into skills. Show me the moves before you make them.

RULES AND SKILLS
5. .claude/rules/people.md scoped to paths: "people/**" (sections Who, Context, Last contact, Open threads; never store passwords, card, ID or health details).
6. .claude/rules/writing.md scoped to paths: "drafts/**/*.md" (short sentences, a source line under every claim).
7. .claude/skills/weekly-review/SKILL.md with name and description frontmatter: review projects/, flag people with Last contact older than 30 days, log decisions, update projects/now.md, save the review to notes/weekly-review-YYYY-MM-DD.md.
8. Every rule's YAML frontmatter parses, and its paths globs match at least one existing folder.

HOOK
9. .claude/hooks/protect-files.sh reads the hook JSON from stdin with jq and exits 2 with a stderr message when tool_input.file_path matches .env, .git/, CLAUDE.local.md or secrets/. It's executable, and registered as a PreToolUse hook on Edit|Write in .claude/settings.json using "$CLAUDE_PROJECT_DIR". Confirm jq is installed.

UPKEEP (skip on a brand-new folder)
10. Notes: list files that break the naming rule, files over 300 lines that should be split, near-duplicate topics, and notes untouched for 90 days. Propose renames, splits and merges.
11. projects/: each file has Status, Last stop and Next step. Flag any missing one.
12. Auto memory: read my auto memory index. List entries that belong in CLAUDE.md or a rule as a permanent instruction, and entries that are stale or contradict CLAUDE.md.
13. Conflicts: find instructions that contradict each other across CLAUDE.md, CLAUDE.local.md, ~/.claude/CLAUDE.md, rules and skills. If my Claude Code version supports it, run /doctor prompt-audit and include its findings.

OUTPUT
14. Report in three parts: Created, Fixed, Needs my decision. Include the CLAUDE.md line count and the file tree.
15. Wait for my yes before any delete, rename, merge, move between layers, or commit. Then make one commit with a message that lists the changes.
