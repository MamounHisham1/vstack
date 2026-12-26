# vstack

Personal skill collection. Every skill ID starts with `v-` and ships with a matching slash command.

[![Live site](https://img.shields.io/badge/site-live-brightgreen)](https://MamounHisham1.github.io/vstack/)
[![Pages deploy](https://github.com/MamounHisham1/vstack/actions/workflows/pages.yml/badge.svg)](https://github.com/MamounHisham1/vstack/actions/workflows/pages.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![skills.sh](https://skills.sh/b/MamounHisham1/vstack)](https://skills.sh/MamounHisham1/vstack)

## Demo

Live site: https://MamounHisham1.github.io/vstack/

Install guide: https://MamounHisham1.github.io/vstack/install.html

## Let your agent install it

Give this link to Claude Code, OpenCode, Codex, Cursor, or another coding agent:

```text
https://mamounhisham1.github.io/vstack/install.md
```

The agent reads the prompt, detects which agents are installed, asks which ones should get the skills, and installs them all after you confirm.

## Install as plugin (one install, all skills)

In a Claude Code session (v2.1.275+):

```text
/plugin install vstack --marketplace MamounHisham1/vstack
```

Or from the shell:

```bash
claude plugin marketplace add MamounHisham1/vstack
claude plugin install vstack@vstack
```

This installs the `vstack` plugin with every `v-` skill. Skills run namespaced, e.g. `/vstack:v-build`.

## Install via skills CLI (per-agent)

```bash
npx skills add MamounHisham1/vstack --skill v-skill-creator -y
```

Install a specific skill:

```bash
npx skills add MamounHisham1/vstack --skill <skill-id> -y
```

Install everything:

```bash
npx skills add MamounHisham1/vstack --skill '*' -y
```

Without `--agent`, the `skills` CLI installs into every agent it detects, or the one it is running inside. Pass `--agent <id>…` to choose. To bring agents that already have vstack up to date, use `v-update`.

## Layout

```text
skills/<skill-id>/SKILL.md          # canonical skill (skills.sh + agents)
.opencode/commands/<skill-id>.md    # OpenCode slash command /<skill-id>
.claude-plugin/plugin.json          # Claude Code plugin manifest (one plugin, all skills)
.claude-plugin/marketplace.json     # marketplace catalog for `claude plugin marketplace add`
docs/                               # live site (https://MamounHisham1.github.io/vstack/)
scripts/                            # site build helpers
.github/workflows/pages.yml         # GitHub Pages deploy
```

## Skills

- `v-skill-creator` — create a new `v-` skill in this repo, publish it, and install it. Run `/v-skill-creator`. Install: `npx skills add MamounHisham1/vstack --skill v-skill-creator -y`
- `v-copy-me` — extract how you work from the session and create or update `v-` skills. Run `/v-copy-me`. Install: `npx skills add MamounHisham1/vstack --skill v-copy-me -y`
- `v-build` — autonomous feature factory: decomposes big features into slices, builds each on its own branch, opens CI-checked PRs for human review; no questions asked, never merges. Run `/v-build`. Install: `npx skills add MamounHisham1/vstack --skill v-build -y`
- `v-fill-me` — catch up on uncommitted, untracked, unpushed, and recently pushed work across repo and worktrees. Run `/v-fill-me`. Install: `npx skills add MamounHisham1/vstack --skill v-fill-me -y`
- `v-humanize` — rewrite long or technical AI output into plain human-readable language. Run `/v-humanize`. Install: `npx skills add MamounHisham1/vstack --skill v-humanize -y`
- `v-device-debug` — debug an app on a device you can't touch: screenshot-driven rounds, remote builds, tunnel delivery. Run `/v-device-debug`. Install: `npx skills add MamounHisham1/vstack --skill v-device-debug -y`
- `v-human-app-tester` — autonomously test any Android app via ADB USB as a real human — explore every screen, verify every element, log bugs, friction and boredom to tester_findings.md live. Run `/v-human-app-tester`. Install: `npx skills add MamounHisham1/vstack --skill v-human-app-tester -y`
- `v-deep-research` — deep research any question: frames it, plans sub-questions, gathers from web or code in parallel, verifies claims with confidence levels, synthesizes a cited answer in chat. Run `/v-deep-research`. Install: `npx skills add MamounHisham1/vstack --skill v-deep-research -y`
- `v-pr-review` — review a pull request against a 15-point merge-readiness checklist (conflicts, CI, bugs, security, scope, tests, review state) and get a READY or NOT READY verdict with evidence. Run `/v-pr-review`. Install: `npx skills add MamounHisham1/vstack --skill v-pr-review -y`
- `v-update` — sync every vstack skill to every agent that already has any `v-` skill: adds new skills, refreshes changed ones, prints per-agent coverage. Run `/v-update`. Install: `npx skills add MamounHisham1/vstack --skill v-update -y`
