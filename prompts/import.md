Import my old notes from import/ into this brain. Follow CLAUDE.md's layout and rules.

PHASE 1: PLAN (change nothing yet)
1. Inventory import/: count files by type and top-level folder. Skip .obsidian/, .trash/ and Notion's index files.
2. Classify every note as one of: project (projects/), person (people/), decision (decisions.md), daily or journal note (notes/daily/YYYY-MM-DD.md), reference note (notes/), draft (drafts/), attachment (assets/), or junk (empty, duplicate, template).
3. Write import/PLAN.md: a table of source path, destination, type, and action (move, merge into an existing file, split, skip), plus totals. List anything unclear under "Needs my decision".
4. Stop and show me the totals and the decision list. Wait for my yes.

PHASE 2: IMPORT (after my yes)
5. Write each note to its destination as a new file. Never edit or delete anything in import/.
6. File names: lowercase-with-hyphens. Strip Notion's long ID suffixes from names and links.
7. Links: convert every internal link to [[file-name]] wikilinks pointing at the new names. Rewrite Notion's relative Markdown links the same way.
8. Attachments: copy into assets/ and update the embeds.
9. Projects: make sure each has Status, Last stop and Next step sections, filled from the note where you can.
10. People: one file per person, merging notes that mention the same person.
11. Notion databases: a database of projects or people becomes one file per row; any other database becomes one note with a Markdown table.
12. Callouts exported as HTML: convert to Obsidian callouts (> [!note]). Dataview queries and other plugin syntax: keep as is and list them in the log.
13. Keep existing tags and frontmatter. Add source: obsidian or source: notion to each imported file's frontmatter.
14. Rebuild projects/now.md from the projects that look active.

PHASE 3: CHECK
15. Write import/LOG.md: counts in versus out, every skipped file with the reason, every [[link]] that points at nothing, and plugin syntax that won't work.
16. Confirm CLAUDE.md is still under 200 lines and the rule frontmatter parses.
17. Commit everything outside import/ with the message "cortex: import from <source>".
18. Report: files imported, merged, skipped, broken links, and what needs my decision.
