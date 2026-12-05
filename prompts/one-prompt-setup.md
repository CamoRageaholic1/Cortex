Set up a Markdown second brain in this folder. Follow the Claude Code memory, skills and hooks docs. Don't invent any note content.

1. git init. Create notes/, people/, projects/, drafts/, and empty decisions.md and projects/now.md.
2. Write CLAUDE.md, under 200 lines: where things live, naming (lowercase-with-hyphens.md, one topic per file, dates YYYY-MM-DD), and answering rules (read the relevant file first, name the file used, say so if no file covers it). Put one maintainer note in an HTML comment at the top. Import @projects/now.md at the end.
3. Create CLAUDE.local.md for private notes. Add it and .DS_Store to .gitignore.
4. Create .claude/rules/people.md scoped with paths: "people/**" (sections Who, Context, Last contact, Open threads; never store passwords, card, ID or health details) and .claude/rules/writing.md scoped with paths: "drafts/**/*.md" (short sentences, a source line under every claim).
5. Create .claude/skills/weekly-review/SKILL.md with name and description frontmatter: review projects/, flag people with Last contact older than 30 days, log decisions to decisions.md, update projects/now.md, save the review to notes/weekly-review-YYYY-MM-DD.md.
6. Create .claude/hooks/protect-files.sh that reads the hook JSON from stdin with jq and exits 2 with a stderr message when tool_input.file_path matches .env, .git/, CLAUDE.local.md or secrets/. chmod +x it. Register it as a PreToolUse hook on Edit|Write in .claude/settings.json using "$CLAUDE_PROJECT_DIR".
7. Show me the file tree and the line count of CLAUDE.md. Make the first commit only after I approve.
8. Before that commit, ask me whether I want a second Claude account (for example claude-work) that has its own login and credentials but shares this brain. If yes, set it up as the guide's "Optional: two accounts" section describes. If no, skip it.
