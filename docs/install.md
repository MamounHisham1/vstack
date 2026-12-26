# Install vstack

You are an AI coding agent. The user gave you this file so you can install **vstack** for them.

**vstack** is a collection of agent skills; every ID starts with `v-`. The current list:

<!-- skills:start -->
- `v-build` — Build features end-to-end with parallel subagents. Decompose, fan out, review, merge, sync.
- `v-copy-me` — Turn a working session into a reusable skill. Capture the workflow while it is still fresh.
- `v-deep-research` — Deep research any question with a full pipeline - frame, plan, parallel gather from web or code, verify claims with confidence levels, synthesize a cited answer in chat.
- `v-device-debug` — Debug an app running on a physical device you cannot touch — user sends screenshots, you root-cause, rebuild remotely, deliver over a tunnel, repeat until green.
- `v-fill-me` — Catch up on uncommitted, unpushed, and recently merged work across branches and worktrees.
- `v-human-app-tester` — Autonomously test any Android app via ADB USB as a real human — explore every screen, verify every element, log bugs, friction and boredom to tester_findings.md live.
- `v-humanize` — Rewrite long or technical output in plain language without losing the facts.
- `v-pr-review` — Judge a pull request against 15 merge-readiness criteria and get a READY or NOT READY verdict with evidence.
- `v-skill-creator` — Scaffold, publish, and install a new v- skill with the repo's conventions.
- `v-update` — Bring every agent that has vstack up to the full skill set. Adds new skills, refreshes changed ones.
<!-- skills:end -->

Repository: <https://github.com/MamounHisham1/vstack>

## Rules

- Do not install anything until the user confirms which agents should receive the skills.
- Do not install into an agent the user did not name.
- Do not guess which agents the user has. Detect them, show what you found, and ask.
- If a command fails, report the exact error and stop. Do not retry with destructive flags.
- Do not modify project files other than what the installers themselves change.

## 1. Detect the agents

Find the AI coding agents installed or configured on this machine. Use the tools that are already present; do not install a new agent just to detect it.

Useful checks:

| Agent | Look for |
| --- | --- |
| Claude Code | `claude --version`, `~/.claude/` |
| OpenCode | `opencode --version`, `~/.config/opencode/` |
| Codex | `codex --version`, `~/.codex/` |
| Cursor | `cursor --version`, `~/.cursor/` |
| Gemini CLI | `gemini --version`, `~/.gemini/` |
| Cline | `~/.cline/` |
| Roo Code | `~/.roo/` or the Roo Code extension |
| Windsurf | `~/.windsurf/` or the Windsurf app |
| Amp | `amp --version`, `~/.config/amp/` |
| Aider | `aider --version` |
| Goose | `goose --version` |
| Crush | `crush --version` |
| Kilo | `~/.kilo/` |
| Qwen | `qwen --version` |

The `skills` CLI can also detect agents. Run this **safe list command** first; it lists the repository's skills and reports the agent it detects, without installing anything:

```bash
npx skills add MamounHisham1/vstack --list
```

If a command is not available, say so. Do not infer an agent from a file name alone.

## 2. Ask before installing

Show the user a short table:

| Agent | Detected? | How you know |
| --- | --- | --- |
| Claude Code | yes/no | command or path |
| OpenCode | yes/no | command or path |
| Codex | yes/no | command or path |
| Cursor | yes/no | command or path |
| ... | ... | ... |

Then ask exactly one question:

> Which agents should get vstack? Reply with the names, or "all detected".

Wait for the answer. Do not run the installer yet.

If no agents are detected, ask which agents they use and where those agents are installed.

## 3. Install for the confirmed agents

### Claude Code

If the user chose Claude Code, install the plugin. This adds every skill and keeps them namespaced:

```bash
claude plugin marketplace add MamounHisham1/vstack
claude plugin install vstack@vstack
```

In Claude Code the skills are namespaced, for example `/vstack:v-build`.

### Other agents

For every other confirmed agent, install every skill with the skills CLI. Use the agent IDs the CLI reports. Examples of supported IDs include `opencode`, `codex`, `cursor`, `gemini-cli`, `windsurf`, `cline`, `roo`, `amp`, `aider`, `goose`, `crush`, `kilo`, and `qwen`.

```bash
npx skills add MamounHisham1/vstack --skill '*' --agent <agent-id> [<agent-id>...] --global -y
```

- Use `--global` so the skills are available in every project. If the user explicitly asks for a project-local install, drop `--global`.
- Do not include `claude-code` in this command if you installed the plugin above; that would duplicate the install.
- Do not use `--agent '*'`; install only into the agents the user confirmed.

## 4. Verify

List the global installs:

```bash
npx skills ls -g
```

Filter by an agent if needed:

```bash
npx skills ls -g -a <agent-id>
```

For the Claude Code plugin, confirm the installer reported success, or open `/plugin` in Claude Code and check that `vstack` is installed.

## 5. Report

Tell the user:

- which agents were detected,
- which agents they chose,
- which commands ran,
- what is installed,
- how to use the skills: `/vstack:v-build` in Claude Code, or the skill names in the other agents.
- how to update later: say `update vstack` in any agent that has the `v-update` skill. It brings every agent that already has vstack up to the full set.

If anything failed, include the exact error and the command that failed.
