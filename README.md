# Cortex: a self-updating second brain for Claude

Dec 5, 2026 ·  by David Osisek

Cortex is a folder of Markdown at `~/cortex` that loads into every Claude Code session, files what each session learned when it ends, and tidies itself weekly. This guide builds it from scratch or imports an existing Obsidian or Notion brain.

## What's in this repo

- `README.md`: this guide.
- `template/`: the brain folder from sections 1 to 6 plus the maintenance and capture files, ready to copy to `~/cortex`.
- `user-level/`: the pieces that go outside the brain folder: the `~/.claude/CLAUDE.md` block, the `~/.claude/settings.json` hooks to merge, and the launchd plist.
- `prompts/`: the three paste-in prompts (one-prompt setup, import, build and maintain) as plain files.

Every file is the same text as the matching code block below. To start from the template instead of typing it out:

```sh
git clone https://github.com/CamoRageaholic1/Cortex.git
mkdir -p ~/cortex && cp -R Cortex/template/. ~/cortex/
cd ~/cortex && git init && touch CLAUDE.local.md
```

Then follow "Automatic maintenance" and "Capture every session automatically" for the parts in `user-level/`. `template/.claude/accounts.example.json` is only for the optional two-accounts setup: copy it to `accounts.json` and fill it in.

## How it fits together

Claude Code gets four memory layers. You write three of them, Claude writes the fourth, and each one loads at a different time. The trick is to put each piece of knowledge in the layer that loads only when it's needed, so Claude's context stays small while your notes grow.

| Layer | Who writes it | Where it lives | When it loads | Use it for |
| :---- | :---- | :---- | :---- | :---- |
| CLAUDE.md | You | `./CLAUDE.md`, `./CLAUDE.local.md`, `~/.claude/CLAUDE.md` | Every session, at launch | Facts and rules needed every time |
| Path-scoped rules | You | `.claude/rules/*.md` with a `paths:` field, or `~/.claude/rules/` | When Claude reads, writes or edits a matching file | Rules for one folder or file type |
| Skills | You | `.claude/skills/<name>/SKILL.md`, or `~/.claude/skills/` | When you call one, or Claude judges it relevant | Multi-step procedures |
| Auto memory | Claude | `~/.claude/projects/<project>/memory/` | Every session: first 200 lines or 25KB of `MEMORY.md` | Your corrections and preferences |

None of these are enforced. Claude reads them as context. Anything that must never happen goes in a PreToolUse hook, which runs as a shell command no matter what Claude decides (section below).

## 1\. Folder layout

Use one plain folder of Markdown files, tracked in git so every change has history. An existing Obsidian vault works as-is, because it's already plain `.md`. Keep work and personal brains in separate folders, so a work session never loads personal notes.

```
~/cortex/
├── CLAUDE.md              # the map, under 200 lines, committed
├── CLAUDE.local.md        # private notes for this folder, gitignored
├── decisions.md           # choices made, with the reason
├── notes/                 # one topic per file
├── people/                # one person or company per file
├── projects/              # status, last stop, next step
│   └── now.md             # current priorities, imported by CLAUDE.md
├── drafts/                # writing in progress
└── .claude/
    ├── settings.json      # hooks live here
    ├── hooks/             # hook scripts
    ├── rules/             # path-scoped rules
    │   ├── people.md
    │   └── writing.md
    └── skills/
        └── weekly-review/
            └── SKILL.md
```

Create the skeleton from Terminal:

```sh
mkdir -p ~/cortex/{notes,people,projects,drafts,.claude/{rules,hooks,skills/weekly-review}}
cd ~/cortex && git init
touch decisions.md projects/now.md CLAUDE.local.md
printf 'CLAUDE.local.md\n.DS_Store\n' > .gitignore
brew install jq   # the hook script below parses JSON with jq
```

Naming: lowercase with hyphens, one topic per file (`proxmox-cluster.md`, not `notes.md`). Small files are what let Claude find the right one.

## 2\. Starter CLAUDE.md

CLAUDE.md is the one file Claude reads every session, so it holds only what's needed every time: where things live, how to name files, how to answer. Keep it under 200 lines; past that, Claude follows it less closely and it costs context in every session.

Save as `~/cortex/CLAUDE.md`:

```
# Cortex: map

<!-- Maintainer note: stripped before Claude sees it. Last cleaned 2026-12-05. Keep under 200 lines. -->

## Where things live
- notes/: one topic per file, named after the topic
- people/: one file per person or company
- projects/: one file per project with Status, Last stop, Next step
- decisions.md: every decision, newest first, with the reason
- drafts/: writing in progress

## How to answer
- Find and read the relevant file before answering. Name the file you used.
- If no file covers it, say so and suggest the file to create. Don't guess.
- Facts I tell you go in the matching file, not only in chat.

## Naming
- lowercase-with-hyphens.md, one topic per file
- Dates as YYYY-MM-DD

## Style
- Direct and technical. No filler. No em dashes.

## Always in focus
@projects/now.md
```

Four things to know about this file:

- **HTML comments are free.** Block-level `<!-- ... -->` comments are stripped before the file reaches Claude, so maintainer notes cost no tokens. Comments inside code blocks are kept.  
- **`@imports` organize but don't save context.** `@projects/now.md` pulls that file in every session. Imports can chain up to four hops. Paths are relative to the importing file.  
- **Backticks turn an import off.** Writing `` `@README` `` keeps it as text; a bare `@README` imports the file.  
- **Two companion files load the same way.** `CLAUDE.local.md` in the same folder is your private layer (gitignore it). `~/.claude/CLAUDE.md` applies to every project on the Mac, so put personal style rules there instead of repeating them per folder.

Shortcut: run `/init` and Claude drafts a CLAUDE.md for you. Run `export CLAUDE_CODE_NEW_INIT=1` first and `/init` becomes interactive: it asks whether to set up CLAUDE.md, skills and hooks, explores with a subagent, and shows a proposal before writing anything.

## 3\. Path-scoped rules

A rule file in `.claude/rules/` with a `paths:` field loads only when Claude reads, writes or edits a file matching one of its globs (a `cat` or `head` on one file counts as a read). The rest of the time it costs nothing. A rule without `paths:` loads at launch like CLAUDE.md.

`~/cortex/.claude/rules/people.md`:

```
---
paths:
  - "people/**"
---

# People files
- Sections: Who, Context, Last contact (YYYY-MM-DD), Open threads
- Update Last contact on every edit
- Relationship context only. Never store passwords, card numbers, ID numbers or health details.
```

`~/cortex/.claude/rules/writing.md`:

```
---
paths:
  - "drafts/**/*.md"
---

# Writing
- Short sentences, no filler openers, no em dashes
- Every factual claim gets a source line under it
```

Details worth knowing:

- `paths` is the only frontmatter field a rule reads; other fields are ignored silently. YAML that doesn't parse makes the rule load as if it had no `paths`. Run `claude --debug` to see the parse error.  
- Globs are relative to the folder that holds `.claude/`. Brace expansion works: `"src/**/*.{ts,tsx}"`.  
- Personal rules in `~/.claude/rules/` apply to every project and load before project rules. Neither overrides the other, so keep them consistent.  
- On-demand files have a per-file size cap: 40,000 characters on a 200K context window. Past it, Claude gets only the start plus a note to read the rest. Check with `wc -m`.

## 4\. A skill for repeatable procedures

Facts go in CLAUDE.md; procedures go in skills. Only a skill's `description` sits in context all the time. The body loads when you type `/weekly-review` or when your request matches the description.

`~/cortex/.claude/skills/weekly-review/SKILL.md`:

```
---
name: weekly-review
description: Weekly review of the brain folder. Use when I ask for a weekly review or what moved this week.
---

1. Read every file in projects/. For each, list what moved, what's stuck, and the next step.
2. Check people/ for anyone whose Last contact is older than 30 days.
3. Append this week's decisions to decisions.md, newest first, each with its reason.
4. Update projects/now.md with the top three priorities for next week.
5. Save the review as notes/weekly-review-YYYY-MM-DD.md and show me a five-line summary.
```

Useful frontmatter beyond `name` and `description`:

- `disable-model-invocation: true`: only you can run it, Claude never auto-loads it. Good for anything that writes outside the folder.  
- `allowed-tools`: tools Claude can use without asking while the skill runs, for example `Bash(git add *)`.

Put skills you want in every project in `~/.claude/skills/<name>/SKILL.md` instead.

## 5\. Auto memory

Auto memory is the layer Claude writes itself: your preferences, corrections, project context and pointers to outside resources. It's on by default in local sessions, and there's nothing to create.

- **Where:** `~/.claude/projects/<project>/memory/`, one directory per git repo, shared by all its worktrees and subfolders. It stays on the Mac; it isn't synced to other machines.  
- **What loads:** `MEMORY.md` is an index. The first 200 lines or 25KB of it, whichever comes first, load every session. Topic files load only when Claude reads them.  
- **How to feed it:** say "remember that I deploy with Ansible, not by hand" and it goes to auto memory. Say "add this to CLAUDE.md" to put it in the map instead.  
- **How to review it:** run `/memory`. It lists every CLAUDE.md, CLAUDE.local.md and memory location, has the auto memory on/off toggle, and opens the memory folder. Everything is plain Markdown you can edit or delete.  
- **How to turn it off:** the `/memory` toggle writes `autoMemoryEnabled` to `~/.claude/settings.json`. For one project, set `"autoMemoryEnabled": false` in that project's `.claude/settings.json`. `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` turns it off by environment variable.

Rule of thumb: you write the map, Claude writes the diary. Skim the diary every few weeks and promote anything important into CLAUDE.md, where it's yours to control.

## 6\. Hooks for hard rules

CLAUDE.md is context, not enforcement: it arrives as a user message after the system prompt, and Claude tries to follow it with no guarantee. For anything that must never happen, use a PreToolUse hook. It runs as a shell command before the tool call, and exit code 2 blocks the call and sends your stderr message back to Claude.

This example stops Claude from editing secrets or the git directory. Save as `~/cortex/.claude/hooks/protect-files.sh`:

```sh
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
```

Make it executable, then register it in `~/cortex/.claude/settings.json`:

```sh
chmod +x ~/cortex/.claude/hooks/protect-files.sh
```

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/protect-files.sh"
          }
        ]
      }
    ]
  }
}
```

Things to know:

- Exit 0 means no objection; the call still goes through the normal permission flow. Exit 0 doesn't approve anything.  
- This blocks the Edit and Write tools only. Claude could still change the file through Bash, so also add a deny rule such as `Edit(/.env)` under `permissions.deny` in the same settings file, or add a second hook with `"matcher": "Bash"` that inspects `.tool_input.command`.  
- For a structured denial instead of exit 2, exit 0 and print JSON with `hookSpecificOutput.permissionDecision` set to `"deny"` and a `permissionDecisionReason`.  
- Run `/hooks` to confirm the hook is registered, then ask Claude to edit `.env` as a test.

## 7\. One-prompt setup for Claude Code

If you'd rather have Claude build everything above, open Terminal, run `mkdir -p ~/cortex && cd ~/cortex && claude`, and paste:

```
Set up a Markdown second brain in this folder. Follow the Claude Code memory, skills and hooks docs. Don't invent any note content.

1. git init. Create notes/, people/, projects/, drafts/, and empty decisions.md and projects/now.md.
2. Write CLAUDE.md, under 200 lines: where things live, naming (lowercase-with-hyphens.md, one topic per file, dates YYYY-MM-DD), and answering rules (read the relevant file first, name the file used, say so if no file covers it). Put one maintainer note in an HTML comment at the top. Import @projects/now.md at the end.
3. Create CLAUDE.local.md for private notes. Add it and .DS_Store to .gitignore.
4. Create .claude/rules/people.md scoped with paths: "people/**" (sections Who, Context, Last contact, Open threads; never store passwords, card, ID or health details) and .claude/rules/writing.md scoped with paths: "drafts/**/*.md" (short sentences, a source line under every claim).
5. Create .claude/skills/weekly-review/SKILL.md with name and description frontmatter: review projects/, flag people with Last contact older than 30 days, log decisions to decisions.md, update projects/now.md, save the review to notes/weekly-review-YYYY-MM-DD.md.
6. Create .claude/hooks/protect-files.sh that reads the hook JSON from stdin with jq and exits 2 with a stderr message when tool_input.file_path matches .env, .git/, CLAUDE.local.md or secrets/. chmod +x it. Register it as a PreToolUse hook on Edit|Write in .claude/settings.json using "$CLAUDE_PROJECT_DIR".
7. Show me the file tree and the line count of CLAUDE.md. Make the first commit only after I approve.
8. Before that commit, ask me whether I want a second Claude account (for example claude-work) that has its own login and credentials but shares this brain. If yes, set it up as the guide's "Optional: two accounts" section describes. If no, skip it.
```

Claude will ask permission for the file writes and commands. Read the hook script before you approve it; it runs on every edit.

## 8\. Check it and keep it healthy

After setup, start a fresh session in `~/cortex` and confirm what loaded.

1. Run `/context all` and look under **Memory files**. CLAUDE.md and CLAUDE.local.md should be listed. If a file isn't there, Claude can't see it. (In fullscreen mode, plain `/context` collapses that list.)  
2. Ask Claude to read a file in `people/`. Path-scoped rules don't show at launch; they load on that read. For a full log of what loads and why, add an `InstructionsLoaded` hook.  
3. Run `/hooks` and confirm the PreToolUse entry, then ask Claude to edit `.env`. It should be blocked with your message.  
4. Run `/memory` and confirm auto memory is on.

Monthly upkeep:

- `/doctor prompt-audit` scans CLAUDE.md, rules, skills and related files for outdated instructions, references to files that don't exist, and contradictions. It proposes edits and changes nothing until you approve. Needs Claude Code v2.1.283 or later; check with `claude --version`.  
- `wc -l CLAUDE.md` should stay under 200\. Claude Code also warns at startup and in `/status` when a file runs long.  
- If two files contradict each other, Claude may pick either one. Fix the conflict rather than adding a third rule.  
- Instructions you only typed in chat are gone after `/compact`. The project-root CLAUDE.md is re-read from disk after compaction, so anything that matters belongs there.

## 9\. The Claude desktop and web apps

The Claude apps (claude.ai, Claude Desktop, mobile) don't read files from your Mac, so CLAUDE.md, `.claude/rules/`, hooks and auto memory don't carry over. They have their own equivalents:

| Claude Code layer | Closest app equivalent | Where to set it |
| :---- | :---- | :---- |
| `~/.claude/CLAUDE.md` (global style) | Instructions for Claude, account-wide | Settings \> Your Claude |
| Project CLAUDE.md | Project instructions | Inside a project |
| Notes folder | Project knowledge files; large sets switch to retrieval on paid plans | Upload to the project |
| Auto memory | Memory from chats, kept per project plus account memory | Settings \> Your Claude \> "Generate memory from chats"; Manage to view or edit |
| Skills | Uploaded skills | claude.ai/customize/skills/yours |
| Path-scoped rules, hooks | No equivalent | n/a |

To mirror the brain in the app:

1. Create a project named Cortex. Paste the How to answer, Naming and Style sections of your CLAUDE.md into its instructions.  
2. Upload the notes you want it to know. Uploads are copies, so re-upload after big edits; the app doesn't watch your folder.  
3. Put your style rules (no filler, no em dashes) in account-wide instructions so every chat gets them.  
4. Upload the weekly-review skill. The app accepts only `name`, `description`, `license`, `compatibility`, `metadata` and `allowed-tools` in skill frontmatter; any other key fails with an "Unexpected key(s)" error.  
5. If you want a project's memory kept apart from your general memory, turn off "Use account memory" on that project's page.

Two cross-overs: when you sign in to Claude Code with your claude.ai account, your claude.ai skills sync into `~/.claude/skills/synced/` (edit them on claude.ai, since local edits are overwritten). App memory is shared with cloud Cowork; nothing in Anthropic's articles says it's shared with Claude Code on your Mac, so treat the two as separate.

Keep work and personal apart: your work Team account and your personal account each have their own projects, memory and skills.

## Claims checked against Anthropic's docs

Every version-specific claim from the article held up against Anthropic's current docs, with one small correction: the command that lists loaded memory files is `/context all`.

| Claim | Result |
| :---- | :---- |
| CLAUDE.md is delivered as a user message after the system prompt, not inside it | Confirmed |
| Target under 200 lines per CLAUDE.md; longer files reduce adherence | Confirmed |
| Block-level HTML comments are stripped before injection | Confirmed (comments inside code blocks are kept) |
| `@imports` chain up to four hops and don't reduce context cost | Confirmed |
| Backticks around `@path` stop the import | Confirmed |
| `.claude/rules/` with a `paths:` field loads only on matching file access | Confirmed (`paths` is the only field read) |
| Auto memory loads the first 200 lines or 25KB of `MEMORY.md` | Confirmed (whichever comes first) |
| Auto memory is per repository and shared across worktrees | Confirmed (machine-local, not synced) |
| Conflicting instructions: Claude "may pick one arbitrarily" | Confirmed |
| Memory is "context, not enforced configuration"; use a PreToolUse hook for hard blocks | Confirmed |
| `CLAUDE_CODE_NEW_INIT=1` makes `/init` interactive | Confirmed |
| Project-root CLAUDE.md is re-read after `/compact`; chat-only instructions are lost | Confirmed |
| On-demand files are cut at 40,000 characters on a 200K context window | Confirmed |
| `/doctor prompt-audit` needs v2.1.283 or later | Confirmed |
| `/context` shows loaded files under Memory files | Partly: the docs say `/context all` |

Not confirmed: whether Claude app memory is shared with Claude Code on your Mac (Anthropic's memory article covers chat and cloud Cowork only), and the file-count limits for project knowledge (the Projects article gives none).

### Sources

- [How Claude remembers your project](https://code.claude.com/docs/en/memory) (Claude Code docs)  
- [Automate actions with hooks](https://code.claude.com/docs/en/hooks-guide) (Claude Code docs)  
- [Skills](https://code.claude.com/docs/en/skills) (Claude Code docs)  
- [What are projects?](https://support.claude.com/en/articles/9517075-what-are-projects) (Claude Help Center)  
- [Use Claude's chat search and memory](https://support.claude.com/en/articles/11817273-use-claude-s-chat-search-and-memory-to-build-on-previous-context.md) (Claude Help Center)  
- [Understanding Claude's personalization features](https://support.claude.com/en/articles/10185728-understanding-claude-s-personalization-features) (Claude Help Center)

## What runs automatically

Everything here is automatic only when you start Claude Code in `~/cortex` or a folder inside it. Start it anywhere else and none of the brain loads, except what's in `~/.claude/`.

| Piece | Automatic? | When |
| :---- | :---- | :---- |
| CLAUDE.md, CLAUDE.local.md, `@projects/now.md` | Yes | Every session in `~/cortex`, at launch |
| Auto memory (`MEMORY.md`) | Yes, if on | Every session, first 200 lines or 25KB |
| Rules without `paths:` | Yes | Every session, at launch |
| Path-scoped rules (people, writing) | Yes | When Claude opens a matching file |
| Protect-files hook | Yes, enforced | Before every Edit or Write in sessions started in `~/cortex` |
| Cortex brief at session start | Yes, once set up | Every session in any folder, via a user-level SessionStart hook |
| Updating the brain during a session | Mostly | Claude follows `~/.claude/CLAUDE.md`; not enforced |
| Filing each session into the brain | Yes, enforced | When a session ends or compacts, a background run files it |
| Weekly maintenance | Yes, once scheduled | On a schedule, via a Desktop scheduled task or launchd |
| Weekly-review skill | On request | When you type `/weekly-review` or ask for a weekly review |
| Build-and-maintain prompt (bottom) | No | First build, or when you want a full interactive pass |
| Anything in `~/.claude/` (CLAUDE.md, rules, skills, hooks) | Yes | Every project on the Mac |
| Claude desktop and web apps | No | They never read these files; see section 9 |

The build gives you exact folder and file names, because the prompt spells each one out. Claude writes the text inside CLAUDE.md and the rules itself, so it won't match this guide word for word. For an exact copy, run the commands and paste the files from sections 1 to 6 by hand.

Once the next two sections are set up, the brain updates itself: every session is filed when it ends, and a weekly run tidies up. Both make only safe changes and leave anything destructive as a proposal, so nothing is lost while you're not watching.

## Automatic maintenance

Three pieces make the brain look after itself: a maintenance prompt saved as a file, a weekly schedule that runs it, and a hook that puts its findings in front of Claude at the start of every session. You set this up once and never prompt for it again.

### Step 1: save the unattended maintenance prompt

This version is built to run with nobody watching. It fixes only safe things, never deletes or renames, commits its own changes so git can undo them, and writes everything else to a report. Save as `~/cortex/.claude/maintain-auto.md`:

```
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
```

### Step 2: schedule it (pick one)

**Option A: Claude Desktop scheduled task (simplest).** Runs on the Mac with access to local files, from the Desktop app. Needs Claude Desktop 1.1.5368 or later.

1. In Claude Desktop, open the **Code** tab and click **Scheduled** in the sidebar (older builds call it **Routines**), then **New task**. If asked, choose **Set up manually** or **Local**.  
2. Name: `cortex-maintenance`. Instructions: `Follow .claude/maintain-auto.md exactly.`  
3. Under **Advanced settings**, turn on **Only on this computer** and pick `~/cortex` as the local folder.  
4. Trigger: **Weekly**, for example Sunday 6:00 AM.  
5. Permission mode: **Accept edits**, so file writes in the folder don't stall the run.  
6. Click **Create**, then **Run now** once. Approve the `git add` and `git commit` prompts with "always allow" so later runs don't wait on them.

The app has to be open and the Mac awake when the task is due. A missed run gets one catch-up run when the Mac wakes or the app opens. Turn on **Keep computer awake** in the app's settings, or run it on an always-on Mac.

**Option B: launchd plus headless Claude Code (no app needed).** Runs from the command line on a schedule. Needs Claude Code v2.1.259 or later for `--permission-prompts`.

Save as `~/cortex/.claude/run-maintenance.sh` and `chmod +x` it:

```sh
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
```

Save as `~/Library/LaunchAgents/com.cortex.maintenance.plist`, replacing `YOU` with your macOS user name and the PATH with the folder `which claude` prints:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.cortex.maintenance</string>
  <key>ProgramArguments</key>
  <array><string>/Users/YOU/cortex/.claude/run-maintenance.sh</string></array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string></dict>
  <key>StartCalendarInterval</key>
  <dict><key>Weekday</key><integer>0</integer><key>Hour</key><integer>6</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardErrorPath</key><string>/Users/YOU/cortex/.claude/launchd.err</string>
</dict>
</plist>
```

Load it and test it now:

```sh
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.cortex.maintenance.plist
launchctl kickstart -k gui/$(id -u)/com.cortex.maintenance
tail -f ~/cortex/.claude/maintenance.log
```

Notes on Option B: it uses your normal Claude Code login, so run `claude` interactively once first to sign in. `--permission-prompts none` denies anything not pre-approved instead of hanging, so a run can't stall. Don't add `--bare`: bare mode skips your hooks, which would drop the protect-files guard. launchd runs a missed job when the Mac next wakes. Add `.claude/maintenance.log` and `.claude/launchd.err` to `.gitignore`.

### Step 3: surface the report automatically

A SessionStart hook prints the latest report into Claude's context at the start of every session, so Claude raises the pending decisions without being asked. Save as `~/cortex/.claude/hooks/session-brief.sh` and `chmod +x` it:

```sh
#!/bin/bash
# SessionStart: stdout is added to Claude's context.
REPORT="$CLAUDE_PROJECT_DIR/notes/maintenance/latest.md"
if [[ -s "$REPORT" ]]; then
  echo "Latest Cortex maintenance report. Mention these pending decisions briefly at the start of the session:"
  cat "$REPORT"
fi
exit 0
```

Add it to `~/cortex/.claude/settings.json` next to the existing PreToolUse hook:

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Edit|Write", "hooks": [ { "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/protect-files.sh" } ] }
    ],
    "SessionStart": [
      { "hooks": [ { "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/session-brief.sh" } ] }
    ]
  }
}
```

When you answer one of the pending items, Claude makes the change in that session. The next scheduled run rewrites `latest.md`, so settled items drop off.

### What you still do by hand

Approve deletes, renames and merges when Claude raises them, and glance at `git log` now and then. To undo a bad automatic run: `git revert HEAD`.

## Capture every session automatically

This is the Obsidian-style part: the brain grows from your normal work. Every Claude Code session, in any folder, starts with the brain's current state and ends by filing what it learned into a daily note, decisions, projects and people. Nothing to prompt. You can open `~/cortex` in Obsidian to browse it; the daily notes and `[[wikilinks]]` work there as is.

It has three layers:

- **At start:** a SessionStart hook loads `projects/now.md`, today's daily note and any pending maintenance decisions.  
- **During:** instructions in `~/.claude/CLAUDE.md` tell Claude to update the brain as decisions and changes happen. Claude follows these most of the time, but nothing enforces them.  
- **At end:** a SessionEnd hook, plus PreCompact for long sessions, hands the transcript to a background headless run that files it. This one is enforced: it runs whether or not Claude remembered during the session.

Everything goes at user level (`~/.claude/`), so it works in every project, not only inside `~/cortex`. You need `jq` (`brew install jq`).

### Step 1: capture-as-you-go instructions

Add to `~/.claude/CLAUDE.md` (create it if missing). It loads in every session on the Mac:

```
## Second brain (Cortex)
My second brain is at ~/cortex. In every session, wherever we're working:
- When we make a decision, add a dated line to ~/cortex/decisions.md with the reason.
- When a project's status or next step changes, update its file in ~/cortex/projects/.
- When I mention something new about a person, add a dated line to ~/cortex/people/<name>.md.
- Keep edits small and never rewrite existing lines. Never file passwords, tokens, keys or customer data.
A hook files a summary of each session into ~/cortex/notes/daily/ when it ends, so don't log the session itself.
```

### Step 2: the start-of-session brief

Save as `~/cortex/.claude/hooks/cortex-start.sh`:

```sh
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
```

This replaces the Step 3 hook in Automatic maintenance. If you added that one, remove its `SessionStart` block from `~/cortex/.claude/settings.json`, or brain sessions get the report twice.

### Step 3: the end-of-session filing

The hook itself has to finish fast: SessionEnd hooks get about 1.5 seconds unless you raise the timeout, and they can't hold the session open. So one small script grabs the session details and starts a background worker, and the worker does the slow part.

Save as `~/cortex/.claude/hooks/cortex-capture.sh`:

```sh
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
```

Save as `~/cortex/.claude/hooks/cortex-file.sh`:

```sh
#!/bin/bash
# Background worker: file the new part of a session transcript with headless Claude Code.
set -uo pipefail
export CORTEX_CAPTURE=1                # stops this run's own hooks from capturing it
TRANSCRIPT="$1"; SESSION="$2"; SRC_DIR="$3"
CORTEX="${CORTEX_DIR:-$HOME/cortex}"
STATE="$CORTEX/.claude/capture-state"; mkdir -p "$STATE"
DONE=$(cat "$STATE/$SESSION" 2>/dev/null || echo 0)
TOTAL=$(wc -l < "$TRANSCRIPT" | tr -d ' ')
(( TOTAL > DONE )) || exit 0          # already filed (PreCompact then SessionEnd)

# Keep only what you and Claude wrote, from the part not filed yet.
DIGEST=$(tail -n +"$((DONE + 1))" "$TRANSCRIPT" | jq -r '
  select(.type == "user" or .type == "assistant")
  | .type as $who
  | (.message.content | if type == "string" then .
      else (map(select(.type == "text") | .text) | join("\n")) end) as $t
  | select($t != "")
  | "\($who): \($t)"' 2>/dev/null | tail -c 60000)
echo "$TOTAL" > "$STATE/$SESSION"
[[ $(grep -c '^user: ' <<<"$DIGEST") -ge 2 ]] || exit 0   # skip trivial sessions

cd "$CORTEX" || exit 1
CLAUDE_BIN="$(command -v claude || echo /opt/homebrew/bin/claude)"
echo "$(date '+%F %T') filing $SESSION from $SRC_DIR"
printf '%s\n' "$DIGEST" | "$CLAUDE_BIN" -p "$(cat .claude/capture.md)

Session folder: $SRC_DIR
Today: $(date '+%F %H:%M')
The session transcript is on stdin." \
  --permission-mode acceptEdits \
  --permission-prompts none \
  --allowedTools "Read,Edit,Write"
```

Save the filing instructions as `~/cortex/.claude/capture.md`:

```
# File a finished session into the brain
A Claude Code session just ended. Nobody is watching. Read the transcript on stdin and keep only what's worth remembering.

1. Append to notes/daily/<today>.md (create it with a "# <today>" heading if missing) a section "## <time> <session folder name>" with 3 to 6 bullets: what got done, decided or learned. No play-by-play.
2. Each decision with a reason: append a dated line to decisions.md.
3. A project's status or next step changed: update Status, Last stop and Next step in its projects/ file if one exists. Otherwise list it under "New?" in the daily note.
4. Something new about a person: add a dated line to people/<name>.md if it exists. Otherwise list it under "New?".
5. Link files with [[file-name]] wikilinks.
6. If CLAUDE.md or a decisions.md line already says it, don't repeat it.

Never delete, rename or move files, rewrite existing lines, or copy passwords, tokens, keys or customer data. If the session was trivial, change nothing.
```

Make all three scripts executable: `chmod +x ~/cortex/.claude/hooks/cortex-*.sh`. Add `.claude/capture.log` and `.claude/capture-state/` to `.gitignore`.

### Step 4: register the hooks and folder access

Merge this into `~/.claude/settings.json` (keep anything already there). Replace `YOU` with your macOS user name:

```json
{
  "permissions": {
    "additionalDirectories": ["/Users/YOU/cortex"],
    "allow": [
      "Read(~/cortex/**)",
      "Edit(~/cortex/notes/**)",
      "Edit(~/cortex/projects/**)",
      "Edit(~/cortex/people/**)",
      "Edit(~/cortex/decisions.md)"
    ]
  },
  "hooks": {
    "SessionStart": [
      { "hooks": [ { "type": "command", "command": "$HOME/cortex/.claude/hooks/cortex-start.sh" } ] }
    ],
    "PreCompact": [
      { "hooks": [ { "type": "command", "command": "$HOME/cortex/.claude/hooks/cortex-capture.sh" } ] }
    ],
    "SessionEnd": [
      { "hooks": [ { "type": "command", "command": "$HOME/cortex/.claude/hooks/cortex-capture.sh", "timeout": 10 } ] }
    ]
  }
}
```

The allow rules let Claude update notes, projects, people and decisions from any project without asking. Edits anywhere else in the brain still prompt you, which matters because the protect-files hook only guards sessions started inside `~/cortex`.

### Step 5: test it

1. Start a session in any folder and run `/hooks`. You should see the SessionStart, PreCompact and SessionEnd entries.  
2. Ask "what's on my plate?" Claude should answer from `projects/now.md` without reading anything.  
3. Have a short real exchange with a decision in it, then `/exit`.  
4. Wait a minute, then run `tail ~/cortex/.claude/capture.log` and open today's file in `~/cortex/notes/daily/`.

### Gotchas

- **Usage:** each filing is a headless Claude Code run on your plan. Sessions with fewer than two of your messages are skipped. To use less, add `--model haiku` to the `claude -p` line.  
- **Work folders:** to keep a work repo out of your personal brain, add its path to `~/cortex/.claude/capture-ignore`, for example `~/code/work`.  
- **Transcript format:** the jq digest reads Claude Code's transcript files, whose format isn't documented and can change in an update. If daily notes stop appearing, check `capture.log` first.  
- **Hard exits:** closing the terminal window or a crash may skip SessionEnd. Long sessions are still covered up to their last compaction. I couldn't confirm in the docs whether Claude Code ends background processes when it quits; the test in Step 5 shows whether filing survives on your Mac.  
- **Desktop and web chats:** the Claude apps don't run hooks, so their chats aren't captured (see section 9). Claude Code sessions in the Desktop app's Code tab use the same `~/.claude` settings, but run the Step 5 test there too.  
- **Weekly maintenance** still runs and commits the week's captures with its own fixes.

## Optional: two accounts, claude and claude-work

This part is optional: skip it if you use one Claude account. Both build prompts ask during setup whether you want it. Claude Code keeps one login per config folder. Point `CLAUDE_CONFIG_DIR` at a second folder and you get a second account with its own login, settings, MCP servers and session history. Anthropic's Authentication docs use this exact `claude-work` example. Here `claude` stays your personal account in `~/.claude`, and `claude-work` signs in to the work Team account from `~/.claude-work`. A creds map tells each one which git, GitHub and SSH identity to use, and both load Cortex.

**How usage works across the two:** each session runs on the account that started it, and so does the capture run that files it, so each plan pays for its own sessions. Anthropic doesn't pool usage limits across accounts, so this shares the brain, not the limits.

**The default here:** sessions under `claude-work` file into a separate `~/cortex-work` repo that only `claude-work` writes to and that pushes only to a `WORK_GITHUB_USER` remote. `claude-work` can still read your personal `~/cortex`. Capture writes down whatever a session discussed, so this keeps company details out of your personal repo and personal GitHub. If you'd rather have one shared brain, set `"cortex": "~/cortex"` for `claude-work` in the map in Step 1 and skip Step 4\.

### Step 1: the creds map

Save as `~/cortex/.claude/accounts.json`. It holds references only: names, emails, folders and key paths. Never put a token, password or API key in it, because it's committed to git.

```json
{
  "claude": {
    "config_dir": "~/.claude",
    "cortex": "~/cortex",
    "git_name": "Dave Osisek",
    "git_email": "PERSONAL_GIT_EMAIL",
    "github_user": "CamoRageaholic1",
    "gh_config_dir": "~/.config/gh",
    "ssh_key": "~/.ssh/id_ed25519_personal"
  },
  "claude-work": {
    "config_dir": "~/.claude-work",
    "cortex": "~/cortex-work",
    "git_name": "Dave Osisek",
    "git_email": "WORK_GIT_EMAIL",
    "github_user": "WORK_GITHUB_USER",
    "gh_config_dir": "~/.config/gh-work",
    "ssh_key": "~/.ssh/id_ed25519_work"
  }
}
```

Replace `PERSONAL_GIT_EMAIL`, `WORK_GIT_EMAIL` and `WORK_GITHUB_USER` with your own values, and swap in your own name and personal GitHub user.

Sign the GitHub CLI in to each account once, each into its own folder: `gh auth login` for personal, then `GH_CONFIG_DIR=~/.config/gh-work gh auth login` as `WORK_GITHUB_USER`. If you don't have separate SSH keys yet, make the work one with `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_work` and add its `.pub` to the `WORK_GITHUB_USER` account on GitHub.

### Step 2: the launcher and aliases

Save as `~/cortex/.claude/bin/claude-profile` and `chmod +x` it:

```bash
#!/bin/bash
# Usage: claude-profile <profile> [claude args...]
# Reads ~/cortex/.claude/accounts.json, sets that profile's account and identity, then starts claude.
set -euo pipefail
MAP="$HOME/cortex/.claude/accounts.json"
P="${1:?profile name}"; shift
get() { jq -er --arg p "$P" --arg k "$1" '.[$p][$k]' "$MAP" | sed "s|^~|$HOME|"; }
CFG=$(get config_dir) || { echo "No profile '$P' in $MAP" >&2; exit 1; }

# Personal stays on the default folder. Setting CLAUDE_CONFIG_DIR to ~/.claude by name
# would point at a different Keychain entry and ask you to log in again.
if [[ "$CFG" == "$HOME/.claude" ]]; then unset CLAUDE_CONFIG_DIR; else export CLAUDE_CONFIG_DIR="$CFG"; fi

export CORTEX_PROFILE="$P"
export CORTEX_DIR="$(get cortex)"
export GIT_AUTHOR_NAME="$(get git_name)" GIT_COMMITTER_NAME="$(get git_name)"
export GIT_AUTHOR_EMAIL="$(get git_email)" GIT_COMMITTER_EMAIL="$(get git_email)"
export GH_CONFIG_DIR="$(get gh_config_dir)"
export GIT_SSH_COMMAND="ssh -i $(get ssh_key) -o IdentitiesOnly=yes"

# Any of these would override both logins, so clear them.
unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN CLAUDE_CODE_OAUTH_TOKEN
exec claude "$@"
```

Add to `~/.zshrc`, then open a new terminal:

```sh
alias claude='~/cortex/.claude/bin/claude-profile claude'
alias claude-work='~/cortex/.claude/bin/claude-profile claude-work'
```

The script's own `exec claude` runs the real binary, because aliases don't apply inside scripts. Every hook and capture run starts as a child of that process, so it inherits the account, Cortex folder and git identity.

### Step 3: wire claude-work into Cortex

Run `claude-work` once and log in with your work account. That creates `~/.claude-work`. Then:

```sh
ln -s ~/.claude/skills ~/.claude-work/skills
cp ~/.claude/settings.json ~/.claude-work/settings.json
sed 's|~/cortex/|~/cortex-work/|g; s|~/cortex\.|~/cortex-work.|g' ~/.claude/CLAUDE.md > ~/.claude-work/CLAUDE.md
```

Then edit the copies by hand:

* In `~/.claude-work/CLAUDE.md`, add one line to the Second brain block: "You may read \~/cortex for personal context. Never write work details there."  
* In `~/.claude-work/settings.json`, change every `~/cortex` in the `Edit` allow rules to `~/cortex-work`, keep `Read(~/cortex/**)`, add `Read(~/cortex-work/**)`, and list both folders under `additionalDirectories`. Leave the hook commands as they are: the scripts stay in `~/cortex` and pick the right brain from `CORTEX_DIR`.  
* Add MCP servers you use for work with `claude-work mcp add ...`. MCP servers and plugins are per config folder, so the work ones stay out of personal sessions.

The three hook scripts above already read `CORTEX="${CORTEX_DIR:-$HOME/cortex}"`, so a session started without the launcher still files into `~/cortex`.

### Step 4: create \~/cortex-work

```sh
mkdir ~/cortex-work && cd ~/cortex-work && claude-work
```

Paste the build prompt at the end of this guide. When it's done, copy the filing instructions over and point the repo at a work remote:

```sh
mkdir -p ~/cortex-work/.claude && cp ~/cortex/.claude/capture.md ~/cortex-work/.claude/
printf '.claude/capture.log\n.claude/capture-state/\n' >> ~/cortex-work/.gitignore
git -C ~/cortex-work remote add origin git@github.com:WORK_GITHUB_USER/cortex-work.git
```

Create the `cortex-work` repo as private under `WORK_GITHUB_USER` first, or use whichever remote your company allows. For weekly maintenance, copy `run-maintenance.sh` and the plist to `run-maintenance-work.sh` and `com.cortex.maintenance-work`, change the folder to `~/cortex-work`, and add `export CLAUDE_CONFIG_DIR="$HOME/.claude-work"` near the top of the script so the run uses the work account.

### Step 5: test

1. Run `claude-work`, then `/status`. The Email row should show your work account. Run `/exit`, start `claude`, and check that `/status` shows your personal account.  
2. In a `claude-work` session, run `! git var GIT_AUTHOR_IDENT` and `! gh api user --jq .login`. You should see your work email and `WORK_GITHUB_USER`.  
3. End a short `claude-work` session in which you decided something. Within a minute or two, today's note in `~/cortex-work/notes/daily/` should have a section, and `~/cortex` should have no new changes.

### Gotchas

* **The desktop app and claude.ai don't use this.** `CLAUDE_CONFIG_DIR` only affects the Claude Code CLI and what wraps it. The Claude desktop app and claude.ai switch accounts by signing out and in.  
* **Keys in your environment win.** An exported `ANTHROPIC_API_KEY` or `CLAUDE_CODE_OAUTH_TOKEN` overrides both logins. The launcher clears them. If you add one to `~/.zshrc` later, it'll bill that key instead of either plan.  
* **A work laptop may refuse the personal login.** If your company's managed settings set `forceLoginOrgUUID`, Claude Code there only accepts the work org. Use `claude-work` on that machine.  
* **Logins expire separately.** Run `claude auth status --text` under each alias to see when each one ends. A capture run on an expired login fails quietly, and `capture.log` shows why.  
* **The env-var inheritance is expected, not verified.** I couldn't confirm in Anthropic's docs that hooks get the session's environment. Step 5 checks it. If the work session gets filed into `~/cortex`, add `export CORTEX_DIR="$HOME/cortex-work" CLAUDE_CONFIG_DIR="$HOME/.claude-work"` to the top of `cortex-capture.sh` behind an `if` that checks `$PWD`, or tell me what you see.

## Import an existing Obsidian or Notion brain

A one-time move: bring the old notes in, let Claude sort them into this layout, check the result, then retire the old system. Claude plans first and waits for your yes before it moves anything, and it never deletes the source. Retiring the old system is a step you take yourself at the end.

**Work notes:** if the vault or workspace holds work content (for example a work Obsidian vault on a work laptop), don't import it into this personal brain. Build a separate one on the work machine under your work accounts, or leave those notes out.

### Step 1: stage the source

Everything goes into `~/cortex/import/`, which stays out of git. Add this line to `.gitignore` first:

```
import/
```

**Obsidian.** A vault is already Markdown, so copy it, don't move it:

```sh
mkdir -p ~/cortex/import/obsidian
cp -R "/path/to/YourVault/." ~/cortex/import/obsidian/
```

**Notion, option A: export (best for a whole workspace).**

1. In Notion, go to **Settings**, then **General** under Workspace, then **Export all workspace content**. You need to be the workspace owner. If you're the only member, turn on **Include private pages**.  
2. Pick **Markdown & CSV**. Notion emails a download link, which expires after 7 days; a big workspace can take up to 30 hours.  
3. For one page and its children instead: open the page, **•••**, **Export**, **Markdown & CSV**, with **Include subpages** on.  
4. Unzip into the staging folder: `mkdir -p ~/cortex/import/notion && unzip ~/Downloads/<export>.zip -d ~/cortex/import/notion`. If the zip holds more zips, unzip those too.

Databases come out as a CSV plus one Markdown file per row, and only the current or default view is exported. Callout blocks come out as HTML.

**Notion, option B: read it live (best for picking a few pages).** Add Notion's MCP server to Claude Code, then run `/mcp` and sign in:

```sh
claude mcp add --transport http notion https://mcp.notion.com/mcp
```

With option B, tell the import prompt which pages or databases to pull instead of pointing it at a folder.

### Step 2: run the import

Start Claude Code in `~/cortex` with capture switched off for this one session, so the import isn't filed as a session:

```sh
cd ~/cortex && CORTEX_CAPTURE=1 claude
```

Paste this prompt:

```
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
```

### Step 3: check it

- Read `import/LOG.md`. "Counts in versus out" should account for every file.  
- Open `~/cortex` in Obsidian and look at the graph view for orphaned notes and unresolved links.  
- Ask Claude a few questions you know the answers to from the old notes.  
- To undo the whole import: `git revert HEAD`. The staged copy in `import/` is untouched.

### Step 4: retire the old system

Once you're happy:

1. Archive the staged copy outside the brain: `cd ~/cortex && zip -r ~/cortex-import-archive-$(date +%F).zip import/`, then remove the `import/` folder.  
2. **Obsidian:** close the old vault and remove it from Obsidian's vault switcher. Keep the archive zip for a month before you delete the original folder.  
3. **Notion:** delete or archive the imported pages yourself, or leave the workspace read-only for a while. If you used option B, remove the MCP server with `claude mcp remove notion`.

From then on, the capture hooks and weekly maintenance above keep it current. To change how the brain is organized later, edit `CLAUDE.md` and the build prompt below, then run the build prompt once to restructure.

## Prompt: build and maintain the brain

One prompt for both jobs. On a new folder it builds everything in this guide; on an existing one it audits and tidies. Run it from the brain folder (`cd ~/cortex && claude`) the first time, then monthly. To keep it one command away, save it as a skill at `~/.claude/skills/cortex-maintain/SKILL.md` with `disable-model-invocation: true` and run `/cortex-maintain`.

```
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
```

After it runs, start a fresh session and run `/context all` to confirm CLAUDE.md is listed under Memory files.
