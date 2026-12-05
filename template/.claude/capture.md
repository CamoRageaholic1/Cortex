# File a finished session into the brain
A Claude Code session just ended. Nobody is watching. Read the transcript on stdin and keep only what's worth remembering.

1. Append to notes/daily/<today>.md (create it with a "# <today>" heading if missing) a section "## <time> <session folder name>" with 3 to 6 bullets: what got done, decided or learned. No play-by-play.
2. Each decision with a reason: append a dated line to decisions.md.
3. A project's status or next step changed: update Status, Last stop and Next step in its projects/ file if one exists. Otherwise list it under "New?" in the daily note.
4. Something new about a person: add a dated line to people/<name>.md if it exists. Otherwise list it under "New?".
5. Link files with [[file-name]] wikilinks.
6. If CLAUDE.md or a decisions.md line already says it, don't repeat it.

Never delete, rename or move files, rewrite existing lines, or copy passwords, tokens, keys or customer data. If the session was trivial, change nothing.
