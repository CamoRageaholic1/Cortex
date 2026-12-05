# Unattended Cortex maintenance

You are running on a schedule with nobody watching. Work only inside this folder.

## Never
- Delete, rename, move or merge any file.
- Edit the contents of notes/, people/ or drafts/ beyond adding a missing section heading.
- Touch .env, secrets/, CLAUDE.local.md or anything in .git/.
- Push to any remote.

## Fix automatically
1. Create any missing folder or file from the standard layout (notes/, notes/daily/, people/, projects/, drafts/, decisions.md, projects/now.md) and any missing rule, skill or hook from CLAUDE.md's map. Never overwrite one that exists.
2. If CLAUDE.md is over 200 lines, don't trim it; add it to the report.
3. Repair rule frontmatter that doesn't parse, keeping the same paths.
4. Add missing Status, Last stop and Next step headings to files in projects/, left blank.
5. Remove auto memory entries only if they exactly duplicate a line already in CLAUDE.md.
6. Read this week's notes/daily/ files. Under "Needs my decision", list every "New?" item they hold (a project or person file to create) and anything that should change projects/now.md.

## Report, don't fix
Write notes/maintenance/YYYY-MM-DD.md with three sections:
- Fixed: every change you made, with the file.
- Needs my decision: badly named files, files over 300 lines, near-duplicate topics, notes untouched 90+ days, people with Last contact over 30 days, auto memory entries that should become CLAUDE.md rules, contradictions between instruction files, CLAUDE.md over 200 lines, and the daily-note items from step 6. Give a one-line proposed action for each.
- Health: CLAUDE.md line count, number of notes, sessions filed this week, date of the last report.
Also overwrite notes/maintenance/latest.md with only the Needs my decision section.

## Finish
Stage your changes, the report and the week's session captures (notes/, projects/, people/, decisions.md) with git add, and commit with the message "cortex: automatic maintenance YYYY-MM-DD". If nothing changed, still write the report.
