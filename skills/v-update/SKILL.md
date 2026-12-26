---
name: v-update
description: Sync every vstack skill to every coding agent that already has any v- skill — adds new skills, refreshes changed ones, and prints per-agent coverage. Use when the user says update vstack, sync vstack, refresh vstack, or wants the new v- skills on their agents.
---

# v-update

Bring every agent that has vstack up to the full, current skill set. No questions: detect who has it, install everything into exactly those agents, show the coverage.

## When to Use

- "update vstack", "sync vstack", "refresh my vstack skills"
- After a skill was added to or changed in the vstack repo and the installed copies lag behind.

## Hard Rules

1. **Only agents that already have vstack.** An agent counts when its skills directory holds at least one `v-` skill. Agents with none are never touched: no `-a '*'`, no default agent set, no "while we're here".
2. **Global scope, symlink mode.** Always `-g`, never `--copy`. Project-scoped installs are out of scope.
3. **Never remove.** A skill that disappeared upstream is reported, not deleted.
4. **Name the agents explicitly.** Run without `-a`, the `skills` CLI installs into every agent it detects on the machine, and its `list` reports detected agents rather than actual links. Neither answers "who has vstack"; the filesystem does. `scripts/sync.sh` detects from disk and passes the list with `-a`.
5. **No questions.** Detection is deterministic. Run it, report the coverage.

## Steps

Paths are relative to this skill's directory, the one holding this `SKILL.md`.

1. **Detect.** `bash scripts/sync.sh --detect`. Lists each agent that has vstack with its current skill count, plus any directory holding `v-` skills that has no CLI agent ID.
   - Nothing found means vstack is not installed on this machine. Stop and point the user to the vstack install guide; install nothing.
2. **Sync.** `bash scripts/sync.sh`. Runs `npx skills add MamounHisham1/vstack -g -y -s '*' -a <detected agents>`, which adds missing skills and overwrites stale ones in the same pass, then creates the missing links in directories the CLI cannot target. Ends with the verification from step 3 and exits non-zero if any agent is still short.
   - `Invalid agents: …` means the installed CLI predates that ID. Comment out that row in `AGENTS` at the top of the script, re-run, and report the agent as skipped.
   - Any other failure: show the full output and stop. Do not retry with broader flags.
3. **Verify.** `bash scripts/sync.sh --verify` when running the steps separately. Prints `have/total` and the missing skills per agent.
4. **Report.** Agents synced, each before → after count, directories linked by hand, anything skipped. One line per fact.

## How detection works

- Every skills CLI install keeps one real copy in `~/.agents/skills/<skill>` and symlinks it into each agent's skills directory. The script walks the CLI's agent table (mirrored at the top of the script), counts the `v-*` skills that resolve in each directory, and counts an agent as having vstack when that number is above zero.
- Agents that read `~/.agents/skills` directly (Codex, Cline, Pi, and the others in `UNIVERSAL`) need no links. They are current the moment the shared copy is.
- A directory with `v-` skills and no CLI ID, an older layout or an agent the CLI does not know, gets the missing symlinks created directly against the shared copy.
- To support a new agent, add one `id|directory` row to `AGENTS`. The CLI prints its valid IDs whenever it rejects one.

## Notes

- Symlinks are why one update reaches everyone: refreshing `~/.agents/skills/<skill>` is the whole update.
- The vstack repository checkout is not touched. Pull it separately.
- A Claude Code plugin install (`/plugin`) is a separate copy; update it from Claude Code's plugin manager.
