---
name: v-update
description: Sync every vstack skill to every coding agent that already has any v- skill — adds new skills, refreshes changed ones, and prints per-agent coverage. Use when the user says update vstack, sync vstack, refresh vstack, or wants the new v- skills on their agents.
---

# v-update

Bring every agent that has vstack up to the full, current skill set. No questions: detect who has it, refresh the skills, add the missing links, show the coverage.

## When to Use

- "update vstack", "sync vstack", "refresh my vstack skills"
- After a skill was added to or changed in the vstack repo and the installed copies lag behind.

## Hard Rules

1. **Only directories that already have vstack.** A directory counts when it holds at least one `v-` link into the shared copy. Nothing is added anywhere else: no `-a '*'`, no default agent set, no "while we're here".
2. **Global scope, symlink mode.** Always `-g`, never `--copy`. Project-scoped installs are out of scope.
3. **Never remove.** A skill that disappeared upstream is reported, not deleted. Never reach for `skills update` or `skills remove` here: `update` deletes links it considers legacy.
4. **The CLI fetches, the script links.** The `skills` CLI's agent table moves between releases (1.7 linked ZCode in `~/.zcode/skills`; 1.12 treats that as legacy and reads `~/.agents/skills` directly), and run without `-a` it picks its own targets: every agent it detects, or the one it runs inside. So the script hands it a single universal agent to refresh the shared copy, and creates every per-agent link itself.
5. **No questions.** Detection is deterministic. Run it, report the coverage.

## Steps

Paths are relative to this skill's directory, the one holding this `SKILL.md`.

1. **Detect.** `bash scripts/sync.sh --detect`. Lists each directory that has vstack with its current skill count.
   - Nothing found means vstack is not installed on this machine. Stop and point the user to the vstack install guide; install nothing.
2. **Sync.** `bash scripts/sync.sh`. Refreshes `~/.agents/skills/v-*` from GitHub through the CLI, creates every missing link, then runs the verification from step 3. Exits non-zero if any directory is still short.
   - `skills CLI failed`: show the full output above that line and stop. Do not retry with broader flags.
3. **Verify.** `bash scripts/sync.sh --verify` when running the steps separately. Prints `have/total` and the missing skills per directory.
4. **Report.** Directories synced, each before → after count, anything left alone. One line per fact.

## How it works

- One real copy of each skill lives in `~/.agents/skills/<skill>`, and every agent directory symlinks into it. The script has the CLI rewrite that copy (`npx skills add MamounHisham1/vstack -g -y -s '*' -a <one universal agent>`), then scans the dot folders under the home directory for `skills/` directories whose `v-*` entries are links into it, and adds a link for every skill each one lacks.
- Agents that read `~/.agents/skills` directly need no links. They are current the moment the shared copy is.
- A directory holding real copies instead of links is not managed. It is listed so the user can decide.

## Notes

- Symlinks are why one update reaches everyone: refreshing `~/.agents/skills/<skill>` is the whole update.
- The vstack repository checkout is not touched. Pull it separately.
- A Claude Code plugin install (`/plugin`) is a separate copy; update it from Claude Code's plugin manager.
