<h1 align="center">Cortex</h1>

<p align="center">
  <strong>A self-updating second brain for Claude Code.</strong><br>
  Plain Markdown in git that loads into every session, files what each session learned, and maintains itself weekly.
</p>

<p align="center">
  <a href="docs/guide.md"><img alt="Docs: full guide" src="https://img.shields.io/badge/docs-full%20guide-0969da"></a>
  <img alt="Platform: macOS" src="https://img.shields.io/badge/platform-macOS-6e7781">
  <img alt="Claude Code v2.1.259 or later" src="https://img.shields.io/badge/Claude%20Code-v2.1.259%2B-d97757">
  <img alt="Shell: bash and zsh" src="https://img.shields.io/badge/shell-bash%20%7C%20zsh-4c956c">
  <img alt="Storage: Markdown and git" src="https://img.shields.io/badge/storage-Markdown%20%2B%20git-8250df">
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#requirements">Requirements</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#repository-layout">Layout</a> ·
  <a href="#security-and-data-handling">Security</a> ·
  <a href="#documentation">Documentation</a>
</p>

---

## Overview

Cortex is a folder of Markdown at `~/cortex` that gives Claude Code durable, structured memory across every project on a machine. It needs no database and no server: the brain is plain files under version control, readable in any editor and browsable in Obsidian.

Three things happen without prompting once it is installed:

1. **Every session starts informed.** A SessionStart hook loads current priorities, today's notes, and any pending decisions into context.
2. **Every session is filed.** When a session ends or compacts, a background run reads the transcript and records what was done, decided, and learned.
3. **The brain maintains itself.** A weekly unattended run repairs structure, reports what needs a human decision, and commits its own changes.

## Key capabilities

| Capability | What it does | Guarantee |
| :-- | :-- | :-- |
| Session brief | Loads `projects/now.md`, today's daily note, and pending maintenance decisions at session start, in any folder | Enforced by hook |
| Automatic capture | Files each session into a daily note, `decisions.md`, and the matching project and person files | Enforced by hook |
| Weekly maintenance | Fixes safe structural issues, writes a report, and commits. Never deletes, renames, moves, or pushes | Scheduled |
| Protected paths | Blocks edits to `.env`, `.git/`, `secrets/`, and `CLAUDE.local.md` before the tool call runs | Enforced by hook |
| Layered context | Splits knowledge across CLAUDE.md, path-scoped rules, skills, and auto memory so context stays small as notes grow | By design |
| Work and personal separation | Optional second account with its own login, git identity, and brain folder | Opt-in |
| Import | Plans, then migrates an existing Obsidian vault or Notion workspace without touching the source | On request |

"Enforced by hook" means a shell command runs regardless of what the model decides. Instructions in CLAUDE.md are context, not enforcement, and the guide is explicit about which is which.

## Architecture

```mermaid
flowchart TB
    subgraph loop["Every Claude Code session, in any folder"]
        direction LR
        start["1. Brief<br/>SessionStart hook loads<br/>priorities, today's notes,<br/>pending decisions"]
        work["2. Work<br/>Claude updates decisions,<br/>projects, and people<br/>as they change"]
        capture["3. Capture<br/>SessionEnd and PreCompact<br/>hooks hand off<br/>the transcript"]
        worker["4. File<br/>Headless background run<br/>writes the daily note<br/>and updates records"]
        start --> work --> capture --> worker
    end
    brain[("~/cortex<br/>Markdown tracked in git")]
    weekly["Weekly maintenance<br/>launchd or Desktop task:<br/>safe fixes, report, commit"]

    brain -- "reads" --> loop
    loop -- "writes" --> brain
    weekly <-- "reads and writes" --> brain
```

| Stage | Component | File |
| :-- | :-- | :-- |
| Brief | SessionStart hook | `template/.claude/hooks/cortex-start.sh` |
| Work | Capture-as-you-go instructions | `user-level/claude-md-block.md` |
| Capture | SessionEnd and PreCompact hook | `template/.claude/hooks/cortex-capture.sh` |
| File | Background worker and filing instructions | `template/.claude/hooks/cortex-file.sh`, `template/.claude/capture.md` |
| Weekly maintenance | Unattended prompt and launchd entry point | `template/.claude/maintain-auto.md`, `template/.claude/run-maintenance.sh` |

### Memory layers

Each layer loads at a different time. Knowledge goes in the layer that loads only when it is needed.

| Layer | Written by | Location | Loads | Use for |
| :-- | :-- | :-- | :-- | :-- |
| CLAUDE.md | You | `./CLAUDE.md`, `./CLAUDE.local.md`, `~/.claude/CLAUDE.md` | Every session, at launch | Facts and rules needed every time |
| Path-scoped rules | You | `.claude/rules/*.md` with a `paths:` field | When Claude touches a matching file | Rules for one folder or file type |
| Skills | You | `.claude/skills/<name>/SKILL.md` | When called, or when judged relevant | Multi-step procedures |
| Auto memory | Claude | `~/.claude/projects/<project>/memory/` | Every session, first 200 lines or 25KB of `MEMORY.md` | Corrections and preferences |

### Design principles

- **Plain files, full history.** Everything is Markdown in a git repository. Any change can be inspected or reverted with standard tooling.
- **Small context by default.** Only the map loads every session. Rules, skills, and notes load on demand.
- **Safe automation.** Unattended runs make additive, reversible changes. Anything destructive is written up as a proposal for a human to approve.
- **Enforcement where it matters.** Hard rules live in hooks, not in prompts.
- **Separation of concerns.** Work and personal context can live in separate folders, accounts, and remotes.

## Requirements

| Requirement | Version | Needed for |
| :-- | :-- | :-- |
| macOS | Current | The guide, launchd schedule, and paths are written for macOS |
| Claude Code | v2.1.259 or later | Headless capture and maintenance runs (`--permission-prompts`) |
| Claude Code | v2.1.283 or later | `/doctor prompt-audit` during monthly upkeep (optional) |
| git | Any recent | History and rollback |
| jq | Any recent | Hook scripts parse JSON with it (`brew install jq`) |
| Claude Desktop | 1.1.5368 or later | Scheduled-task maintenance, as an alternative to launchd (optional) |
| Obsidian | Any | Browsing the brain with graph view and wikilinks (optional) |

## Quick start

### 1. Install the template

```sh
git clone https://github.com/CamoRageaholic1/Cortex.git
mkdir -p ~/cortex && cp -R Cortex/template/. ~/cortex/
cd ~/cortex && git init && touch CLAUDE.local.md
```

This gives you the folder layout, the CLAUDE.md map, the path-scoped rules, the weekly-review skill, and the protect-files hook. Starting Claude Code in `~/cortex` now loads the brain.

### 2. Enable the session brief and automatic capture

These run at user level so they apply in every project, not only inside `~/cortex`.

```sh
mkdir -p ~/.claude
cat Cortex/user-level/claude-md-block.md >> ~/.claude/CLAUDE.md
```

Then merge [`user-level/settings-merge.json`](user-level/settings-merge.json) into `~/.claude/settings.json` by hand, replacing `YOU` with your macOS user name and keeping anything already in the file. See [Capture every session automatically](docs/guide.md#capture-every-session-automatically).

### 3. Schedule weekly maintenance

Pick a Claude Desktop scheduled task or launchd with [`user-level/com.cortex.maintenance.plist`](user-level/com.cortex.maintenance.plist). Both are covered in [Automatic maintenance](docs/guide.md#automatic-maintenance).

### 4. Verify

Start a fresh session in `~/cortex` and confirm what loaded:

| Check | Expected result |
| :-- | :-- |
| `/context all` | CLAUDE.md and CLAUDE.local.md listed under Memory files |
| `/hooks` | PreToolUse, SessionStart, PreCompact, and SessionEnd entries present |
| Ask Claude to edit `.env` inside `~/cortex` | Blocked with the protect-files message |
| End a short session, then `tail ~/cortex/.claude/capture.log` | A filing entry, and a new section in today's daily note |

### Alternative: let Claude build it

Run `mkdir -p ~/cortex && cd ~/cortex && claude` and paste [`prompts/one-prompt-setup.md`](prompts/one-prompt-setup.md). Claude builds the base brain and waits for approval before the first commit. The capture and maintenance pieces are then added from steps 2 and 3 above.

## Repository layout

```
Cortex/
├── README.md
├── docs/
│   └── guide.md                      # the full guide: build, automate, import, maintain
├── template/                         # copy to ~/cortex
│   ├── CLAUDE.md                     # the map, loaded every session
│   ├── decisions.md
│   ├── projects/now.md               # current priorities, imported by CLAUDE.md
│   ├── notes/  people/  drafts/
│   └── .claude/
│       ├── settings.json             # registers the protect-files hook
│       ├── rules/                    # path-scoped rules: people, writing
│       ├── skills/weekly-review/     # on-demand weekly review
│       ├── hooks/                    # protect-files, session brief, capture, filing worker
│       ├── capture.md                # filing instructions for the capture run
│       ├── maintain-auto.md          # unattended maintenance prompt
│       ├── run-maintenance.sh        # launchd entry point
│       ├── bin/claude-profile        # optional two-account launcher
│       └── accounts.example.json     # optional two-account map, references only
├── user-level/                       # pieces that live outside the brain folder
│   ├── claude-md-block.md            # append to ~/.claude/CLAUDE.md
│   ├── settings-merge.json           # merge into ~/.claude/settings.json
│   └── com.cortex.maintenance.plist  # weekly launchd job
└── prompts/
    ├── one-prompt-setup.md           # build the base brain in one paste
    ├── import.md                     # migrate from Obsidian or Notion
    └── build-and-maintain.md         # full interactive build and audit
```

Every file under `template/`, `user-level/`, and `prompts/` matches the corresponding code block in the guide.

## What runs automatically

| Component | Trigger | Scope |
| :-- | :-- | :-- |
| CLAUDE.md, CLAUDE.local.md, `projects/now.md` | Session launch | Sessions started in `~/cortex` |
| Path-scoped rules | Claude opens a matching file | Sessions started in `~/cortex` |
| Protect-files hook | Before every Edit or Write | Sessions started in `~/cortex` |
| Session brief | Session launch | Every folder, once user-level hooks are merged |
| Session capture | Session end or compaction | Every folder, except paths in `capture-ignore` |
| Weekly maintenance | Schedule | The brain folder |
| Weekly-review skill | On request | The brain folder |

The Claude desktop and web apps do not read these files or run hooks. The guide covers their closest equivalents in [The Claude desktop and web apps](docs/guide.md#9-the-claude-desktop-and-web-apps).

## Security and data handling

- **Local by default.** The brain is a local git repository. No script in this project pushes to a remote, and the unattended maintenance prompt is told never to.
- **Protected paths.** The PreToolUse hook blocks the Edit and Write tools on `.env`, `.git/`, `secrets/`, and `CLAUDE.local.md`. The guide describes how to extend the same block to Bash.
- **No secrets in the brain.** The capture, filing, and people rules instruct Claude never to store passwords, tokens, keys, card or ID numbers, health details, or customer data. This is an instruction, not a filter, so review what gets filed.
- **References, not credentials.** The optional accounts map holds names, emails, folders, and key paths only. It is committed to git and must never contain a token, password, or API key.
- **Excluding sensitive work.** Add a path to `~/cortex/.claude/capture-ignore` to keep sessions in that folder out of the brain entirely.
- **Conservative automation.** Unattended runs are instructed never to delete, rename, move, or merge files, and the headless runs get no shell access beyond a short git allowlist. Recovery from a bad automatic run is `git revert HEAD`.
- **Scoped permissions.** Headless runs use an explicit tool allowlist and deny anything not pre-approved instead of waiting on a prompt, so a run cannot stall.

Before publishing or sharing a brain built from this template, confirm that `CLAUDE.local.md`, logs, capture state, and `import/` are still gitignored.

## Known limitations

- Session capture reads Claude Code's transcript files, whose format is undocumented and may change between releases. If daily notes stop appearing, check `capture.log` first.
- A crash or a closed terminal window can skip the SessionEnd hook. Long sessions are still covered up to their last compaction.
- Each capture is a headless Claude Code run that counts against plan usage. Sessions with fewer than two user messages are skipped.
- Auto memory is machine-local and is not synced between computers.
- Two behaviors are expected but not confirmed in Anthropic's documentation: that hooks inherit the session's environment, and that background processes survive Claude Code exiting. The guide includes a test for each.

## Documentation

The [full guide](docs/guide.md) is the reference for everything in this repository.

| Topic | Section |
| :-- | :-- |
| Concepts | [How it fits together](docs/guide.md#how-it-fits-together) |
| Folder layout | [1. Folder layout](docs/guide.md#1-folder-layout) |
| The CLAUDE.md map | [2. Starter CLAUDE.md](docs/guide.md#2-starter-claudemd) |
| Path-scoped rules | [3. Path-scoped rules](docs/guide.md#3-path-scoped-rules) |
| Skills | [4. A skill for repeatable procedures](docs/guide.md#4-a-skill-for-repeatable-procedures) |
| Auto memory | [5. Auto memory](docs/guide.md#5-auto-memory) |
| Hooks | [6. Hooks for hard rules](docs/guide.md#6-hooks-for-hard-rules) |
| One-prompt setup | [7. One-prompt setup for Claude Code](docs/guide.md#7-one-prompt-setup-for-claude-code) |
| Verification and upkeep | [8. Check it and keep it healthy](docs/guide.md#8-check-it-and-keep-it-healthy) |
| Desktop and web apps | [9. The Claude desktop and web apps](docs/guide.md#9-the-claude-desktop-and-web-apps) |
| Weekly maintenance | [Automatic maintenance](docs/guide.md#automatic-maintenance) |
| Session capture | [Capture every session automatically](docs/guide.md#capture-every-session-automatically) |
| Work and personal accounts | [Optional: two accounts](docs/guide.md#optional-two-accounts-claude-and-claude-work) |
| Migration | [Import an existing Obsidian or Notion brain](docs/guide.md#import-an-existing-obsidian-or-notion-brain) |
| Full build and audit prompt | [Prompt: build and maintain the brain](docs/guide.md#prompt-build-and-maintain-the-brain) |
| Verified claims and sources | [Claims checked against Anthropic's docs](docs/guide.md#claims-checked-against-anthropics-docs) |

## Notice

Cortex is an independent project and is not affiliated with or endorsed by Anthropic. Claude and Claude Code are products of Anthropic.
