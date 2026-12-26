#!/usr/bin/env bash
# Sync vstack to every coding agent that already has it.
#
#   sync.sh            refresh, add the missing links, verify
#   sync.sh --detect   list the directories that have vstack (read-only)
#   sync.sh --verify   print per-directory coverage; exit 1 if any is short
#
# A directory counts when it holds at least one v-* link into the shared copy.
# Directories without one are never touched.
set -euo pipefail

SOURCE="MamounHisham1/vstack"
SHARED_REL=".agents/skills" # the one real copy; agent directories symlink into it
SHARED="$HOME/$SHARED_REL"
MODE="${1:---sync}"

# Agents whose global skills directory is the shared copy. The first one the
# installed CLI accepts refreshes that copy; none of them gets a link.
FETCH_AGENTS="codex cline pi warp zed"

# Top-level dot directories that hold no agent configuration.
SKIP_TOPS=" .cache .cargo .local .m2 .mozilla .npm .rustup .var .trash "

# Set by do_sync when there was nothing to do, so that no verification follows.
NOTHING_TO_DO=0

say() { printf '%s\n' "$*"; }

# Every v-* skill in the shared copy.
shared_skills() {
  local entry
  for entry in "$SHARED"/v-*; do
    if [ -e "$entry/SKILL.md" ]; then basename "$entry"; fi
  done | sort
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

# <vstack links><TAB><real copies> in a directory. A link is an entry whose
# physical path lies inside the shared copy.
inspect_dir() {
  local dir="$1" entry real links=0 copies=0
  for entry in "$dir"/v-*; do
    if [ -L "$entry" ]; then
      if real=$(cd -P "$entry" 2>/dev/null && pwd -P) && [ "${real#"$SHARED"/}" != "$real" ]; then
        links=$((links + 1))
      fi
    elif [ -e "$entry/SKILL.md" ]; then
      copies=$((copies + 1))
    fi
  done
  printf '%s\t%s\n' "$links" "$copies"
}

# Every directory that holds vstack, the shared copy excepted:
# <links><TAB><real copies><TAB><directory relative to $HOME>
scan() {
  local dir rel
  while IFS= read -r dir; do
    if [ "$dir" != "$SHARED" ]; then
      rel="${dir#"$HOME"/}"
      printf '%s\t%s\n' "$(inspect_dir "$dir")" "$rel"
    fi
  done < <(skill_dirs) | awk -F'\t' '$1 > 0 || $2 > 0'
}

# Directories this script manages: those with at least one vstack link.
link_dirs() { scan | awk -F'\t' '$1 > 0'; }

# Directories holding real copies instead of links: reported, never changed.
copy_dirs() { scan | awk -F'\t' '$1 == 0 && $2 > 0 { print $2 "\t" $3 }'; }

# Skills from the shared copy that a directory lacks, space separated.
missing_in() {
  local dir="$1" name out=""
  while IFS= read -r name; do
    if [ ! -e "$dir/$name/SKILL.md" ]; then out="$out $name"; fi
  done < <(shared_skills)
  echo "${out# }"
}

# Hand the CLI a single universal agent, so that all it does is rewrite the
# shared copy. It answers "Invalid agents" when a release dropped an id.
refresh_shared() {
  local agent out
  for agent in $FETCH_AGENTS; do
    say "Running: npx skills add $SOURCE -g -y -s '*' -a $agent"
    if out=$(npx -y skills add "$SOURCE" -g -y -s '*' -a "$agent" 2>&1); then
      say "$out"
      return 0
    fi
    if ! grep -q 'Invalid agents' <<<"$out"; then break; fi
  done
  say "$out"
  say "skills CLI failed; its output is above."
  return 1
}

# Create the missing links, in the same relative layout the CLI uses.
link_missing() {
  local links copies rel dir depth name target made
  while IFS=$'\t' read -r links copies rel; do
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
    if [ "$made" -gt 0 ]; then printf '  %-30s +%s\n' "~/$rel" "$made"; fi
  done < <(link_dirs)
}

report_delta() {
  local before="$1" after="$2" n c rel a added=0
  while IFS=$'\t' read -r n c rel; do
    if [ -n "$rel" ]; then
      a=$(awk -F'\t' -v k="$rel" '$3 == k { print $1 }' <<<"$after")
      if [ -n "$a" ] && [ "$a" != "$n" ]; then
        printf '  %-30s %s → %s\n' "~/$rel" "$n" "$a"
        added=$((added + a - n))
      fi
    fi
  done <<<"$before"
  say "  $added link(s) added."
}

print_copies() {
  local copies c rel
  copies=$(copy_dirs)
  if [ -n "$copies" ]; then
    say "Not managed, real copies instead of links:"
    while IFS=$'\t' read -r c rel; do
      if [ -n "$rel" ]; then printf '  %s skill(s)  ~/%s\n' "$c" "$rel"; fi
    done <<<"$copies"
  fi
}

print_detect() {
  local n c rel known
  known=$(link_dirs)
  if [ -z "$known" ] && [ -z "$(copy_dirs)" ] && [ "$(count_v "$SHARED")" -eq 0 ]; then
    say "No agent on this machine has a vstack skill."
    return 0
  fi
  say "~/$SHARED_REL: $(count_v "$SHARED") skill(s), read directly by agents that use the shared directory"
  while IFS=$'\t' read -r n c rel; do
    if [ -n "$rel" ]; then printf '%-32s %3s\n' "~/$rel" "$n"; fi
  done <<<"$known"
  print_copies
}

do_verify() {
  local total n c rel short short_count=0
  total=$(shared_skills | wc -l | tr -d ' ')
  if [ "$total" -eq 0 ]; then
    say "No vstack skills in ~/$SHARED_REL."
    return 1
  fi
  say "vstack: $total skill(s) in ~/$SHARED_REL"
  while IFS=$'\t' read -r n c rel; do
    short=$(missing_in "$HOME/$rel")
    if [ -n "$short" ]; then
      printf '✗ %-30s %2s/%s  missing: %s\n' "~/$rel" "$n" "$total" "$short"
      short_count=$((short_count + 1))
    else
      printf '✓ %-30s %2s/%s\n' "~/$rel" "$n" "$total"
    fi
  done < <(link_dirs)
  print_copies
  if [ "$short_count" -gt 0 ]; then
    say "Short of the full set: $short_count directories."
    return 1
  fi
  say "Every directory that has vstack has all $total skills."
}

do_sync() {
  local before after
  before=$(link_dirs)
  if [ -z "$before" ] && [ "$(count_v "$SHARED")" -eq 0 ]; then
    say "No agent on this machine has a vstack skill. Nothing to update."
    NOTHING_TO_DO=1
    return 0
  fi
  if command -v npx >/dev/null 2>&1; then
    refresh_shared
  else
    say "npx not found. Install Node.js, then re-run."
    return 1
  fi
  link_missing

  after=$(link_dirs)
  say "Changed:"
  report_delta "$before" "$after"
}

usage() {
  sed -n '/^# Sync/,/^# Directories without/p' "$0" | sed 's/^# \{0,1\}//'
}

case "$MODE" in
--detect) print_detect ;;
--verify) do_verify ;;
--sync)
  do_sync
  if [ "$NOTHING_TO_DO" -eq 0 ]; then do_verify; fi
  ;;
-h | --help)
  usage
  ;;
*)
  usage >&2
  exit 2
  ;;
esac
