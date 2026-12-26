#!/usr/bin/env bash
# Sync vstack to every coding agent that already has it.
#
#   sync.sh            detect, install every skill into those agents, verify
#   sync.sh --detect   list the agents that have vstack (read-only)
#   sync.sh --verify   print per-agent coverage; exit 1 if any agent is short
#
# An agent has vstack when its skills directory resolves at least one v-* skill
# with a SKILL.md. Agents without one are never touched.
set -euo pipefail

SOURCE="MamounHisham1/vstack"
SHARED_REL=".agents/skills" # the one real copy; agent directories symlink into it
SHARED="$HOME/$SHARED_REL"
MODE="${1:---sync}"

# Agents that read the shared directory directly: no links needed.
UNIVERSAL="cline codex dexto fx kimi-code-cli loaf pi sarvam-code warp zed"

# <skills CLI agent id>|<skills directory under $HOME>
# Mirrors the agent table of the skills CLI (npx skills). Add a row when the
# CLI learns an agent; it prints its valid ids whenever it rejects one.
AGENTS="
adal|.adal/skills
aider-desk|.aider-desk/skills
amp|.config/agents/skills
antigravity|.gemini/antigravity/skills
antigravity-cli|.gemini/antigravity-cli/skills
astrbot|.astrbot/data/skills
augment|.augment/skills
autohand-code|.autohand/skills
bob|.bob/skills
claude-code|.claude/skills
codearts-agent|.codeartsdoer/skills
codebuddy|.codebuddy/skills
codemaker|.codemaker/skills
codestudio|.codestudio/skills
command-code|.commandcode/skills
continue|.continue/skills
cortex|.snowflake/cortex/skills
crush|.config/crush/skills
cursor|.cursor/skills
deepagents|.deepagents/agent/skills
devin|.config/devin/skills
droid|.factory/skills
firebender|.firebender/skills
forgecode|.forge/skills
gemini-cli|.gemini/skills
github-copilot|.copilot/skills
goose|.config/goose/skills
grok|.grok/skills
hermes-agent|.hermes/skills
iflow-cli|.iflow/skills
inference-sh|.inferencesh/skills
jazz|.jazz/skills
junie|.junie/skills
kilo|.kilo/skills
kimchi|.config/kimchi/harness/skills
kiro-cli|.kiro/skills
kode|.kode/skills
lingma|.lingma/skills
mcpjam|.mcpjam/skills
minimax-code|.minimax/skills
mistral-vibe|.vibe/skills
moxby|.moxby/skills
mux|.mux/skills
neovate|.neovate/skills
ona|.ona/skills
openclaw|.openclaw/skills
opencode|.config/opencode/skills
openhands|.openhands/skills
pochi|.pochi/skills
posit-assistant|.posit/assistant/skills
qoder|.qoder/skills
qoder-cn|.qoder-cn/skills
qwen-code|.qwen/skills
reasonix|.reasonix/skills
rovodev|.rovodev/skills
roo|.roo/skills
tabnine-cli|.tabnine/agent/skills
terramind|.terramind/skills
tinycloud|.tinycloud/skills
trae|.trae/skills
trae-cn|.trae-cn/skills
windsurf|.codeium/windsurf/skills
zcode|.zcode/skills
zencoder|.zencoder/skills
zenflow|.zencoder/skills
"

# Top-level dot directories that hold no agent configuration.
SKIP_TOPS=" .cache .cargo .local .m2 .mozilla .npm .rustup .var "

say() { printf '%s\n' "$*"; }

is_universal() {
  case " $UNIVERSAL " in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

is_known() {
  awk -F'|' -v r="$1" '$2 == r { found = 1 } END { exit !found }' <<<"$AGENTS"
}

# Resolved v-* skills in a directory.
count_v() {
  local dir="$1" entry n=0
  if [ -d "$dir" ]; then
    for entry in "$dir"/v-*; do
      if [ -e "$entry/SKILL.md" ]; then n=$((n + 1)); fi
    done
  fi
  echo "$n"
}

shared_skills() {
  local entry
  for entry in "$SHARED"/v-*; do
    if [ -e "$entry/SKILL.md" ]; then basename "$entry"; fi
  done | sort
}

# Every `skills` directory inside the dot directories under $HOME, where
# agents keep their configuration. Scanned once per run.
SKILL_DIRS_FILE=""
skill_dirs() {
  local top
  if [ -z "$SKILL_DIRS_FILE" ]; then
    SKILL_DIRS_FILE=$(mktemp)
    trap 'rm -f "$SKILL_DIRS_FILE"' EXIT
    for top in "$HOME"/.[!.]*; do
      if [ -d "$top" ]; then
        case "$SKIP_TOPS" in
        *" ${top##*/} "*) ;;
        *)
          find "$top" -mindepth 1 -maxdepth 3 \
            \( -name node_modules -o -name .git -o -name cache \) -prune \
            -o -type d -name skills -print
          ;;
        esac
      fi
    done | sort >"$SKILL_DIRS_FILE"
  fi
  cat "$SKILL_DIRS_FILE"
}

# Known agents that have vstack, one per directory:
# <id><TAB><skill count><TAB><directory relative to $HOME>
detect_known() {
  local id rel n
  while IFS='|' read -r id rel; do
    if [ -n "$id" ] && ! is_universal "$id"; then
      n=$(count_v "$HOME/$rel")
      if [ "$n" -gt 0 ]; then printf '%s\t%s\t%s\n' "$id" "$n" "$rel"; fi
    fi
  done <<<"$AGENTS" | awk -F'\t' '!seen[$3]++'
}

# Directories that hold v-* skills but map to no CLI id:
# <skill count><TAB><directory relative to $HOME>
detect_unmapped() {
  local dir rel n
  while IFS= read -r dir; do
    rel="${dir#"$HOME"/}"
    if [ "$rel" != "$SHARED_REL" ] && ! is_known "$rel"; then
      n=$(count_v "$dir")
      if [ "$n" -gt 0 ]; then printf '%s\t%s\n' "$n" "$rel"; fi
    fi
  done < <(skill_dirs)
}

# <label><TAB><skill count> for every directory that has vstack.
snapshot() {
  detect_known | awk -F'\t' '{ print $1 "\t" $2 }'
  detect_unmapped | awk -F'\t' '{ print "~/" $2 "\t" $1 }'
}

# Skills from the shared copy that a directory lacks, space separated.
missing_in() {
  local dir="$1" name out=""
  while IFS= read -r name; do
    if [ ! -e "$dir/$name/SKILL.md" ]; then out="$out $name"; fi
  done < <(shared_skills)
  echo "${out# }"
}

# The CLI cannot target these directories; create the missing links by hand,
# in the same relative layout the CLI uses.
link_unmapped() {
  local n rel dir depth name target made
  while IFS=$'\t' read -r n rel; do
    dir="$HOME/$rel"
    depth=$(awk -F/ '{ print NF }' <<<"$rel")
    if [ "$depth" -lt 1 ]; then continue; fi
    made=0
    while IFS= read -r name; do
      if [ ! -e "$dir/$name" ] && [ ! -L "$dir/$name" ]; then
        # shellcheck disable=SC2046  # one word per path component is the point
        target="$(printf '../%.0s' $(seq 1 "$depth"))$SHARED_REL/$name"
        ln -s "$target" "$dir/$name"
        made=$((made + 1))
      fi
    done < <(shared_skills)
    if [ "$made" -gt 0 ]; then say "  linked $made into ~/$rel (no skills CLI id)"; fi
  done < <(detect_unmapped)
}

report_delta() {
  local before="$1" after="$2" label n a added=0
  while IFS=$'\t' read -r label n; do
    a=$(awk -F'\t' -v k="$label" '$1 == k { print $2 }' <<<"$after")
    if [ -n "$a" ] && [ "$a" != "$n" ]; then
      printf '  %-26s %s → %s\n' "$label" "$n" "$a"
      added=$((added + a - n))
    fi
  done <<<"$before"
  say "  $added link(s) added."
}

print_detect() {
  local id n rel shared known unmapped
  shared=$(count_v "$SHARED")
  known=$(detect_known)
  unmapped=$(detect_unmapped)
  if [ "$shared" -gt 0 ]; then
    say "~/$SHARED_REL: $shared skill(s), read directly by: $(echo "$UNIVERSAL" | tr ' ' ',')"
  fi
  while IFS=$'\t' read -r id n rel; do
    printf '%-26s %3s  ~/%s\n' "$id" "$n" "$rel"
  done <<<"$known"
  while IFS=$'\t' read -r n rel; do
    printf '%-26s %3s  ~/%s\n' "(no skills CLI id)" "$n" "$rel"
  done <<<"$unmapped"
  if [ "$shared" -eq 0 ] && [ -z "$known" ] && [ -z "$unmapped" ]; then
    say "No agent on this machine has a vstack skill."
  fi
}

do_verify() {
  local total id n rel short short_count=0
  total=$(shared_skills | wc -l | tr -d ' ')
  if [ "$total" -eq 0 ]; then
    say "No vstack skills in ~/$SHARED_REL."
    return 1
  fi
  say "vstack: $total skill(s) in ~/$SHARED_REL"
  while IFS=$'\t' read -r id n rel; do
    short=$(missing_in "$HOME/$rel")
    if [ -n "$short" ]; then
      printf '✗ %-24s %2s/%s  missing: %s\n' "$id" "$n" "$total" "$short"
      short_count=$((short_count + 1))
    else
      printf '✓ %-24s %2s/%s\n' "$id" "$n" "$total"
    fi
  done < <(detect_known)
  while IFS=$'\t' read -r n rel; do
    short=$(missing_in "$HOME/$rel")
    if [ -n "$short" ]; then
      printf '✗ %-24s %2s/%s  missing: %s\n' "~/$rel" "$n" "$total" "$short"
      short_count=$((short_count + 1))
    else
      printf '✓ %-24s %2s/%s\n' "~/$rel" "$n" "$total"
    fi
  done < <(detect_unmapped)
  if [ "$short_count" -gt 0 ]; then
    say "$short_count agent(s) are short of the full set."
    return 1
  fi
  say "Every agent that has vstack has all $total skills."
}

do_sync() {
  local before after targets
  before=$(snapshot)
  if [ -z "$before" ] && [ "$(count_v "$SHARED")" -eq 0 ]; then
    say "No agent on this machine has a vstack skill. Nothing to update."
    return 0
  fi
  targets=$(cut -f1 <<<"$before" | { grep -v '^~/' || true; } | sort -u | tr '\n' ' ')
  # Only the shared copy exists: a universal agent is the CLI's way to reach it.
  if [ -z "${targets// /}" ]; then targets="$UNIVERSAL "; fi

  if command -v npx >/dev/null 2>&1; then
    say "Running: npx skills add $SOURCE -g -y -s '*' -a <$(wc -w <<<"$targets") agents>"
    # shellcheck disable=SC2086  # targets is a list of agent ids
    if ! npx -y skills add "$SOURCE" -g -y -s '*' -a $targets; then
      say "skills CLI failed; its output is above."
    fi
  else
    say "npx not found. Install Node.js, then re-run."
  fi
  link_unmapped

  after=$(snapshot)
  say "Changed:"
  report_delta "$before" "$after"
}

usage() {
  sed -n '/^# Sync/,/^# with a SKILL.md/p' "$0" | sed 's/^# \{0,1\}//'
}

case "$MODE" in
--detect) print_detect ;;
--verify) do_verify ;;
--sync)
  do_sync
  do_verify
  ;;
-h | --help)
  usage
  ;;
*)
  usage >&2
  exit 2
  ;;
esac
